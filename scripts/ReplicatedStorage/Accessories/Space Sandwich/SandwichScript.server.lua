


local Tool = script.Parent
local Handle = Tool:WaitForChild("Handle")

local Players = game:GetService("Players")

local Grips = {
	Normal = CFrame.new(0.300000012, 0, 0, 0.217036337, 0, 0.976163626, 0, 1, -0, -0.976163507, 0, 0.217036366),
	Eating = CFrame.new(0.949999988, -0.75999999, 1.39999998, 0.217036337, 0, -0.976163626, 0, 1, 0, 0.976163507, -0, 0.217036366),
}

local Sounds = {
	Open = Handle:WaitForChild("Open"),
	Drink = Handle:WaitForChild("Drink"),
}

local ToolEquipped = false
local ToolUnequipped = nil

local Player, Character, Humanoid

Tool.Grip = Grips.Normal
Tool.Enabled = true

local function CheckIfAlive()
	return ((Player and Player.Parent and Character and Character.Parent and Humanoid and Humanoid.Parent and Humanoid.Health > 0) and true) or false
end

local function Activated()
	if not Tool.Enabled or not ToolEquipped or not CheckIfAlive() then
		return
	end

	Tool.Enabled = false

	Tool.Grip = Grips.Eating

	Sounds.Drink:Play()

	if ToolUnequipped then
		ToolUnequipped:Disconnect()
	end

	local CurrentlyEquipped = true

	ToolUnequipped = Tool.Unequipped:Connect(function()
		CurrentlyEquipped = false
	end)

	task.wait(0.8)

	if CurrentlyEquipped and CheckIfAlive() then
		Humanoid.Health = (Humanoid.Health + 1.6)
	end

	Tool.Grip = Grips.Normal

	Tool.Enabled = true
end

local function Equipped()
	Character = Tool.Parent
	Player = Players:GetPlayerFromCharacter(Character)
	Humanoid = Character:FindFirstChild("Humanoid")
	if not CheckIfAlive() then
		return
	end
	ToolEquipped = true
	Sounds.Open:Play()
end

local function Unequipped()
	Tool.Grip = Grips.Normal
	for _, v in pairs(Sounds) do
		v:Stop()
	end
	if ToolUnequipped then
		ToolUnequipped:Disconnect()
	end
	ToolEquipped = false
end

Tool.Activated:Connect(Activated)
Tool.Equipped:Connect(Equipped)
Tool.Unequipped:Connect(Unequipped)
