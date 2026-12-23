

button = script.Parent;
button.MouseButton1Click:connect(function()
	game.SoundService.UI_Sound.Click:Play();
	script.Parent.Parent.Visible = false;
end);
