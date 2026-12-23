local player = game.Players.LocalPlayer
local serverEvent = game.Workspace.Game.Signals.Event
local db = game.ReplicatedStorage.Database
local repAcc = game.ReplicatedStorage.Accessories
local repEff = game.ReplicatedStorage.Effects

local EMPTY_SLOT_IMG = "rbxassetid://935067437"

-- Wait for character and inventory
local character = player.Character or player.CharacterAdded:Wait()
local inventory = player:WaitForChild("Inventory", 30)
if not inventory then return end

local shopPath = script.Parent
local invPath = shopPath.Parent.Inventory

-- ============================================================
-- ITEM DATABASE: name -> {id, price, category, image}
-- ============================================================
local ITEMS = {}

for _, cat in ipairs({"Accessories", "Effects", "Upgrades"}) do
	local dbFolder = db:FindFirstChild(cat)
	if dbFolder then
		for _, entry in ipairs(dbFolder:GetChildren()) do
			if entry:IsA("NumberValue") then
				ITEMS[entry.Name] = {
					id = entry.Value,
					category = cat,
				}
			end
		end
	end
end

-- ============================================================
-- SHOP: Wire up all buy buttons
-- ============================================================
local PREMIUM_GAMEPASS_ID = 1840007978

local PREMIUM_ITEMS = {
	["Cheeseburger"] = true,
	["Moneybag"] = true,
	["IHateTornadoesSign"] = true,
	["Goblet"] = true,
	["MLG"] = true,
}

local function setupShopItem(itemBtn, category)
	local itemName = itemBtn.Name
	local itemData = ITEMS[itemName]
	if not itemData then return end

	local priceLabel = itemBtn:FindFirstChild("Price")
	if not priceLabel then return end

	-- Parse price from text like "300 Coins" or "1,500 Coins"
	local priceText = priceLabel.Text
	local cleanedText = priceText:gsub(",", "")
	local priceNum = tonumber(cleanedText:match("(%d+)")) or 0

	-- Check if already owned on open
	local function checkOwned()
		local invFolder = inventory:FindFirstChild(category)
		if invFolder then
			for _, owned in ipairs(invFolder:GetChildren()) do
				if owned:IsA("ValueBase") and owned.Value == itemData.id then
					priceLabel.Text = "OWNED"
					priceLabel.TextColor3 = Color3.new(0.33, 0.67, 1)
					return true
				end
			end
		end
		return false
	end

	checkOwned()

	-- Premium item visual indicator
	local isPremium = PREMIUM_ITEMS[itemName]
	local displayText = priceText
	local displayColor = Color3.new(1, 1, 0)
	if isPremium and priceLabel.Text ~= "OWNED" then
		displayText = priceText .. " (VIP)"
		displayColor = Color3.fromRGB(255, 170, 0)
		priceLabel.Text = displayText
		priceLabel.TextColor3 = displayColor
	end

	-- Listen for new ownership
	local invFolder = inventory:FindFirstChild(category)
	if invFolder then
		invFolder.ChildAdded:Connect(function(child)
			if child:IsA("ValueBase") and child.Value == itemData.id then
				priceLabel.Text = "OWNED"
				priceLabel.TextColor3 = Color3.new(0.33, 0.67, 1)
			end
		end)
	end

	-- Buy on click
	itemBtn.MouseButton1Click:Connect(function()
		if priceLabel.Text == "OWNED" then return end

		-- Premium item check
		if isPremium then
			local isVIP = player:FindFirstChild("isVIP")
			if not isVIP or not isVIP.Value then
				-- priceLabel.Text = "PREMIUM ONLY"
				-- priceLabel.TextColor3 = Color3.new(1, 0.5, 0)
				task.wait(2)
				priceLabel.Text = displayText
				priceLabel.TextColor3 = displayColor
				game:GetService("MarketplaceService"):PromptGamePassPurchase(player, PREMIUM_GAMEPASS_ID)
				return
			end
		end

		local leaderstats = player:FindFirstChild("leaderstats")
		if not leaderstats then return end
		local coins = leaderstats:FindFirstChild("Coins")
		if not coins then return end

		if coins.Value < priceNum then
			priceLabel.Text = "NOT ENOUGH"
			priceLabel.TextColor3 = Color3.new(1, 0.3, 0.3)
			task.wait(1.5)
			priceLabel.Text = displayText
			priceLabel.TextColor3 = displayColor
			return
		end

		-- Fire server: BuyItem(category, tierId, itemId, cost)
		-- cost is negative (deduction)
		serverEvent:FireServer("BuyItem", category, itemData.id, itemData.id, -priceNum)
	end)
end

-- Wire up Accessories shop items
local accList = shopPath.Body.Accessories.List
for _, itemBtn in ipairs(accList:GetChildren()) do
	if itemBtn:IsA("ImageButton") and itemBtn.Name ~= "BuyMore" then
		setupShopItem(itemBtn, "Accessories")
	end
end

-- Wire up Effects shop items
local effList = shopPath.Body.Effects.List
for _, itemBtn in ipairs(effList:GetChildren()) do
	if itemBtn:IsA("ImageButton") and itemBtn.Name ~= "BuyMore" then
		setupShopItem(itemBtn, "Effects")
	end
end

-- Wire up Upgrades shop items
local upgList = shopPath.Body.Upgrades.List
for _, itemFrame in ipairs(upgList:GetChildren()) do
	if (itemFrame:IsA("Frame") or itemFrame:IsA("ImageButton")) and itemFrame.Name ~= "BuyMore" then
		local buyBtn = itemFrame:FindFirstChild("Buy")
		if buyBtn then
			local itemName = itemFrame.Name
			local itemData = ITEMS[itemName]
			if itemData then
				local priceLabel = itemFrame:FindFirstChild("Price")
				if priceLabel then
					local priceText = priceLabel.Text
					local cleanedText = priceText:gsub(",", "")
					local priceNum = tonumber(cleanedText:match("(%d+)")) or 0

					local function checkOwnedUpg()
						local invFolder = inventory:FindFirstChild("Upgrades")
						if invFolder then
							for _, owned in ipairs(invFolder:GetChildren()) do
								if owned:IsA("ValueBase") and owned.Value == itemData.id then
									priceLabel.Text = "OWNED"
									priceLabel.TextColor3 = Color3.new(0.33, 0.67, 1)
									if buyBtn:IsA("TextButton") then buyBtn.Visible = false end
									return true
								end
							end
						end
						return false
					end

					checkOwnedUpg()

					local invFolder = inventory:FindFirstChild("Upgrades")
					if invFolder then
						invFolder.ChildAdded:Connect(function(child)
							if child:IsA("ValueBase") and child.Value == itemData.id then
								priceLabel.Text = "OWNED"
								priceLabel.TextColor3 = Color3.new(0.33, 0.67, 1)
								if buyBtn:IsA("TextButton") then buyBtn.Visible = false end
							end
						end)
					end

					buyBtn.MouseButton1Click:Connect(function()
						if priceLabel.Text == "OWNED" then return end

						local leaderstats = player:FindFirstChild("leaderstats")
						if not leaderstats then return end
						local coins = leaderstats:FindFirstChild("Coins")
						if not coins then return end

						if coins.Value < priceNum then
							priceLabel.Text = "NOT ENOUGH"
							priceLabel.TextColor3 = Color3.new(1, 0.3, 0.3)
							task.wait(1.5)
							priceLabel.Text = priceText
							priceLabel.TextColor3 = Color3.new(1, 1, 1)
							return
						end

						serverEvent:FireServer("BuyItem", "Upgrades", itemData.id, itemData.id, -priceNum)
					end)
				end
			end
		end
	end
end

-- Wire up BonusDisasters shop items
local bdList = shopPath.Body.BonusDisasters.List
for _, itemBtn in ipairs(bdList:GetChildren()) do
	if itemBtn:IsA("ImageButton") then
		local itemName = itemBtn.Name
		local priceLabel = itemBtn:FindFirstChild("Price")
		if priceLabel then
			local priceText = priceLabel.Text
			local cleanedText = priceText:gsub(",", "")
			local priceNum = tonumber(cleanedText:match("(%d+)")) or 0

			itemBtn.MouseButton1Click:Connect(function()
				if priceLabel.Text == "OWNED" then return end

				if itemName == "Zombie Invasion" then
					local isVIP = player:FindFirstChild("isVIP")
					if not isVIP or not isVIP.Value then
						priceLabel.Text = "PREMIUM ONLY"
						priceLabel.TextColor3 = Color3.fromRGB(255, 170, 0)
						task.wait(2)
						priceLabel.Text = priceText
						priceLabel.TextColor3 = Color3.new(1, 1, 1)
						game:GetService("MarketplaceService"):PromptGamePassPurchase(player, PREMIUM_GAMEPASS_ID)
						return
					end
				end

				local leaderstats = player:FindFirstChild("leaderstats")
				if not leaderstats then return end
				local coins = leaderstats:FindFirstChild("Coins")
				if not coins then return end

				if coins.Value < priceNum then
					priceLabel.Text = "NOT ENOUGH"
					priceLabel.TextColor3 = Color3.new(1, 0.3, 0.3)
					task.wait(1.5)
					priceLabel.Text = priceText
					priceLabel.TextColor3 = Color3.new(1, 1, 1)
					return
				end

				-- Bonus disasters are stored as Upgrades with special IDs
				-- Find the ID from the disaster name mapping
				local disasterMap = {
					["Flood"] = 101,
					["Hurricane"] = 102,
					["Meteors"] = 103,
					["Zombie Invasion"] = 104,
					["Atomic Bomb"] = 105,
				}
				local disasterId = disasterMap[itemName]
				if disasterId then
					serverEvent:FireServer("BuyItem", "Upgrades", disasterId, disasterId, -priceNum)
				end
			end)
		end
	end
end

-- Wire up BuyMore buttons in inventory to open shop
local function setupBuyMore(listFolder, shopCategory)
	local buyMore = listFolder:FindFirstChild("BuyMore")
	if buyMore then
		buyMore.MouseButton1Click:Connect(function()
			-- Open the shop to the relevant category
			local shopFrame = shopPath.Parent.Shop
			if shopFrame then
				shopFrame.Visible = true
				shopFrame.Position = UDim2.new(0, 0, 0, 0)
				-- Navigate to the right tab
				local home = shopPath.Body.Home
				if home then home.Visible = false end
				local target = shopPath.Body:FindFirstChild(shopCategory)
				if target then
					target.Visible = true
					target.Position = UDim2.new(0, 0, 0, 0)
				end
			end
		end)
	end
end

setupBuyMore(invPath.Body.Accessories.List, "Accessories")
setupBuyMore(invPath.Body.Effects.List, "Effects")
setupBuyMore(invPath.Body.Upgrades.List, "Upgrades")

-- Wire up BuyTwoSlot button
local buyTwoSlot = invPath.Body.Upgrades:FindFirstChild("BuyTwoSlot")
if buyTwoSlot then
	buyTwoSlot.MouseButton1Click:Connect(function()
		local fEvent = game.Workspace.Game.Signals.FEvent
		local hasSlot = fEvent:InvokeServer("TwoSlotUpgrade")
		if hasSlot then
			-- Already has second slot, hide the button
			buyTwoSlot.Visible = false
		end
	end)

	-- Check if already has second slot on load
	local hasSlotSv = inventory:FindFirstChild("HasSecondSlot")
	if hasSlotSv and hasSlotSv.Value then
		buyTwoSlot.Visible = false
	end

	if hasSlotSv then
		hasSlotSv.Changed:Connect(function()
			if hasSlotSv.Value then
				buyTwoSlot.Visible = false
			end
		end)
	end
end

-- ============================================================
-- INVENTORY: Show owned items, handle equipping
-- ============================================================

-- Helper: find first empty accessory slot name
local function findEmptyAccSlot()
	for i = 1, 5 do
		local slotName = i == 1 and "Equipped_Accessory" or ("Equipped_Accessory" .. i)
		local sv = inventory:FindFirstChild(slotName)
		if sv and sv.Value == "" then
			return slotName, i
		end
	end
	return nil, nil
end

-- Helper: find first empty upgrade slot name
local function findEmptyUpgSlot()
	for i = 1, 2 do
		local slotName = i == 1 and "Equipped_Upgrade" or "Equipped_Upgrade2"
		local sv = inventory:FindFirstChild(slotName)
		if sv and sv.Value == "" then
			return slotName, i
		end
	end
	return nil, nil
end

-- Helper: update equipped slot visuals
local function updateAccEquippedSlots()
	local accBody = invPath.Body.Accessories
	for i = 1, 5 do
		local slotUIName = i == 1 and "Equipped" or ("Equipped" .. i)
		local slotUI = accBody:FindFirstChild(slotUIName)
		if slotUI then
			local svName = i == 1 and "Equipped_Accessory" or ("Equipped_Accessory" .. i)
			local sv = inventory:FindFirstChild(svName)
			if sv then
				if sv.Value ~= "" then
					-- Find the inventory list item to get its image
					local listItem = accBody.List:FindFirstChild(sv.Value)
					if listItem then
						slotUI.Image = listItem.Image
					end
				else
					slotUI.Image = EMPTY_SLOT_IMG
				end
			end
		end
	end
end

local function updateEffEquippedSlot()
	local effBody = invPath.Body.Effects
	local slotUI = effBody:FindFirstChild("Equipped")
	if slotUI then
		local sv = inventory:FindFirstChild("Equipped_Effect")
		if sv then
			if sv.Value ~= "" then
				local listItem = effBody.List:FindFirstChild(sv.Value)
				if listItem then
					slotUI.Image = listItem.Image
				end
			else
					slotUI.Image = EMPTY_SLOT_IMG
			end
		end
	end
end

local function updateUpgEquippedSlots()
	local upgBody = invPath.Body.Upgrades
	for i = 1, 2 do
		local slotUIName = i == 1 and "Equipped" or "Equipped2"
		local slotUI = upgBody:FindFirstChild(slotUIName)
		if slotUI then
			local svName = i == 1 and "Equipped_Upgrade" or "Equipped_Upgrade2"
			local sv = inventory:FindFirstChild(svName)
			if sv then
				if sv.Value ~= "" then
					local listItem = upgBody.List:FindFirstChild(sv.Value)
					if listItem then
						slotUI.Image = listItem.Image
					end
				else
					slotUI.Image = EMPTY_SLOT_IMG
				end
			end
		end
	end
end

-- Show owned accessories in inventory
local function refreshInventoryAccessories()
	local accList = invPath.Body.Accessories.List
	local accOwned = {}
	local accFolder = inventory:FindFirstChild("Accessories")
	if accFolder then
		for _, owned in ipairs(accFolder:GetChildren()) do
			if owned:IsA("ValueBase") and owned.Name == "1" then
				-- Find the name from DB
				local dbFolder = db:FindFirstChild("Accessories")
				if dbFolder then
					for _, dbItem in ipairs(dbFolder:GetChildren()) do
						if dbItem.Value == owned.Value then
							table.insert(accOwned, dbItem.Name)
							break
						end
					end
				end
			end
		end
	end

	-- Hide all first, then show owned
	for _, itemBtn in ipairs(accList:GetChildren()) do
		if itemBtn:IsA("ImageButton") and itemBtn.Name ~= "BuyMore" then
			itemBtn.Visible = false
		end
	end

	-- Position and show owned items
	local lastItem = nil
	for _, name in ipairs(accOwned) do
		local itemBtn = accList:FindFirstChild(name)
		if itemBtn then
			itemBtn.Visible = true
			if lastItem then
				if lastItem.Position.X.Scale >= 0.6 then
					itemBtn.Position = UDim2.new(0.01, 0, lastItem.Position.Y.Scale + 0.11, 0)
				else
					itemBtn.Position = UDim2.new(lastItem.Position.X.Scale + 0.34, 0, lastItem.Position.Y.Scale, 0)
					end
			else
				itemBtn.Position = UDim2.new(0.01, 0, 0.01, 0)
			end
			lastItem = itemBtn
		end
	end

	-- Position BuyMore after last item
	local buyMore = accList:FindFirstChild("BuyMore")
	if buyMore then
		if lastItem then
			if lastItem.Position.X.Scale >= 0.6 then
				buyMore.Position = UDim2.new(0.01, 0, lastItem.Position.Y.Scale + 0.11, 0)
			else
				buyMore.Position = UDim2.new(lastItem.Position.X.Scale + 0.34, 0, lastItem.Position.Y.Scale, 0)
			end
		else
			buyMore.Position = UDim2.new(0.01, 0, 0.01, 0)
		end
	end

	updateAccEquippedSlots()
end

-- Show owned effects in inventory
local function refreshInventoryEffects()
	local effList = invPath.Body.Effects.List
	local effOwned = {}
	local effFolder = inventory:FindFirstChild("Effects")
	if effFolder then
		for _, owned in ipairs(effFolder:GetChildren()) do
			if owned:IsA("ValueBase") and owned.Name == "2" then
				local dbFolder = db:FindFirstChild("Effects")
				if dbFolder then
					for _, dbItem in ipairs(dbFolder:GetChildren()) do
						if dbItem.Value == owned.Value then
							table.insert(effOwned, dbItem.Name)
							break
						end
					end
				end
			end
		end
	end

	for _, itemBtn in ipairs(effList:GetChildren()) do
		if itemBtn:IsA("ImageButton") and itemBtn.Name ~= "BuyMore" then
			itemBtn.Visible = false
		end
	end

	local lastItem = nil
	for _, name in ipairs(effOwned) do
		local itemBtn = effList:FindFirstChild(name)
		if itemBtn then
			itemBtn.Visible = true
			if lastItem then
				if lastItem.Position.X.Scale >= 0.6 then
					itemBtn.Position = UDim2.new(0.01, 0, lastItem.Position.Y.Scale + 0.11, 0)
			else
				itemBtn.Position = UDim2.new(lastItem.Position.X.Scale + 0.34, 0, lastItem.Position.Y.Scale, 0)
			end
			else
				itemBtn.Position = UDim2.new(0.01, 0, 0.01, 0)
			end
			lastItem = itemBtn
		end
	end

	local buyMore = effList:FindFirstChild("BuyMore")
	if buyMore then
		if lastItem then
			if lastItem.Position.X.Scale >= 0.6 then
				buyMore.Position = UDim2.new(0.01, 0, lastItem.Position.Y.Scale + 0.11, 0)
			else
				buyMore.Position = UDim2.new(lastItem.Position.X.Scale + 0.34, 0, lastItem.Position.Y.Scale, 0)
			end
		else
			buyMore.Position = UDim2.new(0.01, 0, 0.01, 0)
		end
	end

	updateEffEquippedSlot()
end

-- Show owned upgrades in inventory
-- Upgrade buttons are taller (0.15 vs 0.10), so use larger row spacing
local UPG_ROW_SPACING = 0.16
local function refreshInventoryUpgrades()
	local upgList = invPath.Body.Upgrades.List
	local upgOwned = {}
	local upgFolder = inventory:FindFirstChild("Upgrades")
	if upgFolder then
		for _, owned in ipairs(upgFolder:GetChildren()) do
			if owned:IsA("ValueBase") and owned.Name == "3" then
				local dbFolder = db:FindFirstChild("Upgrades")
				if dbFolder then
					for _, dbItem in ipairs(dbFolder:GetChildren()) do
						if dbItem.Value == owned.Value then
							table.insert(upgOwned, dbItem.Name)
							break
						end
					end
				end
			end
		end
	end

	for _, itemBtn in ipairs(upgList:GetChildren()) do
		if itemBtn:IsA("ImageButton") and itemBtn.Name ~= "BuyMore" then
			itemBtn.Visible = false
		end
	end

	local lastItem = nil
	for _, name in ipairs(upgOwned) do
		local itemBtn = upgList:FindFirstChild(name)
		if itemBtn then
			itemBtn.Visible = true
			if lastItem then
				if lastItem.Position.X.Scale >= 0.6 then
					itemBtn.Position = UDim2.new(0.01, 0, lastItem.Position.Y.Scale + UPG_ROW_SPACING, 0)
				else
					itemBtn.Position = UDim2.new(lastItem.Position.X.Scale + 0.34, 0, lastItem.Position.Y.Scale, 0)
				end
			else
				itemBtn.Position = UDim2.new(0.01, 0, 0.01, 0)
			end
			lastItem = itemBtn
		end
	end

	local buyMore = upgList:FindFirstChild("BuyMore")
	if buyMore then
		if lastItem then
			if lastItem.Position.X.Scale >= 0.6 then
				buyMore.Position = UDim2.new(0.01, 0, lastItem.Position.Y.Scale + UPG_ROW_SPACING, 0)
			else
				buyMore.Position = UDim2.new(lastItem.Position.X.Scale + 0.34, 0, lastItem.Position.Y.Scale, 0)
			end
		else
			buyMore.Position = UDim2.new(0.01, 0, 0.01, 0)
		end
	end

	updateUpgEquippedSlots()
end

-- ============================================================
-- INVENTORY: Wire up item click -> equip
-- ============================================================

-- Accessory items: click to equip into first empty slot
for _, itemBtn in ipairs(invPath.Body.Accessories.List:GetChildren()) do
	if itemBtn:IsA("ImageButton") and itemBtn.Name ~= "BuyMore" then
		itemBtn.MouseButton1Click:Connect(function()
			if not itemBtn.Visible then return end
			local itemName = itemBtn.Name

			-- Find first empty slot
			local slotName, slotIdx = findEmptyAccSlot()
			if not slotName then
				-- All slots full, replace slot 1
				slotName = "Equipped_Accessory"
				slotIdx = 1
			end

			-- Equip on server
			if slotIdx == 1 then
				serverEvent:FireServer("EquipAsset", "Accessory", itemName)
			else
				serverEvent:FireServer("EquipAssetSlot", slotName, itemName)
			end

			updateAccEquippedSlots()
		end)
	end
end

-- Effect items: click to equip
for _, itemBtn in ipairs(invPath.Body.Effects.List:GetChildren()) do
	if itemBtn:IsA("ImageButton") and itemBtn.Name ~= "BuyMore" then
		itemBtn.MouseButton1Click:Connect(function()
			if not itemBtn.Visible then return end
			local itemName = itemBtn.Name
			serverEvent:FireServer("EquipAsset", "Effect", itemName)
			updateEffEquippedSlot()
		end)
	end
end

-- Upgrade items: click to equip
for _, itemBtn in ipairs(invPath.Body.Upgrades.List:GetChildren()) do
	if itemBtn:IsA("ImageButton") and itemBtn.Name ~= "BuyMore" then
		itemBtn.MouseButton1Click:Connect(function()
			if not itemBtn.Visible then return end
			local itemName = itemBtn.Name

			local slotName, slotIdx = findEmptyUpgSlot()
			if not slotName then
				slotName = "Equipped_Upgrade"
				slotIdx = 1
			end

			if slotIdx == 1 then
				serverEvent:FireServer("EquipAsset", "Upgrade", itemName)
			else
				serverEvent:FireServer("EquipAssetSlot", slotName, itemName)
			end

			updateUpgEquippedSlots()
		end)
	end
end

-- ============================================================
-- INVENTORY: Wire up equipped slot click -> unequip
-- ============================================================

-- Accessory equipped slots
for i = 1, 5 do
	local slotUIName = i == 1 and "Equipped" or ("Equipped" .. i)
	local slotUI = invPath.Body.Accessories:FindFirstChild(slotUIName)
	if slotUI then
		slotUI.MouseButton1Click:Connect(function()
			if slotUI.Image ~= EMPTY_SLOT_IMG then
				local slotType = i == 1 and "Accessory" or ("Accessory" .. i)
				serverEvent:FireServer("UnEquipAsset", slotType)
				slotUI.Image = EMPTY_SLOT_IMG
			end
		end)
	end
end

-- Effect equipped slot
local effSlotUI = invPath.Body.Effects:FindFirstChild("Equipped")
if effSlotUI then
	effSlotUI.MouseButton1Click:Connect(function()
		if effSlotUI.Image ~= EMPTY_SLOT_IMG then
			serverEvent:FireServer("UnEquipAsset", "Effect")
		effSlotUI.Image = EMPTY_SLOT_IMG
		end
	end)
end

-- Upgrade equipped slots
for i = 1, 2 do
	local slotUIName = i == 1 and "Equipped" or "Equipped2"
	local slotUI = invPath.Body.Upgrades:FindFirstChild(slotUIName)
	if slotUI then
		slotUI.MouseButton1Click:Connect(function()
			if slotUI.Image ~= EMPTY_SLOT_IMG then
				local slotType = i == 1 and "Upgrade" or "Upgrade2"
				serverEvent:FireServer("UnEquipAsset", slotType)
				slotUI.Image = EMPTY_SLOT_IMG
			end
		end)
	end
end

-- ============================================================
-- INVENTORY: Listen for equipped value changes to update UI
-- ============================================================
for _, svName in ipairs({"Equipped_Accessory", "Equipped_Accessory2", "Equipped_Accessory3", "Equipped_Accessory4", "Equipped_Accessory5"}) do
	local sv = inventory:FindFirstChild(svName)
	if sv then
		sv.Changed:Connect(function()
			updateAccEquippedSlots()
		end)
	end
end

local effSv = inventory:FindFirstChild("Equipped_Effect")
if effSv then
	effSv.Changed:Connect(function()
		updateEffEquippedSlot()
	end)
end

for _, svName in ipairs({"Equipped_Upgrade", "Equipped_Upgrade2"}) do
	local sv = inventory:FindFirstChild(svName)
	if sv then
		sv.Changed:Connect(function()
			updateUpgEquippedSlots()
		end)
	end
end

-- ============================================================
-- INVENTORY: Listen for new items to refresh visibility
-- ============================================================
local accFolder = inventory:FindFirstChild("Accessories")
if accFolder then
	accFolder.ChildAdded:Connect(function()
		refreshInventoryAccessories()
	end)
end

local effFolderInv = inventory:FindFirstChild("Effects")
if effFolderInv then
	effFolderInv.ChildAdded:Connect(function()
		refreshInventoryEffects()
	end)
end

local upgFolderInv = inventory:FindFirstChild("Upgrades")
if upgFolderInv then
	upgFolderInv.ChildAdded:Connect(function()
		refreshInventoryUpgrades()
	end)
end

-- ============================================================
-- INITIAL LOAD: Refresh everything on start
-- ============================================================
refreshInventoryAccessories()
refreshInventoryEffects()
refreshInventoryUpgrades()