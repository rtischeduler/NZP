part = script.Parent
local h = script.Parent.Parent:findFirstChild("Humanoid")

local fire = Instance.new("Fire")
fire.Parent = script.Parent
fire.Size = part.Size.X + part.Size.Y + part.Size.Z / 3

if h == nil then
	wait(10)
	script.Parent.BrickColor = BrickColor.new("Black")
	wait(5)
	script.Parent.BrickColor = BrickColor.new("Really black")
	wait(10)
	script.Parent:BreakJoints()
	wait(50)
	script.Parent.Material = "Grass"
	fire:remove()
	script:remove()
else
	local timer = 0
	repeat
		wait(1)
		h:TakeDamage(2)
		timer = timer + 1
	until timer == 6
	fire:remove()
	script:remove()
end

