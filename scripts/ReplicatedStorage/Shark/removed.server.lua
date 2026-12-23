
local shark = script.Parent

local LIFETIME = 15 

task.wait(LIFETIME)

if shark then
	shark.Parent = nil
end
