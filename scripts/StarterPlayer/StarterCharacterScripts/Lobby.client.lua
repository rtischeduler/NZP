player = game.Players.LocalPlayer;
while true do
	wait();
	if player.Character ~= nil then
		break;
	end;
end;
wait(2);
game.Lighting.Blur.Enabled = false;
if game.Workspace.Game.Signals.InSession.Value == true and player.Character.InLobby.Value == true then
	player.PlayerGui.UI.HUD.HUDCenter.Teleport.Visible = true;
	player.PlayerGui.UI.HUD.HUDCenter.Teleport:TweenPosition(UDim2.new(-2, 0, 1.5, 0), "In", "Bounce", 2);
	player.PlayerGui.UI.HUD.HUDCenter.Teleport.Position = UDim2.new(-2, 0, 1.5, 0);
end;
