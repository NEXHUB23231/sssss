-- NEXUSHUB ADMIN v2  (the Premium v6 menu is inside, no other file is needed; plain Lua 5.1, PC + mobile)
-- Only for you and your admins. Never put this file in the loader that players get.
-- Its own layout: wide side panel, game picture, gold member card. No other file is needed.
-- Same commands as the normal menu:
--   local UI = loadstring(game:HttpGet("LINK TO THIS FILE"))()
--   local Window = UI:CreateWindow({ Title = "Game", Subtitle = "V.01", ConfigFolder = "Game", AutoSave = true, KeyExpires = "Lifetime" })
--   local Tab = Window:CreateTab({ Name = "Main", Icon = "swords" })
--   local Section = Tab:CreateSection("Farming")
--   Section:CreateToggle({ Name = "Auto Farm", Flag = "AutoFarm", Callback = function(on, active) while active() do task.wait(1) end end })
--   Tab:CreateFeature({ Name, Desc, Flag, Callback }) big start button across the tab, works like a toggle
--   UI:CreateKey({ ... }) premium key window, UI:ShowUpdate({ ... }) premium update window, UI:ShowPremiere({ ... }) countdown to a new script
--   UI:Listen({ Fetch, OnVote, OnJoin }) shows news, polls, giveaways, prizes and blocks sent from the admin panel
--   Window:LoadConfig()   -- last line: adds Settings and Info, restores saved options
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local CoreGui = game:GetService("CoreGui")
local LP = Players.LocalPlayer
local ENV = (getgenv and getgenv()) or _G

local UI = { Version = "Premium 6.0", Flags = {}, Themes = {} }
local rgb = Color3.fromRGB
local WHITE, INK = Color3.new(1, 1, 1), Color3.new(1, 1, 1)
local BLACK_, FIRE = Color3.new(0, 0, 0), rgb(255, 132, 66)
local C = {
	Background = rgb(9, 9, 11), Side = rgb(13, 13, 16), Card = rgb(18, 18, 21), Hover = rgb(24, 24, 28), Active = rgb(29, 29, 34),
	Well = rgb(43, 43, 49), Line = rgb(34, 34, 39), Text = rgb(246, 246, 247), Soft = rgb(224, 206, 208), SubText = rgb(190, 163, 167),
}
local ACCENTS = { Crimson = rgb(255, 52, 66), Gold = rgb(242, 193, 78), Platinum = rgb(214, 220, 230), Rose = rgb(244, 160, 160), Emerald = rgb(84, 214, 150), Ice = rgb(128, 208, 255), Violet = rgb(176, 148, 255), Ruby = rgb(240, 98, 116) }
local ACCENT_NAMES = { "Gold", "Platinum", "Rose", "Emerald", "Ice", "Violet", "Ruby" }
local BAD = rgb(240, 90, 100)
-- backgrounds are the black set above with a colour mixed in: { colour, how much }
local BACKS = { Blood = { rgb(176, 14, 34), 0.12 }, Onyx = { rgb(9, 9, 11), 0 }, Midnight = { rgb(30, 62, 140), 0.17 }, Plum = { rgb(96, 40, 150), 0.16 }, Forest = { rgb(16, 104, 72), 0.16 }, Wine = { rgb(140, 24, 60), 0.15 }, Graphite = { rgb(120, 130, 150), 0.13 } }
local BACK_NAMES = { "Onyx", "Midnight", "Plum", "Forest", "Wine", "Graphite" }
local TINTED, BLACK = { "Background", "Side", "Card", "Hover", "Active", "Well", "Line" }, {}
for _, k in ipairs(TINTED) do BLACK[k] = C[k] end
local function tint(back, k)
	local b = BACKS[back]
	local c = BLACK[k]:Lerp(b[1], b[2])
	return rgb(math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
-- { name, background, accent }
local PRESETS = {
	{ "Black Gold", "Onyx", "Gold" }, { "Royal", "Plum", "Gold" }, { "Midnight", "Midnight", "Ice" }, { "Amethyst", "Plum", "Violet" },
	{ "Forest", "Forest", "Emerald" }, { "Wine", "Wine", "Rose" }, { "Ruby", "Onyx", "Ruby" }, { "Steel", "Graphite", "Platinum" },
}
for _, x in ipairs(PRESETS) do UI.Themes[x[1]] = { Background = x[2], Accent = x[3] } end
UI.Themes.Admin = { Background = "Blood", Accent = "Crimson" }

local REG, MED, BOLD, HEAVY = Enum.Font.BuilderSans, Enum.Font.BuilderSansMedium, Enum.Font.BuilderSansBold, Enum.Font.BuilderSansExtraBold
local LEFT, RIGHT, CUT, AUTOY = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextTruncate.AtEnd, Enum.AutomaticSize.Y
local BACK = Enum.EasingStyle.Back
local MID = Vector2.new(0.5, 0.5)

local ICONS = {
	["activity"] = 10709752035, ["arrow-up"] = 10709768939, ["axe"] = 10709769508, ["bell"] = 10709775704, ["bomb"] = 10709781460, ["bot"] = 10709782230,
	["box"] = 10709782497, ["bug"] = 10709782845, ["camera"] = 10709789686, ["car"] = 10709789810, ["chevrons-up"] = 10709797622, ["code"] = 10709810463,
	["coins"] = 10709811110, ["crosshair"] = 10709818534, ["eye"] = 10723346959, ["flag"] = 10723375890, ["flame"] = 10723376114, ["gamepad-2"] = 10723395215,
	["gauge"] = 10723395708, ["gem"] = 10723396000, ["gift"] = 10723396402, ["globe"] = 10723404337, ["hand"] = 10723405649, ["heart"] = 10723406885,
	["home"] = 10723407389, ["info"] = 10723415903, ["key"] = 10723416652, ["layers"] = 10723424505, ["layout-grid"] = 10723424838, ["list"] = 10723433811,
	["lock"] = 10723434711, ["map"] = 10734886202, ["map-pin"] = 10734886004, ["moon"] = 10734897102, ["mouse-pointer-2"] = 10734898194, ["move"] = 10734900011,
	["music"] = 10734905958, ["navigation"] = 10734906744, ["package"] = 10734909540, ["palette"] = 10734910430, ["person-standing"] = 10734920149,
	["plane"] = 10734922971, ["rocket"] = 10734934585, ["scan"] = 10734942565, ["search"] = 10734943674, ["settings"] = 10734950309, ["shield"] = 10734951847,
	["shopping-cart"] = 10734952479, ["skull"] = 10734962068, ["sprout"] = 10734965572, ["star"] = 10734966248, ["sun"] = 10734974297, ["sword"] = 10734975486,
	["swords"] = 10734975692, ["target"] = 10734977012, ["terminal"] = 10734982144, ["trophy"] = 10747363809, ["user"] = 10747373176, ["users"] = 10747373426,
	["wind"] = 10747382750, ["wrench"] = 10747383470,
}
local WORDS = {
	{ "delay", "activity" }, { "battle", "swords" }, { "fight", "swords" }, { "race", "flag" }, { "abilit", "flame" }, { "speed", "gauge" }, { "revive", "heart" }, { "zone", "map-pin" },
	{ "place", "layout-grid" }, { "lucky", "gem" }, { "roll", "star" }, { "rarity", "gem" }, { "cash", "coins" }, { "sell", "coins" }, { "buy", "shopping-cart" },
	{ "tree", "sprout" }, { "rebirth", "rocket" }, { "expand", "move" }, { "fuse", "layers" }, { "upgrade", "chevrons-up" }, { "spin", "trophy" }, { "event", "gift" },
	{ "snow", "gift" }, { "package", "package" }, { "drop", "package" }, { "collect", "package" }, { "claim", "gift" }, { "afk", "moon" }, { "rejoin", "globe" },
	{ "delay", "activity" }, { "size", "scan" }, { "key", "key" }, { "anim", "activity" }, { "colo", "palette" }, { "config", "list" }, { "equip", "shield" },
	{ "train", "activity" }, { "esp", "eye" }, { "aim", "crosshair" }, { "fly", "plane" }, { "walk", "person-standing" }, { "teleport", "navigation" }, { "egg", "box" },
	{ "auto", "bot" },
}
local function iconId(v)
	if type(v) == "number" then return "rbxassetid://" .. v end
	if type(v) ~= "string" then return nil end
	if v:find("rbx", 1, true) == 1 then return v end
	local id = ICONS[(v:gsub("^lucide%-", ""))]
	return id and ("rbxassetid://" .. id) or nil
end
local function iconFor(o)
	if iconId(o.Icon) then return iconId(o.Icon) end
	local n = string.lower(tostring(o.Name or ""))
	for _, w in ipairs(WORDS) do if string.find(n, w[1], 1, true) then return iconId(w[2]) end end
	return iconId("settings")
end

---------------------------------------------------------------- helpers
local setIdentity = setthreadidentity or set_thread_identity or setidentity or (syn and syn.set_thread_identity)
local function raise() if setIdentity then pcall(setIdentity, 8) end end
local function raised(f) return function(...) raise() return f(...) end end
-- game code can lower the thread's permissions, so public methods raise them again
local function handle(fields)
	local methods = {}
	return setmetatable(fields, { __index = methods, __newindex = function(t, k, v)
		if type(v) == "function" and k:sub(1, 1) ~= "_" then methods[k] = raised(v) else rawset(t, k, v) end
	end })
end
local fxOn = true
local function new(class, props, parent)
	local i = Instance.new(class)
	if i:IsA("GuiObject") then i.BorderSizePixel = 0 end
	for k, v in pairs(props) do i[k] = v end
	i.Parent = parent
	return i
end
local function clear(class, props, parent) props.BackgroundTransparency = 1 return new(class, props, parent) end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local function round(p) return new("UICorner", { CornerRadius = UDim.new(1, 0) }, p) end
local function vlist(p, gap) return new("UIListLayout", { Padding = UDim.new(0, gap or 0), SortOrder = Enum.SortOrder.LayoutOrder }, p) end
local function pad(p, l, r, t, b) return new("UIPadding", { PaddingLeft = UDim.new(0, l), PaddingRight = UDim.new(0, r), PaddingTop = UDim.new(0, t or 0), PaddingBottom = UDim.new(0, b or 0) }, p) end
local function text(parent, str, font, size, color, pos, area, align) return clear("TextLabel", { Text = tostring(str), Font = font, TextSize = size, TextColor3 = color, Position = pos, Size = area, TextXAlignment = align or LEFT, TextTruncate = CUT }, parent) end
local function icon(parent, id, size, color, pos) return clear("ImageLabel", { AnchorPoint = MID, Image = id, ImageColor3 = color, Position = pos, Size = UDim2.fromOffset(size, size) }, parent) end
local function tw(i, t, props, style)
	TweenService:Create(i, TweenInfo.new(fxOn and t or 0, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props):Play()
end
local function fire(fn, ...)
	if type(fn) ~= "function" then return end
	local n, args = select("#", ...), { ... }
	task.spawn(function()
		local ok, err = pcall(function() fn(unpack(args, 1, n)) end)
		if not ok then warn("[NEXUSHUB] " .. tostring(err)) end
	end)
end
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local function commas(n, dec)
	local s = string.format("%." .. (dec or 0) .. "f", n)
	local sign, int, frac = s:match("^(%-?)(%d+)(.*)$")
	if not int then return s end
	int = int:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return sign .. int .. frac
end
local function toHex(c) return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
local function fromHex(s)
	s = tostring(s):gsub("[^%x]", "")
	if #s ~= 6 then return nil end
	return rgb(tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16))
end
local function screen(name, order)
	local g = new("ScreenGui", { Enabled = true, Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	pcall(function() g.Parent = (gethui and gethui()) or CoreGui end)
	if not g.Parent then g.Parent = LP:WaitForChild("PlayerGui") end
	return g
end
local currentScale = function() return 1 end
-- two wide beams of light that drift slowly behind the content; returns a function that recolours them
local function aurora(parent, radius, z, pos, size, strength, from)
	local box = clear("CanvasGroup", { ZIndex = z, Position = pos, Size = size }, parent)
	corner(box, radius)
	-- the group itself fades in, so there is no edge where it starts
	new("UIGradient", { Rotation = from, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0), NumberSequenceKeypoint.new(1, 0) }) }, box)
	local beams = {}
	for i, b in ipairs({ { 0.05, 0.5, 0.46, 22, 11 }, { 0.85, 0.2, 0.34, 22, 15 } }) do
		local f = new("Frame", { AnchorPoint = MID, BackgroundColor3 = WHITE, Position = UDim2.fromScale(b[1], 0.5), Rotation = b[4], Size = UDim2.fromScale(b[3], 2.2) }, box)
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 1 - strength / i), NumberSequenceKeypoint.new(1, 1) }) }, f)
		beams[i] = f
		if fxOn then TweenService:Create(f, TweenInfo.new(b[5], Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromScale(b[2], 0.5) }):Play() end
	end
	return function(c) for i, f in ipairs(beams) do f.BackgroundColor3 = i == 1 and c or c:Lerp(WHITE, 0.35) end end, box
end
-- one burst of small gold pieces, used when a key is accepted and when a premiere goes live
local function burst(parent, pos, color)
	if not fxOn then return end
	for i = 1, 26 do
		local a, far = math.random() * 6.28, 90 + math.random() * 190
		local bit = new("Frame", { ZIndex = 9, AnchorPoint = MID, BackgroundColor3 = i % 3 == 0 and WHITE or color:Lerp(WHITE, math.random() * 0.4), Position = pos, Rotation = math.random(0, 180), Size = UDim2.fromOffset(4 + math.random(0, 3), 7 + math.random(0, 5)) }, parent)
		corner(bit, 2)
		tw(bit, 0.9 + math.random() * 0.5, { Position = pos + UDim2.fromOffset(math.cos(a) * far, math.sin(a) * far * 0.7 + 70), Rotation = math.random(200, 560), BackgroundTransparency = 1 })
		task.delay(1.5, function() bit:Destroy() end)
	end
end
-- wrapped text that takes the height it needs
local function grow(t, extra, side)
	local function fit()
		local w = t.AbsoluteSize.X / currentScale()
		if w < 60 then return end
		t.Size = UDim2.new(1, 0, 0, math.ceil(TextService:GetTextSize(t.Text, t.TextSize, t.Font, Vector2.new(w - side, 10000)).Y) + extra)
	end
	t:GetPropertyChangedSignal("Text"):Connect(fit)
	t:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

---------------------------------------------------------------- gold logo
local LOGO = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAMAAABiM0N1AAAAkFBMVEUAAAD59ev59erNqmjWtXTNqWfUs3L59ev59erWtnjNq2r59Or59OnMqWfIo17MqmjXt3javIPVtHXm0qvTs3XOrW7s3sLbvYDgyqHu4cbdxpnfyaAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA42mJzAAAAMHRSTlMA/Ab5Bwf5z61eXl+PzgGenhTODi4uBC4MBRkPAAAAAAAAAAAAAAAAAAAAAAAAAABsvzn9AAACzUlEQVR42u3WyZLjIAwAUBmjjsGxseOsM///nyMEJKypcfetKzqkXFleJBALwCc+8TtCuvg58nr8PhIe1pWf5fcVqZbl9GXjtCi5X3L/r7zxDLVP4mRWtbg0bDzBPRIncyNlUevzV/LsKbmHoWQokzWaeXpXnnxKe5jlls28nS/1/5D93U3ZySmbBlES0/cFJEJEjmXUrd56CJKYCvQSX48rM6SI8m8QlXV62c4ofHvb1tXPWSUQFusYekiyEIfOx+gksW3bkzkOPsaQMA0RJ6TbUHfk8h5blM3h9VmAgCubNoQm1A2Cvx4NVgEhnDmhM7yDgtSGcMWpMkIF1B0yKYckaC5MYgbJDMqlDELn9JgnZHNKIZ68FhQG6FI6ooQSKYGCo2v5VKDQUDlEztRyImgYColeIuj+zokhEUlHXlwxNCJc3jgxBOKYNVQEDVe4tMbZT//jmZGATHpBRz/vU8tJMxIwpg0VoBGcY7DlEPSIoETqbHWH2NEAc6uuNKNMGnnYKLWr8WW1HLvxRJArNZFoQxJwn1xZc2ODt7uOyKBSAtSTKwtbzlnBloxRpdepoe9+lOfmYaxqGRUSEZMWb04uUGeoQva9Id/rxAii5Sz2+KpB9s20NWkuhzpEhZ347KtCkDb5wbLHBgSLu5bUIbxD0lBdC7L3ALfrUrMVkP3g7zWTqhAV9bW4tighy6D+g2mTNyBKSKGHHl0EITPGYNGaVQjpqiSfGQ0HDppfti9m8oszO4VrY0Q3JYQt54kR2vCimouGqk8/XSdeJ5xd9Fd596vKXKJFRdLoQ9Sg9WSvSY5CDlZor7BVxYtKvL/YYbgnYUiLFWbmuX55Ek2oN9Jb2vDxMOkVZtx1mXcXCvqpDffYGw3NHacduk9j0jxK814HpYkVg3RjnHdn4yrgwaXajLYLNB/ifRqGOZvxR0wwfpJMyOjHxic+8SvjHxOOHlZ+x0ftAAAAAElFTkSuQmCC"
local logoId
pcall(function()
	local path = "NexusHub/emblem_gold_v1.png"
	if not isfile(path) then
		local chars, map = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", {}
		for i = 1, 64 do map[chars:sub(i, i)] = i - 1 end
		local out, acc, bits = {}, 0, 0
		for i = 1, #LOGO do
			local v = map[LOGO:sub(i, i)]
			if v then
				acc, bits = acc * 64 + v, bits + 6
				if bits >= 8 then
					bits = bits - 8
					local b = math.floor(acc / 2 ^ bits)
					acc = acc - b * 2 ^ bits
					out[#out + 1] = string.char(b)
				end
			end
		end
		if not isfolder("NexusHub") then makefolder("NexusHub") end
		writefile(path, table.concat(out))
	end
	logoId = getcustomasset(path)
end)
local function emblem(parent, size, pos)
	if logoId then return clear("ImageLabel", { AnchorPoint = MID, Image = logoId, Position = pos, Size = UDim2.fromOffset(size, size) }, parent) end
	return clear("TextLabel", { AnchorPoint = MID, Text = "N", Font = HEAVY, TextSize = size, TextColor3 = ACCENTS.Gold, Position = pos, Size = UDim2.fromOffset(size, size) }, parent)
end

---------------------------------------------------------------- notifications
local noteGui, noteList
function UI:Notify(o)
	raise()
	o = o or {}
	if not noteGui or not noteGui.Parent then
		noteGui = screen("NexusPremiumNotify", 10001)
		noteList = clear("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -18), Size = UDim2.new(0, 290, 1, -36) }, noteGui)
		vlist(noteList, 8).VerticalAlignment = Enum.VerticalAlignment.Bottom
	end
	local life = tonumber(o.Duration) or 4
	local h = 46 + math.ceil(TextService:GetTextSize(tostring(o.Content or ""), 15, REG, Vector2.new(222, 1000)).Y)
	local slot = clear("Frame", { Size = UDim2.new(1, 0, 0, h) }, noteList)
	local f = new("CanvasGroup", { BackgroundColor3 = C.Card, Position = UDim2.fromOffset(330, 0), Size = UDim2.fromScale(1, 1) }, slot)
	corner(f, 14)
	new("UIStroke", { Color = C.Well }, f)
	emblem(f, 28, UDim2.fromOffset(28, 27))
	text(f, o.Title or "NEXUSHUB", BOLD, 16, C.Text, UDim2.fromOffset(54, 10), UDim2.new(1, -66, 0, 19))
	local t = text(f, o.Content or "", REG, 15, C.Soft, UDim2.fromOffset(54, 29), UDim2.new(1, -66, 1, -40))
	t.TextWrapped, t.TextTruncate, t.TextYAlignment = true, Enum.TextTruncate.None, Enum.TextYAlignment.Top
	local hub = ENV.NexusAdminWindow
	local line = new("Frame", { AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = type(hub) == "table" and hub.Accent or ACCENTS.Gold, Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3) }, f)
	tw(f, 0.4, { Position = UDim2.new() }, BACK)
	TweenService:Create(line, TweenInfo.new(life, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 3) }):Play()
	task.delay(life, function()
		raise()
		tw(f, 0.25, { Position = UDim2.fromOffset(330, 0) })
		task.wait(0.26)
		slot:Destroy()
	end)
end

---------------------------------------------------------------- rows
local Elements = {}
Elements.__index = Elements

local function makeCard(tab, title, side)
	local win = tab.Window
	local g = { Window = win, Tab = tab, rows = {}, title = string.lower(title or "") }
	if side ~= "Left" and side ~= "Right" then side = tab.count.Left <= tab.count.Right and "Left" or "Right" end
	tab.count[side] = tab.count[side] + 1
	g.side, tab.order = side, tab.order + 1
	g.Frame = clear("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTOY, LayoutOrder = tab.order }, nil)
	vlist(g.Frame, 8)
	if title and title ~= "" then 
		g.Head = clear("TextButton", { AutoButtonColor = false, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 20), Text = "  " .. title, Font = BOLD, TextSize = 15, TextColor3 = C.SubText, TextXAlignment = LEFT, TextTruncate = CUT }, g.Frame)
		local fold = clear("TextLabel", { AnchorPoint = MID, Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(16, 16), Text = "›", Rotation = 90, Font = MED, TextSize = 19, TextColor3 = C.SubText, TextTransparency = 0.45 }, g.Head)
		g.Head.MouseEnter:Connect(function() tw(g.Head, 0.15, { TextColor3 = C.Text }) tw(fold, 0.15, { TextTransparency = 0 }) end)
		g.Head.MouseLeave:Connect(function() tw(g.Head, 0.25, { TextColor3 = C.SubText }) tw(fold, 0.25, { TextTransparency = 0.45 }) end)
		g.Head.Activated:Connect(function()
			g.closed = not g.closed
			tw(fold, 0.28, { Rotation = g.closed and 0 or 90 }, BACK)
			g.refresh()
		end)
	end
	g.Body = new("Frame", { LayoutOrder = 2, BackgroundColor3 = C.Card, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTOY }, g.Frame)
	corner(g.Body, 14)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(214, 214, 220)) }, g.Body)
	new("UIStroke", { Color = C.Line }, g.Body)
	vlist(g.Body)
	function g.refresh()
		local any = false
		for _, h in ipairs(g.rows) do
			local v = h._shown and h._match
			h._outer.Visible = v
			h._line.Visible = v and any
			if v then any = true end
		end
		g.Frame.Visible = any or #g.rows == 0
		g.Body.Visible = not g.closed or (win.query or "") ~= ""
		return any
	end
	table.insert(tab.cards, g)
	tab:_layout()
	return g
end

function Elements:_group()
	if not self._card then self._card = makeCard(self, nil) end
	return self._card
end

local function makeRow(host, o, right, click, bare)
	local g = host:_group()
	local win = g.Window
	local h = handle({ _shown = true, _match = true, _win = win, _group = g })
	local desc = o.Desc or o.Description
	g.n = (g.n or 0) + 1
	h._outer = clear("Frame", { LayoutOrder = g.n, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTOY }, g.Body)
	vlist(h._outer)
	h._head = clear("TextButton", { Text = "", AutoButtonColor = false, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, bare and 1 or (desc and 62 or (win.Touch and 48 or 54))) }, h._outer)
	h._line = new("Frame", { BackgroundColor3 = C.Line, Position = UDim2.fromOffset(15, 0), Size = UDim2.new(1, -30, 0, 1) }, h._head)
	if not bare then
		if click then
			local hov = clear("Frame", { ZIndex = 0, BackgroundColor3 = C.Hover, Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10) }, h._head)
			corner(hov, 10)
			hov.ClipsDescendants = true
			h._head.InputBegan:Connect(function(i)
				if not isPress(i) or not fxOn then return end
				local s, at = currentScale(), hov.AbsolutePosition
				local drop = new("Frame", { AnchorPoint = MID, BackgroundColor3 = win.Accent, BackgroundTransparency = 0.7, Position = UDim2.fromOffset((i.Position.X - at.X) / s, (i.Position.Y - at.Y) / s), Size = UDim2.fromOffset(10, 10) }, hov)
				round(drop)
				tw(drop, 0.6, { Size = UDim2.fromOffset(420, 420), BackgroundTransparency = 1 })
				task.delay(0.6, function() drop:Destroy() end)
			end)
			h._head.MouseEnter:Connect(function() tw(hov, 0.12, { BackgroundTransparency = 0 }) end)
			h._head.MouseLeave:Connect(function() tw(hov, 0.25, { BackgroundTransparency = 1 }) end)
			h._head.MouseButton1Down:Connect(function() tw(hov, 0.08, { BackgroundColor3 = C.Well }) end)
			h._head.MouseButton1Up:Connect(function() tw(hov, 0.25, { BackgroundColor3 = C.Hover }) end)
		end
		h._tile = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = C.Active, Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(32, 32) }, h._head)
		corner(h._tile, 10)
		h._icon = icon(h._tile, iconFor(o), 17, C.Soft, UDim2.fromScale(0.5, 0.5))
		h._label = text(h._head, o.Name or "", MED, 16, C.Text, desc and UDim2.fromOffset(56, 10) or UDim2.fromOffset(56, 0), UDim2.new(1, -70 - (right or 0), desc and 0 or 1, desc and 20 or 0))
		if desc then text(h._head, desc, REG, 14, C.SubText, UDim2.fromOffset(56, 31), UDim2.new(1, -70 - (right or 0), 0, 18)) end
	end
	h._name = tostring(o.Name or "")
	h._search = string.lower(tostring(o.Name or o.Title or o.Text or "") .. " " .. tostring(desc or ""))
	function h:SetText(t) if self._label then self._label.Text = tostring(t) end self._search = string.lower(tostring(t)) end
	function h:SetVisible(v) self._shown = v and true or false g.refresh() end
	function h:Destroy()
		if self._off then self._off() end
		for i, r in ipairs(g.rows) do if r == self then table.remove(g.rows, i) break end end
		if self._flag then UI.Flags[self._flag] = nil win.flags[self._flag] = nil end
		self._outer:Destroy()
		g.refresh()
	end
	table.insert(g.rows, h)
	g.refresh()
	return h
end
local function flag(h, o)
	if o.Flag then h._flag = o.Flag UI.Flags[o.Flag] = h h._win.flags[o.Flag] = h end
	return h
end
local function field(h, class, width, props)
	props.AnchorPoint, props.Position, props.Size = Vector2.new(1, 0.5), UDim2.new(1, -14, 0.5, 0), UDim2.fromOffset(width, 30)
	props.BackgroundColor3, props.TextColor3, props.Font, props.TextSize = C.Hover, C.Text, MED, 15
	local b = new(class, props, h._head)
	corner(b, 9)
	return b
end

function Elements:CreateButton(o)
	local h = makeRow(self, o, 26, true)
	local tint = o.Danger and BAD or nil
	h._danger = o.Danger
	local ch = text(h._head, "›", MED, 23, C.SubText, UDim2.new(1, -30, 0, -1), UDim2.new(0, 16, 1, 0))
	if tint then h._icon.ImageColor3, h._label.TextColor3 = tint, tint end
	h._head.MouseEnter:Connect(function() tw(ch, 0.2, { Position = UDim2.new(1, -26, 0, -1), TextColor3 = tint or C.Text }) end)
	h._head.MouseLeave:Connect(function() tw(ch, 0.25, { Position = UDim2.new(1, -30, 0, -1), TextColor3 = C.SubText }) end)
	if o.Primary then
		h._tile.Visible, h._label.Visible, ch.Visible = false, false, false
		h._head.Size = UDim2.new(1, 0, 0, 68)
		local f = new("Frame", { Name = "Swatch", BackgroundColor3 = WHITE, Position = UDim2.fromOffset(12, 11), Size = UDim2.new(1, -24, 1, -22) }, h._head)
		corner(f, 12)
		local g = new("UIGradient", { Rotation = 12 }, f)
		h._win:_accent(function() g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, h._win.Accent:Lerp(FIRE, 0.7)), ColorSequenceKeypoint.new(0.55, h._win.Accent), ColorSequenceKeypoint.new(1, h._win.Accent:Lerp(BLACK_, 0.35)) }) end)
		local st = new("UIStroke", { Color = h._win.Accent, Thickness = 0, Transparency = 0.6 }, f)
		clear("TextLabel", { Size = UDim2.fromScale(1, 1), Text = o.Name, Font = BOLD, TextSize = 17, TextColor3 = WHITE }, f)
		local pop = new("UIScale", { Scale = 1 }, f)
		h._head.MouseEnter:Connect(function() tw(st, 0.2, { Thickness = 4 }) tw(g, 0.4, { Offset = Vector2.new(0.25, 0) }) end)
		h._head.MouseLeave:Connect(function() tw(st, 0.25, { Thickness = 0 }) tw(g, 0.4, { Offset = Vector2.new() }) end)
		h._head.MouseButton1Down:Connect(function() tw(pop, 0.08, { Scale = 0.97 }) end)
		h._head.MouseButton1Up:Connect(function() tw(pop, 0.25, { Scale = 1 }, BACK) end)
	end
	function h:Fire() fire(o.Callback) end
	h._head.Activated:Connect(function() h:Fire() end)
	return h
end

function Elements:CreateToggle(o)
	local h = makeRow(self, o, 50, true)
	local win, value, run = h._win, false, 0
	local track = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(40, 23), BackgroundColor3 = C.Well }, h._head)
	round(track)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(222, 222, 226)) }, track)
	local knob = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(17, 17), BackgroundColor3 = C.Soft }, track)
	round(knob)
	local function paint(t)
		tw(track, t, { BackgroundColor3 = value and win.Accent or C.Well })
		tw(knob, t > 0 and 0.32 or 0, { Position = UDim2.new(0, value and 20 or 3, 0.5, 0) }, BACK)
		tw(knob, t, { BackgroundColor3 = value and INK or C.Soft })
		tw(h._tile, t, { BackgroundColor3 = value and win.Accent or C.Active })
		tw(h._icon, t, { ImageColor3 = value and INK or C.Soft })
	end
	win:_accent(function() paint(0) end)
	function h:Get() return value end
	function h:Set(v, silent)
		v = v and true or false
		if v == value then return end
		value, run = v, run + 1
		local mine = run
		paint(0.2)
		if h._twin then h._twin:Set(v, true) end
		if h._watch then h._watch(v) end
		win:_changed()
		win:_subtitle()
		if fxOn and value and win.shown then
			local wave = new("Frame", { ZIndex = 0, AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = win.Accent, BackgroundTransparency = 0.72, Position = UDim2.new(1, -5, 0, 5), Size = UDim2.new(0, 60, 1, -10) }, h._head)
			corner(wave, 10)
			tw(wave, 0.6, { Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1 })
			task.delay(0.62, function() wave:Destroy() end)
		end
		if not silent then fire(o.Callback, value, function() return value and run == mine and not win.dead end) end
	end
	h._off = function() h:Set(false) end
	table.insert(win.toggles, h)
	h._opts = o
	local pinnedAt = -9
	h._head.Activated:Connect(function() if os.clock() - pinnedAt > 0.8 then h:Set(not value) end end)
	-- right click (or a long press on a phone) pins the option to Home
	h._head.MouseButton2Click:Connect(function() win:Pin(h) end)
	h._head.TouchLongPress:Connect(function(_, state) if state == Enum.UserInputState.Begin then pinnedAt = os.clock() win:Pin(h) end end)
	if o.Default == true then h:Set(true) end
	win:_subtitle()
	return flag(h, o)
end

function Elements:CreateSlider(o)
	local h = makeRow(self, o, 176)
	local win, min, max, step = h._win, o.Min or 0, o.Max or 100, o.Step or 1
	local value = min - 1
	local vb = clear("TextBox", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(58, 28), Text = "", Font = MED, TextSize = 15, TextColor3 = C.Soft, TextXAlignment = RIGHT }, h._head)
	local hit = clear("TextButton", { Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -78, 0.5, 0), Size = UDim2.fromOffset(106, 34) }, h._head)
	local track = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = C.Well }, hit)
	round(track)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1) }, track)
	round(fill)
	win:_accent(function() fill.BackgroundColor3 = win.Accent end)
	local knob = new("Frame", { AnchorPoint = MID, Size = UDim2.fromOffset(14, 14), BackgroundColor3 = WHITE }, track)
	round(knob)
	local decimals = #(tostring(step):match("%.(%d+)") or "")
	function h:Get() return value end
	function h:Set(v, silent)
		v = tonumber(v)
		if v then v = tonumber(string.format("%." .. decimals .. "f", math.max(min, math.min(max, min + math.floor((v - min) / step + 0.5) * step)))) end
		local changed = v ~= nil and v ~= value
		if changed then value = v end
		local a = max > min and (value - min) / (max - min) or 0
		tw(fill, 0.1, { Size = UDim2.fromScale(a, 1) })
		tw(knob, 0.1, { Position = UDim2.fromScale(a, 0.5) })
		vb.Text = commas(value, decimals) .. tostring(o.Suffix or "")
		if changed then
			win:_changed()
			if not silent then fire(o.Callback, value) end
		end
	end
	h:Set(o.Default or min, true)
	vb.FocusLost:Connect(function() local plain = vb.Text:gsub(",", "") h:Set(plain:match("%-?[%d%.]+")) end)
	hit.InputBegan:Connect(function(i) if isPress(i) then tw(knob, 0.2, { Size = UDim2.fromOffset(18, 18) }, BACK) end end)
	hit.InputEnded:Connect(function(i) if isPress(i) then tw(knob, 0.2, { Size = UDim2.fromOffset(14, 14) }) end end)
	win:_drag(hit, function(p) h:Set(min + math.max(0, math.min(1, (p.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1))) * (max - min)) end)
	return flag(h, o)
end

function Elements:CreateDropdown(o)
	local h = makeRow(self, o, 150, true)
	local win, multi = h._win, o.Multi == true
	local options, value, rows, isOpen, height = o.Options or {}, multi and {} or nil, {}, false, 0
	local shown = text(h._head, "", MED, 15, C.Soft, UDim2.new(1, -164, 0, 0), UDim2.new(0, 128, 1, 0), RIGHT)
	local ch = clear("TextLabel", { AnchorPoint = MID, Position = UDim2.new(1, -20, 0.5, 0), Size = UDim2.fromOffset(16, 16), Text = "›", Rotation = 90, Font = MED, TextSize = 20, TextColor3 = C.SubText }, h._head)
	local panel = clear("Frame", { LayoutOrder = 2, Visible = false, ClipsDescendants = true, Size = UDim2.new(1, 0, 0, 0) }, h._outer)
	local list = new("ScrollingFrame", { BackgroundColor3 = C.Background, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, -12), ScrollBarThickness = 3, ScrollBarImageColor3 = C.SubText, CanvasSize = UDim2.new() }, panel)
	corner(list, 10)
	vlist(list)
	local filter = clear("TextBox", { LayoutOrder = 0, Visible = false, Size = UDim2.new(1, 0, 0, 34), Text = "", PlaceholderText = "Filter", PlaceholderColor3 = C.SubText, TextColor3 = C.Text, ClearTextOnFocus = false, Font = MED, TextSize = 15, TextXAlignment = LEFT }, list)
	pad(filter, 13, 8)
	local function copy()
		if not multi then return value end
		local t = {}
		for _, x in ipairs(options) do if value[x] then t[#t + 1] = x end end
		return t
	end
	local function paint()
		if multi then
			local s = copy()
			shown.Text = #s == 0 and "None" or tostring(s[1]) .. (#s > 1 and "  +" .. (#s - 1) or "")
		else
			shown.Text = value == nil and "None" or tostring(value)
		end
		for _, r in ipairs(rows) do
			local on
			if multi then on = value[r.opt] == true else on = value == r.opt end
			r.b.TextColor3 = on and win.Accent or C.Soft
		end
	end
	local function layout()
		local n, q = 0, string.lower(filter.Text)
		for _, r in ipairs(rows) do
			r.b.Visible = q == "" or string.find(string.lower(tostring(r.opt)), q, 1, true) ~= nil
			if r.b.Visible then n = n + 1 end
		end
		local full = n * 32 + (filter.Visible and 34 or 0)
		list.CanvasSize = UDim2.fromOffset(0, full)
		height = math.min(full, 194) + 12
		if isOpen then tw(panel, 0.2, { Size = UDim2.new(1, 0, 0, height) }) end
	end
	local function open(v)
		isOpen = v
		if v then panel.Visible = true end
		tw(panel, 0.26, { Size = UDim2.new(1, 0, 0, v and height or 0) })
		tw(ch, 0.26, { Rotation = v and -90 or 90 })
		if not v then task.delay(0.27, function() if not isOpen then panel.Visible = false end end) end
	end
	local function build()
		for _, r in ipairs(rows) do r.b:Destroy() end
		rows = {}
		filter.Visible = #options > 8
		for i, opt in ipairs(options) do
			local b = clear("TextButton", { AutoButtonColor = false, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 32), Text = tostring(opt), Font = MED, TextSize = 15, TextXAlignment = LEFT, TextTruncate = CUT }, list)
			pad(b, 13, 8)
			rows[i] = { b = b, opt = opt }
			b.Activated:Connect(function()
				if multi then value[opt] = (not value[opt]) or nil paint() win:_changed() fire(o.Callback, copy()) else h:Set(opt) open(false) end
			end)
		end
		layout()
		paint()
	end
	h._head.Activated:Connect(function() open(not isOpen) end)
	filter:GetPropertyChangedSignal("Text"):Connect(layout)
	function h:Get() return copy() end
	function h:Set(v, silent)
		if multi then value = {} for _, x in ipairs(type(v) == "table" and v or { v }) do value[x] = true end else value = v end
		paint()
		win:_changed()
		if not silent then fire(o.Callback, copy()) end
	end
	function h:Refresh(opts, keep)
		options = opts or {}
		local have = {}
		for _, x in ipairs(options) do have[x] = true end
		if multi then
			local kept = {}
			for k in pairs(value) do if keep and have[k] then kept[k] = true end end
			value = kept
		elseif value ~= nil and not (keep and have[value]) then
			value = nil
		end
		build()
	end
	build()
	if o.Default ~= nil then h:Set(o.Default, true) end
	win:_accent(paint)
	return flag(h, o)
end

function Elements:CreateInput(o)
	local h = makeRow(self, o, 160)
	local b = field(h, "TextBox", 156, { Text = tostring(o.Default or ""), PlaceholderText = tostring(o.Placeholder or "Type here"), PlaceholderColor3 = C.SubText, ClearTextOnFocus = false, ClipsDescendants = true, TextXAlignment = LEFT })
	pad(b, 11, 8)
	function h:Get() if o.Numeric then return tonumber(b.Text) end return b.Text end
	function h:Set(v, silent)
		b.Text = v == nil and "" or tostring(v)
		h._win:_changed()
		if not silent then fire(o.Callback, h:Get()) end
	end
	b.FocusLost:Connect(function(enter)
		if o.Numeric and b.Text ~= "" and not tonumber(b.Text) then b.Text = tostring(o.Default or "") end
		if o.OnEnterOnly and not enter then return end
		h._win:_changed()
		fire(o.Callback, h:Get())
		if o.ClearOnSubmit then b.Text = "" end
	end)
	return flag(h, o)
end

function Elements:CreateKeybind(o)
	local h = makeRow(self, o, 114)
	local win, key, listening = h._win, nil, false
	local b = field(h, "TextButton", 110, { AutoButtonColor = false, Text = "None" })
	local function toKey(k)
		if typeof(k) == "EnumItem" then return k end
		if type(k) ~= "string" then return nil end
		local ok, r = pcall(function() return Enum.KeyCode[k] end)
		if ok then return r end
		ok, r = pcall(function() return Enum.UserInputType[k] end)
		return ok and r or nil
	end
	function h:Get() return key end
	function h:Set(k, silent)
		key = toKey(k)
		b.Text = key and key.Name or "None"
		win:_changed()
		if not silent then fire(o.Changed, key) end
	end
	h:Set(o.Default, true)
	b.Activated:Connect(function() listening = true win.binding = true b.Text = "Press a key" end)
	win:_on(UIS.InputBegan, function(i)
		if listening then
			local pick = i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode or ((i.UserInputType == Enum.UserInputType.MouseButton2 or i.UserInputType == Enum.UserInputType.MouseButton3) and i.UserInputType) or nil
			if not pick then return end
			listening = false
			task.delay(0.1, function() win.binding = false end)
			if pick == Enum.KeyCode.Escape then h:Set(key, true) elseif pick == Enum.KeyCode.Backspace then h:Set(nil) else h:Set(pick) end
		elseif key and not win.binding and not UIS:GetFocusedTextBox() and (i.KeyCode == key or i.UserInputType == key) then
			fire(o.Callback)
		end
	end)
	return flag(h, o)
end

function Elements:CreateLabel(o)
	if type(o) ~= "table" then o = { Text = o } end
	local h = makeRow(self, { Text = o.Text }, 0, false, true)
	local t = clear("TextLabel", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 40), Text = tostring(o.Text or ""), Font = MED, TextSize = 15, TextColor3 = o.Color or C.Soft, TextWrapped = true, TextXAlignment = LEFT }, h._outer)
	pad(t, 16, 16, 11, 11)
	grow(t, 23, 32)
	function h:SetColor(c) t.TextColor3 = c or C.Soft end
	function h:SetText(s, c) t.Text = tostring(s) if c then t.TextColor3 = c end end
	return h
end

function Elements:CreateParagraph(o)
	local h = makeRow(self, { Title = o.Title }, 0, false, true)
	local function block(order, font, size, color, top, bottom)
		local t = clear("TextLabel", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 24), Text = "", Font = font, TextSize = size, TextColor3 = color, TextWrapped = true, TextXAlignment = LEFT }, h._outer)
		pad(t, 16, 16, top, bottom)
		grow(t, top + bottom + 1, 32)
		return t
	end
	local a, b = block(2, BOLD, 16, C.Text, 11, 2), block(3, REG, 15, C.Soft, 0, 12)
	a.Text, b.Text = tostring(o.Title or ""), tostring(o.Content or "")
	function h:SetText(t) a.Text = tostring(t) end
	function h:SetContent(t) b.Text = tostring(t) end
	function h:Set(p) if p.Title then a.Text = tostring(p.Title) end if p.Content then b.Text = tostring(p.Content) end end
	return h
end

function Elements:CreateDivider()
	local h = makeRow(self, {}, 0, false, true)
	h._head.Size = UDim2.new(1, 0, 0, 10)
	return h
end

function Elements:CreateImage(o)
	local h, cur = makeRow(self, {}, 0, false, true), nil
	h._head.Size = UDim2.new(1, 0, 0, 150)
	local im = clear("ImageLabel", { Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 1, -24), ScaleType = Enum.ScaleType.Fit }, h._head)
	function h:Set(v) cur = v im.Image = iconId(v) or tostring(v or "") end
	function h:Get() return cur end
	h:Set(o.Image)
	return h
end

function Elements:CreateInfo(o)
	local h = makeRow(self, o, 170)
	local t = text(h._head, o.Value or "", MED, 15, C.Soft, UDim2.new(1, -184, 0, 0), UDim2.new(0, 168, 1, 0), RIGHT)
	function h:Get() return t.Text end
	function h:Set(v) t.Text = tostring(v) end
	return h
end

function Elements:CreateStat(o)
	local h, value = makeRow(self, o, 150), 0
	local t = text(h._head, "", BOLD, 17, C.Text, UDim2.new(1, -164, 0, 0), UDim2.new(0, 148, 1, 0), RIGHT)
	function h:Get() return value end
	function h:Set(n) value = tonumber(n) or 0 t.Text = tostring(o.Prefix or "") .. commas(value, o.Decimals or 0) .. tostring(o.Suffix or "") end
	function h:Add(n) h:Set(value + (tonumber(n) or 0)) end
	h:Set(o.Value or o.Default or 0)
	return h
end

function Elements:CreateProgress(o)
	local h, value, max = makeRow(self, o, o.Below and 56 or 176), 0, o.Max or 100
	local pct = text(h._head, "", MED, 15, C.Soft, UDim2.new(1, -66, 0, 0), UDim2.new(0, 52, 1, 0), RIGHT)
	local track = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -78, 0.5, 0), Size = UDim2.fromOffset(106, 4), BackgroundColor3 = C.Well }, h._head)
	if o.Below then
		h._head.Size, h._label.Size = UDim2.new(1, 0, 0, 58), UDim2.new(1, -126, 0, 40)
		track.AnchorPoint, track.Position, track.Size = Vector2.new(0, 1), UDim2.new(0, 56, 1, -13), UDim2.new(1, -130, 0, 5)
	end
	round(track)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1) }, track)
	round(fill)
	h._win:_accent(function() fill.BackgroundColor3 = h._win.Accent end)
	function h:Get() return value end
	function h:Set(n)
		value = math.max(0, math.min(max, tonumber(n) or 0))
		local a = max > 0 and value / max or 0
		tw(fill, 0.2, { Size = UDim2.fromScale(a, 1) })
		pct.Text = math.floor(a * 100 + 0.5) .. "%"
	end
	function h:SetMax(m) max = m h:Set(value) end
	h:Set(o.Value or o.Default or 0)
	return h
end

function Elements:CreateColorPicker(o)
	local h = makeRow(self, o, 140)
	local value = typeof(o.Default) == "Color3" and o.Default or fromHex(o.Default or "") or ACCENTS.Gold
	local b = field(h, "TextBox", 92, { Text = "", ClearTextOnFocus = false })
	local sw = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -114, 0.5, 0), Size = UDim2.fromOffset(24, 24) }, h._head)
	corner(sw, 7)
	function h:Get() return value end
	function h:Set(c, silent)
		if type(c) == "string" then c = fromHex(c) end
		if c then value = c end
		sw.BackgroundColor3, b.Text = value, "#" .. toHex(value)
		h._win:_changed()
		if c and not silent then fire(o.Callback, value) end
	end
	h:Set(value, true)
	b.FocusLost:Connect(function() h:Set(b.Text) end)
	return flag(h, o)
end

---------------------------------------------------------------- longer text, live lists, dialogs
function Elements:CreateText(o)
	local lines = o.Lines or 3
	local h = makeRow(self, { Name = "", Text = o.Name }, 0, false, true)
	h._name = tostring(o.Name or "")
	h._head.Size = UDim2.new(1, 0, 0, lines > 1 and 50 + lines * 19 or 84)
	text(h._head, o.Name or "", MED, 16, C.Text, UDim2.fromOffset(16, 9), UDim2.new(1, -32, 0, 20))
	local b = new("TextBox", { BackgroundColor3 = C.Hover, Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 1, -46), Text = tostring(o.Default or ""), PlaceholderText = tostring(o.Placeholder or "Type here"), PlaceholderColor3 = C.SubText, TextColor3 = C.Text, ClearTextOnFocus = false, MultiLine = lines > 1, TextWrapped = lines > 1, ClipsDescendants = true, Font = MED, TextSize = 15, TextXAlignment = LEFT, TextYAlignment = lines > 1 and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center }, h._head)
	corner(b, 9)
	pad(b, 11, 11, lines > 1 and 7 or 0, lines > 1 and 7 or 0)
	function h:Get() return (b.Text:gsub("^%s+", ""):gsub("%s+$", "")) end
	function h:Set(v) b.Text = tostring(v or "") end
	b.FocusLost:Connect(function() fire(o.Callback, h:Get()) end)
	return flag(h, o)
end

local TONES = { good = rgb(96, 214, 150), bad = BAD, info = rgb(128, 190, 255), gold = rgb(255, 200, 96) }
local function widthOf(str, size, font) return math.ceil(TextService:GetTextSize(tostring(str), size, font, Vector2.new(1000, 30)).X) end
-- a list that is filled again and again: List:Set({ { Title, Sub, Icon or User = UserId, Tag, Tone, Open = function, Actions = { { "Kick", function, "bad" } } } })
function Elements:CreateItems(o)
	local host, list, rows, last = self, {}, {}, nil
	local empty = host:CreateLabel({ Text = o.Empty or "Nothing here yet.", Color = C.SubText })
	local win = empty._win
	function list:Set(items)
		raise()
		if win.dead then return end
		local sig = {}
		for _, x in ipairs(items) do sig[#sig + 1] = tostring(x.Id) .. "|" .. tostring(x.Title) .. "|" .. tostring(x.Sub) .. "|" .. tostring(x.Tag) end
		sig = table.concat(sig, "\n")
		if sig == last then return end
		last = sig
		for _, r in ipairs(rows) do r:Destroy() end
		rows = {}
		local max = o.Max or 60
		empty:SetVisible(#items == 0 or #items > max)
		empty:SetText(#items > max and "Showing the newest " .. max .. " of " .. #items .. "." or (o.Empty or "Nothing here yet."))
		for i = 1, math.min(max, #items) do
			local x = items[i]
			local acts, open = x.Actions or {}, x.Open
			if win.Touch and #acts > 0 then
				-- a phone has no room for a row of buttons: tapping the row shows them
				local all = acts
				acts, open = {}, function() win:Ask({ Title = x.Title, Text = x.Sub, Actions = all }) end
			end
			local right = open and 22 or 0
			for _, a in ipairs(acts) do right = right + widthOf(a[1], 14, BOLD) + 28 end
			local tagW = x.Tag and widthOf(x.Tag, 13, BOLD) + 20 or 0
			local r = makeRow(host, { Name = x.Title, Desc = x.Sub, Icon = x.Icon or "user" }, right + (x.Tag and tagW + 10 or 0), open ~= nil)
			if x.User then
				r._icon.Visible = false
				local av = clear("ImageLabel", { Size = UDim2.fromScale(1, 1), Image = "rbxthumb://type=AvatarHeadShot&id=" .. x.User .. "&w=100&h=100" }, r._tile)
				corner(av, 10)
			end
			local at = -14
			if open then
				text(r._head, "›", MED, 23, C.SubText, UDim2.new(1, -30, 0, -1), UDim2.new(0, 16, 1, 0))
				r._head.Activated:Connect(function() fire(open) end)
				at = -38
			end
			for k = #acts, 1, -1 do
				local a = acts[k]
				local w, bad = widthOf(a[1], 14, BOLD) + 22, a[3] == "bad"
				local b = new("TextButton", { Name = a[1], AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, at, 0.5, 0), Size = UDim2.fromOffset(w, 32), BackgroundColor3 = C.Active, Text = a[1], Font = BOLD, TextSize = 14, TextColor3 = bad and BAD or C.Text }, r._head)
				corner(b, 9)
				b.MouseEnter:Connect(function() tw(b, 0.12, { BackgroundColor3 = bad and BAD or win.Accent, TextColor3 = bad and WHITE or INK }) end)
				b.MouseLeave:Connect(function() tw(b, 0.2, { BackgroundColor3 = C.Active, TextColor3 = bad and BAD or C.Text }) end)
				b.Activated:Connect(function() fire(a[2]) end)
				at = at - w - 6
			end
			if x.Tag then
				local color = TONES[x.Tone or ""] or win.Accent
				local p = new("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, at - 2, 0.5, 0), Size = UDim2.fromOffset(tagW, 23), BackgroundColor3 = C.Card:Lerp(color, 0.17), Text = x.Tag, Font = BOLD, TextSize = 13, TextColor3 = color }, r._head)
				corner(p, 7)
			end
			rows[i] = r
		end
	end
	return list
end

---------------------------------------------------------------- tabs
local Tab = setmetatable({}, { __index = Elements })
Tab.__index = Tab
local Section = setmetatable({}, { __index = Elements })
Section.__index = Section
function Section:SetTitle(t) if self._card.Head then self._card.Head.Text = "  " .. tostring(t) end end

function Tab:CreateSection(o)
	if type(o) ~= "table" then o = { Name = o } end
	self._card = nil
	return setmetatable({ Window = self.Window, _card = makeCard(self, tostring(o.Name or ""), o.Side) }, Section)
end
function Tab:_layout()
	local one = self.Window.narrow or self.count.Right == 0
	self.L.Size = one and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -8, 0, 0)
	self.R.Visible = not one
	for _, g in ipairs(self.cards) do g.Frame.Parent = (one or g.side == "Left") and self.L or self.R end
end
-- free space above the two columns, for tiles across the whole page
function Tab:_top(h)
	self.topH = h
	self.L.Position, self.R.Position = UDim2.fromOffset(0, h), UDim2.new(1, 0, 0, h)
end
function Tab:CreateFeature(o)
	local win, touch = self.Window, self.Window.Touch
	-- a normal toggle does the work (flags, saving, counters); the banner is its face
	local s = self:CreateSection({ Name = "", Side = "Left" })
	self.count.Left = self.count.Left - 1
	local h = s:CreateToggle({ Name = o.Name, Icon = o.Icon, Flag = o.Flag, Callback = o.Callback })
	h:SetVisible(false)
	self.features = self.features or {}
	table.insert(self.features, h)
	local y, H = self.topH or 0, touch and 78 or 104
	self:_top(y + H + 18)
	local f = new("CanvasGroup", { BackgroundColor3 = WHITE, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, H) }, self.cols)
	corner(f, 16)
	local st, bg = new("UIStroke", { Color = WHITE }, f), new("UIGradient", { Rotation = 12 }, f)
	local tile = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, touch and 14 or 20, 0.5, 0), Size = UDim2.fromOffset(touch and 46 or 60, touch and 46 or 60) }, f)
	corner(tile, touch and 14 or 18)
	local ic = icon(tile, iconFor(o), touch and 23 or 30, WHITE, UDim2.fromScale(0.5, 0.5))
	local x = touch and 74 or 98
	text(f, o.Name or "", HEAVY, touch and 19 or 24, C.Text, UDim2.new(0, x, 0.5, touch and -22 or -28), UDim2.new(1, -x - 168, 0, 28))
	local sub = text(f, o.Desc or "", MED, touch and 14 or 15, C.Soft, UDim2.new(0, x, 0.5, touch and 5 or 4), UDim2.new(1, -x - 168, 0, 20))
	local b = new("TextButton", { AutoButtonColor = false, Text = "", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, touch and -14 or -22, 0.5, 0), Size = UDim2.fromOffset(touch and 104 or 134, touch and 40 or 48) }, f)
	corner(b, 14)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(214, 214, 218)) }, b)
	local cap = clear("TextLabel", { Size = UDim2.fromScale(1, 1), Text = "Start", Font = HEAVY, TextSize = 18 }, b)
	local pop = new("UIScale", { Scale = 1 }, b)
	-- light that runs along the bottom while the feature works
	local run = new("Frame", { Visible = false, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(-0.35, 1), Size = UDim2.new(0.35, 0, 0, 3) }, f)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, run)
	local slide = TweenService:Create(run, TweenInfo.new(2.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Position = UDim2.fromScale(1, 1) })
	local since = 0
	local function paint(t)
		local on, a = h:Get(), win.Accent
		bg.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.Card:Lerp(a, on and 0.34 or 0.14)), ColorSequenceKeypoint.new(0.6, C.Card), ColorSequenceKeypoint.new(1, C.Card:Lerp(a, on and 0.14 or 0.04)) })
		tw(st, t, { Color = on and C.Card:Lerp(a, 0.75) or C.Well })
		tw(tile, t, { BackgroundColor3 = on and a or C.Active })
		tw(ic, t, { ImageColor3 = on and INK or a })
		tw(b, t, { BackgroundColor3 = on and C.Well or a })
		cap.Text, cap.TextColor3 = on and "Stop" or "Start", on and WHITE or INK
		run.BackgroundColor3 = a
	end
	local function clock()
		if not h:Get() then sub.Text = tostring(o.Desc or "") return end
		local n = math.floor(os.clock() - since)
		sub.Text = string.format("Running   %d:%02d:%02d", math.floor(n / 3600), math.floor(n / 60) % 60, n % 60)
	end
	h._watch = function(on)
		since = os.clock()
		run.Visible = on and fxOn
		run.Position = UDim2.fromScale(-0.35, 1)
		if on and fxOn then slide:Play() else slide:Cancel() end
		paint(0.3)
		clock()
		if on and fxOn and win.shown then
			pop.Scale = 0.88
			tw(pop, 0.45, { Scale = 1 }, BACK)
			tile.Rotation = -30
			tw(tile, 0.5, { Rotation = 0 }, BACK)
		end
	end
	win:_accent(function() paint(0) end)
	table.insert(win.ticks, clock)
	b.MouseEnter:Connect(function() tw(pop, 0.2, { Scale = 1.05 }, BACK) end)
	b.MouseLeave:Connect(function() tw(pop, 0.2, { Scale = 1 }) end)
	b.Activated:Connect(function() h:Set(not h:Get()) end)
	h._face = f
	if o.Default == true then h:Set(true) end
	return h
end
function Tab:Select() self.Window:SelectTab(self) end
-- CreateTiles({ { Name, Value } }) gives one card with a value per row
function Tab:CreateTiles(items)
	local s, out = self:CreateSection(""), {}
	for i, it in ipairs(items) do out[i] = s:CreateInfo(it) end
	return out
end

---------------------------------------------------------------- window
local Window = {}
Window.__index = Window
function Window:_on(signal, fn) table.insert(self.conns, signal:Connect(fn)) end
function Window:_accent(fn) table.insert(self.paint, fn) fn() end
function Window:_flowStep()
	self.Accent = Color3.fromHSV((os.clock() / 14) % 1, 0.5, 0.98)
	for _, f in ipairs(self.paint) do pcall(f) end
end
function Window:SetAccent(c)
	self.baseAccent = c
	if self.flow and self.flow:Get() then return self.flow:Set(false) end -- switching it off applies baseAccent
	if type(c) == "string" then
		self.accentName = ACCENTS[c] and c or "Gold"
		c = ACCENTS[self.accentName]
	else
		self.accentName = "Custom"
	end
	self.Accent = c
	for _, f in ipairs(self.paint) do pcall(f) end
	self:_changed()
end
local function near(a, b) return math.abs(a.R - b.R) < 0.0025 and math.abs(a.G - b.G) < 0.0025 and math.abs(a.B - b.B) < 0.0025 end
function Window:SetBackground(name)
	if not BACKS[name] or (name == self.backName and C.Background == tint(name, "Background")) then return end
	self.backName = name
	local swaps = {}
	for _, k in ipairs(TINTED) do
		local to = tint(name, k)
		swaps[#swaps + 1] = { C[k], to }
		C[k] = to
	end
	local function swap(i, prop)
		local was = i[prop]
		for _, s in ipairs(swaps) do if near(was, s[1]) then i[prop] = s[2] return end end
	end
	local function pass()
		if self.dead then return end
		for _, i in ipairs(self.gui:GetDescendants()) do
			if i.Name ~= "Swatch" then
				if i:IsA("GuiObject") then swap(i, "BackgroundColor3") end
				if i:IsA("UIStroke") then swap(i, "Color") end
			end
		end
		for _, f in ipairs(self.paint) do pcall(f) end
	end
	pass()
	-- a second pass for rows that were in the middle of an animation
	task.delay(0.35, function() if self.backName == name then raise() pass() end end)
	self:_changed()
end
-- "Royal", or { Background = "Plum", Accent = "Gold" }, or { Accent = Color3 }
function Window:SetTheme(t)
	if type(t) == "string" then t = UI.Themes[t] or { Accent = t } end
	if not t then return end
	if t.Background then self:SetBackground(t.Background) end
	if t.Accent then self:SetAccent(t.Accent) end
end
function Window:_drag(inst, move, began)
	local held
	inst.InputBegan:Connect(function(i)
		if not isPress(i) then return end
		held = i
		if self.current then self.current.page.ScrollingEnabled = false end
		if began then began(i.Position) else move(i.Position) end
	end)
	self:_on(UIS.InputChanged, function(i)
		if held and (i == held or (i.UserInputType == Enum.UserInputType.MouseMovement and held.UserInputType == Enum.UserInputType.MouseButton1)) then move(i.Position) end
	end)
	self:_on(UIS.InputEnded, function(i)
		if held and (i == held or i.UserInputType == Enum.UserInputType.MouseButton1) then
			held = nil
			if self.current then self.current.page.ScrollingEnabled = true end
		end
	end)
end

function Window:CreateTab(o)
	if type(o) ~= "table" then o = { Name = o } end
	local win = self
	local tab = setmetatable({ Window = win, Name = tostring(o.Name or "Tab"), Title = tostring(o.Title or o.Name or "Tab"), Desc = o.Desc, cards = {}, count = { Left = 0, Right = 0 }, order = 0 }, Tab)
	local small = win.Touch
	local b = clear("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = C.Hover, LayoutOrder = #win.tabs + 1, Size = UDim2.new(1, 0, 0, small and 42 or 40) }, win.nav)
	corner(b, 10)
	tab.button = b
	tab.icon = icon(b, iconId(o.Icon) or iconId("box"), small and 20 or 18, C.SubText, small and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 22, 0.5, 0))
	tab.label = text(b, tab.Name, MED, 16, C.SubText, UDim2.fromOffset(43, 0), UDim2.new(1, -50, 1, 0))
	tab.label.Visible = not small
	tab.badge = new("TextLabel", { Visible = false, ZIndex = 2, AnchorPoint = MID, BackgroundColor3 = C.Well, Position = small and UDim2.new(1, -8, 0, 9) or UDim2.new(1, -21, 0.5, 0), Size = small and UDim2.fromOffset(15, 15) or UDim2.fromOffset(24, 20), Text = "0", Font = BOLD, TextSize = small and 11 or 14 }, b)
	corner(tab.badge, 7)
	tab.badgePop = new("UIScale", { Scale = 1 }, tab.badge)
	win:_accent(function() tab.badge.TextColor3 = win.Accent end)
	b.MouseEnter:Connect(function() if win.current ~= tab then tw(b, 0.12, { BackgroundTransparency = 0.45 }) end end)
	b.MouseLeave:Connect(function() tw(b, 0.2, { BackgroundTransparency = 1 }) end)
	b.Activated:Connect(function() win:SelectTab(tab) end)
	tab.page = clear("ScrollingFrame", { Visible = false, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), ScrollBarThickness = 3, ScrollBarImageColor3 = C.Well, ScrollingDirection = Enum.ScrollingDirection.Y }, win.pages)
	tab.cols = clear("Frame", { Position = UDim2.fromOffset(win.pad, 2), Size = UDim2.new(1, -win.pad * 2, 0, 0) }, tab.page)
	local function column(x)
		local c = clear("Frame", { AnchorPoint = Vector2.new(x, 0), Position = UDim2.fromScale(x, 0), Size = UDim2.new(0.5, -8, 0, 0), AutomaticSize = AUTOY }, tab.cols)
		return c, vlist(c, 18)
	end
	local ll, rl
	tab.L, ll = column(0)
	tab.R, rl = column(1)
	local function canvas()
		tab.page.CanvasSize = UDim2.fromOffset(0, math.max(ll.AbsoluteContentSize.Y, tab.R.Visible and rl.AbsoluteContentSize.Y or 0) / currentScale() + 26 + (tab.topH or 0))
	end
	ll:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(canvas)
	rl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(canvas)
	tab.canvas = canvas
	tab:_layout()
	table.insert(win.tabs, tab)
	win:_nav()
	win.nav.CanvasSize = UDim2.fromOffset(0, #win.tabs * ((small and 42 or 40) + 3))
	if not win.current then win:SelectTab(tab) end
	return tab
end
function Window:_tab(name) for _, t in ipairs(self.tabs) do if t.Name == name then return t end end end

function Window:_subtitle()
	local total = 0
	for _, t in ipairs(self.tabs) do
		local n = 0
		for _, h in ipairs(self.toggles) do if h._group.Tab == t and h:Get() then n = n + 1 end end
		total = total + n
		if t.badge.Text ~= tostring(n) then
			t.badge.Text, t.badge.Visible = tostring(n), n > 0
			if fxOn and n > 0 then t.badgePop.Scale = 1.35 tw(t.badgePop, 0.35, { Scale = 1 }, BACK) end
		end
	end
	self.running = total
	self.bubbleCount.Text, self.bubbleCount.Visible = tostring(total), total > 0
	local t = self.current
	if not t then return end
	local on, all = 0, 0
	for _, h in ipairs(self.toggles) do
		if h._group.Tab == t or t.Name == "Home" then
			all = all + 1
			if h:Get() then on = on + 1 end
		end
	end
	local parts = { self.title }
	if self.sub then parts[2] = self.sub end
	if all > 0 then parts[#parts + 1] = on .. " of " .. all .. " running" elseif t.Desc then parts = { tostring(t.Desc) } end
	self.heroSub.Text = table.concat(parts, "   ·   ")
end

function Window:_nav()
	local y = 0
	for _, t in ipairs(self.tabs) do
		if t.button.Visible then
			t.button.Position = UDim2.fromOffset(0, y)
			if t == self.current then tw(self.glide, 0.38, { Position = UDim2.fromOffset(0, y) }, BACK) end
			y = y + t.button.Size.Y.Offset + 3
		end
	end
end
function Window:SelectTab(tab)
	if self.current == tab then return end
	local first = self.current == nil
	self.current = tab
	for _, t in ipairs(self.tabs) do
		local on = t == tab
		t.page.Visible = on
		tw(t.button, 0.2, { BackgroundTransparency = 1 })
		t.label.TextColor3 = on and WHITE or rgb(255, 216, 210)
		t.icon.ImageColor3 = on and WHITE or rgb(255, 216, 210)
	end
	tab.page.Visible = true
	self:_nav()
	if fxOn then tab.icon.Rotation = -25 tw(tab.icon, 0.45, { Rotation = 0 }, BACK) end
	tab.label.TextColor3, tab.icon.ImageColor3 = WHITE, WHITE
	self.heroTitle.Text = tab.Title
	self:_subtitle()
	if fxOn and not first then
		tab.cols.Position = UDim2.fromOffset(self.pad, 18)
		tw(tab.cols, 0.35, { Position = UDim2.fromOffset(self.pad, 2) })
		for n, g in ipairs(tab.cards) do
			g.pop = g.pop or new("UIScale", {}, g.Frame)
			g.pop.Scale = 0.94
			TweenService:Create(g.pop, TweenInfo.new(0.42, BACK, Enum.EasingDirection.Out, 0, false, math.min(n, 6) * 0.05), { Scale = 1 }):Play()
		end
		local home = UDim2.fromOffset(self.pad + 2, self.titleY)
		self.heroTitle.Position = home + UDim2.fromOffset(26, 0)
		tw(self.heroTitle, 0.45, { Position = home })
		self.heroTitle.TextTransparency, self.heroSub.TextTransparency = 1, 1
		tw(self.heroTitle, 0.35, { TextTransparency = 0 })
		tw(self.heroSub, 0.5, { TextTransparency = 0 })
	end
end

function Window:_search(q)
	q = string.lower(q)
	self.query = q
	local first
	for _, t in ipairs(self.tabs) do
		local hit = false
		for _, g in ipairs(t.cards) do
			local whole = q == "" or string.find(g.title, q, 1, true) ~= nil
			for _, h in ipairs(g.rows) do h._match = whole or string.find(h._search, q, 1, true) ~= nil end
			if g.refresh() then hit = true end
		end
		for _, h in ipairs(t.features or {}) do if q ~= "" and string.find(h._search, q, 1, true) then hit = true end end
		t.hit = hit
		t.button.Visible = q == "" or hit
		if hit and not first then first = t end
	end
	self:_nav()
	if q ~= "" and first and not self.current.hit then self:SelectTab(first) end
end

function Window:Pin(h, quiet)
	local s = self.quick
	if not s or h._isTwin then
		if h._isTwin then return self:Pin(h._isTwin, quiet) end
		return
	end
	if h._twin then
		local row = h._twin
		h._twin, row._off = nil, nil
		row:Destroy()
		for i, x in ipairs(self.pins) do if x == h then table.remove(self.pins, i) break end end
	else
		local row = s:CreateToggle({ Name = h._name, Icon = h._opts.Icon, Default = h:Get(), Callback = function(v) h:Set(v) end })
		for i, x in ipairs(self.toggles) do if x == row then table.remove(self.toggles, i) break end end
		h._twin, row._isTwin = row, h
		table.insert(self.pins, h)
	end
	self.quickHint:SetVisible(#self.pins == 0)
	self:_subtitle()
	if quiet then return end
	self:_changed()
	UI:Notify({ Title = h._twin and "Pinned to Home" or "Removed from Home", Content = h._name, Duration = 2 })
end

-- shows where an option is: opens its tab and lights the row for a moment
function Window:_show(h)
	local tab = h._group.Tab
	h._group.closed = false
	h._group.refresh()
	self:SelectTab(tab)
	local face = h._face or h._head
	local s = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = self.Accent, Thickness = 2 }, face)
	if not h._face then
		task.delay(0.05, function() if not self.dead then tab.page.CanvasPosition = Vector2.new(0, math.max(0, (face.AbsolutePosition.Y - tab.cols.AbsolutePosition.Y) / currentScale() - 60)) end end)
	end
	TweenService:Create(s, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	task.delay(1.5, function() s:Destroy() end)
end
function Window:Palette()
	raise()
	if self.pal then return self.pal.close() end
	local win, touch = self, self.Touch
	if not self.shown then self:Toggle(true) end
	local P = { rows = {}, found = {}, at = 1 }
	self.pal = P
	local dim = new("TextButton", { ZIndex = 12, AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, self.root)
	corner(dim, 18)
	tw(dim, 0.2, { BackgroundTransparency = 0.42 })
	local ROW, MAX = touch and 38 or 46, touch and 5 or 7
	local box = new("Frame", { Active = true, ClipsDescendants = true, AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.Card, Position = UDim2.new(0.5, 0, 0, touch and 16 or 66), Size = UDim2.new(0, touch and 440 or 540, 0, 58) }, dim)
	corner(box, 16)
	new("UIStroke", { Color = self.Accent, Thickness = 1.5 }, box)
	local sc = new("UIScale", { Scale = 0.94 }, box)
	tw(sc, 0.25, { Scale = 1 }, BACK)
	icon(box, iconId("search"), 19, self.Accent, UDim2.fromOffset(29, 29))
	local input = clear("TextBox", { Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -70, 0, 58), Text = "", PlaceholderText = "Find an option and press Enter", PlaceholderColor3 = C.SubText, TextColor3 = C.Text, ClearTextOnFocus = false, Font = MED, TextSize = 18, TextXAlignment = LEFT }, box)
	new("Frame", { BackgroundColor3 = C.Line, Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 1) }, box)
	local sel = new("Frame", { BackgroundColor3 = C.Active, Position = UDim2.fromOffset(8, 67), Size = UDim2.new(1, -16, 0, ROW) }, box)
	corner(sel, 11)
	local all = {}
	for _, t in ipairs(self.tabs) do
		all[#all + 1] = { name = t.Name, where = "Tab", tab = t, img = t.icon.Image }
		for _, g in ipairs(t.cards) do
			for _, h in ipairs(g.rows) do
				if h._name ~= "" and h._icon and not h._isTwin and (h._shown or h._face) then all[#all + 1] = { name = h._name, where = t.Name, h = h, img = h._icon.Image } end
			end
		end
	end
	local function paint()
		for i, r in ipairs(P.rows) do
			local x = P.found[i]
			r.f.Visible = x ~= nil
			if x then
				local on = x.h and x.h._opts and x.h:Get()
				r.ic.Image, r.ic.ImageColor3 = x.img, i == P.at and win.Accent or C.Soft
				r.name.Text, r.where.Text = x.name, x.where
				r.state.Text = x.h and x.h._opts and (on and "On" or "Off") or ""
				r.state.TextColor3 = on and win.Accent or C.SubText
			end
		end
		sel.Visible = #P.found > 0
		tw(sel, 0.14, { Position = UDim2.fromOffset(8, 67 + (P.at - 1) * ROW) })
	end
	local function find()
		local q, first, later = string.lower(input.Text), {}, {}
		for _, x in ipairs(all) do
			local at = string.find(string.lower(x.name), q, 1, true)
			if at == 1 then first[#first + 1] = x elseif at then later[#later + 1] = x end
		end
		for _, x in ipairs(later) do first[#first + 1] = x end
		P.found, P.at = {}, 1
		for i = 1, math.min(MAX, #first) do P.found[i] = first[i] end
		tw(box, 0.22, { Size = UDim2.new(0, touch and 440 or 540, 0, 58 + (#P.found > 0 and #P.found * ROW + 18 or 0)) })
		paint()
	end
	function P.go(i)
		local x = P.found[i or P.at]
		if not x then return end
		if x.tab then P.close() win:SelectTab(x.tab) return end
		if x.h._opts then x.h:Set(not x.h:Get()) paint() return end -- stays open, so several can be switched
		P.close()
		win:_show(x.h)
		if x.h.Fire and not x.h._danger then x.h:Fire() end
	end
	function P.move(d) if #P.found > 0 then P.at = (P.at - 1 + d) % #P.found + 1 paint() end end
	function P.close()
		if win.pal ~= P then return end
		win.pal = nil
		tw(dim, 0.15, { BackgroundTransparency = 1 })
		tw(sc, 0.15, { Scale = 0.94 })
		task.delay(0.13, function() dim:Destroy() end)
	end
	P.type = function(s) input.Text = s end
	for i = 1, MAX do
		local f = clear("TextButton", { ZIndex = 2, AutoButtonColor = false, Text = "", Position = UDim2.fromOffset(8, 67 + (i - 1) * ROW), Size = UDim2.new(1, -16, 0, ROW) }, box)
		P.rows[i] = {
			f = f, ic = icon(f, "", 18, C.Soft, UDim2.new(0, 22, 0.5, 0)), name = text(f, "", MED, 16, C.Text, UDim2.fromOffset(46, 0), UDim2.new(1, -220, 1, 0)),
			where = text(f, "", MED, 14, C.SubText, UDim2.new(1, -168, 0, 0), UDim2.new(0, 104, 1, 0), RIGHT), state = text(f, "", BOLD, 15, C.SubText, UDim2.new(1, -54, 0, 0), UDim2.new(0, 40, 1, 0), RIGHT),
		}
		f.MouseEnter:Connect(function() if P.found[i] then P.at = i paint() end end)
		f.Activated:Connect(function() P.go(i) end)
	end
	input:GetPropertyChangedSignal("Text"):Connect(find)
	input.FocusLost:Connect(function(enter)
		if not enter or win.pal ~= P then return end
		P.go()
		if win.pal == P then task.defer(function() if win.pal == P then input:CaptureFocus() end end) end
	end)
	dim.Activated:Connect(function() P.close() end)
	find()
	task.delay(0.05, function() if win.pal == P then input:CaptureFocus() end end)
	return P
end

-- Window:Ask({ Title, Text, Fields = { { Name = "Reason", Placeholder = "" }, { Name = "Time", Choices = { ... } } }, Button = "Ban", Danger = true, Callback = function(values) end })
-- or a list of actions instead of a button: Actions = { { "Copy", function } }
function Window:Ask(o)
	raise()
	if self.ask then self.ask() end
	local win, wide = self, self.Touch and 420 or 460
	local dim = new("TextButton", { ZIndex = 13, AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, self.root)
	corner(dim, 18)
	tw(dim, 0.2, { BackgroundTransparency = 0.38 })
	local box = new("TextButton", { AutoButtonColor = false, Text = "", AnchorPoint = MID, BackgroundColor3 = C.Card, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(wide, 100) }, dim)
	corner(box, 16)
	new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = o.Danger and BAD or self.Accent, Thickness = 1.5 }, box)
	local sc = new("UIScale", { Scale = 0.92 }, box)
	tw(sc, 0.28, { Scale = 1 }, BACK)
	local function close()
		if win.ask ~= close then return end
		win.ask = nil
		tw(dim, 0.15, { BackgroundTransparency = 1 })
		tw(sc, 0.15, { Scale = 0.94 })
		task.delay(0.12, function() dim:Destroy() end)
	end
	win.ask = close
	dim.Activated:Connect(close)
	text(box, o.Title or "", HEAVY, 21, C.Text, UDim2.fromOffset(20, 16), UDim2.new(1, -40, 0, 26))
	local y = 48
	if o.Text and o.Text ~= "" then
		local h = math.ceil(TextService:GetTextSize(o.Text, 15, REG, Vector2.new(wide - 40, 1000)).Y) + 2
		local t = text(box, o.Text, REG, 15, C.Soft, UDim2.fromOffset(20, y), UDim2.new(1, -40, 0, h))
		t.TextWrapped, t.TextTruncate = true, Enum.TextTruncate.None
		y = y + h + 6
	end
	local values, boxes = {}, {}
	for _, f in ipairs(o.Fields or {}) do
		text(box, f.Name, MED, 14, C.SubText, UDim2.fromOffset(20, y + 6), UDim2.new(1, -40, 0, 18))
		y = y + 28
		if f.Choices then
			local x, chips = 20, {}
			local function paint()
				for _, c in ipairs(chips) do
					local on = values[f.Name] == c.v
					tw(c.b, 0.15, { BackgroundColor3 = on and win.Accent or C.Active, TextColor3 = on and INK or C.Soft })
				end
			end
			for _, v in ipairs(f.Choices) do
				local w = widthOf(v, 15, BOLD) + 26
				if x + w > wide - 20 then x, y = 20, y + 40 end
				local b = new("TextButton", { Name = v, AutoButtonColor = false, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 34), BackgroundColor3 = C.Active, Text = v, Font = BOLD, TextSize = 15, TextColor3 = C.Soft }, box)
				corner(b, 10)
				chips[#chips + 1] = { b = b, v = v }
				b.Activated:Connect(function() values[f.Name] = v paint() end)
				x = x + w + 6
			end
			values[f.Name] = f.Default or f.Choices[1]
			paint()
			y = y + 44
		else
			local b = new("TextBox", { BackgroundColor3 = C.Active, Position = UDim2.fromOffset(20, y), Size = UDim2.new(1, -40, 0, 40), Text = tostring(f.Default or ""), PlaceholderText = tostring(f.Placeholder or ""), PlaceholderColor3 = C.SubText, TextColor3 = C.Text, ClearTextOnFocus = false, ClipsDescendants = true, Font = MED, TextSize = 16, TextXAlignment = LEFT }, box)
			corner(b, 10)
			pad(b, 13, 13)
			boxes[f.Name] = b
			y = y + 48
		end
	end
	y = y + 8
	local function button(label, x, w, back, front, fn)
		local b = new("TextButton", { Name = label, AutoButtonColor = false, Position = x, Size = w, BackgroundColor3 = back, Text = label, Font = BOLD, TextSize = 16, TextColor3 = front }, box)
		corner(b, 11)
		b.MouseEnter:Connect(function() tw(b, 0.12, { BackgroundColor3 = back:Lerp(WHITE, 0.12) }) end)
		b.MouseLeave:Connect(function() tw(b, 0.2, { BackgroundColor3 = back }) end)
		b.Activated:Connect(fn)
	end
	if o.Actions then
		for _, a in ipairs(o.Actions) do
			button(a[1], UDim2.fromOffset(20, y), UDim2.new(1, -40, 0, 40), C.Active, a[3] == "bad" and BAD or C.Text, function() close() fire(a[2]) end)
			y = y + 46
		end
		y = y + 12
	else
		button("Cancel", UDim2.fromOffset(20, y), UDim2.new(0.36, -26, 0, 42), C.Active, C.Soft, close)
		button(o.Button or "OK", UDim2.new(0.36, 4, 0, y), UDim2.new(0.64, -24, 0, 42), o.Danger and BAD or win.Accent, o.Danger and WHITE or INK, function()
			for k, b in pairs(boxes) do values[k] = b.Text end
			close()
			fire(o.Callback, values)
		end)
		y = y + 60
	end
	box.Size = UDim2.fromOffset(wide, y)
	return close
end

function Window:SetTitle(t) self.title = tostring(t) self:_subtitle() end
function Window:SetStatus(s) self.status = tostring(s) end
-- unix time counts down, any other text is shown as it is
function Window:SetKeyExpiry(v) self.keyEnds = v self:_keyTick() end
function Window:_keyTick()
	local v = self.keyEnds
	if type(v) == "number" then
		local left = math.max(0, math.floor(v - os.time()))
		if left > 0 and left < 3600 and not self.warned then
			self.warned = true
			UI:Notify({ Title = "Your key ends soon", Content = "Less than an hour left.", Duration = 8 })
		elseif left == 0 and not self.ended then
			self.ended = true
			fire(self.opts.OnKeyExpired, self)
		end
		local d, h, m = math.floor(left / 86400), math.floor(left / 3600) % 24, math.floor(left / 60) % 60
		self.keyText.Text = left == 0 and "Expired" or (d > 0 and d .. "d " .. h .. "h" or h .. "h " .. m .. "m")
	else
		self.keyText.Text = tostring(v or "Active")
	end
end
function Window:Toggle(v)
	if self.dead then return end
	if v == nil then v = not self.shown end
	self.shown = v
	if v and fxOn then self.spin:Play() else self.spin:Pause() end
	if v then
		self.root.Visible, self.bubble.Visible = true, false
		self.scale.Scale = self.userScale * 0.94
		tw(self.scale, 0.28, { Scale = self.userScale }, BACK)
	else
		tw(self.scale, 0.14, { Scale = self.userScale * 0.94 })
		task.delay(fxOn and 0.13 or 0, function()
			if self.shown or self.dead then return end
			self.root.Visible, self.bubble.Visible = false, true
		end)
	end
end
function Window:SetScale(n) self.userScale = n self.scale.Scale = n end
function Window:SetHud(on)
	raise()
	if self.hud then self.hud.frame:Destroy() self.hud = nil end
	if not on or self.dead then return end
	local win, h = self, { cells = {} }
	local f = new("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = C.Background, BackgroundTransparency = 0.08, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -50), Size = UDim2.fromOffset(372, 38) }, self.gui)
	corner(f, 13)
	h.frame, h.edge = f, new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = self.Accent, Thickness = 1.5 }, f)
	emblem(f, 26, UDim2.new(0, 25, 0.5, 0))
	for i, name in ipairs({ "FPS", "Ping", "Running", "Time" }) do
		local x = 48 + (i - 1) * 80
		new("Frame", { BackgroundColor3 = C.Well, Position = UDim2.fromOffset(x, 10), Size = UDim2.fromOffset(1, 18) }, f)
		text(f, name, MED, 11, C.SubText, UDim2.fromOffset(x + 11, 4), UDim2.fromOffset(66, 13))
		h.cells[i] = text(f, "-", BOLD, 15, C.Text, UDim2.fromOffset(x + 11, 16), UDim2.fromOffset(68, 18))
	end
	tw(f, 0.45, { Position = UDim2.new(0.5, 0, 0, 12) }, BACK)
	local from, at
	self:_drag(f, function(p) f.Position = UDim2.new(at.X.Scale, at.X.Offset + p.X - from.X, at.Y.Scale, at.Y.Offset + p.Y - from.Y) end, function(p) from, at = p, f.Position end)
	self.hud = h
end
function Window:Destroy()
	if self.dead then return end
	self.closing = true
	for _, h in ipairs(self.toggles) do h:Set(false) end
	self.dead = true
	for _, c in ipairs(self.conns) do c:Disconnect() end
	for f in pairs(self.flags) do UI.Flags[f] = nil end
	self.gui:Destroy()
	if ENV.NexusAdminWindow == self then ENV.NexusAdminWindow = nil end
	fire(self.onClose)
end

---------------------------------------------------------------- saved options
function Window:_file(name) local clean = tostring(name or "default"):gsub("[^%w%-_ ]", "_") return self.folder .. "/" .. clean .. ".json" end
function Window:SaveConfig(name)
	return pcall(function()
		local data = {}
		for f, h in pairs(self.flags) do
			local v = h:Get()
			if typeof(v) == "Color3" then v = { color = toHex(v) } elseif typeof(v) == "EnumItem" then v = { key = v.Name } end
			data[f] = v
		end
		if not isfolder("NexusHub") then makefolder("NexusHub") end
		if not isfolder(self.folder) then makefolder(self.folder) end
		writefile(self:_file(name), HttpService:JSONEncode(data))
	end)
end
function Window:LoadConfig(name)
	if self.defaults then self:_finish() end
	local ok, err = pcall(function()
		if not isfile(self:_file(name)) then error("Nothing saved yet", 0) end
		for f, v in pairs(HttpService:JSONDecode(readfile(self:_file(name)))) do
			local h = self.flags[f]
			if type(v) == "table" then v = v.color or v.key or v end
			if h then pcall(function() h:Set(v) end) end
		end
	end)
	self.loaded = true
	return ok, err
end
function Window:DeleteConfig(name) return pcall(function() delfile(self:_file(name)) end) end
function Window:_changed()
	if not self.autoSave or not self.loaded or self.closing or self.saving then return end
	self.saving = true
	task.delay(0.6, function()
		self.saving = false
		if not self.dead and not self.closing then self:SaveConfig() end
	end)
end

---------------------------------------------------------------- built-in tabs
function Window:CreateHomeTab()
	if self:_tab("Home") then return self:_tab("Home") end
	local win, began, touch = self, self.began, self.Touch
	local t = self:CreateTab({ Name = "Home", Icon = "home", Title = "Hi, " .. LP.DisplayName })
	-- four number tiles across the whole page
	local TH = touch and 58 or 84
	t:_top(TH + 18)
	local tile = {}
	for i, x in ipairs({ { "Session", "activity" }, { "FPS", "gauge" }, { "Ping", "wind" }, { "Running", "bot" } }) do
		local f = new("Frame", { BackgroundColor3 = C.Card, Position = UDim2.new((i - 1) / 4, (i - 1) * 4, 0, 0), Size = UDim2.new(0.25, -12, 0, TH) }, t.cols)
		corner(f, 14)
		new("UIStroke", { Color = C.Line }, f)
		local ic = icon(f, iconId(x[2]), touch and 14 or 18, WHITE, UDim2.new(1, touch and -16 or -24, 0, touch and 16 or 24))
		win:_accent(function() ic.ImageColor3 = win.Accent end)
		text(f, x[1], MED, touch and 13 or 15, C.SubText, UDim2.fromOffset(touch and 11 or 16, touch and 7 or 14), UDim2.new(1, -46, 0, 18))
		tile[i] = text(f, i == 1 and "0:00:00" or (i == 4 and "0" or "-"), HEAVY, touch and 20 or 27, C.Text, UDim2.fromOffset(touch and 11 or 16, touch and 28 or 40), UDim2.new(1, touch and -14 or -24, 0, touch and 24 or 32))
	end
	local a = t:CreateSection({ Name = "Performance", Side = "Left" })
	local gr = makeRow(a, {}, 0, false, true)
	gr._head.Size, gr._search = UDim2.new(1, 0, 0, 118), "fps graph performance"
	text(gr._head, "FPS, last 40 seconds", MED, 14, C.SubText, UDim2.fromOffset(16, 11), UDim2.new(1, -32, 0, 18))
	local low = text(gr._head, "", MED, 14, C.Soft, UDim2.new(1, -136, 0, 11), UDim2.fromOffset(120, 18), RIGHT)
	local plot, bars, hist = clear("Frame", { Position = UDim2.fromOffset(16, 38), Size = UDim2.new(1, -32, 1, -52) }, gr._head), {}, {}
	for i = 1, 40 do
		bars[i], hist[i] = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale((i - 1) / 40, 1), Size = UDim2.new(1 / 40, -2, 0, 2), BackgroundColor3 = WHITE }, plot), 0
		corner(bars[i], 2)
		win:_accent(function() bars[i].BackgroundColor3 = C.Well:Lerp(win.Accent, 0.25 + i / 40 * 0.75) end)
	end
	local exe = "Unknown"
	pcall(function() exe = tostring((identifyexecutor or getexecutorname)()) end)
	a:CreateInfo({ Name = "Executor", Icon = "terminal", Value = exe })
	local people = a:CreateInfo({ Name = "Players here", Icon = "users", Value = "-" })
	win.quick = t:CreateSection({ Name = "Quick access", Side = "Right" })
	win.quickHint = win.quick:CreateLabel(touch and "Hold any option to pin it here." or "Right click any option to pin it here.")
	win.flags.NX_Pins = {
		Get = function()
			local out = {}
			for _, h in ipairs(win.pins) do if h._flag then out[#out + 1] = h._flag end end
			return out
		end,
		Set = function(_, saved)
			for _, f in ipairs(type(saved) == "table" and saved or {}) do
				local h = win.flags[f]
				if h and h._opts and not h._twin then win:Pin(h, true) end
			end
		end,
	}
	local b = t:CreateSection({ Name = "Running now", Side = "Right" })
	local list = b:CreateLabel("Nothing is running.")
	b:CreateButton({ Name = "Turn everything off", Icon = "shield", Danger = true, Callback = function() for _, h in ipairs(win.toggles) do h:Set(false) end end })
	table.insert(self.ticks, function(f, p)
		table.remove(hist, 1)
		hist[40] = tonumber(f) or 0
		if win.current ~= t or not win.shown then return end
		local top, worst = 30, nil
		for _, v in ipairs(hist) do
			top = math.max(top, v)
			if v > 0 then worst = math.min(worst or v, v) end
		end
		for i, v in ipairs(hist) do tw(bars[i], 0.4, { Size = UDim2.new(1 / 40, -2, math.max(v / top, 0.04), 0) }) end
		low.Text = "Lowest " .. tostring(worst or "-")
		local s = math.floor(os.clock() - began)
		tile[1].Text = string.format("%d:%02d:%02d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60)
		tile[2].Text, tile[3].Text, tile[4].Text = tostring(f), tostring(p), tostring(win.running or 0)
		people:Set(#Players:GetPlayers() .. " of " .. tostring(Players.MaxPlayers))
		local names = {}
		for _, h in ipairs(win.toggles) do if h:Get() then names[#names + 1] = h._name end end
		list:SetText(#names == 0 and "Nothing is running." or table.concat(names, "\n"))
	end)
	return t
end

function Window:Rejoin()
	local q, code = queue_on_teleport or queueonteleport, self.opts.Loadstring
	if q and code and not self.queued then
		self.queued = true
		pcall(q, "if not game:IsLoaded() then game.Loaded:Wait() end if game.GameId == " .. game.GameId .. " then task.wait(4) " .. code .. " end")
	end
	pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId, LP) end)
end

function Window:CreateSettingsTab()
	if self:_tab("Settings") then return self:_tab("Settings") end
	local win = self
	local t = self:CreateTab({ Name = "Settings", Icon = "settings" })
	local a = t:CreateSection({ Name = "Safety", Side = "Left" })
	a:CreateToggle({ Name = "Anti AFK", Desc = "Stops the 20 minute idle kick", Default = true, Flag = "NX_AntiAFK", Callback = function(on, active)
		if not on then return end
		local VU = game:GetService("VirtualUser")
		local c = LP.Idled:Connect(function() VU:CaptureController() VU:ClickButton2(Vector2.new()) end)
		while active() do task.wait(1) end
		c:Disconnect()
	end })
	a:CreateToggle({ Name = "Auto Rejoin", Desc = "Joins again after a kick", Default = true, Flag = "NX_AutoRejoin", Callback = function(_, active)
		while active() do
			local g = CoreGui:FindFirstChild("RobloxPromptGui")
			local p = g and g:FindFirstChild("promptOverlay")
			if p and p:FindFirstChild("ErrorPrompt") then
				task.wait(3)
				if active() then win:Rejoin() end
				task.wait(12)
			end
			task.wait(1)
		end
	end })
	a:CreateToggle({ Name = "AFK screen saver", Desc = "Stops drawing the game world", Icon = "eye", Flag = "NX_NoRender", Callback = function(on) RunService:Set3dRenderingEnabled(not on) end })
	a:CreateButton({ Name = "Rejoin now", Icon = "globe", Callback = function() win:Rejoin() end })
	local b = t:CreateSection({ Name = "Menu", Side = "Right" })
	b:CreateSlider({ Name = "Menu size", Min = 70, Max = 130, Step = 5, Default = 100, Suffix = "%", Flag = "NX_Scale", Callback = function(v) win:SetScale(v / 100) end })
	if not win.Touch then b:CreateKeybind({ Name = "Menu key", Default = win.key, Flag = "NX_Key", Changed = function(k) win.key = k or Enum.KeyCode.RightShift end }) end
	b:CreateToggle({ Name = "Animations", Default = true, Flag = "NX_Fx", Callback = function(v) fxOn = v if v and win.shown then win.spin:Play() else win.spin:Pause() end end })
	table.remove(win.toggles) -- a menu option, not a running feature
	b:CreateToggle({ Name = "Status bar", Desc = "FPS, ping and time on top", Icon = "gauge", Flag = "NX_Hud", Callback = function(v) win:SetHud(v) end })
	table.remove(win.toggles)
	local f = t:CreateSection({ Name = "Profiles", Side = "Left" })
	local slot = f:CreateDropdown({ Name = "Profile", Icon = "layers", Options = { "Profile 1", "Profile 2", "Profile 3" }, Default = "Profile 1", Callback = function() end })
	f:CreateButton({ Name = "Save to this profile", Icon = "list", Callback = function()
		local ok, e = win:SaveConfig(slot:Get())
		UI:Notify({ Title = ok and "Profile saved" or "Could not save", Content = ok and slot:Get() .. " keeps every option as it is now." or tostring(e) })
	end })
	f:CreateButton({ Name = "Load this profile", Icon = "rocket", Callback = function()
		local ok = win:LoadConfig(slot:Get())
		UI:Notify({ Title = ok and "Profile loaded" or "Empty profile", Content = ok and slot:Get() .. " is on." or "Save something to " .. slot:Get() .. " first." })
	end })
	b:CreateButton({ Name = "Unload hub", Icon = "bomb", Danger = true, Callback = function() win:Destroy() end })
	return t
end

function Window:CreateInfoTab(o)
	if self:_tab("Info") then return self:_tab("Info") end
	o = o or {}
	local t = self:CreateTab({ Name = "Info", Icon = "info", Desc = "Community, rules and script details" })
	local a = t:CreateSection({ Name = "Community", Side = "Left" })
	for _, x in ipairs({ { "Discord", o.Discord or "dc.gg/nexsushub", "users" }, { "Website", o.Website or "nexsushub-scripts.vercel.app", "globe" } }) do
		a:CreateButton({ Name = x[1], Desc = x[2], Icon = x[3], Callback = function()
			local ok = pcall(function() setclipboard("https://" .. x[2]) end)
			UI:Notify({ Title = ok and "Link copied" or x[1], Content = x[2] })
		end })
	end
	if o.Changelog and #o.Changelog > 0 then
		local c = t:CreateSection({ Name = "What is new", Side = "Left" })
		for _, x in ipairs(o.Changelog) do
			if type(x) == "table" then c:CreateParagraph({ Title = tostring(x[1]), Content = tostring(x[2]) }) else c:CreateLabel(tostring(x)) end
		end
	end
	local r = t:CreateSection({ Name = "Rules", Side = "Right" })
	for n, x in ipairs(o.Rules or { "Use at your own risk: scripts can get an account banned.", "Do not share your key.", "Do not resell or re-upload the script." }) do r:CreateLabel(n .. ".  " .. tostring(x)) end
	return t
end
function Window:CreateThemesTab()
	if self:_tab("Themes") then return self:_tab("Themes") end
	local win, touch = self, self.Touch
	local t = self:CreateTab({ Name = "Themes", Icon = "palette", Desc = "Pick a look, or mix your own" })
	local h = touch and 82 or 112
	t:_top(h * 2 + 12 + 20)
	for n, x in ipairs(PRESETS) do
		local col, row = (n - 1) % 4, math.floor((n - 1) / 4)
		local back, acc = x[2], ACCENTS[x[3]]
		local function part(color, x0, y0, w, hh, r, parent)
			local f = new("Frame", { Name = "Swatch", BackgroundColor3 = color, Position = UDim2.new(0, x0, 0, y0), Size = UDim2.new(0, w, 0, hh) }, parent)
			if r then corner(f, r) end
			return f
		end
		local b = new("TextButton", { Name = "Swatch", AutoButtonColor = false, Text = "", BackgroundColor3 = tint(back, "Background"), Position = UDim2.new(col / 4, col * 4, 0, row * (h + 12)), Size = UDim2.new(0.25, -12, 0, h) }, t.cols)
		corner(b, 14)
		-- a small drawing of the menu in these colours
		local mh = h - 34
		local s = part(tint(back, "Active"), 9, 9, 28, mh, 6, b)
		part(acc, 6, 7, 16, 4, 2, s)
		for i = 1, 3 do part(tint(back, "Well"), 6, 8 + i * 9, i == 2 and 12 or 16, 3, 1, s) end
		local m = part(tint(back, "Card"), 43, 9, 0, mh, 6, b)
		m.Size = UDim2.new(1, -52, 0, mh)
		for i = 0, touch and 1 or 2 do
			part(tint(back, "Well"), 9, 10 + i * 19, 38, 5, 2, m)
			local sw_ = part(i == 1 and tint(back, "Well") or acc, 0, 7 + i * 19, 20, 11, 5, m)
			sw_.Position = UDim2.new(1, -28, 0, 7 + i * 19)
			part(i == 1 and C.Soft or INK, i == 1 and 2 or 11, 2, 7, 7, 3, sw_)
		end
		local cap = text(b, x[1], BOLD, touch and 13 or 15, C.Text, UDim2.new(0, 11, 1, -23), UDim2.new(1, -20, 0, 18))
		local st = new("UIStroke", { Name = "Swatch", ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = C.Line, Thickness = 1 }, b)
		win:_accent(function()
			local on = win.backName == back and win.accentName == x[3] and not (win.flow and win.flow:Get())
			st.Color, st.Thickness = on and acc or tint(back, "Well"), on and 2 or 1
			cap.TextColor3 = on and acc or C.Soft
		end)
		local pop = new("UIScale", { Scale = 1 }, b)
		b.MouseEnter:Connect(function() tw(pop, 0.2, { Scale = 1.03 }, BACK) end)
		b.MouseLeave:Connect(function() tw(pop, 0.2, { Scale = 1 }) end)
		b.Activated:Connect(function() win:SetTheme(x[1]) win:_themeRows() end)
	end
	local a = t:CreateSection({ Name = "Accent", Side = "Left" })
	local acc = a:CreateDropdown({ Name = "Accent", Icon = "palette", Options = ACCENT_NAMES, Default = ACCENTS[win.accentName] and win.accentName or nil, Callback = function(v) win:SetAccent(v) win:_themeRows() end })
	self.flow = a:CreateToggle({ Name = "Flow colours", Desc = "The accent changes slowly", Icon = "wind", Flag = "NX_Flow", Callback = function(on, active)
		if not on then win:SetAccent(win.baseAccent) return end
		while active() do
			raise()
			if win.shown then win:_flowStep() end
			task.wait(0.15)
		end
	end })
	table.remove(win.toggles)
	local own = a:CreateColorPicker({ Name = "Own colour", Icon = "sun", Default = win.Accent, Callback = function(c) win:SetAccent(c) win:_themeRows() end })
	local b = t:CreateSection({ Name = "Background", Side = "Right" })
	local bg = b:CreateDropdown({ Name = "Background", Icon = "moon", Options = BACK_NAMES, Default = win.backName, Callback = function(v) win:SetBackground(v) win:_themeRows() end })
	b:CreateButton({ Name = "Surprise me", Icon = "star", Callback = function()
		win:SetTheme({ Background = BACK_NAMES[math.random(#BACK_NAMES)], Accent = ACCENT_NAMES[math.random(#ACCENT_NAMES)] })
		win:_themeRows()
	end })
	function win:_themeRows()
		acc:Set(ACCENTS[self.accentName] and self.accentName or nil, true)
		own:Set(self.Accent, true)
		bg:Set(self.backName, true)
	end
	self.flags.NX_Theme = {
		Get = function() return win.backName .. "|" .. (ACCENTS[win.accentName] and win.accentName or toHex(win.Accent)) end,
		Set = function(_, v)
			local back, name = tostring(v):match("^(%w+)|(%w+)$")
			if not back then return end
			win:SetTheme({ Background = back, Accent = ACCENTS[name] and name or fromHex(name) })
			win:_themeRows()
		end,
	}
	return t
end
function Window:_finish() self:CreateSettingsTab() self:CreateThemesTab() self:CreateInfoTab(self.opts) end

---------------------------------------------------------------- building the window
-- fills a frame with the accent as a gradient: { place, shade }; a shade below 0 is darker, above 0 goes to orange
local function shades(x, stops)
	local k = {}
	for i, v in ipairs(stops) do k[i] = ColorSequenceKeypoint.new(v[1], v[2] < 0 and x:Lerp(BLACK_, -v[2]) or x:Lerp(FIRE, v[2])) end
	return ColorSequence.new(k)
end
local function redFill(win, frame, rotation, stops)
	local g = new("UIGradient", { Rotation = rotation }, frame)
	win:_accent(function() g.Color = shades(win.Accent, stops) end)
	return g
end
function UI:CreateWindow(o)
	raise()
	o = o or {}
	if ENV.NexusAdminWindow then pcall(function() ENV.NexusAdminWindow:Destroy() end) end
	local folder = tostring(o.ConfigFolder or o.Title or "Hub"):gsub("[^%w%-_ ]", "_")
	local win = setmetatable({
		conns = {}, paint = {}, tabs = {}, toggles = {}, flags = {}, ticks = {}, pins = {}, opts = o, userScale = 1, shown = true, began = os.clock(), backName = "Onyx",
		title = tostring(o.Title or "Hub"), sub = o.Subtitle and tostring(o.Subtitle) or nil, key = o.ToggleKey or Enum.KeyCode.RightShift,
		onClose = o.OnClose, autoSave = o.AutoSave == true, defaults = o.DefaultTabs ~= false, folder = "NexusHub/" .. folder .. " Premium",
		Touch = UIS.TouchEnabled and not UIS.KeyboardEnabled,
	}, Window)
	win.accentName = ACCENTS[o.Accent or ""] and o.Accent or "Gold"
	win.Accent = ACCENTS[win.accentName]
	ENV.NexusAdminWindow = win
	local cam = workspace.CurrentCamera
	local vp = ENV.NexusHubPreview or (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	if ENV.NexusHubPreview then win.Touch = true end
	local touch = win.Touch
	local W, H = math.max(420, math.min(touch and 800 or 940, vp.X - (touch and 100 or 40))), math.max(270, math.min(touch and 440 or 590, vp.Y - (touch and 20 or 70)))
	local SIDE, HERO = touch and 62 or 212, touch and 98 or 162
	win.pad = touch and 14 or 24
	win.narrow = W - SIDE < 620
	win.gui = screen("NexusHubPremium", 10000)

	local root = new("Frame", { Name = "Window", Active = true, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), BackgroundColor3 = WHITE }, win.gui)
	win.root = root
	corner(root, 18)
	local glow = new("UIGradient", { Rotation = 90 }, root)
	win:_accent(function() glow.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.Background), ColorSequenceKeypoint.new(0.42, C.Background), ColorSequenceKeypoint.new(1, C.Background:Lerp(win.Accent, 0.24)) }) end)
	local edge = new("UIStroke", { Color = WHITE, Thickness = 1.5 }, root)
	local light = new("UIGradient", {}, edge)
	win:_accent(function() light.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, win.Accent), ColorSequenceKeypoint.new(0.42, C.Well), ColorSequenceKeypoint.new(1, C.Well) }) end)
	win.spin = TweenService:Create(light, TweenInfo.new(7, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 })
	win.scale = new("UIScale", { Scale = 1 }, root)
	currentScale = function() return win.scale.Scale end
	local light_ = aurora(root, 18, 0, UDim2.fromOffset(SIDE, HERO), UDim2.new(1, -SIDE, 1, -HERO), 0.1, 90)
	win:_accent(function() light_(win.Accent) end)
	-- quiet shadow
	for i = 1, 5 do
		local s = clear("Frame", { ZIndex = -1, Size = UDim2.fromScale(1, 1) }, root)
		corner(s, 18)
		new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = i * 5, Transparency = 0.86 + i * 0.015 }, s)
	end

	-- hero: the game's own picture, fading into the window
	local hero = clear("Frame", { Active = true, Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.new(1, -SIDE, 0, HERO) }, root)
	local art = clear("ImageLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, math.min(580, (W - SIDE) * 0.8), 1, 0), ScaleType = Enum.ScaleType.Crop, Image = o.Picture or ("rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=512&h=512") }, hero)
	corner(art, 18)
	win.art = art
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.92), NumberSequenceKeypoint.new(0.7, 0.35), NumberSequenceKeypoint.new(1, 0.15) }) }, art)
	-- admin: a red gradient with a shield instead of the game picture
	art.Visible = false
	local red = new("Frame", { Name = "Swatch", BackgroundColor3 = WHITE, Position = UDim2.fromOffset(-20, 0), Size = UDim2.new(1, 20, 1, 0) }, hero)
	corner(red, 18)
	redFill(win, red, 8, { { 0, -0.42 }, { 0.5, -0.05 }, { 1, 0.6 } })
	local mark_ = icon(hero, iconId("shield"), touch and 66 or 116, WHITE, UDim2.new(1, touch and -150 or -196, 0.5, touch and -6 or -4))
	mark_.ImageTransparency, mark_.Rotation = 0.72, -12
	local fade = new("Frame", { BackgroundColor3 = C.Background, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0.7, 1) }, hero)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }, fade)
	win.titleY = touch and 38 or 62
	win.heroTitle = text(hero, win.title, HEAVY, touch and 24 or 34, C.Text, UDim2.fromOffset(win.pad + 2, touch and 38 or 62), UDim2.new(0.75, 0, 0, touch and 28 or 40))
	win.heroSub = text(hero, "", MED, touch and 14 or 16, C.Soft, UDim2.fromOffset(win.pad + 2, touch and 66 or 103), UDim2.new(0.75, 0, 0, 20))
	local from, at
	win:_drag(hero, function(p) tw(root, 0.1, { Position = UDim2.new(at.X.Scale, at.X.Offset + p.X - from.X, at.Y.Scale, at.Y.Offset + p.Y - from.Y) }) end, function(p) from, at = p, root.Position end)

	local top = touch and 8 or 18
	local sbox = new("Frame", { BackgroundColor3 = C.Active, BackgroundTransparency = 0.2, Position = UDim2.fromOffset(win.pad, top), Size = UDim2.fromOffset(touch and 150 or 214, touch and 26 or 34) }, hero)
	corner(sbox, 10)
	icon(sbox, iconId("search"), 14, C.SubText, UDim2.new(0, 19, 0.5, 0))
	local search = clear("TextBox", { Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -44, 1, 0), Text = "", PlaceholderText = "Search", PlaceholderColor3 = C.SubText, TextColor3 = C.Text, ClearTextOnFocus = false, ClipsDescendants = true, Font = MED, TextSize = 15, TextXAlignment = LEFT }, sbox)
	search:GetPropertyChangedSignal("Text"):Connect(function() win:_search(search.Text) end)
	if not touch then
		local k = new("TextButton", { AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = C.Well, Position = UDim2.new(1, -7, 0.5, 0), Size = UDim2.fromOffset(46, 21), Text = "Ctrl K", Font = BOLD, TextSize = 12, TextColor3 = C.Soft }, sbox)
		corner(k, 6)
		k.Activated:Connect(function() win:Palette() end)
	else
		local k = clear("TextButton", { ZIndex = 3, AutoButtonColor = false, Text = "", Size = UDim2.fromScale(1, 1) }, sbox)
		k.Activated:Connect(function() win:Palette() end)
	end
	local function topButton(x, glyph, over, fn)
		local b = new("TextButton", { AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, x, 0, top), Size = UDim2.fromOffset(34, touch and 28 or 34), BackgroundColor3 = C.Background, BackgroundTransparency = 0.35, Text = glyph, Font = MED, TextSize = 20, TextColor3 = WHITE }, hero)
		corner(b, 10)
		b.MouseEnter:Connect(function() tw(b, 0.12, { BackgroundTransparency = 0, BackgroundColor3 = over }) end)
		b.MouseLeave:Connect(function() tw(b, 0.2, { BackgroundTransparency = 0.35, BackgroundColor3 = C.Background }) end)
		b.Activated:Connect(fn)
	end
	topButton(-16, "×", BAD, function() win:Destroy() end)
	topButton(-58, "–", C.Well, function() win:Toggle(false) end)

	-- side panel
	local side = new("Frame", { BackgroundColor3 = C.Side, Size = UDim2.new(0, SIDE, 1, 0) }, root)
	corner(side, 18)
	new("Frame", { BackgroundColor3 = C.Side, Position = UDim2.new(1, -18, 0, 0), Size = UDim2.new(0, 18, 1, 0) }, side)
	local redSide = new("Frame", { Name = "Swatch", BackgroundColor3 = WHITE, Size = UDim2.fromScale(1, 1) }, side)
	corner(redSide, 18)
	redFill(win, redSide, 78, { { 0, 0.3 }, { 0.3, -0.22 }, { 0.7, -0.66 }, { 1, -0.84 } })
	local seam = new("Frame", { Name = "Swatch", BackgroundColor3 = WHITE, Position = UDim2.new(1, -18, 0, 0), Size = UDim2.new(0, 18, 1, 0) }, side)
	redFill(win, seam, 90, { { 0, 0.1 }, { 0.3, -0.3 }, { 0.7, -0.68 }, { 1, -0.84 } })
	emblem(side, touch and 32 or 34, touch and UDim2.new(0.5, 0, 0, 27) or UDim2.fromOffset(36, 38))
	if not touch then
		text(side, "NEXUSHUB", HEAVY, 19, C.Text, UDim2.fromOffset(62, 17), UDim2.new(1, -70, 0, 24))
		text(side, "Admin panel", BOLD, 14, rgb(255, 214, 200), UDim2.fromOffset(62, 39), UDim2.new(1, -70, 0, 18))
	end
	local CARD = touch and 0 or 104
	win.nav = clear("ScrollingFrame", { Position = UDim2.fromOffset(touch and 9 or 12, touch and 54 or 78), Size = UDim2.new(1, touch and -18 or -24, 1, touch and -62 or -(78 + CARD + 22)), CanvasSize = UDim2.new(), ScrollBarThickness = 0 }, side)
	win.glide = new("Frame", { Name = "Swatch", ZIndex = 0, BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, Size = UDim2.new(1, 0, 0, touch and 42 or 40) }, win.nav)
	corner(win.glide, 10)
	local mark = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(3, 18) }, win.glide)
	round(mark)
	mark.BackgroundColor3 = WHITE

	-- member card; phones keep only the key time, in a small label
	local member = new("Frame", { Visible = not touch, BackgroundColor3 = WHITE, ClipsDescendants = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), Size = UDim2.new(1, -24, 0, 104) }, side)
	corner(member, 14)
	local metal = new("UIGradient", { Rotation = 28 }, member)
	win:_accent(function()
		local x = win.Accent
		metal.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, x:Lerp(FIRE, 0.75)), ColorSequenceKeypoint.new(0.4, x:Lerp(BLACK_, 0.12)), ColorSequenceKeypoint.new(0.72, x:Lerp(BLACK_, 0.52)), ColorSequenceKeypoint.new(1, x:Lerp(BLACK_, 0.2)) })
	end)
	local face = new("ImageLabel", { BackgroundColor3 = INK, BackgroundTransparency = 0.75, Position = UDim2.fromOffset(13, 13), Size = UDim2.fromOffset(38, 38), Image = "rbxthumb://type=AvatarHeadShot&id=" .. LP.UserId .. "&w=150&h=150" }, member)
	round(face)
	text(member, LP.DisplayName, BOLD, 16, INK, UDim2.fromOffset(61, 14), UDim2.new(1, -70, 0, 19))
	text(member, o.Member or "Premium member", MED, 14, INK, UDim2.fromOffset(61, 32), UDim2.new(1, -70, 0, 18))
	text(member, o.KeyLabel or "Key", BOLD, 14, INK, UDim2.new(0, 14, 1, -34), UDim2.fromOffset(60, 20))
	win.keyText = text(member, "", BOLD, 14, INK, UDim2.new(1, -124, 1, -34), UDim2.fromOffset(110, 20), RIGHT)
	win:SetKeyExpiry(o.KeyExpires or ENV.NexusAdminExpires)
	-- a slow glint every few seconds
	local shineBox = clear("CanvasGroup", { Size = UDim2.fromScale(1, 1) }, member)
	corner(shineBox, 14)
	local glint = new("Frame", { BackgroundColor3 = WHITE, Position = UDim2.fromScale(-0.5, 0), Size = UDim2.new(0, 60, 1, 0) }, shineBox)
	new("UIGradient", { Rotation = 14, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.68), NumberSequenceKeypoint.new(1, 1) }) }, glint)

	if not touch then
		local last = 0
		win:_on(UIS.InputChanged, function(i)
			if i.UserInputType ~= Enum.UserInputType.MouseMovement or not fxOn or not win.shown or os.clock() - last < 0.05 then return end
			last = os.clock()
			local x, y = i.Position.X / vp.X - 0.5, i.Position.Y / vp.Y - 0.5
			tw(art, 0.9, { Size = UDim2.new(0, math.min(580, (W - SIDE) * 0.8) + 24 + x * 40, 1, 0) })
			tw(metal, 0.7, { Offset = Vector2.new(x * 0.6, 0), Rotation = 28 + y * 30 })
		end)
	end
	win.pages = clear("Frame", { ClipsDescendants = true, Position = UDim2.fromOffset(SIDE, HERO), Size = UDim2.new(1, -SIDE - 4, 1, -HERO - 6) }, root)

	-- round button that brings the menu back
	local bubble = new("TextButton", { Visible = false, AutoButtonColor = false, Text = "", BackgroundColor3 = C.Side, Position = UDim2.new(0, 20, 0.3, 0), Size = UDim2.fromOffset(50, 50) }, win.gui)
	round(bubble)
	local ring = new("UIStroke", { Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, bubble)
	win:_accent(function() ring.Color = win.Accent end)
	emblem(bubble, 34, UDim2.fromScale(0.5, 0.5))
	win.bubble = bubble
	win.bubbleCount = new("TextLabel", { Visible = false, ZIndex = 3, AnchorPoint = MID, Position = UDim2.new(1, -6, 0, 7), Size = UDim2.fromOffset(20, 20), Text = "0", Font = BOLD, TextSize = 13, TextColor3 = INK }, bubble)
	round(win.bubbleCount)
	win:_accent(function() win.bubbleCount.BackgroundColor3 = win.Accent end)
	local bf, ba, moved = nil, nil, false
	win:_drag(bubble, function(p)
		local dx, dy = p.X - bf.X, p.Y - bf.Y
		if math.abs(dx) + math.abs(dy) > 8 then moved = true end
		if moved then bubble.Position = UDim2.new(ba.X.Scale, ba.X.Offset + dx, ba.Y.Scale, ba.Y.Offset + dy) end
	end, function(p) bf, ba, moved = p, bubble.Position, false end)
	bubble.Activated:Connect(function() if not moved then win:Toggle(true) end end)

	-- drag the bottom right corner to change the size
	function win:SetSize(w, h)
		local s = self.scale.Scale
		w, h = math.floor(math.max(620, math.min(w, vp.X / s - 20))), math.floor(math.max(400, math.min(h, vp.Y / s - 20)))
		root.Size = UDim2.fromOffset(w, h)
		local narrow = w - SIDE < 620
		if narrow ~= self.narrow then
			self.narrow = narrow
			for _, t in ipairs(self.tabs) do t:_layout() t.canvas() end
		end
		return w, h
	end
	if not touch then
		local grip = clear("TextButton", { ZIndex = 8, AutoButtonColor = false, Text = "", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(26, 26) }, root)
		local lines = {}
		for i, len in ipairs({ 15, 8 }) do
			lines[i] = new("Frame", { AnchorPoint = MID, BackgroundColor3 = C.SubText, BackgroundTransparency = 0.35, Position = UDim2.new(1, -7 - (2 - i) * 3, 1, -7 - (2 - i) * 3), Rotation = -45, Size = UDim2.fromOffset(len, 2) }, grip)
			round(lines[i])
		end
		grip.MouseEnter:Connect(function() for _, l in ipairs(lines) do tw(l, 0.15, { BackgroundColor3 = win.Accent, BackgroundTransparency = 0 }) end end)
		grip.MouseLeave:Connect(function() for _, l in ipairs(lines) do tw(l, 0.25, { BackgroundColor3 = C.SubText, BackgroundTransparency = 0.35 }) end end)
		local p0, s0, r0
		win:_drag(grip, function(p)
			local s = win.scale.Scale
			local w, h = win:SetSize(s0.X.Offset + (p.X - p0.X) / s, s0.Y.Offset + (p.Y - p0.Y) / s)
			-- the window is anchored in the middle: move it so the top left corner stays in place
			root.Position = UDim2.new(r0.X.Scale, r0.X.Offset + (w - s0.X.Offset) * s / 2, r0.Y.Scale, r0.Y.Offset + (h - s0.Y.Offset) * s / 2)
			win:_changed()
		end, function(p) p0, s0, r0 = p, root.Size, root.Position end)
		win.flags.NX_Size = {
			Get = function() return root.Size.X.Offset .. "x" .. root.Size.Y.Offset end,
			Set = function(_, v)
				local w, h = tostring(v):match("^(%d+)x(%d+)$")
				if w then win:SetSize(tonumber(w), tonumber(h)) end
			end,
		}
	end
	win:_accent(function() if win.hud then win.hud.edge.Color = win.Accent end end)
	win:_accent(function() if win.current then win.current.icon.ImageColor3 = WHITE end end)
	win:_on(UIS.InputBegan, function(i)
		if win.pal then
			if i.KeyCode == Enum.KeyCode.Escape then win.pal.close() elseif i.KeyCode == Enum.KeyCode.Down then win.pal.move(1) elseif i.KeyCode == Enum.KeyCode.Up then win.pal.move(-1) end
		end
		if i.KeyCode == Enum.KeyCode.K and not win.binding and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then win:Palette() end
	end)
	win:_on(UIS.InputBegan, function(i) if i.KeyCode == win.key and not win.binding and not UIS:GetFocusedTextBox() then win:Toggle() end end)
	local frames, since, beat = 0, os.clock(), 0
	win:_on(RunService.RenderStepped, function()
		frames = frames + 1
		local dt = os.clock() - since
		if dt < 1 then return end
		local fps, ping = math.floor(frames / dt + 0.5), "-"
		pcall(function() ping = math.floor(LP:GetNetworkPing() * 1000 + 0.5) .. " ms" end)
		frames, since, beat = 0, os.clock(), beat + 1
		win:_keyTick()
		for _, f in ipairs(win.ticks) do pcall(f, fps, ping) end
		if win.hud then
			local s, c = math.floor(os.clock() - win.began), win.hud.cells
			c[1].Text, c[2].Text, c[3].Text = tostring(fps), ping, tostring(win.running or 0)
			c[4].Text = string.format("%d:%02d:%02d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60)
		end
		if fxOn and win.shown and beat % 6 == 0 then
			glint.Position = UDim2.fromScale(-0.5, 0)
			TweenService:Create(glint, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Position = UDim2.fromScale(1.3, 0) }):Play()
		end
	end)
	if win.defaults then win:CreateHomeTab() end
	if o.Intro ~= false and fxOn then
		local cover = new("CanvasGroup", { ZIndex = 20, BackgroundColor3 = C.Background, Size = UDim2.fromScale(1, 1) }, root)
		corner(cover, 18)
		local em = emblem(cover, 92, UDim2.new(0.5, 0, 0.5, -26))
		em.Rotation = -120
		local es = new("UIScale", { Scale = 0.3 }, em)
		tw(es, 0.55, { Scale = 1 }, BACK)
		tw(em, 0.55, { Rotation = 0 }, BACK)
		local nm = clear("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 44), Size = UDim2.fromOffset(320, 30), Text = o.Label or "PREMIUM", Font = HEAVY, TextSize = 24, TextColor3 = win.Accent, TextTransparency = 1 }, cover)
		TweenService:Create(nm, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false, 0.25), { TextTransparency = 0, Position = UDim2.new(0.5, 0, 0.5, 34) }):Play()
		local ln = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = win.Accent, Position = UDim2.new(0.5, 0, 0.5, 72), Size = UDim2.fromOffset(0, 2) }, cover)
		tw(ln, 0.7, { Size = UDim2.fromOffset(150, 2) })
		task.delay(0.85, function()
			raise()
			tw(cover, 0.3, { GroupTransparency = 1 })
			tw(es, 0.3, { Scale = 1.5 })
			task.wait(0.32)
			cover:Destroy()
		end)
	end
	win.backName = nil
	win:SetBackground("Onyx")
	if o.Theme then win:SetTheme(o.Theme) end
	win:Toggle(true)
	return win
end

---------------------------------------------------------------- gold card, used by the key window
local function metalCard(parent, win, size, pos)
	local card = new("Frame", { AnchorPoint = MID, BackgroundColor3 = WHITE, ClipsDescendants = true, Position = pos, Size = size }, parent)
	corner(card, 18)
	new("UIStroke", { Color = WHITE, Transparency = 0.6 }, card)
	local g = new("UIGradient", { Rotation = 32 }, card)
	local x = win.Accent
	g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, x:Lerp(FIRE, 0.75)), ColorSequenceKeypoint.new(0.4, x:Lerp(BLACK_, 0.12)), ColorSequenceKeypoint.new(0.72, x:Lerp(BLACK_, 0.52)), ColorSequenceKeypoint.new(1, x:Lerp(BLACK_, 0.2)) })
	local box = clear("CanvasGroup", { ZIndex = 4, Size = UDim2.fromScale(1, 1) }, card)
	corner(box, 18)
	local glint = new("Frame", { BackgroundColor3 = WHITE, Position = UDim2.fromScale(-0.5, 0), Size = UDim2.fromScale(0.34, 1) }, box)
	new("UIGradient", { Rotation = 14, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1) }) }, glint)
	local function shine(t)
		if not fxOn then return end
		glint.Position = UDim2.fromScale(-0.5, 0)
		TweenService:Create(glint, TweenInfo.new(t or 0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Position = UDim2.fromScale(1.2, 0) }):Play()
	end
	return card, g, shine
end

-- the frame shared by the key and update windows: game picture on the left, content on the right
local function shell(slot, o)
	raise()
	if ENV[slot] then pcall(function() ENV[slot]:Close(true) end) end
	local cam = workspace.CurrentCamera
	local vp = ENV.NexusHubPreview or (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	local hub = ENV.NexusAdminWindow
	local accent = type(hub) == "table" and hub.Accent or ACCENTS[o.Accent or ""] or ACCENTS.Gold
	local w = { conns = {}, Accent = accent, W = math.min(780, vp.X - 32), H = math.min(430, vp.Y - 20) }
	w.small = w.H < 390
	w.left = math.floor(w.W * 0.48)
	ENV[slot] = w
	w.gui = screen("NexusPremium" .. slot, 10003)
	local dim = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, w.gui)
	tw(dim, 0.4, { BackgroundTransparency = 0.5 })
	local root = new("Frame", { Active = true, ClipsDescendants = true, AnchorPoint = MID, Position = UDim2.new(0.5, 0, 0.5, 26), Size = UDim2.fromOffset(w.W, w.H), BackgroundColor3 = C.Background }, w.gui)
	corner(root, 20)
	w.root = root
	local scale = new("UIScale", { Scale = 0.92 }, root)
	local before = currentScale
	local mine = function() return scale.Scale end
	currentScale = mine
	tw(scale, 0.4, { Scale = 1 }, BACK)
	tw(root, 0.4, { Position = UDim2.fromScale(0.5, 0.5) })
	local edge = new("UIStroke", { Color = WHITE, Thickness = 1.5 }, root)
	local light = new("UIGradient", {}, edge)
	light.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, accent), ColorSequenceKeypoint.new(0.5, C.Line), ColorSequenceKeypoint.new(1, C.Line) })
	local spin = TweenService:Create(light, TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 })
	if fxOn then spin:Play() end

	local frame = clear("CanvasGroup", { Size = UDim2.new(0, w.left + 90, 1, 0) }, root)
	corner(frame, 20)
	local art = clear("ImageLabel", { Position = UDim2.fromOffset(-14, -14), Size = UDim2.new(1, 28, 1, 28), ScaleType = Enum.ScaleType.Crop, ImageTransparency = 1, Image = o.Picture or ("rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=512&h=512") }, frame)
	tw(art, 0.7, { ImageTransparency = 0 })
	local zoom = new("UIScale", { Scale = 1 }, art)
	if fxOn then TweenService:Create(zoom, TweenInfo.new(14, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.14 }):Play() end
	if o.Admin then
		art.Visible = false
		frame.BackgroundTransparency, frame.BackgroundColor3 = 0, WHITE
		new("UIGradient", { Rotation = 35, Color = shades(accent, { { 0, 0.55 }, { 0.45, -0.15 }, { 1, -0.7 } }) }, frame)
		local m = icon(frame, iconId("shield"), 330, WHITE, UDim2.fromScale(0.42, 0.52))
		m.ImageTransparency, m.Rotation = 0.88, -12
	end
	local shade = new("Frame", { BackgroundColor3 = C.Background, BackgroundTransparency = o.Admin and 1 or 0.38, Size = UDim2.new(0, w.left + 90, 1, 0) }, root)
	corner(shade, 20)
	local side = new("Frame", { BackgroundColor3 = C.Background, Position = UDim2.new(0, w.left - 150, 0, 0), Size = UDim2.new(1, 150 - w.left, 1, 0) }, root)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(math.min(0.6, 170 / (w.W - w.left + 150)), 0), NumberSequenceKeypoint.new(1, 0) }) }, side)
	corner(side, 20)
	aurora(root, 20, 2, UDim2.new(0, w.left + 40, 0, 0), UDim2.new(1, -w.left - 40, 1, 0), 0.09, 0)(accent)
	w.body = clear("Frame", { ZIndex = 3, Position = UDim2.fromOffset(w.left + 24, 0), Size = UDim2.new(1, -w.left - 48, 1, 0) }, root)

	-- picture moves a little against the mouse
	table.insert(w.conns, UIS.InputChanged:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseMovement and fxOn then
			local x, y = i.Position.X / vp.X - 0.5, i.Position.Y / vp.Y - 0.5
			tw(art, 0.8, { Position = UDim2.fromOffset(-14 - x * 24, -14 - y * 24) })
			if w.move then w.move(x, y) end
		end
	end))
	local held, from, at
	root.InputBegan:Connect(function(i) if isPress(i) then held, from, at = i, i.Position, root.Position end end)
	table.insert(w.conns, UIS.InputChanged:Connect(function(i)
		if held and (i == held or i.UserInputType == Enum.UserInputType.MouseMovement) then
			tw(root, 0.1, { Position = UDim2.new(at.X.Scale, at.X.Offset + i.Position.X - from.X, at.Y.Scale, at.Y.Offset + i.Position.Y - from.Y) })
		end
	end))
	table.insert(w.conns, UIS.InputEnded:Connect(function(i) if isPress(i) then held = nil end end))

	function w:Close(now)
		if self.dead then return end
		raise()
		self.dead = true
		for _, c in ipairs(self.conns) do c:Disconnect() end
		spin:Cancel()
		if currentScale == mine then currentScale = before end
		if ENV[slot] == self then ENV[slot] = nil end
		if now then return self.gui:Destroy() end
		tw(dim, 0.2, { BackgroundTransparency = 1 })
		tw(scale, 0.2, { Scale = 0.9 })
		task.delay(0.2, function() self.gui:Destroy() end)
		fire(o.OnClose)
	end
	if not o.Required then
		local x = clear("TextButton", { ZIndex = 5, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(34, 34), Text = "×", Font = MED, TextSize = 22, TextColor3 = C.SubText }, root)
		x.MouseEnter:Connect(function() tw(x, 0.15, { TextColor3 = WHITE }) end)
		x.MouseLeave:Connect(function() tw(x, 0.2, { TextColor3 = C.SubText }) end)
		x.Activated:Connect(function() if not w.busy then if w.later then w.later() else w:Close() end end end)
	end

	-- big button; solid ones carry the accent colour and fill up while something loads
	function w:Button(label, solid, pos, size, fn)
		local b = new("TextButton", { Name = label, AutoButtonColor = false, Text = "", BackgroundColor3 = solid and accent or C.Active, Position = pos, Size = size }, self.body)
		corner(b, 13)
		if solid then new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(214, 214, 218)) }, b) end
		local box = clear("CanvasGroup", { Size = UDim2.fromScale(1, 1) }, b)
		corner(box, 13)
		local fill = new("Frame", { BackgroundColor3 = accent, Size = UDim2.fromScale(0, 1) }, box)
		local shineBar = new("Frame", { BackgroundColor3 = WHITE, Position = UDim2.fromScale(-0.4, 0), Size = UDim2.fromScale(0.3, 1) }, box)
		new("UIGradient", { Rotation = 14, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, solid and 0.5 or 0.88), NumberSequenceKeypoint.new(1, 1) }) }, shineBar)
		local cap = clear("TextLabel", { ZIndex = 2, Size = UDim2.fromScale(1, 1), Text = label, Font = BOLD, TextSize = 16, TextColor3 = solid and INK or C.Text }, b)
		local st = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = accent, Thickness = 0, Transparency = 0.6 }, b)
		local B = { button = b }
		function B:Say(str) cap.Text = tostring(str) end
		function B:Fill(a)
			if not solid then return end
			tw(b, 0.2, { BackgroundColor3 = a and accent:Lerp(C.Background, 0.62) or accent })
			tw(fill, a and 0.3 or 0, { Size = UDim2.fromScale(a or 0, 1) })
			cap.TextColor3 = (not a or a > 0.55) and INK or WHITE
		end
		b.MouseEnter:Connect(function()
			if w.busy then return end
			tw(b, 0.15, { BackgroundColor3 = solid and accent:Lerp(WHITE, 0.18) or C.Well })
			tw(st, 0.2, { Thickness = solid and 4 or 1.5 })
			if fxOn then shineBar.Position = UDim2.fromScale(-0.4, 0) tw(shineBar, 0.7, { Position = UDim2.fromScale(1.2, 0) }) end
		end)
		b.MouseLeave:Connect(function()
			tw(st, 0.25, { Thickness = 0 })
			if not w.busy then tw(b, 0.25, { BackgroundColor3 = solid and accent or C.Active }) end
		end)
		b.MouseButton1Down:Connect(function() tw(cap, 0.08, { TextSize = 14 }) end)
		b.MouseButton1Up:Connect(function() tw(cap, 0.25, { TextSize = 16 }, BACK) end)
		b.Activated:Connect(function() if not w.busy then fn(B) end end)
		if solid then self.main = B end
		return B
	end
	function w:SetProgress(a, str)
		if self.dead then return end
		raise()
		a = math.max(0, math.min(1, tonumber(a) or 0))
		if self.main then
			self.main:Fill(a > 0 and a or nil)
			if a > 0 then self.main:Say(math.floor(a * 100 + 0.5) .. "%") end
		end
		if str and self.say then self.say(str) end
	end
	-- list on the right: a coloured tag, then the text; rows slide in one after another
	function w:List(items, top, bottom)
		local list = clear("ScrollingFrame", { Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top - bottom), CanvasSize = UDim2.new(), ScrollBarThickness = 3, ScrollBarImageColor3 = C.Well }, self.body)
		local y, full = 2, self.W - self.left - 48 - 14
		for n, c in ipairs(items) do
			local tag, str = nil, tostring(c)
			if type(c) == "table" then tag, str = tostring(c[1]), tostring(c[2]) end
			local x = tag and 82 or 20
			local h = math.max(math.ceil(TextService:GetTextSize(str, 15, REG, Vector2.new(full - x, 10000)).Y) + 2, 22)
			local row = clear("Frame", { Position = UDim2.fromOffset(22, y), Size = UDim2.new(1, -8, 0, h) }, list)
			if tag then
				local k = string.lower(tag)
				local color = (k == "fixed" and rgb(96, 214, 150)) or (k == "changed" and rgb(128, 190, 255)) or (k == "removed" and BAD) or accent
				local pill = new("TextLabel", { BackgroundColor3 = C.Card:Lerp(color, 0.16), Size = UDim2.fromOffset(70, 22), Text = tag, Font = BOLD, TextSize = 13, TextColor3 = color, TextTruncate = CUT }, row)
				corner(pill, 7)
			else
				round(new("Frame", { BackgroundColor3 = accent, Position = UDim2.fromOffset(1, 7), Size = UDim2.fromOffset(7, 7) }, row))
			end
			local t = text(row, str, REG, 15, C.Soft, UDim2.fromOffset(x, 1), UDim2.fromOffset(full - x, h))
			t.TextWrapped, t.TextTruncate, t.TextYAlignment = true, Enum.TextTruncate.None, Enum.TextYAlignment.Top
			TweenService:Create(row, TweenInfo.new(fxOn and 0.45 or 0, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false, fxOn and 0.25 + n * 0.08 or 0), { Position = UDim2.fromOffset(0, y) }):Play()
			y = y + h + 11
		end
		list.CanvasSize = UDim2.fromOffset(0, y)
		return list
	end
	return w
end

-- small button left on the right edge of the screen while a window waits
local function edgeButton(name, label, color, fn)
	raise()
	local g = screen(name, 10002)
	local b = new("TextButton", { Name = label, AutoButtonColor = false, Text = "", BackgroundColor3 = C.Card, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 220, 0.42, 0), Size = UDim2.fromOffset(178, 46) }, g)
	corner(b, 14)
	new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = color, Thickness = 1.5 }, b)
	emblem(b, 28, UDim2.new(0, 27, 0.5, 0))
	local cap = text(b, label, BOLD, 15, C.Text, UDim2.fromOffset(52, 0), UDim2.new(1, -60, 1, 0))
	tw(b, 0.45, { Position = UDim2.new(1, -16, 0.42, 0) }, BACK)
	b.MouseEnter:Connect(function() tw(b, 0.15, { BackgroundColor3 = C.Active }) end)
	b.MouseLeave:Connect(function() tw(b, 0.2, { BackgroundColor3 = C.Card }) end)
	b.Activated:Connect(function() g:Destroy() fn() end)
	return g, cap
end

---------------------------------------------------------------- premium key: it is written on the card as you type
function UI:CreateKey(o)
	o = o or {}
	local w = shell("NexusPremiumKeyWindow", o)
	local s = w.small
	local cw = math.min(330, w.left - 40)
	local ch = math.floor(cw * 0.6)
	local home = UDim2.new(0, math.floor(w.left / 2) + 4, 0.5, 0)
	local card, metal, shine = metalCard(w.root, w, UDim2.fromOffset(cw, ch), home)
	card.ZIndex = 3
	local front = clear("Frame", { Size = UDim2.fromScale(1, 1) }, card)
	local back = clear("Frame", { Visible = false, Size = UDim2.fromScale(1, 1) }, card)
	local function dark(e) if e:IsA("ImageLabel") then e.ImageColor3 = WHITE else e.TextColor3 = INK end end -- dark print on gold
	dark(emblem(back, 58, UDim2.new(0.5, 0, 0.5, -34)))
	local hello = text(back, "Welcome, " .. LP.DisplayName, HEAVY, 21, INK, UDim2.new(0, 14, 0.5, 8), UDim2.new(1, -28, 0, 26), Enum.TextXAlignment.Center)
	local till_ = text(back, "", BOLD, 15, INK, UDim2.new(0, 14, 0.5, 34), UDim2.new(1, -28, 0, 20), Enum.TextXAlignment.Center)
	dark(emblem(front, 40, UDim2.fromOffset(36, 32)))
	text(front, "NEXUSHUB", HEAVY, 18, INK, UDim2.fromOffset(62, 21), UDim2.new(1, -150, 0, 22))
	text(front, o.Label or "PREMIUM", BOLD, 13, INK, UDim2.new(1, -98, 0, 22), UDim2.fromOffset(80, 20), RIGHT)
	local printed = text(front, "", BOLD, s and 17 or 20, INK, UDim2.new(0, 20, 0.5, -10), UDim2.new(1, -40, 0, 26))
	text(front, LP.DisplayName, BOLD, 15, INK, UDim2.new(0, 20, 1, -38), UDim2.new(0.55, 0, 0, 20))
	local ends = text(front, "Not active", BOLD, 14, INK, UDim2.new(0.55, 0, 1, -38), UDim2.new(0.45, -20, 0, 20), RIGHT)
	w.move = function(x, y)
		tw(card, 0.6, { Position = home + UDim2.fromOffset(x * 16, y * 12) })
		tw(metal, 0.6, { Offset = Vector2.new(x * 0.5, 0), Rotation = 32 + y * 26 })
	end
	card.Position = home + UDim2.fromOffset(-60, 0)
	tw(card, 0.7, { Position = home }, BACK)
	task.delay(0.5, function() if not w.dead then shine() end end)

	local y0 = s and 22 or 44
	text(w.body, o.Title or "Premium access", HEAVY, s and 25 or 30, C.Text, UDim2.fromOffset(0, y0), UDim2.new(1, -34, 0, 34))
	text(w.body, o.Game and (o.Game .. (o.Version and "   ·   " .. o.Version or "")) or "Enter your key to start", MED, 15, C.Soft, UDim2.fromOffset(0, y0 + 36), UDim2.new(1, 0, 0, 20))
	local y1 = y0 + (s and 72 or 88)
	local fieldBox = new("Frame", { BackgroundColor3 = C.Card, Position = UDim2.fromOffset(0, y1), Size = UDim2.new(1, 0, 0, 50) }, w.body)
	corner(fieldBox, 12)
	local rimS = new("UIStroke", { Color = C.Well }, fieldBox)
	icon(fieldBox, iconId("key"), 18, w.Accent, UDim2.new(0, 25, 0.5, 0))
	local input = clear("TextBox", { Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -58, 1, 0), Text = "", PlaceholderText = o.Placeholder or "Paste your premium key", PlaceholderColor3 = C.SubText, TextColor3 = C.Text, ClearTextOnFocus = false, ClipsDescendants = true, Font = MED, TextSize = 16, TextXAlignment = LEFT }, fieldBox)
	local function rim(c, t) tw(rimS, 0.2, { Color = c or C.Well, Thickness = t or 1 }) end
	input.Focused:Connect(function() rim(w.Accent, 2) end)
	local note = text(w.body, "", MED, 15, C.SubText, UDim2.fromOffset(0, y1 + 170), UDim2.new(1, 0, 0, 20))
	-- what the key gives, one line at the bottom
	if not s then
		local x = 0
		for _, perk in ipairs(o.Perks or { "No ads", "No checkpoints" }) do
			local width = TextService:GetTextSize(perk, 14, MED, Vector2.new(400, 20)).X + 30
			if x + width > w.W - w.left - 48 then break end
			local f = new("Frame", { BackgroundColor3 = C.Card, Position = UDim2.new(0, x, 1, -50), Size = UDim2.fromOffset(width, 28) }, w.body)
			corner(f, 9)
			round(new("Frame", { AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = w.Accent, Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(6, 6) }, f))
			text(f, perk, MED, 14, C.Soft, UDim2.fromOffset(22, 0), UDim2.new(1, -24, 1, 0)).TextTruncate = Enum.TextTruncate.None
			x = x + width + 8
		end
	end
	w.say = function(str, color)
		raise()
		note.Text, note.TextColor3, note.TextTransparency = tostring(str), color or C.Soft, 1
		tw(note, 0.25, { TextTransparency = 0 })
	end
	local function plain() return (input.Text:gsub("^%s+", ""):gsub("%s+$", "")) end
	-- groups of four; a long key keeps its last characters visible, the way cards do
	local function printKey()
		local k = plain():gsub("[%s%-]", "")
		if k == "" then printed.Text = "••••  ••••  ••••" return end
		if #k > 12 then k = "••••" .. k:sub(-8) .. "" end
		local out, n, i = {}, 0, 1
		for c in k:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
			n = n + 1
			out[#out + 1] = c
			if n % 4 == 0 then out[#out + 1] = "  " end
			i = i + 1
		end
		printed.Text = table.concat(out)
	end
	printKey()
	input:GetPropertyChangedSignal("Text"):Connect(function()
		printKey()
		if fxOn then printed.TextTransparency = 0.5 tw(printed, 0.25, { TextTransparency = 0 }) end
	end)

	local file = "NexusHub/" .. tostring(o.KeyFile or "premium_key") .. ".txt"
	function w:GetKey() return plain() end
	function w:SetKey(k) raise() input.Text = tostring(k or "") end
	function w:SetStatus(str, kind) self.say(str, kind == "bad" and BAD or (kind == "good" and w.Accent or nil)) end
	function w:ForgetKey() pcall(function() if isfile(file) then delfile(file) end end) end
	local function deny(msg)
		w.busy = false
		w.say(msg, BAD)
		rim(BAD, 2)
		task.spawn(function()
			for _, x in ipairs({ 14, -12, 9, -6, 3, 0 }) do
				raise()
				if w.dead then return end
				fieldBox.Position = UDim2.new(0, x, 0, y1)
				card.Position = home + UDim2.fromOffset(-x, 0)
				task.wait(0.04)
			end
			task.wait(0.8)
			if not w.dead then rim() end
		end)
	end
	local go
	local function check()
		if w.busy then return end
		local k = plain()
		if k == "" then return deny(o.EmptyText or "Paste your premium key first.") end
		if type(o.OnCheckKey) ~= "function" then return deny("OnCheckKey is not connected yet.") end
		w.busy = true
		go:Say("Checking...")
		w.say("Checking your key...")
		shine(0.7)
		-- returns: true, "message", unix time of the end or "Lifetime"   |   false, "message"
		local ok, good, msg, till = pcall(o.OnCheckKey, k, w)
		raise()
		if w.dead then return end
		go:Say("Activate")
		if not (ok and good) then return deny(ok and msg or "Could not check the key. Try again.") end
		if o.SaveKey ~= false then pcall(function() if not isfolder("NexusHub") then makefolder("NexusHub") end writefile(file, k) end) end
		if till then
			ENV.NexusAdminExpires = till
			ends.Text = type(till) == "number" and os.date("%d.%m.%Y", till) or tostring(till)
		else
			ends.Text = "Active"
		end
		rim(w.Accent, 2)
		w.say(msg or "Premium active", w.Accent)
		shine(0.6)
		till_.Text = type(till) == "number" and "Premium until " .. ends.Text or (till and "Premium, " .. ends.Text or (o.Label and "Access granted" or "Premium active"))
		-- the card turns over
		tw(card, 0.16, { Size = UDim2.fromOffset(0, ch) })
		task.wait(fxOn and 0.17 or 0)
		if w.dead then return end
		raise()
		front.Visible, back.Visible = false, true
		burst(w.root, home, w.Accent)
		tw(card, 0.4, { Size = UDim2.fromOffset(cw, ch) }, BACK)
		task.wait(fxOn and 0.3 or 0)
		shine(0.6)
		w:SetProgress(0.1, "Starting...")
		local done, err = pcall(function() if type(o.OnLoad) == "function" then o.OnLoad(w, k, till) end end)
		if w.dead then return end
		if not done then
			warn("[NEXUSHUB] premium key: " .. tostring(err))
			w:SetProgress(0)
			go:Say("Activate")
			front.Visible, back.Visible = true, false
			return deny("Loading failed. Try again.")
		end
		w:SetProgress(1, "Ready")
		task.wait(0.3)
		w:Close()
	end
	go = w:Button("Activate", true, UDim2.fromOffset(0, y1 + 62), UDim2.new(1, 0, 0, 46), check)
	if not o.NoLinks then
	w:Button(o.BuyText or o.Price and "Buy for " .. tostring(o.Price) or "Buy premium", false, UDim2.fromOffset(0, y1 + 116), UDim2.new(0.5, -5, 0, 42), function()
		local link = type(o.OnBuy) == "function" and o.OnBuy(w) or o.BuyLink
		if not link then return w.say("BuyLink is not connected yet.", BAD) end
		w.say(pcall(function() setclipboard(tostring(link)) end) and "Link copied. Open it in your browser." or tostring(link), w.Accent)
	end)
	w:Button("Discord", false, UDim2.new(0.5, 5, 0, y1 + 116), UDim2.new(0.5, -5, 0, 42), function()
		local link = "https://" .. (tostring(o.Discord or "dc.gg/nexsushub"):gsub("^https?://", ""))
		w.say(pcall(function() setclipboard(link) end) and "Discord link copied." or link, w.Accent)
	end)
	end
	input.FocusLost:Connect(function(pressed) rim() if pressed then check() end end)
	local ok, saved = pcall(function() return o.SaveKey ~= false and isfile(file) and readfile(file) or nil end)
	if ok and saved and saved ~= "" then w:SetKey(saved) w.say("Saved key found. Press Activate.", w.Accent) else w.say(o.Hint or "Paste your key and press Activate.") end
	return w
end

---------------------------------------------------------------- premium update
function UI:ShowUpdate(o)
	o = o or {}
	local w = shell("NexusPremiumUpdateWindow", o)
	local s = w.small
	-- old version slides out, the new one takes its place
	local big = clear("TextLabel", { ZIndex = 3, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 28, 1, -44), Size = UDim2.fromOffset(w.left - 40, 74), Text = tostring(o.From or o.To or ""), Font = HEAVY, TextSize = s and 54 or 70, TextColor3 = C.Soft, TextXAlignment = LEFT }, w.root)
	local under = text(w.root, o.Game or "NEXUSHUB", BOLD, 17, WHITE, UDim2.new(0, 30, 1, -46), UDim2.fromOffset(w.left - 40, 22))
	under.ZIndex = 3
	emblem(w.root, 44, UDim2.fromOffset(46, 42)).ZIndex = 3
	task.delay(0.7, function()
		if w.dead or not o.From then big.TextColor3 = w.Accent return end
		raise()
		tw(big, 0.22, { TextTransparency = 1, Position = UDim2.new(0, 28, 1, -70) })
		task.wait(fxOn and 0.24 or 0)
		if w.dead then return end
		big.Text, big.TextColor3, big.Position = tostring(o.To or ""), w.Accent, UDim2.new(0, 28, 1, -14)
		tw(big, 0.45, { TextTransparency = 0, Position = UDim2.new(0, 28, 1, -44) }, BACK)
	end)

	local y0 = s and 24 or 44
	text(w.body, o.Title or (o.Required and "Update required" or "New update"), HEAVY, s and 25 or 30, C.Text, UDim2.fromOffset(0, y0), UDim2.new(1, -34, 0, 34))
	text(w.body, o.Date or (tostring(o.From or "") .. "  →  " .. tostring(o.To or "")), MED, 15, C.Soft, UDim2.fromOffset(0, y0 + 36), UDim2.new(1, 0, 0, 20))
	local note = text(w.body, "", MED, 15, C.Soft, UDim2.new(0, 0, 1, -40), UDim2.new(1, 0, 0, 20))
	w.say = function(str, color) raise() note.Text, note.TextColor3 = tostring(str), color or C.Soft end
	local all = o.Changes or {}
	if #all == 0 then all = { "Small fixes and improvements." } end
	w:List(all, y0 + 74, 104)

	local function start(b)
		w.busy = true
		w:SetProgress(0.06, "Starting the update...")
		local ok, err = pcall(function()
			if type(o.OnUpdate) ~= "function" then error("OnUpdate is not connected yet", 0) end
			o.OnUpdate(w, o)
		end)
		raise()
		if w.dead then return end
		if ok then
			w:SetProgress(1, "Ready")
			task.wait(0.3)
			w:Close()
		else
			warn("[NEXUSHUB] premium update: " .. tostring(err))
			w.busy = false
			w:SetProgress(0)
			b:Say("Update now")
			w.say("Update failed. Try again.", BAD)
		end
	end
	-- "Later" leaves a small gold button on the right edge
	w.later = function()
		w:Close()
		edgeButton("NexusPremiumUpdateNotice", "Update " .. tostring(o.To or ""), w.Accent, function() UI:ShowUpdate(o) end)
		fire(o.OnLater)
	end
	if o.Required then
		w:Button("Update now", true, UDim2.new(0, 0, 1, -94), UDim2.new(1, 0, 0, 46), start)
	else
		w:Button("Update now", true, UDim2.new(0, 0, 1, -94), UDim2.new(0.64, -5, 0, 46), start)
		w:Button("Later", false, UDim2.new(0.64, 5, 1, -94), UDim2.new(0.36, -5, 0, 46), w.later)
	end
	w.say(o.Required and "The old version no longer works." or "Your options stay saved.")
	return w
end

---------------------------------------------------------------- premium premiere: countdown to a new script
-- the game server's clock, so a wrong clock on the player's PC does not matter
function UI:Now()
	local ok, t = pcall(function() return workspace:GetServerTimeNow() end)
	return ok and t or os.time()
end
function UI:ShowPremiere(o)
	o = o or {}
	local w = shell("NexusPremiumPremiereWindow", o)
	local s, startsAt = w.small, tonumber(o.StartsAt) or self:Now()
	emblem(w.root, 44, UDim2.fromOffset(46, 42)).ZIndex = 3
	local name = clear("TextLabel", { ZIndex = 3, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 28, 1, -48), Size = UDim2.fromOffset(w.left - 50, 90), Text = tostring(o.Game or "New script"), Font = HEAVY, TextSize = s and 27 or 34, TextColor3 = WHITE, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Bottom }, w.root)
	local under = text(w.root, (o.Version and tostring(o.Version) .. "   ·   " or "") .. tostring(o.Tag or "Premium"), BOLD, 16, w.Accent, UDim2.new(0, 29, 1, -44), UDim2.fromOffset(w.left - 50, 20))
	under.ZIndex = 3

	local y0 = s and 20 or 40
	local head = text(w.body, o.Title or "Premiere", HEAVY, s and 25 or 30, C.Text, UDim2.fromOffset(0, y0), UDim2.new(1, -34, 0, 34))
	local when = text(w.body, "Starts " .. os.date("%d.%m.%Y, %H:%M", math.floor(startsAt)) .. " your time", MED, 15, C.Soft, UDim2.fromOffset(0, y0 + 36), UDim2.new(1, 0, 0, 20))
	local note = text(w.body, "", MED, 15, C.Soft, UDim2.new(0, 0, 1, -38), UDim2.new(1, 0, 0, 20))
	w.say = function(str, color) raise() note.Text, note.TextColor3 = tostring(str), color or C.Soft end
	local cells, TH = {}, s and 58 or 74
	for i, label in ipairs({ "Days", "Hours", "Minutes", "Seconds" }) do
		local f = new("Frame", { ClipsDescendants = true, BackgroundColor3 = C.Card, Position = UDim2.new((i - 1) / 4, (i - 1) * 2.5, 0, y0 + 70), Size = UDim2.new(0.25, -7.5, 0, TH) }, w.body)
		corner(f, 13)
		new("UIStroke", { Color = C.Line }, f)
		local n = clear("TextLabel", { Position = UDim2.fromOffset(0, s and 6 or 10), Size = UDim2.new(1, 0, 0, 34), Text = "00", Font = HEAVY, TextSize = s and 26 or 32, TextColor3 = i == 4 and w.Accent or C.Text }, f)
		clear("TextLabel", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, s and -5 or -9), Size = UDim2.new(1, 0, 0, 16), Text = label, Font = MED, TextSize = 13, TextColor3 = C.SubText }, f)
		cells[i] = n
	end
	local function put(i, v)
		local n = cells[i]
		if n.Text == v then return end
		n.Text = v
		if not fxOn or w.hidden then return end
		n.Position, n.TextTransparency = UDim2.fromOffset(0, (s and 6 or 10) - 16), 1
		tw(n, 0.3, { Position = UDim2.fromOffset(0, s and 6 or 10), TextTransparency = 0 })
	end
	w:List(o.Features or {}, y0 + 70 + TH + 14, 98)

	local live, pill, pillText = false, nil, nil
	local function show()
		if w.dead then return end
		raise()
		w.hidden, w.gui.Enabled = false, true
		if pill then pill:Destroy() pill = nil end
	end
	local function start(b)
		w.busy = true
		w:SetProgress(0.06, "Starting...")
		local ok, err = pcall(function()
			if type(o.OnStart) ~= "function" then error("OnStart is not connected yet", 0) end
			o.OnStart(w, o)
		end)
		raise()
		if w.dead then return end
		if ok then
			w:SetProgress(1, "Ready")
			task.wait(0.3)
			w:Close()
		else
			warn("[NEXUSHUB] premium premiere: " .. tostring(err))
			w.busy = false
			w:SetProgress(0)
			b:Say("Start script")
			w.say("Could not start. Try again.", BAD)
		end
	end
	local half = o.Link ~= nil
	local go
	go = w:Button("Remind me", true, UDim2.new(0, 0, 1, -90), half and UDim2.new(0.6, -5, 0, 46) or UDim2.new(1, 0, 0, 46), function(b)
		if live then return start(b) end
		w.hidden, w.gui.Enabled = true, false
		pill, pillText = edgeButton("NexusPremiumPremiereNotice", "Premiere", w.Accent, function() pill = nil show() end)
	end)
	if half then
		w:Button("Script page", false, UDim2.new(0.6, 5, 1, -90), UDim2.new(0.4, -5, 0, 46), function()
			w.say(pcall(function() setclipboard(tostring(o.Link)) end) and "Link copied." or tostring(o.Link), w.Accent)
		end)
	end
	w.say("The window opens by itself when it starts.")
	task.spawn(function()
		while not w.dead do
			raise()
			local left = math.max(0, math.ceil(startsAt - self:Now()))
			local d, h, m = math.floor(left / 86400), math.floor(left / 3600) % 24, math.floor(left / 60) % 60
			put(1, string.format("%02d", d)) put(2, string.format("%02d", h)) put(3, string.format("%02d", m)) put(4, string.format("%02d", left % 60))
			if pill and pillText then pillText.Text = d > 0 and d .. "d " .. h .. "h left" or string.format("%d:%02d:%02d", h, m, left % 60) end
			if left == 0 then break end
			task.wait(1)
		end
		if w.dead then return end
		live = true
		show()
		head.Text, head.TextColor3 = "It is live", w.Accent
		burst(w.body, UDim2.new(0.5, 0, 0, y0 + 100), w.Accent)
		when.Text = "Started " .. os.date("%d.%m.%Y, %H:%M", math.floor(startsAt)) .. " your time"
		go:Say("Start script")
		w.say("Ready to run.", w.Accent)
		if o.AutoStart then start(go) end
	end)
	return w
end

for _, group in ipairs({ Elements, Tab, Section, Window }) do
	for k, f in pairs(group) do if type(f) == "function" and k:sub(1, 1) ~= "_" then group[k] = raised(f) end end
end
---------------------------------------------------------------- what players see: news, polls, giveaways, prizes, blocks
local function copyText(s) return (pcall(function() setclipboard(tostring(s)) end)) end
local function sideTitle(w, big, small)
	emblem(w.root, 44, UDim2.fromOffset(46, 42)).ZIndex = 3
	local name = clear("TextLabel", { ZIndex = 3, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 28, 1, -48), Size = UDim2.fromOffset(w.left - 50, 90), Text = tostring(big), Font = HEAVY, TextSize = w.small and 27 or 34, TextColor3 = WHITE, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Bottom }, w.root)
	text(w.root, small, BOLD, 16, w.Accent, UDim2.new(0, 29, 1, -44), UDim2.fromOffset(w.left - 50, 20)).ZIndex = 3
	return name
end
local function wrapped(parent, str, font, size, color, pos, area)
	local t = text(parent, str, font, size, color, pos, area)
	t.TextWrapped, t.TextTruncate, t.TextYAlignment = true, Enum.TextTruncate.None, Enum.TextYAlignment.Top
	return t
end

-- OnVote(number of the answer) returns true and the votes so far, { 12, 5, 3 }
function UI:ShowPoll(o)
	local w = shell("NexusPremiumPollWindow", o)
	local s, rows, voted = w.small, {}, false
	sideTitle(w, "Your vote counts", "Poll")
	local y0 = s and 18 or 40
	wrapped(w.body, o.Question or "", HEAVY, s and 20 or 24, C.Text, UDim2.fromOffset(0, y0), UDim2.new(1, -34, 0, 60))
	local note = text(w.body, "Pick one answer.", MED, 15, C.Soft, UDim2.new(0, 0, 1, -38), UDim2.new(1, 0, 0, 20))
	w.say = function(str, color) raise() note.Text, note.TextColor3 = tostring(str), color or C.Soft end
	local RH = s and 38 or 48
	local function results(votes, mine)
		local sum = 0
		for i in ipairs(rows) do sum = sum + (tonumber(votes[i]) or 0) end
		for i, r in ipairs(rows) do
			local a = sum > 0 and (tonumber(votes[i]) or 0) / sum or 0
			tw(r.fill, 0.8, { Size = UDim2.fromScale(a, 1) })
			r.fill.BackgroundTransparency = i == mine and 0.35 or 0.75
			r.pct.Text = math.floor(a * 100 + 0.5) .. "%"
		end
		w.say(sum == 1 and "Thanks. 1 vote so far." or "Thanks. " .. commas(sum) .. " votes so far.", w.Accent)
	end
	for i, answer in ipairs(o.Options or {}) do
		if i > 5 then break end
		local b = clear("CanvasGroup", { BackgroundColor3 = C.Card, Position = UDim2.fromOffset(30, y0 + 72 + (i - 1) * (RH + 8)), Size = UDim2.new(1, 0, 0, RH) }, w.body)
		b.BackgroundTransparency = 0
		corner(b, 12)
		local st = new("UIStroke", { Color = C.Well }, b)
		local fill = new("Frame", { BackgroundColor3 = w.Accent, BackgroundTransparency = 0.75, Size = UDim2.fromScale(0, 1) }, b)
		text(b, answer, BOLD, 16, C.Text, UDim2.fromOffset(16, 0), UDim2.new(1, -84, 1, 0))
		local pct = text(b, "", BOLD, 16, C.Text, UDim2.new(1, -66, 0, 0), UDim2.new(0, 50, 1, 0), RIGHT)
		local hit = clear("TextButton", { Name = "Answer " .. i, ZIndex = 3, AutoButtonColor = false, Text = "", Size = UDim2.fromScale(1, 1) }, b)
		rows[i] = { fill = fill, pct = pct }
		hit.MouseEnter:Connect(function() if not voted then tw(st, 0.15, { Color = w.Accent }) tw(b, 0.15, { BackgroundColor3 = C.Active }) end end)
		hit.MouseLeave:Connect(function() if not voted then tw(st, 0.2, { Color = C.Well }) tw(b, 0.2, { BackgroundColor3 = C.Card }) end end)
		hit.Activated:Connect(function()
			if voted then return end
			voted = true
			st.Color = w.Accent
			w.say("Sending...")
			local ok, good, votes = pcall(o.OnVote or error, i, w)
			raise()
			if w.dead then return end
			if ok and good then return results(type(votes) == "table" and votes or { [i] = 1 }, i) end
			voted = false
			st.Color = C.Well
			w.say(ok and type(votes) == "string" and votes or "Could not send your vote. Try again.", BAD)
		end)
		TweenService:Create(b, TweenInfo.new(fxOn and 0.45 or 0, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false, fxOn and 0.15 + i * 0.07 or 0), { Position = UDim2.fromOffset(0, y0 + 72 + (i - 1) * (RH + 8)) }):Play()
	end
	return w
end

-- OnJoin() returns true and the number of players in the giveaway
function UI:ShowGiveaway(o)
	local w = shell("NexusPremiumGiveawayWindow", o)
	local s = w.small
	sideTitle(w, o.Prize or "Prize", (tonumber(o.Winners) or 1) == 1 and "1 winner" or tostring(o.Winners) .. " winners")
	local y0 = s and 24 or 52
	text(w.body, "Giveaway", HEAVY, s and 25 or 30, C.Text, UDim2.fromOffset(0, y0), UDim2.new(1, -34, 0, 34))
	text(w.body, "Time left to join", MED, 15, C.Soft, UDim2.fromOffset(0, y0 + 36), UDim2.new(1, 0, 0, 20))
	local clock = text(w.body, "", HEAVY, s and 46 or 60, w.Accent, UDim2.fromOffset(-2, y0 + 62), UDim2.new(1, 0, 0, 66))
	local count = text(w.body, "", MED, 16, C.Soft, UDim2.fromOffset(0, y0 + 134), UDim2.new(1, 0, 0, 20))
	local note = text(w.body, "Winners get the key right here.", MED, 15, C.Soft, UDim2.new(0, 0, 1, -38), UDim2.new(1, 0, 0, 20))
	w.say = function(str, color) raise() note.Text, note.TextColor3 = tostring(str), color or C.Soft end
	local function players(n) count.Text = n and (n == 1 and "1 player joined" or commas(n) .. " players joined") or "" end
	players(tonumber(o.Joined))
	local joined, over
	local function mark(b)
		joined = true
		b:Say("You are in")
		w.say("Good luck. You can close this window.", w.Accent)
	end
	local go = w:Button("Join", true, UDim2.new(0, 0, 1, -94), UDim2.new(1, 0, 0, 48), function(b)
		if joined or over then return end
		w.busy = true
		b:Say("Joining...")
		local ok, good, n = pcall(o.OnJoin or error, w)
		raise()
		w.busy = false
		if w.dead then return end
		if not (ok and good) then
			b:Say("Join")
			return w.say(ok and type(n) == "string" and n or "Could not join. Try again.", BAD)
		end
		players(tonumber(n))
		mark(b)
		burst(w.body, UDim2.new(0.5, 0, 1, -80), w.Accent)
	end)
	if o.AlreadyIn then mark(go) end
	task.spawn(function()
		while not w.dead do
			raise()
			local left = math.max(0, math.ceil((tonumber(o.EndsAt) or 0) - UI:Now()))
			clock.Text = string.format("%02d:%02d:%02d", math.floor(left / 3600), math.floor(left / 60) % 60, left % 60)
			if left == 0 then
				over = true
				go:Say("Ended")
				w.say("Picking the winners now.")
				return
			end
			task.wait(1)
		end
	end)
	return w
end

-- a key given to the player: giveaway prize or a gift
function UI:ShowPrize(o)
	local w = shell("NexusPremiumPrizeWindow", o)
	local s = w.small
	local cw = math.min(330, w.left - 40)
	local home = UDim2.new(0, math.floor(w.left / 2) + 4, 0.5, 0)
	local card, metal, shine = metalCard(w.root, w, UDim2.fromOffset(cw, math.floor(cw * 0.6)), home)
	card.ZIndex = 3
	local e = emblem(card, 40, UDim2.fromOffset(36, 32))
	if e:IsA("ImageLabel") then e.ImageColor3 = WHITE else e.TextColor3 = INK end
	text(card, "NEXUSHUB", HEAVY, 18, INK, UDim2.fromOffset(62, 21), UDim2.new(1, -80, 0, 22))
	text(card, o.Key or "", BOLD, s and 15 or 17, INK, UDim2.new(0, 20, 0.5, -10), UDim2.new(1, -36, 0, 26))
	text(card, LP.DisplayName, BOLD, 15, INK, UDim2.new(0, 20, 1, -38), UDim2.new(0.5, 0, 0, 20))
	text(card, o.Plan or "", BOLD, 14, INK, UDim2.new(0.5, 0, 1, -38), UDim2.new(0.5, -20, 0, 20), RIGHT)
	w.move = function(x, y)
		tw(card, 0.6, { Position = home + UDim2.fromOffset(x * 16, y * 12) })
		tw(metal, 0.6, { Offset = Vector2.new(x * 0.5, 0), Rotation = 32 + y * 26 })
	end
	card.Size = UDim2.fromOffset(0, math.floor(cw * 0.6))
	tw(card, 0.6, { Size = UDim2.fromOffset(cw, math.floor(cw * 0.6)) }, BACK)
	local y0 = s and 40 or 84
	text(w.body, o.Title or "You got a key", HEAVY, s and 27 or 34, C.Text, UDim2.fromOffset(0, y0), UDim2.new(1, -10, 0, 40))
	wrapped(w.body, o.Text or "Copy it and paste it in the loader.", MED, 16, C.Soft, UDim2.fromOffset(0, y0 + 46), UDim2.new(1, 0, 0, 66))
	local note = text(w.body, "", MED, 15, C.Soft, UDim2.new(0, 0, 1, -38), UDim2.new(1, 0, 0, 20))
	w.say = function(str, color) raise() note.Text, note.TextColor3 = tostring(str), color or C.Soft end
	w:Button("Copy key", true, UDim2.new(0, 0, 1, -94), UDim2.new(1, 0, 0, 48), function()
		w.say(copyText(o.Key) and "Copied." or tostring(o.Key), w.Accent)
	end)
	task.delay(0.35, function() if not w.dead then burst(w.root, home, w.Accent) shine(0.8) end end)
	return w
end

-- Kind: "kick", "ban" or "closed". Turns the running hub off and explains why.
function UI:ShowBlocked(o)
	local hub = ENV.NexusAdminWindow
	if type(hub) == "table" and not hub.admin then pcall(function() hub:Destroy() end) end
	local kind = o.Kind or "ban"
	local w = shell("NexusPremiumBlockedWindow", { Picture = o.Picture, Required = true, Accent = "Ruby" })
	local s = w.small
	sideTitle(w, kind == "closed" and "Back soon" or "NEXUSHUB", kind == "closed" and "The loader is closed" or "Access")
	local y0 = s and 30 or 62
	local tile = new("Frame", { BackgroundColor3 = C.Card:Lerp(BAD, 0.2), Position = UDim2.fromOffset(0, y0), Size = UDim2.fromOffset(54, 54) }, w.body)
	corner(tile, 16)
	icon(tile, iconId(kind == "closed" and "wrench" or "lock"), 26, BAD, UDim2.fromScale(0.5, 0.5))
	text(w.body, o.Title or (kind == "kick" and "You were removed" or (kind == "closed" and "The loader is closed" or "You are blocked")), HEAVY, s and 23 or 27, C.Text, UDim2.fromOffset(0, y0 + 66), UDim2.new(1, 0, 0, 34))
	local till = tonumber(o.Until)
	local when = kind == "ban" and (till and "Until " .. os.date("%d.%m.%Y, %H:%M", till) or "No end date") or (kind == "kick" and "You can start the loader again." or "Try again later.")
	text(w.body, when, BOLD, 15, w.Accent, UDim2.fromOffset(0, y0 + 101), UDim2.new(1, 0, 0, 20))
	wrapped(w.body, o.Reason and o.Reason ~= "" and tostring(o.Reason) or "No reason was given.", MED, 16, C.Soft, UDim2.fromOffset(0, y0 + 130), UDim2.new(1, 0, 0, 80))
	local note = text(w.body, "", MED, 15, C.Soft, UDim2.new(0, 0, 1, -38), UDim2.new(1, 0, 0, 20))
	w.say = function(str, color) raise() note.Text, note.TextColor3 = tostring(str), color or C.Soft end
	w:Button("Discord", true, UDim2.new(0, 0, 1, -94), UDim2.new(0.6, -5, 0, 46), function()
		local link = "https://" .. (tostring(o.Discord or "dc.gg/nexsushub"):gsub("^https?://", ""))
		w.say(copyText(link) and "Discord link copied." or link)
	end)
	w:Button("Close", false, UDim2.new(0.6, 5, 1, -94), UDim2.new(0.4, -5, 0, 46), function() w:Close() end)
	return w
end

function UI:Reset()
	if ENV.NexusAdminWindow then ENV.NexusAdminWindow:Destroy() end
	if noteGui then noteGui:Destroy() noteGui = nil end
end


---------------------------------------------------------------- announcements: a banner, a big window, or bars that stay on the screen
-- the last one: { Id, Title, Text, Style, Link, EndsAt }; SetPins(list) shows exactly these bars and removes the others
local STYLES = {
	Warning = { rgb(255, 170, 70), "shield" }, Event = { rgb(176, 148, 255), "star" }, Update = { rgb(92, 176, 255), "rocket" }, Gift = { rgb(94, 220, 150), "gift" },
}
local function look(style)
	local hub, x = ENV.NexusAdminWindow, STYLES[style or ""]
	if x then return x[1], iconId(x[2]) end
	return type(hub) == "table" and hub.Accent or ACCENTS.Gold, iconId("bell")
end
local function screenSize() return ENV.NexusHubPreview or (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720) end
local function hasLink(o) return type(o.Link) == "string" and o.Link ~= "" end
local function copyLink(o) return copyText((o.Link:find("^https?://") and "" or "https://") .. o.Link) and "Link copied" or o.Link end

-- drops from the top of the screen; several wait for each other
function UI:ShowAnnouncement(o)
	raise()
	self.news = self.news or {}
	if self.banner then table.insert(self.news, o) return end
	local vp, tone, pic = screenSize(), look(o.Style)
	local W = math.min(600, vp.X - 32)
	local TH = math.ceil(TextService:GetTextSize(tostring(o.Text or ""), 17, MED, Vector2.new(W - 136, 1000)).Y)
	local H = math.max(84, 60 + TH) + (hasLink(o) and 46 or 0)
	local top = self.pinGui and 58 or 18
	local g = screen("NexusPremiumNews", 10005)
	self.banner = g
	local f = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.Card, Position = UDim2.new(0.5, 0, 0, -H - 20), Size = UDim2.fromOffset(W, H) }, g)
	corner(f, 20)
	local st = new("UIStroke", { Color = tone, Thickness = 1.5 }, f)
	new("UIGradient", { Rotation = 20, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.55, 0.75), NumberSequenceKeypoint.new(1, 0.35) }) }, st)
	aurora(f, 20, 0, UDim2.new(), UDim2.fromScale(1, 1), 0.3, 0)(tone)
	local tile = new("Frame", { BackgroundColor3 = tone, Position = UDim2.fromOffset(17, 17), Size = UDim2.fromOffset(50, 50) }, f)
	corner(tile, 15)
	new("UIGradient", { Rotation = 60, Color = ColorSequence.new(WHITE, rgb(196, 196, 206)) }, tile)
	icon(tile, pic, 25, rgb(18, 18, 22), UDim2.fromScale(0.5, 0.5))
	text(f, o.Title or "News", HEAVY, 21, C.Text, UDim2.fromOffset(82, 15), UDim2.new(1, -134, 0, 26))
	wrapped(f, o.Text or "", MED, 17, C.Soft, UDim2.fromOffset(82, 43), UDim2.new(1, -136, 0, TH + 4))
	local x = clear("TextButton", { Name = "CloseNews", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(36, 36), Text = "×", Font = MED, TextSize = 24, TextColor3 = C.SubText }, f)
	if hasLink(o) then
		local b = new("TextButton", { Name = "CopyNewsLink", AutoButtonColor = false, Position = UDim2.new(0, 82, 1, -50), Size = UDim2.fromOffset(136, 34), BackgroundColor3 = tone, Text = "Copy link", Font = BOLD, TextSize = 15, TextColor3 = rgb(18, 18, 22) }, f)
		corner(b, 11)
		b.Activated:Connect(function() b.Text = copyLink(o) end)
	end
	tw(f, 0.55, { Position = UDim2.new(0.5, 0, 0, top) }, BACK)
	if fxOn then
		tile.Rotation = -40
		tw(tile, 0.7, { Rotation = 0 }, BACK)
	end
	local gone
	local function close()
		if gone then return end
		gone = true
		raise()
		tw(f, 0.28, { Position = UDim2.new(0.5, 0, 0, -H - 20) })
		task.wait(0.3)
		g:Destroy()
		self.banner = nil
		local nextOne = table.remove(self.news, 1)
		if nextOne then self:ShowAnnouncement(nextOne) end
	end
	x.Activated:Connect(close)
	local life = tonumber(o.Duration) or 12
	if life > 0 then
		local line = new("Frame", { AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = tone, Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3) }, f)
		TweenService:Create(line, TweenInfo.new(life, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 3) }):Play()
		task.delay(life, close)
	end
	return close
end

-- the whole message in the middle of the screen
function UI:ShowMessage(o)
	local w = shell("NexusPremiumMessageWindow", {})
	local s, tone, pic = w.small, look(o.Style)
	sideTitle(w, "NEXUSHUB", o.Style == "Warning" and "Please read" or "News")
	local y0 = s and 18 or 40
	local tile = new("Frame", { BackgroundColor3 = tone, Position = UDim2.fromOffset(0, y0), Size = UDim2.fromOffset(50, 50) }, w.body)
	corner(tile, 15)
	icon(tile, pic, 25, rgb(18, 18, 22), UDim2.fromScale(0.5, 0.5))
	local head = wrapped(w.body, o.Title or "News", HEAVY, s and 21 or 25, C.Text, UDim2.fromOffset(0, y0 + 60), UDim2.new(1, 0, 0, 58))
	local hh = math.min(58, math.ceil(TextService:GetTextSize(head.Text, s and 21 or 25, HEAVY, Vector2.new(math.max(160, w.W - w.left - 60), 1000)).Y))
	local area = clear("ScrollingFrame", { Position = UDim2.fromOffset(0, y0 + 66 + hh), Size = UDim2.new(1, 0, 1, -(y0 + 66 + hh) - 90), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = tone, BorderSizePixel = 0 }, w.body)
	local t = wrapped(area, o.Text or "", MED, 16, C.Soft, UDim2.new(), UDim2.new(1, -10, 0, 0))
	t.AutomaticSize = Enum.AutomaticSize.Y
	w.say = function() end
	if hasLink(o) then
		w:Button("Copy link", true, UDim2.new(0, 0, 1, -72), UDim2.new(0.6, -5, 0, 46), function(b) b:Say(copyLink(o)) end)
		w:Button("Close", false, UDim2.new(0.6, 5, 1, -72), UDim2.new(0.4, -5, 0, 46), function() w:Close() end)
	else
		w:Button("OK", true, UDim2.new(0, 0, 1, -72), UDim2.new(1, 0, 0, 46), function() w:Close() end)
	end
	return w
end

local function clockText(s)
	if s >= 86400 then return string.format("%dd %02d:%02d:%02d", math.floor(s / 86400), math.floor(s / 3600) % 24, math.floor(s / 60) % 60, s % 60) end
	if s >= 3600 then return string.format("%d:%02d:%02d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60) end
	return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end
function UI:SetPins(list)
	raise()
	local sig = {}
	for _, p in ipairs(list or {}) do sig[#sig + 1] = tostring(p.Id) .. "|" .. tostring(p.Title) .. "|" .. tostring(p.Text) .. "|" .. tostring(p.Style) end
	sig = table.concat(sig, "\n")
	if sig == (self.pinSig or "") then return end
	self.pinSig = sig
	if self.pinGui then self.pinGui:Destroy() self.pinGui = nil end
	if #(list or {}) == 0 then return end
	local g = screen("NexusPremiumPins", 10004)
	self.pinGui = g
	local vp, H = screenSize(), 40
	local max = math.min(720, vp.X - (vp.X < 900 and 260 or 40))
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.Card, ClipsDescendants = true, Position = UDim2.new(0.5, 0, 0, -H - 10), Size = UDim2.fromOffset(H, H) }, g)
	corner(f, 13)
	local st = new("UIStroke", { Thickness = 1.5 }, f)
	local tile = new("Frame", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(28, 28), ZIndex = 3 }, f)
	corner(tile, 9)
	local pic = icon(tile, "", 16, rgb(18, 18, 22), UDim2.fromScale(0.5, 0.5))
	pic.ZIndex = 4
	local lane = clear("Frame", { ClipsDescendants = true, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -78, 1, 0) }, f)
	local head = text(lane, "", HEAVY, 16, C.Text, UDim2.new(), UDim2.fromOffset(10, H))
	local body = text(lane, "", MED, 16, C.Soft, UDim2.new(), UDim2.fromOffset(10, H))
	local clock = text(f, "", HEAVY, 16, C.Text, UDim2.new(1, -40, 0, 0), UDim2.fromOffset(10, H), RIGHT)
	clock.AnchorPoint = Vector2.new(1, 0)
	local hit = clear("TextButton", { Name = "OpenBar", AutoButtonColor = false, Text = "", ZIndex = 5, Size = UDim2.new(1, -36, 1, 0) }, f)
	local hide = clear("TextButton", { Name = "HideBar", AutoButtonColor = false, Text = "–", Font = BOLD, TextSize = 20, TextColor3 = C.SubText, ZIndex = 6, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(36, H) }, f)
	local function wide(s, font) return math.ceil(TextService:GetTextSize(s, 16, font, Vector2.new(5000, 40)).X) end
	local at, small, slide = 1, self.pinSmall == true, nil
	local function current() return list[at] end
	local function show()
		raise()
		local p = current()
		local tone, id = look(p.Style)
		local ends = tonumber(p.EndsAt)
		st.Color, tile.BackgroundColor3, pic.Image, clock.TextColor3 = tone, tone, id, tone
		if slide then slide:Cancel() slide = nil end
		lane.Visible, hide.Visible, clock.Visible = not small, not small, not small and ends ~= nil
		hit.Size = small and UDim2.fromScale(1, 1) or UDim2.new(1, -36, 1, 0)
		if small then tw(f, 0.3, { Size = UDim2.fromOffset(H, H) }) return end
		local str = tostring(p.Text or ""):gsub("%s+", " ")
		local a, b, c = wide(tostring(p.Title or ""), HEAVY), wide(str, MED), ends and 96 or 0
		local full = a + 12 + b
		local W = math.min(max, 42 + full + c + 44)
		local room = W - 42 - c - 40
		head.Text, body.Text = tostring(p.Title or ""), str
		head.Size, body.Size = UDim2.fromOffset(a + 4, H), UDim2.fromOffset(b + 6, H)
		head.Position, body.Position = UDim2.new(), UDim2.fromOffset(a + 12, 0)
		lane.Size, clock.Size = UDim2.fromOffset(room, H), UDim2.fromOffset(90, H)
		tw(f, 0.35, { Size = UDim2.fromOffset(W, H) })
		if full > room then
			-- too long for the bar: the text runs from right to left behind the title
			local over = full - room + 24
			local info = TweenInfo.new(math.max(3, over / 45), Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, true, 1.5)
			slide = TweenService:Create(body, info, { Position = UDim2.fromOffset(a + 12 - over, 0) })
			head.ZIndex, head.BackgroundTransparency, head.BackgroundColor3 = 2, 0, C.Card
			slide:Play()
		end
	end
	hide.Activated:Connect(function() small = true self.pinSmall = true show() end)
	hit.Activated:Connect(function()
		if small then small = false self.pinSmall = false show() return end
		self:ShowMessage(current())
	end)
	show()
	tw(f, 0.5, { Position = UDim2.new(0.5, 0, 0, 8) }, BACK)
	task.spawn(function()
		local n = 0
		while self.pinGui == g do
			raise()
			local ends = tonumber(current().EndsAt)
			if ends then
				local s = math.floor(ends - self:Now())
				clock.Text = s > 0 and clockText(s) or "Now"
			end
			task.wait(1)
			n = n + 1
			if n % 9 == 0 and #list > 1 and not small and self.pinGui == g then
				at = at % #list + 1
				tw(lane, 0, { Position = UDim2.fromOffset(42, H) })
				show()
				tw(lane, 0.35, { Position = UDim2.fromOffset(42, 0) })
			end
		end
	end)
end
---------------------------------------------------------------- admin panel
-- UI:CreateAdmin({ Send = function(action, data) return answer end })
-- Every click ends in Send. Your SERVER must check on every request that the sender is an admin:
-- this file runs on a player's computer, so nothing in it can be trusted or kept secret.
--   overview           -> { online, keys, premium, banned, log = {...}, closed = false }
--   players            -> { { user, name, userId, game, plan, since } }
--   keys               -> { { key, plan, ends, user, note } }                    ends: unix time or "Lifetime"
--   keys.create        { plan, time, amount, note }          -> { "KEY", ... }
--   keys.give          { user, plan, time }                  -> { key = "KEY" }
--   keys.extend        { key, time }        keys.reset { key }  (forgets the PC)        keys.delete { key }
--   announce           { title, text, style, who, duration, user }                 news -> list      news.delete { id }
--   kick               { user, reason, fromGame }
--   ban                { user, reason, time }     unban { user }      bans -> { { user, reason, ends } }
--   loader.close       { closed = true, reason }
--   giveaway.start     { prize, plan, time, winners, endsIn, who }    giveaway.end { id }    giveaways -> list
--   poll.start         { question, options, endsIn, who }             poll.end { id }        polls -> list
--   log                -> { { text, at } }
--   more: people, player, scripts, script.state, script.update, setting, kick.all, keys.everyone, news.edit,
--         giveaway.players / more / remove / delete, poll.delete (see supabase/migrations, function game_admin)
-- To refuse a request, call error("text for the admin", 0) inside Send.
local TIMES = { "24 hours", "48 hours", "1 week", "1 month", "3 months", "Lifetime" }
local ENDS = { "10 minutes", "1 hour", "6 hours", "24 hours", "3 days", "1 week" }
local STAYS = { "Until I remove it", "10 minutes", "1 hour", "6 hours", "24 hours", "3 days", "1 week" }
local LOOKS = { "Info", "Update", "Event", "Gift", "Warning" }
local WHO = { "Everyone", "Free", "Premium" }
local BANS = { "1 hour", "24 hours", "1 week", "1 month", "Forever" }
local function ago(at)
	local s = math.max(0, UI:Now() - (tonumber(at) or 0))
	if s < 60 then return "just now" end
	if s < 3600 then return math.floor(s / 60) .. " min ago" end
	if s < 86400 then return math.floor(s / 3600) .. " h ago" end
	return os.date("%d.%m.%Y", math.floor(tonumber(at) or 0))
end
local function left(ends)
	if type(ends) ~= "number" then return tostring(ends or "Not used yet") end
	local s = ends - UI:Now()
	if s <= 0 then return "Ended" end
	if s < 3600 then return math.ceil(s / 60) .. " min left" end
	if s < 86400 then return math.ceil(s / 3600) .. " h left" end
	return math.ceil(s / 86400) .. " days left"
end

function UI:CreateAdmin(o)
	local win = self:CreateWindow({ Title = "Admin", Subtitle = o.Subtitle or "NexusHub", ConfigFolder = "AdminPanel", DefaultTabs = false, KeyExpires = o.Role or "Owner", Member = "Admin", KeyLabel = "Role", Label = "ADMIN", AutoSave = true, Theme = o.Theme or "Admin", Picture = o.Picture, ToggleKey = o.ToggleKey })
	win.admin = true
	local touch, load = win.Touch, {}
	-- runs one request in the background; done(answer) only after a good answer
	local function send(action, data, done, said)
		task.spawn(function()
			local ok, answer = pcall(o.Send, action, data or {})
			raise()
			if win.dead then return end
			if not ok then
				UI:Notify({ Title = "Did not work", Content = tostring(answer), Duration = 6 })
				return
			end
			if said then UI:Notify({ Title = said, Content = data and (data.user or data.title or data.question or data.prize) or "Done." }) end
			if done then done(answer) end
		end)
	end
	local function reload() if load[win.current] then load[win.current]() end end
	local function act(action, data, said, done) send(action, data, function(a) if done then done(a) end reload() end, said) end
	local function need(v, what)
		if v and v ~= "" then return true end
		UI:Notify({ Title = "Something is missing", Content = what })
		return false
	end

	---- what can be done to one player
	local function kick(user)
		win:Ask({ Title = "Kick " .. user, Danger = true, Button = "Kick", Fields = { { Name = "Reason", Placeholder = "The player will see this" }, { Name = "Remove from", Choices = { "Script", "Script and game" } } }, Callback = function(v)
			act("kick", { user = user, reason = v.Reason, fromGame = v["Remove from"] ~= "Script" }, "Kicked")
		end })
	end
	local function ban(user)
		win:Ask({ Title = "Ban " .. user, Danger = true, Button = "Ban", Fields = { { Name = "Reason", Placeholder = "The player will see this" }, { Name = "How long", Choices = BANS, Default = "24 hours" } }, Callback = function(v)
			act("ban", { user = user, reason = v.Reason, time = v["How long"] }, "Banned")
		end })
	end
	local function give(user)
		win:Ask({ Title = "Give " .. user .. " a key", Button = "Give key", Fields = { { Name = "Type", Choices = { "Free", "Premium" }, Default = "Premium" }, { Name = "How long", Choices = TIMES, Default = "1 week" } }, Callback = function(v)
			act("keys.give", { user = user, plan = v.Type, time = v["How long"] }, "Key sent")
		end })
	end
	local function message(user)
		win:Ask({ Title = "Message to " .. user, Button = "Send", Fields = { { Name = "Title", Default = "Message from admin" }, { Name = "Text", Placeholder = "Only this player will see it" }, { Name = "Show as", Choices = { "Banner", "Big window", "Warning" } } }, Callback = function(v)
			if need(v.Text, "Write the text first.") then act("announce", { user = user, title = v.Title, text = v.Text, style = v["Show as"] == "Warning" and "Warning" or "Info", place = v["Show as"] ~= "Banner" and "window" or "banner", duration = 15 }, "Message sent") end
		end })
	end
	local function byName(title, button, danger, fn)
		win:Ask({ Title = title, Button = button, Danger = danger, Fields = { { Name = "Username", Placeholder = "Exact Roblox name" } }, Callback = function(v)
			if need(v.Username, "Write the Roblox name first.") then fn(v.Username) end
		end })
	end

	local function profile(user)
		send("player", { user = user }, function(d)
			local lines = { d.online and "Online now in " .. tostring(d.game) or d.seen and "Last seen " .. ago(d.seen) .. " in " .. tostring(d.game) or "Not seen lately" }
			if d.banned then lines[#lines + 1] = "Banned" end
			lines[#lines + 1] = "Scripts started: " .. commas(d.loads or 0) .. ", devices: " .. tostring(d.devices or 0) .. ", giveaways joined: " .. tostring(d.joined or 0)
			lines[#lines + 1] = "Country: " .. tostring(d.country or "unknown") .. ", executor: " .. tostring(d.executor or "unknown")
			for _, x in ipairs(d.keys or {}) do lines[#lines + 1] = tostring(x.plan) .. " key, " .. left(x.ends) .. "\n" .. tostring(x.key) end
			if #(d.keys or {}) == 0 then lines[#lines + 1] = "No active key" end
			win:Ask({ Title = user, Text = table.concat(lines, "\n"), Actions = {
				{ "Give key", function() give(user) end }, { "Copy username", function() UI:Notify({ Title = copyText(user) and "Copied" or "Could not copy", Content = user }) end },
				d.banned and { "Unban", function() act("unban", { user = user }, "Unbanned") end } or { "Ban", function() ban(user) end, "bad" },
			} })
		end)
	end

	---- overview
	local T = win:CreateTab({ Name = "Overview", Icon = "layout-grid" })
	local TH = touch and 58 or 84
	T:_top(TH + 18)
	local tile = {}
	for i, x in ipairs({ { "Online now", "users" }, { "Active keys", "key" }, { "Premium", "gem" }, { "Banned", "lock" } }) do
		local f = new("Frame", { Name = "Swatch", BackgroundColor3 = WHITE, Position = UDim2.new((i - 1) / 4, (i - 1) * 4, 0, 0), Size = UDim2.new(0.25, -12, 0, TH) }, T.cols)
		corner(f, 14)
		redFill(win, f, 40, { { 0, i % 2 == 1 and 0.35 or 0.1 }, { 0.5, -0.3 }, { 1, -0.72 } })
		local ic = icon(f, iconId(x[2]), touch and 14 or 18, WHITE, UDim2.new(1, touch and -16 or -24, 0, touch and 16 or 24))
		text(f, x[1], MED, touch and 13 or 15, rgb(255, 222, 214), UDim2.fromOffset(touch and 11 or 16, touch and 7 or 14), UDim2.new(1, -46, 0, 18))
		tile[i] = text(f, "-", HEAVY, touch and 21 or 29, C.Text, UDim2.fromOffset(touch and 11 or 16, touch and 28 or 40), UDim2.new(1, -24, 0, touch and 24 or 32))
	end
	local a = T:CreateSection({ Name = "Quick actions", Side = "Left" })
	a:CreateButton({ Name = "Give a key", Icon = "key", Callback = function() byName("Give a key", "Next", false, give) end })
	a:CreateButton({ Name = "Ban a player", Icon = "lock", Danger = true, Callback = function() byName("Ban a player", "Next", true, ban) end })
	local closed
	closed = a:CreateToggle({ Name = "Close the loader", Desc = "Nobody can start scripts", Icon = "shield", Callback = function(on)
		if not on then act("loader.close", { closed = false }, "Loader is open") return end
		closed:Set(false, true) -- stays off until the admin confirms
		win:Ask({ Title = "Close the loader?", Text = "Everyone who uses it now will be stopped too.", Danger = true, Button = "Close loader", Fields = { { Name = "Message for players", Default = "We are working on an update." } }, Callback = function(v)
			act("loader.close", { closed = true, reason = v["Message for players"] }, "Loader is closed")
		end })
	end })
	table.remove(win.toggles) -- not a running feature
	local site = T:CreateSection({ Name = "Website", Side = "Left" })
	local switches = {}
	for _, x in ipairs({ { "trial_on", "Premium trial for 24h", "Players can try Premium for free", "gem" }, { "shop_open", "Shop", "Players can buy Premium", "shopping-cart" }, { "block_vpn", "Block VPN", "No free keys with a VPN or proxy", "shield" } }) do
		switches[x[1]] = site:CreateToggle({ Name = x[2], Desc = x[3], Icon = x[4], Callback = function(on) act("setting", { name = x[1], on = on }, x[2] .. (on and " is on" or " is off")) end })
		table.remove(win.toggles)
	end
	win:_subtitle()
	local today = T:CreateSection({ Name = "Today", Side = "Right" }):CreateLabel("")
	local games = T:CreateSection({ Name = "Played right now", Side = "Right" }):CreateItems({ Empty = "Nobody is playing.", Max = 8 })
	local recent = T:CreateSection({ Name = "Last actions", Side = "Right" }):CreateItems({ Empty = "No actions yet.", Max = 6 })
	local function logItems(list, max)
		local out = {}
		for i, x in ipairs(list or {}) do if i <= max then out[i] = { Id = i, Title = tostring(x.text), Sub = ago(x.at), Icon = x.icon or "terminal" } end end
		return out
	end
	load[T] = function()
		send("overview", nil, function(d)
			tile[1].Text, tile[2].Text, tile[3].Text, tile[4].Text = commas(d.online or 0), commas(d.keys or 0), commas(d.premium or 0), commas(d.banned or 0)
			closed:Set(d.closed == true, true)
			for name, h in pairs(switches) do if d.settings and d.settings[name] ~= nil then h:Set(d.settings[name], true) end end
			if d.today then today:SetText(commas(d.today.players or 0) .. " players today, " .. commas(d.today.week or 0) .. " in 7 days\n" .. commas(d.today.keys or 0) .. " new keys today", C.Text) end
			local out = {}
			for i, x in ipairs(d.games or {}) do out[i] = { Id = x.game, Title = x.game ~= "" and x.game or "Loader", Icon = "gamepad-2", Tag = commas(x.online), Tone = "good" } end
			games:Set(out)
			recent:Set(logItems(d.log, 6))
		end)
	end

	---- players
	T = win:CreateTab({ Name = "Players", Icon = "users", Desc = "Everyone who has the loader open" })
	local pt = T
	local find = T:CreateSection({ Name = "Find", Side = "Left" })
	local mode = find:CreateDropdown({ Name = "Show", Icon = "users", Options = { "Online now", "Last 60 days" }, Default = "Online now", Callback = function() if load[pt] and win.current == pt then load[pt]() end end })
	local search = find:CreateInput({ Name = "Username", Icon = "search", Placeholder = "Search", Callback = function() if load[pt] then load[pt]() end end })
	local all = T:CreateSection({ Name = "Everyone online", Side = "Left" })
	all:CreateButton({ Name = "Give everyone a key", Desc = "Each player gets their own key", Icon = "gift", Callback = function()
		win:Ask({ Title = "A key for everyone online", Button = "Give keys", Fields = { { Name = "Type", Choices = { "Free", "Premium" } }, { Name = "How long", Choices = TIMES }, { Name = "For", Choices = WHO } }, Callback = function(v)
			act("keys.everyone", { plan = v.Type, time = v["How long"], who = v.For }, nil, function(n) UI:Notify({ Title = "Keys sent", Content = tostring(n) .. (n == 1 and " player" or " players") }) end)
		end })
	end })
	all:CreateButton({ Name = "Kick everyone", Desc = "Admins stay", Icon = "lock", Danger = true, Callback = function()
		win:Ask({ Title = "Kick everyone?", Text = "All scripts stop within half a minute. Players can start them again.", Danger = true, Button = "Kick everyone", Fields = { { Name = "Reason", Placeholder = "Players will see this" }, { Name = "Remove from", Choices = { "Script", "Script and game" } } }, Callback = function(v)
			act("kick.all", { reason = v.Reason, fromGame = v["Remove from"] ~= "Script" }, nil, function(n) UI:Notify({ Title = "Kicked", Content = tostring(n) .. (n == 1 and " player" or " players") }) end)
		end })
	end })
	local box = T:CreateSection({ Name = "Online now", Side = "Left" })
	local online = box:CreateItems({ Empty = "Nobody here.", Max = 100 })
	load[T] = function()
		local past = mode:Get() == "Last 60 days"
		send("people", { search = search:Get() }, function(list)
			local out = {}
			for _, p in ipairs(list) do
				if past or p.online then
					local u = tostring(p.user)
					local acts = { { "Message", function() message(u) end }, { "Give key", function() give(u) end } }
					if p.online then acts[#acts + 1] = { "Kick", function() kick(u) end, "bad" } end
					acts[#acts + 1] = { "Ban", function() ban(u) end, "bad" }
					if touch then table.insert(acts, 1, { "Details", function() profile(u) end }) end
					out[#out + 1] = { Id = u, Title = p.name and p.name ~= u and p.name .. "  @" .. u or u, Sub = (p.game and p.game ~= "" and p.game or "Loader") .. "   ·   " .. (p.online and "online" or ago(p.seen)), User = p.userId, Tag = p.plan, Tone = p.plan == "Free" and "info" or "gold", Actions = acts, Open = not touch and function() profile(u) end or nil }
				end
			end
			box:SetTitle((past and "Last 60 days: " or "Online now: ") .. #out)
			online:Set(out)
		end)
	end

	---- keys
	T = win:CreateTab({ Name = "Keys", Icon = "key" })
	local k = T:CreateSection({ Name = "New keys", Side = "Left" })
	local plan = k:CreateDropdown({ Name = "Type", Icon = "gem", Options = { "Free", "Premium" }, Default = "Premium" })
	local long = k:CreateDropdown({ Name = "How long", Icon = "activity", Options = TIMES, Default = "1 month" })
	local many = k:CreateSlider({ Name = "How many", Icon = "layers", Min = 1, Max = 50, Default = 1 })
	local why = k:CreateInput({ Name = "Note", Icon = "list", Placeholder = "Only for admins" })
	local fresh, made = {}, nil
	local copyAll
	k:CreateButton({ Name = "Generate", Icon = "key", Primary = true, Callback = function()
		act("keys.create", { plan = plan:Get(), time = long:Get(), amount = many:Get(), note = why:Get() }, "Keys are ready", function(list)
			fresh = list
			made:SetText(table.concat(list, "\n"), C.Text)
			made:SetVisible(true)
			copyAll:SetVisible(true)
		end)
	end })
	made = k:CreateLabel("")
	made:SetVisible(false)
	copyAll = k:CreateButton({ Name = "Copy new keys", Icon = "list", Callback = function()
		local all = table.concat(fresh, "\n")
		UI:Notify({ Title = copyText(all) and "Copied" or "Could not copy", Content = #fresh == 1 and "1 key" or #fresh .. " keys" })
	end })
	copyAll:SetVisible(false)
	k:CreateButton({ Name = "Give a key to a player", Icon = "gift", Callback = function() byName("Give a key", "Next", false, give) end })
	local kt, ks = T, T:CreateSection({ Name = "All keys", Side = "Right" })
	local kfind = ks:CreateInput({ Name = "Search", Icon = "search", Placeholder = "Key, player, note", Callback = function() if load[kt] then load[kt]() end end })
	local keys = ks:CreateItems({ Empty = "No keys here." })
	load[T] = function()
		send("keys", { search = kfind:Get() }, function(list)
			local out = {}
			for i, x in ipairs(list) do
				local key = tostring(x.key)
				out[i] = { Id = key, Title = key, Icon = "key", Sub = left(x.ends) .. (x.user and "   ·   " .. x.user or "") .. (x.note and x.note ~= "" and "   ·   " .. x.note or ""), Tag = x.plan, Tone = x.plan == "Free" and "info" or "gold", Open = function()
					win:Ask({ Title = key, Text = tostring(x.plan) .. ", " .. left(x.ends) .. (x.user and ", used by " .. x.user or ", nobody used it yet"), Actions = {
						{ "Copy", function() UI:Notify({ Title = copyText(key) and "Copied" or "Could not copy", Content = key }) end },
						{ "Add time", function() win:Ask({ Title = "Add time", Text = key, Button = "Add", Fields = { { Name = "How long", Choices = TIMES } }, Callback = function(v) act("keys.extend", { key = key, time = v["How long"] }, "Time added") end }) end },
						{ "Reset the PC", function() act("keys.reset", { key = key }, "The key works on a new PC") end },
						{ "Delete", function() win:Ask({ Title = "Delete this key?", Text = key .. " stops working at once.", Danger = true, Button = "Delete", Callback = function() act("keys.delete", { key = key }, "Key deleted") end }) end, "bad" },
					} })
				end }
			end
			keys:Set(out)
		end)
	end

	---- scripts
	T = win:CreateTab({ Name = "Scripts", Icon = "code", Desc = "Offline stops a script for everyone" })
	local scripts = T:CreateSection({ Name = "Your scripts", Side = "Left" }):CreateItems({ Empty = "No scripts yet." })
	local STATE = { working = { "Working", "good" }, updating = { "Updating", "gold" }, offline = { "Offline", "bad" } }
	load[T] = function()
		send("scripts", nil, function(list)
			local out = {}
			for i, x in ipairs(list) do
				local st = STATE[x.state] or STATE.working
				local function set(state) act("script.state", { id = x.id, state = state }, x.name .. ": " .. STATE[state][1]) end
				local acts = {}
				for _, k in ipairs({ "working", "updating", "offline" }) do
					if k ~= x.state then acts[#acts + 1] = { "Set to " .. STATE[k][1], function()
						if k ~= "offline" then return set(k) end
						win:Ask({ Title = "Turn off " .. x.name .. "?", Text = "Nobody can start it until you set it to Working.", Danger = true, Button = "Turn off", Callback = function() set(k) end })
					end, k == "offline" and "bad" or nil } end
				end
				acts[#acts + 1] = { "Show an update to players", function()
					win:Ask({ Title = "Update of " .. x.name, Text = "Players see the update window. The script file itself is changed on the website.", Button = "Send update", Fields = { { Name = "New version", Default = x.version }, { Name = "What changed", Placeholder = "New farm; fixed sell" } }, Callback = function(v)
						if need(v["New version"], "Write the new version.") then act("script.update", { id = x.id, version = v["New version"], changes = v["What changed"] }, "Update sent") end
					end })
				end }
				out[i] = { Id = x.id, Title = x.name, Icon = x.premium and "gem" or "code", Sub = "v" .. tostring(x.version) .. "   ·   " .. commas(x.loads or 0) .. " loads   ·   " .. commas(x.online or 0) .. " online", Tag = x.premiere and "Premiere, " .. left(x.premiere) or st[1], Tone = x.premiere and "info" or st[2], Open = function() win:Ask({ Title = x.name, Text = "Version " .. tostring(x.version) .. ", updated " .. ago(x.updated), Actions = acts }) end }
			end
			scripts:Set(out)
		end)
	end

	---- announcements
	T = win:CreateTab({ Name = "News", Icon = "bell", Title = "Announcements" })
	local n = T:CreateSection({ Name = "New announcement", Side = "Left" })
	local title = n:CreateText({ Name = "Title", Lines = 1, Placeholder = "Short title" })
	local body = n:CreateText({ Name = "Text", Lines = 3, Placeholder = "What should players know?" })
	local stays, count, stay
	local place = n:CreateDropdown({ Name = "Show as", Icon = "layout-grid", Options = { "Banner", "Big window", "Bar that stays" }, Default = "Banner", Callback = function(v)
		if not stay then return end
		stays:SetVisible(v == "Bar that stays") count:SetVisible(v == "Bar that stays") stay:SetVisible(v == "Banner")
	end })
	stays = n:CreateDropdown({ Name = "Stays", Icon = "activity", Options = STAYS, Default = STAYS[1] })
	count = n:CreateToggle({ Name = "Countdown", Desc = "Shows the time left in the bar", Icon = "activity" })
	table.remove(win.toggles)
	win:_subtitle()
	stay = n:CreateSlider({ Name = "Seconds", Icon = "activity", Min = 5, Max = 60, Default = 12 })
	stays:SetVisible(false)
	count:SetVisible(false)
	local style = n:CreateDropdown({ Name = "Look", Icon = "palette", Options = LOOKS, Default = "Info" })
	local link = n:CreateInput({ Name = "Link", Icon = "globe", Placeholder = "Can stay empty" })
	local who = n:CreateDropdown({ Name = "Who sees it", Icon = "users", Options = WHO, Default = "Everyone" })
	local PLACE = { ["Big window"] = "window", ["Bar that stays"] = "bar" }
	n:CreateButton({ Name = "Preview", Icon = "eye", Callback = function()
		local x = { Id = "preview", Title = title:Get() ~= "" and title:Get() or "Title", Text = body:Get() ~= "" and body:Get() or "Your text", Style = style:Get(), Link = link:Get(), Duration = 6 }
		local p = PLACE[place:Get()]
		if p == "window" then return UI:ShowMessage(x) end
		if not p then return UI:ShowAnnouncement(x) end
		x.EndsAt = count:Get() and UI:Now() + 600 or nil
		UI:SetPins({})
		UI:SetPins({ x })
		task.delay(10, function() UI:SetPins({}) end)
	end })
	n:CreateButton({ Name = "Send to players", Icon = "bell", Primary = true, Callback = function()
		if not (need(title:Get(), "Write a title first.") and need(body:Get(), "Write the text first.")) then return end
		local p = PLACE[place:Get()] or "banner"
		if p == "bar" and count:Get() and stays:Get() == STAYS[1] then return need("", "A countdown needs an end. Choose how long the bar stays.") end
		act("announce", { title = title:Get(), text = body:Get(), style = style:Get(), who = who:Get(), duration = stay:Get(), place = p, stays = stays:Get(), countdown = count:Get(), link = link:Get() }, p == "bar" and "The bar is on" or "Sent", function() title:Set("") body:Set("") link:Set("", true) end)
	end })
	local bars = T:CreateSection({ Name = "On the screen now", Side = "Right" }):CreateItems({ Empty = "No bar is on. Choose Bar that stays to add one." })
	local sent = T:CreateSection({ Name = "Sent", Side = "Right" }):CreateItems({ Empty = "Nothing sent yet." })
	load[T] = function()
		send("news", nil, function(list)
			local out, on = {}, {}
			for _, x in ipairs(list) do
				local bar = x.place == "bar"
				if bar and x.live then
					on[#on + 1] = { Id = x.id, Title = x.title, Sub = x.text, Icon = "bell", Tag = x.endsAt and left(x.endsAt) or x.who, Tone = "good", Open = function()
						win:Ask({ Title = x.title, Text = x.text, Actions = {
							{ "Change the text", function() win:Ask({ Title = "Change the bar", Button = "Save", Fields = { { Name = "Title", Default = x.title }, { Name = "Text", Default = x.text } }, Callback = function(v) act("news.edit", { id = x.id, title = v.Title, text = v.Text }, "Saved") end }) end },
							{ "Take it off the screen", function() act("news.delete", { id = x.id }, "The bar is gone") end, "bad" },
						} })
					end }
				else
					out[#out + 1] = { Id = x.id, Title = x.title, Sub = ago(x.at) .. "   ·   " .. (bar and "Bar, ended" or x.place == "window" and "Big window" or "Banner"), Icon = "bell", Tag = x.who, Open = function()
						local acts = { { "Delete", function() act("news.delete", { id = x.id }, "Deleted") end, "bad" } }
						if not bar then table.insert(acts, 1, { "Send again", function() act("announce", { title = x.title, text = x.text, style = x.style, who = x.who, duration = x.duration, place = x.place, link = x.link }, "Sent") end }) end
						win:Ask({ Title = x.title, Text = x.text, Actions = acts })
					end }
				end
			end
			bars:Set(on)
			sent:Set(out)
		end)
	end

	---- giveaways
	T = win:CreateTab({ Name = "Giveaways", Icon = "gift" })
	local g = T:CreateSection({ Name = "New giveaway", Side = "Left" })
	local gp = g:CreateDropdown({ Name = "Prize", Icon = "gem", Options = { "Premium key", "Free key" }, Default = "Premium key" })
	local gt = g:CreateDropdown({ Name = "Key works for", Icon = "key", Options = TIMES, Default = "1 month" })
	local gw = g:CreateSlider({ Name = "Winners", Icon = "trophy", Min = 1, Max = 20, Default = 1 })
	local ge = g:CreateDropdown({ Name = "Ends in", Icon = "activity", Options = ENDS, Default = "24 hours" })
	local gwho = g:CreateDropdown({ Name = "Who can join", Icon = "users", Options = WHO, Default = "Everyone" })
	g:CreateButton({ Name = "Start giveaway", Icon = "gift", Primary = true, Callback = function()
		act("giveaway.start", { prize = gp:Get() .. ", " .. gt:Get(), plan = gp:Get() == "Free key" and "Free" or "Premium", time = gt:Get(), winners = gw:Get(), endsIn = ge:Get(), who = gwho:Get() }, "Giveaway started")
	end })
	local gives = T:CreateSection({ Name = "Giveaways", Side = "Left" }):CreateItems({ Empty = "No giveaways yet." })
	local joinedBox = T:CreateSection({ Name = "Who joined", Side = "Right" })
	local joined, chosen = joinedBox:CreateItems({ Empty = "Nobody joined yet.", Max = 300 }), nil
	local function showJoined(x)
		send("giveaway.players", { id = x.id }, function(list)
			local out = {}
			for i, p in ipairs(list) do
				local u = tostring(p.user)
				out[i] = { Id = u, Title = u, User = p.userId, Sub = (p.at and "Joined " .. ago(p.at) or "Joined") .. (p.online and "   ·   online" or ""), Tag = p.won and "Winner" or nil, Tone = "gold", Open = function()
					local acts = { { "Details", function() profile(u) end }, { "Message", function() message(u) end } }
					if not x.ended then acts[3] = { "Remove from the giveaway", function() act("giveaway.remove", { id = x.id, user = u }, "Removed") end, "bad" } end
					win:Ask({ Title = u, Text = x.prize, Actions = acts })
				end }
			end
			joinedBox:SetTitle("Who joined: " .. x.prize .. " (" .. #out .. ")")
			joined:Set(out)
		end)
	end
	load[T] = function()
		send("giveaways", nil, function(list)
			local out, pick = {}, nil
			for i, x in ipairs(list) do
				if x.id == chosen then pick = x end
				local won = x.winnerNames and table.concat(x.winnerNames, ", ")
				local acts = { { "Show who joined", function() chosen = x.id showJoined(x) end } }
				if x.ended then
					acts[2] = { "Pick one more winner", function() act("giveaway.more", { id = x.id }, nil, function(name) UI:Notify({ Title = "One more winner", Content = tostring(name) }) end) end }
				else
					acts[2] = { "Pick winners now", function() act("giveaway.end", { id = x.id }, "Winners picked") end }
				end
				acts[3] = { "Delete", function() win:Ask({ Title = "Delete this giveaway?", Text = x.ended and "Winners keep their keys." or "Nobody will win it.", Danger = true, Button = "Delete", Callback = function() act("giveaway.delete", { id = x.id }, "Deleted") end }) end, "bad" }
				out[i] = { Id = x.id, Title = x.prize, Icon = "gift", Sub = commas(x.joined or 0) .. " joined   ·   " .. (x.ended and (won and won ~= "" and "Won by " .. won or "No winners") or left(x.endsAt)), Tag = x.ended and "Ended" or "Live", Tone = x.ended and "info" or "good", Open = function()
					win:Ask({ Title = x.prize, Text = commas(x.joined or 0) .. " joined, " .. tostring(x.winners) .. (x.winners == 1 and " winner" or " winners") .. (won and won ~= "" and ": " .. won or ""), Actions = acts })
				end }
			end
			gives:Set(out)
			pick = pick or list[1]
			if pick then showJoined(pick) else joinedBox:SetTitle("Who joined") joined:Set({}) end
		end)
	end

	---- polls
	T = win:CreateTab({ Name = "Polls", Icon = "list" })
	local p = T:CreateSection({ Name = "New poll", Side = "Left" })
	local question, answers = p:CreateText({ Name = "Question", Lines = 2, Placeholder = "What do you want to ask?" }), {}
	for i = 1, 4 do answers[i] = p:CreateInput({ Name = "Answer " .. i, Icon = "list", Placeholder = i > 2 and "Can stay empty" or "Type here" }) end
	local pe = p:CreateDropdown({ Name = "Ends in", Icon = "activity", Options = ENDS, Default = "24 hours" })
	local pwho = p:CreateDropdown({ Name = "Who can vote", Icon = "users", Options = WHO, Default = "Everyone" })
	p:CreateButton({ Name = "Start poll", Icon = "list", Primary = true, Callback = function()
		local list = {}
		for _, x in ipairs(answers) do if x:Get():find("%S") then list[#list + 1] = x:Get() end end
		if not need(question:Get(), "Write the question first.") then return end
		if #list < 2 then need("", "Write at least two answers.") return end
		act("poll.start", { question = question:Get(), options = list, endsIn = pe:Get(), who = pwho:Get() }, "Poll started", function() question:Set("") for _, x in ipairs(answers) do x:Set("", true) end end)
	end })
	local polls = T:CreateSection({ Name = "Results", Side = "Right" })
	local shown, sig, none = {}, nil, polls:CreateLabel({ Text = "No polls yet.", Color = C.SubText })
	load[T] = function()
		send("polls", nil, function(list)
			local s = {}
			for _, x in ipairs(list) do s[#s + 1] = tostring(x.id) .. tostring(x.ended) .. #x.options end
			s = table.concat(s, "|")
			if s ~= sig then
				-- a new or ended poll: build the rows again
				sig = s
				for _, h in ipairs(shown) do h:Destroy() end
				shown = {}
				none:SetVisible(#list == 0)
				for i, x in ipairs(list) do
					if i > 5 then break end
					local head = polls:CreateParagraph({ Title = x.question, Content = "" })
					shown[#shown + 1] = head
					x.bars = {}
					for j, option in ipairs(x.options) do
						local b = polls:CreateProgress({ Name = option, Icon = "list", Below = true })
						shown[#shown + 1], x.bars[j] = b, b
					end
					head.bars = x.bars
					if x.ended then
						shown[#shown + 1] = polls:CreateButton({ Name = "Delete this poll", Icon = "lock", Danger = true, Callback = function() act("poll.delete", { id = x.id }, "Deleted") end })
					else
						shown[#shown + 1] = polls:CreateButton({ Name = "End this poll", Icon = "lock", Danger = true, Callback = function() act("poll.end", { id = x.id }, "Poll ended") end })
					end
				end
			end
			local at = 0
			for _, h in ipairs(shown) do
				if h.bars then
					at = at + 1
					local x, sum = list[at], 0
					for j in ipairs(x.options) do sum = sum + (tonumber(x.votes and x.votes[j]) or 0) end
					h:SetContent((sum == 1 and "1 vote" or commas(sum) .. " votes") .. "   ·   " .. (x.ended and "Ended" or left(x.endsAt)))
					for j, b in ipairs(h.bars) do b:SetMax(math.max(1, sum)) b:Set(tonumber(x.votes and x.votes[j]) or 0) end
				end
			end
		end)
	end

	---- bans
	T = win:CreateTab({ Name = "Bans", Icon = "lock" })
	T:CreateSection({ Name = "Block", Side = "Left" }):CreateButton({ Name = "Ban a player by name", Desc = "Works for players who are offline too", Icon = "lock", Danger = true, Callback = function() byName("Ban a player", "Next", true, ban) end })
	local bans = T:CreateSection({ Name = "Banned players", Side = "Left" }):CreateItems({ Empty = "Nobody is banned." })
	load[T] = function()
		send("bans", nil, function(list)
			local out = {}
			for i, x in ipairs(list) do
				out[i] = { Id = x.user, Title = x.user, User = x.userId, Icon = "lock", Sub = x.reason and x.reason ~= "" and x.reason or "No reason", Tag = type(x.ends) == "number" and left(x.ends) or "Forever", Tone = "bad", Actions = { { "Unban", function() act("unban", { user = x.user }, "Unbanned") end } } }
			end
			bans:Set(out)
		end)
	end

	---- log
	T = win:CreateTab({ Name = "Log", Icon = "terminal", Desc = "Everything admins did" })
	local log = T:CreateSection({ Name = "Actions", Side = "Left" }):CreateItems({ Empty = "No actions yet." })
	load[T] = function() send("log", nil, function(list) log:Set(logItems(list, 60)) end) end
	win:LoadConfig()
	win.SelectTab = function(self, t) Window.SelectTab(self, t) if load[t] then load[t]() end end
	local n_ = 0
	table.insert(win.ticks, function()
		n_ = n_ + 1
		if n_ % (tonumber(o.Every) or 10) == 0 and win.shown and not win.ask then reload() end
	end)
	win:SelectTab(win.tabs[1])
	return win
end

------------------------------------------------ the real server
-- Start it with: loadstring(game:HttpGet("https://nexsushub-scripts.vercel.app/ui/admin.lua?t=" .. os.time()))()
-- Admin keys are made on the website in Admin > Game panel. The server checks the key on every click.
do
	local API = "https://awzhjhdllxdpgjtwrwro.supabase.co/functions/v1/api/admin"
	local ask = request or http_request or (syn and syn.request) or (http and http.request)
	local adminKey = ""
	local function device()
		local id
		pcall(function() id = gethwid and gethwid() end)
		if not id or id == "" then pcall(function() id = game:GetService("RbxAnalyticsService"):GetClientId() end) end
		return tostring(id or "")
	end
	local send
	send = function(action, data)
		if not ask then error("Your executor cannot send requests.", 0) end
		local ok, r = pcall(ask, {
			Url = API, Method = "POST", Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode({ key = adminKey, device = device(), action = action, data = data }),
		})
		local good, answer = pcall(function() return HttpService:JSONDecode(r.Body) end)
		if not ok or not good or type(answer) ~= "table" then error("No connection to the server. Try again.", 0) end
		if answer.error == "Unknown action" then
			-- the panel is newer than the database
			if action ~= "people" then error("Run the new SQL file in Supabase first.", 0) end
			local list = send("players")
			for _, p in ipairs(list) do p.online = true end
			return list
		end
		if not answer.ok then error(tostring(answer.error or "The server refused it."), 0) end
		return answer.answer
	end
	local name = "Admin"
	local function login(key)
		adminKey = (tostring(key):gsub("%s", ""))
		local ok, answer = pcall(send, "login")
		if not ok then return false, tostring(answer) end
		name = type(answer) == "table" and answer.name or name
		return true, "Welcome back"
	end
	local function open()
		-- Right Ctrl, because Right Shift opens the hub
		UI:CreateAdmin({ Send = send, Role = name, Every = 15, ToggleKey = Enum.KeyCode.RightControl })
	end
	-- the key is kept on this device (it works on no other one), so it is typed only once
	local ok, saved = pcall(function() return isfile("NexusHub/nexus_admin_key.txt") and readfile("NexusHub/nexus_admin_key.txt") end)
	if ok and saved and saved ~= "" and login(saved) then open() return UI end
	UI:CreateKey({
		Title = "Admin access", Placeholder = "Your admin key", Label = "ADMIN", Admin = true, Accent = "Crimson", NoLinks = true, KeyFile = "nexus_admin_key", Perks = {},
		EmptyText = "Type your admin key first.", Hint = "Admin keys are made on the website.",
		OnCheckKey = login,
		OnLoad = function()
			task.wait(0.2)
			open()
		end,
	})
end
return UI
