-- usage: in.rbxl out.rbxl report.md EditedScripts manifest.txt
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local input, output, report, dir, manifest = table.unpack(process.args)
local game = roblox.deserializePlace(fs.readFile(input))
local lines, changed = { "# Edited scripts" }, 0

for path in fs.readFile(manifest):gmatch("[^\r\n]+") do
	local parts = path:split("/")
	local file = table.remove(parts)
	local name, class = file:match("^(.+)%.server%.lua$"), "Script"
	if not name then name, class = file:match("^(.+)%.client%.lua$"), "LocalScript" end
	if not name then name, class = file:match("^(.+)%.lua$"), "ModuleScript" end
	assert(name and #parts > 0, "bad path: " .. path)

	local parent = game:GetService(parts[1])
	for i = 2, #parts do
		parent = assert(parent:FindFirstChild(parts[i]), "missing parent for " .. path)
	end

	local source = fs.readFile(dir .. "/" .. path)
	local script = parent:FindFirstChild(name)
	local action = "updated"
	if not script then
		script = roblox.Instance.new(class)
		script.Name = name
		script.Parent = parent
		action = "created"
	else
		assert(script.ClassName == class, "class mismatch: " .. path)
	end
	if action == "created" or script.Source ~= source then
		script.Source = source
		changed += 1
		table.insert(lines, `- {action} {path}`)
	end
end

fs.writeFile(output, roblox.serializePlace(game))
fs.writeFile(report, table.concat(lines, "\n") .. "\n")
fs.writeFile(report .. ".result", `changed={changed}\n`)
