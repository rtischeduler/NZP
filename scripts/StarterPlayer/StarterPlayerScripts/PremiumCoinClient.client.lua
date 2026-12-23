local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local premiumCoinEvent = ReplicatedStorage:WaitForChild("PremiumCoinEvent", 10)

local COIN_COOLDOWN = 60 
local SPIN_SPEED = 2 


local function getHitCoin()
	local spawner = workspace:FindFirstChild("Premium Coin Spawner")
	if spawner then
		return spawner:FindFirstChild("HitCoin")
	end
	return nil
end

local hitCoin = getHitCoin()


local isCollected = false
local collectedTime = 0


local originalCFrame = hitCoin and hitCoin.CFrame or nil


local spinConnection
local function startSpinning(coin)
	if spinConnection then spinConnection:Disconnect() end
	local baseCFrame = coin.CFrame
	spinConnection = RunService.RenderStepped:Connect(function(dt)
		if not coin.Parent then
			spinConnection:Disconnect()
			return
		end
		
		if isCollected then return end
		
		baseCFrame = baseCFrame * CFrame.Angles(0, SPIN_SPEED * dt, 0)
		coin.CFrame = baseCFrame
	end)
end


local touchConnection
local function setupTouch(coin)
	if touchConnection then touchConnection:Disconnect() end
	touchConnection = coin.Touched:Connect(function(otherPart)
		if isCollected then return end
		
		
		local character = player.Character
		if not character then return end
		
		local model = otherPart:FindFirstAncestorOfClass("Model")
		if not model or model ~= character then return end
		
		
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then return end
		
		
		isCollected = true
		collectedTime = tick()
		
		
		coin.Transparency = 1
		coin.CanTouch = false
		
		
		premiumCoinEvent:FireServer("ClaimCoin")
	end)
end


task.spawn(function()
	while true do
		task.wait(0.5)
		if isCollected and hitCoin and hitCoin.Parent then
			local elapsed = tick() - collectedTime
			if elapsed >= COIN_COOLDOWN then
				isCollected = false
				hitCoin.Transparency = 0
				hitCoin.CanTouch = true
				hitCoin.CFrame = originalCFrame
			end
		end
	end
end)


local function setupCoin(coin)
	hitCoin = coin
	originalCFrame = coin.CFrame
	coin.Transparency = 0
	coin.CanTouch = true
	coin.Anchored = true
	coin.CanCollide = false
	startSpinning(coin)
	setupTouch(coin)
end

if hitCoin then
	setupCoin(hitCoin)
else
	
	workspace.DescendantAdded:Connect(function(descendant)
		if descendant.Name == "HitCoin" and descendant:IsA("BasePart") then
			local spawner = descendant.Parent
			if spawner and spawner.Name == "Premium Coin Spawner" then
				task.wait(0.1)
				setupCoin(descendant)
			end
		end
	end)
end


player.CharacterAdded:Connect(function()
	
	
end)


if premiumCoinEvent then
	premiumCoinEvent.OnClientEvent:Connect(function(action, amount)
		if action == "CoinClaimed" then
			
			local sound = Instance.new("Sound")
			sound.SoundId = "rbxassetid://12222076"
			sound.Volume = 0.5
			sound.Parent = workspace
			sound:Play()
			task.delay(3, function()
				sound.Parent = nil
			end)
		end
	end)
end