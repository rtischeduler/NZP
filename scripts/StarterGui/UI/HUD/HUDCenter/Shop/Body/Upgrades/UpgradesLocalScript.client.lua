

back = script.Parent.Back;
homegui = script.Parent.Parent.Home;
upgradesgui = script.Parent;
back.MouseButton1Click:connect(function()
	upgradesgui:TweenPosition(UDim2.new(0, 0, -1, 0), "Out", "Quad", 0.5, false);
	homegui.Position = UDim2.new(0, 0, 1, 0);
	homegui.Visible = true;
	homegui:TweenPosition(UDim2.new(0, 0, 0, 0), "Out", "Quad", 0.5, false);
	wait(0.5);
	upgradesgui.Visible = false;
	upgradesgui.Position = UDim2.new(0, 0, 0, 0);
end);
