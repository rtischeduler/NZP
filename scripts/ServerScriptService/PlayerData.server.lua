local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local STORE_NAME = "PlayerData_v2"
local AUTO_SAVE_INTERVAL = 120
local LOCK_TIMEOUT = 420
local RETRIES = 4
local MAX_COINS = 2000000000
local BONUS_REFUND = 5000

local PREMIUM_GAMEPASS_ID = 1840007978
local DOUBLE_VOTE_GAMEPASS_ID = 1841474099
local SECOND_SLOT_GAMEPASS_ID = 980631670

local COIN_PRODUCTS = {
	[92234070] = 500,
	[92234170] = 2000,
	[92234237] = 6250,
	[92234283] = 13000,
	[92234344] = 27000,
	[92234377] = 55000,
}

local EQUIP_KEYS = {
	"Equipped_Effect",
	"Equipped_Accessory",
	"Equipped_Accessory2",
	"Equipped_Accessory3",
	"Equipped_Accessory4",
	"Equipped_Accessory5",
	"Equipped_Upgrade",
	"Equipped_Upgrade2",
}

local ITEM_TAGS = {
	Effects = "2",
	Accessories = "1",
	Upgrades = "3",
}

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore(STORE_NAME)
end)
if not storeOk then
	warn("[Data] DataStore unavailable:", store)
	store = nil
end

local sessions = {}
local jobId = game.JobId ~= "" and game.JobId or "studio"
local shuttingDown = false

local function retry(action)
	local lastError
	for attempt = 1, RETRIES do
		local ok, result = pcall(action)
		if ok then
			return true, result
		end
		lastError = result
		if attempt < RETRIES then
			task.wait(attempt * 2)
		end
	end
	return false, lastError
end

local function toCount(value)
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(math.floor(value), 0, MAX_COINS)
end

local function toIdList(value)
	local list, seen = {}, {}
	if type(value) == "table" then
		for _, id in value do
			if type(id) == "number" and not seen[id] then
				seen[id] = true
				table.insert(list, id)
			end
		end
	end
	return list
end

local function normalize(raw)
	local data = type(raw) == "table" and raw or {}
	data.Coins = toCount(data.Coins)
	data.Survivals = toCount(data.Survivals)
	if data.Survivals == 0 then
		data.Survivals = toCount(data.Wins)
	end
	data.LastDailyBonus = toCount(data.LastDailyBonus)
	data.Effects = toIdList(data.Effects)
	data.Accessories = toIdList(data.Accessories)
	data.Upgrades = toIdList(data.Upgrades)
	for _, key in EQUIP_KEYS do
		if type(data[key]) ~= "string" then
			data[key] = ""
		end
	end
	data.HasSecondSlot = data.HasSecondSlot == true
	data.Receipts = type(data.Receipts) == "table" and data.Receipts or {}
	return data
end

local function loadData(userId)
	if not store then
		return nil
	end
	local key = "Player_" .. userId
	for attempt = 1, 6 do
		local locked = false
		local ok, result = retry(function()
			return store:UpdateAsync(key, function(old)
				locked = false
				local session = type(old) == "table" and old.Session
				if session and session.Job ~= jobId and os.time() - session.Time < LOCK_TIMEOUT and attempt < 6 then
					locked = true
					return nil
				end
				local data = normalize(old)
				data.Session = { Job = jobId, Time = os.time() }
				return data
			end)
		end)
		if not ok then
			warn("[Data] Load failed for", userId, result)
			return nil
		end
		if not locked then
			return normalize(result)
		end
		task.wait(5)
	end
	return nil
end

local function collect(player, session, release)
	local data = session.data
	local leaderstats = player:FindFirstChild("leaderstats")
	local inventory = player:FindFirstChild("Inventory")
	if not leaderstats or not inventory then
		return data
	end
	data.Coins = toCount(leaderstats.Coins.Value)
	data.Survivals = toCount(leaderstats.Survivals.Value)
	local queued = player:FindFirstChild("QueuedBonus")
	if release and queued and queued.Value ~= "" then
		data.Coins = toCount(data.Coins + BONUS_REFUND)
		queued.Value = ""
		leaderstats.Coins.Value = data.Coins
	end
	for category in ITEM_TAGS do
		local ids = {}
		for _, item in inventory[category]:GetChildren() do
			table.insert(ids, item.Value)
		end
		data[category] = toIdList(ids)
	end
	for _, key in EQUIP_KEYS do
		data[key] = inventory[key].Value
	end
	data.HasSecondSlot = inventory.HasSecondSlot.Value
	return data
end

local function save(player, release)
	local session = sessions[player]
	if not session or not session.ready or not store then
		return false
	end
	while session.saving do
		task.wait()
	end
	if session.released then
		return true
	end
	session.saving = true
	local data = collect(player, session, release)
	local stolen = false
	local ok, result = retry(function()
		return store:UpdateAsync("Player_" .. player.UserId, function(old)
			stolen = false
			local lock = type(old) == "table" and old.Session
			if lock and lock.Job ~= jobId then
				stolen = true
				return nil
			end
			local copy = table.clone(data)
			copy.Session = (not release) and { Job = jobId, Time = os.time() } or nil
			return copy
		end)
	end)
	session.saving = false
	if not ok then
		warn("[Data] Save failed for", player.Name, result)
		return false
	end
	if stolen then
		warn("[Data] Another server owns the data of", player.Name)
		return false
	end
	if release then
		session.released = true
	end
	return true
end

local function newValue(className, name, value, parent)
	local object = Instance.new(className)
	object.Name = name
	object.Value = value
	object.Parent = parent
	return object
end

local function newFolder(name, parent)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function ownsPass(userId, passId)
	local ok, result = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, userId, passId)
	return ok and result == true
end

local function createInstances(player, data)
	local isVIP = newValue("BoolValue", "isVIP", ownsPass(player.UserId, PREMIUM_GAMEPASS_ID), nil)
	local doubleVote = newValue("BoolValue", "hasDoubleVote", ownsPass(player.UserId, DOUBLE_VOTE_GAMEPASS_ID), nil)
	local secondSlot = data.HasSecondSlot or ownsPass(player.UserId, SECOND_SLOT_GAMEPASS_ID)
	if not player.Parent then
		return false
	end

	local inventory = Instance.new("Folder")
	inventory.Name = "Inventory"
	for category, tag in ITEM_TAGS do
		local folder = newFolder(category, inventory)
		for _, id in data[category] do
			newValue("NumberValue", tag, id, folder)
		end
	end
	for _, key in EQUIP_KEYS do
		newValue("StringValue", key, data[key], inventory)
	end
	newValue("BoolValue", "HasSecondSlot", secondSlot, inventory)

	local playerEvents = newFolder("PlayerEvents", player)
	local client = newFolder("Client", playerEvents)
	newValue("BoolValue", "InSession", false, client)

	newValue("BoolValue", "survived", false, player)
	isVIP.Parent = player
	doubleVote.Parent = player

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	newValue("IntValue", "Coins", data.Coins, leaderstats)
	newValue("IntValue", "Survivals", data.Survivals, leaderstats)
	leaderstats.Parent = player
	inventory.Parent = player
	return true
end

local function markLobby(character)
	if character:FindFirstChild("InLobby") then
		return
	end
	newValue("BoolValue", "InLobby", true, character)
end

local function onPlayerAdded(player)
	if sessions[player] then
		return
	end
	local session = { ready = false }
	sessions[player] = session
	player.CharacterAdded:Connect(markLobby)
	if player.Character then
		markLobby(player.Character)
	end

	local data = loadData(player.UserId)
	local loaded = data ~= nil
	if not loaded then
		if not RunService:IsStudio() then
			player:Kick("Your data could not be loaded. Please rejoin.")
			return
		end
		warn("[Data] Using temporary data in Studio")
		data = normalize(nil)
	end
	session.data = data
	if not createInstances(player, data) then
		if loaded then
			pcall(function()
				store:UpdateAsync("Player_" .. player.UserId, function(old)
					if type(old) == "table" and old.Session and old.Session.Job == jobId then
						old.Session = nil
						return old
					end
					return nil
				end)
			end)
		end
		sessions[player] = nil
		return
	end
	session.ready = loaded

	if os.time() - data.LastDailyBonus >= 86400 then
		task.delay(5, function()
			local remote = ReplicatedStorage:FindFirstChild("GetClient")
			if player.Parent and remote then
				remote:FireClient(player, "Reward", player.isVIP.Value)
			end
		end)
	end
end

local function onPlayerRemoving(player)
	save(player, true)
	sessions[player] = nil
end

MarketplaceService.ProcessReceipt = function(receipt)
	local notYet = Enum.ProductPurchaseDecision.NotProcessedYet
	local amount = COIN_PRODUCTS[receipt.ProductId]
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local session = player and sessions[player]
	if not amount or not session or not session.ready then
		return notYet
	end
	local receipts = session.data.Receipts
	if not table.find(receipts, receipt.PurchaseId) then
		table.insert(receipts, receipt.PurchaseId)
		while #receipts > 50 do
			table.remove(receipts, 1)
		end
		player.leaderstats.Coins.Value += amount
		local remote = ReplicatedStorage:FindFirstChild("GetClient")
		if remote then
			remote:FireClient(player, "PurchasedMoney", amount)
		end
	end
	if save(player, false) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return notYet
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then
		return
	end
	if passId == PREMIUM_GAMEPASS_ID and player:FindFirstChild("isVIP") then
		player.isVIP.Value = true
	elseif passId == DOUBLE_VOTE_GAMEPASS_ID and player:FindFirstChild("hasDoubleVote") then
		player.hasDoubleVote.Value = true
	elseif passId == SECOND_SLOT_GAMEPASS_ID and player:FindFirstChild("Inventory") then
		player.Inventory.HasSecondSlot.Value = true
	end
end)

workspace.Game.Signals.FEvent.OnServerInvoke = function(player, action, target)
	if action == "PremiumCheck" then
		return ownsPass(player.UserId, PREMIUM_GAMEPASS_ID)
	elseif action == "PlayerPremiumCheck" then
		if typeof(target) ~= "Instance" or not target:IsA("Player") then
			return false
		end
		local vip = target:FindFirstChild("isVIP")
		return vip ~= nil and vip.Value
	elseif action == "TwoSlotUpgrade" then
		local inventory = player:FindFirstChild("Inventory")
		if not inventory then
			return false
		end
		if not inventory.HasSecondSlot.Value then
			if ownsPass(player.UserId, SECOND_SLOT_GAMEPASS_ID) then
				inventory.HasSecondSlot.Value = true
			else
				MarketplaceService:PromptGamePassPurchase(player, SECOND_SLOT_GAMEPASS_ID)
			end
		end
		return inventory.HasSecondSlot.Value
	end
	return nil
end

workspace.Server.Event.OnServerEvent:Connect(function(player, action)
	if action ~= "ClaimDailyBonus" then
		return
	end
	local session = sessions[player]
	local leaderstats = player:FindFirstChild("leaderstats")
	if not session or not session.data or not leaderstats then
		return
	end
	local now = os.time()
	if now - session.data.LastDailyBonus < 86400 then
		return
	end
	session.data.LastDailyBonus = now
	leaderstats.Coins.Value += player.isVIP.Value and 400 or 200
	save(player, false)
end)

game:BindToClose(function()
	shuttingDown = true
	local remaining = 0
	for player in sessions do
		remaining += 1
		task.spawn(function()
			save(player, true)
			remaining -= 1
		end)
	end
	local deadline = os.clock() + 25
	while remaining > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

while not shuttingDown do
	task.wait(AUTO_SAVE_INTERVAL)
	for player in sessions do
		task.spawn(save, player, false)
		task.wait(1)
	end
end
