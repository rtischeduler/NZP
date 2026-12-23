function onTouched(hit)
	if hit.Name == "Base" or hit.Name == "Baseplate" or hit.Name == "Platform" then return end
	if hit.Anchored then
		hit.Anchored = false
	end
	local humanoid = hit.Parent:FindFirstChild("Humanoid")
	if humanoid == nil then
		hit:BreakJoints()
	end
	if humanoid ~= nil then
		humanoid.Sit = true
		humanoid:TakeDamage(1)
	end
	local bv = Instance.new("BodyVelocity")
	bv.Parent = hit
	bv.MaxForce = Vector3.new(1e12,1e12,1e12)
	bv.Velocity = Vector3.new(math.random(-400,400), 400, math.random(-400,400))
	bv.P = 1500
	wait()
	bv:Destroy()
	if hit.Size.X < 15 and hit.Size.Y < 15 and hit.Size.Z < 15 then
		if humanoid == nil and hit.Name ~= "Shark" then
			game.Debris:AddItem(hit,5)
		end
	end
end
script.Parent.Touched:Connect(onTouched)