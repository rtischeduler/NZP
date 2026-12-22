--!nonstrict
-- NZP Roblox port: single server framework. GPL-2.0.
-- Rules ported from nzp-team/quakec (c) NZ:P Team. Source: github.com/rtischeduler/NZP

-- RULES START
local Rules = {
	START_POINTS = 500,
	POINTS_HIT = 10, POINTS_KILL_TORSO = 60,
	MAX_ALIVE = 24,
	ROUND_DELAY = 10,
	SWIPE_DAMAGE = 50,
	COLT = { damage = 20, mag = 8, reserve = 80, fireDelay = 0.1, reload = 1.9 },
}

function Rules.zombieHealth(round)
	if round <= 10 then return 50 + round * 100 end
	return 1040 * 1.1 ^ (round - 10)
end

function Rules.zombieTotal(round, players)
	local mult = math.max(round / 5, 1)
	if round >= 10 then mult *= round * 0.15 end
	local factor = players == 1 and 3 or (players - 1) * 6
	local count = 24 + math.floor(factor * mult + 0.5)
	local early = { 0.25, 0.30, 0.50, 0.70, 0.90 }
	if early[round] then count = math.floor(count * early[round]) end
	return count
end

function Rules.spawnDelay(round)
	return math.max(2 * 0.95 ^ (round - 1), 0.08)
end

function Rules.barricadeCap(round)
	return math.min(50 * round, 500)
end
-- RULES END

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")

Players.CharacterAutoLoads = false
PhysicsService:RegisterCollisionGroup("Zombie")
PhysicsService:RegisterCollisionGroup("Blocker")
PhysicsService:CollisionGroupSetCollidable("Zombie", "Blocker", false)
PhysicsService:CollisionGroupSetCollidable("Zombie", "Zombie", false)

local round = 0
local data = {} -- [player] = state
local zombies = {} -- [model] = state
local windows = {}

local function make(class, props)
	local inst = Instance.new(class)
	local parent = props.Parent
	props.Parent = nil
	for k, v in props do inst[k] = v end
	inst.Parent = parent
	return inst
end

local map = make("Folder", { Name = "NZMap", Parent = workspace })
local ORIGIN = Vector3.new(0, 50, 0)
local WOOD = Color3.fromRGB(110, 75, 45)
local playerSpawns = {}

local function block(size, cf, color, extra)
	local p = make("Part", { Size = size, CFrame = cf, Color = color, Anchored = true })
	for k, v in extra or {} do p[k] = v end
	p.Parent = map
	return p
end

-- cf is the window centre; +Z of cf points outside
local function addWindow(cf, width, height, spawn)
	block(Vector3.new(width, height, 1), cf, WOOD,
		{ Transparency = 1, CollisionGroup = "Blocker", CanQuery = false })
	local window = { boards = {}, count = 6, spawn = spawn,
		outside = (cf * CFrame.new(0, 0, 3)).Position, inside = (cf * CFrame.new(0, 0, -4)).Position }
	for i = 1, 6 do
		window.boards[i] = block(Vector3.new(width, height / 10, 0.4), cf * CFrame.new(0, height * (i - 3.5) / 7, 0),
			WOOD, { CanCollide = false, CanQuery = false })
	end
	local prompt = make("ProximityPrompt", {
		ActionText = "Rebuild", ObjectText = "Barricade", HoldDuration = 1,
		MaxActivationDistance = 9, RequiresLineOfSight = false, Parent = window.boards[3],
	})
	prompt.Triggered:Connect(function(player)
		local d = data[player]
		if not d or window.count >= 6 then return end
		window.count += 1
		window.boards[window.count].Transparency = 0
		if d.barricade < Rules.barricadeCap(round) then
			d.barricade += 10
			d.points += 10
		end
	end)
	table.insert(windows, window)
end

-- Unions each BSP face's colour parts (keeps per-part colours)
local function buildGeometry(folder)
	for _, face in folder:GetChildren() do
		local parts = face:GetChildren()
		for i = 1, #parts, 200 do
			local batch = table.move(parts, i, math.min(i + 199, #parts), 1, {})
			local base = table.remove(batch, 1)
			if #batch == 0 then
				base.Parent = map
				continue
			end
			local ok, union = pcall(base.UnionAsync, base, batch, Enum.CollisionFidelity.PreciseConvexDecomposition)
			if ok then
				union.Anchored, union.UsePartColor, union.CanCollide = true, false, base.CanCollide
				union.Parent = map
			else
				warn("union failed, keeping parts:", union)
				base.Parent = map
				for _, p in batch do p.Parent = map end
			end
		end
	end
end

local function nearest(list, position)
	local best, dist = nil, math.huge
	for _, p in list do
		local d = (p.Position - position).Magnitude
		if d < dist then best, dist = p, d end
	end
	return best, dist
end

local maps = game:GetService("ServerStorage"):FindFirstChild("NZMaps")
local bspMap = maps and maps:GetChildren()[1]
if bspMap then
	buildGeometry(bspMap.Geometry)
	for _, m in bspMap.PlayerSpawns:GetChildren() do table.insert(playerSpawns, m.Position) end
	local spawners = bspMap.ZombieSpawns:GetChildren()
	for _, m in bspMap.Barricades:GetChildren() do
		local spawner = nearest(spawners, m.Position)
		if spawner then
			local cf = m.CFrame
			-- face the side the nearest zombie spawner is on
			if cf:PointToObjectSpace(spawner.Position).Z < 0 then cf *= CFrame.Angles(0, math.pi, 0) end
			addWindow(cf, 5, 5, spawner.Position)
		end
	end
	assert(#playerSpawns > 0 and #windows > 0, "map needs a player spawn, a barricade and a zombie spawn")
else
	-- Placeholder test room (used while maps/ is empty)
	local GREY = Color3.fromRGB(90, 90, 95)
	local function at(x, y, z) return CFrame.new(ORIGIN + Vector3.new(x, y, z)) end
	block(Vector3.new(60, 1, 100), at(0, -0.5, 0), Color3.fromRGB(60, 55, 50))
	for _, x in { -30, 30 } do block(Vector3.new(1, 14, 60), at(x, 7, 0), GREY) end
	for _, side in { -1, 1 } do
		for _, x in { -18, 18 } do block(Vector3.new(24, 14, 1), at(x, 7, 30 * side), GREY) end
		local cf = at(0, 4, 30 * side)
		if side < 0 then cf *= CFrame.Angles(0, math.pi, 0) end
		addWindow(cf, 12, 8, ORIGIN + Vector3.new(0, 3, 46 * side))
		block(Vector3.new(12, 6, 1), at(0, 11, 30 * side), GREY)
	end
	for x = -8, 8, 4 do table.insert(playerSpawns, ORIGIN + Vector3.new(x, 4, 0)) end
end

-- HUD (built and updated from the server)
-- Built-in Roblox font families: they ship with the client, so no upload is needed
local FONT_TITLE = Font.new("rbxasset://fonts/families/SpecialElite.json")
local FONT_NUMBER = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local BONE = Color3.fromRGB(226, 220, 196)
local AMBER = Color3.fromRGB(232, 163, 61)

local function buildHud(player)
	local gui = make("ScreenGui", { Name = "NZHud", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })
	local function text(x, y, ox, oy, width, size, font, color)
		local label = make("TextLabel", {
			AnchorPoint = Vector2.new(x, y), Position = UDim2.new(x, ox, y, oy),
			Size = UDim2.fromOffset(width, size + 8), BackgroundTransparency = 1,
			FontFace = font, TextSize = size, TextColor3 = color, Text = "",
			TextXAlignment = if x == 0 then Enum.TextXAlignment.Left
				elseif x == 1 then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center,
			Parent = gui,
		})
		make("UIStroke", { Thickness = 1.5, Parent = label })
		return label
	end
	text(0.5, 0.5, 0, 0, 24, 22, FONT_NUMBER, BONE).Text = "+"
	return {
		round = text(0, 1, 24, -20, 260, 40, FONT_TITLE, AMBER),
		points = text(0, 1, 24, -76, 260, 30, FONT_NUMBER, BONE),
		ammo = text(1, 1, -24, -90, 260, 44, FONT_NUMBER, BONE),
		weapon = text(1, 1, -24, -146, 260, 22, FONT_TITLE, BONE),
	}
end

local function damageZombie(model, amount, player)
	local z = zombies[model]
	if not z then return end
	z.health -= amount
	local d = data[player]
	if z.health > 0 then
		d.points += Rules.POINTS_HIT
	else
		d.points += Rules.POINTS_KILL_TORSO
		zombies[model] = nil
		model:Destroy()
	end
end

local function reload(d)
	if d.reloading or d.reserve <= 0 then return end
	d.reloading = true
	task.delay(Rules.COLT.reload, function()
		local take = math.min(Rules.COLT.mag - d.ammo, d.reserve)
		d.ammo += take
		d.reserve -= take
		d.reloading = false
	end)
end

local function giveColt(player, character)
	local tool = make("Tool", { Name = "M1911", CanBeDropped = false })
	make("Part", { Name = "Handle", Size = Vector3.new(0.3, 0.6, 1.2), Color = Color3.new(0.1, 0.1, 0.1), Parent = tool })
	tool.Activated:Connect(function()
		local d = data[player]
		local root = character:FindFirstChild("HumanoidRootPart")
		if not d or not root or d.reloading or d.ammo <= 0 or os.clock() - d.lastShot < Rules.COLT.fireDelay then return end
		d.lastShot = os.clock()
		d.ammo -= 1
		-- The server only knows yaw, so this base fires level (no headshots yet).
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude > 0.01 then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { character }
			params.CollisionGroup = "Zombie" -- passes through the invisible window blockers
			local hit = workspace:Raycast(root.Position, look.Unit * 300, params)
			local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
			if model then damageZombie(model, Rules.COLT.damage, player) end
		end
		if d.ammo == 0 then reload(d) end
	end)
	tool.Parent = player:WaitForChild("Backpack")
	local humanoid = character:WaitForChild("Humanoid")
	task.defer(function() humanoid:EquipTool(tool) end)
end

local function spawnPlayer(player)
	player:LoadCharacter()
	local d, character = data[player], player.Character
	if not d or not character then return end
	local humanoid = character:WaitForChild("Humanoid")
	local regen = character:FindFirstChild("Health")
	if regen then regen:Destroy() end -- replaced by NZP regen below
	character:PivotTo(CFrame.new(playerSpawns[math.random(#playerSpawns)] + Vector3.new(0, 1, 0)))
	d.ammo, d.reserve, d.reloading = Rules.COLT.mag, Rules.COLT.reserve, false
	d.regenAt, d.wasLow = 0, false
	d.lastHealth = humanoid.Health
	humanoid.HealthChanged:Connect(function(health)
		if health < d.lastHealth then
			local low = health / humanoid.MaxHealth <= 0.2
			d.wasLow = d.wasLow or low
			d.regenAt = os.clock() + (low and 5 or 2.4)
		end
		d.lastHealth = health
	end)
	giveColt(player, character)
end

local function isAlive(player)
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end

local function onPlayer(player)
	if data[player] then return end
	data[player] = { points = Rules.START_POINTS, barricade = 0, lastShot = 0 }
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	data[player].hud = buildHud(player)
	spawnPlayer(player)
end
Players.PlayerAdded:Connect(onPlayer)
Players.PlayerRemoving:Connect(function(player) data[player] = nil end)
for _, player in Players:GetPlayers() do task.spawn(onPlayer, player) end

-- Zombies
local function spawnZombie()
	local window = windows[math.random(#windows)]
	local model = make("Model", { Name = "Zombie" })
	local function limb(name, size, offset)
		return make("Part", { Name = name, Size = size, CFrame = CFrame.new(window.spawn + offset),
			Color = Color3.fromRGB(80, 110, 70), CollisionGroup = "Zombie", Parent = model })
	end
	local root = limb("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.zero)
	local head = limb("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 1.6, 0))
	make("WeldConstraint", { Part0 = root, Part1 = head, Parent = root })
	local humanoid = make("Humanoid", { HipHeight = 2, RequiresNeck = false, BreakJointsOnDeath = false,
		WalkSpeed = math.min(5 + round, 16), Parent = model })
	model.PrimaryPart = root
	model.Parent = map
	root:SetNetworkOwner(nil)
	zombies[model] = { root = root, humanoid = humanoid, window = window, health = Rules.zombieHealth(round),
		stage = "approach", nextAct = 0 }
end

local function nearestPlayer(position)
	local best, bestDist
	for player in data do
		if isAlive(player) then
			local root = player.Character:FindFirstChild("HumanoidRootPart")
			local dist = root and (root.Position - position).Magnitude
			if dist and (not bestDist or dist < bestDist) then best, bestDist = player, dist end
		end
	end
	return best, bestDist
end

local function thinkZombie(z, now)
	if z.stage == "approach" then
		z.humanoid:MoveTo(z.window.outside)
		if ((z.root.Position - z.window.outside) * Vector3.new(1, 0, 1)).Magnitude < 3 then z.stage = "tear" end
	elseif z.stage == "tear" then
		if z.window.count == 0 then
			z.stage = "enter"
		elseif now >= z.nextAct then
			z.nextAct = now + 1.5
			z.window.boards[z.window.count].Transparency = 1
			z.window.count -= 1
		end
	elseif z.stage == "enter" then
		z.humanoid:MoveTo(z.window.inside)
		if ((z.root.Position - z.window.inside) * Vector3.new(1, 0, 1)).Magnitude < 3 then z.stage = "chase" end
	else
		local player, dist = nearestPlayer(z.root.Position)
		if not player then return end
		z.humanoid:MoveTo(player.Character.HumanoidRootPart.Position)
		if dist < 4.5 and now >= z.nextAct then
			z.nextAct = now + 1.2
			player.Character.Humanoid:TakeDamage(Rules.SWIPE_DAMAGE)
		end
	end
end

local thinkAccum = 0
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	for player, d in data do
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 and d.regenAt and now > d.regenAt and h.Health < h.MaxHealth then
			h.Health = math.min(h.MaxHealth, h.Health + (d.wasLow and 120 or 300) * dt)
			if h.Health >= h.MaxHealth then d.wasLow = false end
		end
		if d.hud then
			d.hud.round.Text = `Round {round}`
			d.hud.points.Text = tostring(d.points)
			d.hud.ammo.Text = if d.reloading then "Reloading" else `{d.ammo or 0} / {d.reserve or 0}`
			d.hud.weapon.Text = "M1911"
		end
	end
	thinkAccum += dt
	if thinkAccum < 0.2 then return end
	thinkAccum = 0
	for model, z in zombies do
		if model.Parent and z.humanoid.Health > 0 then
			thinkZombie(z, now)
		else
			zombies[model] = nil -- fell out of the map or was removed
			model:Destroy()
		end
	end
end)

-- Round loop
local function anyAlive()
	for player in data do
		if isAlive(player) then return true end
	end
	return false
end

local function aliveZombies()
	local n = 0
	for _ in zombies do n += 1 end
	return n
end

local function playGame()
	round = 0
	for player, d in data do
		d.points = Rules.START_POINTS
		task.spawn(spawnPlayer, player)
	end
	for _, w in windows do
		w.count = 6
		for _, b in w.boards do b.Transparency = 0 end
	end
	task.wait(3)
	while anyAlive() do
		round += 1
		for player, d in data do
			d.barricade = 0
			if isAlive(player) then
				player.Character.Humanoid.Health = 100
			elseif round > 1 then
				task.spawn(spawnPlayer, player)
			end
		end
		task.wait(2)
		local left = Rules.zombieTotal(round, math.max(#Players:GetPlayers(), 1))
		while anyAlive() and (left > 0 or aliveZombies() > 0) do
			if left > 0 and aliveZombies() < Rules.MAX_ALIVE then
				spawnZombie()
				left -= 1
			end
			task.wait(Rules.spawnDelay(round))
		end
		if anyAlive() then task.wait(Rules.ROUND_DELAY) end
	end
	for model in zombies do model:Destroy() end
	table.clear(zombies)
end

while true do
	if next(data) then
		playGame()
		task.wait(10)
	else
		task.wait(1)
	end
end
