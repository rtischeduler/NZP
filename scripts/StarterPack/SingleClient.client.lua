player = game.Players.LocalPlayer;
game.ReplicatedStorage.GetClient.OnClientEvent:connect(function(p1, p2, p3, p4, p5, p6, p7, p8, p9)
	if p1 == "TweenGui" then
		player:WaitForChild("PlayerGui");
		wait(2);
		if p2 == true then
			game.SoundService.UI_Sound[p3]:Play();
		end;
		player.PlayerGui.UI[p4]:TweenPosition(UDim2.new(p5, 0, p6, 0), p7, p8, p9);
		player.PlayerGui.UI[p4].Position = UDim2.new(p5, 0, p6, 0);
	end;
	if p1 == "OtherShop" then
		if p2 == "VipShop" then
			player.PlayerGui.UI.Shop[p2].Visible = true;
		end;
		if p2 == "DiscountShop" then
			player.PlayerGui.UI.Shop[p2].Visible = true;
		end;
	end;
	if p1 == "SaveError" then
		player.PlayerGui:WaitForChild("UI").HUD.HUDCenter.Error.Visible = true;
	end;
	if p1 == "WeatherStatement" and player:FindFirstChild("PlayerGui") then
		player.PlayerGui.UI.Weather.News.RP.Statement.Text = p2;
		if p3 == true then
			player.PlayerGui.UI.Weather.News.RP.Statement.TextColor3 = Color3.new(1, 0.2784313725490196, 0.2901960784313726);
		end;
		if p3 == false then
			player.PlayerGui.UI.Weather.News.RP.Statement.TextColor3 = Color3.new(1, 1, 4.636363636363637);
		end;
		player.PlayerGui.UI.Weather.News.WeatherType.Text.Text = p4;
	end;
	if p1 == "TimeLeft" then
		if p2 == true then
			player.PlayerGui.UI.Weather.TimeLeft:TweenPosition(UDim2.new(0.24, 0, 1, 0), "Out", "Quad", 1);
		end;
		if p2 == false then
			player.PlayerGui.UI.Weather.TimeLeft:TweenPosition(UDim2.new(0.24, 0, 0, 0), "Out", "Quad", 1);
		end;
		player.PlayerGui.UI.Weather.TimeLeft.BG.Time.Text = p3;
	end;
	if p1 == "Survived" then
		if p2 == true then
			player.PlayerGui.UI.HUD.HUDCenter.Survived.Visible = true;
			player.PlayerGui.UI.HUD.HUDCenter.Survived:TweenPosition(UDim2.new(-4, 0, 2, 0), "Out", "Quad", 2);
			player.PlayerGui.UI.HUD.HUDCenter.Survived.Amount.Text = "+ " .. p3 .. " Coins!";
			game.SoundService.UI_Sound.VictoryJingle:Play();
			game.Lighting.Blur.Enabled = true;
			wait(7);
			player.PlayerGui.UI.HUD.HUDCenter.Survived.Visible = false;
			player.PlayerGui.UI.HUD.HUDCenter.Survived:TweenPosition(UDim2.new(-4, 0, 10, 0), "Out", "Quad", 2);
			game.Lighting.Blur.Enabled = false;
		end;
		if p2 == false then

		end;
	end;
	if p1 == "AddSlot" then
		player.PlayerGui.UI.HUD.HUDCenter.Inventory.Body.Upgrades.BuyTwoSlot.Visible = false;
		player.PlayerGui.UI.HUD.HUDCenter.Inventory.Body.Upgrades.Equipped2.Visible = true;
	end;
	if p1 == "MapSpecial" and p2 == true and p4 == "2xPoints" then
		player.PlayerGui.UI.MapVote["Map" .. p3].Special.Image = "rbxassetid://969679696";
		player.PlayerGui.UI.MapVote["Map" .. p3].Special.Visible = true;
	end;
	if p1 == "UIMessage" and player:FindFirstChild("PlayerGui") then
		if p4 == true then
			player.PlayerGui.UI[p2].Visible = true;
		end;
		if p4 == false then
			player.PlayerGui.UI[p2].Visible = false;
		end;
		player.PlayerGui.UI[p2].Text.Text = p3;
		if p5 == true then
			game.SoundService.UI_Sound[p6]:Play();
		end;
	end;
	if p1 == "SoundPlay" then
		if p2 == true then
			game.SoundService.UI_Sound[p3]:Play();
		end;
		if p2 == false then
			game.SoundService.UI_Sound[p3]:Stop();
		end;
	end;
	if p1 == "MusicPlay" then
		if p2 == true and p3 == true and p5 == false then
			game.SoundService.Music.Intermission[p4.Name]:Play();
		end;
		if p2 == false and p3 == true and p5 == false then
			for v1 = 1, 10 do
				wait(0.1);
				game.SoundService.Music.Intermission[p4.Name].Volume = game.SoundService.Music.Intermission[p4.Name].Volume - 0.1;
			end;
			game.SoundService.Music.Intermission[p4.Name]:Stop();
			game.SoundService.Music.Intermission[p4.Name].Volume = 1;
		end;
		if p2 == true and p3 == false and p5 == false then
			if p6 == true then
				game.SoundService.Music.Destruction.Normal[p4.Name]:Play();
			else
				game.SoundService.Music.Destruction[p4.Name]:Play();
			end;
		end;
		if p2 == false and p3 == false and p5 == false then
			if p6 == true then
				for v2 = 1, 10 do
					wait(0.1);
					game.SoundService.Music.Destruction.Normal[p4.Name].Volume = game.SoundService.Music.Destruction.Normal[p4.Name].Volume - 0.1;
				end;
				game.SoundService.Music.Destruction.Normal[p4.Name]:Stop();
				game.SoundService.Music.Destruction.Normal[p4.Name].Volume = 1;
			else
				for v3 = 1, 10 do
					wait(0.1);
					game.SoundService.Music.Destruction[p4.Name].Volume = game.SoundService.Music.Destruction[p4.Name].Volume - 0.1;
				end;
				game.SoundService.Music.Destruction[p4.Name]:Stop();
				game.SoundService.Music.Destruction[p4.Name].Volume = 1;
			end;
		end;
		if p2 == true and p3 == false and p5 == true then
			game.SoundService.Music.EndMusic[p4.Name]:Play();
		end;
		if p2 == false and p3 == false and p5 == true then
			game.SoundService.Music.EndMusic[p4.Name]:Stop();
		end;
	end;
	if p1 == "LobbyMusic" then
		if p2 == true then
			local v4 = player.PlayerGui.Sounds.LobbyMusic:GetChildren();
			for v5 = 1, #v4 do
				v4[v5]:Stop();
			end;
		end;
		if p2 == false then
			local v6 = player.PlayerGui.Sounds.LobbyMusic:GetChildren();
			for v7 = 1, #v6 do
				v6[v7]:Stop();
			end;
		end;
	end;
	if p1 == "PurchasedMoney" then
		player.PlayerGui.UI.Popups.DevPurchase.Visible = true;
		player.PlayerGui.UI.Popups.DevPurchase.Header.Text = "Purchased:";
		player.PlayerGui.UI.Popups.DevPurchase.Amount.Text = "+" .. p2 .. " Coins!";
		player.PlayerGui.UI.Popups.DevPurchase:TweenPosition(UDim2.new(0.9, 0, 0.5, 0), "Out", "Quad", 0.5, true);
		game.SoundService.UI_Sound.DevProductBought:Play();
		wait(3);
		player.PlayerGui.UI.Popups.DevPurchase:TweenPosition(UDim2.new(1, 0, 0.5, 0), "Out", "Quad", 0.5, true);
		wait(0.5);
		player.PlayerGui.UI.Popups.DevPurchase.Visible = false;
	end;
	if p1 == "NewGamemode" and player:FindFirstChild("PlayerGui") then
		player.PlayerGui.UI.Gamemode.Gamemode.Image = p2.Decal.Value;
		if p3 == true then
			player.PlayerGui.UI.Gamemode.Visible = true;
			player.PlayerGui.UI.Gamemode.Position = UDim2.new(0.5, 0, 0.5, 0);
			player.PlayerGui.UI.Gamemode.Size = UDim2.new(0, 0, 0, 0);
			player.PlayerGui.UI.Gamemode:TweenSizeAndPosition(UDim2.new(0.4, 0, 0.2, 0), UDim2.new(0.3, 0, 0.45, 0), "Out", "Bounce", 0.5);
			player.PlayerGui.UI.Gamemode.Rotate.Disabled = false;
			wait(0.5);
			player.PlayerGui.UI.Gamemode.Rotate.Disabled = true;
			game.SoundService.UI_Sound.NewGamemode:Play();
		end;
		if p3 == false then
			player.PlayerGui.UI.Gamemode:TweenSizeAndPosition(UDim2.new(0, 0, 0, 0), UDim2.new(0.5, 0, 0.5, 0), "Out", "Bounce", 0.5);
			wait(0.5);
			player.PlayerGui.UI.Gamemode.Visible = true;
			player.PlayerGui.UI.Gamemode.Position = UDim2.new(0.5, 0, 0.5, 0);
			player.PlayerGui.UI.Gamemode.Size = UDim2.new(0, 0, 0, 0);
			player.PlayerGui.UI.Gamemode.Gamemode.Image = "";
		end;
	end;
	if p1 == "NewMap" then
		local l__Decal__8 = p2.Decal;
		if player:FindFirstChild("PlayerGui") then
			player.PlayerGui.UI.Map.MapDecal.Image = game.ReplicatedStorage.Maps[p2].MapInfo.Decal.Value;
			player.PlayerGui.UI.Map.MapName.Text = p2;
			if p3 == true then
				if p4 == true then
					player.PlayerGui.UI.Map.Special.Visible = true;
					if p5 == "2xPoints" then
						player.PlayerGui.UI.Map.Special.Image = "rbxassetid://969679696";
					end;
				else
					player.PlayerGui.UI.Map.Special.Visible = false;
				end;
				player.PlayerGui.UI.Map.Visible = true;
				player.PlayerGui.UI.Map.Position = UDim2.new(0.5, 0, 0.5, 0);
				player.PlayerGui.UI.Map.Size = UDim2.new(0, 0, 0, 0);
				player.PlayerGui.UI.Map:TweenSizeAndPosition(UDim2.new(0.4, 0, 0.35, 0), UDim2.new(0.3, 0, 0.35, 0), "Out", "Bounce", 0.5);
				player.PlayerGui.UI.Map.Rotate.Disabled = false;
				wait(0.5);
				player.PlayerGui.UI.Map.Rotate.Disabled = true;
				game.SoundService.UI_Sound.NewGamemode:Play();
			end;
			if p3 == false then
				player.PlayerGui.UI.Map:TweenSizeAndPosition(UDim2.new(0, 0, 0, 0), UDim2.new(0.5, 0, 0.5, 0), "Out", "Bounce", 0.5);
				wait(0.5);
				player.PlayerGui.UI.Map.Visible = true;
				player.PlayerGui.UI.Map.Position = UDim2.new(0.5, 0, 0.5, 0);
				player.PlayerGui.UI.Map.Size = UDim2.new(0, 0, 0, 0);
				player.PlayerGui.UI.Map.MapDecal.Image = " ";
			end;
		end;
	end;
	if p1 == "Session" then
		if p2 == true then
			player.PlayerEvents.Client.InSession.Value = true;
		end;
		if p2 == false then
			player.PlayerEvents.Client.InSession.Value = false;
		end;
	end;
	if p1 == "Warning" then
		if p2 == true then
			player.PlayerGui.UI.Warning.Visible = true;
		end;
		if p2 == false then
			player.PlayerGui.UI.Warning.Visible = false;
		end;
	end;
	if p1 == "MapSelections" then
		player.PlayerGui.UI.MapVote.Map1.TextLabel.Text = p2;
		player.PlayerGui.UI.MapVote.Map1.MapImage.Image = p3.Value;
		player.PlayerGui.UI.MapVote.Map2.TextLabel.Text = p4;
		player.PlayerGui.UI.MapVote.Map2.MapImage.Image = p5.Value;
		player.PlayerGui.UI.MapVote.Map3.TextLabel.Text = p6;
		player.PlayerGui.UI.MapVote.Map3.MapImage.Image = p7.Value;
	end;
	if p1 == "Reward" then
		if p2 == true then
			player.PlayerGui.UI.HUD.HUDCenter["Daily Bonus"].Amount.Text = "+400 coins for being PREMIUM today!";
		end;
		if p2 == false then
			player.PlayerGui.UI.HUD.HUDCenter["Daily Bonus"].Amount.Text = "+200 coins for playing today!";
		end;
		player.PlayerGui.UI.HUD.HUDCenter["Daily Bonus"].Visible = true;
		player.PlayerGui.UI.HUD.HUDCenter["Daily Bonus"]:TweenPosition(UDim2.new(-3, 0, 3, 0), "Out", "Quad", 0.5);
	end;
	if p1 == "OfferBought" then
		player.PlayerGui.UI.HUD.HUDCenter[p2].Offer.Visible = false;
	end;
	if p1 == "RoundResults" then
		if p2 == false then
			player.PlayerGui.UI.Results.Visible = false;
		end;
		if p2 == true then
			local l__Results__9 = player.PlayerGui.UI.Results;
			startposx = 0.1;
			startposy = 0.01;
			local l__SurvivorTemplate__10 = l__Results__9.Survivors.SurvivorTemplate;
			l__Results__9.Visible = true;
			local v11 = game.Players:GetChildren();
			for v12 = 1, #v11 do
				if v11[v12]:FindFirstChild("survived") and v11[v12].survived.Value == true then
					local v13 = l__SurvivorTemplate__10:Clone();
					v13.Parent = l__SurvivorTemplate__10.Parent;
					v13.Visible = true;
					v13.Survivor_Name.Text = v11[v12].Name;
					v13.Points.Text = "+100 Coins";
					v13.Position = UDim2.new(0.1, 0, startposy, 0);
					startposx = startposx + 0.8;
					startposy = startposy + 0.05;
					if v11[v12]:FindFirstChild("isVIP") and v11[v12].isVIP.Value then
						v13.Points.Text = "+200 Coins";
					end;
					if v11[v12]:FindFirstChild("isVIP") then
						v13.VIP.Visible = true;
					end;
				end;
			end;
		end;
	end;
end);
