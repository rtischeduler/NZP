local RemoteEvent = game.Workspace.Game.Signals.Event

local function changeLobbyLightColor(color)
	local LobbyLights = game.Workspace:FindFirstChild("LobbyLights")
	if not LobbyLights then return end

	for _, descendant in LobbyLights:GetDescendants() do
		if descendant:IsA("BasePart") and string.find(descendant.Name, "Light") and not string.find(descendant.Name, "Base") then
			
			descendant.Color = color

			
			for _, child in descendant:GetChildren() do
				if child:IsA("Light") then
					child.Color = color
				end
			end
		end
	end
end

RemoteEvent.OnServerEvent:Connect(function(player, action, color)
	if action == "ChangeLobbyLight" and typeof(color) == "Color3" then
		changeLobbyLightColor(color)
	end
end)