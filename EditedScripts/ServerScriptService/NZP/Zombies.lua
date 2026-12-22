--!nonstrict
-- GPL-2.0-or-later. Ported from nzp-team/quakec (c) NZ:P Team; modified for Roblox.
return function(Rules, World, data, isAlive)
local make, map, windows = World.make, World.map, World.windows
local zombies = {}
local round = 1
local Sounds = require(script.Parent:WaitForChild("Sounds"))
-- sound groups from NZ:P data/configuration/default.json
local GROUPS = { attack = { "a", 8 }, death = { "d", 8 }, taunt = { "t", 5 }, groan = { "w", 10 } }

-- Zombie_PlaySoundType: ambient calls are spaced 3-7 s apart, pitch 70-130 %
local function voice(z, kind)
	local now, ambient = os.clock(), kind == "walk"
	if ambient then
		if (z.soundAt or 0) > now or (z.busyUntil or 0) > now then return end
		kind = if math.random() * 15 < 10 then "groan" else "taunt"
	end
	local group = GROUPS[kind]
	Sounds.play("zombie_" .. group[1] .. math.random(0, group[2] - 1), z.head, 0.7 + math.random() * 0.6)
	z.soundAt, z.busyUntil = now + (if ambient then 3 + math.random() * 4 else 0), now + 2
end
local function damageZombie(model, amount, player, headshot)
	local z = zombies[model]
	if not z then return end
	z.health -= amount
	local d = data[player]
	if z.health > 0 then
		d.points += Rules.POINTS_HIT
	else
		d.points += Rules.POINTS_KILL_TORSO
		zombies[model] = nil
		-- an unseen stand-in keeps the death sounds playing after the body is gone
		local ghost = make("Part", { CFrame = z.head.CFrame, Anchored = true, CanCollide = false,
			CanQuery = false, Transparency = 1, Parent = workspace })
		game:GetService("Debris"):AddItem(ghost, 6)
		if headshot then Sounds.play("zombie_headshot", ghost, 0.96 + math.random() * 0.08) end
		z.head = ghost
		voice(z, "death")
		model:Destroy()
	end
end

-- Zombies
local function spawnZombie(current)
	round = current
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
	Sounds.play("zombie_rise", head, 0.96 + math.random() * 0.08)
	zombies[model] = { head = head, stepAt = 0, step = 0, root = root, humanoid = humanoid, window = window, health = Rules.zombieHealth(round),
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
	voice(z, "walk")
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
			Sounds.play("misc_barricade_destroy", z.window.boards[3])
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
			voice(z, "attack")
			player.Character.Humanoid:TakeDamage(Rules.SWIPE_DAMAGE)
		end
	end
end


local accum = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	-- steps on walk frames 5, 8, 12 and 16 at 0.12 s a frame (zombie_core.qc)
	for _, z in zombies do
		local now, v = os.clock(), z.root.AssemblyLinearVelocity
		if now >= z.stepAt and Vector3.new(v.X, 0, v.Z).Magnitude > 1 then
			z.step = z.step % 4 + 1
			z.stepAt = now + ({ 0.36, 0.48, 0.48, 0.6 })[z.step]
			Sounds.play("zombie_s" .. z.step % 2, z.root)
		end
	end
	accum += dt
	if accum < 0.2 then return end
	accum = 0
	for model, zombie in zombies do
		if model.Parent and zombie.humanoid.Health > 0 then
			thinkZombie(zombie, os.clock())
		else
			zombies[model] = nil
			model:Destroy()
		end
	end
end)

return {
	spawn = spawnZombie,
	damage = damageZombie,
	count = function()
		local n = 0
		for _ in zombies do n += 1 end
		return n
	end,
	clear = function()
		for model in zombies do model:Destroy() end
		table.clear(zombies)
	end,
}
end
