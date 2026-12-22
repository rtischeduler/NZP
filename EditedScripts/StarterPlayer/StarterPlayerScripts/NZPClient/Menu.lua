--!nonstrict
-- GPL-2.0-or-later. Ported from nzp-team/quakec (menu_main.qc, m_menu.qc) (c) NZ:P Team; modified for Roblox.

local WHITE, RED, GREY = Color3.new(1, 1, 1), Color3.new(1, 0, 0), Color3.fromRGB(110, 110, 110)
local DARK_RED = Color3.fromRGB(102, 0, 0)

return function(Font, root, start)
	local function box(parent, x, y, w, h, color, alpha)
		local f = Instance.new("Frame")
		f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency = 0, color, 1 - (alpha or 1)
		f.Position, f.Size, f.Parent = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), parent
		return f
	end
	local function label(parent, size, position, text, color, anchor)
		local holder = Font.new(parent, size, anchor, position)
		Font.set(holder, text, color or WHITE)
		return holder
	end

	local menu = box(root, 0, 0, 0, 0, Color3.new(0, 0, 0))
	menu.Size = UDim2.fromScale(1, 1) -- plain black: no background art
	label(menu, 18, UDim2.fromOffset(6, 18), "MAIN MENU")
	label(menu, 8, UDim2.new(1, -6, 0, 8), "Early build", WHITE, Vector2.new(1, 0))
	label(menu, 8, UDim2.new(1, -6, 0, 22), "Welcome, " .. game:GetService("Players").LocalPlayer.Name,
		Color3.new(1, 1, 0), Vector2.new(1, 0))
	local hint = Font.new(menu, 12, Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -30))

	local credits = box(menu, 300, 55, 260, 150, Color3.new(0, 0, 0))
	credits.Visible = false
	for i, line in { "CREDITS", "NZ:P Team - original game code", "quakec: GNU GPL v2 or later",
		"Score plate: NZ:P Team, CC BY-SA 4.0", "Font: VT323 Project Authors, OFL 1.1", "Modified for Roblox" } do
		label(credits, 10, UDim2.fromOffset(0, (i - 1) * 16), line)
	end

	local function button(order, title, description, action)
		local y = 50 + order * 25
		local hit = Instance.new("TextButton")
		hit.Modal, hit.BackgroundTransparency, hit.Text, hit.AutoButtonColor = true, 1, "", false
		hit.Position, hit.Size, hit.Parent = UDim2.fromOffset(0, y - 5), UDim2.fromOffset(290, 22), menu
		local lines = { box(hit, 0, 0, 290, 2, DARK_RED), box(hit, 0, 20, 290, 2, DARK_RED) }
		for _, l in lines do l.Visible = false end
		local text = label(menu, 12, UDim2.fromOffset(6, y), title, action and WHITE or GREY)
		local function hover(on)
			for _, l in lines do l.Visible = on end
			Font.set(text, title, on and RED or (action and WHITE or GREY))
			Font.set(hint, on and description or "", WHITE)
		end
		hit.MouseEnter:Connect(function() hover(true) end)
		hit.MouseLeave:Connect(function() hover(false) end)
		if action then hit.Activated:Connect(action) end
	end
	local function divider(order)
		box(menu, 0, 45 + order * 25, 285, 2, Color3.fromRGB(51, 51, 51))
	end

	button(1, "SOLO", "Play Solo.", start)
	button(2, "COOPERATIVE", "Play with up to Four Players.", start)
	divider(3)
	button(3.25, "CONFIGURATION", "Not built yet.")
	button(4.25, "CHARACTER BIOS", "Not built yet.")
	divider(5.25)
	button(5.5, "CREDITS", "NZ:P Team + Special Thanks.", function()
		credits.Visible = not credits.Visible
	end)
	return menu
end
