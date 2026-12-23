

local l__FEvent__1 = game.Workspace.Game.Signals.FEvent;
local l__LocalPlayer__2 = game.Players.LocalPlayer;
script.Parent.Amount.Text = l__LocalPlayer__2.leaderstats.Coins.Value;
script.Parent.Amount.Text = tostring(l__LocalPlayer__2.leaderstats.Coins.Value):reverse():gsub("%d%d%d", "%1,"):gsub(",$", ""):reverse();
l__LocalPlayer__2.leaderstats.Coins.Changed:connect(function()
	script.Parent.Amount.Text = l__LocalPlayer__2.leaderstats.Coins.Value;
	script.Parent.Amount.Text = tostring(l__LocalPlayer__2.leaderstats.Coins.Value):reverse():gsub("%d%d%d", "%1,"):gsub(",$", ""):reverse();
end);
