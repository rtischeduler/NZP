function touched(part)
	if part.Name == "Base" or part.Name == "Baseplate" or part.Name == "Platform" then return
	else
		part.Anchored = false	
	end
	
end
script.Parent.Touched:Connect(touched)