


local zombieTemplate = game.ReplicatedStorage:FindFirstChild("Zombie")

local emitter = script.Parent
local spawners = emitter.Parent

local SPAWN_INTERVAL = 5 


local emitters = {}
for _, child in spawners:GetChildren() do
	if child.Name == "Emitter" and child:IsA("BasePart") then
		table.insert(emitters, child)
	end
end

local myIndex = table.find(emitters, emitter)

if not zombieTemplate then
	warn("[Storm] No Zombie template found in ReplicatedStorage — cannot spawn zombies.")
	return
end

if not myIndex then
	warn("[Storm] Could not determine this Emitter's index.")
	return
end

while true do
	task.wait(SPAWN_INTERVAL)

	
	local chosenIndex = math.random(1, #emitters)
	if chosenIndex == myIndex then
		local chosenEmitter = emitters[chosenIndex]

		local zombie = zombieTemplate:Clone()
		zombie:PivotTo(chosenEmitter.CFrame + Vector3.new(0, 2, 0))
		zombie.Parent = workspace
	end
end
