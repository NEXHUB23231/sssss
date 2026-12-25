-- NEXUSHUB FULL-SCREEN LOADER GUI v4  (plain Lua 5.1 syntax, PC + mobile)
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

---------------------------------------------------------------- full-screen loader
local Lighting = game:GetService("Lighting")
local HEAVY = Enum.Font.BuilderSansExtraBold

function UI:CreateLoader(o)
	o = o or {}
	if ENV.NexusHubLoaderUI then pcall(function() ENV.NexusHubLoaderUI:Destroy() end) end
	local A, C = o.Color or rgb(30, 110, 255), o.Color2 or rgb(80, 215, 255)
	local GOOD, BAD = rgb(70, 225, 140), rgb(255, 80, 95)
	local INK, SOFT = rgb(6, 8, 13), rgb(158, 170, 192)
	local L = { conns = {} }
	local idle, warp = { loops = {} }, { loops = {} }
	ENV.NexusHubLoaderUI = L
	local gui = screenGui("NexusHubLoader", 10002)

	local cam = workspace.CurrentCamera
	local vp = ENV.NexusHubPreview or (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	local big = vp.Y >= 680
	local blur = new("BlurEffect", { Name = "NexusHubLoaderBlur", Size = 0 }, Lighting)
	tw(blur, 0.8, { Size = 30 })

	local round = function(p) return new("UICorner", { CornerRadius = UDim.new(1, 0) }, p) end
	local MID = Vector2.new(0.5, 0.5)
	local stage = new("Frame", { Name = "Stage", Active = true, ClipsDescendants = true, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = ENV.NexusHubPreview and UDim2.fromOffset(vp.X, vp.Y) or UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 1 }, gui)
	tw(stage, 0.7, { BackgroundTransparency = 0.1 })

	-- fades a whole branch and remembers how it looked before
	local base = {}
	local function fade(rootInst, show, t, extra)
		local list = rootInst:GetDescendants()
		list[#list + 1] = rootInst
		for _, i in ipairs(list) do
			local props = {}
			if i:IsA("GuiObject") then props[1] = "BackgroundTransparency" end
			if i:IsA("TextLabel") or i:IsA("TextBox") or i:IsA("TextButton") then props[#props + 1] = "TextTransparency" end
			if i:IsA("ImageLabel") then props[#props + 1] = "ImageTransparency" end
			if i:IsA("UIStroke") then props[#props + 1] = "Transparency" end
			if #props > 0 then
				base[i] = base[i] or {}
				local goal = {}
				for _, p in ipairs(props) do
					if base[i][p] == nil then base[i][p] = i[p] end
					goal[p] = show and base[i][p] or 1
				end
				if t == 0 then for p, v in pairs(goal) do i[p] = v end else TweenService:Create(i, TweenInfo.new(fxOn and t or 0, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false, extra or 0), goal):Play() end
			end
		end
	end

	---------------------------------------------------------------- space
	local layers = {}
	for z = 1, 3 do
		local layer = clear("Frame", { ZIndex = 0, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 80, 1, 80) }, stage)
		layers[z] = layer
		for i = 1, 16 do
			local d = z + i % 2
			local x, y = (i * 0.618 + z * 0.271) % 1, (i * 0.377 + z * 0.43) % 1
			local st = new("Frame", { BackgroundColor3 = i % 4 == 0 and C or WHITE, BackgroundTransparency = 0.85, Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(d, d) }, layer)
			round(st)
			loop(idle, st, 1 + (i * 0.7) % 2.2, SINE, true, (i * 0.31) % 1.5, { BackgroundTransparency = 0.15 })
		end
	end
	table.insert(L.conns, UIS.InputChanged:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseMovement or not fxOn or os.clock() - (L.moved or 0) < 0.05 then return end
		L.moved = os.clock()
		local fx, fy = i.Position.X / vp.X - 0.5, i.Position.Y / vp.Y - 0.5
		for z, layer in ipairs(layers) do tw(layer, 0.9, { Position = UDim2.new(0.5, -fx * z * 18, 0.5, -fy * z * 18) }) end
	end))
	-- shooting stars
	for i = 1, 3 do
		local m = new("Frame", { ZIndex = 0, BackgroundColor3 = WHITE, Rotation = 24, Position = UDim2.new(-0.25, 0, 0.05 + i * 0.13, 0), Size = UDim2.fromOffset(150, 2) }, stage)
		new("UIGradient", { Color = ColorSequence.new(A, WHITE), Transparency = NumberSequence.new(1, 0.1) }, m)
		loop(idle, m, 1.1, LINEAR, false, 2.5 + i * 2.3, { Position = UDim2.new(1.15, 0, 0.6 + i * 0.13, 0) })
	end
	-- light speed: lines that rush out of the logo while loading
	local lz = big and 150 or 84
	local g1, ts, g2 = big and 34 or 14, big and 58 or 36, big and 34 or 14
	local ih, bh, gb, gm = big and 58 or 46, big and 52 or 42, big and 14 or 9, big and 18 or 9
	local P, hh = big and 24 or 12, big and 52 or 0
	local cw = math.min(big and 440 or 420, vp.X - 40 - P * 2)
	local yT = lz + g1
	local yS = yT + ts + 2
	local yC = yS + 20 + g2
	local yI = yC + P + hh
	local yB = yI + ih + gb
	local yM = yB + bh + gm
	local total = yM + 20 + P
	local cardH = total - yC
	local col = clear("Frame", { Name = "Column", ZIndex = 2, AnchorPoint = MID, Position = UDim2.new(0.5, 0, 0.5, big and -8 or -6), Size = UDim2.fromOffset(cw, total) }, stage)
	local warpBox = clear("Frame", { ZIndex = 1, Position = UDim2.new(0.5, 0, 0.5, (big and -8 or -6) - total / 2 + lz / 2), Size = UDim2.new(), Visible = false }, stage)
	for i = 1, 44 do
		local ang = i / 44 * math.pi * 2 + (i % 3) * 0.05
		local cx, cy = math.cos(ang), math.sin(ang)
		local near, far = lz * 0.75, math.max(vp.X, vp.Y) * 0.75
		local w = new("Frame", { AnchorPoint = MID, Rotation = math.deg(ang), BackgroundColor3 = i % 3 == 0 and C or (i % 3 == 1 and WHITE or A), Position = UDim2.fromOffset(cx * near, cy * near), Size = UDim2.fromOffset(3, 2), BackgroundTransparency = 0.1 }, warpBox)
		local tw_ = TweenService:Create(w, TweenInfo.new(0.7 + (i * 0.37) % 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In, -1, false, (i * 0.23) % 0.8), { Position = UDim2.fromOffset(cx * far, cy * far), Size = UDim2.fromOffset(big and 170 or 110, 2) })
		table.insert(warp.loops, tw_)
	end

	---------------------------------------------------------------- logo with orbits
	local core = clear("Frame", { AnchorPoint = MID, Position = UDim2.new(0.5, 0, 0, lz / 2), Size = UDim2.fromOffset(lz, lz) }, col)
	local coreScale = new("UIScale", { Scale = 0.2 }, core)
	for i = 1, 9 do
		local h = new("Frame", { ZIndex = 0, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5 + i * 0.27, 0.5 + i * 0.27), BackgroundColor3 = A, BackgroundTransparency = 0.955 }, core)
		round(h)
		loop(idle, h, 1.9, SINE, true, 0, { Size = UDim2.fromScale(0.6 + i * 0.32, 0.6 + i * 0.32) })
	end
	local spin = {}
	for i = 1, 3 do
		local k = 1.02 + i * 0.27
		local orb = clear("Frame", { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(k, k), Rotation = i * 110 }, core)
		round(orb)
		local st = new("UIStroke", { Color = WHITE, Thickness = i == 1 and 2.5 or 1.5 }, orb)
		new("UIGradient", { Color = ColorSequence.new(C, A), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.55, 0.85), NumberSequenceKeypoint.new(1, 1) }) }, st)
		local planet = new("Frame", { AnchorPoint = MID, Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(12 - i * 2, 12 - i * 2), BackgroundColor3 = i == 2 and WHITE or C }, orb)
		round(planet)
		local dir = i == 2 and -360 or 360
		loop(idle, orb, 3 + i * 2.2, LINEAR, false, 0, { Rotation = i * 110 + dir })
		spin[i] = orb
	end
	local logo = emblem(core, lz * 0.72)
	logo.AnchorPoint, logo.Position = MID, UDim2.fromScale(0.5, 0.5)

	-- NEXUSHUB, letter by letter
	local name, letters, width = tostring(o.Name or "NEXUSHUB"), {}, 0
	local holder = clear("Frame", { Position = UDim2.fromOffset(0, yT), Size = UDim2.new(1, 0, 0, ts) }, col)
	for i = 1, #name do
		local ch = name:sub(i, i)
		local w = game:GetService("TextService"):GetTextSize(ch, ts, HEAVY, Vector2.new(1000, 1000)).X + (big and 3 or 2)
		letters[i] = { label = clear("TextLabel", { Text = ch, Font = HEAVY, TextSize = ts, TextColor3 = i > #name - 3 and C or WHITE, TextTransparency = 1, Size = UDim2.new(0, w, 1, 0) }, holder), x = width }
		width = width + w
	end
	for i, l in ipairs(letters) do
		l.home = UDim2.new(0.5, l.x - width / 2, 0, 0)
		l.label.Position = l.home + UDim2.fromOffset(0, 46)
		l.label.Rotation = 25
		TweenService:Create(l.label, TweenInfo.new(0.7, BACK, Enum.EasingDirection.Out, 0, false, 0.45 + i * 0.06), { Position = l.home, Rotation = 0, TextTransparency = 0 }):Play()
	end
	local sub = clear("TextLabel", { Position = UDim2.fromOffset(0, yS), Size = UDim2.new(1, 0, 0, 20), Text = tostring(o.Game or "") .. (o.Version and ("   ·   " .. o.Version) or ""), Font = MED, TextSize = big and 17 or 15, TextColor3 = SOFT }, col)

	---------------------------------------------------------------- key, buttons, services
	-- the menu: glass card with light running around its border
	local card = new("Frame", { Name = "KeyMenu", ZIndex = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, yC + cardH / 2), Size = UDim2.new(0, 60, 0, 4), BackgroundColor3 = rgb(15, 20, 32), BackgroundTransparency = 1 }, col)
	corner(card, big and 24 or 18)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(150, 160, 190)) }, card)
	local cs = new("UIStroke", { Color = WHITE, Thickness = 2, Transparency = 1 }, card)
	local cg = new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C), ColorSequenceKeypoint.new(0.5, A), ColorSequenceKeypoint.new(1, C) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.8), NumberSequenceKeypoint.new(0.5, 0.1), NumberSequenceKeypoint.new(0.8, 0.8), NumberSequenceKeypoint.new(1, 0) }) }, cs)
	loop(idle, cg, 3.2, LINEAR, false, 0, { Rotation = 360 })
	local function openCard(v)
		if v then
			card.Visible = true
			tw(card, 0.3, { Size = UDim2.new(1, P * 2, 0, 4), BackgroundTransparency = 0.12 })
			tw(cs, 0.3, { Transparency = 0 })
			task.delay(fxOn and 0.26 or 0, function() if not L.loading and not L.closing then tw(card, 0.55, { Size = UDim2.new(1, P * 2, 0, cardH), Position = UDim2.new(0.5, 0, 0, yC + cardH / 2) }, BACK) end end)
		else
			-- folds into the progress line
			tw(card, 0.35, { Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0.5, 0, 0, yI + (big and 70 or 44) + 12) })
			task.delay(fxOn and 0.3 or 0, function() if L.loading then tw(card, 0.2, { BackgroundTransparency = 1 }) tw(cs, 0.2, { Transparency = 1 }) end end)
		end
	end
	local headr = clear("Frame", { Visible = big, Position = UDim2.fromOffset(0, yC + P - 4), Size = UDim2.new(1, 0, 0, 40) }, col)
	local lock = new("Frame", { AnchorPoint = MID, Position = UDim2.new(0, 20, 0.5, 0), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = WHITE }, headr)
	corner(lock, 13)
	local lg = new("UIGradient", { Rotation = 45, Color = ColorSequence.new(C, A) }, lock)
	loop(idle, lg, 3, LINEAR, false, 0, { Rotation = 405 })
	local lic = clear("ImageLabel", { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 20), Image = iconId("lock") }, lock)
	clear("TextLabel", { Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -60, 0, 22), Text = o.Title or "Enter your key", Font = BOLD, TextSize = 20, TextColor3 = WHITE, TextXAlignment = LEFT }, headr)
	clear("TextLabel", { Position = UDim2.fromOffset(54, 21), Size = UDim2.new(1, -60, 0, 18), Text = o.Desc or "Free key, takes about a minute", Font = REG, TextSize = 15, TextColor3 = SOFT, TextXAlignment = LEFT }, headr)
	local field = new("Frame", { Position = UDim2.fromOffset(0, yI), Size = UDim2.new(1, 0, 0, ih), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93 }, col)
	round(field)
	local fs = new("UIStroke", { Color = WHITE, Transparency = 0.75, Thickness = 1.5 }, field)
	local input = clear("TextBox", { Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -96, 1, 0), Text = "", PlaceholderText = o.Placeholder or "Paste your key", PlaceholderColor3 = SOFT, ClearTextOnFocus = false, ClipsDescendants = true, Font = MED, TextSize = big and 18 or 16, TextColor3 = WHITE }, field)
	local kic = clear("ImageLabel", { AnchorPoint = MID, Position = UDim2.new(0, 28, 0.5, 0), Size = UDim2.fromOffset(18, 18), Image = iconId("key"), ImageColor3 = C }, field)
	local scanBox = clear("Frame", { Visible = false, ClipsDescendants = true, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 1, 0) }, field)
	local scan = new("Frame", { BackgroundColor3 = C, Position = UDim2.new(-0.35, 0, 0, 0), Size = UDim2.new(0.35, 0, 1, 0) }, scanBox)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.85, 0.45), NumberSequenceKeypoint.new(1, 1) }) }, scan)
	local scanTween = TweenService:Create(scan, TweenInfo.new(0.75, SINE, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromScale(1, 0) })
	local function scanning(v)
		scanBox.Visible = v
		if v and fxOn then scanTween:Play() else scanTween:Pause() end
	end
	local typed = 0
	input:GetPropertyChangedSignal("Text"):Connect(function()
		local n = #input.Text
		local more = n > typed
		typed = n
		if not fxOn or L.loading then return end
		kic.Size = UDim2.fromOffset(25, 25)
		tw(kic, 0.4, { Size = UDim2.fromOffset(18, 18) }, BACK)
		kic.Rotation = more and -35 or 35
		tw(kic, 0.45, { Rotation = 0 }, BACK)
		if not more then return end
		local half = math.min(input.TextBounds.X / 2, cw / 2 - 40)
		for i = 1, 4 do
			local d = 3 + i % 2
			local p = new("Frame", { AnchorPoint = MID, BackgroundColor3 = i % 2 == 0 and WHITE or C, Position = UDim2.new(0.5, half + 4, 0.5, 0), Size = UDim2.fromOffset(d, d) }, field)
			round(p)
			tw(p, 0.6, { Position = UDim2.new(0.5, half + math.random(-22, 34), 0.5, math.random(-46, -24)), BackgroundTransparency = 1 })
			task.delay(0.62, function() p:Destroy() end)
		end
	end)
	local function rim(c, t, k) tw(fs, 0.25, { Color = c, Transparency = t, Thickness = k }) end
	input.Focused:Connect(function() rim(C, 0, 2.5) end)

	local function pill(parent, text, x, w, solid, fn)
		local f = new("TextButton", { AutoButtonColor = false, Text = "", Position = x, Size = w, BackgroundColor3 = WHITE, BackgroundTransparency = solid and 0 or 0.9 }, parent)
		round(f)
		local st = new("UIStroke", { Color = solid and C or WHITE, Transparency = solid and 1 or 0.7, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
		local tx = clear("TextLabel", { Size = UDim2.fromScale(1, 1), Text = text, Font = BOLD, TextSize = big and 17 or 15, TextColor3 = solid and INK or WHITE }, f)
		local pop = new("UIScale", {}, f)
		f.MouseEnter:Connect(function()
			tw(pop, 0.35, { Scale = 1.045 }, BACK)
			tw(st, 0.2, { Color = C, Transparency = 0, Thickness = solid and 5 or 2 })
			if solid then tw(f, 0.2, { BackgroundColor3 = C }) else tw(f, 0.2, { BackgroundTransparency = 0.8 }) end
		end)
		f.MouseLeave:Connect(function()
			tw(pop, 0.3, { Scale = 1 })
			tw(st, 0.3, { Color = solid and C or WHITE, Transparency = solid and 1 or 0.7, Thickness = 1.5 })
			if solid then tw(f, 0.3, { BackgroundColor3 = WHITE }) else tw(f, 0.3, { BackgroundTransparency = 0.9 }) end
		end)
		f.Activated:Connect(function() pop.Scale = 0.9 tw(pop, 0.45, { Scale = 1 }, BACK) fn() end)
		return { frame = f, text = tx }
	end
	local check, getKey, openServices
	local services = o.Services or {}
	local btns = clear("Frame", { Position = UDim2.fromOffset(0, yB), Size = UDim2.new(1, 0, 0, bh) }, col)
	pill(btns, "Get key", UDim2.new(), UDim2.new(0.5, -6, 1, 0), false, function() if #services > 1 then openServices(true) else getKey(services[1]) end end)
	local go = pill(btns, "Continue", UDim2.new(0.5, 6, 0, 0), UDim2.new(0.5, -6, 1, 0), true, function() check() end)

	local serv = clear("Frame", { Visible = false, Position = UDim2.fromOffset(0, yB), Size = UDim2.new(1, 0, 0, bh) }, col)
	for i, n in ipairs(services) do
		pill(serv, tostring(n), UDim2.new((i - 1) / #services, 54 * (1 - (i - 1) / #services), 0, 0), UDim2.new(1 / #services, -54 / #services - (i < #services and 8 or 0), 1, 0), false, function() getKey(n) end)
	end

	pill(serv, "‹", UDim2.new(), UDim2.new(0, 46, 1, 0), false, function() openServices(false) L:SetStatus("") end)
	local msg = clear("TextLabel", { Position = UDim2.fromOffset(0, yM), Size = UDim2.new(1, 0, 0, 20), Text = "", Font = MED, TextSize = big and 16 or 14, TextColor3 = SOFT, TextTruncate = CUT }, col)

	-- links and close
	local foot = clear("Frame", { ZIndex = 2, AnchorPoint = Vector2.new(big and 0.5 or 0, big and 1 or 0), Position = big and UDim2.new(0.5, 0, 1, -26) or UDim2.fromOffset(8, 14), Size = UDim2.fromOffset(big and 240 or 170, 24) }, stage)
	local function link(text, x, url)
		if not url then return end
		local f = clear("TextButton", { AutoButtonColor = false, Position = UDim2.new(x, 0, 0, 0), Size = UDim2.new(0.5, 0, 1, 0), Text = text, Font = MED, TextSize = 15, TextColor3 = SOFT }, foot)
		f.MouseEnter:Connect(function() tw(f, 0.2, { TextColor3 = C, TextSize = 17 }) end)
		f.MouseLeave:Connect(function() tw(f, 0.25, { TextColor3 = SOFT, TextSize = 15 }) end)
		f.Activated:Connect(function() L:Copy(url, text .. " link copied") end)
	end
	link("Discord", 0, o.Discord)
	link("Website", 0.5, o.Website)
	local x_ = clear("TextButton", { ZIndex = 3, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, big and -26 or -10, 0, big and 26 or 8), Size = UDim2.fromOffset(40, 40), Text = "×", Font = MED, TextSize = 28, TextColor3 = SOFT }, stage)
	x_.MouseEnter:Connect(function() tw(x_, 0.3, { TextColor3 = WHITE, Rotation = 90 }, BACK) end)
	x_.MouseLeave:Connect(function() tw(x_, 0.3, { TextColor3 = SOFT, Rotation = 0 }) end)
	x_.Activated:Connect(function() L:Close() end)

	---------------------------------------------------------------- loading
	local ld = clear("Frame", { Visible = false, Position = UDim2.fromOffset(0, yI), Size = UDim2.new(1, 0, 0, ih + gb + bh) }, col)
	local ps = big and 70 or 44
	local pct = clear("TextLabel", { Size = UDim2.new(1, 0, 0, ps), Text = "0", Font = HEAVY, TextSize = ps, TextColor3 = WHITE }, ld)
	local pb = new("Frame", { Position = UDim2.fromOffset(0, ps + 10), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = WHITE, BackgroundTransparency = 0.88 }, ld)
	round(pb)
	local pf = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE }, pb)
	round(pf)
	new("UIGradient", { Color = ColorSequence.new(A, C) }, pf)
	local tip = new("Frame", { AnchorPoint = MID, Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = WHITE }, pf)
	round(tip)
	loop(warp, new("UIStroke", { Color = C, Thickness = 2, Transparency = 0.2 }, tip), 0.6, SINE, true, 0, { Thickness = 9, Transparency = 0.8 })
	local num = new("NumberValue", {})
	num.Changed:Connect(function(v) pct.Text = tostring(math.floor(v + 0.5)) end)

	---------------------------------------------------------------- what your code can call
	-- kind: "good", "bad", "busy" or nil
	function L:SetStatus(text, kind)
		msg.Text, msg.TextTransparency = tostring(text), 1
		msg.Position = UDim2.fromOffset(0, yM + 12)
		tw(msg, 0.35, { TextTransparency = 0, Position = UDim2.fromOffset(0, yM), TextColor3 = kind == "good" and GOOD or (kind == "bad" and BAD or (kind == "busy" and C or SOFT)) })
	end
	function L:GetKey() return (input.Text:gsub("^%s+", ""):gsub("%s+$", "")) end
	function L:SetKey(k) input.Text = tostring(k or "") end
	function L:Copy(text, done)
		local ok = pcall(function() setclipboard(text) end)
		self:SetStatus(ok and (done or "Copied") or text, ok and "good" or nil)
		return ok
	end
	-- a ring of light from the logo
	function L:Wave(color, size)
		local w = clear("Frame", { ZIndex = 1, AnchorPoint = MID, Position = warpBox.Position, Size = UDim2.fromOffset(lz * 0.6, lz * 0.6) }, stage)
		round(w)
		local st = new("UIStroke", { Color = color or C, Thickness = 14, Transparency = 0.1 }, w)
		tw(w, 1, { Size = UDim2.fromOffset(size or vp.X, size or vp.X) })
		tw(st, 1, { Transparency = 1, Thickness = 1 })
		task.delay(1.05, function() w:Destroy() end)
	end
	function L:Shake()
		rim(BAD, 0, 2.5)
		self:Wave(BAD, lz * 4)
		task.spawn(function()
			for _, x in ipairs({ 14, -12, 9, -6, 3, 0 }) do
				tw(field, 0.05, { Position = UDim2.fromOffset(x, yI) })
				tw(card, 0.05, { Position = UDim2.new(0.5, -x, 0, yC + cardH / 2), Rotation = x * 0.12 })
				tw(lock, 0.05, { Rotation = x * 2 })
				task.wait(0.05)
			end
			task.wait(0.9)
			if not L.dead and not L.loading then rim(WHITE, 0.75, 1.5) end
		end)
	end
	function L:SetProgress(p, text)
		p = math.clamp(tonumber(p) or 0, 0, 1)
		tw(pf, 0.5, { Size = UDim2.fromScale(p, 1) })
		tw(num, 0.5, { Value = p * 100 })
		if text then self:SetStatus(text) end
	end
	local function view(show, hide)
		for _, f in ipairs(hide) do
			if f.Visible then
				fade(f, false, 0.22)
				task.delay(0.23, function() if f:GetAttribute("on") == false then f.Visible = false end end)
			end
			f:SetAttribute("on", false)
		end
		for _, f in ipairs(show) do
			f:SetAttribute("on", true)
			fade(f, false, 0)
			f.Visible = true
			fade(f, true, 0.4, 0.15)
		end
	end
	function openServices(v)
		if v then
			view({ serv }, { btns })
			L:SetStatus("Choose where to get your key.")
			if fxOn then
				for i, f in ipairs(serv:GetChildren()) do
					local home = base[f] and base[f].home or f.Position
					base[f] = base[f] or {}
					base[f].home = home
					f.Position = home + UDim2.fromOffset(0, 40)
					TweenService:Create(f, TweenInfo.new(0.5, BACK, Enum.EasingDirection.Out, 0, false, 0.08 + i * 0.07), { Position = home }):Play()
				end
			end
		else view({ btns }, { serv }) end
		L.picking = v
	end
	function L:ShowLoading(text)
		self.loading = true
		view({ ld }, { field, btns, serv, foot, headr })
		openCard(false)
		warpBox.Visible = true
		playLoops(warp, fxOn)
		self:Wave(C)
		tw(coreScale, 0.7, { Scale = big and 1.18 or 1.08 }, BACK)
		self:SetProgress(0, text or "Starting...")
	end
	function L:ShowKey(text, kind)
		self.loading, self.busy = false, false
		view(big and { field, btns, foot, headr } or { field, btns, foot }, { ld })
		openCard(true)
		warpBox.Visible = false
		playLoops(warp, false)
		tw(coreScale, 0.4, { Scale = 1 })
		rim(WHITE, 0.75, 1.5)
		if text then self:SetStatus(text, kind) end
	end
	function L:Finish(text)
		self:SetProgress(1)
		self:SetStatus(text or "Ready. Have fun!", "good")
		task.wait(0.55)
		playLoops(warp, false)
		warpBox.Visible = false
		self:Wave(WHITE, vp.X * 1.6)
		task.wait(0.12)
		self:Wave(C, vp.X * 1.6)
		tw(coreScale, 0.7, { Scale = 2.4 })
		self:Close(0.7)
	end
	function L:Close(t)
		if self.dead or self.closing then return end
		self.closing = true
		t = t or 0.4
		playLoops(idle, false)
		playLoops(warp, false)
		for i, l in ipairs(letters) do tw(l.label, t, { Position = l.home + UDim2.fromOffset((i - #letters / 2) * 26, 0) }) end
		fade(stage, false, t)
		tw(blur, t, { Size = 0 })
		task.wait(fxOn and t or 0)
		self:Destroy()
		fire(o.OnClose)
	end
	function L:Destroy()
		if self.dead then return end
		self.dead = true
		for _, c in ipairs(self.conns) do c:Disconnect() end
		blur:Destroy()
		gui:Destroy()
		if ENV.NexusHubLoaderUI == self then ENV.NexusHubLoaderUI = nil end
	end

	-- saved key
	local file = "NexusHub/" .. tostring(o.KeyFile or "key") .. ".txt"
	function L:ForgetKey() pcall(function() if isfile(file) then delfile(file) end end) end

	function getKey(service)
		if L.busy then return end
		if L.picking then openServices(false) end
		if not o.OnGetKey then return L:SetStatus("OnGetKey is not connected yet.", "bad") end
		L.busy = true
		L:SetStatus("Preparing your link...", "busy")
		task.spawn(function()
			local ok, url, note = pcall(o.OnGetKey, service, L)
			L.busy = false
			if L.dead then return end
			if ok and type(url) == "string" then
				L:Copy(url, note or "Link copied. Open it in your browser.")
				L:Wave(C, lz * 4)
			else
				L:SetStatus(ok and note or "Could not get the link. Try again.", "bad")
			end
		end)
	end
	function check()
		if L.busy then return end
		local k = L:GetKey()
		if k == "" then L:Shake() return L:SetStatus("Paste your key first.", "bad") end
		if not o.OnCheckKey then return L:SetStatus("OnCheckKey is not connected yet.", "bad") end
		L.busy = true
		go.text.Text = "Checking..."
		scanning(true)
		L:SetStatus("Checking your key...", "busy")
		task.spawn(function()
			local ok, good, note = pcall(o.OnCheckKey, k, L)
			raise()
			if L.dead then return end
			go.text.Text = "Continue"
			scanning(false)
			if ok and good then
				if o.SaveKey ~= false then pcall(function() if not isfolder("NexusHub") then makefolder("NexusHub") end writefile(file, k) end) end
				rim(GOOD, 0, 2.5)
				lg.Color = ColorSequence.new(GOOD, rgb(20, 160, 100))
				lic.Image = iconId("rocket")
				lock.Size = UDim2.fromOffset(20, 20)
				tw(lock, 0.6, { Size = UDim2.fromOffset(40, 40) }, BACK)
				lock.Rotation = -180
				tw(lock, 0.7, { Rotation = 0 }, BACK)
				L:Wave(GOOD, lz * 5)
				L:SetStatus(note or "Key accepted.", "good")
				task.wait(0.7)
				if L.dead then return end
				L:ShowLoading()
				local done, err = pcall(function() if o.OnLoad then o.OnLoad(L, k) end end)
				raise()
				if L.dead then return end
				if done then L:Finish() else warn("[NEXUSHUB] " .. tostring(err)) L:ShowKey("Loading failed. Try again.", "bad") end
			else
				L.busy = false
				L:Shake()
				L:SetStatus(ok and note or "Could not check the key. Try again.", "bad")
			end
		end)
	end
	input.FocusLost:Connect(function(pressed) if not L.loading then rim(WHITE, 0.75, 1.5) end if pressed then check() end end)

	---------------------------------------------------------------- opening scene
	if fxOn then
		local home = col.Position
		col.Position = home + UDim2.fromOffset(0, cardH / 2)
		TweenService:Create(col, TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut, 0, false, 0.75), { Position = home }):Play()
	end
	task.delay(fxOn and 1 or 0, function() if not L.dead then openCard(true) end end)
	for i, f in ipairs({ sub, headr, field, btns, foot, x_ }) do
		fade(f, false, 0)
		fade(f, true, 0.6, 1.15 + i * 0.1)
		if f ~= x_ and f ~= foot then
			local home = f.Position
			f.Position = home + UDim2.fromOffset(0, 34)
			TweenService:Create(f, TweenInfo.new(0.7, BACK, Enum.EasingDirection.Out, 0, false, 1.15 + i * 0.1), { Position = home }):Play()
		end
	end
	logo.Rotation = -200
	tw(logo, 1.1, { Rotation = 0 }, BACK)
	tw(coreScale, 1, { Scale = 1 }, BACK)
	playLoops(idle, true)
	task.delay(0.25, function() if not L.dead then L:Wave(A) end end)
	local ok, k = pcall(function() return o.SaveKey ~= false and isfile(file) and readfile(file) or nil end)
	task.delay(2, function()
		if L.dead or L.busy then return end
		if ok and k and k ~= "" then L:SetStatus("Saved key found. Press Continue.", "good") else L:SetStatus(o.Status or "Your key is saved after the first time.") end
	end)
	if ok and k and k ~= "" then L:SetKey(k) end
	return L
end

return UI
