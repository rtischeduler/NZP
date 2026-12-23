local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Disasters = {}

local function exposedCharacters()
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local inLobby = character and character:FindFirstChild("InLobby")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if inLobby and not inLobby.Value and humanoid and root and humanoid.Health > 0 then
			table.insert(list, { humanoid = humanoid, root = root })
		end
	end
	return list
end

local function groundPoint(map)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { map }
	for _ = 1, 40 do
		local origin = Vector3.new(math.random(-220, 180), 400, math.random(-220, 220))
		local hit = workspace:Raycast(origin, Vector3.new(0, -500, 0), params)
		if hit then
			return hit.Position
		end
	end
	return Vector3.new(0, 5, 0)
end

local function loop(interval, step)
	local running = true
	task.spawn(function()
		while running do
			step()
			task.wait(interval)
		end
	end)
	return function()
		running = false
	end
end

local starters = {}

starters["Meteors"] = function(map)
	local spawned = {}
	local stop = loop(1.5, function()
		local meteor = ReplicatedStorage.Meteor:Clone()
		meteor.Position = groundPoint(map) + Vector3.new(0, 250, 0)
		meteor.Anchored = false
		meteor.Parent = workspace
		meteor.AssemblyLinearVelocity = Vector3.new(math.random(-20, 20), -150, math.random(-20, 20))
		table.insert(spawned, meteor)
		Debris:AddItem(meteor, 12)
	end)
	return function()
		stop()
		for _, meteor in spawned do
			meteor:Destroy()
		end
	end
end

starters["Zombie Invasion"] = function(map)
	local zombies = {}
	local elapsed = 0
	local stop = loop(1, function()
		if elapsed % 4 == 0 and #zombies < 15 then
			local zombie = ReplicatedStorage.Zombie:Clone()
			zombie:PivotTo(CFrame.new(groundPoint(map) + Vector3.new(0, 4, 0)))
			zombie.Parent = workspace
			table.insert(zombies, zombie)
		end
		elapsed += 1
		local targets = exposedCharacters()
		for _, zombie in zombies do
			local humanoid = zombie:FindFirstChildOfClass("Humanoid")
			local torso = zombie:FindFirstChild("Torso")
			if not humanoid or not torso then
				continue
			end
			local best, distance = nil, math.huge
			for _, target in targets do
				local range = (target.root.Position - torso.Position).Magnitude
				if range < distance then
					best, distance = target, range
				end
			end
			if best then
				humanoid:MoveTo(best.root.Position)
			end
		end
	end)
	return function()
		stop()
		for _, zombie in zombies do
			zombie:Destroy()
		end
	end
end

starters["Flood"] = function()
	local water = Instance.new("Part")
	water.Name = "Base"
	water.Anchored = true
	water.CanCollide = false
	water.CanTouch = false
	water.CanQuery = false
	water.Material = Enum.Material.Glass
	water.Color = Color3.fromRGB(40, 100, 170)
	water.Transparency = 0.4
	water.Size = Vector3.new(1200, 1, 1200)
	water.Position = Vector3.new(0, 0, 0)
	water.Parent = workspace
	TweenService:Create(water, TweenInfo.new(40, Enum.EasingStyle.Linear), { Position = Vector3.new(0, 22, 0) }):Play()
	local stop = loop(1, function()
		for _, target in exposedCharacters() do
			if target.root.Position.Y < water.Position.Y then
				target.humanoid:TakeDamage(8)
			end
		end
	end)
	return function()
		stop()
		water:Destroy()
	end
end

starters["Hurricane"] = function(map)
	local template = ReplicatedStorage:FindFirstChild("Hurricane")
	local whoosh = template and template:FindFirstChild("Whoosh")
	local sound
	if whoosh then
		sound = whoosh:Clone()
		sound.Looped = true
		sound.Parent = workspace
		sound:Play()
	end
	local parts = {}
	for _, item in map:GetDescendants() do
		if item:IsA("BasePart") and item.Name ~= "Base" and item.Size.Magnitude < 20 then
			table.insert(parts, item)
		end
	end
	local angle = math.random() * math.pi * 2
	local wind = Vector3.new(math.cos(angle), 0.15, math.sin(angle))
	local stop = loop(0.5, function()
		for _ = 1, 6 do
			if #parts == 0 then
				break
			end
			local part = table.remove(parts, math.random(#parts))
			if part.Parent then
				part:BreakJoints()
				part.Anchored = false
				part.AssemblyLinearVelocity = wind * 90
			end
		end
		for _, target in exposedCharacters() do
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { map }
			if not workspace:Raycast(target.root.Position, Vector3.new(0, 60, 0), params) then
				target.root:ApplyImpulse(wind * target.root.AssemblyMass * 25)
				target.humanoid:TakeDamage(1)
			end
		end
	end)
	return function()
		stop()
		if sound then
			sound:Destroy()
		end
	end
end

starters["Atomic Bomb"] = function(map)
	local alive = true
	local ball
	task.delay(10, function()
		if not alive then
			return
		end
		local point = groundPoint(map)
		ball = Instance.new("Part")
		ball.Name = "Base"
		ball.Shape = Enum.PartType.Ball
		ball.Anchored = true
		ball.CanCollide = false
		ball.CanTouch = false
		ball.CanQuery = false
		ball.Material = Enum.Material.Neon
		ball.Color = Color3.fromRGB(255, 170, 60)
		ball.Size = Vector3.new(4, 4, 4)
		ball.Position = point
		ball.Parent = workspace
		TweenService:Create(ball, TweenInfo.new(2), { Size = Vector3.new(300, 300, 300), Transparency = 1 }):Play()
		Debris:AddItem(ball, 3)
		local explosion = Instance.new("Explosion")
		explosion.Position = point
		explosion.BlastRadius = 90
		explosion.BlastPressure = 800000
		explosion.ExplosionType = Enum.ExplosionType.NoCraters
		explosion.Parent = workspace
	end)
	return function()
		alive = false
		if ball then
			ball:Destroy()
		end
	end
end

function Disasters.start(name, map)
	local starter = starters[name]
	assert(starter, "Unknown disaster " .. tostring(name))
	return starter(map)
end

return Disasters
