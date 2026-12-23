

gui = script.Parent.Parent.Parent;
exit = script.Parent.Parent.Parent.Exit;
accessoriesgui = script.Parent.Parent.Accessories;
effectsgui = script.Parent.Parent.Effects;
upgradesgui = script.Parent.Parent.Upgrades;
upgrades = script.Parent.Upgrades;
effects = script.Parent.Effects;
accessories = script.Parent.Accessories;
pagetype = script.Parent.Type;
exit.MouseButton1Click:connect(function()
	game.SoundService.UI_Sound.Click:Play();
	gui:TweenPosition(UDim2.new(-4, 0, 10, 0), "Out", "Quad", 0.3, true);
end);
effects.MouseButton1Click:connect(function()
	accessories.Selected = false;
	upgrades.Selected = false;
	effects.Selected = true;
	pagetype.Text = "Your Effects";
	effectsgui.Visible = true;
	upgradesgui.Visible = false;
	accessoriesgui.Visible = false;
end);
accessories.MouseButton1Click:connect(function()
	effects.Selected = false;
	upgrades.Selected = false;
	accessories.Selected = true;
	pagetype.Text = "Your Accessories";
	accessoriesgui.Visible = true;
	effectsgui.Visible = false;
	upgradesgui.Visible = false;
end);
upgrades.MouseButton1Click:connect(function()
	effects.Selected = false;
	accessories.Selected = false;
	upgrades.Selected = true;
	pagetype.Text = "Your Upgrades";
	upgradesgui.Visible = true;
	effectsgui.Visible = false;
	accessoriesgui.Visible = false;
end);
