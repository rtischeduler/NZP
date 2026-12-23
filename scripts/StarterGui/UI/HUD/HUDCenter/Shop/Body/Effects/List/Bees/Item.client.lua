

id = { 2, 10 };
clicked = false;
owned = false;
button = script.Parent;
button.MouseEnter:connect(function()
	button.ImageColor3 = Color3.new(0.3333333333333333, 0.3333333333333333, 0.3333333333333333);
end);
button.MouseLeave:connect(function()
	button.ImageColor3 = Color3.new(1, 1, 1);
end);
button.MouseButton1Down:connect(function()
	if clicked == false and owned == false then
		clicked = true;
		button.ImageColor3 = Color3.new(1, 1, 1);
		local l__LocalPlayer__1 = game.Players.LocalPlayer;
		local v2 = l__LocalPlayer__1.Inventory.Effects:GetChildren();
		for v3 = 1, #v2 do
			if v2[v3].Value == id[2] then
				return;
			end;
		end;
		if l__LocalPlayer__1.leaderstats.Coins.Value >= 900 then
			owned = true;
			game.Workspace.Game.Signals.Event:FireServer("BuyItem", "Effects", id[1], id[2], -900);
			clicked = false;
			button.Price.Text = "OWNED";
			button.Price.TextColor3 = Color3.new(0.3333333333333333, 0.6666666666666666, 1);
		end;
	end;
end);
