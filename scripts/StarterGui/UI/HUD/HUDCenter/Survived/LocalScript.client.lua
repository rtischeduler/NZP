

gui = script.Parent;
while true do
	for v1 = 1, 10 do
		wait();
		gui.Rotation = gui.Rotation + 1;
	end;
	gui.Rotation = 10;
	for v2 = 1, 10 do
		wait();
		gui.Rotation = gui.Rotation - 1;
	end;
	gui.Rotation = 0;
	for v3 = 1, 10 do
		wait();
		gui.Rotation = gui.Rotation - 1;
	end;
	gui.Rotation = -10;
	for v4 = 1, 10 do
		wait();
		gui.Rotation = gui.Rotation + 1;
	end;
	gui.Rotation = 0;
end;
