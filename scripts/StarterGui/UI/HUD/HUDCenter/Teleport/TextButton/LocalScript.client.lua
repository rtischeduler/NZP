local button = script.Parent
local serverEvent = workspace:WaitForChild("Game"):WaitForChild("Signals"):WaitForChild("Event")

button.MouseButton1Click:Connect(function()
	serverEvent:FireServer("EquipAndTeleport")
	button.Parent.Visible = false
end)
