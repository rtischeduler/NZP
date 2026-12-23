local Tool = script.Parent
local Handle = Tool:WaitForChild("Handle")
local Motor = Tool:WaitForChild("Motor")
local PointLight = Handle:WaitForChild("PointLight")
local Sound = Handle:WaitForChild("Sound")

local enabled = true
local open = false

local function onActivated()
	if not enabled then
		return
	end
	enabled = false

	open = not open

	if open then
		Motor:DesiredAngle = math.rad(90)
		PointLight.Enabled = true
		Sound:Play()
	else
		Motor:DesiredAngle = 0
		PointLight.Enabled = false
		Sound:Stop()
	end

	task.wait(0.5)
	enabled = true
end

local function onUnequipped()
	Motor.DesiredAngle = 0
	PointLight.Enabled = false
	Sound:Stop()
	open = false
end

script.Parent.Activated:Connect(onActivated)
script.Parent.Unequipped:Connect(onUnequipped)
