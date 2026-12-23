local Tool = script.Parent
local Handle = Tool:WaitForChild("Handle")

local sounds = {}
for _, child in ipairs(Handle:GetChildren()) do
	if child:IsA("Sound") then
		table.insert(sounds, child)
	end
end

local enabled = true

local function onActivated()
	if not enabled then
		return
	end
	enabled = false

	if #sounds > 0 then
		local s = sounds[math.random(1, #sounds)]
		s:Play()
	end

	task.wait(0.5)
	enabled = true
end

script.Parent.Activated:Connect(onActivated)
