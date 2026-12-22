-- usage: in.rbxl out.rbxl report.md EditedScripts manifest.txt
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local bsp = require("./bsp")
local serde = require("@lune/serde")

local input, output, report, dir, manifest = table.unpack(process.args)
local game = roblox.deserializePlace(fs.readFile(input))
local lines, changed = { "# Edited scripts" }, 0

-- parents before children, so modules can sit under a script created in the same run
local paths = {}
for path in fs.readFile(manifest):gmatch("[^\r\n]+") do table.insert(paths, path) end
table.sort(paths, function(a, b)
	local da, db = #a:split("/"), #b:split("/")
	if da ~= db then return da < db end
	return a < b
end)
for _, path in paths do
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

-- maps/*.bsp -> ServerStorage.NZMaps (rebuilt on every publish)
local storage = game:GetService("ServerStorage")
local old = storage:FindFirstChild("NZMaps")
local files = {}
if fs.isDir("maps") then
	for _, f in fs.readDir("maps") do
		if f:lower():match("%.bsp$") then table.insert(files, f) end
	end
end
table.sort(files)
if old or #files > 0 then
	if old then old:Destroy() end
	local root = roblox.Instance.new("Folder")
	root.Name = "NZMaps"
	root.Parent = storage
	for _, f in files do
		local map, parts = bsp.convert(fs.readFile("maps/" .. f), f:sub(1, -5))
		map.Parent = root
		table.insert(lines, `- map {f}: {parts} parts`)
	end
	changed += 1
end

-- audio/ids.json -> ReplicatedStorage.NZSounds (Sound objects, no scripts)
if fs.isFile("audio/ids.json") then
	local replicated = game:GetService("ReplicatedStorage")
	local folder = replicated:FindFirstChild("NZSounds")
	for name, entry in serde.decode("json", fs.readFile("audio/ids.json")) do
		if not entry.id then continue end
		if not folder then
			folder = roblox.Instance.new("Folder")
			folder.Name = "NZSounds"
			folder.Parent = replicated
		end
		local sound = folder:FindFirstChild(name)
		if not sound then
			sound = roblox.Instance.new("Sound")
			sound.Name = name
			sound.Parent = folder
		end
		local id = string.format("rbxassetid://%d", entry.id)
		if sound.SoundId ~= id then
			sound.SoundId = id
			changed += 1
			table.insert(lines, `- sound {name}: {id}`)
		end
	end
end

-- ServerScriptService.NZP.SoundIds: every uploaded sound and its asset id
local nzp = game:GetService("ServerScriptService"):FindFirstChild("NZP")
if nzp and fs.isFile("audio/ids.json") then
	local rows = {}
	for name, entry in serde.decode("json", fs.readFile("audio/ids.json")) do
		if entry.id then table.insert(rows, string.format("\t[%q] = %d,\n", name, entry.id)) end
	end
	table.sort(rows)
	local source = "-- Generated from audio/ids.json on publish. NZ:P audio (c) NZ:P Team, CC BY-SA 4.0.\nreturn {\n" .. table.concat(rows) .. "}\n"
	local module = nzp:FindFirstChild("SoundIds")
	if not module then
		module = roblox.Instance.new("ModuleScript")
		module.Name = "SoundIds"
		module.Parent = nzp
	end
	if module.Source ~= source then
		module.Source = source
		changed += 1
		table.insert(lines, `- SoundIds: {#rows} sounds`)
	end
end

fs.writeFile(output, roblox.serializePlace(game))
fs.writeFile(report, table.concat(lines, "\n") .. "\n")
fs.writeFile(report .. ".result", `changed={changed}\n`)
