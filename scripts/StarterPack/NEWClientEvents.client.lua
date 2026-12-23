player = game.Players.LocalPlayer;
game.ReplicatedStorage.GetClient.OnClientEvent:connect(function(p1, p2, p3, p4, p5, p6, p7, p8, p9)
	if player.PlayerGui:FindFirstChild("UI") then
		if p1 == "UIMessage" then
			player.PlayerGui.UI.HUD.HUDCenter[p2].Text.Image = "rbxgameasset://Images/" .. p3;
			if p4 == true then
				player.PlayerGui.UI.HUD.HUDCenter[p2]:TweenPosition(UDim2.new(-3.5, 0, 0, 0), "Out", "Bounce", 1);
			else
				player.PlayerGui.UI.HUD.HUDCenter[p2]:TweenPosition(UDim2.new(-3.5, 0, -10, 0), "Out", "Quad", 1);
			end;
		end;
		if p1 == "Fade" then
			if p2 == true then
				player.PlayerGui.UI.Fade.BackgroundTransparency = 1;
				player.PlayerGui.UI.Fade.Visible = true;
				for v1 = 1, 100 do
					player.PlayerGui.UI.Fade.BackgroundTransparency = player.PlayerGui.UI.Fade.BackgroundTransparency - 0.01;
					wait();
				end;
				player.PlayerGui.UI.Fade.BackgroundTransparency = 0;
			else
				player.PlayerGui.UI.Fade.BackgroundTransparency = 0;
				for v2 = 1, 100 do
					player.PlayerGui.UI.Fade.BackgroundTransparency = player.PlayerGui.UI.Fade.BackgroundTransparency + 0.01;
					wait();
				end;
				player.PlayerGui.UI.Fade.BackgroundTransparency = 1;
				player.PlayerGui.UI.Fade.Visible = false;
			end;
		end;
		if p1 == "RoundLoad" then
			if p2 == true then
				local v3 = { "Follow me on Twitter! @1billybob1TV.", "This game is constantly updated! Be ready for updates!", "Enjoy the new update!", "Please report any bugs to 1billybob1.", "Stay indoors during any potential hurricanes...", "You can sprint by holding LEFT SHIFT. This is handy when running from a tornado!", "Want to betray your friends? Spawn bonus disasters in the shop!", "Tornado Alley Ultimate launches Summer 2019! Join the group in the description to be able to play the beta a week early!" };
				player.PlayerGui.UI.HUD.HUDCenter.RoundLoad.Visible = true;
				player.PlayerGui.UI.HUD.HUDCenter.RoundLoad.Body.Message.Text = v3[math.random(1, #v3)];
				player.PlayerGui.UI.HUD.HUDCenter.RoundLoad.Map.MapImage.Image = p3.MapInfo.Decal.Value;
				player.PlayerGui.UI.HUD.HUDCenter.RoundLoad.Map.MapName.Text = p3.MapInfo.MapName.Value;
				player.PlayerGui.UI.HUD.HUDCenter.RoundLoad.Gamemode.GamemodeImage.Image = p4.Decal.Value;
				local v4 = { "Offer_GravityCoil", "Offer_BloxsterPRL" };
				if math.random(1) == 1 then
					player.PlayerGui.UI.HUD.HUDCenter.RoundLoad.Offer.Offer.Image = "rbxgameasset://Images/" .. v4[math.random(1, #v4)];
					player.PlayerGui.UI.HUD.HUDCenter.RoundLoad.Offer.Visible = true;
				end;
			else
				player.PlayerGui.UI.HUD.HUDCenter.RoundLoad.Visible = false;
				player.PlayerGui.UI.HUD.HUDCenter.RoundLoad.Offer.Visible = false;
			end;
		end;
		if p1 == "BonusWarning" then
			player.PlayerGui.UI.HUD.HUDLeft.BonusWarning.Visible = true;
			player.PlayerGui.UI.HUD.HUDLeft.BonusWarning:TweenPosition(UDim2.new(0, 0, 2, 0), "Out", "Quad", 3);
			wait(5);
			player.PlayerGui.UI.HUD.HUDLeft.BonusWarning:TweenPosition(UDim2.new(-5, 0, 2, 0), "Out", "Quad", 3);
			wait(4);
			player.PlayerGui.UI.HUD.HUDLeft.BonusWarning.Visible = true;
		end;
		if p1 == "OfferBought" then
			player.PlayerGui.UI.HUD.HUDCenter[p2].Offer.Visible = false;
		end;
		if p1 == "Clock" and p2 == true then
			player.PlayerGui.UI.HUD.HUDCenter.Clock.Visible = true;
			player.PlayerGui.UI.HUD.HUDCenter.Clock.Clock.Text = p3;
			if p4 == true then
				game.SoundService.UI_Sound.Boom:Play();
			end;
		end;
		if p1 == "AddSlot" then
			player.PlayerGui.UI.HUD.HUDCenter.Inventory.Body.Upgrades.BuyTwoSlot.Visible = false;
			player.PlayerGui.UI.HUD.HUDCenter.Inventory.Body.Upgrades.Equipped2.Visible = true;
		end;
		if p1 == "MapVote" then

		end;
	end;
end);
