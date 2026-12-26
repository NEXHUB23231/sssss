-- NEXUSHUB UPDATE MENU v2  (plain Lua 5.1 syntax, PC + mobile)
-- The main menu in a small window with the tabs Update and Info, like the key loader.
-- It is drawn by NexusUI.lua, so it always looks the same as the main menu.
--
-- local Update = loadstring(game:HttpGet("LINK TO THIS FILE"))()
-- Update.UI = UI          the menu library your hub already loaded (or set LINK below)
-- Update:Show({ ... })    opens the window
-- Update:Watch({ ... })   checks for a new version from time to time
-- Update:News({ ... })    shows what changed, once per version
local LINK = ""            -- link to NexusUI.lua; used only when Update.UI is not set
local FILE = "NexusHub/NexusUI.lua"

local TweenService = game:GetService("TweenService")
local ENV = (getgenv and getgenv()) or _G
local Update = {}

local setIdentity = setthreadidentity or set_thread_identity or setidentity or (syn and syn.set_thread_identity)
local function raise() if setIdentity then pcall(setIdentity, 8) end end

function Update:_library()
	if self.UI then return self.UI end
	local code
	if LINK ~= "" then
		local ok, r = pcall(function() return game:HttpGet(LINK) end)
		if ok then code = r end
	end
	if not code and isfile and isfile(FILE) then code = readfile(FILE) end
	if not code then error("NexusUI.lua not found: set Update.UI or LINK at the top of the update file", 0) end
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

---------------------------------------------------------------- window
-- Kind: "update" (default), "news" or "updating"
function Update:Show(o)
	raise()
	o = o or {}
	local kind = o.Kind or "update"
	local UI = self:_library()
	if self.window then self.window:Close() end

	-- the library allows one window at a time; keep the running hub open next to this one
	local hub = ENV.NexusHubWindow
	ENV.NexusHubWindow = nil
	local made, win = pcall(function()
		return UI:CreateWindow({
			Title = o.Game or "Update", Subtitle = o.To, Theme = type(hub) == "table" and hub.theme or o.Theme,
			Size = UDim2.fromOffset(590, 420), ConfigFolder = "Update", DefaultTabs = false, Intro = false, ToggleKey = Enum.KeyCode.F15,
		})
	end)
	ENV.NexusHubWindow = hub
	if not made then error(win, 0) end
	raise()

	-- small version of the header
	win.titleLabel.Parent.Size = UDim2.new(1, -180, 1, 0)
	for _, d in ipairs(win.root:GetDescendants()) do
		if d:IsA("TextBox") and d.PlaceholderText == "Search" then d.Parent.Visible = false end
		if d:IsA("TextLabel") and d.Text == "Toggle menu" then d.Visible = false end
		if o.Required and d:IsA("TextButton") and (d.Text == "×" or d.Text == "–") then d.Visible = false end
	end
	win.keyLabel.Visible = false
	win.bubble.Position = UDim2.new(1, -68, 0.3, 0) -- the hub's own button stays on the left

	local L = { Window = win }
	self.window = L
	function L:Close()
		if Update.window == self then Update.window = nil end
		win:Destroy()
	end
	function L:SetProgress() end

	local versions = o.From and (tostring(o.From) .. "  →  " .. tostring(o.To or "?")) or tostring(o.To or "")
	local titles = { update = o.Required and "Update required" or "Update available", news = "What's new", updating = "Script is being updated" }
	local descs = { update = versions, news = versions, updating = "It will be back soon." }
	if o.Date and kind ~= "updating" then descs[kind] = versions .. "   ·   " .. tostring(o.Date) end
	local tab = win:CreateTab({ Name = "Update", Icon = kind == "updating" and "wrench" or "rocket", Title = o.Title or titles[kind], Desc = descs[kind] })
	-- the game's name is already in the header, so its badge on the banner is not needed here
	for _, d in ipairs(tab.page:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text == win.titleLabel.Text and d.Parent:IsA("Frame") then d.Parent.Visible = false end
	end

	local function changes()
		local list = tab:CreateSection({ Name = "What's new", Icon = "list", Side = "Left" })
		local all = o.Changes or {}
		if #all == 0 then all = { "Small fixes and improvements." } end
		for _, c in ipairs(all) do
			if type(c) == "table" then list:CreateParagraph({ Title = tostring(c[1]), Content = tostring(c[2]) }) else list:CreateLabel(tostring(c)) end
		end
	end
	local function info() win:CreateInfoTab({ Discord = o.Discord, Website = o.Website, Rules = o.Rules }) end

	if kind == "news" then
		changes()
		tab:CreateSection({ Name = "Done", Icon = "star", Side = "Left" }):CreateButton({ Name = "Got it", Desc = "Closes this window", Icon = "arrow-up", Callback = function() L:Close() end })
		info()
		return L
	end
	if kind == "updating" then
		local s = tab:CreateSection({ Name = "What is happening", Icon = "info", Side = "Left" })
		s:CreateLabel(o.Message or "We are fixing the script after a game update. Try again in a while.")
		if o.Eta then s:CreateInfo({ Name = "Expected", Value = tostring(o.Eta) }) end
		local link = tostring(o.Discord or "dc.gg/nexsushub"):gsub("^https?://", "")
		s:CreateButton({ Name = "Copy Discord link", Desc = "News about the update", Icon = "users", Callback = function()
			local ok = pcall(function() setclipboard("https://" .. link) end)
			UI:Notify({ Title = ok and "Link copied" or "Discord", Content = link, Duration = 4 })
		end })
		s:CreateButton({ Name = "Close", Icon = "arrow-up", Callback = function() L:Close() end })
		info()
		win:SetStatus("Updating")
		return L
	end

	local page = loadingPage(win, o)
	local busy = false
	-- SetProgress(0..1, "text")
	function L:SetProgress(a, text)
		if win.dead then return end
		a = math.max(0, math.min(1, tonumber(a) or 0))
		page.set(a, text)
		if text then win:SetStatus(text) end
	end
	local s = tab:CreateSection({ Name = "New version", Icon = "rocket", Side = "Left" })
	s:CreateButton({ Name = "Update now", Desc = "Closes the old version and starts the new one", Icon = "rocket", Callback = function()
		if busy then return end
		busy = true
		win:SelectTab(tab)
		page.show(true)
		L:SetProgress(0.05, "Starting the update...")
		local ok, err = pcall(function()
			if type(o.OnUpdate) ~= "function" then error("OnUpdate is not connected yet", 0) end
			o.OnUpdate(L, o)
		end)
		if win.dead then return end
		if ok then
			L:SetProgress(1, "Ready")
			task.wait(0.3)
			L:Close()
		else
			warn("[NEXUSHUB] update: " .. tostring(err))
			page.show(false)
			busy = false
			win:SetStatus("Update failed. Try again.")
			UI:Notify({ Title = "Update failed", Content = "Try again in a moment.", Duration = 4 })
		end
	end })
	if not o.Required then
		s:CreateButton({ Name = "Later", Desc = "Hides this window under the round logo", Icon = "moon", Callback = function()
			if busy then return end
			win:Toggle(false)
			if type(o.OnLater) == "function" then o.OnLater() end
		end })
	end
	changes()
	info()
	win:SetStatus(titles.update)
	return L
end

---------------------------------------------------------------- news, once per version
function Update:News(o)
	local id = tostring(o.Id or o.Game or game.GameId):gsub("[^%w%-_]", "_")
	local file = "NexusHub/seen_" .. id .. ".txt"
	local ok, seen = pcall(function() return isfile(file) and readfile(file) or nil end)
	seen = ok and seen or nil
	if seen == tostring(o.To) then return nil end
	pcall(function()
		if not isfolder("NexusHub") then makefolder("NexusHub") end
		writefile(file, tostring(o.To))
	end)
	if not seen and not o.FirstTime then return nil end -- a new player has nothing to compare with
	local copy = {}
	for k, v in pairs(o) do copy[k] = v end
	copy.Kind = "news"
	return self:Show(copy)
end

---------------------------------------------------------------- background check
-- GetLatest returns { Version = "V.02", Changes = { ... }, Date = "...", Required = false, Updating = false }
function Update:Watch(o)
	if self.watch then self.watch.on = false end
	local w = { on = true }
	self.watch = w
	task.spawn(function()
		local told, down
		while w.on do
			local ok, new_ = pcall(o.GetLatest)
			raise()
			if not w.on then return end
			if ok and type(new_) == "table" then
				local info = { Game = o.Game, From = o.Version, To = new_.Version, Date = new_.Date, Changes = new_.Changes, Required = new_.Required, Message = new_.Message, Eta = new_.Eta, OnUpdate = o.OnUpdate, OnLater = o.OnLater, Discord = o.Discord, Website = o.Website, Rules = o.Rules, Picture = o.Picture }
				if new_.Updating then
					if not down then
						down = true
						info.Kind = "updating"
						self:Show(info)
					end
				else
					down = nil
					local v = new_.Version
					if v and tostring(v) ~= tostring(o.Version) and told ~= v then
						told = v
						local L = self:Show(info)
						-- do not cover the game while farming: wait under the round logo
						if not new_.Required and not o.OpenAtOnce then
							L.Window:Toggle(false)
							self.UI:Notify({ Title = "Update available", Content = tostring(v) .. " is ready. Press the round logo on the right.", Duration = 8 })
						end
					end
				end
			end
			task.wait(math.max(30, tonumber(o.Every) or 300))
		end
	end)
	function w:Stop() self.on = false end
	return w
end

ENV.NexusHubUpdate = Update

return Update
