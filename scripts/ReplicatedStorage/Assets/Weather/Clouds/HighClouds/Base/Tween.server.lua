local base = script.Parent

local TweenService = game:GetService("TweenService")

base.Position = Vector3.new(421, 630.2, 21)
base.Anchored = true
base.CanCollide = false

local tweenInfo = TweenInfo.new(
	25,
	Enum.EasingStyle.Linear,
	Enum.EasingDirection.In,
	0,
    false,
	0
)

local goal = {Position = Vector3.new(-2000, 630.2, 21)}
local tween = TweenService:Create(base, tweenInfo, goal)
tween:Play()
