-- unit tests for the pure rules block: lune run tests/rules_test
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rel = "ServerScriptService/NZP.server.lua"
local path = fs.isFile("EditedScripts/" .. rel) and "EditedScripts/" .. rel or "scripts/" .. rel
local block = fs.readFile(path):match("%-%- RULES START(.-)%-%- RULES END")
local R = luau.load(block .. "\nreturn Rules")()
assert(R.zombieHealth(1) == 150 and R.zombieHealth(10) == 1050)
assert(math.abs(R.zombieHealth(11) - 1144) < 0.01)
assert(R.zombieTotal(1, 1) == 6 and R.zombieTotal(2, 1) == 8)
assert(R.zombieTotal(5, 1) == 24 and R.zombieTotal(10, 1) == 33)
assert(R.spawnDelay(1) == 2 and R.spawnDelay(200) == 0.08)
assert(R.barricadeCap(1) == 50 and R.barricadeCap(20) == 500)
print("rules ok")
