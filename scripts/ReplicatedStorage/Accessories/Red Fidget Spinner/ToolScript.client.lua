local Tool = script.Parent
local SpinEvent = Tool:WaitForChild("Spin")

Tool.Activated:Connect(function()
	SpinEvent:FireServer()
end)