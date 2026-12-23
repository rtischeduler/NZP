

player = game.Players.LocalPlayer;
redbutton = game.Workspace.LightControl.SurfaceGui.Frame.Red;
bluebutton = game.Workspace.LightControl.SurfaceGui.Frame.Blue;
greenbutton = game.Workspace.LightControl.SurfaceGui.Frame.Green;
purplebutton = game.Workspace.LightControl.SurfaceGui.Frame.Purple;
yellowbutton = game.Workspace.LightControl.SurfaceGui.Frame.Yellow;
whitebutton = game.Workspace.LightControl.SurfaceGui.Frame.White;
particlecolor = game.Workspace.LightControl.ParticleColor;
teleport = game.Workspace.UltimateAdvert.SurfaceGui.Frame.Teleport;
local l__TeleportService__1 = game:GetService("TeleportService");
teleport.MouseButton1Click:Connect(function()
	l__TeleportService__1:Teleport(2313058949, player);
end);
redbutton.MouseButton1Click:Connect(function()
	game.Workspace.Game.Signals.Event:FireServer("ChangeLobbyLight", Color3.new(1, 0, 0))
end)
bluebutton.MouseButton1Click:Connect(function()
	game.Workspace.Game.Signals.Event:FireServer("ChangeLobbyLight", Color3.new(0.2627450980392157, 0.8431372549019608, 1))
end)
greenbutton.MouseButton1Click:Connect(function()
	game.Workspace.Game.Signals.Event:FireServer("ChangeLobbyLight", Color3.new(0, 1, 0.4))
end)
purplebutton.MouseButton1Click:Connect(function()
	game.Workspace.Game.Signals.Event:FireServer("ChangeLobbyLight", Color3.new(1, 0.3333333333333333, 1))
end)
yellowbutton.MouseButton1Click:Connect(function()
	game.Workspace.Game.Signals.Event:FireServer("ChangeLobbyLight", Color3.new(0.9176470588235294, 1, 0))
end)
whitebutton.MouseButton1Click:Connect(function()
	game.Workspace.Game.Signals.Event:FireServer("ChangeLobbyLight", Color3.new(1, 1, 1))
end)
