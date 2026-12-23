function touched(part)
	if part.Name == "Base" or part.Name == "Baseplate" then return
	else
			part.Anchored = false
	end
end
