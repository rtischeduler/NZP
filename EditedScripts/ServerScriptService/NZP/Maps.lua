--!nonstrict
-- Map data loader. Each child module is one NZ:P BSP made by tools/map2lua.py.
-- Visuals are drawn by MapRender (EditableMesh + EditableImage); collision is exact wedges.
local EncodingService = game:GetService("EncodingService")

local Maps = {}

local function add(class, name, parent)
	local inst = Instance.new(class)
	inst.Name, inst.Parent = name, parent
	return inst
end

local function wedge(parent, size, cf)
	local p = Instance.new("WedgePart")
	p.Anchored, p.CanTouch, p.CastShadow = true, false, false
	-- stays visible in plain grey unless the client manages to draw the textured mesh
	p.Color, p.Material = Color3.fromRGB(105, 105, 110), Enum.Material.SmoothPlastic
	p.Size, p.CFrame, p.Parent = size, cf, parent
end

-- one BSP triangle = two thin wedges, sunk so the walkable surface is flush
local function triangle(a, b, c, parent)
	local thick = 0.1
	local sink = (b - a):Cross(c - a).Unit * -(thick / 2)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	wedge(parent, Vector3.new(thick, height, math.abs(ab:Dot(back))),
		CFrame.fromMatrix((a + b) / 2 + sink, right, up, back))
	wedge(parent, Vector3.new(thick, height, math.abs(ac:Dot(back))),
		CFrame.fromMatrix((a + c) / 2 + sink, -right, up, -back))
end

function Maps.names()
	local names = {}
	for _, m in script:GetChildren() do table.insert(names, m.Name) end
	return names
end

-- Returns a Folder with Geometry, PlayerSpawns, ZombieSpawns, Barricades and Render, or nil
function Maps.build(name)
	local module = script:FindFirstChild(name)
	if not module then return nil end
	local map = require(module)
	local function text(ids) -- base64 of one blob
		local out = {}
		for _, id in ids do
			local file, index = table.unpack(map.chunks[id])
			table.insert(out, require(module["D" .. file])[index])
		end
		return out
	end

	local root = add("Folder", name)
	local geometry = add("Folder", "Geometry", root)
	for _, kind in { "PlayerSpawns", "ZombieSpawns", "Barricades" } do add("Folder", kind, root) end
	for _, m in map.markers do
		local part = add("Part", m[1], root[m[1]])
		part.Anchored, part.CanCollide, part.Transparency = true, false, 1
		part.CFrame = CFrame.new(m[2], m[3], m[4]) * CFrame.Angles(0, math.rad(m[5] - 90), 0)
	end

	local data = EncodingService:Base64Decode(buffer.fromstring(table.concat(text(map.solid))))
	local function point(o)
		return Vector3.new(buffer.readf32(data, o), buffer.readf32(data, o + 4), buffer.readf32(data, o + 8))
	end
	for o = 0, buffer.len(data) - 36, 36 do
		triangle(point(o), point(o + 12), point(o + 24), geometry)
		if o % 9000 == 0 then task.wait() end
	end

	local render = add("Folder", "Render", root)
	local function store(parent, prefix, ids)
		for i, piece in text(ids) do
			add("StringValue", prefix .. (i - 1), parent).Value = piece
		end
	end
	for _, t in map.textures do
		local set = add("Folder", t.name, render)
		set:SetAttribute("Width", t.w)
		set:SetAttribute("Height", t.h)
		set:SetAttribute("Cut", t.cut)
		store(set, "Pixels", t.pixels)
		for i, ids in t.meshes do
			store(add("Folder", "Mesh" .. (i - 1), set), "Data", ids)
		end
	end
	return root
end

return Maps
