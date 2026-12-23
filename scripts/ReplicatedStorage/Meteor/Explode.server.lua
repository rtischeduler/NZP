local part = script.Parent

local function explode()
	script.Parent.Sound:Play()
	local explosion = Instance.new('Explosion')
	explosion.Position = part.Position
	explosion.BlastRadius = 25
	explosion.BlastPressure = 1000000
	explosion.Parent = game.Workspace
	script.Parent:Destroy()
end

part.Touched:Connect(explode)