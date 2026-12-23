

local meteorTemplate = game.ReplicatedStorage:FindFirstChild("Meteor")

if not meteorTemplate then
	warn("[Meteors] No Meteor template found in ReplicatedStorage — cannot spawn meteors.")
	return
end

local emitter = script.Parent

local SPAWN_INTERVAL = 5 
local FALL_SPEED = 150 

while true do
	task.wait(SPAWN_INTERVAL)

	local meteor = meteorTemplate:Clone()

	
	local offsetX = (math.random() - 0.5) * emitter.Size.X
	local offsetZ = (math.random() - 0.5) * emitter.Size.Z
	local spawnCFrame = emitter.CFrame * CFrame.new(offsetX, 0, offsetZ)

	meteor.CFrame = spawnCFrame
	meteor.Parent = workspace

	
	meteor.AssemblyLinearVelocity = Vector3.new(0, -FALL_SPEED, 0)
end
