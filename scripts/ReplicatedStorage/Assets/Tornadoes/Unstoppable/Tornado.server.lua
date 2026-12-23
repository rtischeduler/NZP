local s = script
local Car = s.Parent.Car1

local MAP_BOUND = 300
local TURN_MARGIN = 250  
local SPEED = 200

local function isOutOfBounds()
	local p = Car.Position
	return math.abs(p.X) > MAP_BOUND or math.abs(p.Z) > MAP_BOUND
end

local function isNearEdge()
	local p = Car.Position
	return math.abs(p.X) > TURN_MARGIN or math.abs(p.Z) > TURN_MARGIN
end

local function getDirectionTowardCenter()
	local p = Car.Position
	local dir = Vector3.new(-p.X, 0, -p.Z)
	if dir.Magnitude > 0.01 then
		return dir.Unit
	end
	return Vector3.new(1, 0, 0)
end

while true do
	if isOutOfBounds() then
		
		local dir = getDirectionTowardCenter()
		Car.BodyPosition.maxForce = Vector3.new(0, 0, 0)
		Car.BodyVelocity.maxForce = Vector3.new(5e7, 1e10, 5e7)
		Car.BodyVelocity.velocity = Vector3.new(dir.X * SPEED, 0, dir.Z * SPEED)
		task.wait(2)
	elseif isNearEdge() then
		
		local dir = getDirectionTowardCenter()
		local angleOffset = math.rad(math.random(-60, 60))
		local cosA = math.cos(angleOffset)
		local sinA = math.sin(angleOffset)
		local rx = dir.X * cosA - dir.Z * sinA
		local rz = dir.X * sinA + dir.Z * cosA
		local rotated = Vector3.new(rx, 0, rz)
		if rotated.Magnitude > 0.01 then
			rotated = rotated.Unit
		end
		Car.BodyPosition.maxForce = Vector3.new(0, 0, 0)
		Car.BodyVelocity.maxForce = Vector3.new(5e7, 1e10, 5e7)
		Car.BodyVelocity.velocity = Vector3.new(rotated.X * SPEED, 0, rotated.Z * SPEED)
		task.wait(math.random(2, 4))
	else
		
		Car.BodyPosition.maxForce = Vector3.new(0, 0, 0)
		Car.BodyVelocity.maxForce = Vector3.new(5e7, 1e10, 5e7)
		local angle = math.rad(math.random(0, 359))
		local vx = math.cos(angle) * SPEED
		local vz = math.sin(angle) * SPEED
		Car.BodyVelocity.velocity = Vector3.new(vx, 0, vz)
		task.wait(math.random(3, 7))
	end
end
