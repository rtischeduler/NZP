

server = game.Workspace.Game.Signals.Event;
button = script.Parent;
button.MouseButton1Click:connect(function()
	if button.Image ~= "http://www.roblox.com/asset/?id=935067437" then
		server:FireServer("UnEquipAsset", "Accessory2");
		button.Image = "http://www.roblox.com/asset/?id=935067437";
	end;
end);
