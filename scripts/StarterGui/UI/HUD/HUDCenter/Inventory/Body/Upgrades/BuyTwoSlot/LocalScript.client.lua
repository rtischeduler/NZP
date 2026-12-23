

button = script.Parent;
list = script.Parent.Parent.List;
button.MouseButton1Down:connect(function()
	if game.Workspace.Game.Signals.FEvent:InvokeServer("TwoSlotUpgrade") ~= false then
		list.Parent.BuyTwoSlot.Visible = false;
		list.Parent.Equipped2.Visible = true;
		return;
	end;
	list.Parent.BuyTwoSlot.Visible = true;
	list.Parent.Equipped2.Visible = false;
	game:GetService("MarketplaceService"):PromptGamePassPurchase(game.Players.LocalPlayer, 980631670);
end);
