--!nonstrict
-- GPL-2.0-or-later. Ported from nzp-team/quakec (c) NZ:P Team; modified for Roblox.
return function(Rules, data)
local windows = {}
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Maps = require(script.Parent:WaitForChild("Maps"))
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
		local index = window.count
		-- the board lands on frame 7 of the repair, the reward one frame later (window.qc)
		task.delay(0.6, function()
			if window.count < index then return end
			window.boards[index].Transparency = 0
			Sounds.play("misc_barricade", window.boards[3])
			task.wait(0.1)
			if d.barricade < Rules.barricadeCap(workspace:GetAttribute("NZRound") or 1) then
				d.barricade += 10
				d.points += 10
				Sounds.play("misc_ching", window.boards[3])
			end
		end)
	end)
	table.insert(windows, window)
end

local function nearest(list, position)
	local best, dist = nil, math.huge
	for _, p in list do
		local d = (p.Position - position).Magnitude
		if d < dist then best, dist = p, d end
	end
	return best, dist
end

local function load(name)
map:ClearAllChildren()
table.clear(windows)
table.clear(playerSpawns)
local maps = game:GetService("ServerStorage"):FindFirstChild("NZMaps")
local found = maps and maps:FindFirstChild(name)
local old = game:GetService("ReplicatedStorage"):FindFirstChild("NZRender")
if old then old:Destroy() end
local bspMap = Maps.build(name) or (found and found:Clone())
if bspMap then
	-- wedges from Maps, or per-face part models from a ServerStorage map
	for _, child in bspMap.Geometry:GetChildren() do
		for _, p in (child:IsA("BasePart") and { child } or child:GetChildren()) do
			p:SetAttribute("NZGeo", true) -- hidden by clients once the textured mesh is drawn
		end
		child.Parent = map
	end
	local render = bspMap:FindFirstChild("Render")
	if render then
		render.Name = "NZRender"
		render.Parent = game:GetService("ReplicatedStorage")
	end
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
if bspMap then bspMap:Destroy() end
end

-- imported BSPs only; the test room is listed while there are none
local function list()
	local folder, names = game:GetService("ServerStorage"):FindFirstChild("NZMaps"), {}
	for _, m in folder and folder:GetChildren() or {} do table.insert(names, m.Name) end
	for _, name in Maps.names() do
		if not table.find(names, name) then table.insert(names, name) end
	end
	table.sort(names)
	if #names == 0 then names = { "Test Room" } end
	return names
end

return { make = make, map = map, windows = windows, playerSpawns = playerSpawns, load = load, list = list }
end
