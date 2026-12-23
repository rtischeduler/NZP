local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local GAME_EVENT = workspace.Game.Signals.Event
local database = ReplicatedStorage.Database
local PREMIUM_GAMEPASS_ID = 1840007978

local PRICES = {
	Accessories = {
		["Bloxy Cola"] = 300,
		["Teddy Bear"] = 300,
		["Ice Cream"] = 300,
		["Pizza"] = 300,
		["Taco"] = 300,
		["Chocolate Milk"] = 300,
		["Space Sandwich"] = 300,
		["Blue Fidget Spinner"] = 400,
		["Red Fidget Spinner"] = 400,
		["Lightblox Jar"] = 500,
		["Cheeseburger"] = 700,
		["Moneybag"] = 700,
		["IHateTornadoesSign"] = 800,
		["Goblet"] = 800,
	},
	Effects = {
		["Fire"] = 600,
		["Money"] = 1500,
		["Blue Fire"] = 700,
		["Purple Fire"] = 700,
		["Green Fire"] = 700,
		["Sparkles"] = 700,
		["ROBLOX Logo"] = 800,
		["Warning Sign"] = 800,
		["Skulls"] = 800,
		["Bees"] = 900,
		["Duckies"] = 900,
		["Rainbows"] = 900,
		["USA Flags"] = 1000,
		["Tix"] = 1000,
		["Electricity"] = 1000,
		["MLG"] = 250,
		["Snowmen"] = 1000,
	},
	Upgrades = {
		["Super Jump"] = 3500,
		["Speed Demon"] = 4500,
		["Thick Skinned"] = 1000,
		["Anti-Creature"] = 1000,
		["Strong Bones"] = 1500,
	},
}

local PREMIUM_ITEMS = {
	["Cheeseburger"] = true,
	["Moneybag"] = true,
	["IHateTornadoesSign"] = true,
	["Goblet"] = true,
	["MLG"] = true,
}

local BONUSES = {
	[101] = "Flood",
	[102] = "Hurricane",
	[103] = "Meteors",
	[104] = "Zombie Invasion",
	[105] = "Atomic Bomb",
}
local BONUS_PRICE = 5000

local SLOT_CATEGORY = {
	Equipped_Effect = "Effects",
	Equipped_Accessory = "Accessories",
	Equipped_Accessory2 = "Accessories",
	Equipped_Accessory3 = "Accessories",
	Equipped_Accessory4 = "Accessories",
	Equipped_Accessory5 = "Accessories",
	Equipped_Upgrade = "Upgrades",
	Equipped_Upgrade2 = "Upgrades",
}

local UNEQUIP_SLOTS = {
	Effect = "Equipped_Effect",
	Accessory = "Equipped_Accessory",
	Accessory2 = "Equipped_Accessory2",
	Accessory3 = "Equipped_Accessory3",
	Accessory4 = "Equipped_Accessory4",
	Accessory5 = "Equipped_Accessory5",
	Upgrade = "Equipped_Upgrade",
	Upgrade2 = "Equipped_Upgrade2",
}

local EQUIP_TYPES = {
	Effect = "Equipped_Effect",
	Accessory = "Equipped_Accessory",
	Upgrade = "Equipped_Upgrade",
}

local granted = setmetatable({}, { __mode = "k" })

local function findEntry(category, id)
	local folder = database:FindFirstChild(category)
	if folder then
		for _, entry in folder:GetChildren() do
			if entry.Value == id then
				return entry
			end
		end
	end
	return nil
end

local function ownsId(inventory, category, id)
	for _, item in inventory[category]:GetChildren() do
		if item.Value == id then
			return true
		end
	end
	return false
end

local function ownsName(inventory, category, name)
	local folder = database:FindFirstChild(category)
	local entry = folder and folder:FindFirstChild(name)
	return entry ~= nil and ownsId(inventory, category, entry.Value)
end

local function isPremium(player)
	local vip = player:FindFirstChild("isVIP")
	if vip and vip.Value then
		return true
	end
	local ok, result = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, PREMIUM_GAMEPASS_ID)
	return ok and result == true
end

local function removeAssets(player)
	local items = granted[player]
	if items then
		for _, item in items do
			item:Destroy()
		end
		granted[player] = nil
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = 16
		humanoid.UseJumpPower = true
		humanoid.JumpPower = 50
		humanoid.MaxHealth = 100
		humanoid.Health = math.min(humanoid.Health, 100)
	end
end

local function equipAssets(player)
	local character = player.Character
	local inventory = player:FindFirstChild("Inventory")
	local backpack = player:FindFirstChildOfClass("Backpack")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not inventory or not backpack or not humanoid then
		return
	end
	removeAssets(player)
	local items = {}
	granted[player] = items

	local added = {}
	for slot, category in SLOT_CATEGORY do
		local name = inventory[slot].Value
		if name == "" or added[name] or not ownsName(inventory, category, name) then
			continue
		end
		if slot == "Equipped_Upgrade2" and not inventory.HasSecondSlot.Value then
			continue
		end
		added[name] = true
		if category == "Accessories" then
			local template = ReplicatedStorage.Accessories:FindFirstChild(name)
			if template then
				local tool = template:Clone()
				tool.Parent = backpack
				table.insert(items, tool)
			end
		elseif category == "Effects" then
			local template = ReplicatedStorage.Effects:FindFirstChild(name)
			local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
			if template and torso then
				local effect = template:Clone()
				effect.Parent = torso
				table.insert(items, effect)
			end
		elseif name == "Super Jump" then
			humanoid.UseJumpPower = true
			humanoid.JumpPower = 80
		elseif name == "Speed Demon" then
			humanoid.WalkSpeed = 32
		elseif name == "Thick Skinned" or name == "Strong Bones" then
			local health = name == "Thick Skinned" and 200 or 150
			humanoid.MaxHealth = math.max(humanoid.MaxHealth, health)
			humanoid.Health = humanoid.MaxHealth
		elseif name == "Anti-Creature" then
			local tag = Instance.new("BoolValue")
			tag.Name = "AntiCreature"
			tag.Value = true
			tag.Parent = character
			table.insert(items, tag)
		end
	end
end

local function setSlot(inventory, slot, name)
	local category = SLOT_CATEGORY[slot]
	if not category or not ownsName(inventory, category, name) then
		return
	end
	if slot == "Equipped_Upgrade2" and not inventory.HasSecondSlot.Value then
		slot = "Equipped_Upgrade"
	end
	for other, otherCategory in SLOT_CATEGORY do
		if other ~= slot and otherCategory == category and inventory[other].Value == name then
			inventory[other].Value = ""
		end
	end
	inventory[slot].Value = name
end

local function buy(player, inventory, coins, category, id)
	local bonus = BONUSES[id]
	if bonus then
		if bonus == "Zombie Invasion" and not isPremium(player) then
			return
		end
		local queued = player:FindFirstChild("QueuedBonus")
		if coins.Value < BONUS_PRICE or (queued and queued.Value ~= "") then
			return
		end
		if not queued then
			queued = Instance.new("StringValue")
			queued.Name = "QueuedBonus"
			queued.Parent = player
		end
		coins.Value -= BONUS_PRICE
		queued.Value = bonus
		return
	end

	local prices = PRICES[category]
	local entry = prices and findEntry(category, id)
	local price = entry and prices[entry.Name]
	if not price then
		return
	end
	if PREMIUM_ITEMS[entry.Name] and not isPremium(player) then
		return
	end
	if coins.Value < price or ownsId(inventory, category, id) then
		return
	end
	coins.Value -= price
	local item = Instance.new("NumberValue")
	item.Name = category == "Effects" and "2" or category == "Accessories" and "1" or "3"
	item.Value = id
	item.Parent = inventory[category]
end

GAME_EVENT.OnServerEvent:Connect(function(player, action, first, second)
	local inventory = player:FindFirstChild("Inventory")
	local leaderstats = player:FindFirstChild("leaderstats")
	if not inventory or not leaderstats then
		return
	end

	if action == "BuyItem" then
		if type(first) == "string" and type(second) == "number" then
			buy(player, inventory, leaderstats.Coins, first, second)
		end
	elseif action == "EquipAsset" then
		local slot = type(first) == "string" and EQUIP_TYPES[first]
		if slot and type(second) == "string" then
			setSlot(inventory, slot, second)
		end
	elseif action == "EquipAssetSlot" then
		if type(first) == "string" and type(second) == "string" then
			setSlot(inventory, first, second)
		end
	elseif action == "UnEquipAsset" then
		local slot = type(first) == "string" and UNEQUIP_SLOTS[first]
		if slot then
			inventory[slot].Value = ""
		end
	elseif action == "ResetCharacter" then
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Health = 0
		end
	end
end)

local function trackCharacter(player, character)
	granted[player] = nil
	local inLobby = character:WaitForChild("InLobby", 30)
	if not inLobby then
		return
	end
	inLobby.Changed:Connect(function(value)
		if value then
			removeAssets(player)
		else
			equipAssets(player)
		end
	end)
	if not inLobby.Value then
		equipAssets(player)
	end
end

local function trackPlayer(player)
	player.CharacterAdded:Connect(function(character)
		trackCharacter(player, character)
	end)
	if player.Character then
		task.spawn(trackCharacter, player, player.Character)
	end
end

Players.PlayerAdded:Connect(trackPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(trackPlayer, player)
end
