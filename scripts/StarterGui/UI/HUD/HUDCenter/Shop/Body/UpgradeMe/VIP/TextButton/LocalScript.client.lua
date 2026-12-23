

button = script.Parent;
button.MouseButton1Down:connect(function()
	game:GetService("MarketplaceService"):PromptGamePassPurchase(game.Players.LocalPlayer, 1840007978);
end);
