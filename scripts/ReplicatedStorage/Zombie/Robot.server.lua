
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local model = script.Parent
local humanoid = model:FindFirstChildOfClass("Humanoid")
local primaryPart = model.PrimaryPart

if not humanoid or not primaryPart then
	warn("[Zombie.Robot] Missing Humanoid or PrimaryPart — cannot follow players.")
	return
end

local SEARCH_RADIUS = 100 
local REPATH_INTERVAL = 0.25 

local function getNearestPlayerCharacter()
	local nearestCharacter = nil
	local shortestDistance = SEARCH_RADIUS

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local targetHumanoid = character and character:FindFirstChildOfClass("Humanoid")
		local targetRoot = character and character:FindFirstChild("HumanoidRootPart")
		if character and targetHumanoid and targetHumanoid.Health > 0 and targetRoot then
			local distance = (targetRoot.Position - primaryPart.Position).Magnitude
			if distance < shortestDistance then
				shortestDistance = distance
				nearestCharacter = character
			end
		end
	end

	return nearestCharacter
end


while model.Parent and humanoid.Health > 0 do
	local targetCharacter = getNearestPlayerCharacter()

	if targetCharacter then
		local targetRoot = targetCharacter:FindFirstChild("HumanoidRootPart")
		if targetRoot then
			
			humanoid:MoveTo(targetRoot.Position)
		end
	else
		
		humanoid:MoveTo(primaryPart.Position)
	end

	task.wait(REPATH_INTERVAL)
end
