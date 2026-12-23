

button = script.Parent;
button.MouseEnter:connect(function()
	button.ImageColor3 = Color3.new(0.3333333333333333, 0.3333333333333333, 0.3333333333333333);
end);
button.MouseLeave:connect(function()
	button.ImageColor3 = Color3.new(1, 1, 1);
end);
button.MouseButton1Down:connect(function()
	button.ImageColor3 = Color3.new(1, 1, 1);
	if game.Players.LocalPlayer.Inventory:FindFirstChild("Equipped_Effect") then
		game.Workspace.Game.Signals.Event:FireServer("EquipAsset", "Effect", script.Parent.Name);
	end;
end);
