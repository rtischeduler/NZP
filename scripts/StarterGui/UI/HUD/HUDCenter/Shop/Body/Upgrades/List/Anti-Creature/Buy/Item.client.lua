

id = { 3, 4 };
clicked = false;
owned = false;
button = script.Parent;
button.MouseEnter:connect(function()

end);
button.MouseLeave:connect(function()

end);
button.MouseButton1Down:connect(function()
	if clicked == false and owned == false then
		clicked = true;
		local l__LocalPlayer__1 = game.Players.LocalPlayer;
		local v2 = l__LocalPlayer__1.Inventory.Upgrades:GetChildren();
		for v3 = 1, #v2 do
			if v2[v3].Value == id[2] then
				return;
			end;
		end;
		if l__LocalPlayer__1.leaderstats.Coins.Value >= 1000 then
			owned = true;
			game.Workspace.Game.Signals.Event:FireServer("BuyItem", "Upgrades", id[1], id[2], -1000);
			clicked = false;
			script.Parent.Parent.Price.Text = "OWNED";
			script.Parent.Parent.Price.TextColor3 = Color3.new(0.3333333333333333, 0.6666666666666666, 1);
		end;
	end;
end);
