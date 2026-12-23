local fire = script.Parent
local part = fire.Parent

function spread(hit)
	local check = hit:findFirstChild("FireScript")
	if check == nil and hit.Parent:findFirstChild("Humanoid") then
		local spread = fire:clone()
		spread.Parent = hit
		spread.Spread.Disabled = true
	end
end

part.Touched:connect(spread)