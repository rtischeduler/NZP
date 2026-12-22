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
	for i = 1, #text * 2 do
		local front = i > #text
		local i = if front then i - #text else i
		local shift = if front then 0 else px
		local glyph = FONT[text:sub(i, i)]
		if not glyph then continue end
		for y = 0, FONT_H - 1 do
			local bits = tonumber(glyph:sub(y * 3 + 1, y * 3 + 3), 16)
			local x = 0
			while x < 10 do
				local start = x
				while x < 10 and bit32.btest(bits, bit32.rshift(512, x)) do x += 1 end
				if x > start then
					make("Frame", { BorderSizePixel = 0, BackgroundColor3 = if front then color else Color3.new(0, 0, 0), ZIndex = if front then 2 else 1,
						Position = UDim2.fromOffset(((i - 1) * ADVANCE + start) * px + shift, y * px + shift),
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

-- NZ:P gfx/hud/default/score/moneyback.tga (c) NZ:P Team, CC BY-SA 4.0.
-- Converted to pixel runs: x, y, width, red, alpha (64x16, drawn at 3x = hud.qc's 96x24 at 2x)
local PLATE = {2,1,1,78,76,3,1,1,78,139,4,1,1,78,250,5,1,1,78,252,6,1,1,78,247,7,1,1,78,249,8,1,1,78,251,9,1,1,80,251,10,1,1,84,251,11,1,1,87,252,12,1,1,88,251,15,1,1,0,9,23,1,1,88,68,24,1,1,88,139,25,1,2,88,130,27,1,1,87,194,28,1,1,87,179,29,1,1,86,245,30,1,1,85,240,31,1,1,84,179,32,1,1,83,130,33,1,1,83,28,37,1,1,81,14,38,1,1,81,139,39,1,1,81,205,40,1,1,81,209,41,1,1,82,167,42,1,1,82,181,43,1,1,82,179,44,1,1,83,155,45,1,1,84,160,46,1,1,85,122,52,1,1,88,26,53,1,1,88,32,54,1,1,88,48,55,1,1,88,38,56,1,1,88,48,57,1,1,88,38,58,1,1,88,48,59,1,2,88,43,1,2,1,78,131,2,2,2,78,247,4,2,1,78,249,5,2,1,78,248,6,2,1,78,241,7,2,1,79,239,8,2,1,82,246,9,2,1,86,238,10,2,1,88,239,11,2,1,88,246,12,2,1,88,239,13,2,1,88,238,14,2,1,87,208,15,2,1,79,195,16,2,1,0,57,20,2,1,88,134,21,2,1,88,158,22,2,1,88,194,23,2,1,88,141,24,2,1,88,130,25,2,1,88,191,26,2,1,88,210,27,2,1,87,248,28,2,1,86,254,29,2,1,85,248,30,2,1,85,246,31,2,1,84,241,32,2,1,83,132,33,2,1,82,68,37,2,1,81,113,38,2,1,81,179,39,2,1,81,238,40,2,1,81,252,41,2,1,81,246,42,2,1,81,228,43,2,1,82,184,44,2,1,82,247,45,2,1,83,203,46,2,1,84,137,47,2,1,85,80,52,2,2,88,97,54,2,1,88,94,55,2,1,88,194,56,2,1,88,210,57,2,1,88,199,58,2,1,88,233,59,2,1,88,185,60,2,1,88,63,61,2,1,88,65,1,3,1,80,130,2,3,1,79,247,3,3,1,79,248,4,3,1,78,238,5,3,1,79,237,6,3,1,82,240,7,3,1,88,242,8,3,1,93,244,9,3,1,96,244,10,3,1,96,229,11,3,1,93,234,12,3,1,91,236,13,3,1,90,238,14,3,1,86,242,15,3,1,72,253,16,3,1,70,251,17,3,1,81,244,18,3,1,87,58,19,3,1,88,130,20,3,2,88,179,22,3,1,88,248,23,3,1,88,233,24,3,1,88,167,25,3,1,88,252,26,3,1,87,251,27,3,1,87,254,28,3,1,86,254,29,3,1,85,195,30,3,1,84,252,31,3,1,83,247,32,3,1,82,208,33,3,1,82,245,34,3,1,81,197,35,3,2,81,208,37,3,1,81,239,38,3,1,81,247,39,3,1,81,254,40,3,1,80,254,41,3,2,81,253,43,3,1,81,251,44,3,1,82,252,45,3,1,83,237,46,3,1,84,205,47,3,1,86,103,50,3,1,88,14,51,3,1,89,139,52,3,1,89,194,53,3,1,89,251,54,3,1,90,252,55,3,1,90,253,56,3,1,91,247,57,3,1,93,250,58,3,1,93,254,59,3,1,93,250,60,3,1,92,199,61,3,1,91,63,1,4,1,86,164,2,4,1,85,251,3,4,1,85,250,4,4,1,85,249,5,4,1,90,243,6,4,1,96,240,7,4,1,99,241,8,4,1,100,245,9,4,1,100,246,10,4,1,99,244,11,4,1,99,243,12,4,1,98,241,13,4,1,98,243,14,4,1,96,248,15,4,1,68,230,16,4,1,70,255,17,4,1,81,255,18,4,1,82,177,19,4,1,83,213,20,4,1,86,251,21,4,1,83,253,22,4,1,87,251,23,4,1,89,181,24,4,1,89,253,25,4,1,89,254,26,4,1,88,242,27,4,1,89,254,28,4,2,88,252,30,4,1,87,247,31,4,1,87,220,32,4,1,86,248,33,4,1,86,254,34,4,1,85,254,35,4,1,86,254,36,4,1,87,253,37,4,1,87,254,38,4,1,86,254,39,4,1,85,254,40,4,1,80,254,41,4,1,83,254,42,4,1,85,254,43,4,1,87,254,44,4,1,88,248,45,4,1,90,254,46,4,1,91,250,47,4,1,92,195,48,4,1,93,130,49,4,1,94,139,50,4,1,95,190,51,4,1,96,205,52,4,1,97,238,53,4,2,97,253,55,4,1,93,253,56,4,1,92,253,57,4,1,96,253,58,4,1,98,254,59,4,1,99,254,60,4,1,98,238,61,4,1,97,187,62,4,1,96,63,1,5,1,93,189,2,5,1,91,249,3,5,1,89,253,4,5,1,89,179,5,5,1,95,76,6,5,1,100,40,7,5,1,100,107,8,5,1,100,249,9,5,1,100,40,10,5,1,101,40,11,5,1,100,40,12,5,1,100,174,13,5,1,104,239,14,5,1,102,250,15,5,1,87,252,16,5,1,77,251,17,5,1,81,254,18,5,1,82,249,19,5,1,85,244,20,5,1,86,249,21,5,1,90,255,22,5,1,99,255,23,5,1,99,253,24,5,1,98,255,25,5,1,98,253,26,5,1,98,209,27,5,1,99,197,28,5,1,100,244,29,5,1,101,235,30,5,1,102,247,31,5,1,97,210,32,5,1,96,253,33,5,1,99,254,34,5,1,98,254,35,5,2,97,254,37,5,1,95,254,38,5,1,101,254,39,5,1,94,254,40,5,1,86,254,41,5,1,87,255,42,5,1,95,255,43,5,1,98,255,44,5,1,97,255,45,5,1,95,254,46,5,1,93,254,47,5,1,94,254,48,5,1,96,249,49,5,1,97,183,50,5,1,97,238,51,5,1,98,184,52,5,1,103,247,53,5,1,104,254,54,5,1,102,254,55,5,1,97,254,56,5,1,99,254,57,5,1,107,253,58,5,1,110,253,59,5,1,110,254,60,5,1,103,254,61,5,1,97,245,62,5,1,97,81,1,6,1,96,179,2,6,1,96,243,3,6,1,94,76,4,6,1,94,40,5,6,1,101,40,6,6,2,105,40,8,6,1,105,251,9,6,1,105,40,10,6,1,106,40,11,6,1,103,40,12,6,1,100,40,13,6,1,105,133,14,6,1,105,246,15,6,1,97,250,16,6,1,78,248,17,6,1,82,248,18,6,1,81,253,19,6,1,80,253,20,6,1,86,254,21,6,1,93,254,22,6,1,99,254,23,6,1,92,254,24,6,1,86,249,25,6,1,89,254,26,6,1,96,180,27,6,1,100,209,28,6,1,106,241,29,6,1,106,234,30,6,1,106,240,31,6,1,105,247,32,6,1,105,254,33,6,1,103,254,34,6,1,105,254,35,6,1,109,255,36,6,2,105,255,38,6,1,108,254,39,6,1,100,255,40,6,1,94,255,41,6,1,100,255,42,6,1,106,255,43,6,1,106,252,44,6,1,108,255,45,6,1,107,255,46,6,1,99,254,47,6,1,102,254,48,6,1,100,254,49,6,1,102,254,50,6,2,98,254,52,6,1,100,254,53,6,1,103,254,54,6,1,105,254,55,6,1,104,254,56,6,1,101,255,57,6,1,103,255,58,6,1,107,254,59,6,1,99,254,60,6,1,100,254,61,6,1,92,254,62,6,1,92,208,63,6,1,94,32,1,7,1,101,179,2,7,1,114,232,3,7,1,96,76,4,7,1,93,40,5,7,1,100,40,6,7,1,105,40,7,7,1,105,107,8,7,1,105,208,9,7,1,105,40,10,7,2,106,40,12,7,1,105,76,13,7,1,117,46,14,7,1,107,249,15,7,1,105,250,16,7,1,75,250,17,7,1,80,249,18,7,1,80,248,19,7,1,87,253,20,7,1,88,253,21,7,1,96,253,22,7,1,95,253,23,7,1,83,253,24,7,1,78,253,25,7,1,84,253,26,7,1,92,239,27,7,1,98,254,28,7,1,102,253,29,7,1,101,250,30,7,1,102,245,31,7,1,97,252,32,7,1,95,254,33,7,1,91,255,34,7,2,90,255,36,7,1,91,255,37,7,1,98,255,38,7,1,103,255,39,7,1,96,255,40,7,1,93,255,41,7,1,94,255,42,7,1,97,255,43,7,1,97,254,44,7,1,98,254,45,7,1,97,254,46,7,1,92,255,47,7,1,96,255,48,7,1,100,255,49,7,1,102,255,50,7,2,98,255,52,7,1,109,255,53,7,1,107,255,54,7,1,105,255,55,7,1,103,255,56,7,1,97,255,57,7,1,95,255,58,7,1,87,255,59,7,1,75,254,60,7,1,77,254,61,7,1,84,254,62,7,1,87,187,63,7,1,89,26,1,8,1,89,152,2,8,1,94,239,3,8,1,90,130,4,8,1,89,246,5,8,1,96,130,6,8,1,100,244,7,8,1,98,245,8,8,1,97,238,9,8,1,97,234,10,8,1,98,247,11,8,1,102,130,12,8,1,106,242,13,8,1,112,134,14,8,1,109,248,15,8,1,105,249,16,8,1,69,253,17,8,1,84,253,18,8,1,82,253,19,8,1,82,254,20,8,1,91,254,21,8,1,89,250,22,8,1,90,254,23,8,1,88,238,24,8,1,81,254,25,8,1,87,253,26,8,1,94,235,27,8,1,97,252,28,8,1,94,252,29,8,1,94,250,30,8,1,97,233,31,8,1,96,226,32,8,1,95,240,33,8,1,92,254,34,8,1,94,254,35,8,1,91,255,36,8,1,84,255,37,8,1,90,255,38,8,1,91,255,39,8,1,93,255,40,8,1,94,255,41,8,1,98,255,42,8,2,94,255,44,8,1,98,254,45,8,1,97,254,46,8,1,91,255,47,8,2,95,255,49,8,1,103,255,50,8,1,101,255,51,8,1,103,255,52,8,2,100,255,54,8,2,93,255,56,8,1,98,255,57,8,1,100,255,58,8,1,78,255,59,8,1,68,255,60,8,1,70,254,61,8,1,80,254,62,8,1,85,92,1,9,1,89,194,2,9,1,88,248,3,9,1,88,254,4,9,1,89,249,5,9,1,94,246,6,9,1,95,240,7,9,1,93,240,8,9,1,97,248,9,9,1,103,238,10,9,1,102,248,11,9,1,105,242,12,9,1,109,239,13,9,1,111,249,14,9,1,109,253,15,9,1,91,244,16,9,1,68,251,17,9,1,75,251,18,9,1,74,254,19,9,1,81,254,20,9,1,88,255,21,9,1,83,255,22,9,1,88,255,23,9,1,90,254,24,9,2,87,254,26,9,1,90,240,27,9,1,91,203,28,9,1,90,252,29,9,2,91,248,31,9,1,90,245,32,9,1,90,237,33,9,1,90,246,34,9,1,90,199,35,9,1,91,208,36,9,1,91,245,37,9,1,89,254,38,9,1,85,255,39,9,1,84,255,40,9,1,88,255,41,9,1,90,254,42,9,1,93,251,43,9,1,95,233,44,9,1,100,233,45,9,1,98,188,46,9,1,96,139,47,9,1,97,254,48,9,1,98,255,49,9,1,97,255,50,9,1,91,255,51,9,1,102,255,52,9,1,101,255,53,9,1,99,255,54,9,1,93,251,55,9,1,97,210,56,9,1,97,235,57,9,1,92,254,58,9,1,79,254,59,9,1,72,254,60,9,1,76,250,61,9,1,84,233,62,9,1,86,73,1,10,1,87,189,2,10,1,86,240,3,10,1,85,243,4,10,1,85,250,5,10,1,87,250,6,10,1,87,245,7,10,1,84,248,8,10,1,96,247,9,10,1,102,248,10,10,1,96,243,11,10,1,98,251,12,10,1,97,244,13,10,1,100,243,14,10,1,92,242,15,10,1,79,248,16,10,1,75,248,17,10,1,71,249,18,10,1,72,255,19,10,1,76,255,20,10,1,75,248,21,10,1,80,254,22,10,1,83,254,23,10,2,84,254,25,10,1,82,254,26,10,1,84,245,27,10,1,84,252,28,10,2,83,254,30,10,1,82,252,31,10,1,81,253,32,10,1,81,226,33,10,1,80,199,34,10,2,79,204,36,10,1,80,233,37,10,1,81,250,38,10,1,81,254,39,10,1,82,254,40,10,1,82,241,41,10,1,83,156,42,10,1,84,188,43,10,1,87,180,44,10,1,90,234,45,10,1,91,62,46,10,1,91,24,47,10,1,89,73,48,10,1,89,242,49,10,1,87,253,50,10,1,89,233,51,10,1,90,241,52,10,1,90,240,53,10,1,89,245,54,10,1,89,164,55,10,1,89,122,56,10,1,88,130,57,10,1,88,210,58,10,1,86,251,59,10,1,83,208,60,10,1,85,229,61,10,1,87,190,62,10,1,87,74,1,11,1,81,139,2,11,1,78,142,3,11,1,75,228,4,11,1,70,251,5,11,1,69,130,6,11,1,70,244,7,11,1,69,131,8,11,1,70,250,9,11,1,79,108,10,11,1,77,251,11,11,1,67,134,12,11,1,64,253,13,11,1,67,249,14,11,1,68,196,15,11,1,68,197,16,11,1,69,246,17,11,1,69,229,18,11,1,72,253,19,11,1,73,243,20,11,1,70,251,21,11,1,73,255,22,11,1,75,254,23,11,4,73,254,27,11,1,74,254,28,11,1,73,250,29,11,1,72,252,30,11,1,71,253,31,11,1,71,241,32,11,1,70,181,33,11,1,70,113,34,11,1,69,28,35,11,1,69,130,36,11,1,70,195,37,11,1,70,247,38,11,1,71,243,39,11,1,71,98,40,11,1,72,71,41,11,1,78,77,42,11,1,82,165,43,11,1,83,184,44,11,1,89,175,45,11,1,92,248,46,11,1,94,251,47,11,1,95,250,48,11,1,95,252,49,11,1,94,251,50,11,1,91,241,51,11,1,88,232,52,11,1,88,235,53,11,1,88,203,54,11,1,88,80,59,11,1,88,98,60,11,1,88,89,61,11,1,88,63,2,12,1,70,107,3,12,1,64,107,4,12,1,59,245,5,12,1,58,40,6,12,1,60,203,7,12,1,61,40,8,12,1,61,238,9,12,1,78,41,10,12,1,67,246,11,12,1,54,40,12,12,1,53,242,13,12,1,54,133,14,12,1,87,14,15,12,1,56,68,16,12,1,52,158,17,12,1,55,205,18,12,1,60,233,19,12,1,67,183,20,12,1,69,250,21,12,1,70,240,22,12,1,69,249,23,12,1,69,252,24,12,1,68,253,25,12,1,68,252,26,12,1,68,251,27,12,1,69,250,28,12,1,70,252,29,12,1,69,250,30,12,1,69,243,31,12,1,68,179,32,12,1,68,185,36,12,1,70,181,37,12,1,70,203,38,12,1,71,184,39,12,1,71,95,40,12,1,72,68,41,12,1,78,85,42,12,1,86,115,43,12,1,86,164,44,12,1,89,175,45,12,1,92,176,46,12,1,93,177,47,12,1,94,185,48,12,1,94,236,49,12,1,87,220,50,12,1,84,220,51,12,1,80,224,52,12,1,81,232,53,12,1,83,23,59,12,2,88,7,3,13,1,60,40,4,13,1,58,244,5,13,1,56,40,6,13,1,59,182,7,13,1,59,40,8,13,1,59,233,9,13,1,58,40,10,13,1,68,193,11,13,1,52,40,12,13,1,50,209,13,13,1,49,40,15,13,1,49,76,16,13,1,48,139,17,13,1,49,185,18,13,1,51,190,19,13,1,59,185,20,13,1,67,122,21,13,1,70,140,22,13,1,71,218,23,13,1,69,243,24,13,1,70,253,25,13,1,69,253,26,13,1,67,252,27,13,1,69,252,28,13,1,71,252,29,13,1,70,250,30,13,1,70,222,31,13,1,70,205,32,13,1,69,75,36,13,1,71,48,37,13,1,71,174,38,13,1,72,188,39,13,1,72,7,40,13,2,72,5,42,13,2,87,14,47,13,1,86,11,48,13,1,80,24,49,13,1,76,106,50,13,1,77,164,51,13,1,77,151,52,13,1,79,76,53,13,1,76,1,3,14,1,77,1,4,14,1,63,240,6,14,1,60,156,10,14,1,54,175,12,14,1,49,169,21,14,1,70,18,22,14,1,70,64,23,14,1,70,172,24,14,1,70,221,25,14,1,70,230,26,14,2,69,226,28,14,1,70,213,29,14,1,70,107,30,14,1,70,13,50,14,1,76,5,51,14,1,76,33,4,15,1,78,218,12,15,1,52,174,21,15,1,71,2,22,15,1,71,12,23,15,1,71,23,24,15,1,71,29,25,15,1,71,54,26,15,1,72,75,27,15,1,72,88,28,15,1,72,54,29,15,1,72,6}

local function scorePlate(parent)
	for i = 1, #PLATE, 5 do
		make("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(PLATE[i + 3], 0, 0),
			BackgroundTransparency = 1 - PLATE[i + 4] / 255, Position = UDim2.fromOffset(PLATE[i] * 3, PLATE[i + 1] * 3),
			Size = UDim2.fromOffset(PLATE[i + 2] * 3, 3), Parent = parent })
	end
end

-- Positions are NZ:P hud.qc virtual coordinates, doubled.
local function buildHud(player)
	local gui = make("ScreenGui", { Name = "NZHud", ResetOnSpawn = false, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") })
	local top, right, mid = Vector2.new(0.5, 0), Vector2.new(1, 0), Vector2.new(0.5, 0.5)
	local hud = { gui = gui, rows = {},
		round = textHolder(gui, 8, Vector2.new(0, 1), UDim2.new(0, 10, 1, -8)),
		reserve = textHolder(gui, 2, right, UDim2.new(1, -124, 1, -58)),
		mag = textHolder(gui, 2, right, UDim2.new(1, -124, 1, -58)),
		status = textHolder(gui, 2, top, UDim2.new(0.5, 0, 0.5, 80)),
		banner = textHolder(gui, 4, top, UDim2.new(0.5, 0, 0.5, -140)),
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
	local ammo, reserve = me.ammo or 0, me.reserve or 0
	local low = ammo <= Rules.COLT.mag / 4
	local tail = "/" .. reserve
	setText(hud.reserve, tail, reserve == 0 and LOW or WHITE)
	setText(hud.mag, tostring(ammo), low and LOW or WHITE)
	hud.mag.Position = UDim2.new(1, -124 - #tail * ADVANCE * 2, 1, -58)
	if me.reloading or not low then
		setText(hud.status, "", WHITE)
	elseif ammo == 0 and reserve == 0 then
		setText(hud.status, "NO AMMO", LOW)
	elseif reserve == 0 then
		setText(hud.status, "LOW AMMO", Color3.fromRGB(219, 203, 19))
	else
		setText(hud.status, "Reload", WHITE)
	end
	local index = 0
	for player, d in everyone do
		index += 1
		local row = hud.rows[player]
		if not row then
			local frame = make("Frame", { BackgroundTransparency = 1,
				Size = UDim2.fromOffset(192, 48), Parent = hud.gui })
			scorePlate(frame)
			row = { frame = frame, points = d.points,
				text = textHolder(frame, 2, Vector2.new(0.5, 0), UDim2.fromOffset(93, 10)) }
			row.text.ZIndex = 2
			hud.rows[player] = row
		end
		local mine = d == me
		row.frame.Position = UDim2.new(0, mine and 6 or -14, 1, -194 - (index - 1) * 50)
		row.text.Position = UDim2.fromOffset(mine and 93 or 95, 10)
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
