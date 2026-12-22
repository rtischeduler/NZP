--!nonstrict
-- GPL-2.0-or-later. Ported from nzp-team/quakec (c) NZ:P Team; modified for Roblox.
-- The only client script: menu, HUD and screen scaling.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

-- silence Roblox's default character sounds (steps, jump, land, death and so on)
task.spawn(function()
	local sounds = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("RbxCharacterSounds")
	sounds.Enabled = false
end)

local Font = require(script:WaitForChild("Font"))
local remote = ReplicatedStorage:WaitForChild("NZMenu")

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "NZ", false, true
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local root = Instance.new("Frame")
root.BackgroundTransparency, root.Parent = 1, gui
local scale = Instance.new("UIScale")
scale.Parent = root

local menu, updateMenu = require(script:WaitForChild("Menu"))(Font, root, remote)
local hud, update = require(script:WaitForChild("Hud"))(Font, root)
local showViewModel, playViewModel = require(script:WaitForChild("ViewModel")).start("v_colt")

local fireRemote = ReplicatedStorage:WaitForChild("NZFire")
fireRemote.OnClientEvent:Connect(playViewModel)
local VFX = require(ReplicatedStorage:WaitForChild("VFX"))
fireRemote.OnClientEvent:Connect(function(action)
	if action == "fire" then
		VFX.play("muzzle", workspace.CurrentCamera.CFrame:PointToWorldSpace(Vector3.new(0.6, -0.4, -2.5)))
	end
end)
game:GetService("UserInputService").InputBegan:Connect(function(input, used)
	if used or menu.Visible then return end
	local kind, key = input.UserInputType, input.KeyCode
	if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch or key == Enum.KeyCode.ButtonR2 then
		fireRemote:FireServer("fire", workspace.CurrentCamera.CFrame.LookVector)
	elseif key == Enum.KeyCode.R or key == Enum.KeyCode.ButtonX then
		fireRemote:FireServer("reload")
	end
end)

RunService.RenderStepped:Connect(function()
	-- NZ:P lays out on a 272-high virtual screen
	local s = math.max(gui.AbsoluteSize.Y / 272, 0.1)
	scale.Scale, root.Size = s, UDim2.fromScale(1 / s, 1 / s)
	local active = workspace:GetAttribute("NZActive") == true and Players.LocalPlayer:GetAttribute("InMatch") == true
	menu.Visible, hud.Visible = not active, active
	showViewModel(active)
	if active then update() else updateMenu() end
end)

for _, core in { Enum.CoreGuiType.Health, Enum.CoreGuiType.Backpack } do
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, core, false)
end

local MapRender = require(ReplicatedStorage:WaitForChild("MapRender"))
local rendered, drawnMap
task.spawn(function()
	while task.wait(0.5) do
		local folder = ReplicatedStorage:FindFirstChild("NZRender")
		if folder ~= rendered then
			rendered = folder
			if drawnMap then drawnMap:Destroy() end
			task.wait(1) -- let the folder finish replicating
			drawnMap = folder and MapRender.build(folder)
		end
		local map = workspace:FindFirstChild("NZMap")
		if drawnMap and map then
			for _, part in map:GetChildren() do
				if part:GetAttribute("NZGeo") then part.LocalTransparencyModifier = 1 end
			end
		end
	end
end)
