local Tool = script.Parent

local function onEquipped(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end

	local animation = Tool:FindFirstChildOfClass("Animation")
	if not animation then
		return
	end

	local track = animator:LoadAnimation(animation)
	track:Play()
end

script.Parent.Equipped:Connect(onEquipped)
