local Tool = script.Parent
local Handle = Tool:WaitForChild("Handle")

local moneySounds = {
	Handle:WaitForChild("MoneySound1"),
	Handle:WaitForChild("MoneySound2"),
	Handle:WaitForChild("MoneySound3"),
}

local enabled = true

local function onActivated()
	if not enabled then
		return
	end
	enabled = false

	local s = moneySounds[math.random(1, #moneySounds)]
	if s then
		s:Play()
	end

	task.wait(0.6)
	enabled = true
end

script.Parent.Activated:Connect(onActivated)
