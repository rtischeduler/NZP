

local Players = game:GetService("Players")

local shark = script.Parent

local DAMAGE = 25
local DAMAGE_COOLDOWN = 1 

local debounce = {}

local function onTouch(otherPart)
	if not otherPart then return end

	
	local character = otherPart.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		local player = Players:GetPlayerFromCharacter(character)
		if player and not debounce[player] then
			debounce[player] = true
			humanoid:TakeDamage(DAMAGE)
			task.delay(DAMAGE_COOLDOWN, function()
				debounce[player] = nil
			end)
		end
		return
	end

	
	if otherPart:IsA("BasePart") and not otherPart.Locked then
		otherPart:BreakJoints()
	end
end

shark.Touched:Connect(onTouch)
