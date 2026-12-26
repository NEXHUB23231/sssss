-- NEXUSHUB PREMIERE MENU v1  (plain Lua 5.1 syntax, PC + mobile)
-- The main menu in a small window: countdown to a new script, then the button that starts it.
--
-- local Premiere = loadstring(game:HttpGet("LINK TO THIS FILE"))()
-- Premiere.UI = UI        the menu library your hub already loaded (or set LINK below)
-- Premiere:Show({ Game = "...", StartsAt = unix time, OnStart = function(win) ... end })
local LINK = ""            -- link to NexusUI.lua; used only when Premiere.UI is not set
local FILE = "NexusHub/NexusUI.lua"

local TweenService = game:GetService("TweenService")
local ENV = (getgenv and getgenv()) or _G
local Premiere = {}

local setIdentity = setthreadidentity or set_thread_identity or setidentity or (syn and syn.set_thread_identity)
local function raise() if setIdentity then pcall(setIdentity, 8) end end

function Premiere:_library()
	if self.UI then return self.UI end
	local code
	if LINK ~= "" then
		local ok, r = pcall(function() return game:HttpGet(LINK) end)
		if ok then code = r end
	end
	if not code and isfile and isfile(FILE) then code = readfile(FILE) end
	if not code then error("NexusUI.lua not found: set Premiere.UI or LINK at the top of the premiere file", 0) end
	local f, err = loadstring(code, "NexusUI")
	if not f then error("NexusUI.lua: " .. tostring(err), 0) end
	self.UI = f()
	return self.UI
end

local function make(class, props, parent)
	local i = Instance.new(class)
	if i:IsA("GuiObject") then i.BorderSizePixel = 0 end
	for k, v in pairs(props) do i[k] = v end
	i.Parent = parent
	return i
end

-- the loading page of the key loader: game picture, name, one line of text, thin bar
local function loadingPage(win, o)
	raise()
	local T = win.theme
	local LEFT, CUT = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
	local cover = make("Frame", { Name = "Loading", Active = true, Visible = false, ZIndex = 8, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Background }, win.pages)
	make("UICorner", { CornerRadius = UDim.new(0, 11) }, cover)
	local art = make("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, Image = o.Picture or ("rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=512&h=512") }, cover)
	make("UICorner", { CornerRadius = UDim.new(0, 11) }, art)
	local shade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Background }, cover)
	make("UICorner", { CornerRadius = UDim.new(0, 11) }, shade)
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.35, 0.45), NumberSequenceKeypoint.new(0.75, 0.04), NumberSequenceKeypoint.new(1, 0) }) }, shade)
	local function text(t, font, size, color, pos, area, right)
		return make("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(right and 1 or 0, 1), Text = t, Font = font, TextSize = size, TextColor3 = color, Position = pos, Size = area, TextXAlignment = right and Enum.TextXAlignment.Right or LEFT, TextTruncate = CUT }, cover)
	end
	text(tostring(o.Game or "NEXUSHUB"), Enum.Font.BuilderSansBold, 26, T.Text, UDim2.new(0, 22, 1, -58), UDim2.new(1, -44, 0, 30))
	local line = text("", Enum.Font.BuilderSans, 15, T.SubText, UDim2.new(0, 22, 1, -36), UDim2.new(1, -100, 0, 20))
	local num = text("0%", Enum.Font.BuilderSansMedium, 15, T.Text, UDim2.new(1, -22, 1, -36), UDim2.fromOffset(60, 20), true)
	local track = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 22, 1, -22), Size = UDim2.new(1, -44, 0, 3), BackgroundColor3 = T.Well }, cover)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Accent }, track)
	return {
		show = function(v) raise() cover.Visible = v end,
		set = function(a, t)
			raise()
			TweenService:Create(fill, TweenInfo.new(0.2), { Size = UDim2.fromScale(a, 1) }):Play()
			num.Text = math.floor(a * 100 + 0.5) .. "%"
			if t then line.Text = tostring(t) end
		end,
	}
end

---------------------------------------------------------------- countdown
-- the game server's clock, so a wrong clock on the player's PC does not matter
function Premiere:Now()
	local ok, t = pcall(function() return workspace:GetServerTimeNow() end)
	return ok and t or os.time()
end

function Premiere:Show(o)
	raise()
	o = o or {}
	local UI = self:_library()
	local startsAt = tonumber(o.StartsAt) or self:Now()
	if self.window then self.window:Close() end

	-- the library allows one window at a time; keep the running hub open next to this one
	local hub = ENV.NexusHubWindow
	ENV.NexusHubWindow = nil
	local made, win = pcall(function()
		return UI:CreateWindow({
			Title = o.Game or "Premiere", Subtitle = o.Version, Theme = type(hub) == "table" and hub.theme or o.Theme,
			Size = UDim2.fromOffset(590, 440), ConfigFolder = "Premiere", DefaultTabs = false, Intro = false, ToggleKey = Enum.KeyCode.F15,
		})
	end)
	ENV.NexusHubWindow = hub
	if not made then error(win, 0) end
	raise()
	win.titleLabel.Parent.Size = UDim2.new(1, -180, 1, 0)
	for _, d in ipairs(win.root:GetDescendants()) do
		if d:IsA("TextBox") and d.PlaceholderText == "Search" then d.Parent.Visible = false end
		if d:IsA("TextLabel") and d.Text == "Toggle menu" then d.Visible = false end
	end
	win.keyLabel.Visible = false
	win.bubble.Position = UDim2.new(1, -68, 0.3, 0)

	local L = { Window = win, live = false }
	self.window = L
	function L:Close()
		if Premiere.window == self then Premiere.window = nil end
		win:Destroy()
	end

	local tab = win:CreateTab({ Name = "Premiere", Icon = "star", Title = o.Title or "Script premiere", Desc = "Starts " .. os.date("%d.%m.%Y, %H:%M", math.floor(startsAt)) .. " your time" })
	-- the game's name is already in the header, so its badge on the banner is not needed here
	for _, d in ipairs(tab.page:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text == win.titleLabel.Text and d.Parent:IsA("Frame") then d.Parent.Visible = false end
	end
	local tiles = tab:CreateTiles({
		{ Name = "Days", Icon = "sun", Value = "0" }, { Name = "Hours", Icon = "moon", Value = "00" },
		{ Name = "Minutes", Icon = "activity", Value = "00" }, { Name = "Seconds", Icon = "gauge", Value = "00" },
	})
	local s = tab:CreateSection({ Name = o.Game or "New script", Icon = "rocket", Side = "Left" })
	local page = loadingPage(win, o)
	local busy = false
	-- SetProgress(0..1, "text")
	function L:SetProgress(a, text)
		if win.dead then return end
		a = math.max(0, math.min(1, tonumber(a) or 0))
		page.set(a, text)
		if text then win:SetStatus(text) end
	end
	local function start()
		if busy or not L.live then return end
		busy = true
		win:SelectTab(tab)
		page.show(true)
		L:SetProgress(0.05, "Starting...")
		local ok, err = pcall(function()
			if type(o.OnStart) ~= "function" then error("OnStart is not connected yet", 0) end
			o.OnStart(L, o)
		end)
		if win.dead then return end
		if ok then
			L:SetProgress(1, "Ready")
			task.wait(0.3)
			L:Close()
		else
			warn("[NEXUSHUB] premiere: " .. tostring(err))
			page.show(false)
			busy = false
			win:SetStatus("Could not start. Try again.")
			UI:Notify({ Title = "Could not start", Content = "Try again in a moment.", Duration = 4 })
		end
	end
	local go = s:CreateButton({ Name = "Start script", Desc = "It is live, you can run it now", Icon = "rocket", Callback = start })
	go:SetVisible(false)
	local wait_ = s:CreateButton({ Name = "Remind me", Desc = "Opens again when the script is live", Icon = "bell", Callback = function()
		if busy then return end
		win:Toggle(false)
		UI:Notify({ Title = "Reminder is on", Content = "Stay in the game, the window opens by itself.", Duration = 5 })
	end })
	if o.Link then
		s:CreateButton({ Name = "Copy script page", Desc = (tostring(o.Link):gsub("^https?://", "")), Icon = "globe", Callback = function()
			local ok = pcall(function() setclipboard(tostring(o.Link)) end)
			UI:Notify({ Title = ok and "Link copied" or "Script page", Content = tostring(o.Link), Duration = 4 })
		end })
	end
	if o.Features and #o.Features > 0 then
		local f = tab:CreateSection({ Name = "What you get", Icon = "list", Side = "Left" })
		for _, x in ipairs(o.Features) do
			if type(x) == "table" then f:CreateParagraph({ Title = tostring(x[1]), Content = tostring(x[2]) }) else f:CreateLabel(tostring(x)) end
		end
	end
	win:CreateInfoTab({ Discord = o.Discord, Website = o.Website, Rules = o.Rules })
	win:SetStatus("Waiting for the premiere")

	local function tick_()
		local left = math.max(0, math.ceil(startsAt - self:Now()))
		tiles[1]:Set(tostring(math.floor(left / 86400)))
		tiles[2]:Set(string.format("%02d", math.floor(left / 3600) % 24))
		tiles[3]:Set(string.format("%02d", math.floor(left / 60) % 60))
		tiles[4]:Set(string.format("%02d", left % 60))
		return left
	end
	task.spawn(function()
		local waited = false
		while not win.dead do
			if tick_() == 0 then break end
			waited = true
			task.wait(1)
		end
		if win.dead then return end
		raise()
		L.live = true
		go:SetVisible(true)
		wait_:SetVisible(false)
		win:SetStatus("Live now")
		if waited then
			if not win.shown then win:Toggle(true) end
			UI:Notify({ Title = "It is live", Content = tostring(o.Game or "The script") .. " is ready to run.", Duration = 6 })
		end
		if o.AutoStart then start() end
	end)
	return L
end

ENV.NexusHubPremiere = Premiere

return Premiere
