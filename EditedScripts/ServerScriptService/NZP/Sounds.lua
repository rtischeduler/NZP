--!nonstrict
-- Plays NZ:P sounds from the generated SoundIds module (server-side, so everyone hears them).
local Debris = game:GetService("Debris")
local ids = script.Parent:FindFirstChild("SoundIds")
ids = ids and require(ids) or {}

local Sounds = {}

-- at: a BasePart for positional audio, or nil for music. speed: 1 is normal.
function Sounds.play(name, at, speed)
	if not ids[name] then return end -- not uploaded yet
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. ids[name]
	sound.PlaybackSpeed = speed or 1
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 10, 150
	sound.Parent = at or workspace
	sound:Play()
	Debris:AddItem(sound, 30)
end

return Sounds
