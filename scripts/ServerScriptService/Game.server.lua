local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Lighting = game:GetService("Lighting")

local assets = ReplicatedStorage:WaitForChild("Assets")
local roundEvent = assets.Signals.Event
local lobbyEvent = workspace.Game.Signals.Event
local inSession = workspace.Game.Signals.InSession
local serverInSession = workspace.Server:FindFirstChild("InSession")
local mapsFolder = assets.Maps
local gamemodesFolder = assets.Gamemodes
local tornadoesFolder = assets.Tornadoes
local boardFrame = workspace.Game.Specials.MapVoteBoard.UI.Frame

local INTERMISSION_TIME = 20
local FORMING_TIME = 12
local ROUND_TIME = 100
local RESULTS_TIME = 8
local BASE_REWARD = 100
local VIP_REWARD = 200

local FALLBACK_SPAWNS = {
	Vector3.new(44, 64.9, -99),
	Vector3.new(-261, 64.9, -99),
	Vector3.new(-148, 64.9, 167),
	Vector3.new(-148, 64.9, -189),
}

local GAMEMODE_TEXT = {
	["Normal"] = "A tornado! Get to shelter!",
	["Double Trouble"] = "Two tornadoes! Get to shelter!",
	["Triple Threat"] = "THREE tornadoes! Run!",
	["4Nado"] = "FOUR tornadoes! Run!",
	["Unstoppable"] = "The biggest tornado on record!",
	["Toastnado"] = "Toast.",
	["Sharknado"] = "Sharknado is here!",
	["Deadnado"] = "This tornado spits out zombies!",
	["Firenado"] = "This tornado is on fire!",
	["Low Gravity"] = "A tornado in low gravity!",
}

local NORMAL_COUNT = {
	["Double Trouble"] = 2,
	["Triple Threat"] = 3,
	["4Nado"] = 4,
}

local MUSIC = {
	["Sharknado"] = "Destruction_Sharknado",
	["Toastnado"] = "Destruction_Toastnado",
	["Unstoppable"] = "Destruction_Unstoppable",
	["Firenado"] = "Destruction_Firenado",
	["Deadnado"] = "Destruction_Deadnado",
}

local function getBool(name)
	local value = ReplicatedStorage:FindFirstChild(name)
	if not value then
		value = Instance.new("BoolValue")
		value.Name = name
		value.Parent = ReplicatedStorage
	end
	return value
end

local clockActive = getBool("ClockActive")
local roundClockActive = getBool("RoundClockActive")

local disasters
local disasterScript = ServerScriptService:FindFirstChild("Disasters")
if disasterScript then
	local ok, result = pcall(require, disasterScript)
	if ok then
		disasters = result
	else
		warn("[Game] Disasters failed to load:", result)
	end
end

local votes = {}
local votingOpen = false
local contestants = {}
local played = {}
local currentMap = nil
local roundStarted = 0
local clockState = nil
local formattedTime = function(seconds)
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function send(data)
	roundEvent:FireAllClients(data)
end

local function setSession(value)
	inSession.Value = value
	if serverInSession then
		serverInSession.Value = value
	end
end

local function getHumanoid(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and character:FindFirstChild("HumanoidRootPart") then
		return humanoid, character
	end
	return nil
end

local function raycastMap(map, x, z, top)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { map }
	return workspace:Raycast(Vector3.new(x, top, z), Vector3.new(0, -top - 100, 0), params)
end

local function findSpawns(map)
	local spawns = {}
	for _, item in map:GetDescendants() do
		if item:IsA("Vector3Value") and item.Name == "SpawnPoint" then
			local point = item.Value
			local hit = raycastMap(map, point.X, point.Z, point.Y + 40)
			if hit then
				table.insert(spawns, hit.Position + Vector3.new(0, 4, 0))
			end
		elseif item:IsA("SpawnLocation") then
			table.insert(spawns, item.Position + Vector3.new(0, 4, 0))
		end
	end
	if #spawns == 0 then
		for _ = 1, 200 do
			local hit = raycastMap(map, math.random(-220, 180), math.random(-220, 220), 400)
			if hit and hit.Position.Y < 40 then
				table.insert(spawns, hit.Position + Vector3.new(0, 4, 0))
				if #spawns >= 8 then
					break
				end
			end
		end
	end
	if #spawns == 0 then
		return FALLBACK_SPAWNS
	end
	return spawns
end

local currentSpawns = FALLBACK_SPAWNS

local function sendToMap(player)
	local humanoid, character = getHumanoid(player)
	if not humanoid then
		return false
	end
	local inLobby = character:FindFirstChild("InLobby")
	if not inLobby then
		return false
	end
	humanoid.Sit = false
	character:PivotTo(CFrame.new(currentSpawns[math.random(#currentSpawns)]))
	inLobby.Value = false
	return true
end

local function returnToLobby()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local inLobby = character and character:FindFirstChild("InLobby")
		if not getHumanoid(player) or (inLobby and not inLobby.Value) then
			task.spawn(function()
				pcall(player.LoadCharacter, player)
			end)
		end
	end
end

local function countdown(seconds, boomAt)
	clockActive.Value = true
	for remaining = seconds, 0, -1 do
		send({ reason = "CountdownClock", A = true, B = tostring(remaining), C = remaining <= boomAt and remaining > 0 })
		task.wait(1)
	end
	clockActive.Value = false
	send({ reason = "CountdownClock", A = false })
end

local function voteWeight(player)
	local double = player:FindFirstChild("hasDoubleVote")
	return (double and double.Value) and 2 or 1
end

local function tally()
	local totals = { 0, 0, 0 }
	for player, choice in votes do
		if player.Parent then
			totals[choice] += voteWeight(player)
		end
	end
	return totals
end

local function updateBoard()
	local totals = tally()
	for i = 1, 3 do
		local pad = boardFrame:FindFirstChild("VotingPad" .. i)
		if pad then
			pad.Votes.Text = tostring(totals[i])
			pad.Votees.Value = totals[i]
		end
	end
end

local function pickMapChoices()
	local maps = mapsFolder:GetChildren()
	for i = #maps, 2, -1 do
		local j = math.random(i)
		maps[i], maps[j] = maps[j], maps[i]
	end
	local choices = {}
	for i = 1, 3 do
		choices[i] = maps[(i - 1) % #maps + 1]
	end
	return choices
end

local function mapImage(map)
	local image = map:FindFirstChild("Image")
	if image and image:IsA("NumberValue") and image.Value > 0 then
		return "rbxassetid://" .. string.format("%d", image.Value)
	end
	return ""
end

local function voteForMap()
	local choices = pickMapChoices()
	table.clear(votes)
	for i = 1, 3 do
		local pad = boardFrame:FindFirstChild("VotingPad" .. i)
		if pad then
			pad.MapName.Text = choices[i].Name
			pad.MapDecal.Image = mapImage(choices[i])
		end
	end
	updateBoard()
	votingOpen = true
	send({ reason = "startVoting" })
	send({ reason = "PlayMusic", A = "Intermission", B = true })
	countdown(INTERMISSION_TIME, 5)
	votingOpen = false
	send({ reason = "endVoting" })
	send({ reason = "PlayMusic", A = "Intermission", B = false })

	local totals = tally()
	local best = math.max(totals[1], totals[2], totals[3])
	local winners = {}
	for i = 1, 3 do
		if totals[i] == best then
			table.insert(winners, choices[i])
		end
	end
	return winners[math.random(#winners)]
end

local function pickGamemode()
	local options = gamemodesFolder:GetChildren()
	if #options == 0 then
		return "Normal", nil
	end
	local choice = options[math.random(#options)]
	return choice.Name, choice
end

local function gamemodeImage(gamemode)
	local decal = gamemode and gamemode:FindFirstChild("Decal")
	return decal and decal.Value or ""
end

local function warningImage(image)
	return string.match(image, "Images/(.+)$") or string.match(image, "(%d+)%D*$")
end

local function spawnTornadoes(gamemodeName)
	local models = {}
	local special = tornadoesFolder:FindFirstChild(gamemodeName)
	if special and special:IsA("Model") then
		table.insert(models, special)
	else
		local normal = tornadoesFolder.Normal:GetChildren()
		for _ = 1, NORMAL_COUNT[gamemodeName] or 1 do
			if #normal == 0 then
				break
			end
			table.insert(models, table.remove(normal, math.random(#normal)))
		end
	end

	local spawned = {}
	local names = {}
	for index, template in models do
		local tornado = template:Clone()
		tornado.Name = "Tornado" .. index
		table.insert(names, template.Name)
		local core = tornado:FindFirstChild("Car1")
		if core and gamemodeName == "Firenado" then
			local fire = Instance.new("Fire")
			fire.Size = 30
			fire.Heat = 25
			fire.Parent = core
		end
		if core then
			core.Position = Vector3.new(math.random(-200, 200), core.Position.Y, math.random(-200, 200))
			local hold = core:FindFirstChildOfClass("BodyPosition")
			if hold then
				hold.Position = core.Position
			end
		end
		tornado.Parent = workspace
		if core and not core.Anchored then
			pcall(core.SetNetworkOwner, core, nil)
		end
		table.insert(spawned, tornado)
	end
	return spawned, names
end

local function applyMapLighting(map)
	local info = map:FindFirstChild("MapInfo")
	local saved = {}
	local added = {}
	for _, item in Lighting:GetChildren() do
		if item:IsA("Sky") or item:IsA("Atmosphere") then
			table.insert(saved, item)
			item.Parent = nil
		end
	end
	local storm = assets.Weather:FindFirstChild("Storm")
	local atmosphere = info and info:FindFirstChild("MapAtmosphere")
	local sky = storm or (info and info:FindFirstChild("MapSky"))
	for _, template in { sky, atmosphere } do
		local clone = template:Clone()
		clone.Parent = Lighting
		table.insert(added, clone)
	end
	return function()
		for _, item in added do
			item:Destroy()
		end
		for _, item in saved do
			item.Parent = Lighting
		end
	end
end

local function queuedBonus()
	for _, player in Players:GetPlayers() do
		local queued = player:FindFirstChild("QueuedBonus")
		if queued and queued.Value ~= "" then
			local name = queued.Value
			queued.Value = ""
			return name, player
		end
	end
	return nil
end

local function aliveContestants()
	local count = 0
	for player, character in contestants do
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if player.Parent and player.Character == character and humanoid and humanoid.Health > 0 then
			count += 1
		else
			contestants[player] = nil
		end
	end
	return count
end

local function addContestant(player)
	if sendToMap(player) then
		played[player] = true
		contestants[player] = player.Character
	end
end

local cleanups = {}

local function cleanup()
	for i = #cleanups, 1, -1 do
		local ok, err = pcall(cleanups[i])
		if not ok then
			warn("[Game] Cleanup failed:", err)
		end
	end
	table.clear(cleanups)
	table.clear(contestants)
	table.clear(played)
	currentMap = nil
	currentSpawns = FALLBACK_SPAWNS
	clockState = nil
	votingOpen = false
	clockActive.Value = false
	roundClockActive.Value = false
	setSession(false)
	workspace.Gravity = 196.2
	send({ reason = "endVoting" })
	send({ reason = "RoundLoading", A = false })
	send({ reason = "StormWarning", A = false })
	send({ reason = "GameClock", A = false, B = "", C = "" })
	send({ reason = "CountdownClock", A = false })
	for _, music in { "Intermission", "StormForming", "Destruction_Normal", "Destruction_Sharknado", "Destruction_Toastnado", "Destruction_Unstoppable", "Destruction_Firenado", "Destruction_Deadnado" } do
		send({ reason = "PlayMusic", A = music, B = false })
	end
end

local function playRound()
	local mapTemplate = voteForMap()
	local gamemodeName, gamemode = pickGamemode()
	local image = gamemodeImage(gamemode)

	send({ reason = "RoundLoading", A = true, B = { mapName = mapTemplate.Name, mapImage = mapImage(mapTemplate) }, C = { gamemodeImage = image } })
	task.wait(1)

	local map = mapTemplate:Clone()
	map.Name = "CurrentMap"
	map.Parent = workspace
	currentMap = map
	table.insert(cleanups, function()
		map:Destroy()
	end)
	table.insert(cleanups, applyMapLighting(mapTemplate))
	task.wait(2)

	currentSpawns = findSpawns(map)
	if gamemodeName == "Low Gravity" then
		workspace.Gravity = 70
	end
	setSession(true)
	roundStarted = os.clock()
	for _, player in Players:GetPlayers() do
		addContestant(player)
	end
	send({ reason = "RoundLoading", A = false })
	send({ reason = "PlayMusic", A = "StormForming", B = true })
	send({ reason = "StormWarning", A = true, B = warningImage(image) })
	send({ reason = "PlaySound", A = true, B = "WarningSiren" })
	countdown(FORMING_TIME, 3)
	send({ reason = "StormWarning", A = false })
	send({ reason = "PlayMusic", A = "StormForming", B = false })

	local tornadoes, names = spawnTornadoes(gamemodeName)
	table.insert(cleanups, function()
		for _, tornado in tornadoes do
			tornado:Destroy()
		end
		for _, item in workspace:GetChildren() do
			if item.Name == "Zombie" and item:IsA("Model") then
				item:Destroy()
			end
		end
	end)

	local music = MUSIC[gamemodeName] or "Destruction_Normal"
	send({ reason = "PlayMusic", A = music, B = true })

	local message = GAMEMODE_TEXT[gamemodeName] or "Survive!"
	if gamemodeName == "Normal" and names[1] then
		message = "An " .. names[1] .. " tornado! Get to shelter!"
	end

	if disasters and gamemodeName == "Deadnado" then
		local ok, stop = pcall(disasters.start, "Zombie Invasion", map, tornadoes)
		if ok and stop then
			table.insert(cleanups, stop)
		end
	end

	roundClockActive.Value = true
	for remaining = ROUND_TIME, 0, -1 do
		clockState = { reason = "GameClock", A = true, B = message, C = formattedTime(remaining) }
		send(clockState)

		if disasters and remaining == math.floor(ROUND_TIME * 0.7) then
			local bonus, buyer = queuedBonus()
			if bonus then
				local ok, stop = pcall(disasters.start, bonus, map, tornadoes)
				if ok and stop then
					table.insert(cleanups, stop)
					local key = "Bonus_" .. string.gsub(bonus, " ", "")
					send({ reason = "BonusWarning" })
					send({ reason = "PlayMusic", A = key, B = true })
					table.insert(cleanups, function()
						send({ reason = "PlayMusic", A = key, B = false })
					end)
				else
					warn("[Game] Disaster failed:", bonus, stop)
					if buyer.Parent then
						buyer.QueuedBonus.Value = bonus
					end
				end
			end
		end

		if remaining < ROUND_TIME - 5 and aliveContestants() == 0 then
			break
		end
		task.wait(1)
	end
	clockState = nil
	roundClockActive.Value = false
	send({ reason = "GameClock", A = false, B = "", C = "" })
	send({ reason = "PlayMusic", A = music, B = false })

	aliveContestants()
	for player in contestants do
		local survived = player:FindFirstChild("survived")
		local leaderstats = player:FindFirstChild("leaderstats")
		if survived and leaderstats then
			local vip = player:FindFirstChild("isVIP")
			survived.Value = true
			leaderstats.Coins.Value += (vip and vip.Value) and VIP_REWARD or BASE_REWARD
			leaderstats.Survivals.Value += 1
		end
	end
	setSession(false)
	send({ reason = "PlaySound", A = true, B = "VictoryJingle" })
	task.wait(0.5)
	send({ reason = "RoundResults", A = true })
	task.wait(RESULTS_TIME)
	send({ reason = "RoundResults", A = false })
	for _, player in Players:GetPlayers() do
		local survived = player:FindFirstChild("survived")
		if survived then
			survived.Value = false
		end
	end
end

roundEvent.OnServerEvent:Connect(function(player, data)
	if data == "ResetCharacter" then
		local humanoid = getHumanoid(player)
		if humanoid then
			humanoid.Health = 0
		end
		return
	end
	if not votingOpen or type(data) ~= "table" then
		return
	end
	if data.reason == "voteOnMap" then
		local choice = data.itemNum
		if choice == 1 or choice == 2 or choice == 3 then
			votes[player] = choice
			updateBoard()
		end
	elseif data.reason == "removeFromVote" then
		votes[player] = nil
		updateBoard()
	end
end)

local lobbyColorTimes = {}

lobbyEvent.OnServerEvent:Connect(function(player, action, color)
	if action == "EquipAndTeleport" then
		local character = player.Character
		local inLobby = character and character:FindFirstChild("InLobby")
		if not inSession.Value or not currentMap or not inLobby or not inLobby.Value then
			return
		end
		if not played[player] and os.clock() - roundStarted < ROUND_TIME / 2 then
			addContestant(player)
		else
			sendToMap(player)
		end
	elseif action == "ChangeLobbyLight" and typeof(color) == "Color3" then
		if os.clock() - (lobbyColorTimes[player] or 0) < 0.5 then
			return
		end
		lobbyColorTimes[player] = os.clock()
		local lights = workspace:FindFirstChild("LobbyLights")
		if not lights then
			return
		end
		for _, part in lights:GetDescendants() do
			if part:IsA("BasePart") and string.find(part.Name, "Light") and not string.find(part.Name, "Base") then
				part.Color = color
				for _, child in part:GetChildren() do
					if child:IsA("Light") then
						child.Color = color
					end
				end
			end
		end
	end
end)

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		task.wait(2)
		if clockState and player.Parent then
			roundEvent:FireClient(player, clockState)
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	votes[player] = nil
	contestants[player] = nil
	played[player] = nil
	lobbyColorTimes[player] = nil
	updateBoard()
end)

setSession(false)

while true do
	if #Players:GetPlayers() == 0 then
		task.wait(1)
	else
		local ok, err = xpcall(playRound, debug.traceback)
		if not ok then
			warn("[Game] Round failed:", err)
		end
		cleanup()
		returnToLobby()
		task.wait(3)
	end
end
