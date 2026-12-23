s = script
g = game.Workspace
Car = s.Parent.Car1

function checkifout()
	local p = Car.Position
	print(p.X..", "..p.Z)
	if p.X > 256 or p.X < -256 or p.Z > 256 or p.Z < -256 then
		return true
	else
		return false
	end
end

while true do
local c = checkifout()
if c then
	Car.BodyPosition.maxForce = Vector3.new(5e7, 5e7, 5e7)
	Car.BodyVelocity.maxForce = Vector3.new(0, 1e10, 0)
else
	Car.BodyPosition.maxForce = Vector3.new(0, 0, 0)
	Car.BodyVelocity.maxForce = Vector3.new(5e7, 1e10, 5e7)
end
wait(5) 
local m = math.random(1,4) 
if m == 1 then
Car.BodyVelocity.velocity = Vector3.new(53, 0, 0)
wait(5)
Car.BodyVelocity.velocity = Vector3.new(0, 0, 0)
end
if m == 2 then
Car.BodyVelocity.velocity = Vector3.new(-53, 0, 0)
wait(5)
Car.BodyVelocity.velocity = Vector3.new(0, 0, 0)
end
if m == 3 then
Car.BodyVelocity.velocity = Vector3.new(0, 0, 53)
wait(5)
Car.BodyVelocity.velocity = Vector3.new(0, 0, 0)
end
if m == 4 then
Car.BodyVelocity.velocity = Vector3.new(0, 0, -53)
wait(5)
Car.BodyVelocity.velocity = Vector3.new(0, 0, 0)
end
end

