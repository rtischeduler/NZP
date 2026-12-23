
local Players = game:GetService("Players")

local model = script.Parent

local DAMAGE = 10 
local DAMAGE_COOLDOWN = 1 

local debounce = {}

local function onTouch(otherPart)
	local character = otherPart.Parent
	if not character then return end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end

	
	local player = Players:GetPlayerFromCharacter(character)
	if not player then return end

	if debounce[player] then return end
	debounce[player] = true

	humanoid:TakeDamage(DAMAGE)

	task.delay(DAMAGE_COOLDOWN, function()
		debounce[player] = nil
	end)
end


for _, part in model:GetDescendants() do
	if part:IsA("BasePart") then
		part.Touched:Connect(onTouch)
	end
end


model.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("BasePart") then
		descendant.Touched:Connect(onTouch)
	end
end)
