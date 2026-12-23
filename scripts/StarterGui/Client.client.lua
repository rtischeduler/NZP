local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local ui = player:WaitForChild("PlayerGui"):WaitForChild("UI")
local hud = ui:WaitForChild("HUD")
local center = hud:WaitForChild("HUDCenter")
local signals = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Signals")
local event = signals:WaitForChild("Event")
local gameSignals = workspace:WaitForChild("Game"):WaitForChild("Signals")
local fEvent = gameSignals:WaitForChild("FEvent")

local TIPS = {
	"Please stay indoors during a tornado!",
	"Hold LEFT SHIFT to sprint away from a tornado.",
	"Want to betray your friends? Spawn bonus disasters in the shop!",
	"Many maps hold secret areas that can save you.",
	"This game is constantly updated!",
}

local voteConnection = nil
local currentVote = nil
local bonusToken = 0

local function stopVoting()
	if voteConnection then
		voteConnection:Disconnect()
		voteConnection = nil
	end
	currentVote = nil
end

local function padUnderPlayer()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local result = workspace:Raycast(root.Position, Vector3.new(0, -20, 0), params)
	if result then
		return tonumber(string.match(result.Instance.Name, "^VotingPad(%d)$"))
	end
	return nil
end

local function startVoting()
	stopVoting()
	local elapsed = 0
	voteConnection = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.15 then
			return
		end
		elapsed = 0
		local pad = padUnderPlayer()
		if pad == currentVote then
			return
		end
		currentVote = pad
		if pad then
			event:FireServer({ reason = "voteOnMap", itemNum = pad })
		else
			event:FireServer({ reason = "removeFromVote" })
		end
	end)
end

local function fade(visible)
	local frame = ui:FindFirstChild("Fade")
	if not frame then
		return
	end
	frame.Visible = true
	frame.BackgroundTransparency = visible and 1 or 0
	local tween = TweenService:Create(frame, TweenInfo.new(1), { BackgroundTransparency = visible and 0 or 1 })
	tween:Play()
	if not visible then
		tween.Completed:Connect(function()
			frame.Visible = false
		end)
	end
end

local function playMusic(name, playing)
	local music = SoundService.Music
	local sounds = {}
	if name == "Intermission" then
		sounds = music.Intermission:GetChildren()
	elseif name == "StormForming" then
		sounds = music.StormForming:GetChildren()
	elseif name == "Destruction_Normal" then
		sounds = music.Destruction.Normal:GetChildren()
	else
		local trackName = string.match(name, "^Destruction_(.+)$")
		if not trackName then
			local bonus = string.match(name, "^Bonus_(.+)$")
			trackName = bonus and (bonus .. "_Bonus")
		end
		local sound = trackName and music.Destruction:FindFirstChild(trackName)
		if sound then
			sounds = { sound }
		end
	end
	for _, sound in sounds do
		sound:Stop()
	end
	if playing and #sounds > 0 then
		sounds[math.random(#sounds)]:Play()
	end
end

local function playUISound(name, playing)
	local sound = SoundService.UI_Sound:FindFirstChild(name)
	if not sound then
		return
	end
	if playing then
		sound:Play()
	else
		sound:Stop()
	end
end

local function roundLoading(data)
	local frame = center:FindFirstChild("RoundLoad")
	if not frame then
		return
	end
	if not data.A then
		if frame.Visible then
			fade(false)
		end
		frame.Visible = false
		frame.Offer.Visible = false
		return
	end
	frame.Visible = true
	frame.Body.Message.Text = TIPS[math.random(#TIPS)]
	frame.Map.MapImage.Image = data.B.mapImage
	frame.Map.MapName.Text = data.B.mapName
	frame.Gamemode.GamemodeImage.Image = data.C.gamemodeImage
	if math.random(4) == 1 then
		local offers = { "Offer_GravityCoil", "Offer_BloxsterPRL" }
		frame.Offer.Offer.Image = "rbxgameasset://Images/" .. offers[math.random(#offers)]
		frame.Offer.Visible = true
	end
end

local function stormWarning(data)
	local frame = center:FindFirstChild("StormWarning")
	if not frame then
		return
	end
	frame.Visible = data.A == true
	if data.A and data.B then
		local prefix = tonumber(data.B) and "rbxassetid://" or "rbxgameasset://Images/"
		frame.Frame.Text.Image = prefix .. data.B
	end
end

local function roundResults(show)
	local results = center:FindFirstChild("RoundResults")
	if not results then
		return
	end
	if not show then
		results.Visible = false
		results.Offer.Visible = false
		return
	end
	local list = results.Body.Survivors
	for _, child in list:GetChildren() do
		if child.Name == "SurvivorLabel" then
			child:Destroy()
		end
	end
	local offset = 0
	local survivors = {}
	for _, other in Players:GetPlayers() do
		local survived = other:FindFirstChild("survived")
		if survived and survived.Value then
			table.insert(survivors, other)
		end
	end
	list.NoSurvivors.Visible = #survivors == 0
	results.Visible = true
	for _, other in survivors do
		local vip = other:FindFirstChild("isVIP")
		local isVIP = vip ~= nil and vip.Value
		local label = list.Template:Clone()
		label.Name = "SurvivorLabel"
		label.SurvivorName.Text = other.Name
		label.Coins.Text = isVIP and "+200 Coins" or "+100 Coins"
		label.Premium.Visible = isVIP
		label.Position = UDim2.new(0, 0, offset, 0)
		label.Visible = true
		label.Parent = list
		offset += 0.05
		if other == player and math.random(4) == 1 then
			results.Offer.Visible = true
		end
	end
end

local function bonusWarning()
	local frame = hud:FindFirstChild("BonusWarning", true) or ui:FindFirstChild("BonusWarning")
	playUISound("Boom", true)
	if not frame then
		return
	end
	bonusToken += 1
	local token = bonusToken
	frame.Visible = true
	frame:TweenPosition(UDim2.new(0, 0, 2, 0), "Out", "Quad", 1, true)
	task.delay(5, function()
		if token ~= bonusToken or not frame.Parent then
			return
		end
		frame:TweenPosition(UDim2.new(-5, 0, 2, 0), "Out", "Quad", 1, true)
		task.wait(1)
		if token == bonusToken then
			frame.Visible = false
		end
	end)
end

local handlers = {
	startVoting = startVoting,
	endVoting = stopVoting,
	RoundLoading = roundLoading,
	StormWarning = stormWarning,
	BonusWarning = bonusWarning,
	Fade = function(data)
		fade(data.A)
	end,
	CountdownClock = function(data)
		local clock = center:FindFirstChild("Clock")
		if clock then
			clock.Visible = data.A == true
			if data.A then
				clock.Clock.Text = data.B
			end
		end
		if data.C then
			playUISound("Boom", true)
		end
	end,
	PlayMusic = function(data)
		playMusic(data.A, data.B)
	end,
	PlaySound = function(data)
		playUISound(data.B, data.A)
	end,
	GameClock = function(data)
		local clock = center:FindFirstChild("RoundClock")
		if clock then
			clock.Visible = data.A == true
			clock.Frame.Message.Text = data.B
			clock.Clock.Text = data.C
		end
	end,
	RoundResults = function(data)
		roundResults(data.A)
	end,
}

event.OnClientEvent:Connect(function(data)
	local handler = type(data) == "table" and handlers[data.reason]
	if handler then
		handler(data)
	end
end)

startVoting()

local entrance = workspace:WaitForChild("PremiumEntrance", 30)
if entrance and fEvent:InvokeServer("PremiumCheck") then
	entrance.CanCollide = false
end
