

inventory = script.Parent.Inventory;
shop = script.Parent.Shop;
shopui = script.Parent.Parent.Parent.HUDCenter.Shop;
inventoryui = script.Parent.Parent.Parent.HUDCenter.Inventory;
shop.MouseEnter:connect(function()
	shop.Title:TweenPosition(UDim2.new(0.9, 0, 0, 0), "Out", "Quad", 0.3, true);
end);
shop.MouseLeave:connect(function()
	shop.Title:TweenPosition(UDim2.new(0.1, 0, 0, 0), "Out", "Quad", 0.3, true);
end);
shop.MouseButton1Click:connect(function()
	shopui:TweenPosition(UDim2.new(-4, 0, 3, 0), "Out", "Quad", 0.3, true);
	game.SoundService.UI_Sound.Click:Play();
end);
inventory.MouseEnter:connect(function()
	inventory.Title:TweenPosition(UDim2.new(0.93, 0, 0, 0), "Out", "Quad", 0.3, true);
end);
inventory.MouseLeave:connect(function()
	inventory.Title:TweenPosition(UDim2.new(0.1, 0, 0, 0), "Out", "Quad", 0.3, true);
end);
inventory.MouseButton1Click:connect(function()
	inventoryui:TweenPosition(UDim2.new(-4, 0, 3, 0), "Out", "Quad", 0.3, true);
	game.SoundService.UI_Sound.Click:Play();
end);
