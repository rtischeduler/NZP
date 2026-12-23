

list = script.Parent;
buymore = list.BuyMore;
equippedbox1 = script.Parent.Parent.Equipped;
ids = game.ReplicatedStorage.Database.Effects:GetChildren();
player = game.Players.LocalPlayer;
while true do
	wait();
	if player.Character ~= nil then
		break;
	end;
end;
function LoadItems()
	if player.Inventory.Equipped_Effect.Value ~= "" then
		equippedbox1.Image = script.Parent[player.Inventory.Equipped_Effect.Value].Image;
	end;
	local v1 = nil;
	local v2, v3, v4 = ipairs(player.Inventory.Effects:GetChildren());
	while true do
		local v5, v6 = v2(v3, v4);
		if v5 then

		else
			break;
		end;
		v4 = v5;
		local v7, v8, v9 = pairs(ids);
		while true do
			local v10, v11 = v7(v8, v9);
			if v10 then

			else
				break;
			end;
			v9 = v10;
			if v11.Value == v6.Value then
				if v6.Name == "2" then
					list[v11.Name].Visible = true;
					if v1 ~= nil then
						if 0.7 <= math.floor(v1.Position.X.Scale + 0.5) then
							list[v11.Name].Position = UDim2.new(0.01, 0, v1.Position.Y.Scale + 0.11, 0);
						else
							list[v11.Name].Position = UDim2.new(v1.Position.X.Scale + 0.34, 0, v1.Position.Y.Scale, 0);
						end;
					else
						list[v11.Name].Position = UDim2.new(0.01, 0, 0.01, 0);
					end;
					v1 = list[v11.Name];
				end;
			end;		
		end;	
	end;
	if v1 ~= nil then

	else
		buymore.Position = UDim2.new(0.01, 0, 0.01, 0);
		return;
	end;
	if 0.7 <= math.floor(v1.Position.X.Scale + 0.5) then
		buymore.Position = UDim2.new(0.01, 0, v1.Position.Y.Scale + 0.11, 0);
		return;
	end;
	buymore.Position = UDim2.new(v1.Position.X.Scale + 0.34, 0, v1.Position.Y.Scale, 0);
end;
player:WaitForChild("Inventory"):WaitForChild("Effects").ChildAdded:connect(function()
	LoadItems();
end);
player.Inventory.Equipped_Effect.Changed:connect(function()
	if player.Inventory.Equipped_Effect.Value ~= "" then
		equippedbox1.Image = script.Parent[player.Inventory.Equipped_Effect.Value].Image;
	end;
end);
LoadItems();
