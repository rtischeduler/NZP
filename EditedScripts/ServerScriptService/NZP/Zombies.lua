--!nonstrict
-- GPL-2.0-or-later. Ported from nzp-team/quakec (c) NZ:P Team; modified for Roblox.
return function(Rules, World, data, isAlive)
local make, map, windows = World.make, World.map, World.windows
local zombies = {}
local round = 1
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


local accum = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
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
