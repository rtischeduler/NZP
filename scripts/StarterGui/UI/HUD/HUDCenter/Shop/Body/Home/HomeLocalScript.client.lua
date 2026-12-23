gui = script.Parent.Parent.Parent;
player = game.Players.LocalPlayer;
homegui = script.Parent;
buycoinsgui = script.Parent.Parent.BuyCoins;
accessoriesgui = script.Parent.Parent.Accessories;
effectsgui = script.Parent.Parent.Effects;
bonusdisastersgui = script.Parent.Parent.BonusDisasters;
upgradesgui = script.Parent.Parent.Upgrades;
upgrademegui = script.Parent.Parent.UpgradeMe;
coins = script.Parent.BuyCoins;
upgrademe = script.Parent.UpgradeMe;
bonus = script.Parent.Bonus;
effects = script.Parent.Effects;
upgrades = script.Parent.Upgrades;
accessories = script.Parent.Accessories;
upgrades = script.Parent.Upgrades;
exit = script.Parent.Parent.Parent.Exit;
coins.MouseEnter:connect(function()
	coins.ImageColor3 = Color3.new(0.3333333333333333, 0.3333333333333333, 0.3333333333333333);
end);
coins.MouseLeave:connect(function()
	coins.ImageColor3 = Color3.new(1, 1, 1);
end);
upgrademe.MouseEnter:connect(function()
	upgrademe.ImageColor3 = Color3.new(0.3333333333333333, 0.3333333333333333, 0.3333333333333333);
end);
upgrademe.MouseLeave:connect(function()
	upgrademe.ImageColor3 = Color3.new(1, 1, 1);
end);
upgrademe.MouseButton1Click:connect(function()
	game.SoundService.UI_Sound.Click:Play();
	homegui:TweenPosition(UDim2.new(1, 0, 0, 0), "Out", "Quad", 0.5, false);
	upgrademe.ImageColor3 = Color3.new(1, 1, 1);
	upgrademegui.Position = UDim2.new(-1, 0, 0, 0);
	upgrademegui.Visible = true;
	upgrademegui:TweenPosition(UDim2.new(0, 0, 0, 0), "Out", "Quad", 0.5, false);
	wait(0.5);
	homegui.Visible = false;
	homegui.Position = UDim2.new(0, 0, 0, 0);
end);
coins.MouseButton1Click:connect(function()
	game.SoundService.UI_Sound.Click:Play();
	homegui:TweenPosition(UDim2.new(1, 0, 0, 0), "Out", "Quad", 0.5, false);
	coins.ImageColor3 = Color3.new(1, 1, 1);
	buycoinsgui.Position = UDim2.new(-1, 0, 0, 0);
	buycoinsgui.Visible = true;
	buycoinsgui:TweenPosition(UDim2.new(0, 0, 0, 0), "Out", "Quad", 0.5, false);
	wait(0.5);
	homegui.Visible = false;
	homegui.Position = UDim2.new(0, 0, 0, 0);
end);
bonus.MouseEnter:connect(function()
	bonus.ImageColor3 = Color3.new(0.3333333333333333, 0.3333333333333333, 0.3333333333333333);
end);
bonus.MouseLeave:connect(function()
	bonus.ImageColor3 = Color3.new(1, 1, 1);
end);
bonus.MouseButton1Click:connect(function()
	game.SoundService.UI_Sound.Click:Play();
	homegui:TweenPosition(UDim2.new(0, 0, -1, 0), "Out", "Quad", 0.5, false);
	bonus.ImageColor3 = Color3.new(1, 1, 1);
	bonusdisastersgui.Position = UDim2.new(0, 0, 1, 0);
	bonusdisastersgui.Visible = true;
	bonusdisastersgui:TweenPosition(UDim2.new(0, 0, 0, 0), "Out", "Quad", 0.5, false);
	wait(0.5);
	homegui.Visible = false;
	homegui.Position = UDim2.new(0, 0, 0, 0);
end);
effects.MouseEnter:connect(function()
	effects.ImageColor3 = Color3.new(0.3333333333333333, 0.3333333333333333, 0.3333333333333333);
end);
effects.MouseLeave:connect(function()
	effects.ImageColor3 = Color3.new(1, 1, 1);
end);
effects.MouseButton1Click:connect(function()
	game.SoundService.UI_Sound.Click:Play();
	homegui:TweenPosition(UDim2.new(0, 0, 1, 0), "Out", "Quad", 0.5, false);
	effects.ImageColor3 = Color3.new(1, 1, 1);
	effectsgui.Position = UDim2.new(0, 0, -1, 0);
	effectsgui.Visible = true;
	local l__List__1 = effectsgui.List;
	local v2 = player.Inventory.Effects:GetChildren();
	local v3 = game.ReplicatedStorage.Database.Effects:GetChildren();
	for v4, v5 in ipairs(player.Inventory.Effects:GetChildren()) do
		for v6, v7 in pairs(v3) do
			if v7.Value == v5.Value and v5.Name == "2" then
				l__List__1[v7.Name].Price.Text = "OWNED";
				l__List__1[v7.Name].Price.TextColor3 = Color3.new(0.3333333333333333, 0.6666666666666666, 1);
			end;
		end;
	end;
	effectsgui:TweenPosition(UDim2.new(0, 0, 0, 0), "Out", "Quad", 0.5, false);
	wait(0.5);
	homegui.Visible = false;
	homegui.Position = UDim2.new(0, 0, 0, 0);
end);
upgrades.MouseEnter:connect(function()
	upgrades.ImageColor3 = Color3.new(0.3333333333333333, 0.3333333333333333, 0.3333333333333333);
end);
upgrades.MouseLeave:connect(function()
	upgrades.ImageColor3 = Color3.new(1, 1, 1);
end);
upgrades.MouseButton1Click:connect(function()
	game.SoundService.UI_Sound.Click:Play();
	homegui:TweenPosition(UDim2.new(0, 0, 1, 0), "Out", "Quad", 0.5, false);
	upgrades.ImageColor3 = Color3.new(1, 1, 1);
	upgradesgui.Position = UDim2.new(0, 0, -1, 0);
	upgradesgui.Visible = true;
	local l__List__8 = upgradesgui.List;
	local v9 = player.Inventory.Upgrades:GetChildren();
	local v10 = game.ReplicatedStorage.Database.Upgrades:GetChildren();
	for v11, v12 in ipairs(player.Inventory.Upgrades:GetChildren()) do
		for v13, v14 in pairs(v10) do
			if v14.Value == v12.Value and v12.Name == "3" then
				l__List__8[v14.Name].Price.Text = "OWNED";
				l__List__8[v14.Name].Price.TextColor3 = Color3.new(0.3333333333333333, 0.6666666666666666, 1);
			end;
		end;
	end;
	upgradesgui:TweenPosition(UDim2.new(0, 0, 0, 0), "Out", "Quad", 0.5, false);
	wait(0.5);
	homegui.Visible = false;
	homegui.Position = UDim2.new(0, 0, 0, 0);
end);
accessories.MouseEnter:connect(function()
	accessories.ImageColor3 = Color3.new(0.3333333333333333, 0.3333333333333333, 0.3333333333333333);
end);
accessories.MouseLeave:connect(function()
	accessories.ImageColor3 = Color3.new(1, 1, 1);
end);
accessories.MouseButton1Click:connect(function()
	game.SoundService.UI_Sound.Click:Play();
	homegui:TweenPosition(UDim2.new(0, 0, 1, 0), "Out", "Quad", 0.5, false);
	accessories.ImageColor3 = Color3.new(1, 1, 1);
	accessoriesgui.Position = UDim2.new(0, 0, -1, 0);
	accessoriesgui.Visible = true;
	local l__List__15 = accessoriesgui.List;
	local v16 = player.Inventory.Accessories:GetChildren();
	local v17 = game.ReplicatedStorage.Database.Accessories:GetChildren();
	for v18, v19 in ipairs(player.Inventory.Accessories:GetChildren()) do
		for v20, v21 in pairs(v17) do
			if v21.Value ~= 15 and v21.Value == v19.Value and v19.Name == "1" then
				l__List__15[v21.Name].Price.Text = "OWNED";
				l__List__15[v21.Name].Price.TextColor3 = Color3.new(0.3333333333333333, 0.6666666666666666, 1);
			end;
		end;
	end;
	accessoriesgui:TweenPosition(UDim2.new(0, 0, 0, 0), "Out", "Quad", 0.5, false);
	wait(0.5);
	homegui.Visible = false;
	homegui.Position = UDim2.new(0, 0, 0, 0);
end);
exit.MouseButton1Click:connect(function()
	game.SoundService.UI_Sound.Click:Play();
	gui:TweenPosition(UDim2.new(-4, 0, 10, 0), "Out", "Quad", 0.3, true);
end);
