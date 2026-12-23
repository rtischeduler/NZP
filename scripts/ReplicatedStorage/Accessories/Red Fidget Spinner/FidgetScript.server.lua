local Tool = script.Parent
local Handle = Tool:WaitForChild("Handle")
local Mesh = Handle:WaitForChild("Mesh")
local SpinEvent = Tool:WaitForChild("Spin")

local spinning = false
local spinThread = nil

SpinEvent.OnServerEvent:Connect(function(player)
	if player.Character ~= Tool.Parent then
		return
	end

	if spinning then
		spinning = false
		return
	end

	spinning = true
	spinThread = task.spawn(function()
		local angle = 0
		while spinning do
			angle = (angle + 25) % 360
			Mesh.Offset = Vector3.new()
			local r = math.rad(angle)
			
			Mesh.Rotation = Vector3.new(0, angle, 0)
			task.wait(0.03)
		end
	end)
end)

Tool.Unequipped:Connect(function()
	spinning = false
end)
