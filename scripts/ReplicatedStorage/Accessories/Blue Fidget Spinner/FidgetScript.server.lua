local Tool = script.Parent
local Handle = Tool:WaitForChild("Handle")
local Mesh = Handle:WaitForChild("Mesh")
local SpinEvent = Tool:WaitForChild("Spin")

local spinning = false

SpinEvent.OnServerEvent:Connect(function(player)
	if player.Character ~= Tool.Parent then
		return
	end

	if spinning then
		spinning = false
		return
	end

	spinning = true
	task.spawn(function()
		local angle = 0
		while spinning do
			angle = (angle + 25) % 360
			Mesh.Rotation = Vector3.new(0, angle, 0)
			task.wait(0.03)
		end
	end)
end)

Tool.Unequipped:Connect(function()
	spinning = false
end)
