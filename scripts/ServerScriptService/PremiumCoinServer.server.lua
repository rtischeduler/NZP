local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local premiumCoinEvent = ReplicatedStorage:FindFirstChild("PremiumCoinEvent")
if not premiumCoinEvent then
	premiumCoinEvent = Instance.new("RemoteEvent")
	premiumCoinEvent.Name = "PremiumCoinEvent"
	premiumCoinEvent.Parent = ReplicatedStorage
end

local COIN_REWARD = 200
local COOLDOWN = 60 


local cooldowns = {}

premiumCoinEvent.OnServerEvent:Connect(function(player, action)
	if action ~= "ClaimCoin" then return end
	
	
	if not player or not player.Parent then return end
	
	
	local now = tick()
	local lastClaim = cooldowns[player.UserId] or 0
	if now - lastClaim < COOLDOWN then
		return 
	end
	
	
	local isVIP = player:FindFirstChild("isVIP")
	if not isVIP or not isVIP.Value then
		return 
	end
	
	
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then return end
	
	local coins = leaderstats:FindFirstChild("Coins")
	if not coins then return end
	
	coins.Value = coins.Value + COIN_REWARD
	cooldowns[player.UserId] = now
	
	
	premiumCoinEvent:FireClient(player, "CoinClaimed", COIN_REWARD)
end)


Players.PlayerRemoving:Connect(function(player)
	cooldowns[player.UserId] = nil
end)