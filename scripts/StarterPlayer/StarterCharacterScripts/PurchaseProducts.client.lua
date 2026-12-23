player = game.Players.LocalPlayer;
while true do
	wait();
	if player.Character ~= nil then
		break;
	end;
end;
player.PlayerGui.UI.HUD.HUDCenter.Shop.Body.BuyCoins["500"].MouseButton1Click:connect(function()
	game:GetService("MarketplaceService"):PromptProductPurchase(game.Players.LocalPlayer, 92234070);
end);
player.PlayerGui.UI.HUD.HUDCenter.Shop.Body.BuyCoins["2000"].MouseButton1Click:connect(function()
	game:GetService("MarketplaceService"):PromptProductPurchase(game.Players.LocalPlayer, 92234170);
end);
player.PlayerGui.UI.HUD.HUDCenter.Shop.Body.BuyCoins["6250"].MouseButton1Click:connect(function()
	game:GetService("MarketplaceService"):PromptProductPurchase(game.Players.LocalPlayer, 92234237);
end);
player.PlayerGui.UI.HUD.HUDCenter.Shop.Body.BuyCoins["13000"].MouseButton1Click:connect(function()
	game:GetService("MarketplaceService"):PromptProductPurchase(game.Players.LocalPlayer, 92234283);
end);
player.PlayerGui.UI.HUD.HUDCenter.Shop.Body.BuyCoins["27000"].MouseButton1Click:connect(function()
	game:GetService("MarketplaceService"):PromptProductPurchase(game.Players.LocalPlayer, 92234344);
end);
player.PlayerGui.UI.HUD.HUDCenter.Shop.Body.BuyCoins["55000"].MouseButton1Click:connect(function()
	game:GetService("MarketplaceService"):PromptProductPurchase(game.Players.LocalPlayer, 92234377);
end);
player.PlayerGui.UI.HUD.HUDCenter.RoundResults.Offer.Buy.MouseButton1Down:connect(function()
	game:GetService("MarketplaceService"):PromptProductPurchase(player, 124136836);
end);
local l__Buy__1 = player.PlayerGui.UI.HUD.HUDCenter.RoundLoad.Offer.Buy;
l__Buy__1.MouseButton1Click:connect(function()
	if l__Buy__1.Parent.Offer.Image == "rbxgameasset://Images/Offer_GravityCoil" then
		game:GetService("MarketplaceService"):PromptProductPurchase(player, 124136705);
	end;
	if l__Buy__1.Parent.Offer.Image == "rbxgameasset://Images/Offer_Bicycle" then
		game:GetService("MarketplaceService"):PromptProductPurchase(player, 118819504);
	end;
	if l__Buy__1.Parent.Offer.Image == "rbxgameasset://Images/Offer_BloxsterPRL" then
		game:GetService("MarketplaceService"):PromptProductPurchase(player, 124136771);
	end;
end);
game.Workspace["Buy Premium"].Board.SurfaceGui.Frame.Buy.MouseButton1Click:connect(function()
	game:GetService("MarketplaceService"):PromptGamePassPurchase(player, 1840007978);
end);
game.Workspace["Buy DoubleVote"].Board.SurfaceGui.Frame.Buy.MouseButton1Click:connect(function()
	game:GetService("MarketplaceService"):PromptGamePassPurchase(player, 1841474099);
end);
