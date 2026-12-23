
local PREMIUM_COLOR = Color3.fromRGB(255, 170, 0) 

local PREMIUM_TAGS = {
	{
		TagText = "PREMIUM",
		TagColor = PREMIUM_COLOR,
	},
}

local appliedSpeakers = {}

local function applyPremiumFormatting(ChatService, speakerName)
	local speaker = ChatService:GetSpeaker(speakerName)
	if not speaker then return end

	local player = speaker:GetPlayer()
	if not player then return end

	local isVIP = player:FindFirstChild("isVIP")
	if isVIP and isVIP.Value then
		if not appliedSpeakers[speakerName] then
			speaker:SetExtraData("NameColor", PREMIUM_COLOR)
			speaker:SetExtraData("Tags", PREMIUM_TAGS)
			appliedSpeakers[speakerName] = true
		end
	end
end

local function Run(ChatService)
	
	ChatService.SpeakerAdded:Connect(function(speakerName)
		task.spawn(function()
			task.wait(1)
			applyPremiumFormatting(ChatService, speakerName)
		end)
	end)

	
	task.spawn(function()
		while task.wait(5) do
			for _, speakerName in ipairs(ChatService:GetSpeakerList()) do
				applyPremiumFormatting(ChatService, speakerName)
			end
		end
	end)

	
	ChatService.SpeakerRemoved:Connect(function(speakerName)
		appliedSpeakers[speakerName] = nil
	end)
end

return Run