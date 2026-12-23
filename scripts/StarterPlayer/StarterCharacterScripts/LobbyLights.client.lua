local player = game.Players.LocalPlayer
local frame = game.Workspace.LightControl.SurfaceGui.Frame
local redButton = frame.Red
local blueButton = frame.Blue
local greenButton = frame.Green
local purpleButton = frame.Purple
local yellowButton = frame.Yellow
local whiteButton = frame.White
local remoteEvent = game.Workspace.Game.Signals.Event

local teleport = game.Workspace.UltimateAdvert.SurfaceGui.Frame.Teleport
local TeleportService = game:GetService("TeleportService")

teleport.MouseButton1Click:Connect(function()
	TeleportService:Teleport(2313058949, player)
end)

redButton.MouseButton1Click:Connect(function()
	remoteEvent:FireServer("ChangeLobbyLight", Color3.new(1, 0, 0))
end)

blueButton.MouseButton1Click:Connect(function()
	remoteEvent:FireServer("ChangeLobbyLight", Color3.new(0.2627450980392157, 0.8431372549019608, 1))
end)

greenButton.MouseButton1Click:Connect(function()
	remoteEvent:FireServer("ChangeLobbyLight", Color3.new(0, 1, 0.4))
end)

purpleButton.MouseButton1Click:Connect(function()
	remoteEvent:FireServer("ChangeLobbyLight", Color3.new(1, 0.3333333333333333, 1))
end)

yellowButton.MouseButton1Click:Connect(function()
	remoteEvent:FireServer("ChangeLobbyLight", Color3.new(0.9176470588235294, 1, 0))
end)

whiteButton.MouseButton1Click:Connect(function()
	remoteEvent:FireServer("ChangeLobbyLight", Color3.new(1, 1, 1))
end)