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

-- 1, 0, 0 is NZ:P's own placement; change live with Workspace attributes NZSize, NZRight, NZUp
local function tuning()
	return workspace:GetAttribute("NZSize") or 1, workspace:GetAttribute("NZRight") or 0,
		workspace:GetAttribute("NZUp") or 0
end

local function build(data)
	local verts, corners = decode(data.verts), decode(data.corners)
	local half = math.tan(math.rad(VIEW_FOV / 2)) * 0.75
	local widen = math.tan(math.rad(CAMERA_FOV / 2)) / half
	local nv = buffer.len(verts) // 3 // data.frames
	local tall = math.tan(math.rad(CAMERA_FOV / 2))
	local size, right, up = tuning()
	local centre = Vector3.zero
	local function point(frame, i)
		local o = (frame * nv + i) * 3
		local x = buffer.readu8(verts, o) * data.scale[1] + data.origin[1]
		local y = buffer.readu8(verts, o + 1) * data.scale[2] + data.origin[2]
		local z = buffer.readu8(verts, o + 2) * data.scale[3] + data.origin[3]
		local depth = math.max(x, 0)
		-- right and up shift by a fraction of screen height at any depth
		return Vector3.new(-y * widen * size + right * 2 * tall * depth,
			z * widen * size + up * 2 * tall * depth, -x) * UNIT * CLOSER - centre
	end
	local mesh = AssetService:CreateEditableMesh()
	local ids, at, low, high = {}, {}, Vector3.one * math.huge, Vector3.one * -math.huge
	for i = 0, nv - 1 do
		local p = point(0, i)
		low, high = low:Min(p), high:Max(p)
	end
	centre = (low + high) / 2
	local middle = centre
	for i = 0, nv - 1 do
		local p = point(0, i)
		ids[i], at[i] = mesh:AddVertex(p), p
	end
	local copies = {} -- vertices duplicated for refused triangles follow their original
	local function pose(from, to, alpha)
		size, right, up = tuning()
		local frameTo = math.min(to, data.frames - 1)
		local frameFrom = math.min(from, data.frames - 1)
		for i = 0, nv - 1 do
			local p = point(frameFrom, i):Lerp(point(frameTo, i), alpha)
			mesh:SetPosition(ids[i], p)
			for _, id in copies[i] or {} do mesh:SetPosition(id, p) end
		end
	end
	for t = 0, buffer.len(corners) / 18 - 1 do
		local v, uv, n = {}, {}, {}
		for k = 1, 3 do
			local o = t * 18 + (k - 1) * 6
			n[k] = buffer.readu16(corners, o)
			v[k] = ids[n[k]]
			uv[k] = mesh:AddUV(Vector2.new(buffer.readu16(corners, o + 2), buffer.readu16(corners, o + 4)) / 65535)
		end
		local ok, face = pcall(mesh.AddTriangle, mesh, v[1], v[2], v[3])
		if not ok then
			local extra = {}
			for k = 1, 3 do
				extra[k] = mesh:AddVertex(at[n[k]])
				copies[n[k]] = copies[n[k]] or {}
				table.insert(copies[n[k]], extra[k])
			end
			face = mesh:AddTriangle(extra[1], extra[2], extra[3])
		end
		mesh:SetFaceUVs(face, uv)
	end

	local palette, indexes = decode(data.palette), decode(data.pixels)
	local rgba = buffer.create(data.w * data.h * 4)
	for i = 0, data.w * data.h - 1 do
		buffer.copy(rgba, i * 4, palette, buffer.readu8(indexes, i) * 3, 3)
		buffer.writeu8(rgba, i * 4 + 3, 255)
	end
	local pixels = Vector2.new(data.w, data.h)
	local image = AssetService:CreateEditableImage({ Size = pixels })
	image:WritePixelsBuffer(Vector2.zero, pixels, rgba)

	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh))
	part.TextureContent = Content.fromObject(image)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material = Enum.Material.Cardboard
	return part, CFrame.new(middle), pose
end

local ViewModel = {}

local function report(text)
	warn(text)
	local gui = Instance.new("ScreenGui")
	gui.ResetOnSpawn = false
	local label = Instance.new("TextLabel")
	label.Size, label.TextWrapped, label.TextSize = UDim2.new(1, 0, 0, 60), true, 16
	label.BackgroundColor3, label.TextColor3, label.Text = Color3.new(0, 0, 0), Color3.new(1, 0.3, 0.3), text
	label.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- { first frame, last frame, seconds, loops }, from the weapon's Animations entry
local ANIMS = { idle = { 0, 0, 0.1 } }
local function load(weapon)
	local f, t = weapon.frames, weapon.seconds
	local function clip(key, from, to, seconds, loops)
		ANIMS[key] = { f[from] or 0, f[to] or f[from] or 0, seconds, loops }
	end
	clip("fire", "FIRE_START", "FIRE_END", 0.1)
	clip("reload", "RELOAD_START", "RELOAD_END", t.RELOAD or 1.5)
	clip("putAway", "PUT_OUT_START", "PUT_OUT_END", t.PUTOUT or 0.25)
	clip("draw", "TAKE_OUT_START", "TAKE_OUT_END", t.TAKEOUT or 0.3)
	clip("sprintIn", "SPRINT_IN_START", "SPRINT_IN_END", 0.15)
	clip("sprint", "SPRINT_START", "SPRINT_END", 0.6, true)
	clip("sprintOut", "SPRINT_OUT_START", "SPRINT_OUT_END", 0.1)
end

function ViewModel.start(name)
	local visible, anim, started, length = false, "idle", 0, 0.1
	local function play(which, seconds)
		if not ANIMS[which] then return end
		anim, started, length = which, os.clock(), seconds or ANIMS[which][3]
	end
	task.spawn(function()
		local data = ReplicatedStorage:WaitForChild("NZModel"):InvokeServer(name)
		if not data then return report("NZ:P model missing: " .. name) end
		local ok, part, offset, pose = pcall(build, data)
		if not ok then
			return report("NZ:P view model failed (enable Game Settings > Security > Allow Mesh / Image APIs): " .. tostring(part))
		end
		load(data.anims)
		local input = game:GetService("UserInputService")
		local shownBefore, posed, walk = false, "", nil
		RunService:BindToRenderStep("NZViewModel", Enum.RenderPriority.Camera.Value + 1, function()
			local camera = workspace.CurrentCamera
			local character = Players.LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local show = visible and humanoid ~= nil and humanoid.Health > 0
			part.Parent = show and camera or nil
			if show and not shownBefore then play("draw") end
			shownBefore = show
			if not show then walk = nil return end
			camera.FieldOfView = CAMERA_FOV
			part.CFrame = camera.CFrame * offset

			local sprinting = input:IsKeyDown(Enum.KeyCode.LeftShift) and humanoid.MoveDirection.Magnitude > 0
			if sprinting and (anim == "idle" or anim == "sprintOut") then
				walk = walk or humanoid.WalkSpeed
				humanoid.WalkSpeed = walk * 1.4
				play("sprintIn")
			elseif not sprinting and walk then
				humanoid.WalkSpeed, walk = walk, nil
				if anim == "sprint" or anim == "sprintIn" then play("sprintOut") end
			end

			local clip = ANIMS[anim]
			local first, last = clip[1], clip[2]
			local count = last - first + 1
			local t = (os.clock() - started) / length * count
			if t >= count and not clip[4] then
				if anim == "sprintIn" then play("sprint") else play("idle") end
				return
			end
			t %= count
			local k = math.floor(t)
			local from = first + k
			local to = if k + 1 < count then from + 1 elseif clip[4] then first else from
			local size, right, up = tuning()
			local key = table.concat({ from, to, if from == to then 0 else t - k, size, right, up }, " ")
			if key ~= posed then
				posed = key
				pose(from, to, t - k)
			end
		end)
	end)
	return function(shown) visible = shown end, play
end

return ViewModel
