local Tool = script.Parent
local Handle = Tool:WaitForChild("Handle")

local angrySounds = {
	Handle:WaitForChild("AngrySound1"),
	Handle:WaitForChild("AngrySound2"),
	Handle:WaitForChild("AngrySound3"),
}

local enabled = true

local function onActivated()
	if not enabled then
		return
	end
	enabled = false

	local s = angrySounds[math.random(1, #angrySounds)]
	if s then
		s:Play()
	end

	task.wait(0.6)
	enabled = true
end

script.Parent.Activated:Connect(onActivated)
