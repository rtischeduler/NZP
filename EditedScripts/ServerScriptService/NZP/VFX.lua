--!nonstrict
-- All VFX data. Original procedural textures drawn with EditableImage.
-- Lives under ServerScriptService; the server copies it to ReplicatedStorage so clients can draw.
local AssetService = game:GetService("AssetService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local VFX = {}
local SIZE = 64
local rgb = Color3.fromRGB

-- size/grow in studs, speed in studs per second, gravity pulls down
VFX.effects = {
	muzzle = { shape = "star", color = rgb(255, 196, 90), count = 1, size = 1.1, grow = 1.4, life = 0.06, speed = 0, gravity = 0, glow = 1, light = 10 },
	impact = { shape = "puff", color = rgb(150, 140, 125), count = 5, size = 0.4, grow = 2.5, life = 0.35, speed = 3, gravity = 4, glow = 0 },
	blood = { shape = "splat", color = rgb(120, 10, 10), count = 8, size = 0.5, grow = 1.6, life = 0.4, speed = 7, gravity = 25, glow = 0 },
	explosion = { shape = "puff", color = rgb(255, 130, 40), count = 14, size = 3, grow = 2.5, life = 0.5, speed = 14, gravity = 0, glow = 1, light = 30 },
	smoke = { shape = "puff", color = rgb(70, 70, 70), count = 6, size = 2, grow = 2.2, life = 1.4, speed = 3, gravity = -3, glow = 0 },
	fire = { shape = "puff", color = rgb(255, 100, 20), count = 4, size = 0.9, grow = 0.4, life = 0.5, speed = 1.5, gravity = -8, glow = 1 },
}

local function alphaAt(shape, x, y)
	local r = math.sqrt(x * x + y * y)
	if shape == "star" then
		local ray = 0.35 + 0.65 * math.abs(math.cos(math.atan2(y, x) * 3)) ^ 6
		return math.clamp((1 - r / ray) * 2, 0, 1)
	elseif shape == "splat" then
		return math.clamp((0.7 + math.noise(x * 4, y * 4, 0.5) * 0.8 - r) * 6, 0, 1)
	end
	return math.clamp((1 - r) * (0.8 + math.noise(x * 3, y * 3, 0.5)), 0, 1)
end

local cache = {}
local function texture(shape)
	if cache[shape] then return cache[shape] end
	local image = AssetService:CreateEditableImage({ Size = Vector2.new(SIZE, SIZE) })
	if not image then return nil end -- out of editable memory
	local pixels = buffer.create(SIZE * SIZE * 4)
	for py = 0, SIZE - 1 do
		for px = 0, SIZE - 1 do
			local a = alphaAt(shape, (px + 0.5) / SIZE * 2 - 1, (py + 0.5) / SIZE * 2 - 1)
			buffer.writeu32(pixels, (py * SIZE + px) * 4, 0x00FFFFFF + math.floor(a * 255) * 0x1000000)
		end
	end
	image:WritePixelsBuffer(Vector2.zero, image.Size, pixels)
	cache[shape] = Content.fromObject(image)
	return cache[shape]
end

function VFX.play(name, position)
	local e = VFX.effects[name]
	local content = e and texture(e.shape)
	if not content then return end
	for _ = 1, e.count do
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Transparency, part.Size, part.Position = 1, Vector3.one * 0.05, position
		local gui = Instance.new("BillboardGui")
		gui.Size, gui.LightInfluence, gui.Brightness = UDim2.fromScale(e.size, e.size), 1 - e.glow, 1 + e.glow
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency, label.Size = 1, UDim2.fromScale(1, 1)
		label.ImageContent, label.ImageColor3, label.Rotation = content, e.color, math.random(0, 359)
		label.Parent, gui.Parent = gui, part
		if e.light then
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Parent = e.color, e.light, 2, part
		end
		part.Parent = workspace
		local velocity = Random.new():NextUnitVector() * e.speed
		local goal = position + velocity * e.life + Vector3.new(0, -0.5 * e.gravity * e.life ^ 2, 0)
		local info = TweenInfo.new(e.life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(part, info, { Position = goal }):Play()
		TweenService:Create(gui, info, { Size = UDim2.fromScale(e.size * e.grow, e.size * e.grow) }):Play()
		TweenService:Create(label, TweenInfo.new(e.life, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
		Debris:AddItem(part, e.life)
	end
end

return VFX
