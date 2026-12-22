--!nonstrict
-- Draws BSP geometry with its own embedded textures (EditableMesh + EditableImage).
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")

local MapRender = {}

local function read(folder, prefix)
	local pieces, i = {}, 0
	while folder:FindFirstChild(prefix .. i) do
		table.insert(pieces, folder[prefix .. i].Value)
		i += 1
	end
	return EncodingService:Base64Decode(buffer.fromstring(table.concat(pieces)))
end

local function texture(set)
	local w, h, cut = set:GetAttribute("Width"), set:GetAttribute("Height"), set:GetAttribute("Cut")
	local data = read(set, "Pixels")
	local pixels = buffer.create(w * h * 4)
	for i = 0, w * h - 1 do
		local index = buffer.readu8(data, 768 + i)
		buffer.copy(pixels, i * 4, data, index * 3, 3)
		buffer.writeu8(pixels, i * 4 + 3, if cut and index == 255 then 0 else 255)
	end
	local image = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
	if not image then return nil end
	image:WritePixelsBuffer(Vector2.zero, image.Size, pixels)
	return Content.fromObject(image)
end

local function meshPart(data, content, cut)
	local mesh = AssetService:CreateEditableMesh()
	if not mesh then return nil end
	local count = buffer.len(data) // 20
	local points, low, high = {}, Vector3.one * math.huge, -Vector3.one * math.huge
	for i = 1, count do
		local o = (i - 1) * 20
		local p = Vector3.new(buffer.readf32(data, o), buffer.readf32(data, o + 4), buffer.readf32(data, o + 8))
		points[i], low, high = p, low:Min(p), high:Max(p)
	end
	local centre = (low + high) / 2
	for i = 1, count, 3 do
		local vertices, uvs = {}, {}
		for k = 0, 2 do
			local o = (i + k - 1) * 20
			vertices[k + 1] = mesh:AddVertex(points[i + k] - centre)
			uvs[k + 1] = mesh:AddUV(Vector2.new(buffer.readf32(data, o + 12), buffer.readf32(data, o + 16)))
		end
		local face = mesh:AddTriangle(vertices[1], vertices[2], vertices[3])
		mesh:SetFaceUVs(face, uvs)
	end
	-- a resizable mesh reserves a maximum-size share of the small client budget: keep a fixed copy only
	local fixed = AssetService:CreateEditableMeshAsync(Content.fromObject(mesh), { FixedSize = true })
	mesh:Destroy()
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(fixed))
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.CFrame, part.TextureContent = CFrame.new(centre), content
	part.Transparency = if cut then 0.02 else 0 -- lets the texture's cut-outs show through
	return part
end

-- Returns a Model, or nil if anything failed (the flat coloured parts then stay visible)
function MapRender.build(folder)
	local model = Instance.new("Model")
	model.Name = "NZMapMesh"
	local ok, err = pcall(function()
		for _, set in folder:GetChildren() do
			local content = assert(texture(set), "out of editable image memory")
			local i = 0
			while set:FindFirstChild("Mesh" .. i) do
				local part = meshPart(read(set["Mesh" .. i], "Data"), content, set:GetAttribute("Cut"))
				assert(part, "out of editable mesh memory").Parent = model
				i += 1
			end
		end
	end)
	if not ok then
		warn("textured map failed:", err)
		model:Destroy()
		return nil
	end
	model.Parent = workspace
	return model
end

return MapRender
