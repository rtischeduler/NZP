--!nonstrict
-- GPL-2.0-or-later. Ported from nzp-team/quakec (c) NZ:P Team; modified for Roblox.
-- The only server script. Client state is published as attributes.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

Players.CharacterAutoLoads = false
PhysicsService:RegisterCollisionGroup("Zombie")
PhysicsService:RegisterCollisionGroup("Blocker")
PhysicsService:CollisionGroupSetCollidable("Zombie", "Blocker", false)
PhysicsService:CollisionGroupSetCollidable("Zombie", "Zombie", false)

script:WaitForChild("VFX"):Clone().Parent = ReplicatedStorage -- clients draw the effects
script:WaitForChild("MapRender"):Clone().Parent = ReplicatedStorage

local Rules = require(script:WaitForChild("Rules"))
local Sounds = require(script:WaitForChild("Sounds"))
local data = {}
local World = require(script:WaitForChild("World"))(Rules, data)
local make, windows, playerSpawns = World.make, World.windows, World.playerSpawns
local round, active = 0, false

local function isAlive(player)
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end
local Zombies = require(script:WaitForChild("Zombies"))(Rules, World, data, isAlive)

local function reload(d)
	if d.reloading or d.reserve <= 0 then return end
	d.reloading = true
	-- viewmodel frames 5, 12 and 18 of the 3..26 reload (weapon_stats.qc)
	local character = d.character
	for frame, name in { [5] = "colt_magout", [12] = "colt_magin", [18] = "colt_slide" } do
		task.delay((frame - 3) / 24 * Rules.COLT.reload, function()
			local head = character and character:FindFirstChild("Head")
			if head and d.reloading then Sounds.play(name, head) end
		end)
	end
	task.delay(Rules.COLT.reload, function()
		local take = math.min(Rules.COLT.mag - d.ammo, d.reserve)
		d.ammo += take
		d.reserve -= take
		d.reloading = false
	end)
end

local fireRemote = Instance.new("RemoteEvent")
local function fire(player, aim)
	local d, character = data[player], player.Character
	local head = character and character:FindFirstChild("Head")
	if not d or not head or not isAlive(player) or d.reloading or (d.ammo or 0) <= 0 then return end
	if os.clock() - (d.lastShot or 0) < Rules.COLT.fireDelay then return end
	if typeof(aim) ~= "Vector3" or not (math.abs(aim.Magnitude - 1) < 0.01) then return end
	d.lastShot = os.clock()
	d.ammo -= 1
	Sounds.play("colt_shoot", head)
	fireRemote:FireClient(player, "fire")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.CollisionGroup = "Zombie" -- passes through the invisible window blockers
	local hit = workspace:Raycast(head.Position, aim * 300, params)
	local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	if model then Zombies.damage(model, Rules.COLT.damage, player, hit.Instance.Name == "Head") end
	if d.ammo == 0 and not d.reloading then
		reload(d)
		if d.reloading then fireRemote:FireClient(player, "reload", Rules.COLT.reload) end
	end
end

fireRemote.Name = "NZFire"
fireRemote.OnServerEvent:Connect(function(player, action, aim)
	local d = data[player]
	if action == "fire" then
		fire(player, aim)
	elseif action == "reload" and d and isAlive(player) and (d.ammo or Rules.COLT.mag) < Rules.COLT.mag then
		if not d.reloading then
			reload(d)
			if d.reloading then fireRemote:FireClient(player, "reload", Rules.COLT.reload) end
		end
	end
end)
fireRemote.Parent = ReplicatedStorage

local function spawnPlayer(player)
	player:LoadCharacter()
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	local d, character = data[player], player.Character
	if not d or not character then return end
	local humanoid = character:WaitForChild("Humanoid")
	local regen = character:FindFirstChild("Health")
	if regen then regen:Destroy() end -- replaced by NZP regen below
	character:PivotTo(CFrame.new(playerSpawns[math.random(#playerSpawns)] + Vector3.new(0, 1, 0)))
	d.ammo, d.reserve, d.reloading = Rules.COLT.mag, Rules.COLT.reserve, false
	d.regenAt, d.wasLow = 0, false
	d.lastHealth = humanoid.Health
	d.character, d.stepAt, d.fall = character, 0, 0
	humanoid.HealthChanged:Connect(function(health)
		if health < d.lastHealth then
			local low = health / humanoid.MaxHealth <= 0.2
			d.wasLow = d.wasLow or low
			d.regenAt = os.clock() + (low and 5 or 2.4)
			Sounds.play("player_pain4", character:FindFirstChild("Head"))
		end
		d.lastHealth = health
	end)
end


-- view model data stays on the server until a client asks for it
local modelRemote = Instance.new("RemoteFunction")
modelRemote.Name = "NZModel"
modelRemote.OnServerInvoke = function(_, name)
	local folder = script:FindFirstChild("Models")
	local module = type(name) == "string" and folder and folder:FindFirstChild(name)
	if not module then return nil end
	local out = table.clone(require(module))
	for _, weapon in require(script.Animations) do
		if weapon.v == name then
			out.anims = weapon
			break
		end
	end
	for i = 2, (out.more or 0) + 1 do
		out.verts ..= require(folder:FindFirstChild(name .. "_" .. i))
	end
	return out
end
modelRemote.Parent = game:GetService("ReplicatedStorage")

-- Lobby: one match per server, owned by whoever picked the map.
local mapNames = World.list()
ReplicatedStorage:SetAttribute("NZMapList", table.concat(mapNames, "\n"))
local host, countdown = nil, nil

local function publish(player)
	player:SetAttribute("InMatch", data[player].joined == true)
end

local function setHost(player, map, mode)
	host, countdown = player, nil
	workspace:SetAttribute("NZHost", player and player.UserId or 0)
	workspace:SetAttribute("NZMap", map or "")
	workspace:SetAttribute("NZMode", mode or "")
	workspace:SetAttribute("NZCountdown", 0)
end

local function closeLobby()
	for player, d in data do
		d.joined = false
		publish(player)
	end
	setHost(nil)
end

local remote = make("RemoteEvent", { Name = "NZMenu", Parent = ReplicatedStorage })
remote.OnServerEvent:Connect(function(player, action, map, mode)
	local d = data[player]
	if not d then return end
	if action == "choose" then
		if active or (host and host ~= player) then return end
		if not table.find(mapNames, map) or (mode ~= "solo" and mode ~= "coop") then return end
		closeLobby()
		setHost(player, map, mode)
		d.joined = true
	elseif action == "join" then
		if not host or workspace:GetAttribute("NZMode") ~= "coop" then return end
		d.joined = true
	elseif action == "leave" then
		if active then return end
		if host == player then return closeLobby() end
		d.joined = false
	elseif action == "start" then
		if active or host ~= player or countdown then return end
		countdown = os.clock() + 6
	elseif action == "cancel" then
		if not active and host == player then countdown = nil end
	end
	publish(player)
end)

local function onPlayer(player)
	if data[player] then return end
	data[player] = { points = Rules.START_POINTS, barricade = 0, lastShot = 0 }
end
Players.PlayerAdded:Connect(onPlayer)
Players.PlayerRemoving:Connect(function(player)
	data[player] = nil
	if player == host and not active then closeLobby() end
end)
for _, player in Players:GetPlayers() do onPlayer(player) end

RunService.Heartbeat:Connect(function(dt)
	for player, d in data do
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 and d.regenAt and os.clock() > d.regenAt and h.Health < h.MaxHealth then
			h.Health = math.min(h.MaxHealth, h.Health + (d.wasLow and 120 or 300) * dt)
			if h.Health >= h.MaxHealth then d.wasLow = false end
		end
		-- footsteps every 0.4 s (0.3 s sprinting) and landings over 212 units/s (player_core.qc)
		local root = h and h.Health > 0 and h.RootPart
		if root then
			local v, now = root.AssemblyLinearVelocity, os.clock()
			local speed, grounded = Vector3.new(v.X, 0, v.Z).Magnitude, h.FloorMaterial ~= Enum.Material.Air
			if grounded and (d.fall or 0) < -212 / 13 then
				Sounds.play("player_land", root)
				d.stepAt = now + 0.25
			elseif grounded and speed > 20 / 13 and now >= (d.stepAt or 0) then
				Sounds.play("player_footstep" .. math.random(5), root)
				d.stepAt = now + (if speed > 19 then 0.3 else 0.4)
			end
			d.fall = if grounded then 0 else v.Y
		end
		player:SetAttribute("Points", d.points)
		player:SetAttribute("Ammo", d.ammo or 0)
		player:SetAttribute("Reserve", d.reserve or 0)
		player:SetAttribute("Reloading", d.reloading == true)
	end
end)

local function anyAlive()
	for player in data do
		if isAlive(player) then return true end
	end
	return false
end

local function joinedCount()
	local n = 0
	for _, d in data do
		if d.joined then n += 1 end
	end
	return n
end

local function playGame()
	round = 0
	for player, d in data do
		if not d.joined then continue end
		d.points = Rules.START_POINTS
		spawnPlayer(player)
	end
	for _, window in windows do
		window.count = 6
		for _, board in window.boards do board.Transparency = 0 end
	end
	Sounds.play("rounds_splash")
	task.wait(3)
	while anyAlive() do
		round += 1
		workspace:SetAttribute("NZRound", round)
		if round > 1 then Sounds.play("rounds_nround") end
		for player, d in data do
			d.barricade = 0
			if isAlive(player) then
				player.Character.Humanoid.Health = 100
			elseif d.joined then
				task.spawn(spawnPlayer, player)
			end
		end
		task.wait(2)
		local left = Rules.zombieTotal(round, math.max(joinedCount(), 1))
		while anyAlive() and (left > 0 or Zombies.count() > 0) do
			if left > 0 and Zombies.count() < Rules.MAX_ALIVE then
				Zombies.spawn(round)
				left -= 1
			end
			task.wait(Rules.spawnDelay(round))
		end
		if anyAlive() then
			Sounds.play("rounds_eround")
			task.wait(10) -- delay_between_rounds
		end
	end
	Zombies.clear()
end

-- Nothing runs until the host presses Start Game.
while true do
	local left = countdown and math.ceil(countdown - os.clock())
	workspace:SetAttribute("NZCountdown", left and math.max(left, 0) or 0)
	if left and left <= 0 then
		countdown, active = nil, true
		local ok, err = pcall(World.load, workspace:GetAttribute("NZMap"))
		if ok then
			workspace:SetAttribute("NZRound", 0)
			workspace:SetAttribute("NZActive", true)
			playGame()
			task.wait(5)
			for player in data do
				if player.Character then
					player.Character:Destroy()
					player.Character = nil
				end
				player.CameraMode = Enum.CameraMode.Classic
			end
			workspace:SetAttribute("NZActive", false)
		else
			warn("map failed to load:", err)
		end
		active = false
		closeLobby()
	end
	task.wait(0.25)
end

