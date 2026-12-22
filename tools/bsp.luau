-- BSP30 -> Roblox parts. Pixels are sampled on a CELL grid and equal colors merged.
local roblox = require("@lune/roblox")
local bsp = {}
local CELL, SCALE, THICK, LIFT = 16, 1 / 13, 0.2, 500 -- quake units per cell, studs per unit
local STEP = 24 -- colour rounding, so neighbouring pixels merge
local V3 = roblox.Vector3.new

local ABC = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function base64(s)
	local out = {}
	for i = 1, #s, 3 do
		local a, b, c = s:byte(i, i + 2)
		local n = a * 65536 + (b or 0) * 256 + (c or 0)
		for k = 1, 4 do
			local j = n // 64 ^ (4 - k) % 64 + 1
			out[#out + 1] = if (k == 3 and not b) or (k == 4 and not c) then "=" else ABC:sub(j, j)
		end
	end
	return table.concat(out)
end

-- long data is split across StringValues, each under the property size limit
local function store(parent, prefix, data)
	local text = base64(data)
	for i = 0, (#text - 1) // 160000 do
		local value = roblox.Instance.new("StringValue")
		value.Name = prefix .. i
		value.Value = text:sub(i * 160000 + 1, (i + 1) * 160000)
		value.Parent = parent
	end
end

function bsp.toRoblox(x, y, z) return V3(x * SCALE, z * SCALE + LIFT, -y * SCALE) end

-- grid[y][x] = color or nil; returns rectangles {x, y, w, h, color}
function bsp.merge(grid, w, h)
	local out, used = {}, {}
	local function free(x, y, c) return grid[y][x] == c and not used[y * w + x] end
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local c = grid[y][x]
			if c and not used[y * w + x] then
				local rw, rh = 1, 1
				while x + rw < w and free(x + rw, y, c) do rw += 1 end
				while y + rh < h do
					local ok = true
					for i = x, x + rw - 1 do ok = ok and free(i, y + rh, c) end
					if not ok then break end
					rh += 1
				end
				for j = y, y + rh - 1 do
					for i = x, x + rw - 1 do used[j * w + i] = true end
				end
				table.insert(out, { x, y, rw, rh, c })
			end
		end
	end
	return out
end

function bsp.entities(text)
	local list = {}
	for blockText in text:gmatch("{(.-)\n}") do
		local e = {}
		for k, v in blockText:gmatch('"([^"]*)"%s+"([^"]*)"') do e[k] = v end
		table.insert(list, e)
	end
	return list
end

local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function cross(a, b)
	return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] }
end
local function add(a, b, k) return { a[1] + b[1] * k, a[2] + b[2] * k, a[3] + b[3] * k } end
local function unit(a) local m = math.sqrt(dot(a, a)); return { a[1] / m, a[2] / m, a[3] / m } end

function bsp.convert(data, mapName)
	local b = buffer.fromstring(data)
	local i32, u32 = function(o) return buffer.readi32(b, o) end, function(o) return buffer.readu32(b, o) end
	local u16, i16 = function(o) return buffer.readu16(b, o) end, function(o) return buffer.readi16(b, o) end
	local f32, u8 = function(o) return buffer.readf32(b, o) end, function(o) return buffer.readu8(b, o) end
	assert(i32(0) == 30, mapName .. ": only BSP version 30 is supported")
	local function lump(i) return i32(4 + i * 8), i32(8 + i * 8) end
	local function vec(o) return { f32(o), f32(o + 4), f32(o + 8) } end
	local planes, verts, texinfo, faces = lump(1), lump(3), lump(6), lump(7)
	local edges, surfedges, models, texbase = lump(12), lump(13), lump(14), lump(2)

	local textures = {}
	for i = 0, i32(texbase) - 1 do
		local rel = i32(texbase + 4 + i * 4)
		if rel >= 0 then
			local o = texbase + rel
			local name = buffer.readstring(b, o, 16):match("^[^%z]*"):lower()
			local w, h, mip0, mip3 = u32(o + 16), u32(o + 20), u32(o + 24), u32(o + 36)
			local hidden = name:match("^sky") or name:match("trigger") or name == "clip" or name == "null" or name == "origin"
			if not hidden then
				assert(mip0 > 0, mapName .. ": texture not embedded: " .. name)
				textures[i] = { name = name, w = w, h = h, pixels = o + mip0,
					palette = o + mip3 + (w // 8) * (h // 8) + 2, cut = name:sub(1, 1) == "{" }
			end
		end
	end

	local root = roblox.Instance.new("Folder"); root.Name = mapName
	local function folder(name)
		local f = roblox.Instance.new("Folder"); f.Name = name; f.Parent = root
		return f
	end
	local geometry = folder("Geometry")
	local parts = 0

	local meshes = {} -- texture index -> packed triangles (x, y, z, u, v per corner)

	local function face(index, offset, solid)
		local o = faces + index * 20
		local tio = texinfo + u16(o + 10) * 40
		local tex = textures[i32(tio + 32)]
		if not tex then return end
		local po = planes + u16(o) * 20
		local n, d = vec(po), f32(po + 12)
		if u16(o + 2) ~= 0 then n, d = { -n[1], -n[2], -n[3] }, -d end
		local s, t = vec(tio), vec(tio + 16)
		local so, to = f32(tio + 12), f32(tio + 28)
		local u = unit(add(s, n, -dot(s, n)))
		local v = cross(n, u)
		local origin = { n[1] * d, n[2] * d, n[3] * d }
		local poly, minu, minv, maxu, maxv = {}, math.huge, math.huge, -math.huge, -math.huge
		for k = 0, u16(o + 8) - 1 do
			local se = i32(surfedges + (i32(o + 4) + k) * 4)
			local vi = u16(edges + math.abs(se) * 4 + (se < 0 and 2 or 0))
			local p = vec(verts + vi * 12)
			local a, c = dot(p, u), dot(p, v)
			table.insert(poly, { a, c })
			minu, minv, maxu, maxv = math.min(minu, a), math.min(minv, c), math.max(maxu, a), math.max(maxv, c)
		end
		local corners = {}
		for k, q in poly do
			local p = add(add(origin, u, q[1]), v, q[2])
			local at = bsp.toRoblox(p[1] + offset[1], p[2] + offset[2], p[3] + offset[3])
			corners[k] = { at, (dot(p, s) + so) / tex.w, (dot(p, t) + to) / tex.h }
		end
		local ti = i32(tio + 32)
		meshes[ti] = meshes[ti] or {}
		local normal = V3(n[1], n[3], -n[2])
		for k = 2, #corners - 1 do
			local a, c, e = corners[1], corners[k], corners[k + 1]
			if (c[1] - a[1]):Cross(e[1] - a[1]):Dot(normal) < 0 then c, e = e, c end -- face outwards
			for _, q in { a, c, e } do
				table.insert(meshes[ti], string.pack("<fffff", q[1].X, q[1].Y, q[1].Z, q[2], q[3]))
			end
		end
		local function inside(a, c)
			local sign = 0
			for k, p in poly do
				local q = poly[k % #poly + 1]
				local side = (q[1] - p[1]) * (c - p[2]) - (q[2] - p[2]) * (a - p[1])
				if math.abs(side) > 1e-6 then
					if sign * side < 0 then return false end
					sign = side
				end
			end
			return true
		end
		local w, h = math.max(1, math.ceil((maxu - minu) / CELL - 0.01)), math.max(1, math.ceil((maxv - minv) / CELL - 0.01))
		local cw, ch = (maxu - minu) / w, (maxv - minv) / h
		local grid = {}
		for y = 0, h - 1 do
			grid[y] = {}
			for x = 0, w - 1 do
				local a, c = minu + (x + 0.5) * cw, minv + (y + 0.5) * ch
				if inside(a, c) then
					local p = add(add(origin, u, a), v, c)
					local tx = math.floor(dot(p, s) + so) % tex.w
					local ty = math.floor(dot(p, t) + to) % tex.h
					local ci = u8(tex.pixels + ty * tex.w + tx)
					if not (tex.cut and ci == 255) then
						local c0 = tex.palette + ci * 3
						local function q(k) return math.min(255, (u8(k) + STEP // 2) // STEP * STEP) end
						grid[y][x] = q(c0) * 65536 + q(c0 + 1) * 256 + q(c0 + 2)
					end
				end
			end
		end
		local rects = bsp.merge(grid, w, h)
		if #rects == 0 then return end
		local model = roblox.Instance.new("Model"); model.Name = "F" .. index; model.Parent = geometry
		local function dir(a) return V3(a[1], a[3], -a[2]) end
		for _, r in rects do
			local a, c = minu + (r[1] + r[3] / 2) * cw, minv + (r[2] + r[4] / 2) * ch
			local p = add(add(add(origin, u, a), v, c), offset, 1)
			local part = roblox.Instance.new("Part")
			part.Anchored, part.CanCollide = true, solid
			part.Size = V3(r[3] * cw * SCALE, r[4] * ch * SCALE, THICK)
			part.CFrame = roblox.CFrame.fromMatrix(bsp.toRoblox(p[1], p[2], p[3]) - dir(n) * (THICK / 2), dir(u), dir(v), dir(n))
			local col = r[5]
			part.Color = roblox.Color3.fromRGB(col // 65536, col // 256 % 256, col % 256)
			part.Material = roblox.Enum.Material.SmoothPlastic
			part.Parent = model
			parts += 1
		end
	end

	local function model(n, offset, solid)
		local o = models + n * 64
		for k = 0, i32(o + 60) - 1 do face(i32(o + 56) + k, offset, solid) end
	end

	local eo, el = lump(0)
	local entities = bsp.entities(buffer.readstring(b, eo, el))
	local markers = { PlayerSpawns = folder("PlayerSpawns"), ZombieSpawns = folder("ZombieSpawns"), Barricades = folder("Barricades") }
	local kinds = { info_player_1_spawn = "PlayerSpawns", info_player_2_spawn = "PlayerSpawns",
		info_player_3_spawn = "PlayerSpawns", info_player_4_spawn = "PlayerSpawns", info_player_start = "PlayerSpawns",
		spawn_zombie = "ZombieSpawns", item_barricade = "Barricades" }
	local drawn = { func_wall = true, func_door_nzp = true, func_illusionary = false }

	model(0, { 0, 0, 0 }, true)
	for _, e in entities do
		local x, y, z = (e.origin or "0 0 0"):match("(%S+)%s+(%S+)%s+(%S+)")
		local pos = { tonumber(x), tonumber(y), tonumber(z) }
		local sub = e.model and e.model:match("^%*(%d+)$")
		if sub and drawn[e.classname] ~= nil then model(tonumber(sub), pos, drawn[e.classname]) end
		if kinds[e.classname] then
			local m = roblox.Instance.new("Part")
			m.Name, m.Anchored, m.CanCollide, m.Transparency, m.Size = e.classname, true, false, 1, V3(1, 1, 1)
			local yaw = tonumber(e.angle) or tonumber((e.angles or ""):match("%S+%s+(%S+)")) or 0
			m.CFrame = roblox.CFrame.new(bsp.toRoblox(pos[1], pos[2], pos[3])) * roblox.CFrame.Angles(0, math.rad(yaw - 90), 0)
			m.Parent = markers[kinds[e.classname]]
		end
	end
	local render = folder("Render")
	for i, corners in meshes do
		local tex = textures[i]
		local set = roblox.Instance.new("Folder")
		set.Name = tex.name
		set:SetAttribute("Width", tex.w)
		set:SetAttribute("Height", tex.h)
		set:SetAttribute("Cut", tex.cut)
		set.Parent = render
		-- 256 colour palette followed by one index per pixel, straight from the BSP
		store(set, "Pixels", buffer.readstring(b, tex.palette, 768) .. buffer.readstring(b, tex.pixels, tex.w * tex.h))
		local perMesh = 15000 -- corners, 5000 triangles
		for c = 0, (#corners - 1) // perMesh do
			local chunk = roblox.Instance.new("Folder")
			chunk.Name = "Mesh" .. c
			chunk.Parent = set
			store(chunk, "Data", table.concat(corners, "", c * perMesh + 1, math.min((c + 1) * perMesh, #corners)))
		end
	end
	return root, parts
end

return bsp
