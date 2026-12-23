local fire = script.Parent
local part = fire.Parent

function douse(hit)
	if hit.Name == "Water" then
		part.Fire:remove()
		fire:remove()
	end
end

part.Touched:connect(douse)