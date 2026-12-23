local player = game.Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remoteEvent = game.Workspace.Game.Signals.Event
local clockActive = game.ReplicatedStorage:WaitForChild("ClockActive")
local roundClockActive = game.ReplicatedStorage:WaitForChild("RoundClockActive", 10)


player.CharacterAdded:Connect(function(character)
	local ui = playerGui:FindFirstChild("UI")
	if ui then
		local clock = ui.HUD.HUDCenter:FindFirstChild("Clock")
		if clock then
			clock.Visible = clockActive.Value
		end
		local roundClock = ui.HUD.HUDCenter:FindFirstChild("RoundClock")
		if roundClock then
			roundClock.Visible = roundClockActive and roundClockActive.Value or false
		end
	end
end)

remoteEvent.OnClientEvent:Connect(function(action, reason, mapData, gamemodeData)
	if action == "Intermission" then
		local ui = playerGui:FindFirstChild("UI")
		if not ui then return end

		local intermission = ui.HUD.HUDCenter:FindFirstChild("Intermission")
		if not intermission then return end

		if reason == true then
			intermission.Visible = true
		elseif reason == false then
			intermission.Visible = false
		end

	elseif action == "RoundLoad" then
		local ui = playerGui:FindFirstChild("UI")
		if not ui then return end
        local l__LocalPlayer__1 = game.Players.LocalPlayer;
		l__LocalPlayer__1.PlayerGui.UI.Fade.BackgroundTransparency = 1;
		l__LocalPlayer__1.PlayerGui.UI.Fade.Visible = true;
		for v14 = 1, 100 do
			l__LocalPlayer__1.PlayerGui.UI.Fade.BackgroundTransparency = l__LocalPlayer__1.PlayerGui.UI.Fade.BackgroundTransparency - 0.01;
			wait();
		end;
		l__LocalPlayer__1.PlayerGui.UI.Fade.BackgroundTransparency = 0;
		
		local roundLoad = ui.HUD.HUDCenter:FindFirstChild("RoundLoad")
		if roundLoad then
			roundLoad.Visible = true

			
			if mapData and type(mapData) == "table" then
				local mapFrame = roundLoad:FindFirstChild("Map")
				if mapFrame then
					local mapImage = mapFrame:FindFirstChild("MapImage")
					local mapName = mapFrame:FindFirstChild("MapName")
					if mapImage and mapData.mapImage and mapData.mapImage ~= "" then
						mapImage.Image = mapData.mapImage
					end
					if mapName and mapData.mapName then
						mapName.Text = mapData.mapName
					end
				end
			end

			
			if gamemodeData and type(gamemodeData) == "table" then
				local gamemodeFrame = roundLoad:FindFirstChild("Gamemode")
				if gamemodeFrame then
					local gamemodeImage = gamemodeFrame:FindFirstChild("GamemodeImage")
					if gamemodeImage and gamemodeData.gamemodeImage and gamemodeData.gamemodeImage ~= "" then
						gamemodeImage.Image = gamemodeData.gamemodeImage
					end
				end
			end
		end

	elseif action == "RoundStart" then
		local ui = playerGui:FindFirstChild("UI")
		if not ui then return end

		
		local intermission = ui.HUD.HUDCenter:FindFirstChild("Intermission")
		if intermission then
			intermission.Visible = false
		end

		local roundLoad = ui.HUD.HUDCenter:FindFirstChild("RoundLoad")
		if roundLoad then
			roundLoad.Visible = false
		end

	    local l__LocalPlayer__1 = game.Players.LocalPlayer;
		l__LocalPlayer__1.PlayerGui.UI.Fade.BackgroundTransparency = 0;
		for v15 = 1, 100 do
			l__LocalPlayer__1.PlayerGui.UI.Fade.BackgroundTransparency = l__LocalPlayer__1.PlayerGui.UI.Fade.BackgroundTransparency + 0.01;
			wait();
		end;
		l__LocalPlayer__1.PlayerGui.UI.Fade.BackgroundTransparency = 1;
		l__LocalPlayer__1.PlayerGui.UI.Fade.Visible = false;
		
		ui.HUD.HUDCenter.Clock.Visible = true

		
		local teleport = ui.HUD.HUDCenter:FindFirstChild("Teleport")
		if teleport then
			teleport.Visible = false
		end
		
	end
end)
