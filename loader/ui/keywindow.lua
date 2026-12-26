-- NEXUSHUB LOADER GUI: the main menu in a small version. Connect your key system at the bottom of this file.
local UI = (function()
-- NEXUSHUB UI v8  (plain Lua 5.1 syntax, PC + mobile)
-- local UI = loadstring(game:HttpGet("RAW LINK TO THIS FILE"))()
-- local Window = UI:CreateWindow({ Title = "Game", Subtitle = "V.01", ConfigFolder = "Game", AutoSave = true })
-- Home is added by CreateWindow; Settings, Themes and Info are added by Window:LoadConfig(),
-- so create your own tabs in between and keep Window:LoadConfig() as the last line.
-- CreateWindow options: Discord, Website, Rules = { ... }, DefaultTabs = false (no built-in tabs),
--   Loadstring = 'loadstring(...)()' (runs the hub again after a rejoin), KeyExpires = unix time
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local LP = Players.LocalPlayer
local ENV = (getgenv and getgenv()) or _G

local UI = { Version = "8.0", Flags = {} }

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
UI.Themes = {
	Nexus = {
		Background = rgb(9, 12, 19), Sidebar = rgb(13, 17, 26), Element = rgb(17, 22, 33), ElementHover = rgb(24, 31, 46),
		Well = rgb(30, 38, 56), Line = rgb(33, 42, 61), Text = rgb(236, 241, 250), SubText = rgb(138, 151, 176),
		Accent = rgb(36, 116, 255), Switch = rgb(36, 116, 255), Glass = 0.04,
	},
	Carbon = {
		Background = rgb(12, 12, 13), Sidebar = rgb(17, 17, 18), Element = rgb(22, 22, 24), ElementHover = rgb(31, 31, 34),
		Well = rgb(40, 40, 44), Line = rgb(44, 44, 48), Text = rgb(242, 242, 244), SubText = rgb(152, 152, 160),
		Accent = rgb(64, 136, 255), Switch = rgb(64, 136, 255), Glass = 0.04,
	},
	Ice = {
		Background = rgb(12, 26, 42), Sidebar = rgb(15, 32, 51), Element = rgb(20, 41, 64), ElementHover = rgb(27, 52, 80),
		Well = rgb(34, 64, 97), Line = rgb(38, 69, 102), Text = rgb(233, 245, 255), SubText = rgb(143, 176, 206),
		Accent = rgb(72, 178, 255), Switch = rgb(72, 178, 255), Glass = 0.12,
	},
	Light = {
		Background = rgb(240, 243, 249), Sidebar = rgb(250, 251, 254), Element = rgb(255, 255, 255), ElementHover = rgb(241, 245, 252),
		Well = rgb(223, 229, 240), Line = rgb(221, 227, 238), Text = rgb(20, 27, 41), SubText = rgb(96, 108, 132),
		Accent = rgb(13, 98, 250), Switch = rgb(13, 98, 250), Glass = 0,
	},
}
UI.Themes.Dark = UI.Themes.Nexus
UI.Themes.Midnight = UI.Themes.Nexus
local function tinted(accent, second, extra)
	local h = accent:ToHSV()
	local function c(sat, v) return Color3.fromHSV(h, sat, v) end
	return {
		Background = c(0.45, 0.07), Sidebar = c(0.42, 0.095), Element = c(0.4, 0.125), ElementHover = c(0.4, 0.175),
		Well = c(0.36, 0.22), Line = c(0.38, 0.24), Text = c(0.03, 0.98), SubText = c(0.18, 0.68),
		Accent = accent, Switch = accent, Accent2 = second, Glass = 0.04,
		Snow = extra == "snow", Rainbow = extra == "rainbow",
	}
end
UI.Themes.Nexus.Accent2 = rgb(96, 60, 255)
UI.Themes.Ice.Accent2 = rgb(120, 230, 255)
UI.Themes.Ocean = tinted(rgb(0, 150, 220), rgb(0, 210, 170))
UI.Themes.Cyber = tinted(rgb(0, 186, 222), rgb(255, 40, 170))
UI.Themes.Aurora = tinted(rgb(24, 190, 160), rgb(130, 80, 255))
UI.Themes.Mint = tinted(rgb(62, 200, 160), rgb(120, 235, 190))
UI.Themes.Emerald = tinted(rgb(26, 188, 120), rgb(10, 120, 110))
UI.Themes.Toxic = tinted(rgb(118, 200, 24), rgb(220, 230, 30))
UI.Themes.Gold = tinted(rgb(235, 165, 40), rgb(255, 215, 110))
UI.Themes.Sunset = tinted(rgb(255, 122, 60), rgb(240, 50, 140))
UI.Themes.Lava = tinted(rgb(240, 62, 30), rgb(255, 160, 20))
UI.Themes.Crimson = tinted(rgb(240, 58, 80), rgb(140, 14, 50))
UI.Themes.Cherry = tinted(rgb(226, 40, 110), rgb(255, 120, 150))
UI.Themes.Sakura = tinted(rgb(246, 124, 176), rgb(190, 130, 255))
UI.Themes.Galaxy = tinted(rgb(128, 72, 255), rgb(240, 70, 200))
UI.Themes.Violet = tinted(rgb(146, 92, 255), rgb(90, 60, 220))
UI.Themes.Royal = tinted(rgb(84, 88, 240), rgb(240, 180, 60))
UI.Themes.Christmas = tinted(rgb(222, 48, 58), rgb(30, 170, 90), "snow")
UI.Themes.Frost = tinted(rgb(96, 170, 240), rgb(210, 240, 255), "snow")
UI.Themes.Mono = tinted(rgb(150, 154, 166), rgb(220, 222, 230))
for _, k in ipairs({ "Background", "Sidebar", "Element", "ElementHover", "Well", "Line" }) do UI.Themes.Mono[k] = UI.Themes.Carbon[k] end
UI.Themes.Rainbow = tinted(rgb(110, 120, 255), rgb(255, 90, 180), "rainbow")
UI.Themes.Custom = tinted(rgb(36, 200, 255), rgb(120, 90, 255))
local THEME_NAMES = {
	"Nexus", "Ice", "Ocean", "Cyber", "Aurora", "Mint", "Emerald", "Toxic", "Gold", "Sunset", "Lava", "Crimson",
	"Cherry", "Sakura", "Galaxy", "Violet", "Royal", "Christmas", "Frost", "Carbon", "Mono", "Light", "Rainbow", "Custom",
}

-- Lucide icons uploaded to Roblox
local ICONS = {
	["activity"] = 10709752035, ["arrow-up"] = 10709768939, ["axe"] = 10709769508, ["bell"] = 10709775704,
	["bomb"] = 10709781460, ["bot"] = 10709782230, ["box"] = 10709782497, ["bug"] = 10709782845,
	["camera"] = 10709789686, ["car"] = 10709789810, ["chevrons-up"] = 10709797622, ["code"] = 10709810463,
	["coins"] = 10709811110, ["crosshair"] = 10709818534, ["eye"] = 10723346959, ["flag"] = 10723375890,
	["flame"] = 10723376114, ["gamepad-2"] = 10723395215, ["gauge"] = 10723395708, ["gem"] = 10723396000,
	["gift"] = 10723396402, ["globe"] = 10723404337, ["hand"] = 10723405649, ["heart"] = 10723406885,
	["home"] = 10723407389, ["info"] = 10723415903, ["key"] = 10723416652, ["layers"] = 10723424505,
	["layout-grid"] = 10723424838, ["list"] = 10723433811, ["lock"] = 10723434711, ["map"] = 10734886202,
	["map-pin"] = 10734886004, ["moon"] = 10734897102, ["mouse-pointer-2"] = 10734898194, ["move"] = 10734900011,
	["music"] = 10734905958, ["navigation"] = 10734906744, ["package"] = 10734909540, ["palette"] = 10734910430,
	["person-standing"] = 10734920149, ["plane"] = 10734922971, ["rocket"] = 10734934585, ["scan"] = 10734942565,
	["search"] = 10734943674, ["settings"] = 10734950309, ["shield"] = 10734951847, ["shopping-cart"] = 10734952479,
	["skull"] = 10734962068, ["sprout"] = 10734965572, ["star"] = 10734966248, ["sun"] = 10734974297,
	["sword"] = 10734975486, ["swords"] = 10734975692, ["target"] = 10734977012, ["terminal"] = 10734982144,
	["trophy"] = 10747363809, ["user"] = 10747373176, ["users"] = 10747373426, ["wind"] = 10747382750,
	["wrench"] = 10747383470,
}
local function iconId(v)
	if type(v) == "number" then return "rbxassetid://" .. v end
	if type(v) ~= "string" then return nil end
	if v:find("rbx", 1, true) == 1 then return v end
	local id = ICONS[(v:gsub("^lucide%-", ""))]
	return id and ("rbxassetid://" .. id) or nil
end

local REG, MED, BOLD = Enum.Font.BuilderSans, Enum.Font.BuilderSansMedium, Enum.Font.BuilderSansBold
local LEFT, CUT, AUTOY = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd, Enum.AutomaticSize.Y
local ORDER = Enum.SortOrder.LayoutOrder

---------------------------------------------------------------- helpers
local function new(class, props, parent)
	local i = Instance.new(class)
	if i:IsA("GuiObject") then i.BorderSizePixel = 0 end
	for k, v in pairs(props or {}) do i[k] = v end
	if parent then i.Parent = parent end
	return i
end
local function clear(class, props, parent)
	props.BackgroundTransparency = 1
	return new(class, props, parent)
end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local function pad(p, l, r, t, b)
	return new("UIPadding", { PaddingLeft = UDim.new(0, l), PaddingRight = UDim.new(0, r), PaddingTop = UDim.new(0, t or 0), PaddingBottom = UDim.new(0, b or 0) }, p)
end
local function vlist(p, gap) return new("UIListLayout", { Padding = UDim.new(0, gap or 0), SortOrder = ORDER }, p) end
local fxOn, currentScale = true, nil
local BACK, SINE, LINEAR = Enum.EasingStyle.Back, Enum.EasingStyle.Sine, Enum.EasingStyle.Linear
local WHITE = Color3.new(1, 1, 1)
local function tw(i, t, props, style)
	TweenService:Create(i, TweenInfo.new(fxOn and t or 0, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props):Play()
end
-- an endless tween; it only plays while its owner (tab or window) is on screen
local function loop(owner, inst, time_, style, reverses, delay_, props)
	table.insert(owner.loops, TweenService:Create(inst, TweenInfo.new(time_, style, Enum.EasingDirection.InOut, -1, reverses, delay_), props))
end
local function playLoops(owner, on)
	for _, t in ipairs(owner.loops) do if on then t:Play() else t:Pause() end end
end
-- game code can lower the thread's permissions; menu calls raise them again
local setIdentity = setthreadidentity or set_thread_identity or setidentity or (syn and syn.set_thread_identity)
local function raise() if setIdentity then pcall(setIdentity, 8) end end
local function raised(f) return function(...) raise() return f(...) end end
local function handle(fields)
	local methods = {}
	return setmetatable(fields, { __index = methods, __newindex = function(t, k, v)
		if type(v) == "function" and k:sub(1, 1) ~= "_" then methods[k] = raised(v) else rawset(t, k, v) end
	end })
end
local function fire(fn, ...)
	if type(fn) ~= "function" then return end
	local n, args = select("#", ...), { ... }
	task.spawn(function()
		local ok, err = pcall(function() fn(unpack(args, 1, n)) end)
		if not ok then warn("[NEXUSHUB] " .. tostring(err)) end
	end)
end
local function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function isMove(i)
	return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end
-- light wave from the place you press
local function ripple(btn, win)
	btn.ClipsDescendants = true
	btn.InputBegan:Connect(function(i)
		if not fxOn or not isPress(i) then return end
		local sc = currentScale and currentScale() or 1
		local w = btn.AbsoluteSize.X / sc
		local c = new("Frame", { ZIndex = 0, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = win.theme.Accent, BackgroundTransparency = 0.6, Size = UDim2.fromOffset(8, 8),
			Position = UDim2.fromOffset((i.Position.X - btn.AbsolutePosition.X) / sc, (i.Position.Y - btn.AbsolutePosition.Y) / sc) }, btn)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, c)
		tw(c, 0.6, { Size = UDim2.fromOffset(w * 2, w * 2), BackgroundTransparency = 1 })
		task.delay(0.62, function() c:Destroy() end)
	end)
end
local function toHex(c)
	return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
local function fromHex(s)
	s = tostring(s):gsub("[^%x]", "")
	if #s ~= 6 then return nil end
	return rgb(tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16))
end
local function commas(n, dec)
	local s = string.format("%." .. (dec or 0) .. "f", n)
	local sign, int, frac = s:match("^(%-?)(%d+)(.*)$")
	if not int then return s end
	int = int:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return sign .. int .. frac
end
local function screenGui(name, order)
	local g = new("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	pcall(function() g.Parent = (gethui and gethui()) or CoreGui end)
	if not g.Parent then g.Parent = LP:WaitForChild("PlayerGui") end
	return g
end

local TextService = game:GetService("TextService")
local function grow(t, extra, side)
	t.AutomaticSize = Enum.AutomaticSize.None
	local function fit()
		local w = t.Parent and t.AbsoluteSize.X or 0
		if w < 40 then return end
		local sc = t:FindFirstAncestorOfClass("Frame") and currentScale and currentScale() or 1
		local size = TextService:GetTextSize(t.Text, t.TextSize, t.Font, Vector2.new(w / sc - side, 10000))
		t.Size = UDim2.new(1, 0, 0, math.ceil(size.Y) + extra)
	end
	t:GetPropertyChangedSignal("Text"):Connect(fit)
	t:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return t
end

---------------------------------------------------------------- logo
local EMBLEM = [==[
iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAMAAABiM0N1AAAAYFBMVEUNYvoVZfcKYfsIX/zn6/L4+PsA//9mn/GprPe0tLS16/9QfucAP78Af39/f38/P/8z
mf9VVaqq/6oAAAD9/P3+/v4HY/0FWvwDVvwAAP/7+/wAfv/6+/z5+v0AP/8TZvmFq9BXAAAAIHRSTlNeG57OG18BDwQDBxkEAgIEBQMDAPwC+vgIAc8CrY8E
LpdIVG0AAANnSURBVHja7ZfbkqIwEIZzQJjRmT01MYlBfP+33O4OwQSCo+5WbdWWfWEh4kef0vkj4C+ZeIFeoH8L8j6g+T8DBTeGdBmvngB5N8YL56R0ki6e
AHnnmCGU0vZ4PFqthIPwKCi4CNHHwgT6JB5xBhMrhYpukBHQ2kgS92Pw44IUJaSbb150JN3tEWHQGfRE8teRLKCLTk/B3QXygTHqEms19w7VS9wP8i3GJJSg
dhmdL7PvZR1kkl1vMUaQMyH4VRlBfuFRRpKMwZqZ9WucF0dKtlyCmmSQnj4cpCRn6u9zoKhsCoIovGhO/WS7SDJdd6BM8O/nYbJdcrhtJXeSgHEL1J85vH2H
T6fMnK6/TaCRimaP+qeHEmSuoH5o+PEsWStQgAun+rJYIiUokbZB/iPQGsEMObgF6k+mJC1BMnajltRcOcjDewHqT6VPC9A4dTVPkUX5S49i8bZAIyXIxgTB
7dCWpAKUOFh5uAeUGmoJchAnSOJsgIZhRcKPDNQxh/wJcBNkMtL5G5Fy0C7MnBFug8CcFw2VgYb9nOexukF6eJs9MpCTiDODzn7qn5yz7ZGBXdlQCbTDP/GK
l+BgC/QrAxWknqI7zRweZRCqez/GZebOZlBJ2nHa0LU3FcNaDF0xD9Sugzy0OFYKEg6kBjraNjCssa5GWsA5aBagNQkHoY5hubqsaXG+w6eBfQkqRx01dBfd
cW1dH/nghPTZ3xJosWrO6LgWZlto4Xy7YA0qILo3FK3Z4A6xA1MFIYeHXA1EPpVNjrUc6iDcLbWkjaIof7Zn5k1+as7Z8C9BuDcJrkId5DsoGqrfAmFg1vGW
Y65rbX6yxTd0+wWpCvLeWRXbaw0KrGYOsilJVRCNcMEqCn/d9xmI5aJUSq5as+6R01bG9YceDSc2rG8YWaFpwXpkuQvXciSsdfC5lCtI/oZyEd3xbWqDuaHq
5VfWylls0KJ/+9GxmNFHkmjzonrHRpysqYE+tLUCuI/ioaCFSbtSVPmsMLfPIs6iSab4JKx44oiVKjLvaz23AFlFagqbhpSrZcxHFMT3n46waGyazLJotkpA
ZeJ8dcwStjTNUtr5R89rQaqcouT36cjxKIikjYqxoaynfhrD8ydI6RwfvNaK/CGQC+lAF56kzB75NvjnGa9z/wv0H4N+A9vrfjNT1ykaAAAAAElFTkSuQmCC
]==]
local function decode64(s)
	local chars, map = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", {}
	for i = 1, 64 do map[chars:sub(i, i)] = i - 1 end
	local out, acc, bits = {}, 0, 0
	for i = 1, #s do
		local v = map[s:sub(i, i)]
		if v then
			acc = acc * 64 + v
			bits = bits + 6
			if bits >= 8 then
				bits = bits - 8
				local b = math.floor(acc / 2 ^ bits)
				acc = acc - b * 2 ^ bits
				out[#out + 1] = string.char(b)
			end
		end
	end
	return table.concat(out)
end
local emblemAsset
do
	local ok, res = pcall(function()
		local path = "NexusHub/emblem_v1.png"
		if not isfile(path) then
			local bytes = decode64(EMBLEM)
			local a, b = 1, 0
			for i = 1, #bytes do a = (a + bytes:byte(i)) % 65521 b = (b + a) % 65521 end
			assert(#bytes == 1080 and b * 65536 + a == 2301428026, "emblem data damaged")
			if not isfolder("NexusHub") then makefolder("NexusHub") end
			writefile(path, bytes)
		end
		return getcustomasset(path)
	end)
	if ok then emblemAsset = res else UI.EmblemError = tostring(res) end
end
local function emblem(parent, size)
	if emblemAsset then
		return clear("ImageLabel", { Name = "Emblem", Image = emblemAsset, Size = UDim2.fromOffset(size, size) }, parent)
	end
	local t = new("TextLabel", { Name = "Emblem", BackgroundColor3 = UI.Themes.Nexus.Accent, Text = "N", TextColor3 = Color3.new(1, 1, 1), Font = BOLD, TextSize = size * 0.7, Size = UDim2.fromOffset(size, size) }, parent)
	corner(t, size)
	return t
end

---------------------------------------------------------------- notifications
local noteGui, noteList, notes = nil, nil, {}
local currentTheme = UI.Themes.Nexus
function UI:Notify(o)
	o = o or {}
	local T = currentTheme
	if not noteGui or not noteGui.Parent then
		noteGui = screenGui("NexusHubNotify", 10001)
		noteList = clear("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Size = UDim2.new(0, 280, 1, -32) }, noteGui)
		vlist(noteList, 8).VerticalAlignment = Enum.VerticalAlignment.Bottom
	end
	local f = new("Frame", { BackgroundColor3 = T.Element, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTOY }, noteList)
	corner(f, 10)
	new("UIStroke", { Color = T.Line }, f)
	pad(f, 46, 12, 11, 11)
	vlist(f, 2)
	local holder = clear("Frame", { Size = UDim2.new(1, 0, 0, 17), LayoutOrder = 1 }, f)
	emblem(holder, 22).Position = UDim2.fromOffset(-34, 2)
	clear("TextLabel", { Size = UDim2.fromScale(1, 1), Text = tostring(o.Title or "NEXUSHUB"), Font = BOLD, TextSize = 16, TextColor3 = T.Text, TextXAlignment = LEFT, TextTruncate = CUT }, holder)
	clear("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTOY, LayoutOrder = 2, Text = tostring(o.Content or ""), Font = REG, TextSize = 15, TextColor3 = T.SubText, TextWrapped = true, TextXAlignment = LEFT }, f)
	local life = tonumber(o.Duration) or 4
	local line = new("Frame", { BackgroundColor3 = T.Accent, Size = UDim2.new(1, 0, 0, 2), LayoutOrder = 3 }, f)
	corner(line, 1)
	TweenService:Create(line, TweenInfo.new(life, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()
	local sc = new("UIScale", { Scale = 0.85 }, f)
	tw(sc, 0.25, { Scale = 1 })
	table.insert(notes, f)
	while #notes > 5 do table.remove(notes, 1):Destroy() end
	task.delay(tonumber(o.Duration) or 4, function()
		for i, n in ipairs(notes) do if n == f then table.remove(notes, i) break end end
		f:Destroy()
	end)
end

---------------------------------------------------------------- cards and rows
local Elements = {}
Elements.__index = Elements

local function makeCard(tab, title, o)
	local win = tab.Window
	tab.cardCount = tab.cardCount + 1
	local g = { Window = win, Tab = tab, rows = {}, title = string.lower(title or "") }
	local side = o.Side
	if side ~= "Left" and side ~= "Right" then side = (tab.sides.Left <= tab.sides.Right) and "Left" or "Right" end
	tab.sides[side] = tab.sides[side] + 1
	g.side = side
	g.Frame = new("Frame", { Name = "Card", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTOY, LayoutOrder = tab.cardCount })
	corner(g.Frame, 10)
	g.Frame.BackgroundTransparency = 1
	vlist(g.Frame)
	g.Body = clear("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTOY, LayoutOrder = 2 }, g.Frame)
	vlist(g.Body, 6)
	if title and title ~= "" then
		local head = clear("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1 }, g.Frame)
		local ic, x = iconId(o.Icon), 2
		if ic then
			win:_bind(clear("ImageLabel", { Image = ic, Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 2, 0.5, -8) }, head), "ImageColor3", "Accent")
			x = 26
		end
		g.HeadLabel = clear("TextLabel", { Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x - 34, 1, 0), Text = title, Font = BOLD, TextSize = 16, TextXAlignment = LEFT, TextTruncate = CUT }, head)
		win:_bind(g.HeadLabel, "TextColor3", "Text")
		local ray = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = WHITE, Size = UDim2.new(1, -x - 60, 0, 1) }, head)
		local rayg = new("UIGradient", { Transparency = NumberSequence.new(0.35, 1) }, ray)
		win:_grad(function(t) rayg.Color = ColorSequence.new(t.Accent, t.Accent2) end)
		local function place()
			local w = g.HeadLabel.TextBounds.X / (currentScale and currentScale() or 1)
			ray.Position = UDim2.new(0, x + w + 12, 0.5, 1)
			ray.Size = UDim2.new(1, -x - w - 46, 0, 1)
		end
		g.HeadLabel:GetPropertyChangedSignal("TextBounds"):Connect(place)
		place()
		local ch = clear("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(18, 18), Text = "›", Rotation = 90, Font = MED, TextSize = 20 }, head)
		win:_bind(ch, "TextColor3", "SubText")
		head.Activated:Connect(function()
			g.Body.Visible = not g.Body.Visible
			tw(ch, 0.2, { Rotation = g.Body.Visible and 90 or 0 })
		end)
	end
	function g.refresh()
		local any = false
		for _, h in ipairs(g.rows) do
			local vis = h._shown and h._match
			h._outer.Visible = vis
			if h._line then h._line.Visible = h._keep == true end
			if vis then any = true end
		end
		g.Frame.Visible = any or #g.rows == 0
		return any
	end
	table.insert(tab.cards, g)
	tab:_relayout()
	return g
end

function Elements:_group()
	if not self._card then self._card = makeCard(self, nil, {}) end
	return self._card
end

local AUTO_ICONS = {
	{ "battle", "swords" }, { "fight", "swords" }, { "abilit", "flame" }, { "speed", "wind" }, { "revive", "heart" }, { "zone", "map-pin" }, { "place", "layout-grid" },
	{ "lucky", "gem" }, { "roll", "star" }, { "rarity", "gem" }, { "cash", "coins" }, { "sell", "coins" }, { "buy", "shopping-cart" }, { "shop", "shopping-cart" },
	{ "tree", "sprout" }, { "rebirth", "rocket" }, { "expand", "move" }, { "fuse", "layers" }, { "upgrade", "chevrons-up" }, { "spin", "trophy" }, { "snow", "gift" },
	{ "event", "gift" }, { "package", "package" }, { "drop", "package" }, { "collect", "package" }, { "claim", "gift" }, { "afk", "moon" }, { "rejoin", "globe" },
	{ "delay", "gauge" }, { "size", "scan" }, { "key", "key" }, { "animation", "activity" }, { "colo", "palette" }, { "config", "list" }, { "equip", "shield" },
	{ "train", "activity" }, { "esp", "eye" }, { "aim", "crosshair" }, { "fly", "plane" }, { "walk", "person-standing" }, { "jump", "arrow-up" }, { "teleport", "navigation" },
	{ "pet", "heart" }, { "egg", "box" }, { "item", "box" }, { "everything", "list" }, { "auto", "bot" },
}
local function autoIcon(o)
	if o.Icon then return iconId(o.Icon) end
	local n = string.lower(tostring(o.Name or ""))
	for _, p in ipairs(AUTO_ICONS) do if string.find(n, p[1], 1, true) then return iconId(p[2]) end end
	return iconId("settings")
end
-- white or dark, whichever reads better on the accent colour
local function onAccent(t)
	local c = t.Accent
	return (c.R * 0.3 + c.G * 0.59 + c.B * 0.11) > 0.66 and rgb(14, 18, 26) or WHITE
end

-- one row; o.Desc is an optional second line
local function makeRow(host, o, height, clickable, rightWidth, withIcon)
	local g = host:_group()
	local win = g.Window
	local h = handle({ _shown = true, _match = true, _win = win, _group = g })
	local desc = o.Desc or o.Description
	height = height + (desc and 14 or 0) + (win.Touch and 4 or 0)
	local lx = withIcon and 45 or 11
	rightWidth = 22 + (rightWidth or 0) + (withIcon and 34 or 0)
	g.rowCount = (g.rowCount or 0) + 1
	h._outer = clear("Frame", { Name = tostring(o.Name or "Row"), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTOY, LayoutOrder = g.rowCount }, g.Body)
	vlist(h._outer)
	h._outer.BackgroundTransparency = 0
	corner(h._outer, 9)
	win:_bind(h._outer, "BackgroundColor3", "Element")
	h._stroke = win:_bind(new("UIStroke", {}, h._outer), "Color", "Line")
	h._head = clear("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, height), LayoutOrder = 1 }, h._outer)
	corner(h._head, 9)
	win:_bind(h._head, "BackgroundColor3", "ElementHover")
	h._line = new("Frame", { Position = UDim2.fromOffset(11, 0), Size = UDim2.new(1, -22, 0, 1) }, h._head)
	win:_bind(h._line, "BackgroundColor3", "Line")
	if clickable then
		h._head.MouseEnter:Connect(function()
			tw(h._head, 0.15, { BackgroundTransparency = h._on and 0.75 or 0 })
			tw(h._stroke, 0.15, { Color = win.theme.Accent, Transparency = 0.25 })
		end)
		h._head.MouseLeave:Connect(function()
			tw(h._head, 0.3, { BackgroundTransparency = 1 })
			tw(h._stroke, 0.3, { Color = h._on and win.theme.Accent or win.theme.Line, Transparency = h._on and 0.4 or 0 })
		end)
		ripple(h._head, win)
	end
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(208, 211, 220)) }, h._outer)
	h._outer.BackgroundTransparency = 0.1
	if withIcon then
		h._ict = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 24, 0.5, 0), Size = UDim2.fromOffset(27, 27) }, h._head)
		corner(h._ict, 8)
		win:_bind(h._ict, "BackgroundColor3", "Active")
		h._ici = clear("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(15, 15), Image = autoIcon(o) }, h._ict)
		win:_bind(h._ici, "ImageColor3", "Accent")
		if clickable then
			h._head.MouseEnter:Connect(function() tw(h._ici, 0.3, { Size = UDim2.fromOffset(19, 19) }, BACK) end)
			h._head.MouseLeave:Connect(function() tw(h._ici, 0.25, { Size = UDim2.fromOffset(15, 15) }) end)
		end
	end
	if o.Name then
		h._label = clear("TextLabel", {
			Position = UDim2.fromOffset(lx, desc and 6 or 0), Size = UDim2.new(1, -rightWidth, desc and 0 or 1, desc and 20 or 0),
			Text = tostring(o.Name), Font = MED, TextSize = 16, TextXAlignment = LEFT, TextTruncate = CUT,
		}, h._head)
		win:_bind(h._label, "TextColor3", "Text")
	end
	if desc then
		win:_bind(clear("TextLabel", { Position = UDim2.fromOffset(lx, 26), Size = UDim2.new(1, -rightWidth, 0, 18), Text = tostring(desc), Font = REG, TextSize = 14, TextXAlignment = LEFT, TextTruncate = CUT }, h._head), "TextColor3", "SubText")
	end
	h._search = string.lower(tostring(o.Name or o.Text or o.Title or "") .. " " .. tostring(desc or ""))
	function h:SetText(t)
		if self._label then self._label.Text = tostring(t) end
		self._search = string.lower(tostring(t))
	end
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
	if o.Flag then
		h._flag = o.Flag
		UI.Flags[o.Flag] = h
		h._win.flags[o.Flag] = h
	end
	return h
end

-- the control on the right side of a row
local function box(h, class, width, height, props)
	props.AnchorPoint = Vector2.new(1, 0.5)
	props.Position = UDim2.new(1, -11, 0.5, 0)
	props.Size = UDim2.fromOffset(width, height)
	props.Font = MED
	local b = new(class, props, h._head)
	corner(b, 7)
	h._win:_bind(b, "BackgroundColor3", "Well")
	h._win:_bind(b, "TextColor3", "Text")
	return b
end

---------------------------------------------------------------- elements
-- CreateButton({ Name, Desc, Icon, Danger = true for red, Callback })
function Elements:CreateButton(o)
	local h = makeRow(self, o, 42, true, 60)
	local win, over = h._win, false
	local chip = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.fromOffset(38, 26) }, h._head)
	corner(chip, 8)
	local edge = new("UIStroke", { Transparency = 0.45 }, chip)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(190, 195, 210)) }, chip)
	local size = UDim2.fromOffset(15, 15)
	local ic = clear("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = size, Image = iconId(o.Icon) or iconId("arrow-up"), Rotation = iconId(o.Icon) and 0 or 90 }, chip)
	local function paint(t)
		local c = o.Danger and rgb(236, 66, 82) or win.theme.Accent
		tw(chip, t, { BackgroundColor3 = over and c or win.theme.Element:Lerp(c, 0.2), Size = UDim2.fromOffset(over and 48 or 38, 26) })
		tw(ic, t, { ImageColor3 = over and WHITE or c })
		edge.Color = c
	end
	win:_onTheme(function() paint(0) end)
	h._head.MouseEnter:Connect(function() over = true paint(0.2) end)
	h._head.MouseLeave:Connect(function() over = false paint(0.3) end)
	function h:Fire() fire(o.Callback) end
	h._head.Activated:Connect(function()
		if fxOn then
			chip.Size = UDim2.fromOffset(30, 20)
			tw(chip, 0.4, { Size = UDim2.fromOffset(over and 48 or 38, 26) }, BACK)
			ic.Size = UDim2.fromOffset(7, 7)
			tw(ic, 0.45, { Size = size }, BACK)
		end
		h:Fire()
	end)
	return h
end

function Elements:CreateToggle(o)
	local h = makeRow(self, o, 44, true, 50, true)
	local win, value, run = h._win, false, 0
	local track = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -11, 0.5, 0), Size = UDim2.fromOffset(38, 22) }, h._head)
	corner(track, 11)
	h._track = track
	local halo = win:_bind(new("UIStroke", { Thickness = 3, Transparency = 1 }, track), "Color", "Accent")
	local knob = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.new(1, 1, 1) }, track)
	corner(knob, 8)
	local function paint(t)
		tw(track, t, { BackgroundColor3 = value and win.theme.Switch or win.theme.Well })
		h._on = value
		tw(h._ict, t, { BackgroundColor3 = value and win.theme.Accent or win.theme.Active })
		tw(h._ici, t, { ImageColor3 = value and onAccent(win.theme) or win.theme.Accent })
		if t > 0 and fxOn then
			h._ict.Size = UDim2.fromOffset(19, 19)
			tw(h._ict, 0.45, { Size = UDim2.fromOffset(27, 27) }, BACK)
			h._ici.Rotation = value and -50 or 30
			tw(h._ici, 0.5, { Rotation = 0 }, BACK)
		end
		tw(halo, t, { Transparency = value and 0.72 or 1 })
		tw(knob, t > 0 and 0.35 or 0, { Position = UDim2.new(0, value and 19 or 3, 0.5, 0) }, BACK)
		if t > 0 and fxOn then
			knob.Size = UDim2.fromOffset(21, 13)
			tw(knob, 0.4, { Size = UDim2.fromOffset(16, 16) }, BACK)
			h._stroke.Thickness = value and 3.5 or 1
			tw(h._stroke, 0.55, { Thickness = 1 })
		end
		tw(h._outer, t, { BackgroundColor3 = value and win.theme.Active or win.theme.Element })
		h._stroke.Color = value and win.theme.Accent or win.theme.Line
		h._stroke.Transparency = value and 0.4 or 0
		if h._mirror then h._mirror(value) end
	end
	win:_onTheme(function() paint(0) end)
	function h:Get() return value end
	function h:Set(v, silent)
		v = v and true or false
		if v == value then return end
		value = v
		run = run + 1
		local mine = run
		paint(0.18)
		win:_changed()
		if not silent then
			fire(o.Callback, value, function() return value and run == mine and not win.dead end)
		end
	end
	h._off = function() h:Set(false) end
	table.insert(win.toggles, h)
	h._name = tostring(o.Name or "Toggle")
	local held = 0
	h._head.Activated:Connect(function() if os.clock() - held > 0.4 then h:Set(not value) end end)
	h._head.MouseButton2Click:Connect(function() win:Pin(h) end)
	h._head.TouchLongPress:Connect(function(_, state)
		held = os.clock()
		if state == Enum.UserInputState.Begin then win:Pin(h) end
	end)
	if o.Default == true then h:Set(true) end
	return flag(h, o)
end

function Elements:CreateSlider(o)
	local h = makeRow(self, o, 44, false, 190, true)
	local win = h._win
	local min, max, step = o.Min or 0, o.Max or 100, o.Step or 1
	local value = min - 1
	local vb = box(h, "TextBox", 62, 26, { TextSize = 14, Text = "", ClearTextOnFocus = true })
	local hit = clear("TextButton", { Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -84, 0.5, 0), Size = UDim2.fromOffset(108, 30) }, h._head)
	local track = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 5) }, hit)
	corner(track, 3)
	win:_bind(track, "BackgroundColor3", "Well")
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1) }, track)
	corner(fill, 3)
	fill.BackgroundColor3 = WHITE
	local fg = new("UIGradient", {}, fill)
	win:_grad(function(t) fg.Color = ColorSequence.new(t.Accent2, t.Accent) end)
	hit.InputBegan:Connect(function(i) if isPress(i) then tw(track.Knob, 0.25, { Size = UDim2.fromOffset(20, 20) }, BACK) end end)
	hit.InputEnded:Connect(function(i) if isPress(i) then tw(track.Knob, 0.3, { Size = UDim2.fromOffset(14, 14) }, BACK) end end)
	corner(new("Frame", { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.new(1, 1, 1) }, track), 7)
	local decimals = #(tostring(step):match("%.(%d+)") or "")
	function h:Get() return value end
	function h:Set(v, silent)
		v = tonumber(v)
		if v then
			v = math.clamp(min + math.floor((v - min) / step + 0.5) * step, min, max)
			v = tonumber(string.format("%." .. decimals .. "f", v))
		end
		local changed = v ~= nil and v ~= value
		if changed then value = v end
		local a = max > min and (value - min) / (max - min) or 0
		tw(fill, 0.12, { Size = UDim2.fromScale(a, 1) })
		tw(track.Knob, 0.12, { Position = UDim2.fromScale(a, 0.5) })
		vb.Text = commas(value, decimals) .. tostring(o.Suffix or "")
		if changed then
			win:_changed()
			if not silent then fire(o.Callback, value) end
		end
	end
	h:Set(o.Default or min, true)
	vb.FocusLost:Connect(function()
		local plain = vb.Text:gsub(",", "")
		h:Set(plain:match("%-?[%d%.]+"))
	end)
	win:_drag(hit, function(p)
		h:Set(min + math.clamp((p.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1) * (max - min))
	end)
	return flag(h, o)
end

function Elements:CreateDropdown(o)
	local h = makeRow(self, o, 44, false, 168, true)
	local win, multi = h._win, o.Multi == true
	local options, value, rows = o.Options or {}, multi and {} or nil, {}
	local isOpen, panelH = false, 0
	local btn = box(h, "TextButton", 158, 28, { AutoButtonColor = false, Text = "" })
	local shown = clear("TextLabel", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -34, 1, 0), Font = MED, TextSize = 15, TextXAlignment = LEFT, TextTruncate = CUT }, btn)
	win:_bind(shown, "TextColor3", "Text")
	local ch = clear("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(16, 16), Text = "›", Rotation = 90, Font = MED, TextSize = 19 }, btn)
	win:_bind(ch, "TextColor3", "SubText")
	local panel = clear("Frame", { Visible = false, ClipsDescendants = true, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 2 }, h._outer)
	local list = new("ScrollingFrame", { Position = UDim2.fromOffset(11, 2), Size = UDim2.new(1, -22, 1, -10), ScrollBarThickness = 3, CanvasSize = UDim2.new() }, panel)
	corner(list, 7)
	win:_bind(list, "BackgroundColor3", "Background")
	win:_bind(list, "ScrollBarImageColor3", "SubText")
	vlist(list)
	local filter = clear("TextBox", { Visible = false, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 0, Text = "", PlaceholderText = "Filter...", ClearTextOnFocus = false, Font = REG, TextSize = 15, TextXAlignment = LEFT }, list)
	pad(filter, 10, 0)
	win:_bind(filter, "TextColor3", "Text")
	win:_bind(filter, "PlaceholderColor3", "SubText")
	local function copy()
		if not multi then return value end
		local t = {}
		for _, opt in ipairs(options) do if value[opt] then t[#t + 1] = opt end end
		return t
	end
	local function layout()
		local n, q = 0, string.lower(filter.Text)
		for _, r in ipairs(rows) do
			r.button.Visible = q == "" or string.find(string.lower(tostring(r.opt)), q, 1, true) ~= nil
			if r.button.Visible then n = n + 1 end
		end
		local full = n * 30 + (filter.Visible and 30 or 0)
		list.CanvasSize = UDim2.fromOffset(0, full)
		panelH = math.min(full, 180) + 12
		if isOpen then tw(panel, 0.2, { Size = UDim2.new(1, 0, 0, panelH) }) end
	end
	local function paint()
		if multi then
			local sel = copy()
			shown.Text = #sel == 0 and "None" or (tostring(sel[1]) .. (#sel > 1 and ("  +" .. (#sel - 1)) or ""))
		else
			shown.Text = value == nil and "None" or tostring(value)
		end
		for _, r in ipairs(rows) do
			local on
			if multi then on = value[r.opt] == true else on = value == r.opt end
			r.button.TextColor3 = on and win.theme.Text or win.theme.SubText
			r.dot.BackgroundColor3 = on and win.theme.Accent or win.theme.Well
		end
	end
	local function open(v)
		isOpen = v
		if v then panel.Visible = true end
		tw(panel, 0.28, { Size = UDim2.new(1, 0, 0, v and panelH or 0) })
		tw(ch, 0.3, { Rotation = v and -90 or 90 }, BACK)
		tw(h._stroke, 0.2, { Color = v and win.theme.Accent or win.theme.Line })
		if not v then task.delay(0.3, function() if not isOpen then panel.Visible = false end end) end
	end
	local function build()
		for _, r in ipairs(rows) do r.button:Destroy() end
		rows = {}
		filter.Visible = #options > 8
		for i, opt in ipairs(options) do
			local b = clear("TextButton", { AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = i, Text = tostring(opt), Font = MED, TextSize = 15, TextXAlignment = LEFT, TextTruncate = CUT }, list)
			pad(b, 28, 8)
			local dot = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -18, 0.5, 0), Size = UDim2.fromOffset(8, 8) }, b)
			corner(dot, multi and 2 or 4)
			rows[i] = { button = b, dot = dot, opt = opt }
			b.Activated:Connect(function()
				if multi then
					value[opt] = (not value[opt]) or nil
					paint()
					win:_changed()
					fire(o.Callback, copy())
				else
					h:Set(opt)
					open(false)
				end
			end)
		end
		layout()
		paint()
	end
	btn.Activated:Connect(function() open(not isOpen) end)
	filter:GetPropertyChangedSignal("Text"):Connect(layout)
	function h:Get() return copy() end
	function h:Set(v, silent)
		if multi then
			value = {}
			for _, x in ipairs(type(v) == "table" and v or { v }) do value[x] = true end
		else
			value = v
		end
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
	win:_onTheme(paint)
	return flag(h, o)
end

function Elements:CreateInput(o)
	local h = makeRow(self, o, 44, false, 168, true)
	local win = h._win
	local b = box(h, "TextBox", 158, 28, { Text = tostring(o.Default or ""), PlaceholderText = tostring(o.Placeholder or "Type here..."), ClearTextOnFocus = false, ClipsDescendants = true, TextSize = 15, TextXAlignment = LEFT })
	pad(b, 10, 8)
	win:_bind(b, "PlaceholderColor3", "SubText")
	function h:Get() if o.Numeric then return tonumber(b.Text) end return b.Text end
	function h:Set(v, silent)
		b.Text = v == nil and "" or tostring(v)
		win:_changed()
		if not silent then fire(o.Callback, h:Get()) end
	end
	b.FocusLost:Connect(function(enter)
		if o.Numeric and b.Text ~= "" and not tonumber(b.Text) then b.Text = tostring(o.Default or "") end
		if o.OnEnterOnly and not enter then return end
		win:_changed()
		fire(o.Callback, h:Get())
		if o.ClearOnSubmit then b.Text = "" end
	end)
	return flag(h, o)
end

function Elements:CreateKeybind(o)
	local h = makeRow(self, o, 44, false, 110, true)
	local win, key, listening = h._win, nil, false
	local b = box(h, "TextButton", 100, 26, { AutoButtonColor = false, TextSize = 14, Text = "None" })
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
			local kind, pick = i.UserInputType, nil
			if kind == Enum.UserInputType.Keyboard then pick = i.KeyCode elseif kind == Enum.UserInputType.MouseButton2 or kind == Enum.UserInputType.MouseButton3 then pick = kind end
			if not pick then return end
			listening = false
			task.delay(0.1, function() win.binding = false end)
			if pick == Enum.KeyCode.Escape then h:Set(key, true) elseif pick == Enum.KeyCode.Backspace then h:Set(nil) else h:Set(pick) end
			return
		end
		if key and not win.binding and not UIS:GetFocusedTextBox() and (i.KeyCode == key or i.UserInputType == key) then fire(o.Callback) end
	end)
	return flag(h, o)
end

function Elements:CreateLabel(o)
	if type(o) ~= "table" then o = { Text = o } end
	local h = makeRow(self, { Text = o.Text }, 0)
	h._head.Size = UDim2.new(1, 0, 0, 1)
	local t = clear("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTOY, LayoutOrder = 2, Text = tostring(o.Text or ""), Font = MED, TextSize = 15, TextWrapped = true, TextXAlignment = LEFT }, h._outer)
	pad(t, 11, 11, 9, 9)
	grow(t, 18, 24)
	local color = o.Color
	h._win:_onTheme(function() t.TextColor3 = color or h._win.theme.SubText end)
	function h:SetColor(c) color = c t.TextColor3 = c or h._win.theme.SubText end
	function h:SetText(s, c) t.Text = tostring(s) if c then h:SetColor(c) end end
	return h
end

function Elements:CreateParagraph(o)
	local h = makeRow(self, { Title = o.Title }, 0)
	h._head.Size = UDim2.new(1, 0, 0, 1)
	local function block(size, font, key, order, top, bottom)
		local t = clear("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTOY, Font = font, TextSize = size, TextWrapped = true, TextXAlignment = LEFT, LayoutOrder = order }, h._outer)
		pad(t, 11, 11, top, bottom)
		grow(t, top + bottom, 24)
		h._win:_bind(t, "TextColor3", key)
		return t
	end
	local a, b = block(16, BOLD, "Text", 2, 8, 2), block(15, REG, "SubText", 3, 0, 9)
	a.Text, b.Text = tostring(o.Title or ""), tostring(o.Content or "")
	function h:SetText(t) a.Text = tostring(t) end
	function h:SetContent(t) b.Text = tostring(t) end
	function h:Set(p)
		if p.Title then a.Text = tostring(p.Title) end
		if p.Content then b.Text = tostring(p.Content) end
	end
	return h
end

function Elements:CreateDivider(o)
	local h = makeRow(self, {}, 0)
	h._head.Size = UDim2.new(1, 0, 0, 9)
	h._outer.BackgroundTransparency = 1
	h._stroke:Destroy()
	h._keep = not (o and o.Space)
	h._line.Position = UDim2.new(0, 0, 0.5, 0)
	h._line.Size = UDim2.new(1, 0, 0, 1)
	h._group.refresh()
	return h
end

function Elements:CreateImage(o)
	local h, cur = makeRow(self, {}, 140), nil
	local im = clear("ImageLabel", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16), ScaleType = Enum.ScaleType.Fit }, h._head)
	function h:Set(v) cur = v im.Image = iconId(v) or tostring(v or "") end
	function h:Get() return cur end
	h:Set(o.Image)
	return h
end

function Elements:CreateProgress(o)
	local h = makeRow(self, o, 40, false, 190)
	local win, value, max = h._win, 0, o.Max or 100
	local pct = clear("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -11, 0.5, 0), Size = UDim2.fromOffset(44, 20), Font = MED, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right }, h._head)
	win:_bind(pct, "TextColor3", "SubText")
	local track = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -62, 0.5, 0), Size = UDim2.fromOffset(128, 6) }, h._head)
	corner(track, 3)
	win:_bind(track, "BackgroundColor3", "Well")
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1) }, track)
	corner(fill, 3)
	win:_bind(fill, "BackgroundColor3", "Accent")
	function h:Get() return value end
	function h:Set(n)
		value = math.clamp(tonumber(n) or 0, 0, max)
		local a = max > 0 and value / max or 0
		tw(fill, 0.2, { Size = UDim2.fromScale(a, 1) })
		pct.Text = math.floor(a * 100 + 0.5) .. "%"
	end
	function h:SetMax(m) max = m h:Set(value) end
	h:Set(o.Value or o.Default or 0)
	return h
end

function Elements:CreateStat(o)
	local h, value = makeRow(self, o, 38, false, 130), 0
	local t = clear("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -11, 0.5, 0), Size = UDim2.fromOffset(130, 20), Font = BOLD, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = CUT }, h._head)
	h._win:_bind(t, "TextColor3", "Text")
	function h:Get() return value end
	function h:Set(n)
		value = tonumber(n) or 0
		t.Text = tostring(o.Prefix or "") .. commas(value, o.Decimals or 0) .. tostring(o.Suffix or "")
	end
	function h:Add(n) h:Set(value + (tonumber(n) or 0)) end
	h:Set(o.Value or o.Default or 0)
	return h
end

-- name on the left, any text on the right: CreateInfo({ Name = "Game", Value = "..." })
function Elements:CreateInfo(o)
	local h = makeRow(self, o, 38, false, 170)
	local t = clear("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -11, 0.5, 0), Size = UDim2.fromOffset(170, 20), Font = MED, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = CUT }, h._head)
	h._win:_bind(t, "TextColor3", "SubText")
	function h:Get() return t.Text end
	function h:Set(v) t.Text = tostring(v) end
	h:Set(o.Value or "")
	return h
end

function Elements:CreateColorPicker(o)
	local h = makeRow(self, o, 44, true, 60, true)
	local win, white = h._win, Color3.new(1, 1, 1)
	local hue, sat, val = 0, 1, 1
	local sw = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -11, 0.5, 0), Size = UDim2.fromOffset(38, 22) }, h._head)
	corner(sw, 6)
	win:_bind(new("UIStroke", {}, sw), "Color", "Line")
	local panel = clear("Frame", { Visible = false, Size = UDim2.new(1, 0, 0, 158), LayoutOrder = 2 }, h._outer)
	local sv = new("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(11, 2), Size = UDim2.new(1, -22, 0, 90) }, panel)
	corner(sv, 7)
	local function shade(color, from, to, rot)
		local f = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color }, sv)
		corner(f, 7)
		new("UIGradient", { Rotation = rot, Transparency = NumberSequence.new(from, to) }, f)
	end
	shade(white, 0, 1, 0)
	shade(Color3.new(0, 0, 0), 1, 0, 90)
	local pin = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = white }, sv)
	corner(pin, 5)
	new("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.5 }, pin)
	local bar = new("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(11, 100), Size = UDim2.new(1, -22, 0, 12), BackgroundColor3 = white }, panel)
	corner(bar, 6)
	local keys = {}
	for i = 0, 6 do keys[#keys + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6 % 1, 1, 1)) end
	new("UIGradient", { Color = ColorSequence.new(keys) }, bar)
	local hpin = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 18), BackgroundColor3 = white }, bar)
	corner(hpin, 3)
	local hex = new("TextBox", { Position = UDim2.fromOffset(11, 122), Size = UDim2.fromOffset(100, 26), Font = MED, TextSize = 14, Text = "", ClearTextOnFocus = false }, panel)
	corner(hex, 7)
	win:_bind(hex, "BackgroundColor3", "Well")
	win:_bind(hex, "TextColor3", "Text")
	function h:Get() return Color3.fromHSV(hue, sat, val) end
	local function paint(silent)
		local c = h:Get()
		sw.BackgroundColor3 = c
		sv.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
		pin.Position = UDim2.fromScale(sat, 1 - val)
		hpin.Position = UDim2.fromScale(hue, 0.5)
		hex.Text = "#" .. toHex(c)
		win:_changed()
		if not silent then fire(o.Callback, c) end
	end
	function h:Set(c, silent)
		if type(c) == "string" then c = fromHex(c) end
		if c then hue, sat, val = c:ToHSV() end
		paint(silent)
	end
	local function part(p, g, axis) return math.clamp((p[axis] - g.AbsolutePosition[axis]) / math.max(g.AbsoluteSize[axis], 1), 0, 1) end
	win:_drag(sv, function(p) sat, val = part(p, sv, "X"), 1 - part(p, sv, "Y") paint() end)
	win:_drag(bar, function(p) hue = math.min(part(p, bar, "X"), 0.999) paint() end)
	hex.FocusLost:Connect(function() h:Set(hex.Text) end)
	h._head.Activated:Connect(function() panel.Visible = not panel.Visible end)
	h:Set(o.Default or win.theme.Accent, true)
	return flag(h, o)
end

---------------------------------------------------------------- tabs
local Tab = setmetatable({}, { __index = Elements })
Tab.__index = Tab
local Section = setmetatable({}, { __index = Elements })
Section.__index = Section

function Section:SetTitle(t) if self._card.HeadLabel then self._card.HeadLabel.Text = tostring(t) end end

-- CreateSection("Name") or CreateSection({ Name, Icon, Side = "Left" | "Right" })
function Tab:CreateSection(o)
	if type(o) ~= "table" then o = { Name = o } end
	self._card = nil
	return setmetatable({ Window = self.Window, _card = makeCard(self, tostring(o.Name or ""), o) }, Section)
end
function Tab:_place(g)
	g.Frame.Parent = (self.Window.narrow or g.side == "Left") and self.colL or self.colR
end
function Tab:_relayout()
	local n = self.Window.narrow
	self.colL.Size = (n or self.sides.Right == 0) and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -5, 0, 0)
	self.colR.Visible = not n
	for _, g in ipairs(self.cards) do self:_place(g) end
end
function Tab:Select() self.Window:SelectTab(self) end
-- CreateTiles({ { Name = "Cash", Icon = "coins", Value = "0" }, ... }) -> list of handles with :Set(text)
function Tab:CreateTiles(items)
	local win, out = self.Window, {}
	local row = clear("Frame", { Position = UDim2.fromOffset(14, self.top), Size = UDim2.new(1, -28, 0, 58) }, self.page)
	for i, it in ipairs(items) do
		local f = new("Frame", { Position = UDim2.new((i - 1) / #items, i == 1 and 0 or 4, 0, 0), Size = UDim2.new(1 / #items, (i == 1 or i == #items) and -4 or -8, 1, 0) }, row)
		corner(f, 10)
		win:_bind(f, "BackgroundColor3", "Element")
		local st = win:_bind(new("UIStroke", {}, f), "Color", "Line")
		f.MouseEnter:Connect(function() tw(st, 0.15, { Color = win.theme.Accent }) tw(f, 0.2, { BackgroundColor3 = win.theme.Active }) end)
		f.MouseLeave:Connect(function() tw(st, 0.3, { Color = win.theme.Line }) tw(f, 0.3, { BackgroundColor3 = win.theme.Element }) end)
		win:_bind(clear("ImageLabel", { Image = iconId(it.Icon) or "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -11, 0, 11), Size = UDim2.fromOffset(16, 16) }, f), "ImageColor3", "Accent")
		win:_bind(clear("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -44, 0, 18), Text = tostring(it.Name), Font = REG, TextSize = 14, TextXAlignment = LEFT, TextTruncate = CUT }, f), "TextColor3", "SubText")
		local v = win:_bind(clear("TextLabel", { Position = UDim2.fromOffset(12, 27), Size = UDim2.new(1, -20, 0, 24), Text = tostring(it.Value or "-"), Font = BOLD, TextSize = 20, TextXAlignment = LEFT, TextTruncate = CUT }, f), "TextColor3", "Text")
		out[i] = handle({})
		out[i].Set = function(_, x) v.Text = tostring(x) end
	end
	self.top = self.top + 70
	self.cols.Position = UDim2.fromOffset(14, self.top)
	return out
end

function Tab:CreateConfigSection(title)
	local win = self.Window
	local s = self:CreateSection({ Name = title or "Configs", Icon = "package", Side = "Right" })
	local name = s:CreateInput({ Name = "Config name", Placeholder = "default" })
	local pick = s:CreateDropdown({ Name = "Saved configs", Options = win:ListConfigs() })
	local function action(label, done, method)
		s:CreateButton({ Name = label, Callback = function()
			local n = name:Get()
			if n == "" then n = pick:Get() or "default" end
			local ok, err = win[method](win, n)
			UI:Notify({ Title = ok and done or "Config error", Content = ok and n or tostring(err), Duration = 3 })
			pick:Refresh(win:ListConfigs(), true)
		end })
	end
	action("Save config", "Config saved", "SaveConfig")
	action("Load config", "Config loaded", "LoadConfig")
	action("Delete config", "Config deleted", "DeleteConfig")
	return s
end

---------------------------------------------------------------- window
local Window = {}
Window.__index = Window

function Window:_on(signal, fn)
	local c = signal:Connect(fn)
	table.insert(self.conns, c)
	return c
end
function Window:_bind(inst, prop, key)
	inst[prop] = self.theme[key]
	table.insert(self.binds, { inst, prop, key })
	return inst
end
-- two-colour gradients; also repainted by the Rainbow theme
function Window:_grad(fn)
	table.insert(self.grads, fn)
	self:_onTheme(function() fn(self.theme) end)
end
function Window:_hue()
	local h, t = os.clock() * 0.07 % 1, self.theme
	t.Accent, t.Accent2 = Color3.fromHSV(h, 0.68, 0.98), Color3.fromHSV((h + 0.22) % 1, 0.68, 1)
	t.Switch = t.Accent
	for _, b in ipairs(self.binds) do if b[3] == "Accent" then b[1][b[2]] = t.Accent end end
	for _, f in ipairs(self.grads) do f(t) end
	for _, x in ipairs(self.toggles) do if x:Get() then x._track.BackgroundColor3 = t.Accent x._stroke.Color = t.Accent x._ict.BackgroundColor3 = t.Accent x._ici.ImageColor3 = onAccent(t) end end
	if self.current then self.current.paint() end
end
-- a ring of light that crosses the menu when the theme changes
function Window:_wave()
	if not fxOn or not self.pages then return end
	local c = new("Frame", { ZIndex = 6, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = self.theme.Accent, BackgroundTransparency = 0.45 }, self.pages)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, c)
	tw(c, 0.8, { Size = UDim2.fromOffset(1500, 1500), BackgroundTransparency = 1 })
	task.delay(0.85, function() c:Destroy() end)
end
function Window:_onTheme(fn) table.insert(self.painters, fn) fn() end
function Window:SetTheme(t)
	local base = UI.Themes.Nexus
	if type(t) == "string" then t = UI.Themes[t] or base end
	local m = {}
	for k, v in pairs(base) do m[k] = v end
	for k, v in pairs(t or {}) do m[k] = v end
	m.Active = m.Element:Lerp(m.Accent, 0.17)
	m.Accent2 = (type(t) == "table" and t.Accent2) or m.Accent:Lerp(Color3.new(), 0.35)
	self.theme = m
	currentTheme = m
	for _, b in ipairs(self.binds) do pcall(function() b[1][b[2]] = m[b[3]] end) end
	for _, f in ipairs(self.painters) do pcall(f) end
end
-- press + move on an instance; move(position), began(position)
function Window:_drag(inst, move, began)
	local active
	local function scroll(v) if self.current then self.current.page.ScrollingEnabled = v end end
	inst.InputBegan:Connect(function(i)
		if not isPress(i) then return end
		active = i
		scroll(false)
		if began then began(i.Position) else move(i.Position) end
	end)
	self:_on(UIS.InputChanged, function(i)
		if active and isMove(i) and (i.UserInputType ~= Enum.UserInputType.Touch or i == active) then move(i.Position) end
	end)
	self:_on(UIS.InputEnded, function(i)
		if active and isPress(i) and (i == active or i.UserInputType == Enum.UserInputType.MouseButton1) then active = nil scroll(true) end
	end)
end

local DESCS = {
	Main = "Core automation for this game.", Upgrades = "Automatic upgrades and fusing.", Shop = "Automatic buying, you pick what.",
	Event = "Limited-time event features.", Status = "What the hub is doing right now.", Settings = "Menu, safety and rejoin options.",
	Player = "Movement and character options.", Visuals = "ESP and other visual options.", Combat = "Aim and fight options.",
}
function Window:CreateTab(o)
	if type(o) ~= "table" then o = { Name = o } end
	local win = self
	local size = win.Touch and 48 or 47
	local tab = setmetatable({ Window = win, Name = tostring(o.Name or "Tab"), loops = {}, cards = {}, cardCount = 0, sides = { Left = 0, Right = 0 } }, Tab)
	local b = new("TextButton", { Name = tab.Name, Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, size), LayoutOrder = #win.tabs + 1 }, win.rail)
	corner(b, 9)
	win:_bind(b, "BackgroundColor3", "ElementHover")
	local ic = clear("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(19, 19), Image = iconId(o.Icon) or iconId("box") }, b)
	local lb = clear("TextLabel", { Position = UDim2.new(0, 0, 1, -21), Size = UDim2.new(1, 0, 0, 15), Text = tab.Name, Font = MED, TextSize = win.Touch and 12 or 13, TextTruncate = CUT }, b)
	tab.button = b
	tab.page = clear("ScrollingFrame", { Visible = false, Size = UDim2.fromScale(1, 1), ScrollBarThickness = 3, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y }, win.pages)
	win:_bind(tab.page, "ScrollBarImageColor3", "SubText")
	local tall = win.Touch and 62 or 84
	local banner = new("Frame", { Name = "Banner", Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, tall), ClipsDescendants = true }, tab.page)
	corner(banner, 12)
	banner.BackgroundColor3 = WHITE
	win:_bind(new("UIStroke", { Transparency = 0.35 }, banner), "Color", "Accent")
	local flow = new("UIGradient", { Rotation = 12, Offset = Vector2.new(-0.35, 0) }, banner)
	win:_grad(function(t)
		local function k(at, c, n) return ColorSequenceKeypoint.new(at, Color3.new(c.R * n, c.G * n, c.B * n)) end
		flow.Color = ColorSequence.new({ k(0, t.Accent, 0.26), k(0.32, t.Accent, 0.42), k(0.6, t.Accent2, 0.72), k(0.8, t.Accent, 0.4), k(1, t.Accent2, 0.3) })
	end)
	loop(tab, flow, 5, SINE, true, 0, { Offset = Vector2.new(0.35, 0) })
	-- rings that keep opening behind the logo
	local mark = emblem(banner, tall + 34)
	mark.AnchorPoint, mark.Position = Vector2.new(0.5, 0.5), UDim2.new(1, win.Touch and -190 or -210, 0.5, 4)
	if mark:IsA("ImageLabel") then mark.ImageTransparency = 0.72 else mark.Visible = false end
	mark.Rotation = -8
	loop(tab, mark, 4, SINE, true, 0, { Rotation = 8 })
	for i = 0, 1 do
		local r = clear("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = mark.Position, Size = UDim2.fromOffset(20, 20) }, banner)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, r)
		local st = new("UIStroke", { Color = WHITE, Thickness = 1.5, Transparency = 0.6 }, r)
		loop(tab, r, 3.4, LINEAR, false, i * 1.7, { Size = UDim2.fromOffset(tall * 3.4, tall * 3.4) })
		loop(tab, st, 3.4, LINEAR, false, i * 1.7, { Transparency = 1 })
	end
	local shine = new("Frame", { Name = "Shine", BackgroundColor3 = WHITE, Position = UDim2.new(-0.25, 0, -0.5, 0), Size = UDim2.new(0, 110, 2, 0), Rotation = 16 }, banner)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.8), NumberSequenceKeypoint.new(1, 1) }) }, shine)
	loop(tab, shine, 2.6, SINE, false, 2.2, { Position = UDim2.new(1.15, 0, -0.5, 0) })
	for i = 1, 8 do
		local d = 2 + i % 3
		local p = new("Frame", { Name = "Spark", BackgroundColor3 = WHITE, BackgroundTransparency = 0.3, Position = UDim2.new((i * 0.123 + 0.05) % 1, 0, 1, 4), Size = UDim2.fromOffset(d, d) }, banner)
		corner(p, 3)
		loop(tab, p, 2.6 + (i * 0.7) % 2.2, LINEAR, false, (i * 0.45) % 1.7, { Position = UDim2.new((i * 0.123 + 0.11) % 1, 0, 0, -8), BackgroundTransparency = 1 })
	end
	local side = win.Touch and 40 or 52
	local tile = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.86, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 14 + side / 2, 0.5, 0), Size = UDim2.fromOffset(side, side) }, banner)
	corner(tile, 13)
	new("UIStroke", { Color = WHITE, Transparency = 0.7 }, tile)
	local tileIcon = clear("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.5), Image = iconId(o.Icon) or iconId("box"), ImageColor3 = WHITE }, tile)
	if tab.Name == "Home" or o.Avatar then
		tileIcon.Image = "rbxthumb://type=AvatarHeadShot&id=" .. LP.UserId .. "&w=150&h=150"
		tileIcon.Size = UDim2.fromScale(1, 1)
		corner(tileIcon, 13)
	end
	local tx = side + 30
	local title = clear("TextLabel", { Position = UDim2.new(0, tx, 0.5, -24), Size = UDim2.new(1, -tx - 150, 0, 26), Text = tostring(o.Title or tab.Name), Font = Enum.Font.BuilderSansExtraBold, TextSize = win.Touch and 21 or 26, TextColor3 = WHITE, TextXAlignment = LEFT, TextTruncate = CUT }, banner)
	local desc = clear("TextLabel", { Position = UDim2.new(0, tx, 0.5, 4), Size = UDim2.new(1, -tx - 150, 0, 18), Text = tostring(o.Desc or DESCS[tab.Name] or "Options for this game."), Font = MED, TextSize = 15, TextColor3 = rgb(205, 218, 245), TextXAlignment = LEFT, TextTruncate = CUT }, banner)
	local chip = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 28), BackgroundColor3 = rgb(5, 8, 16), BackgroundTransparency = 0.35 }, banner)
	corner(chip, 14)
	pad(chip, 11, 12)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7), SortOrder = ORDER }, chip)
	local live = new("Frame", { Size = UDim2.fromOffset(8, 8), LayoutOrder = 1, BackgroundColor3 = rgb(70, 225, 130) }, chip)
	corner(live, 4)
	loop(tab, live, 0.8, SINE, true, 0, { BackgroundTransparency = 0.65 })
	local count = clear("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = 2, Font = BOLD, TextSize = 14, TextColor3 = WHITE, Text = "" }, chip)
	local line = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0, 0, 0, 3) }, banner)
	function tab.count()
		local on, all = 0, 0
		for _, h in ipairs(win.toggles) do
			if h._group.Tab == tab or tab.Name == "Home" then
				all = all + 1
				if h:Get() then on = on + 1 end
			end
		end
		live.Visible = on > 0
		count.Text = all == 0 and win.titleLabel.Text or (on .. " / " .. all .. " active")
		tw(line, 0.5, { Size = UDim2.new(all > 0 and on / all or 0, 0, 0, 3) })
	end
	table.insert(win.ticks, function() if win.current == tab then tab.count() end end)
	function tab.enter()
		tab.count()
		if not fxOn then return end
		tile.Size, tile.Rotation = UDim2.fromOffset(side * 0.3, side * 0.3), -60
		tw(tile, 0.6, { Size = UDim2.fromOffset(side, side), Rotation = 0 }, BACK)
		title.Position, title.TextTransparency = UDim2.new(0, tx + 34, 0.5, -24), 1
		tw(title, 0.45, { Position = UDim2.new(0, tx, 0.5, -24), TextTransparency = 0 })
		desc.Position, desc.TextTransparency = UDim2.new(0, tx + 60, 0.5, 4), 1
		tw(desc, 0.6, { Position = UDim2.new(0, tx, 0.5, 4), TextTransparency = 0 })
		line.Size = UDim2.new(0, 0, 0, 3)
		tab.count()
		-- tiles pop in one after another
		local n = 0
		for _, card in ipairs(tab.cards) do
			for _, h in ipairs(card.rows) do
				if h._outer.Visible and n < 14 then
					n = n + 1
					h._pop = h._pop or new("UIScale", {}, h._outer)
					h._pop.Scale = 0.86
					TweenService:Create(h._pop, TweenInfo.new(0.38, BACK, Enum.EasingDirection.Out, 0, false, n * 0.028), { Scale = 1 }):Play()
				end
			end
		end
	end
	local top = tall + 24
	local cols = clear("Frame", { Position = UDim2.fromOffset(14, top), Size = UDim2.new(1, -28, 0, 0) }, tab.page)
	local function column(x)
		local c = clear("Frame", { AnchorPoint = Vector2.new(x, 0), Position = UDim2.fromScale(x, 0), Size = UDim2.new(0.5, -5, 0, 0), AutomaticSize = AUTOY }, cols)
		return c, vlist(c, 10)
	end
	tab.cols, tab.top = cols, top
	local ll, rl
	tab.colL, ll = column(0)
	tab.colR, rl = column(1)
	local function canvas()
		local y = math.max(ll.AbsoluteContentSize.Y, win.narrow and 0 or rl.AbsoluteContentSize.Y) / win.scale.Scale
		tab.page.CanvasSize = UDim2.fromOffset(0, tab.top + y + 16)
	end
	ll:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(canvas)
	rl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(canvas)
	function tab.paint()
		local on = win.current == tab
		b.BackgroundTransparency = 1
		tw(ic, 0.35, { Size = UDim2.fromOffset(on and 22 or 18, on and 22 or 18), Position = UDim2.new(0.5, 0, 0, on and 6 or 9) }, BACK)
		tw(ic, 0.25, { ImageColor3 = on and onAccent(win.theme) or win.theme.SubText })
		tw(lb, 0.25, { TextColor3 = on and onAccent(win.theme) or win.theme.SubText })
	end
	b.Activated:Connect(function() win:SelectTab(tab) end)
	b.MouseEnter:Connect(function()
		if win.current == tab then return end
		tw(b, 0.15, { BackgroundTransparency = 0.4 })
		tw(ic, 0.3, { Size = UDim2.fromOffset(23, 23), Position = UDim2.new(0.5, 0, 0, 5), ImageColor3 = win.theme.Accent }, BACK)
	end)
	b.MouseLeave:Connect(function() tab.paint() end)
	table.insert(win.tabs, tab)
	ripple(b, win)
	win:_railLayout()
	tab:_relayout()
	win:_onTheme(tab.paint)
	win.rail.CanvasSize = UDim2.fromOffset(0, #win.tabs * (size + 4))
	if not win.current then win:SelectTab(tab) end
	return tab
end

function Window:_railLayout()
	local y = 0
	for _, t in ipairs(self.tabs) do
		if t.button.Visible then
			t.button.Position = UDim2.fromOffset(0, y)
			if t == self.current then tw(self.railGlow, 0.4, { Position = UDim2.fromOffset(0, y) }, BACK) end
			y = y + t.button.Size.Y.Offset + 4
		end
	end
end
-- background animations run only for the visible tab, and not at all with Animations off
function Window:_fx()
	local on = fxOn and self.shown == true and not self.dead
	playLoops(self, on)
	playLoops(self.snow, on and self.theme.Snow == true)
	for _, t in ipairs(self.tabs) do playLoops(t, on and t == self.current) end
end
function Window:SetAnimations(v) fxOn = v and true or false self:_fx() end
function Window:SelectTab(tab)
	if self.current and self.current ~= tab then
		-- cards fly in from both sides while the page fades in
		tab.cols.Position = UDim2.fromOffset(14, tab.top + 18)
		tw(tab.cols, 0.4, { Position = UDim2.fromOffset(14, tab.top) })
		if not self.narrow and fxOn then
			tab.colL.Position, tab.colR.Position = UDim2.new(0, -26, 0, 0), UDim2.new(1, 26, 0, 0)
			tw(tab.colL, 0.45, { Position = UDim2.fromScale(0, 0) })
			tw(tab.colR, 0.45, { Position = UDim2.fromScale(1, 0) })
		end
		if fxOn then
			self.veil.BackgroundTransparency = 0
			tw(self.veil, 0.35, { BackgroundTransparency = 1 })
		end
	end
	self.current = tab
	for _, t in ipairs(self.tabs) do
		t.page.Visible = t == tab
		t.paint()
	end
	self:_railLayout()
	self:_fx()
	tab.enter()
end

function Window:_search(q)
	q = string.lower(q)
	local first
	for _, t in ipairs(self.tabs) do
		t.hit = false
		for _, g in ipairs(t.cards) do
			local whole = q == "" or string.find(g.title, q, 1, true) ~= nil
			for _, h in ipairs(g.rows) do h._match = whole or string.find(h._search, q, 1, true) ~= nil end
			if g.refresh() then t.hit = true end
			if q ~= "" then g.Body.Visible = true end
		end
		t.button.Visible = q == "" or t.hit
		if t.hit and not first then first = t end
	end
	self:_railLayout()
	if q ~= "" and first and self.current and not self.current.hit then self:SelectTab(first) end
end

function Window:SetTitle(t) self.titleLabel.Text = tostring(t) end
-- SetStatus("Farming", Color3?) writes the text in the bottom bar
function Window:SetStatus(text, color)
	self.statusLabel.Text = tostring(text)
	self.statusColor = color
	self.statusDot.BackgroundColor3 = color or self.theme.Accent
end
function Window:Toggle(v)
	if self.dead then return end
	if v == nil then v = not self.shown end
	self.shown = v
	local b = self.bubble.Position
	local dockAt = UDim2.new(b.X.Scale, b.X.Offset + 24, b.Y.Scale, b.Y.Offset + 24)
	if v then
		self.bubble.Visible = false
		self.root.Visible = true
		if self.rest then
			local rest = self.rest
			if fxOn then self.root.Position = dockAt self.scale.Scale = self.userScale * 0.35 end
			tw(self.root, 0.42, { Position = rest })
			task.delay(0.45, function() if self.shown then self.rest = nil end end)
		else
			self.scale.Scale = self.userScale * 0.8
		end
		tw(self.scale, 0.45, { Scale = self.userScale }, BACK)
	else
		self.rest = self.rest or self.root.Position
		tw(self.root, 0.26, { Position = dockAt })
		tw(self.scale, 0.26, { Scale = self.userScale * 0.35 })
		task.delay(fxOn and 0.24 or 0, function()
			if self.shown or self.dead then return end
			self.root.Visible = false
			self.bubble.Visible = true
			self.bubbleScale.Scale = 0.3
			tw(self.bubbleScale, 0.45, { Scale = 1 }, BACK)
		end)
	end
	self:_fx()
	if fxOn and not v then self.ringTween:Play() else self.ringTween:Pause() end
end
function Window:SetScale(n) self.userScale = n self.scale.Scale = n end
function Window:Destroy()
	if self.dead then return end
	self.closing = true
	for _, h in ipairs(self.toggles) do h:Set(false) end
	self.dead = true
	for _, c in ipairs(self.conns) do c:Disconnect() end
	for f in pairs(self.flags) do UI.Flags[f] = nil end
	self.gui:Destroy()
	if ENV[self.slot] == self then ENV[self.slot] = nil end
	fire(self.onClose)
end

-- floating bar with pinned toggles; it stays on screen while the menu is hidden
function Window:Pin(h, on)
	if on == nil then on = not self.pins[h] end
	if on and not self.pins[h] then
		local win = self
		local row = clear("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, win.Touch and 38 or 32), LayoutOrder = 10 }, self.quick)
		corner(row, 7)
		win:_bind(row, "BackgroundColor3", "Active")
		win:_bind(clear("TextLabel", { Position = UDim2.fromOffset(9, 0), Size = UDim2.new(1, -34, 1, 0), Text = h._name, Font = MED, TextSize = 15, TextXAlignment = LEFT, TextTruncate = CUT }, row), "TextColor3", "Text")
		local dot = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(10, 10) }, row)
		corner(dot, 5)
		h._mirror = function(v)
			dot.BackgroundColor3 = v and win.theme.Accent or win.theme.Well
			row.BackgroundTransparency = v and 0 or 1
		end
		h._mirror(h:Get())
		row.Activated:Connect(function() h:Set(not h:Get()) end)
		row.MouseButton2Click:Connect(function() win:Pin(h, false) end)
		self.pins[h] = row
	elseif not on and self.pins[h] then
		self.pins[h]:Destroy()
		self.pins[h] = nil
		h._mirror = nil
	end
	self.quick.Visible = next(self.pins) ~= nil
	self:_changed()
end

-- SetKeyExpiry(unixTime) shows a countdown, SetKeyExpiry("Lifetime") shows text, nil hides it
function Window:SetKeyExpiry(v) self.keyExpiry = v self:_keyTick() end
function Window:_keyTick()
	local v = self.keyExpiry
	self.keyPill.Visible = v ~= nil
	if type(v) == "number" then
		local left = math.max(0, math.floor(v - os.time()))
		local h, m = math.floor(left / 3600), math.floor(left % 3600 / 60)
		self.keyPill.Text = left == 0 and "Key expired" or (h > 0 and ("Key " .. h .. "h " .. m .. "m") or ("Key " .. m .. "m " .. left % 60 .. "s"))
	elseif v ~= nil then
		self.keyPill.Text = tostring(v)
	end
end

function Window:_tab(name)
	for _, t in ipairs(self.tabs) do if t.Name == name then return t end end
end
function Window:CreateHomeTab(o)
	if self:_tab("Home") then return self:_tab("Home") end
	o = o or {}
	local win, began = self, os.clock()
	local t = self:CreateTab({ Name = "Home", Icon = "home", Title = "Hi, " .. LP.DisplayName, Desc = o.Desc or "Your session at a glance." })
	local tiles = t:CreateTiles({ { Name = "Session time", Icon = "activity" }, { Name = "Active features", Icon = "flame" }, { Name = "FPS", Icon = "gauge" }, { Name = "Ping", Icon = "wind" } })
	local a = t:CreateSection({ Name = "Session", Icon = "user", Side = "Left" })
	a:CreateInfo({ Name = "Game", Value = self.titleLabel.Text })
	local exe = "Unknown"
	pcall(function() exe = tostring((identifyexecutor or getexecutorname)()) end)
	a:CreateInfo({ Name = "Executor", Value = exe })
	a:CreateInfo({ Name = "Device", Value = self.Touch and "Mobile" or "PC" })
	local b = t:CreateSection({ Name = "Running now", Icon = "flame", Side = "Right" })
	local list = b:CreateLabel("Nothing is running.")
	b:CreateButton({ Name = "Turn everything off", Icon = "shield", Danger = true, Callback = function() for _, h in ipairs(win.toggles) do h:Set(false) end end })
	b:CreateLabel(self.Touch and "Tip: hold any toggle to pin it to the quick bar." or "Tip: right-click any toggle to pin it to the quick bar.")
	if o.Discord ~= false then
		local link = o.Discord or "dc.gg/nexsushub"
		a:CreateButton({ Name = "Copy Discord link", Desc = link, Icon = "users", Callback = function()
			local ok = pcall(function() setclipboard("https://" .. link) end)
			UI:Notify({ Title = ok and "Link copied" or "Could not copy", Content = link, Duration = 3 })
		end })
	end
	local perf = t:CreateSection({ Name = "Performance", Icon = "gauge", Side = "Left" })
	local gr = makeRow(perf, {}, 84)
	gr._search = "performance fps graph"
	local plot = clear("Frame", { Position = UDim2.fromOffset(12, 28), Size = UDim2.new(1, -24, 1, -38) }, gr._head)
	win:_bind(clear("TextLabel", { Position = UDim2.fromOffset(12, 7), Size = UDim2.new(0.5, 0, 0, 18), Text = "Last 40 seconds", Font = REG, TextSize = 14, TextXAlignment = LEFT }, gr._head), "TextColor3", "SubText")
	local avg = win:_bind(clear("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 7), Size = UDim2.new(0.5, 0, 0, 18), Text = "", Font = BOLD, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right }, gr._head), "TextColor3", "Text")
	local bars, hist = {}, {}
	for i = 1, 40 do
		local b = new("Frame", { AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = WHITE, Position = UDim2.new((i - 1) / 40, 1, 1, 0), Size = UDim2.new(1 / 40, -2, 0, 2) }, plot)
		corner(b, 2)
		local bg = new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 0.55) }, b)
		win:_grad(function(th) bg.Color = ColorSequence.new(th.Accent:Lerp(th.Accent2, i / 40), th.Accent) end)
		bars[i], hist[i] = b, 0
	end
	table.insert(self.ticks, function()
		table.remove(hist, 1)
		hist[40] = tonumber(win.fps) or 0
		local top, sum, n = 30, 0, 0
		for _, v in ipairs(hist) do top = math.max(top, v) if v > 0 then sum = sum + v n = n + 1 end end
		avg.Text = "avg " .. math.floor(sum / math.max(n, 1) + 0.5) .. " FPS"
		if win.current ~= t or not win.shown then return end
		for i, v in ipairs(hist) do tw(bars[i], 0.4, { Size = UDim2.new(1 / 40, -2, math.max(v / top, 0.03), 0) }) end
	end)
	table.insert(self.ticks, function()
		local s = math.floor(os.clock() - began)
		tiles[3]:Set(win.fps or "-")
		tiles[4]:Set(win.ping or "-")
		tiles[1]:Set(string.format("%d:%02d:%02d", math.floor(s / 3600), math.floor(s % 3600 / 60), s % 60))
		local names = {}
		for _, h in ipairs(win.toggles) do if h:Get() then names[#names + 1] = h._name end end
		tiles[2]:Set(#names)
		list:SetText(#names == 0 and "Nothing is running." or table.concat(names, "\n"))
	end)
	return t
end

-- configs: values of every element with a Flag, saved in the executor's workspace folder
function Window:_file(name)
	local clean = tostring(name or "default"):gsub("[^%w%-_ ]", "_")
	return self.folder .. "/" .. clean .. ".json"
end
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
	self.loadingConfig = true
	local ok, err = pcall(function()
		local path = self:_file(name)
		if not isfile(path) then error("No config with this name yet", 0) end
		for f, v in pairs(HttpService:JSONDecode(readfile(path))) do
			local h = self.flags[f]
			if type(v) == "table" then v = v.color or v.key or v end
			if h then pcall(function() h:Set(v) end) end
		end
	end)
	self.loaded = true
	self.loadingConfig = false
	return ok, err
end
function Window:DeleteConfig(name) return pcall(function() delfile(self:_file(name)) end) end
function Window:ListConfigs()
	local out = {}
	pcall(function()
		for _, p in ipairs(listfiles(self.folder)) do
			local n = p:match("([^/\\]+)%.json$")
			if n then out[#out + 1] = n end
		end
	end)
	table.sort(out)
	return out
end
function Window:_changed()
	if not self.autoSave or not self.loaded or self.closing or self.savePending then return end
	self.savePending = true
	task.delay(0.6, function()
		self.savePending = false
		if not self.dead and not self.closing then self:SaveConfig("default") end
	end)
end

function Tab:CreateInterfaceSection(side)
	local win = self.Window
	local a = self:CreateSection({ Name = "Interface", Icon = "palette", Side = side })
	a:CreateButton({ Name = "Change theme", Desc = #THEME_NAMES .. " themes and your own colour", Icon = "palette", Callback = function() if win.themeTab then win.themeTab:Select() end end })
	a:CreateSlider({ Name = "Menu size", Min = 70, Max = 130, Step = 5, Default = 100, Suffix = "%", Flag = "NX_Scale", Callback = function(v) win:SetScale(v / 100) end })
	if not win.Touch then
		a:CreateKeybind({ Name = "Menu key", Default = win.key, Flag = "NX_Key", Changed = function(k)
			win.key = k or Enum.KeyCode.RightShift
			win.keyLabel.Text = win.key.Name
		end })
	end
	a:CreateToggle({ Name = "Animations", Desc = "Turn off for more FPS on weak devices", Default = true, Flag = "NX_Fx", Callback = function(v) win:SetAnimations(v) end })
	table.remove(win.toggles) -- a menu option, not a running feature
	a:CreateButton({ Name = "Unload hub", Desc = "Turns everything off and removes the menu", Icon = "bomb", Danger = true, Callback = function() win:Destroy() end })
	return a
end

function Window:CreateThemesTab()
	if self.themeTab then return self.themeTab end
	local win = self
	local t = self:CreateTab({ Name = "Themes", Icon = "palette", Desc = "Pick a look. It is saved for next time." })
	win.themeTab = t
	local a = t:CreateSection({ Name = "Themes", Icon = "star", Side = "Left" })
	local h = makeRow(a, {}, 0)
	h._head.Size = UDim2.new(1, 0, 0, 1)
	h._outer.BackgroundTransparency = 1
	h._stroke.Transparency = 1
	h._search = string.lower(table.concat(THEME_NAMES, " ")) .. " theme color colour"
	local box_ = clear("Frame", { Size = UDim2.new(1, 0, 0, 100), LayoutOrder = 2 }, h._outer)
	local grid = new("UIGridLayout", { CellPadding = UDim2.fromOffset(10, 10), SortOrder = ORDER }, box_)
	local function fit()
		local w = box_.AbsoluteSize.X / (currentScale and currentScale() or 1)
		if w < 100 then return end
		local cols = w > 640 and 5 or (w > 440 and 4 or 3)
		grid.CellSize = UDim2.fromOffset(math.floor((w - 2 - (cols - 1) * 10) / cols), 94)
		box_.Size = UDim2.new(1, 0, 0, math.ceil(#THEME_NAMES / cols) * 104)
	end
	box_:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	local picked, cards = win.themeName, {}
	local function paint()
		for n, c in pairs(cards) do
			local on = n == picked
			tw(c.stroke, 0.25, { Color = on and c.theme.Accent or win.theme.Line, Thickness = on and 2.5 or 1 })
			tw(c.tick, 0.35, { Size = UDim2.fromOffset(on and 16 or 0, on and 16 or 0) }, BACK)
		end
	end
	local function miniature(i, n)
		local th = UI.Themes[n]
		local second = th.Accent2 or th.Accent:Lerp(Color3.new(), 0.35)
		local b = new("TextButton", { Name = n, Text = "", AutoButtonColor = false, LayoutOrder = i, BackgroundColor3 = th.Background, ClipsDescendants = true }, box_)
		corner(b, 10)
		local c = { theme = th, stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b) }
		local function block(x, y, w, sx, height, color, r)
			local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.new(sx, w, 0, height), BackgroundColor3 = color }, b)
			corner(f, r)
			return f
		end
		c.side = block(7, 7, 13, 0, 56, th.Sidebar, 4)
		c.tab = block(9, 9, 9, 0, 10, th.Accent, 3)
		c.head = block(25, 7, -32, 1, 24, WHITE, 5)
		local many = {}
		for q, col in ipairs({ rgb(255, 80, 90), rgb(255, 200, 60), rgb(70, 220, 130), rgb(70, 140, 255), rgb(220, 80, 255) }) do many[q] = ColorSequenceKeypoint.new((q - 1) / 4, col) end
		c.grad = new("UIGradient", { Rotation = 10, Color = n == "Rainbow" and ColorSequence.new(many) or ColorSequence.new(th.Accent, second) }, c.head)
		c.row1 = block(25, 36, -32, 1, 11, th.Element, 4)
		c.row2 = block(25, 52, -32, 1, 11, th.Element, 4)
		c.dot = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(12, 6), BackgroundColor3 = th.Accent }, c.row1)
		corner(c.dot, 3)
		clear("TextLabel", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 9, 1, -5), Size = UDim2.new(1, -34, 0, 20), Text = n, Font = BOLD, TextSize = 14, TextColor3 = th.Text, TextXAlignment = LEFT, TextTruncate = CUT }, b)
		c.tick = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -16, 1, -15), Size = UDim2.new(), BackgroundColor3 = th.Accent }, b)
		corner(c.tick, 8)
		corner(new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.4, 0.4), BackgroundColor3 = WHITE }, c.tick), 4)
		b.MouseEnter:Connect(function()
			tw(c.stroke, 0.15, { Color = c.theme.Accent, Thickness = 2 })
			tw(c.head, 0.3, { Size = UDim2.new(1, -32, 0, 28), Position = UDim2.fromOffset(25, 5) }, BACK)
		end)
		b.MouseLeave:Connect(function()
			tw(c.head, 0.3, { Size = UDim2.new(1, -32, 0, 24), Position = UDim2.fromOffset(25, 7) })
			paint()
		end)
		b.Activated:Connect(function() h:Set(n) end)
		c.card = b
		cards[n] = c
	end
	for i, n in ipairs(THEME_NAMES) do miniature(i, n) end
	function h:Get() return picked end
	function h:Set(n)
		if not cards[n] then return end
		local changed = n ~= picked
		picked = n
		win.themeName = n
		win:SetTheme(n)
		if changed and not win.loadingConfig then win:_wave() end
		win:_changed()
	end
	win:_onTheme(paint)
	flag(h, { Flag = "NX_Theme" })
	fit()

	local m = t:CreateSection({ Name = "Your own colour", Icon = "palette", Side = "Left" })
	m:CreateColorPicker({ Name = "Custom colour", Desc = "Builds a full theme from one colour", Default = UI.Themes.Custom.Accent, Flag = "NX_Custom", Callback = function(col)
		local hue, sat, val = col:ToHSV()
		local th = tinted(Color3.fromHSV(hue, sat, math.max(val, 0.45)), Color3.fromHSV((hue + 0.12) % 1, sat, math.max(val, 0.6)))
		UI.Themes.Custom = th
		local k = cards.Custom
		k.theme = th
		k.card.BackgroundColor3, k.side.BackgroundColor3 = th.Background, th.Sidebar
		k.row1.BackgroundColor3, k.row2.BackgroundColor3 = th.Element, th.Element
		for _, x in ipairs({ k.tab, k.dot, k.tick }) do x.BackgroundColor3 = th.Accent end
		k.grad.Color = ColorSequence.new(th.Accent, th.Accent2)
		if picked == "Custom" or not win.loadingConfig then
			picked = "Custom"
			win.themeName = "Custom"
			win:SetTheme("Custom")
			win:_changed()
		end
	end })
	m:CreateButton({ Name = "Random theme", Desc = "Surprise me", Icon = "gem", Callback = function()
		local n
		repeat n = THEME_NAMES[math.random(1, #THEME_NAMES - 1)] until n ~= picked
		h:Set(n)
	end })
	return t
end

-- ready-made tabs, the same in every hub
function Window:_queue()
	local q = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	local code = self.opts.Loadstring
	if not q or not code or self.queued then return end
	self.queued = true
	pcall(q, "if not game:IsLoaded() then game.Loaded:Wait() end\nif game.GameId == " .. game.GameId .. " then task.wait(4) " .. code .. " end")
end
function Window:Rejoin()
	self:_queue()
	local TS = game:GetService("TeleportService")
	if #Players:GetPlayers() > 1 and pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end) then return end
	pcall(function() TS:Teleport(game.PlaceId, LP) end)
end
function Window:ServerHop()
	local ok, list = pcall(function()
		return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100")).data
	end)
	local free = {}
	for _, x in ipairs(ok and type(list) == "table" and list or {}) do
		if x.id ~= game.JobId and (x.playing or 0) < (x.maxPlayers or 0) - 1 then free[#free + 1] = x.id end
	end
	if #free == 0 then return UI:Notify({ Title = "Server hop", Content = "No other server found. Try again in a moment." }) end
	UI:Notify({ Title = "Server hop", Content = "Joining another server..." })
	self:_queue()
	pcall(function() game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, free[math.random(1, #free)], LP) end)
end
function Tab:CreateSafetySection(side)
	local win = self.Window
	local a = self:CreateSection({ Name = "Safety", Icon = "shield", Side = side })
	a:CreateToggle({ Name = "Anti AFK", Desc = "Stops the 20 minute idle kick", Default = true, Flag = "NX_AntiAFK", Callback = function(on, active)
		if not on then return end
		local VU = game:GetService("VirtualUser")
		local c = LP.Idled:Connect(function() VU:CaptureController() VU:ClickButton2(Vector2.new()) end)
		while active() do task.wait(1) end
		c:Disconnect()
	end })
	a:CreateToggle({ Name = "Auto Rejoin", Desc = "Joins again after a kick or lost connection", Default = true, Flag = "NX_AutoRejoin", Callback = function(on, active)
		while active() do
			local g = CoreGui:FindFirstChild("RobloxPromptGui")
			local p = g and g:FindFirstChild("promptOverlay")
			if p and p:FindFirstChild("ErrorPrompt") then
				task.wait(3)
				if not active() then return end
				win:_queue()
				pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId, LP) end)
				task.wait(12)
			end
			task.wait(1)
		end
	end })
	a:CreateButton({ Name = "Rejoin now", Desc = "Same game, fresh connection", Icon = "globe", Callback = function() win:Rejoin() end })
	a:CreateButton({ Name = "Server hop", Desc = "Moves you to another server", Icon = "navigation", Callback = function() win:ServerHop() end })
	return a
end
function Tab:CreatePerformanceSection(side)
	local a = self:CreateSection({ Name = "Performance", Icon = "gauge", Side = side })
	a:CreateToggle({ Name = "AFK screen saver", Desc = "Stops drawing the game world to save power", Icon = "eye", Flag = "NX_NoRender", Callback = function(on)
		RunService:Set3dRenderingEnabled(not on)
	end })
	if setfpscap then
		a:CreateSlider({ Name = "FPS limit", Icon = "gauge", Min = 15, Max = 240, Step = 5, Default = 60, Flag = "NX_FpsCap", Callback = function(v) setfpscap(v) end })
	end
	return a
end
-- the built-in tabs that are still missing, added after the game's own tabs
function Window:_finish()
	if not self:_tab("Settings") then self:CreateSettingsTab() end
	self:CreateThemesTab()
	self:CreateInfoTab({ Discord = self.opts.Discord, Website = self.opts.Website, Rules = self.opts.Rules })
end
function Window:CreateSettingsTab()
	if self:_tab("Settings") then return self:_tab("Settings") end
	local win = self
	local t = self:CreateTab({ Name = "Settings", Icon = "settings", Desc = "Safety, performance, menu and saved configs." })
	t:CreateSafetySection("Left")
	t:CreatePerformanceSection("Left")
	t:CreateInterfaceSection("Right")
	t:CreateConfigSection("Configs")
	self:CreateThemesTab()
	return t
end
function Window:CreateInfoTab(o)
	if self:_tab("Info") then return self:_tab("Info") end
	o = o or {}
	local t = self:CreateTab({ Name = "Info", Icon = "info", Desc = o.Desc or "Community, rules and script details." })
	local a = t:CreateSection({ Name = "Community", Icon = "users", Side = "Left" })
	local function copyRow(name, link, icon)
		a:CreateButton({ Name = name, Desc = link, Icon = icon, Callback = function()
			local ok = pcall(function() setclipboard("https://" .. link) end)
			UI:Notify({ Title = ok and "Link copied" or "Could not copy", Content = link, Duration = 3 })
		end })
	end
	copyRow("Discord", o.Discord or "dc.gg/nexsushub", "users")
	copyRow("Website", o.Website or "nexsushub-scripts.vercel.app", "globe")
	local d = t:CreateSection({ Name = "Script", Icon = "code", Side = "Left" })
	d:CreateInfo({ Name = "Hub", Value = self.titleLabel.Text })
	d:CreateInfo({ Name = "Menu version", Value = "NEXUSHUB UI " .. UI.Version })
	d:CreateInfo({ Name = "Place ID", Value = tostring(game.PlaceId) })
	local r = t:CreateSection({ Name = "Rules", Icon = "shield", Side = "Right" })
	for n, x in ipairs(o.Rules or { "Use at your own risk: scripts can get an account banned.", "Do not share your key.", "Do not resell or re-upload the script.", "Found a bug? Report it on Discord." }) do
		r:CreateLabel(n .. ". " .. tostring(x))
	end
	return t
end

function UI:CreateWindow(o)
	o = o or {}
	local slot = o.Slot or "NexusHubWindow"
	if ENV[slot] then pcall(function() ENV[slot]:Destroy() end) end
	local themeName = "Nexus"
	for _, n in ipairs(THEME_NAMES) do if o.Theme == n then themeName = n end end
	local folder = tostring(o.ConfigFolder or o.Title or "Hub"):gsub("[^%w%-_ ]", "_")
	local win = setmetatable({
		conns = {}, binds = {}, painters = {}, tabs = {}, toggles = {}, flags = {}, pins = {}, ticks = {}, loops = {}, grads = {}, snow = { loops = {} }, themeName = themeName,
		userScale = 1, key = o.ToggleKey or Enum.KeyCode.RightShift, onClose = o.OnClose, autoSave = o.AutoSave == true,
		folder = "NexusHub/" .. folder, Touch = UIS.TouchEnabled and not UIS.KeyboardEnabled,
	}, Window)
	-- ENV.NexusHubPreview = Vector2 shows the phone layout on a PC at that screen size
	local preview = ENV.NexusHubPreview
	if o.Touch ~= nil then win.Touch = o.Touch end
	if preview then win.Touch = true end
	win:SetTheme(type(o.Theme) == "table" and o.Theme or themeName)
	ENV[slot] = win
	win.slot = slot
	currentScale = function() return win.scale and win.scale.Scale or 1 end
	win.gui = screenGui("NexusHub", 10000)
	-- the brand is always in the header, so a hub titled "NEXUSHUB" shows its subtitle (the game) instead
	local title, sub = tostring(o.Title or "Hub"), o.Subtitle
	if title:upper():gsub("%s", "") == "NEXUSHUB" and sub then title, sub = tostring(sub), nil end

	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	if preview then vp = preview end
	local size = win.Touch and not o.Small and UDim2.fromOffset(780, 440) or o.Size or UDim2.fromOffset(880, 580)
	local w = math.max(math.min(size.X.Offset, vp.X - (win.Touch and 110 or 40)), 420)
	local hgt = math.max(math.min(size.Y.Offset, vp.Y - (win.Touch and 24 or 80)), 260)
	local root = new("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, hgt), Active = true }, win.gui)
	win.root = root
	win.scale = new("UIScale", {}, root)
	corner(root, 14)
	win:_bind(root, "BackgroundColor3", "Background")
	win:_bind(root, "BackgroundTransparency", "Glass")
	local aura = clear("Frame", { Name = "Aura", ZIndex = 0, ClipsDescendants = true, Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10) }, root)
	local function blob(from, to, radius, time_)
		local b = clear("Frame", { Position = from, Size = UDim2.new() }, aura)
		for i = 1, 9 do
			local r = radius * i / 9
			local c = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(r * 2, r * 2), BackgroundTransparency = 0.955 }, b)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, c)
			win:_bind(c, "BackgroundColor3", "Accent")
		end
		loop(win, b, time_, SINE, true, 0, { Position = to })
	end
	blob(UDim2.fromScale(0.3, 0.12), UDim2.fromScale(0.62, 0.3), 230, 9)
	if not win.Touch then
		local spot, last = clear("Frame", { Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new() }, aura), 0
		for i = 1, 7 do
			local c = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(i * 40, i * 40), BackgroundTransparency = 0.94 }, spot)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, c)
			win:_bind(c, "BackgroundColor3", "Accent2")
		end
		win:_on(UIS.InputChanged, function(i)
			if i.UserInputType ~= Enum.UserInputType.MouseMovement or not fxOn or not win.shown or os.clock() - last < 0.05 then return end
			last = os.clock()
			local sc = win.scale.Scale
			tw(spot, 0.4, { Position = UDim2.fromOffset((i.Position.X - aura.AbsolutePosition.X) / sc, (i.Position.Y - aura.AbsolutePosition.Y) / sc) })
		end)
	end
	blob(UDim2.fromScale(0.85, 0.95), UDim2.fromScale(0.5, 0.75), 200, 11)
	local edge = new("UIStroke", { Thickness = 2, Color = WHITE }, root)
	local light = new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 0) }) }, edge)
	loop(win, light, 5, LINEAR, false, 0, { Rotation = 360 })
	win:_grad(function(t) light.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, t.Accent), ColorSequenceKeypoint.new(0.5, t.Accent2), ColorSequenceKeypoint.new(1, t.Accent) }) end)
	for i = 1, 4 do
		local g = clear("Frame", { Name = "Glow", ZIndex = -1, Size = UDim2.fromScale(1, 1) }, root)
		corner(g, 14)
		win:_bind(new("UIStroke", { Thickness = 1.5 + i * 3, Transparency = 0.86 + i * 0.02 }, g), "Color", "Accent")
	end

	-- top bar
	local TOP, FOOT, RAIL = win.Touch and 42 or 54, win.Touch and 24 or 30, win.Touch and 74 or 90
	local bar = clear("Frame", { Size = UDim2.new(1, 0, 0, TOP), Active = true }, root)
	local logo = emblem(bar, 30)
	logo.AnchorPoint, logo.Position = Vector2.new(0.5, 0.5), UDim2.new(0, math.floor(RAIL / 2), 0.5, 0)
	loop(win, logo, 1.8, SINE, true, 0, { Size = UDim2.fromOffset(35, 35) })
	local names = clear("Frame", { Position = UDim2.fromOffset(RAIL, 0), Size = UDim2.new(1, -RAIL - (o.Small and 90 or win.Touch and 210 or 250), 1, 0), ClipsDescendants = true }, bar)
	local function hlist(p, gap, align)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = align, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, gap), SortOrder = ORDER }, p)
	end
	hlist(names, 0, Enum.HorizontalAlignment.Left)
	local function word(parent, text, font, size2, key, order)
		return win:_bind(clear("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), Text = text, Font = font, TextSize = size2, LayoutOrder = order }, parent), "TextColor3", key)
	end
	local function pill(parent, text, order, key)
		local p = new("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), Text = text, Font = MED, TextSize = 13, LayoutOrder = order }, parent)
		pad(p, 8, 8)
		corner(p, 6)
		win:_bind(p, "BackgroundColor3", "Well")
		return win:_bind(p, "TextColor3", key)
	end
	word(names, "NEXUS", BOLD, 19, "Text", 1)
	word(names, "HUB", BOLD, 19, "Accent", 2)
	word(names, "   /   ", REG, 17, "SubText", 3)
	win.titleLabel = word(names, title, MED, 16, "Text", 4)
	if sub then
		word(names, "   ", REG, 14, "SubText", 5)
		pill(names, tostring(sub), 6, "SubText")
	end
	word(names, "   ", REG, 14, "SubText", 7)
	pill(names, win.Touch and "Mobile" or "PC", 8, "SubText")
	word(names, "  ", REG, 14, "SubText", 9)
	win.keyPill = pill(names, "", 10, "Accent")
	win:SetKeyExpiry(o.KeyExpires or ENV.NexusHubKeyExpires)
	local function topButton(x, text, fn)
		local b = clear("TextButton", { AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.fromOffset(30, 30), Text = text, Font = MED, TextSize = 20 }, bar)
		corner(b, 8)
		win:_bind(b, "BackgroundColor3", "Well")
		win:_bind(b, "TextColor3", "SubText")
		b.MouseEnter:Connect(function()
			b.BackgroundColor3 = text == "×" and rgb(236, 66, 82) or win.theme.Accent
			tw(b, 0.15, { BackgroundTransparency = 0, TextColor3 = WHITE, TextSize = 24 })
		end)
		b.MouseLeave:Connect(function() tw(b, 0.25, { BackgroundTransparency = 1, TextColor3 = win.theme.SubText, TextSize = 20 }) end)
		b.Activated:Connect(fn)
	end
	topButton(-10, "×", function() win:Destroy() end)
	topButton(-42, "–", function() win:Toggle(false) end)
	local sbox = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -80, 0.5, 0), Size = UDim2.fromOffset(win.Touch and 120 or 160, 30) }, bar)
	corner(sbox, 8)
	sbox.Visible = not o.Small
	win:_bind(sbox, "BackgroundColor3", "Element")
	win:_bind(new("UIStroke", {}, sbox), "Color", "Line")
	win:_bind(clear("ImageLabel", { Image = iconId("search"), Position = UDim2.new(0, 9, 0.5, -7), Size = UDim2.fromOffset(14, 14) }, sbox), "ImageColor3", "SubText")
	local sst = sbox:FindFirstChildOfClass("UIStroke")
	local search = clear("TextBox", { Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -36, 1, 0), Text = "", PlaceholderText = "Search", ClearTextOnFocus = false, ClipsDescendants = true, Font = MED, TextSize = 15, TextXAlignment = LEFT }, sbox)
	win:_bind(search, "TextColor3", "Text")
	win:_bind(search, "PlaceholderColor3", "SubText")
	search.Focused:Connect(function() tw(sst, 0.2, { Color = win.theme.Accent }) tw(sbox, 0.35, { Size = UDim2.fromOffset(win.Touch and 140 or 200, 30) }, BACK) end)
	search.FocusLost:Connect(function() tw(sst, 0.2, { Color = win.theme.Line }) tw(sbox, 0.3, { Size = UDim2.fromOffset(win.Touch and 120 or 160, 30) }) end)
	search:GetPropertyChangedSignal("Text"):Connect(function() win:_search(search.Text) end)

	-- icon rail
	local rail = clear("Frame", { Position = UDim2.fromOffset(0, TOP), Size = UDim2.new(0, RAIL, 1, -TOP) }, root)
	local dock = new("Frame", { Name = "Dock", ZIndex = 0, BackgroundTransparency = 0.45, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, -8) }, rail)
	corner(dock, 12)
	win:_bind(dock, "BackgroundColor3", "Sidebar")
	win:_bind(new("UIStroke", { Transparency = 0.35 }, dock), "Color", "Line")
	win.rail = clear("ScrollingFrame", { Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 1, win.Touch and -18 or -66), ScrollBarThickness = 0, CanvasSize = UDim2.new() }, rail)
	win.railGlow = new("Frame", { ZIndex = 0, Size = UDim2.new(1, 0, 0, win.Touch and 48 or 47) }, win.rail)
	corner(win.railGlow, 9)
	win.railGlow.BackgroundColor3 = WHITE
	local rg = new("UIGradient", { Rotation = 60 }, win.railGlow)
	win:_grad(function(t) rg.Color = ColorSequence.new(t.Accent, t.Accent:Lerp(t.Accent2, 0.75)) end)
	local halo = win:_bind(new("UIStroke", { Thickness = 2, Transparency = 0.5 }, win.railGlow), "Color", "Accent")
	loop(win, halo, 1.4, SINE, true, 0, { Thickness = 5, Transparency = 0.85 })
	if not win.Touch then
		local av = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(34, 34), Image = "rbxthumb://type=AvatarHeadShot&id=" .. LP.UserId .. "&w=150&h=150" }, rail)
		corner(av, 17)
		win:_bind(av, "BackgroundColor3", "Well")
		win:_bind(new("UIStroke", { Thickness = 2, Transparency = 0.2 }, av), "Color", "Accent")
	end

	-- pages
	win.pages = new("Frame", { Position = UDim2.fromOffset(RAIL, TOP), Size = UDim2.new(1, -RAIL - 8, 1, -TOP - FOOT), ClipsDescendants = true }, root)
	corner(win.pages, 11)
	win:_bind(win.pages, "BackgroundColor3", "Sidebar")
	win.pages.BackgroundTransparency = 0.45
	win:_bind(new("UIStroke", { Transparency = 0.35 }, win.pages), "Color", "Line")
	for i = 1, 12 do
		local d = 2 + i % 2
		local p = new("Frame", { Name = "Spark", ZIndex = 0, BackgroundTransparency = 0.55, Position = UDim2.new((i * 0.083 + 0.02) % 1, 0, 1, 6), Size = UDim2.fromOffset(d, d) }, win.pages)
		corner(p, 2)
		win:_bind(p, "BackgroundColor3", "Accent")
		loop(win, p, 7 + (i * 1.3) % 5, LINEAR, false, (i * 0.9) % 5, { Position = UDim2.new((i * 0.083 + 0.07) % 1, 0, 0, -8), BackgroundTransparency = 1 })
	end
	local flakes = {}
	for i = 1, 18 do
		local d = 3 + i % 3
		local x = (i * 0.0615 + (i % 4) * 0.11) % 1
		local p = new("Frame", { Name = "Snow", Visible = false, ZIndex = 4, BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, Position = UDim2.new(x, 0, 0, -10), Size = UDim2.fromOffset(d, d) }, win.pages)
		corner(p, 3)
		flakes[i] = p
		loop(win.snow, p, 5 + (i * 1.7) % 5, LINEAR, false, (i * 1.1) % 5, { Position = UDim2.new(x + (i % 2 == 0 and 0.07 or -0.07), 0, 1, 8) })
	end
	win:_onTheme(function()
		for _, p in ipairs(flakes) do p.Visible = win.theme.Snow == true end
		win:_fx()
	end)
	win.veil = new("Frame", { Name = "Veil", ZIndex = 5, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, win.pages)
	corner(win.veil, 11)
	win:_bind(win.veil, "BackgroundColor3", "Sidebar")

	-- status bar
	local foot = clear("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, FOOT) }, root)
	win.statusDot = new("Frame", { Position = UDim2.new(0, RAIL + 4, 0.5, -3), Size = UDim2.fromOffset(6, 6) }, foot)
	corner(win.statusDot, 3)
	win:_onTheme(function() win.statusDot.BackgroundColor3 = win.statusColor or win.theme.Accent end)
	win.statusLabel = clear("TextLabel", { Position = UDim2.fromOffset(RAIL + 17, 0), Size = UDim2.new(0.5, -RAIL, 1, 0), Text = "Ready", Font = MED, TextSize = 14, TextXAlignment = LEFT, TextTruncate = CUT }, foot)
	win:_bind(win.statusLabel, "TextColor3", "SubText")
	local right = clear("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -26, 0, 0), Size = UDim2.new(0.5, 0, 1, 0) }, foot)
	hlist(right, 8, Enum.HorizontalAlignment.Right)
	local perf = word(right, "", MED, 14, "SubText", 1)
	win.keyLabel = pill(right, win.key.Name, 2, "Text")
	win.keyLabel.Visible = not win.Touch
	word(right, "Toggle menu", MED, 14, "SubText", 3).Visible = not win.Touch
	local frames, since = 0, os.clock()
	win:_on(RunService.RenderStepped, function()
		frames = frames + 1
		if win.theme.Rainbow and fxOn and win.shown and os.clock() - (win.hueAt or 0) > 0.1 then
			win.hueAt = os.clock()
			win:_hue()
		end
		local dt = os.clock() - since
		if dt >= 1 then
			local ok, ping = pcall(function() return LP:GetNetworkPing() * 1000 end)
			perf.Text = math.floor(frames / dt + 0.5) .. " FPS" .. (ok and ("   " .. math.floor(ping + 0.5) .. " ms") or "") .. "  "
			win.fps = math.floor(frames / dt + 0.5)
			win.ping = ok and math.floor(ping + 0.5) .. " ms" or "-"
			frames, since = 0, os.clock()
			win:_keyTick()
			for _, f in ipairs(win.ticks) do pcall(f) end
		end
	end)

	-- two card columns, one when the window is narrow
	local function measure()
		local narrow = root.Size.X.Offset < 740
		if narrow ~= win.narrow then
			win.narrow = narrow
			for _, t in ipairs(win.tabs) do t:_relayout() end
		end
	end
	measure()
	root:GetPropertyChangedSignal("Size"):Connect(measure)

	-- move and resize
	local from, at, startSize
	win:_drag(bar, function(p)
		tw(root, 0.14, { Position = UDim2.new(at.X.Scale, at.X.Offset + p.X - from.X, at.Y.Scale, at.Y.Offset + p.Y - from.Y) })
	end, function(p) from, at = p, root.Position end)
	local grip = clear("TextButton", { Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(24, 24) }, root)
	for i = 1, 2 do
		win:_bind(new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(8 + i * 3, 8 + i * 3), Size = UDim2.fromOffset(15 - i * 5, 2), Rotation = -45 }, grip), "BackgroundColor3", "SubText")
	end
	win:_drag(grip, function(p)
		local s = win.scale.Scale
		local nw = math.clamp(startSize.X + (p.X - from.X) / s, 480, 1200)
		local nh = math.clamp(startSize.Y + (p.Y - from.Y) / s, 260, 800)
		root.Size = UDim2.fromOffset(nw, nh)
		root.Position = UDim2.new(at.X.Scale, at.X.Offset + (nw - startSize.X) * s / 2, at.Y.Scale, at.Y.Offset + (nh - startSize.Y) * s / 2)
	end, function(p) from, at, startSize = p, root.Position, Vector2.new(root.Size.X.Offset, root.Size.Y.Offset) end)

	-- keep the window on screen when a phone rotates or the game window shrinks
	if cam and not preview then
		win:_on(cam:GetPropertyChangedSignal("ViewportSize"), function()
			local v = cam.ViewportSize
			local want = win.Touch and not o.Small and Vector2.new(780, 440) or Vector2.new(root.Size.X.Offset, root.Size.Y.Offset)
			root.Size = UDim2.fromOffset(math.max(math.min(want.X, v.X - (win.Touch and 110 or 40)), 420), math.max(math.min(want.Y, v.Y - (win.Touch and 24 or 80)), 260))
			root.Position = UDim2.fromScale(0.5, 0.5)
			if win.rest then win.rest = root.Position end
		end)
	end

	-- quick bar
	local quick = new("Frame", { Name = "QuickBar", Visible = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 90), Size = UDim2.fromOffset(190, 0), AutomaticSize = AUTOY }, win.gui)
	corner(quick, 10)
	win:_bind(quick, "BackgroundColor3", "Background")
	win:_bind(new("UIStroke", { Transparency = 0.4 }, quick), "Color", "Accent")
	pad(quick, 5, 5, 4, 5)
	vlist(quick, 3)
	local qhead = clear("TextButton", { Text = "Quick bar", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 1, Font = BOLD, TextSize = 14, TextXAlignment = LEFT }, quick)
	pad(qhead, 9, 0)
	win:_bind(qhead, "TextColor3", "SubText")
	win.quick = quick
	win:_drag(qhead, function(p)
		quick.Position = UDim2.new(at.X.Scale, at.X.Offset + p.X - from.X, at.Y.Scale, at.Y.Offset + p.Y - from.Y)
	end, function(p) from, at = p, quick.Position end)
	win.flags.NX_Pins = {
		Get = function()
			local out = {}
			for h in pairs(win.pins) do if h._flag then out[#out + 1] = h._flag end end
			return out
		end,
		Set = function(_, v)
			for _, f in ipairs(type(v) == "table" and v or {}) do
				local h = win.flags[f]
				if h and h._name then win:Pin(h, true) end
			end
		end,
	}

	-- round button that brings the menu back
	local bubble = new("TextButton", { Name = "Open", Visible = false, Text = "", AutoButtonColor = false, Position = UDim2.new(0, 20, 0.3, 0), Size = UDim2.fromOffset(48, 48) }, win.gui)
	corner(bubble, 24)
	win:_bind(bubble, "BackgroundColor3", "Background")
	win:_bind(new("UIStroke", { Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, bubble), "Color", "Accent")
	local be = emblem(bubble, 32)
	be.AnchorPoint, be.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	win.bubble = bubble
	win.bubbleScale = new("UIScale", {}, bubble)
	local ring = clear("Frame", { ZIndex = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(48, 48) }, bubble)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
	local rs = win:_bind(new("UIStroke", { Thickness = 2, Transparency = 0.2 }, ring), "Color", "Accent")
	win.ringTween = TweenService:Create(ring, TweenInfo.new(1.5, SINE, Enum.EasingDirection.Out, -1), { Size = UDim2.fromOffset(76, 76) })
	win:_on(ring:GetPropertyChangedSignal("Size"), function() rs.Transparency = 0.2 + (ring.Size.X.Offset - 48) / 28 * 0.8 end)
	local moved = false
	win:_drag(bubble, function(p)
		local d = p - from
		if math.abs(d.X) + math.abs(d.Y) > 8 then moved = true end
		if moved then bubble.Position = UDim2.new(at.X.Scale, at.X.Offset + d.X, at.Y.Scale, at.Y.Offset + d.Y) end
	end, function(p) from, at, moved = p, bubble.Position, false end)
	bubble.Activated:Connect(function() if not moved then win:Toggle(true) end end)

	win:_on(UIS.InputBegan, function(i)
		if i.KeyCode == win.key and not win.binding and not UIS:GetFocusedTextBox() then win:Toggle() end
	end)
	if o.Intro ~= false then
		local cover = new("CanvasGroup", { ZIndex = 50, Size = UDim2.fromScale(1, 1), BackgroundColor3 = win.theme.Background }, root)
		corner(cover, 14)
		local em = emblem(cover, 76)
		local es = new("UIScale", { Scale = 0.4 }, em)
		tw(es, 0.35, { Scale = 1 }, BACK)
		em.Rotation = -40
		tw(em, 0.35, { Rotation = 0 }, BACK)
		em.AnchorPoint, em.Position = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, -34)
		clear("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 14), Size = UDim2.fromOffset(300, 28), Text = "NEXUSHUB", Font = BOLD, TextSize = 26, TextColor3 = win.theme.Text }, cover)
		clear("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 42), Size = UDim2.fromOffset(300, 18), Text = title, Font = REG, TextSize = 15, TextColor3 = win.theme.SubText }, cover)
		local rail2 = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 74), Size = UDim2.fromOffset(170, 4), BackgroundColor3 = win.theme.Well }, cover)
		corner(rail2, 2)
		local load = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = win.theme.Accent }, rail2)
		corner(load, 2)
		tw(load, 0.4, { Size = UDim2.fromScale(1, 1) })
		task.delay(0.4, function()
			tw(cover, 0.2, { GroupTransparency = 1 })
			task.wait(0.22)
			cover:Destroy()
		end)
	end
	win:Toggle(true)
	win.opts = o
	win.defaults = o.DefaultTabs ~= false
	if win.defaults then win:CreateHomeTab({ Discord = o.Discord }) end
	return win
end

for _, group in ipairs({ Elements, Tab, Section, Window }) do
	for k, f in pairs(group) do
		if type(f) == "function" and k:sub(1, 1) ~= "_" then group[k] = raised(f) end
	end
end
UI.Notify = raised(UI.Notify)

function UI:Reset()
	if ENV.NexusHubWindow then ENV.NexusHubWindow:Destroy() end
	if noteGui then noteGui:Destroy() noteGui = nil notes = {} end
end

---------------------------------------------------------------- loader: the main menu, small, with Key and Info
function UI:CreateLoader(o)
	o = o or {}
	local GOOD, BAD = rgb(60, 205, 125), rgb(240, 72, 88)
	local win = self:CreateWindow({
		Title = o.Game or "Loader", Subtitle = o.Version, Theme = o.Theme, ToggleKey = o.ToggleKey, Small = true,
		Size = o.Size or UDim2.fromOffset(590, 420), ConfigFolder = "Loader", DefaultTabs = false, Slot = "NexusHubLoaderUI", Intro = false, OnClose = o.OnClose,
	})
	local L = { Window = win }
	local t = win:CreateTab({ Name = "Key", Icon = "key", Avatar = true, Title = o.Title or ("Hi, " .. LP.DisplayName), Desc = o.Desc or "Enter your key to start the script." })
	local sec = t:CreateSection({ Name = "Enter your key", Icon = "lock", Side = "Left" })

	-- key field
	local kr = makeRow(sec, {}, 50)
	local ktile = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 27, 0.5, 0), Size = UDim2.fromOffset(31, 31) }, kr._head)
	corner(ktile, 9)
	win:_bind(ktile, "BackgroundColor3", "Active")
	local kic = win:_bind(clear("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(17, 17), Image = iconId("key") }, ktile), "ImageColor3", "Accent")
	local input = clear("TextBox", { Position = UDim2.fromOffset(53, 0), Size = UDim2.new(1, -92, 1, 0), Text = "", PlaceholderText = o.Placeholder or "Paste your key here", ClearTextOnFocus = false, ClipsDescendants = true, Font = MED, TextSize = 16, TextXAlignment = LEFT }, kr._head)
	win:_bind(input, "TextColor3", "Text")
	win:_bind(input, "PlaceholderColor3", "SubText")
	local wipe = win:_bind(clear("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(32, 32), Text = "×", Font = MED, TextSize = 20, Visible = false }, kr._head), "TextColor3", "SubText")
	wipe.Activated:Connect(function() input.Text = "" end)
	local function rim(color, thick) tw(kr._stroke, 0.2, { Color = color or win.theme.Line, Thickness = thick or 1 }) end
	input.Focused:Connect(function() rim(win.theme.Accent, 2) end)

	local check, getKey
	local go = sec:CreateButton({ Name = "Continue", Desc = "Check the key and start", Icon = "rocket", Callback = function() check() end })
	sec:CreateButton({ Name = "Get key", Desc = "Copies the link, open it in your browser", Icon = "globe", Callback = function() getKey() end })
	win:CreateInfoTab({ Discord = o.Discord, Website = o.Website, Rules = o.Rules })

	-- loading page: the game's own picture, its name, one line of text and a thin bar
	local cover = new("Frame", { Name = "Loading", Visible = false, Active = true, ZIndex = 8, ClipsDescendants = true, Size = UDim2.fromScale(1, 1) }, win.pages)
	corner(cover, 11)
	win:_bind(cover, "BackgroundColor3", "Background")
	local art = clear("ImageLabel", { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, Image = o.Picture or ("rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=512&h=512") }, cover)
	corner(art, 11)
	task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({ art }) end) end)
	local shade = win:_bind(new("Frame", { Size = UDim2.fromScale(1, 1) }, cover), "BackgroundColor3", "Background")
	corner(shade, 11)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.35, 0.45), NumberSequenceKeypoint.new(0.75, 0.04), NumberSequenceKeypoint.new(1, 0) }) }, shade)
	win:_bind(clear("TextLabel", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 22, 1, -58), Size = UDim2.new(1, -44, 0, 30), Text = tostring(o.Game or "Loading"), Font = BOLD, TextSize = 26, TextXAlignment = LEFT, TextTruncate = CUT }, cover), "TextColor3", "Text")
	local ps = win:_bind(clear("TextLabel", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 22, 1, -36), Size = UDim2.new(1, -100, 0, 20), Text = "", Font = REG, TextSize = 15, TextXAlignment = LEFT, TextTruncate = CUT }, cover), "TextColor3", "SubText")
	local pt = win:_bind(clear("TextLabel", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -22, 1, -36), Size = UDim2.fromOffset(60, 20), Text = "0%", Font = MED, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right }, cover), "TextColor3", "Text")
	local pb = win:_bind(new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 22, 1, -22), Size = UDim2.new(1, -44, 0, 3) }, cover), "BackgroundColor3", "Well")
	local pf = win:_bind(new("Frame", { Size = UDim2.fromScale(0, 1) }, pb), "BackgroundColor3", "Accent")
	local num = new("NumberValue", {})
	num.Changed:Connect(function(v) pt.Text = math.floor(v + 0.5) .. "%" end)

	---------------------------------------------------------------- what your code can call
	-- text in the bottom bar; kind: "good", "bad" or nil
	function L:SetStatus(text, kind)
		raise()
		win:SetStatus(text, kind == "good" and GOOD or (kind == "bad" and BAD or nil))
	end
	function L:GetKey() return (input.Text:gsub("^%s+", ""):gsub("%s+$", "")) end
	function L:SetKey(k) raise() input.Text = tostring(k or "") end
	-- unix time shows a countdown in the header, "Lifetime" shows text
	function L:SetKeyTime(v) win:SetKeyExpiry(v) end
	function L:Shake()
		raise()
		rim(BAD, 2)
		task.spawn(function()
			for _, x in ipairs({ 10, -9, 7, -5, 2, 0 }) do
				tw(input, 0.05, { Position = UDim2.fromOffset(53 + x, 0) })
				tw(ktile, 0.05, { Position = UDim2.new(0, 27 + x, 0.5, 0) })
				task.wait(0.05)
			end
			task.wait(0.8)
			if not win.dead then rim() end
		end)
	end
	function L:SetProgress(a, text)
		raise()
		a = math.clamp(tonumber(a) or 0, 0, 1)
		tw(pf, 0.22, { Size = UDim2.fromScale(a, 1) })
		tw(num, 0.22, { Value = a * 100 })
		if text then ps.Text = tostring(text) win:SetStatus(text) end
	end
	function L:ShowLoading(text)
		raise()
		win:SelectTab(t)
		cover.Visible = true
		self:SetProgress(0, text or "Starting...")
		if fxOn then
			-- the picture settles slowly, the way a camera would
			art.Size, art.Position = UDim2.fromScale(1.08, 1.08), UDim2.fromScale(-0.04, -0.04)
			TweenService:Create(art, TweenInfo.new(3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1), Position = UDim2.new() }):Play()
		end
	end
	function L:ShowKey(text, kind)
		raise()
		self.busy = false
		cover.Visible = false
		if text then self:SetStatus(text, kind) end
	end
	function L:Close()
		raise()
		if win.dead then return end
		tw(win.scale, 0.22, { Scale = win.userScale * 0.7 })
		task.wait(fxOn and 0.2 or 0)
		win:Destroy()
	end
	function L:Finish(text)
		self:SetProgress(1, text or "Ready")
		task.wait(0.3)
		self:Close()
	end

	local file = "NexusHub/" .. tostring(o.KeyFile or "key") .. ".txt"
	function L:ForgetKey() pcall(function() if isfile(file) then delfile(file) end end) end
	local function say(title, text, kind)
		L:SetStatus(text, kind)
		UI:Notify({ Title = title, Content = text, Duration = 4 })
	end
	function getKey()
		if L.busy then return end
		if not o.OnGetKey then return say("Get key", "OnGetKey is not connected yet.", "bad") end
		L.busy = true
		L:SetStatus("Preparing your link...")
		task.spawn(function()
			local ok, url, note = pcall(o.OnGetKey, L)
			raise()
			L.busy = false
			if win.dead then return end
			if ok and type(url) == "string" then
				local copied = pcall(function() setclipboard(url) end)
				say(copied and "Link copied" or "Open this link", copied and (note or "Open it in your browser to get a key.") or url, "good")
			else
				say("Get key", ok and note or "Could not get the link. Try again.", "bad")
			end
		end)
	end
	function check()
		if L.busy then return end
		local k = L:GetKey()
		if k == "" then L:Shake() return L:SetStatus("Paste your key first.", "bad") end
		if not o.OnCheckKey then return say("Key", "OnCheckKey is not connected yet.", "bad") end
		L.busy = true
		go:SetText("Checking...")
		L:SetStatus("Checking your key...")
		task.spawn(function()
			local ok, good, note = pcall(o.OnCheckKey, k, L)
			raise()
			if win.dead then return end
			go:SetText("Continue")
			if ok and good then
				if o.SaveKey ~= false then pcall(function() if not isfolder("NexusHub") then makefolder("NexusHub") end writefile(file, k) end) end
				rim(GOOD, 2)
				L:SetStatus(note or "Key accepted.", "good")
				task.wait(0.12)
				if win.dead then return end
				L:ShowLoading()
				local done, err = pcall(function() if o.OnLoad then o.OnLoad(L, k) end end)
				raise()
				if win.dead then return end
				if done then L:Finish() else warn("[NEXUSHUB] " .. tostring(err)) L:ShowKey("Loading failed. Try again.", "bad") end
			else
				L.busy = false
				L:Shake()
				say("Wrong key", ok and note or "Could not check the key. Try again.", "bad")
			end
		end)
	end
	input.FocusLost:Connect(function(pressed) rim() if pressed then check() end end)
	input:GetPropertyChangedSignal("Text"):Connect(function()
		wipe.Visible = input.Text ~= ""
		kic.Rotation = -30
		tw(kic, 0.4, { Rotation = 0 }, BACK)
	end)
	local ok, k = pcall(function() return o.SaveKey ~= false and isfile(file) and readfile(file) or nil end)
	if ok and k and k ~= "" then L:SetKey(k) L:SetStatus("Saved key found. Press Continue.", "good") else L:SetStatus("Enter your key") end
	if o.OnTrial then
		local busy = false
		L.Window.tabs[1]:CreateSection({ Name = "Try it first", Icon = "gift", Side = "Left" }):CreateButton({
			Name = "Start 24h trial", Desc = "Free, once for each player and device", Icon = "gift",
			Callback = function()
				if busy or L.busy then return end
				busy = true
				L:SetStatus("Starting your trial...")
				local ok, key, problem = pcall(o.OnTrial)
				busy = false
				if L.dead then return end
				if ok and key then
					L:SetKey(key)
					L:SetStatus("Your trial is ready. Press Continue.", "good")
					UI:Notify({ Title = "Trial ready", Content = "Your key is filled in. Press Continue.", Duration = 5 })
				else
					L:SetStatus(ok and problem or "Could not start the trial. Try again.", "bad")
				end
			end,
		})
	end
	return L
end

return UI

end)()

------------------------------ connected to the NEXUS SCRIPTS loader ------------------------------
-- The loader needs two things more: L.dead once the window is closed, and Status (why a saved key failed).
-- Premium: gold look, and a button that starts the trial.
UI.Themes["Black Gold"] = {
	Background = Color3.fromRGB(10, 9, 7), Sidebar = Color3.fromRGB(16, 14, 10), Element = Color3.fromRGB(24, 21, 15), ElementHover = Color3.fromRGB(36, 31, 21),
	Well = Color3.fromRGB(48, 41, 27), Line = Color3.fromRGB(58, 49, 31), Text = Color3.fromRGB(250, 248, 242), SubText = Color3.fromRGB(178, 166, 138),
	Accent = Color3.fromRGB(226, 172, 54), Switch = Color3.fromRGB(226, 172, 54), Accent2 = Color3.fromRGB(255, 224, 150), Glass = 0.03,
}
local create = UI.CreateLoader
function UI:CreateLoader(o)
	local L
	local closed, onClose = false, o.OnClose
	o.OnClose = function()
		closed = true
		if L then L.dead = true end
		if onClose then onClose() end
	end
	if o.Premium then
		o.Theme = UI.Themes["Black Gold"]
		o.Title, o.Desc = "NEXUSHUB Premium", "Paste your Premium key, or try it for 24 hours."
	end
	L = create(self, o)
	L.dead = closed
	if o.Status and L:GetKey() == "" then L:SetStatus(o.Status, "bad") end
	return L
end

return UI
