local button = script.Parent
local player = game.Players.LocalPlayer


if player:GetAttribute("HasSeenWelcome") then
	button.Parent.Visible = false
end

button.MouseButton1Click:Connect(function()
	game.SoundService.UI_Sound.Click:Play()
	button.Parent.Visible = false
	player:SetAttribute("HasSeenWelcome", true)
end)