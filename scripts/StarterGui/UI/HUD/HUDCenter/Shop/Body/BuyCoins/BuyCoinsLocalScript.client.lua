

back = script.Parent.Back;
homegui = script.Parent.Parent.Home;
buycoinsgui = script.Parent;
back.MouseButton1Click:connect(function()
	buycoinsgui:TweenPosition(UDim2.new(-1, 0, 0, 0), "Out", "Quad", 0.5, false);
	homegui.Position = UDim2.new(1, 0, 0, 0);
	homegui.Visible = true;
	homegui:TweenPosition(UDim2.new(0, 0, 0, 0), "Out", "Quad", 0.5, false);
	wait(0.5);
	buycoinsgui.Visible = false;
	buycoinsgui.Position = UDim2.new(0, 0, 0, 0);
end);
