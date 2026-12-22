--!nonstrict
-- GPL-2.0-or-later. Ported from nzp-team/quakec (menu_main.qc, m_menu.qc) (c) NZ:P Team; modified for Roblox.

local WHITE, RED, GREY = Color3.new(1, 1, 1), Color3.new(1, 0, 0), Color3.fromRGB(110, 110, 110)
local DARK_RED = Color3.fromRGB(102, 0, 0)

-- Screens and positions follow menu_main, menu_coop, menu_maps and menu_loby.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local YELLOW, BLACK = Color3.new(1, 1, 0), Color3.new(0, 0, 0)
local PER_PAGE = 6

return function(Font, root, remote)
	local me = Players.LocalPlayer
	local function box(parent, position, size, color)
		local f = Instance.new("Frame")
		f.BorderSizePixel, f.BackgroundColor3, f.Position, f.Size = 0, color, position, size
		f.Parent = parent
		return f
	end
	local function label(parent, size, position, text, color, anchor)
		local holder = Font.new(parent, size, anchor, position)
		Font.set(holder, text, color or WHITE)
		return holder
	end

	local menu = box(root, UDim2.new(), UDim2.fromScale(1, 1), BLACK) -- no background art
	local screen, mode, page, mapsBack = "main", "solo", 1, "main"
	local body, hint, shown

	-- navigate on hover, enter on click (Menu_PlaySound)
	local hovered
	local function play(name)
		local folder = ReplicatedStorage:FindFirstChild("NZSounds")
		local sound = folder and folder:FindFirstChild(name)
		if sound then game:GetService("SoundService"):PlayLocalSound(sound) end
	end

	-- menu_trackname loops while the menu is up; split in two for Roblox's 7 minute limit
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("NZSounds")
		local parts = {}
		for i = 1, 2 do
			parts[i] = folder:WaitForChild("menu_music_" .. i):Clone()
			parts[i].Parent = game:GetService("SoundService")
		end
		local current, playing = 1, false
		local function sync()
			if menu.Visible == playing then return end
			playing = menu.Visible
			if playing then
				current = 1
				parts[1]:Play()
			else
				parts[current]:Stop()
			end
		end
		for i, part in parts do
			part.Ended:Connect(function()
				if not playing then return end
				current = i % 2 + 1
				parts[current]:Play()
			end)
		end
		menu:GetPropertyChangedSignal("Visible"):Connect(sync)
		sync()
	end)

	-- negative orders sit against the bottom edge, as in Menu_Button
	local function at(order, x, dy)
		if order > 0 then return UDim2.fromOffset(x, 50 + order * 25 + dy) end
		return UDim2.new(0, x, 1, -62 + order * 25 + dy)
	end
	local function button(order, title, description, action)
		local hit = Instance.new("TextButton")
		hit.Modal, hit.BackgroundTransparency, hit.Text, hit.AutoButtonColor = true, 1, "", false
		hit.Position, hit.Size, hit.Parent = at(order, 0, -5), UDim2.fromOffset(290, 22), body
		local lines = { box(hit, UDim2.new(), UDim2.fromOffset(290, 2), DARK_RED),
			box(hit, UDim2.fromOffset(0, 20), UDim2.fromOffset(290, 2), DARK_RED) }
		for _, l in lines do l.Visible = false end
		local text = label(body, 12, at(order, 6, 0), title, action and WHITE or GREY)
		local function hover(on)
			for _, l in lines do l.Visible = on end
			Font.set(text, title, on and RED or (action and WHITE or GREY))
			Font.set(hint, on and description or "", WHITE)
		end
		hit.MouseEnter:Connect(function()
			-- a rebuilt button under a still cursor stays quiet
			if action and hovered ~= title then play("menu_navigate") end
			hovered = title
			hover(true)
		end)
		hit.MouseLeave:Connect(function() hovered = nil; hover(false) end)
		if action then
			hit.Activated:Connect(function()
				play("menu_enter")
				action()
			end)
		end
	end
	local function divider(order)
		box(body, UDim2.fromOffset(0, 45 + order * 25), UDim2.fromOffset(285, 2), Color3.fromRGB(51, 51, 51))
	end
	local function go(name) screen = name end

	local function maps()
		local names = string.split(ReplicatedStorage:GetAttribute("NZMapList") or "", "\n")
		if names[1] == "" then names = {} end
		local pages = math.max(math.ceil(#names / PER_PAGE), 1)
		page = math.min(page, pages)
		local preview = label(body, 14, UDim2.new(0, 310, 0, 75), "", YELLOW)
		local row = 0
		for i = (page - 1) * PER_PAGE + 1, math.min(page * PER_PAGE, #names) do
			row += 1
			button(row, names[i], "Play " .. names[i] .. ".", function()
				remote:FireServer("choose", names[i], mode)
				Font.set(preview, names[i], YELLOW)
				go("lobby")
			end)
		end
		divider(7.25)
		if pages > 1 then
			button(7.5, "NEXT PAGE", "Advance to the next page.", page < pages and function() page += 1; shown = nil end)
			button(8.5, "PREVIOUS PAGE", "Return to the last page.", page > 1 and function() page -= 1; shown = nil end)
		elseif #names > 0 then
			button(7.5, "RANDOM", "Feeling indecisive? Try rolling the dice.", function()
				remote:FireServer("choose", names[math.random(#names)], mode)
				go("lobby")
			end)
		end
		button(-1, "BACK", "Return to the previous menu.", function() go(mapsBack) end)
	end

	local function openMaps(newMode, back)
		mode, mapsBack, page = newMode, back, 1
		go("maps")
	end

	local screens = {
		maps = { "SELECT MAP: SOLO", maps },
		main = { "MAIN MENU", function()
			button(1, "SOLO", "Play Solo.", function() openMaps("solo", "main") end)
			button(2, "COOPERATIVE", "Play with up to Four Players.", function() go("coop") end)
			divider(3)
			button(3.25, "CONFIGURATION", "Not built yet.")
			button(4.25, "CHARACTER BIOS", "Not built yet.")
			divider(5.25)
			button(5.5, "CREDITS", "NZ:P Team + Special Thanks.", function() go("credits") end)
		end },
		credits = { "CREDITS", function()
			for i, line in { "NZ:P Team - original game code", "quakec: GNU GPL v2 or later",
				"Score plate, sounds, music: NZ:P Team, CC BY-SA 4.0", "Font: VT323 Project Authors, OFL 1.1", "Modified for Roblox" } do
				label(body, 10, UDim2.fromOffset(6, 45 + i * 18), line)
			end
			button(-1, "BACK", "Return to Main Menu.", function() go("main") end)
		end },
		coop = { "COOPERATIVE", function()
			button(1, "PLAYER NAME", "Your Roblox name is used.")
			divider(2)
			button(2.25, "JOIN GAME", "Join an in-progress Match.", function() go("join") end)
			button(3.25, "CREATE GAME", "Create a new Match for others to join.", function() go("create") end)
			button(-1, "BACK", "Return to Main Menu.", function() go("main") end)
		end },
		join = { "JOIN GAME", function()
			button(1, "BROWSE SERVERS", "See the Match on this Server.", function() go("browse") end)
			button(2, "DIRECT IP/ID", "Not built yet.")
			button(-1, "BACK", "Return to Co-Op Menu.", function() go("coop") end)
		end },
		browse = { "BROWSE SERVERS", function()
			if workspace:GetAttribute("NZMode") == "coop" then
				button(1, workspace:GetAttribute("NZMap"), "Join this Match.", function()
					remote:FireServer("join")
					go("lobby")
				end)
			else
				label(body, 12, at(1, 6, 0), "No matches found.", GREY)
			end
			button(-1, "BACK", "Return to Join Game Menu.", function() go("join") end)
		end },
		create = { "CREATE GAME", function()
			button(1, "SERVER NAME", "Set by Roblox.")
			button(2, "SERVER PORT", "Set by Roblox.")
			button(3, "SERVER PASSWORD", "Not built yet.")
			button(4, "MAX PLAYERS", "Set in the game settings.")
			divider(5)
			button(5.25, "CHOOSE MAP", "Select a Map to start the Game.", function() openMaps("coop", "create") end)
			button(-1, "BACK", "Return to Co-Op Menu.", function() go("coop") end)
		end },
		lobby = { "PRE-GAME", function()
			local hosting = workspace:GetAttribute("NZHost") == me.UserId
			local counting = (workspace:GetAttribute("NZCountdown") or 0) > 0
			if workspace:GetAttribute("NZActive") then
				label(body, 12, at(1, 6, 0), "Joining next round...", GREY)
				return
			end
			if not hosting then
				label(body, 12, at(1, 6, 0), me:GetAttribute("InMatch") and "Waiting for host..." or "Server is busy with another match.", GREY)
			elseif counting then
				button(1, "CANCEL", "..Take it back!", function() remote:FireServer("cancel") end)
			else
				button(1, "START GAME", "Face the Horde!", function() remote:FireServer("start") end)
			end
			button(2, "GAME SETTINGS", "Not built yet.")
			button(-1, "BACK", "Return to Map Selection.", not counting and function()
				remote:FireServer("leave")
				go(hosting and "maps" or "browse")
			end)
			for i, pair in { { "Map", workspace:GetAttribute("NZMap") }, { "Game Mode", "Classic" }, { "Start Round", "1" } } do
				label(body, 12, UDim2.fromOffset(310, 40 + i * 30), pair[1])
				label(body, 10, UDim2.fromOffset(310, 55 + i * 30), pair[2] or "", YELLOW)
			end
			local n = 0
			for _, player in Players:GetPlayers() do
				if player:GetAttribute("InMatch") then
					n += 1
					label(body, 10, UDim2.fromOffset(310, 150 + n * 14), player.Name)
				end
			end
			if counting then
				label(body, 10, UDim2.new(0, 150, 1, -52), "Game Starting In.. " .. workspace:GetAttribute("NZCountdown"))
			end
		end },
	}

	-- rebuilds only when the screen or the server's lobby state changes
	local function update()
		local host, map = workspace:GetAttribute("NZHost") or 0, workspace:GetAttribute("NZMap") or ""
		local joined = 0
		for _, player in Players:GetPlayers() do
			if player:GetAttribute("InMatch") then joined += 1 end
		end
		-- the host left the lobby we were waiting in
		if screen == "lobby" and shown and string.find(shown, "lobby", 1, true) == 1 and host == 0 then screen = "main" end
		local key = table.concat({ screen, page, host, map, joined, workspace:GetAttribute("NZCountdown") or 0,
			tostring(workspace:GetAttribute("NZActive")), ReplicatedStorage:GetAttribute("NZMapList") or "" }, "|")
		if key == shown then return end
		-- give the server a moment to answer before judging an empty lobby
		if screen == "lobby" and host == 0 then
			if not body then return end
			if not string.find(shown or "", "lobby", 1, true) then return end
		end
		shown = key
		if body then body:Destroy() end
		body = box(menu, UDim2.new(), UDim2.fromScale(1, 1), BLACK)
		body.BackgroundTransparency = 1
		label(body, 18, UDim2.fromOffset(6, 18), if screen == "maps" and mode == "coop" then "SELECT MAP: COOP" else screens[screen][1])
		label(body, 8, UDim2.new(1, -6, 0, 8), "Early build", WHITE, Vector2.new(1, 0))
		label(body, 8, UDim2.new(1, -6, 0, 22), "Welcome, " .. me.Name, YELLOW, Vector2.new(1, 0))
		hint = Font.new(body, 12, Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -30))
		screens[screen][2]()
	end
	return menu, update
end
