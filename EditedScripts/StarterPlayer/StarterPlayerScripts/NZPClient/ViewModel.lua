--!nonstrict
-- Builds NZ:P view models in memory from data; nothing is uploaded.
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UNIT, CLOSER = 1 / 13, 0.5 -- studs per Quake unit; shrunk toward the eye so walls do not clip it
local VIEW_FOV, CAMERA_FOV = 70, 70 -- r_viewmodel_default_fov (4:3 horizontal); Roblox vertical

local CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local VALUE = {}
for i = 1, 64 do VALUE[string.byte(CHARS, i)] = i - 1 end

local function decode(text)
	local length = #text // 4 * 3 - (string.sub(text, -2) == "==" and 2 or string.sub(text, -1) == "=" and 1 or 0)
	local out, at = buffer.create(length), 0
	for i = 1, #text, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local n = VALUE[a] * 262144 + VALUE[b] * 4096 + (VALUE[c] or 0) * 64 + (VALUE[d] or 0)
		for shift = 16, 0, -8 do
			if at < length then
				buffer.writeu8(out, at, bit32.band(bit32.rshift(n, shift), 255))
				at += 1
			end
		end
	end
	return out
end

local function build(data)
	local verts, corners = decode(data.verts), decode(data.corners)
	local half = math.tan(math.rad(VIEW_FOV / 2)) * 0.75
	local widen = math.tan(math.rad(CAMERA_FOV / 2)) / half
	local mesh = AssetService:CreateEditableMesh()
	local ids, low, high = {}, Vector3.one * math.huge, Vector3.one * -math.huge
	for i = 0, buffer.len(verts) / 12 - 1 do
		local p = Vector3.new(buffer.readf32(verts, i * 12) * widen, buffer.readf32(verts, i * 12 + 4) * widen,
			buffer.readf32(verts, i * 12 + 8)) * UNIT * CLOSER
		ids[i] = mesh:AddVertex(p)
		low, high = low:Min(p), high:Max(p)
	end
	for t = 0, buffer.len(corners) / 18 - 1 do
		local v, uv = {}, {}
		for k = 1, 3 do
			local o = t * 18 + (k - 1) * 6
			v[k] = ids[buffer.readu16(corners, o)]
			uv[k] = mesh:AddUV(Vector2.new(buffer.readu16(corners, o + 2), buffer.readu16(corners, o + 4)) / 65535)
		end
		mesh:SetFaceUVs(mesh:AddTriangle(v[1], v[2], v[3]), uv)
	end

	local palette, indexes = decode(data.palette), decode(data.pixels)
	local rgba = buffer.create(data.w * data.h * 4)
	for i = 0, data.w * data.h - 1 do
		buffer.copy(rgba, i * 4, palette, buffer.readu8(indexes, i) * 3, 3)
		buffer.writeu8(rgba, i * 4 + 3, 255)
	end
	local size = Vector2.new(data.w, data.h)
	local image = AssetService:CreateEditableImage({ Size = size })
	image:WritePixelsBuffer(Vector2.zero, size, rgba)

	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh))
	part.TextureContent = Content.fromObject(image)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material = Enum.Material.SmoothPlastic
	return part, CFrame.new((low + high) / 2)
end

local ViewModel = {}

function ViewModel.start(name)
	local visible = false
	task.spawn(function()
		local data = ReplicatedStorage:WaitForChild("NZModel"):InvokeServer(name)
		if not data then return warn("NZ:P model missing: " .. name) end
		local ok, part, offset = pcall(build, data)
		if not ok then
			return warn("NZ:P view model failed (enable Game Settings > Security > Allow Mesh / Image APIs): " .. tostring(part))
		end
		RunService:BindToRenderStep("NZViewModel", Enum.RenderPriority.Camera.Value + 1, function()
			local camera = workspace.CurrentCamera
			local character = Players.LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local show = visible and humanoid ~= nil and humanoid.Health > 0
			part.Parent = show and camera or nil
			if not show then return end
			camera.FieldOfView = CAMERA_FOV
			part.CFrame = camera.CFrame * offset
			-- hide the placeholder tool behind the real view model
			local tool = character:FindFirstChildOfClass("Tool")
			for _, d in tool and tool:GetDescendants() or {} do
				if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end
			end
		end)
	end)
	return function(shown) visible = shown end
end

return ViewModel
