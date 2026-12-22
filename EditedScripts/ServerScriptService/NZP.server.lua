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
-- FONT: VT323 (c) The VT323 Project Authors, SIL Open Font License 1.1
local FONT_H = 16
local FONT = {
	["0"] = "0000000600f0090198198198198198090060060000000000",
	["1"] = "0000000600e00e00600600600600600600f01f8000000000",
	["2"] = "0000000f01f81980180300300600e00c01f81f8000000000",
	["3"] = "0000000f01f81980180700700180181981f00f0000000000",
	["4"] = "0000000700f00b00b01b01303f81f8030030030000000000",
	["5"] = "0000001f81f81801b01f81d80180181981f00f0000000000",
	["6"] = "0000000701f01801801f01f0198198198070070000000000",
	["7"] = "0000001f81f80180300300300600600c00c00c0000000000",
	["8"] = "0000000e01f01b01b00e00e01b01b01b00e00e0000000000",
	["9"] = "0000000e01f01b01b80f80f80180180300f00e0000000000",
	["A"] = "0000000700700700d81d81981f81f818c18c18c000000000",
	["B"] = "0000001f81fc18c18c1f81f818c18c18c1f81f8000000000",
	["C"] = "0000000780fc0cc1801801801801800cc0f8078000000000",
	["D"] = "0000001f01f819818c18c18c18c18c1981f01f0000000000",
	["E"] = "0000000f80f80c00c00f80f80c00c00c00f80f8000000000",
	["F"] = "0000000f80f80c00c00f80f80c00c00c00c00c0000000000",
	["G"] = "0000000780fc0cc18019c19c18c18c0cc078078000000000",
	["H"] = "00000018c18c18c18c1fc1fc18c18c18c18c18c000000000",
	["I"] = "0000000f00f00600600600600600600600f00f0000000000",
	["J"] = "0000000780780300300300300300301b01f00e0000000000",
	["K"] = "00000018c19c1981b01f01e01b01b019818c18c000000000",
	["L"] = "0000000c00c00c00c00c00c00c00c00c00fc0fc000000000",
	["M"] = "00000018c1dc1dc1ec1ec1ec1ec1ec1ec1ec18c000000000",
	["N"] = "0000001981d81d81d81d81f81b81b81b8198198000000000",
	["O"] = "0000000701f819818c18c18c18c18c198070070000000000",
	["P"] = "0000001f81fc18c18c1f81f8180180180180180000000000",
	["Q"] = "0000000701f819818c18c18c18c18c19807007001801c00c",
	["R"] = "0000001f81fc19c1981f01f01b01b019819c18c000000000",
	["S"] = "0000000f81fc18c1800f80f800c00c18c1f80f8000000000",
	["T"] = "0000003f81f8060060060060060060060060060000000000",
	["U"] = "00000018c18c18c18c18c18c18c18c18c1f80f8000000000",
	["V"] = "00000018c18c18c18c18c1980f00f0070060060000000000",
	["W"] = "0000001ac1ac1ac1ac1ac1ac0e80e80d80d80d8000000000",
	["X"] = "00000018c19c1980f00700700f00f019818c18c000000000",
	["Y"] = "00000018c18c18c0d80d8070060060060060060000000000",
	["Z"] = "0000001f81f80180300700600c01c01801f81f8000000000",
	["a"] = "0000000000000000f00f00180f80f81981fc0ec000000000",
	["b"] = "0000001801801801f01f81d818c18c1981f01e0000000000",
	["c"] = "0000000000000000780fc0cc1801800cc0f8078000000000",
	["d"] = "0000000180180180781f81981981981980f8078000000000",
	["e"] = "0000000000000000f00f01983f81f81801f00f0000000000",
	["f"] = "0000000380780600f80f80600600600600f00f0000000000",
	["g"] = "0000000000000000fc1fc18c18c19c19c0ec0ec0180f00f0",
	["h"] = "0000001801801801f01f018c18c18c18c18c18c000000000",
	["i"] = "0000000600600000e00e00600600600600f01f8000000000",
	["j"] = "0000000300300000700700300300300300300300600e00e0",
	["k"] = "0000001801801801b81b81b01e01e01b01b81b8000000000",
	["l"] = "0000000e00e00600600600600600600600f01f8000000000",
	["m"] = "0000000000000001d81d81ec1ec1ec1ec1ec1ec000000000",
	["n"] = "0000000000000001f01f018c18c18c18c18c18c000000000",
	["o"] = "00000000000000007007019818c18c1980f8070000000000",
	["p"] = "0000000000000001f01f81d818c19c1981f01f0180180180",
	["q"] = "0000000000000000fc0fc0cc18c1dc0dc0ec0ec00c00c00c",
	["r"] = "0000000000000001b81fc0cc0c00c00c01e01e0000000000",
	["s"] = "0000000000000000f81f01800f00f00180f01f0000000000",
	["t"] = "0000000c00c00c03f01f00c00c00c00c00f0070000000000",
	["u"] = "0000000000000001981981981981981980f80f8000000000",
	["v"] = "00000000000000018c18c1980f00f0070060060000000000",
	["w"] = "0000000000000001ac1ac1ac0e80e80d80d80d8000000000",
	["x"] = "0000000000000001981980f00e00f00f0198198000000000",
	["y"] = "00000000000000018c1dc0d80d80d80d00300300200e00e0",
	["z"] = "0000000000000001f81f80300c01c01801f81f8000000000",
	["+"] = "0000000000600600601f81f8060060060000000000000000",
	["-"] = "0000000000000000000f00f0000000000000000000000000",
	["/"] = "00c00c0180100100300200600600600c0180180180180000",
}

local TweenService = game:GetService("TweenService")
local WHITE, LOW = Color3.new(1, 1, 1), Color3.fromRGB(215, 0, 0)
local AMBER = Color3.fromRGB(240, 180, 60)
local PLAYER_COLORS = { WHITE, Color3.fromRGB(110, 190, 255), AMBER, Color3.fromRGB(150, 230, 120) }
local ADVANCE = 10

-- Draws text as runs of square pixels; redraws only when the text or colour changes.
local function setText(holder, text, color)
	local key = text .. tostring(color)
	if holder:GetAttribute("Key") == key then return end
	holder:SetAttribute("Key", key)
	holder:ClearAllChildren()
	local px = holder:GetAttribute("Px")
	holder.Size = UDim2.fromOffset(#text * ADVANCE * px, FONT_H * px)
	for i = 1, #text do
		local glyph = FONT[text:sub(i, i)]
		if not glyph then continue end
		for y = 0, FONT_H - 1 do
			local bits = tonumber(glyph:sub(y * 3 + 1, y * 3 + 3), 16)
			local x = 0
			while x < 10 do
				local start = x
				while x < 10 and bit32.btest(bits, bit32.rshift(512, x)) do x += 1 end
				if x > start then
					make("Frame", { BorderSizePixel = 0, BackgroundColor3 = color,
						Position = UDim2.fromOffset(((i - 1) * ADVANCE + start) * px, y * px),
						Size = UDim2.fromOffset((x - start) * px, px), Parent = holder })
				else
					x += 1
				end
			end
		end
	end
end

local function textHolder(parent, px, anchor, position)
	local holder = make("Frame", { BackgroundTransparency = 1, AnchorPoint = anchor, Position = position, Parent = parent })
	holder:SetAttribute("Px", px)
	return holder
end

-- Original skid-scratch plate: x, y, width, shade for each run (75x20, drawn at 2x)
local SKID = {66,0,3,2,69,0,5,1,43,1,5,3,49,1,2,3,51,1,1,2,52,1,10,3,62,1,2,2,64,1,1,1,65,1,1,2,66,1,2,1,14,2,2,2,16,2,2,3,18,2,13,4,31,2,2,3,33,2,8,4,41,2,1,3,42,2,9,4,51,2,1,2,52,2,3,4,55,2,1,3,56,2,2,1,58,2,2,3,60,2,1,2,61,2,1,1,62,2,3,2,65,2,1,1,3,3,1,1,5,3,3,2,8,3,2,3,11,3,1,3,13,3,27,3,40,3,2,2,51,3,3,2,55,3,5,2,61,3,10,1,7,4,2,2,9,4,2,3,11,4,9,4,20,4,1,2,21,4,3,4,24,4,1,2,25,4,5,4,30,4,2,2,32,4,11,4,43,4,5,3,48,4,7,2,55,4,5,1,10,5,2,1,12,5,2,2,15,5,23,3,39,5,4,3,43,5,4,2,47,5,5,1,59,5,2,2,61,5,1,1,13,6,2,1,15,6,3,2,18,6,8,3,26,6,8,4,35,6,9,4,44,6,1,2,45,6,6,4,51,6,1,1,52,6,2,3,54,6,9,4,63,6,5,3,68,6,5,2,73,6,1,1,6,7,4,1,10,7,3,2,13,7,2,3,15,7,13,4,28,7,1,3,29,7,6,4,35,7,2,3,37,7,13,4,51,7,2,4,36,8,11,3,47,8,9,2,56,8,9,1,66,8,1,1,2,9,2,1,4,9,3,2,7,9,14,3,21,9,1,2,22,9,7,3,29,9,1,2,30,9,6,3,36,9,26,2,62,9,8,1,71,9,2,1,6,10,2,1,9,10,1,1,10,10,7,2,18,10,28,2,46,10,5,1,52,10,2,1,54,10,2,2,57,10,2,2,59,10,1,1,11,11,4,1,16,11,4,2,20,11,8,3,28,11,21,4,49,11,5,3,54,11,3,1,7,12,2,2,9,12,1,3,10,12,1,1,11,12,13,4,24,12,1,3,25,12,3,4,28,12,15,3,43,12,5,2,48,12,5,1,59,12,1,1,61,12,4,1,9,13,2,1,11,13,3,2,14,13,1,3,16,13,4,3,20,13,2,2,22,13,7,3,29,13,1,2,30,13,19,3,49,13,1,2,50,13,6,3,56,13,1,2,57,13,3,3,60,13,7,2,67,13,5,1,6,14,1,1,7,14,6,2,13,14,5,3,18,14,1,2,19,14,3,3,22,14,13,2,35,14,1,4,37,14,18,4,55,14,5,3,60,14,5,2,65,14,1,1,2,15,4,1,6,15,1,2,8,15,2,2,10,15,2,3,12,15,17,4,29,15,1,3,30,15,20,4,50,15,1,2,51,15,4,4,55,15,5,3,60,15,1,1,61,15,4,2,65,15,1,1,69,15,3,2,72,15,1,1,2,16,2,2,4,16,2,3,6,16,10,4,16,16,1,3,17,16,5,4,22,16,1,3,23,16,3,4,26,16,1,3,27,16,3,4,30,16,4,3,34,16,1,2,35,16,8,3,46,16,2,4,49,16,13,4,62,16,5,3,67,16,2,2,3,17,1,1,5,17,4,1,9,17,4,2,14,17,3,2,19,17,27,4,1,18,1,2,2,18,2,3,4,18,1,4,6,18,1,4,8,18,5,4,13,18,1,2,14,18,9,4}
local SHADE = { 0.7, 0.5, 0.3, 0.1 }

local function skidPlate(parent)
	for i = 1, #SKID, 4 do
		make("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = SHADE[SKID[i + 3]],
			Position = UDim2.fromOffset(SKID[i] * 2, SKID[i + 1] * 2), Size = UDim2.fromOffset(SKID[i + 2] * 2, 2), Parent = parent })
	end
end

-- Layout follows NZ:P hud.qc (points rows 25 apart, round bottom-left, ammo bottom-right), at 2x.
local function buildHud(player)
	local gui = make("ScreenGui", { Name = "NZHud", ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })
	local bl, br, mid = Vector2.new(0, 1), Vector2.new(1, 1), Vector2.new(0.5, 0.5)
	local hud = { gui = gui, rows = {},
		round = textHolder(gui, 6, bl, UDim2.new(0, 16, 1, -12)),
		ammo = textHolder(gui, 3, br, UDim2.new(1, -24, 1, -24)),
		status = textHolder(gui, 2, br, UDim2.new(1, -24, 1, -72)),
		banner = textHolder(gui, 4, mid, UDim2.new(0.5, 0, 0.5, -140)),
		cross = textHolder(gui, 2, mid, UDim2.fromScale(0.5, 0.5)),
	}
	setText(hud.cross, "+", WHITE)
	return hud
end

local function popup(row, amount)
	local holder = textHolder(row, 2, Vector2.new(0, 0.5), UDim2.new(1, 8, 0.5, 0))
	setText(holder, (amount > 0 and "+" or "") .. amount, amount > 0 and AMBER or LOW)
	TweenService:Create(holder, TweenInfo.new(0.6), { Position = UDim2.new(1, 60, 0.5, math.random(-30, 30)) }):Play()
	task.delay(0.6, holder.Destroy, holder)
end

local function updateHud(hud, me, everyone, round)
	setText(hud.round, round > 0 and tostring(round) or "", AMBER)
	local low = (me.ammo or 0) <= Rules.COLT.mag / 4
	setText(hud.ammo, `{me.ammo or 0}/{me.reserve or 0}`, low and LOW or WHITE)
	setText(hud.status, me.reloading and "Reloading" or "", WHITE)
	local index = 0
	for player, d in everyone do
		index += 1
		local row = hud.rows[player]
		if not row then
			local frame = make("Frame", { BackgroundTransparency = 1,
				Size = UDim2.fromOffset(150, 40), Parent = hud.gui })
			skidPlate(frame)
			row = { frame = frame, points = d.points,
				text = textHolder(frame, 2, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)) }
			row.text.ZIndex = 2
			hud.rows[player] = row
		end
		row.frame.Position = UDim2.new(0, 16, 1, -160 - (index - 1) * 48)
		setText(row.text, tostring(d.points), PLAYER_COLORS[(index - 1) % 4 + 1])
		if d.points ~= row.points then
			popup(row.frame, d.points - row.points)
			row.points = d.points
		end
	end
	for player, row in hud.rows do
		if not everyone[player] then
			row.frame:Destroy()
			hud.rows[player] = nil
		end
	end
end

local function announceRound(everyone, round)
	for _, d in everyone do
		local banner = d.hud and d.hud.banner
		if banner then
			setText(banner, "Round " .. round, LOW)
			task.delay(2.5, setText, banner, "", LOW)
		end
	end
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
		if d.hud then updateHud(d.hud, d, data, round) end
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
		announceRound(data, round)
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
