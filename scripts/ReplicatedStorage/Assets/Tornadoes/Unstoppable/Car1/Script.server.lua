game:GetService("TweenService"):Create(script.Parent,TweenInfo.new(
    1.2,
    Enum.EasingStyle.Linear,
    Enum.EasingDirection.In,
    -1,
    false,
    0),
{Orientation = Vector3.new(0,360,0)}):Play()
