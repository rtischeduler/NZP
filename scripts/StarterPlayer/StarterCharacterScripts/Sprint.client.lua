player = game.Players.LocalPlayer;
function onKeyPress(p1, p2, p3)
	if p1 == "Sprint" then
		if p2 == Enum.UserInputState.Begin then
			if player.Inventory.Equipped_Upgrade.Value ~= "Speed Demon" then
				if player.Inventory.Equipped_Upgrade2.Value == "Speed Demon" then
					if player.Character.InLobby.Value == false then
						player.Character.Humanoid.WalkSpeed = 39;
					else
						player.Character.Humanoid.WalkSpeed = 23;
					end;
				else
					player.Character.Humanoid.WalkSpeed = 23;
				end;
			elseif player.Character.InLobby.Value == false then
				player.Character.Humanoid.WalkSpeed = 39;
			else
				player.Character.Humanoid.WalkSpeed = 23;
			end;
		end;
		if p2 == Enum.UserInputState.End then
			if player.Inventory.Equipped_Upgrade.Value ~= "Speed Demon" then
				if player.Inventory.Equipped_Upgrade2.Value == "Speed Demon" then
					if player.Character.InLobby.Value == false then
						player.Character.Humanoid.WalkSpeed = 32;
						return;
					end;
				end;
			elseif player.Character.InLobby.Value == false then
				player.Character.Humanoid.WalkSpeed = 32;
				return;
			end;
			player.Character.Humanoid.WalkSpeed = 16;
		end;
	end;
end;
game:GetService("ContextActionService"):BindActionToInputTypes("Sprint", onKeyPress, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL2);
game:GetService("ContextActionService"):SetTitle("Sprint", "Sprint");
game:GetService("ContextActionService"):SetPosition("Sprint", UDim2.new(0.55, 0, 0.2, 0));

