local button = script.Parent
local player = game.Players.LocalPlayer

button.MouseButton1Down:Connect(function()
	game.Workspace.Server.Event:FireServer("ClaimDailyBonus")
	button.Visible = false
	player.PlayerGui.UI.HUD.HUDCenter["Daily Bonus"]:TweenPosition(UDim2.new(-3, 0, 10, 0), "Out", "Quad", 0.5)
	task.wait(0.5)
	player.PlayerGui.UI.HUD.HUDCenter["Daily Bonus"].Visible = false
end)
