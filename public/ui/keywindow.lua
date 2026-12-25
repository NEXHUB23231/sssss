-- NEXUSHUB LOADER GUI v1  (plain Lua 5.1 syntax, PC + mobile)
-- Only the look: connect your own key system at the bottom of this file.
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

---------------------------------------------------------------- loader window
function UI:CreateLoader(o)
	o = o or {}
	if ENV.NexusHubLoaderUI then pcall(function() ENV.NexusHubLoaderUI:Destroy() end) end
	local T = {}
	for k, v in pairs(UI.Themes.Nexus) do T[k] = v end
	for k, v in pairs(UI.Themes[o.Theme or "Nexus"] or {}) do T[k] = v end
	local A, B = T.Accent, T.Accent2
	local GOOD, BAD = rgb(60, 205, 125), rgb(240, 72, 88)
	local L = { loops = {}, conns = {}, theme = T }
	local press = { theme = { Accent = WHITE } }
	ENV.NexusHubLoaderUI = L
	local gui = screenGui("NexusHubLoader", 10002)
	L.gui = gui

	local cam = workspace.CurrentCamera
	local vp = ENV.NexusHubPreview or (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	local touch = ENV.NexusHubPreview ~= nil or (UIS.TouchEnabled and not UIS.KeyboardEnabled)
	local W, H = math.min(740, vp.X - 40), math.min(440, vp.Y - 24)
	local tight = H < 400
	local SIDE = W < 540 and 0 or (tight and 220 or 270)
	local gap = tight and 7 or 12

	-- window
	local root = new("Frame", { Name = "Window", Active = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), BackgroundColor3 = T.Background, BackgroundTransparency = 0.03 }, gui)
	corner(root, 16)
	local scale = new("UIScale", { Scale = 0.8 }, root)
	currentScale = function() return scale.Scale end
	local edge = new("UIStroke", { Thickness = 2, Color = WHITE }, root)
	local eg = new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, A), ColorSequenceKeypoint.new(0.5, B), ColorSequenceKeypoint.new(1, A) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 0) }) }, edge)
	loop(L, eg, 5, LINEAR, false, 0, { Rotation = 360 })
	for i = 1, 4 do
		local g = clear("Frame", { ZIndex = -1, Size = UDim2.fromScale(1, 1) }, root)
		corner(g, 16)
		new("UIStroke", { Color = A, Thickness = 2 + i * 3, Transparency = 0.86 + i * 0.02 }, g)
	end
	local function sparks(parent, n, color)
		for i = 1, n do
			local d = 2 + i % 3
			local p = new("Frame", { ZIndex = 0, BackgroundColor3 = color, BackgroundTransparency = 0.4, Position = UDim2.new((i * 0.137 + 0.05) % 1, 0, 1, 4), Size = UDim2.fromOffset(d, d) }, parent)
			corner(p, 3)
			loop(L, p, 4 + (i * 1.3) % 4, LINEAR, false, (i * 0.7) % 3, { Position = UDim2.new((i * 0.137 + 0.1) % 1, 0, 0, -8), BackgroundTransparency = 1 })
		end
	end
	local function glow(parent, x, y, radius, color, tx, ty, time_)
		local g = clear("Frame", { ZIndex = 0, Position = UDim2.fromScale(x, y), Size = UDim2.new() }, parent)
		for i = 1, 8 do
			local c = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(radius * i / 4, radius * i / 4), BackgroundColor3 = color, BackgroundTransparency = 0.95 }, g)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, c)
		end
		loop(L, g, time_, SINE, true, 0, { Position = UDim2.fromScale(tx, ty) })
	end

	-- brand panel
	local brand
	if SIDE > 0 then
		brand = new("Frame", { Name = "Brand", ClipsDescendants = true, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, SIDE - 8, 1, -16), BackgroundColor3 = WHITE }, root)
		corner(brand, 12)
		local function k(at, c, n) return ColorSequenceKeypoint.new(at, Color3.new(c.R * n, c.G * n, c.B * n)) end
		local bg = new("UIGradient", { Rotation = 55, Offset = Vector2.new(-0.25, 0), Color = ColorSequence.new({ k(0, A, 0.24), k(0.4, A, 0.46), k(0.65, B, 0.62), k(1, B, 0.24) }) }, brand)
		loop(L, bg, 6, SINE, true, 0, { Offset = Vector2.new(0.25, 0) })
		sparks(brand, 10, WHITE)
		local cy = tight and 0.3 or 0.31
		for i = 0, 2 do
			local r = clear("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, cy), Size = UDim2.fromOffset(60, 60) }, brand)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, r)
			local st = new("UIStroke", { Color = WHITE, Thickness = 1.5, Transparency = 0.6 }, r)
			loop(L, r, 4.2, LINEAR, false, i * 1.4, { Size = UDim2.fromOffset(330, 330) })
			loop(L, st, 4.2, LINEAR, false, i * 1.4, { Transparency = 1 })
		end
		local z = tight and 74 or 96
		local disc = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, cy), Size = UDim2.fromOffset(z, z), BackgroundColor3 = T.Background, BackgroundTransparency = 0.25 }, brand)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
		new("UIStroke", { Color = WHITE, Transparency = 0.65, Thickness = 1.5 }, disc)
		local em = emblem(disc, z * 0.7)
		em.AnchorPoint, em.Position, em.Rotation = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), -7
		loop(L, em, 3, SINE, true, 0, { Rotation = 7 })
		clear("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, cy, z / 2 + 12), Size = UDim2.new(1, -20, 0, 28), Text = "NEXUSHUB", Font = Enum.Font.BuilderSansExtraBold, TextSize = tight and 24 or 28, TextColor3 = WHITE }, brand)
		clear("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, cy, z / 2 + 40), Size = UDim2.new(1, -20, 0, 18), Text = tostring(o.Tagline or "Premium scripts, one loader."), Font = MED, TextSize = 14, TextColor3 = rgb(206, 217, 245) }, brand)

		-- current game
		local card = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, 60), BackgroundColor3 = rgb(5, 8, 16), BackgroundTransparency = 0.4 }, brand)
		corner(card, 11)
		new("UIStroke", { Color = WHITE, Transparency = 0.82 }, card)
		local pic = new("ImageLabel", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = T.Well, Image = "rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=150&h=150" }, card)
		corner(pic, 9)
		L.gameName = clear("TextLabel", { Position = UDim2.fromOffset(62, 10), Size = UDim2.new(1, -70, 0, 20), Text = tostring(o.Game or "This game"), Font = BOLD, TextSize = 15, TextColor3 = WHITE, TextXAlignment = LEFT, TextTruncate = CUT }, card)
		L.gameDot = new("Frame", { Position = UDim2.fromOffset(62, 37), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = GOOD }, card)
		corner(L.gameDot, 4)
		loop(L, L.gameDot, 0.9, SINE, true, 0, { BackgroundTransparency = 0.65 })
		L.gameState = clear("TextLabel", { Position = UDim2.fromOffset(75, 31), Size = UDim2.new(1, -83, 0, 18), Text = tostring(o.GameStatus or "Supported"), Font = MED, TextSize = 14, TextColor3 = rgb(206, 217, 245), TextXAlignment = LEFT, TextTruncate = CUT }, card)
	end

	-- right side
	local main = clear("Frame", { Name = "Main", ClipsDescendants = true, Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.new(1, -SIDE, 1, 0) }, root)
	glow(main, 0.85, 0.15, 150, A, 0.55, 0.35, 8)
	glow(main, 0.1, 0.95, 140, B, 0.4, 0.75, 10)
	sparks(main, 8, A)
	local function topButton(x, text, fn)
		local c = new("TextButton", { ZIndex = 5, AutoButtonColor = false, BackgroundTransparency = 1, BackgroundColor3 = text == "×" and BAD or A, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, x, 0, 10), Size = UDim2.fromOffset(30, 30), Text = text, Font = MED, TextSize = 20, TextColor3 = T.SubText }, main)
		corner(c, 8)
		c.MouseEnter:Connect(function() tw(c, 0.15, { BackgroundTransparency = 0, TextColor3 = WHITE, TextSize = 24 }) end)
		c.MouseLeave:Connect(function() tw(c, 0.25, { BackgroundTransparency = 1, TextColor3 = T.SubText, TextSize = 20 }) end)
		c.Activated:Connect(fn)
	end
	topButton(-10, "×", function() L:Close() end)

	-- steps: 1 Get key, 2 Enter key, 3 Load
	local steps, names = {}, { "Get key", "Enter key", "Load" }
	local bar = clear("Frame", { Position = UDim2.fromOffset(24, tight and 13 or 18), Size = UDim2.new(1, -80, 0, 22) }, main)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7), SortOrder = ORDER }, bar)
	for i, n in ipairs(names) do
		local d = new("TextLabel", { LayoutOrder = i * 3, Size = UDim2.fromOffset(20, 20), BackgroundColor3 = T.Well, Text = tostring(i), Font = BOLD, TextSize = 13, TextColor3 = T.SubText }, bar)
		corner(d, 10)
		local t = clear("TextLabel", { LayoutOrder = i * 3 + 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), Text = n, Font = MED, TextSize = 14, TextColor3 = T.SubText }, bar)
		local line
		if i < 3 then
			line = new("Frame", { LayoutOrder = i * 3 + 2, Size = UDim2.fromOffset(tight and 16 or 24, 2), BackgroundColor3 = T.Well }, bar)
			corner(line, 1)
		end
		steps[i] = { dot = d, text = t, line = line }
	end
	function L:SetStep(n)
		for i, x in ipairs(steps) do
			local on, done = i == n, i < n
			tw(x.dot, 0.35, { BackgroundColor3 = done and GOOD or (on and A or T.Well), TextColor3 = (on or done) and WHITE or T.SubText, Size = UDim2.fromOffset(on and 22 or 20, on and 22 or 20) }, BACK)
			tw(x.text, 0.3, { TextColor3 = on and T.Text or T.SubText })
			if x.line then tw(x.line, 0.4, { BackgroundColor3 = done and GOOD or T.Well }) end
		end
	end

	local top = tight and 44 or 58
	local function page()
		local p = clear("Frame", { Position = UDim2.fromOffset(24, top), Size = UDim2.new(1, -48, 1, -top - 14) }, main)
		return p
	end

	---------------------------------------------------------------- page 1: key
	local key = page()
	vlist(key, gap)
	local head = clear("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, tight and 40 or 50) }, key)
	clear("TextLabel", { Size = UDim2.new(1, 0, 0, 28), Text = tostring(o.Title or ("Hi, " .. LP.DisplayName)), Font = Enum.Font.BuilderSansExtraBold, TextSize = tight and 22 or 27, TextColor3 = T.Text, TextXAlignment = LEFT, TextTruncate = CUT }, head)
	clear("TextLabel", { Position = UDim2.fromOffset(0, tight and 24 or 30), Size = UDim2.new(1, 0, 0, 18), Text = tostring(o.Desc or "Get a free key, paste it below and press Continue."), Font = REG, TextSize = 15, TextColor3 = T.SubText, TextXAlignment = LEFT, TextTruncate = CUT }, head)

	-- service picker
	local services, picked, cards = o.Services or {}, 1, {}
	if #services > 0 then
		local row = clear("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, tight and 42 or 52) }, key)
		local function paint()
			for i, c in ipairs(cards) do
				local on = i == picked
				tw(c.frame, 0.25, { BackgroundColor3 = on and T.Element:Lerp(A, 0.22) or T.Element })
				tw(c.stroke, 0.25, { Color = on and A or T.Line, Thickness = on and 1.8 or 1 })
				tw(c.dot, 0.35, { Size = UDim2.fromOffset(on and 8 or 0, on and 8 or 0) }, BACK)
			end
		end
		for i, sv in ipairs(services) do
			local n = #services
			local f = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = T.Element, Position = UDim2.new((i - 1) / n, i == 1 and 0 or 4, 0, 0), Size = UDim2.new(1 / n, (i == 1 or i == n) and -4 or -8, 1, 0) }, row)
			corner(f, 9)
			local c = { frame = f, stroke = new("UIStroke", { Color = T.Line, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f) }
			clear("TextLabel", { Position = UDim2.new(0, 11, 0.5, -18), Size = UDim2.new(1, -34, 0, 19), Text = tostring(sv.Name), Font = BOLD, TextSize = 15, TextColor3 = T.Text, TextXAlignment = LEFT, TextTruncate = CUT }, f)
			clear("TextLabel", { Position = UDim2.new(0, 11, 0.5, 0), Size = UDim2.new(1, -34, 0, 17), Text = tostring(sv.Info or ""), Font = REG, TextSize = 13, TextColor3 = T.SubText, TextXAlignment = LEFT, TextTruncate = CUT }, f)
			local ring = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(15, 15), BackgroundColor3 = T.Well }, f)
			corner(ring, 8)
			c.dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(), BackgroundColor3 = A }, ring)
			corner(c.dot, 4)
			ripple(f, L)
			f.Activated:Connect(function() picked = i paint() end)
			cards[i] = c
		end
		paint()
	end

	-- key box
	local field = new("Frame", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, tight and 42 or 48), BackgroundColor3 = T.Element }, key)
	corner(field, 10)
	local fs = new("UIStroke", { Color = T.Line }, field)
	local fi = clear("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(18, 18), Image = iconId("key"), ImageColor3 = A }, field)
	local input = clear("TextBox", { Position = UDim2.fromOffset(43, 0), Size = UDim2.new(1, -92, 1, 0), Text = "", PlaceholderText = tostring(o.Placeholder or "Paste your key here"), PlaceholderColor3 = T.SubText, ClearTextOnFocus = false, ClipsDescendants = true, Font = MED, TextSize = 16, TextColor3 = T.Text, TextXAlignment = LEFT }, field)
	local wipe = clear("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(32, 32), Text = "×", Font = MED, TextSize = 20, TextColor3 = T.SubText, Visible = false }, field)
	wipe.Activated:Connect(function() input.Text = "" end)
	input.Focused:Connect(function() tw(fs, 0.2, { Color = A, Thickness = 2 }) tw(fi, 0.35, { Size = UDim2.fromOffset(21, 21), Rotation = -20 }, BACK) end)

	-- buttons
	local function button(parent, text, icon, primary, pos, size, fn)
		local f = new("TextButton", { Text = "", AutoButtonColor = false, Position = pos, Size = size, BackgroundColor3 = primary and WHITE or T.Element }, parent)
		corner(f, 10)
		local st = new("UIStroke", { Color = primary and A or T.Line, Transparency = primary and 0.3 or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
		local g
		if primary then
			g = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-0.3, 0), Color = ColorSequence.new(A, B) }, f)
			loop(L, g, 2.6, SINE, true, 0, { Offset = Vector2.new(0.3, 0) })
		end
		local tint = primary and WHITE or T.Text
		local box_ = clear("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, f)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = ORDER }, box_)
		local ic = clear("ImageLabel", { LayoutOrder = 1, Size = UDim2.fromOffset(17, 17), Image = iconId(icon), ImageColor3 = primary and WHITE or A }, box_)
		local tx = clear("TextLabel", { LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 20), Text = text, Font = BOLD, TextSize = 16, TextColor3 = tint }, box_)
		local pop = new("UIScale", {}, box_)
		f.MouseEnter:Connect(function() tw(pop, 0.3, { Scale = 1.07 }, BACK) tw(st, 0.2, { Color = A, Thickness = 2 }) end)
		f.MouseLeave:Connect(function() tw(pop, 0.25, { Scale = 1 }) tw(st, 0.3, { Color = primary and A or T.Line, Thickness = 1 }) end)
		ripple(f, primary and press or L)
		f.Activated:Connect(function()
			pop.Scale = 0.88
			tw(pop, 0.4, { Scale = 1 }, BACK)
			fn()
		end)
		return { frame = f, text = tx, icon = ic }
	end
	local row = clear("Frame", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, tight and 40 or 46) }, key)
	local getBtn, goBtn

	-- message line
	local msg = clear("Frame", { LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 20) }, key)
	local md = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 1, 0.5, 0), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = T.SubText }, msg)
	corner(md, 4)
	local mt = clear("TextLabel", { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -16, 1, 0), Text = "", Font = MED, TextSize = 14, TextColor3 = T.SubText, TextXAlignment = LEFT, TextTruncate = CUT }, msg)
	-- kind: "good", "bad", "busy" or nil
	function L:SetStatus(text, kind)
		local c = kind == "good" and GOOD or (kind == "bad" and BAD or (kind == "busy" and A or T.SubText))
		mt.Text = tostring(text)
		mt.TextTransparency, mt.Position = 1, UDim2.fromOffset(26, 0)
		tw(mt, 0.3, { TextTransparency = 0, Position = UDim2.fromOffset(16, 0), TextColor3 = kind and c or T.SubText })
		tw(md, 0.3, { BackgroundColor3 = c })
	end
	function L:Shake()
		local home = UDim2.fromScale(0, 0)
		tw(fs, 0.1, { Color = BAD, Thickness = 2 })
		task.spawn(function()
			for _, x in ipairs({ 9, -8, 6, -4, 2, 0 }) do
				tw(input, 0.05, { Position = UDim2.fromOffset(43 + x, 0) })
				tw(fi, 0.05, { Position = UDim2.new(0, 14 + x, 0.5, 0) })
				task.wait(0.05)
			end
			task.wait(0.8)
			if not L.dead then tw(fs, 0.4, { Color = T.Line, Thickness = 1 }) end
		end)
	end

	-- links under a thin line
	local links = clear("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -14), Size = UDim2.new(1, -48, 0, 26) }, main)
	local lx = 0
	local function link(name, icon, url)
		if not url then return end
		local f = clear("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(lx, 0), Size = UDim2.fromOffset(96, 26) }, links)
		local ic = clear("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(15, 15), Image = iconId(icon), ImageColor3 = T.SubText }, f)
		local tx = clear("TextLabel", { Position = UDim2.fromOffset(21, 0), Size = UDim2.new(1, -21, 1, 0), Text = name, Font = MED, TextSize = 14, TextColor3 = T.SubText, TextXAlignment = LEFT }, f)
		f.MouseEnter:Connect(function() tw(ic, 0.2, { ImageColor3 = A }) tw(tx, 0.2, { TextColor3 = T.Text }) end)
		f.MouseLeave:Connect(function() tw(ic, 0.3, { ImageColor3 = T.SubText }) tw(tx, 0.3, { TextColor3 = T.SubText }) end)
		f.Activated:Connect(function() L:Copy(url, name .. " link copied") end)
		lx = lx + 100
	end
	link("Discord", "users", o.Discord)
	link("Website", "globe", o.Website)
	clear("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 120, 1, 0), Text = tostring(o.Version or ""), Font = MED, TextSize = 14, TextColor3 = T.SubText, TextXAlignment = Enum.TextXAlignment.Right }, links)

	function L:Copy(text, done)
		local ok = pcall(function() setclipboard(text) end)
		self:SetStatus(ok and (done or "Copied") or text, ok and "good" or nil)
		return ok
	end

	---------------------------------------------------------------- page 2: loading
	local load_ = page()
	load_.Visible = false
	local rz = tight and 92 or 120
	local ringBox = clear("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, tight and 4 or 14), Size = UDim2.fromOffset(rz, rz) }, load_)
	local ringBack = clear("Frame", { Size = UDim2.fromScale(1, 1) }, ringBox)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, ringBack)
	new("UIStroke", { Color = T.Well, Thickness = 5 }, ringBack)
	local ringTop = clear("Frame", { Size = UDim2.fromScale(1, 1) }, ringBox)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, ringTop)
	local rs = new("UIStroke", { Color = WHITE, Thickness = 5 }, ringTop)
	local rg = new("UIGradient", { Color = ColorSequence.new(A, B), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.2), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) }) }, rs)
	loop(L, rg, 1.1, LINEAR, false, 0, { Rotation = 360 })
	local le = emblem(ringBox, rz * 0.56)
	le.AnchorPoint, le.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	local tick_ = clear("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Text = "✓", Font = BOLD, TextSize = 1, TextTransparency = 1, TextColor3 = GOOD }, ringBox)
	local y = rz + (tight and 14 or 34)
	local pt = clear("TextLabel", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 30), Text = "0%", Font = Enum.Font.BuilderSansExtraBold, TextSize = 28, TextColor3 = T.Text }, load_)
	local ps = clear("TextLabel", { Position = UDim2.fromOffset(0, y + 31), Size = UDim2.new(1, 0, 0, 20), Text = "", Font = MED, TextSize = 15, TextColor3 = T.SubText, TextTruncate = CUT }, load_)
	local pb = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y + 62), Size = UDim2.new(0.8, 0, 0, 7), BackgroundColor3 = T.Well }, load_)
	corner(pb, 4)
	local pf = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE }, pb)
	corner(pf, 4)
	new("UIGradient", { Color = ColorSequence.new(B, A) }, pf)
	local shownPct = new("NumberValue", { Value = 0 })
	shownPct.Changed:Connect(function(v) pt.Text = math.floor(v + 0.5) .. "%" end)

	-- SetProgress(0..1, "text")
	function L:SetProgress(a01, text)
		a01 = math.clamp(tonumber(a01) or 0, 0, 1)
		tw(pf, 0.45, { Size = UDim2.fromScale(a01, 1) })
		tw(shownPct, 0.45, { Value = a01 * 100 })
		if text then
			ps.Text = tostring(text)
			ps.TextTransparency = 1
			tw(ps, 0.3, { TextTransparency = 0 })
		end
	end
	local function slide(from, to, dir)
		tw(from, 0.28, { Position = UDim2.new(0, 24 - 60 * dir, 0, top) })
		task.delay(0.12, function() from.Visible = false end)
		to.Position = UDim2.new(0, 24 + 90 * dir, 0, top)
		to.Visible = true
		tw(to, 0.45, { Position = UDim2.new(0, 24, 0, top) })
	end
	function L:ShowLoading(text)
		if self.loading then return end
		self.loading = true
		self:SetStep(3)
		links.Visible = false
		slide(key, load_, 1)
		self:SetProgress(0, text or "Starting...")
	end
	function L:ShowKey(text, kind)
		if self.loading then
			self.loading = false
			links.Visible = true
			slide(load_, key, -1)
		end
		self.busy = false
		self:SetStep(2)
		if text then self:SetStatus(text, kind) end
	end
	-- green tick, then the window closes
	function L:Finish(text)
		self:SetProgress(1, text or "Ready. Have fun!")
		tw(le, 0.25, { Size = UDim2.fromOffset(0, 0) })
		rs.Color = GOOD
		rg.Transparency = NumberSequence.new(0)
		rg.Color = ColorSequence.new(WHITE)
		tw(tick_, 0.5, { TextSize = rz * 0.55, TextTransparency = 0 }, BACK)
		task.wait(1.1)
		self:Close()
	end
	function L:SetGame(name, status, ok)
		if not L.gameName then return end
		L.gameName.Text = tostring(name)
		if status then L.gameState.Text = tostring(status) end
		if ok ~= nil then L.gameDot.BackgroundColor3 = ok and GOOD or BAD end
	end
	function L:GetKey() return (input.Text:gsub("^%s+", ""):gsub("%s+$", "")) end
	function L:SetKey(k) input.Text = tostring(k or "") end
	function L:Close()
		if self.dead then return end
		tw(scale, 0.22, { Scale = 0.75 })
		tw(root, 0.22, { Position = UDim2.new(root.Position.X.Scale, root.Position.X.Offset, root.Position.Y.Scale, root.Position.Y.Offset + 40) })
		task.wait(fxOn and 0.2 or 0)
		self:Destroy()
		fire(o.OnClose)
	end
	function L:Destroy()
		if self.dead then return end
		self.dead = true
		for _, c in ipairs(self.conns) do c:Disconnect() end
		gui:Destroy()
		if ENV.NexusHubLoaderUI == self then ENV.NexusHubLoaderUI = nil end
	end

	-- saved key
	local file = "NexusHub/" .. tostring(o.KeyFile or "key") .. ".txt"
	function L:RememberKey(k)
		pcall(function()
			if not isfolder("NexusHub") then makefolder("NexusHub") end
			writefile(file, tostring(k))
		end)
	end
	function L:ForgetKey() pcall(function() if isfile(file) then delfile(file) end end) end

	-- actions
	local function getKey()
		if L.busy then return end
		if not o.OnGetKey then return L:SetStatus("OnGetKey is not connected yet.", "bad") end
		L.busy = true
		L:SetStatus("Preparing your link...", "busy")
		task.spawn(function()
			local ok, url, note = pcall(o.OnGetKey, services[picked] and services[picked].Name or nil, L)
			L.busy = false
			if L.dead then return end
			if ok and type(url) == "string" then
				if L:Copy(url, note or "Link copied. Open it in your browser.") then L:SetStep(2) end
			else
				L:SetStatus(ok and note or "Could not get the link. Try again.", "bad")
			end
		end)
	end
	local function check()
		if L.busy then return end
		local k = L:GetKey()
		if k == "" then L:Shake() return L:SetStatus("Paste your key first.", "bad") end
		if not o.OnCheckKey then return L:SetStatus("OnCheckKey is not connected yet.", "bad") end
		L.busy = true
		goBtn.text.Text = "Checking..."
		L:SetStatus("Checking your key...", "busy")
		task.spawn(function()
			local ok, good, note = pcall(o.OnCheckKey, k, L)
			if L.dead then return end
			goBtn.text.Text = "Continue"
			L.busy = false
			if ok and good then
				if o.SaveKey ~= false then L:RememberKey(k) end
				tw(fs, 0.2, { Color = GOOD, Thickness = 2 })
				L:SetStatus(note or "Key accepted.", "good")
				task.wait(0.5)
				if L.dead then return end
				L:ShowLoading()
				local done, err = pcall(function() if o.OnLoad then o.OnLoad(L, k) end end)
				if L.dead then return end
				if done then L:Finish() else warn("[NEXUSHUB] " .. tostring(err)) L:ShowKey("Loading failed. Try again.", "bad") end
			else
				L:Shake()
				L:SetStatus(ok and note or "Could not check the key. Try again.", "bad")
			end
		end)
	end
	getBtn = button(row, "Get key", "globe", false, UDim2.new(), UDim2.new(0.42, -5, 1, 0), getKey)
	goBtn = button(row, "Continue", "rocket", true, UDim2.new(0.42, 5, 0, 0), UDim2.new(0.58, -5, 1, 0), check)
	input.FocusLost:Connect(function(enter)
		tw(fs, 0.25, { Color = T.Line, Thickness = 1 })
		tw(fi, 0.3, { Size = UDim2.fromOffset(18, 18), Rotation = 0 })
		if enter then check() end
	end)
	input:GetPropertyChangedSignal("Text"):Connect(function()
		wipe.Visible = input.Text ~= ""
		if not L.busy and not L.loading then L:SetStep(input.Text ~= "" and 2 or 1) end
	end)

	-- drag the window
	local from, at, held
	root.InputBegan:Connect(function(i) if isPress(i) then held, from, at = i, i.Position, root.Position end end)
	table.insert(L.conns, UIS.InputChanged:Connect(function(i)
		if held and isMove(i) and (i.UserInputType ~= Enum.UserInputType.Touch or i == held) then
			tw(root, 0.14, { Position = UDim2.new(at.X.Scale, at.X.Offset + i.Position.X - from.X, at.Y.Scale, at.Y.Offset + i.Position.Y - from.Y) })
		end
	end))
	table.insert(L.conns, UIS.InputEnded:Connect(function(i) if isPress(i) then held = nil end end))

	-- opening
	L:SetStep(1)
	L:SetStatus(o.Status or "Your key is saved after the first time.")
	if o.SaveKey ~= false then
		local ok, k = pcall(function() return isfile(file) and readfile(file) or nil end)
		if ok and k and k ~= "" then L:SetKey(k) L:SetStatus("Saved key found. Press Continue.", "good") end
	end
	playLoops(L, true)
	tw(scale, 0.5, { Scale = 1 }, BACK)
	if fxOn then
		root.Position = UDim2.new(0.5, 0, 0.5, 50)
		tw(root, 0.5, { Position = UDim2.fromScale(0.5, 0.5) })
		for i, f in ipairs({ head, cards[1] and cards[1].frame.Parent or field, field, row, msg }) do
			local p = new("UIScale", { Scale = 0.85 }, f)
			TweenService:Create(p, TweenInfo.new(0.45, BACK, Enum.EasingDirection.Out, 0, false, 0.1 + i * 0.06), { Scale = 1 }):Play()
		end
	end
	return L
end

return UI
