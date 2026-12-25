--[[ ===========================================================================
	NEXUS SCRIPTS loader  v14
	- asks the website which script fits this game (PlaceId, GameId as a backup)
	- key window and menus: NEXUSHUB UI (loader/ui); keys are checked by the website's server
	- every script gets the NEXUSHUB menu, also the ones written for scriptnow UI
	- shows the announcement from Admin > Announcements, also while playing
	- loads the PC or mobile version, and reloads itself after a teleport

	ADD A GAME: Admin > Scripts on the website. This file does not change.
=========================================================================== ]]

local API  = "__API__"
local SLUG = "__SLUG__" -- empty: pick the script by game

local CONFIG = {
	version       = "v14",
	tries         = 3,    -- download attempts before giving up
	newsEvery     = 600,  -- seconds between checks for a new announcement
	newsStays     = 20,   -- seconds the announcement stays on screen
	oncePerServer = true, -- block a second load on the same server
	keyFile       = "nexus_scripts_key", -- saved key: workspace/NexusHub/<this>.txt
	discord       = "dc.gg/nexsushub",
}

-- ---------------------------------------------------------------------------
local HttpService = game:GetService("HttpService")
local UIS         = game:GetService("UserInputService")
local StarterGui  = game:GetService("StarterGui")
local env         = (getgenv and getgenv()) or _G

local TAG = "NEXUS SCRIPTS " .. CONFIG.version

local function notify(text)
	print("[" .. TAG .. "] " .. text)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = TAG, Text = text, Duration = 5 })
	end)
end

-- IDs as text, so the long numbers are never rounded
local function idToText(n)
	return string.format("%.0f", n)
end

local function isMobile()
	local name = ""
	if identifyexecutor then
		name = string.lower(tostring((identifyexecutor())))
	end
	for _, m in ipairs({ "delta", "arceus", "codex", "cryptic", "vega", "fluxus", "krnl" }) do
		if string.find(name, m, 1, true) then
			return true
		end
	end
	return UIS.TouchEnabled and not UIS.KeyboardEnabled
end

local function deviceId()
	local id
	pcall(function()
		id = gethwid and gethwid()
	end)
	if not id or id == "" then
		pcall(function()
			id = game:GetService("RbxAnalyticsService"):GetClientId()
		end)
	end
	return tostring(id or "")
end

-- shown to the site's owner next to the key: Roblox account and executor
local function whoIsPlaying()
	local id, name, executor = "", "", ""
	pcall(function()
		local player = game:GetService("Players").LocalPlayer
		id, name = idToText(player.UserId), player.Name
	end)
	pcall(function()
		local title, version = identifyexecutor()
		executor = tostring(title) .. (version and " " .. tostring(version) or "")
	end)
	return id, name, executor
end

-- download text from a link, retrying a few times; nil + reason on failure
local function fetch(url)
	local reason
	for attempt = 1, CONFIG.tries do
		local ok, result = pcall(function()
			return game:HttpGet(url)
		end)
		if ok and type(result) == "string" and result ~= "" and result:sub(1, 14) ~= "404: Not Found" then
			return result
		end
		reason = (not ok and tostring(result)) or "file not found or empty"
		if attempt < CONFIG.tries then
			task.wait(1)
		end
	end
	return nil, reason
end

-- ask the website; always returns a table with .ok, and .error when it failed
local function api(route, params)
	-- the time makes every address new: the game remembers answers of addresses it has seen
	local parts = { "t=" .. string.format("%.3f", os.clock()) .. "-" .. os.time() }
	for name, value in pairs(params) do
		table.insert(parts, name .. "=" .. HttpService:UrlEncode(value))
	end
	local body, reason = fetch(API .. "/" .. route .. "?" .. table.concat(parts, "&"))
	if not body then
		return { ok = false, error = "No connection: " .. tostring(reason) }
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(body)
	end)
	if ok and type(data) == "table" then
		return data
	end
	return { ok = false, error = "Unexpected answer from the server" }
end

-- ---------------------------------------------------------------------------
-- announcement card at the top of the screen; each one is shown once per server
local function make(class, parent, props)
	local item = Instance.new(class)
	for name, value in pairs(props) do
		item[name] = value
	end
	item.Parent = parent
	return item
end

local function showNews(news)
	if type(news) ~= "table" or not news.id then
		return
	end
	local flag = "NexusNews_" .. game.JobId
	if env[flag] == news.id then
		return
	end
	env[flag] = news.id

	local title, body = tostring(news.title), tostring(news.body or "")
	local shown = pcall(function()
		local parent = (gethui and gethui()) or game:GetService("CoreGui")
		local old = parent:FindFirstChild("NexusNews")
		if old then
			old:Destroy()
		end
		local gui = make("ScreenGui", nil, { Name = "NexusNews", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9999 })
		local card = make("Frame", gui, {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.new(0.9, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromRGB(13, 17, 28), BorderSizePixel = 0,
		})
		make("UISizeConstraint", card, { MaxSize = Vector2.new(440, math.huge) })
		make("UICorner", card, { CornerRadius = UDim.new(0, 14) })
		make("UIStroke", card, { Color = Color3.fromRGB(0, 85, 255), Thickness = 1.5 })
		make("UIPadding", card, {
			PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 16), PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18),
		})
		local texts = make("Frame", card, {
			Size = UDim2.new(1, -36, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		})
		make("UIListLayout", texts, { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder })
		local function line(order, text, size, font, color)
			make("TextLabel", texts, {
				LayoutOrder = order, Text = text, TextSize = size, Font = font, TextColor3 = color,
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
				TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			})
		end
		line(1, "NEXUS SCRIPTS", 12, Enum.Font.GothamBold, Color3.fromRGB(90, 145, 255))
		line(2, title, 18, Enum.Font.GothamBold, Color3.fromRGB(255, 255, 255))
		if body ~= "" then
			line(3, body, 14, Enum.Font.Gotham, Color3.fromRGB(195, 203, 219))
		end
		local close = make("TextButton", card, {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, -6), Size = UDim2.new(0, 36, 0, 36),
			BackgroundTransparency = 1, Text = "X", TextSize = 16, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(195, 203, 219),
		})
		close.MouseButton1Click:Connect(function()
			gui:Destroy()
		end)
		gui.Parent = parent
		task.delay(CONFIG.newsStays, function()
			gui:Destroy()
		end)
	end)
	if not shown then
		notify(title .. (body ~= "" and ": " .. body or ""))
	end
end

-- keeps looking for a new announcement while the player is in the game
local function watchNews()
	if env.NexusNewsWatch == game.JobId then
		return
	end
	env.NexusNewsWatch = game.JobId
	task.spawn(function()
		while true do
			task.wait(CONFIG.newsEvery)
			local latest = api("news", {})
			if latest.ok then
				showNews(latest.news)
			end
		end
	end)
end

-- ---------------------------------------------------------------------------
-- NEXUSHUB UI, served by the website: "menu" for the scripts, "keywindow" for the key
-- (from the website's fast file host first, then from the API)
local function library(name, site)
	local problem
	for _, url in ipairs({ tostring(site or "") .. "/ui/" .. name .. ".lua", API .. "/ui?s=" .. name }) do
		local source, reason = fetch(url)
		local compiled
		if source then
			compiled, reason = loadstring(source)
		end
		if compiled then
			local ok, result = pcall(compiled)
			if ok and type(result) == "table" then
				return result
			end
			reason = result
		end
		problem = tostring(reason)
	end
	return nil, problem
end

local function savedKey()
	local key
	pcall(function()
		key = readfile("NexusHub/" .. CONFIG.keyFile .. ".txt")
	end)
	if not key or key == "" then
		-- key saved by the previous version of this loader
		pcall(function()
			for _, path in ipairs(listfiles("NexusScripts")) do
				if string.sub(path, -4) == ".key" then
					key = readfile(path)
				end
			end
		end)
	end
	return key and (string.gsub(key, "%s", "")) or ""
end

-- returns the accepted key, the server's answer and the open window (nil when a
-- saved key was used); nil if the player closed the window
local function askKey(found, device, rid, rname, exec)
	local answer
	local function check(key)
		local result = api("check", { key = key, device = device, rid = rid, rname = rname, exec = exec })
		if result.ok then
			answer = result
		end
		return result.ok == true, result.ok and "Key accepted." or tostring(result.error or "Invalid key")
	end

	local old = savedKey()
	local note
	if old ~= "" then
		local good, text = check(old)
		if good then
			return old, answer
		end
		note = text
		if not string.find(text, "No connection", 1, true) then
			pcall(function()
				delfile("NexusHub/" .. CONFIG.keyFile .. ".txt") -- saved again once it works
			end)
		end
	end

	local lib, reason = library("keywindow", found.site)
	if not lib then
		notify("Key window failed to load: " .. tostring(reason))
		return nil
	end
	local accepted, closed
	local window = lib:CreateLoader({
		Game = found.name, Version = CONFIG.version, KeyFile = CONFIG.keyFile, SaveKey = true,
		Status = note, Discord = "https://" .. CONFIG.discord, Website = found.site,
		OnGetKey = function()
			-- a personal link: the key it gives is already locked to this device
			local link = tostring(found.site or "") .. "/key"
			local started = api("key/start", { device = device, rid = rid, rname = rname })
			if started.ok then
				link = link .. "?s=" .. started.token
			end
			return link
		end,
		OnCheckKey = function(key)
			return check(key)
		end,
		-- stays on the loading page until boot() has started the script
		OnLoad = function(self, key)
			accepted = key
			while not self.scriptReady and not self.dead do
				task.wait(0.1)
			end
		end,
		OnClose = function()
			closed = true
		end,
	})
	if note then
		window:SetKey(old)
	end
	while not accepted and not closed do
		task.wait(0.1)
	end
	return accepted, answer, window
end

-- ---------------------------------------------------------------------------
-- Scripts load their menu from scriptnow.net. The link is swapped while the script
-- starts, so it opens NEXUSHUB UI instead; the script's own file is not changed.
local MENU_CALL = "loadstring%s*%(%s*game%s*:%s*HttpGet%s*%(%s*[\"']https://scriptnow%.net/ui/v1[^\"']*[\"'][^%)]*%)%s*%)%s*%(%s*%)"

local function withOurMenu(code)
	return (string.gsub(code, MENU_CALL, "((getgenv and getgenv() or _G).NexusHubUI)"))
end

local function start(source, site, expires, onClose)
	local menu, reason = library("menu", site)
	if not menu then
		notify("NEXUSHUB menu failed to load: " .. tostring(reason))
		return loadstring(source)
	end
	if expires then
		env.NexusHubKeyExpires = expires
	end
	env.NexusHubUI = menu.ForScripts({
		Discord = CONFIG.discord, KeyExpires = expires, OnClose = onClose,
	})
	local chunk, compileError = loadstring(withOurMenu(source))
	if not chunk then
		return nil, compileError
	end
	-- obfuscated scripts unpack themselves and call loadstring, so that call is watched too
	local base = getfenv(chunk)
	local realLoad, realWrite = loadstring, writefile
	setfenv(chunk, setmetatable({
		loadstring = function(code, name)
			if type(code) == "string" then
				code = withOurMenu(code)
			end
			return realLoad(code, name)
		end,
		-- the copy a script keeps for rejoining would skip the key; this loader rejoins by itself
		writefile = realWrite and function(path, content)
			if type(content) == "string" and string.find(content, MENU_CALL) then
				content = "-- NEXUS SCRIPTS: started by the loader"
			end
			return realWrite(path, content)
		end,
	}, { __index = base, __newindex = base }))
	return chunk
end

-- ---------------------------------------------------------------------------
local function boot()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end

	local placeId, universeId = idToText(game.PlaceId), idToText(game.GameId)
	local found = api("find", { place = placeId, universe = universeId, s = SLUG })
	showNews(found.news)
	if not found.ok then
		notify(tostring(found.error) .. " (PlaceId " .. placeId .. ")")
		return
	end

	local loadedFlag = "NexusLoaded_" .. game.JobId .. "_" .. found.slug
	if CONFIG.oncePerServer and env[loadedFlag] then
		notify(found.name .. " is already loaded on this server")
		return
	end

	local device, key = deviceId(), ""
	local rid, rname, exec = whoIsPlaying()
	local answer, window
	if found.needs_key then
		key, answer, window = askKey(found, device, rid, rname, exec)
		if not key then
			return
		end
	end
	env.SCRIPT_KEY = key

	local function progress(part, text)
		if window then
			window:SetProgress(part, text)
		end
	end
	local function fail(text)
		notify(text)
		if window then
			window:Close()
		end
	end

	progress(0.25, "Finding the script...")
	notify("Loading " .. found.name .. " " .. found.version .. "...")
	local script = api("script", {
		s = found.slug, key = key, device = device, mobile = isMobile() and "1" or "0",
		rid = rid, rname = rname, exec = exec,
	})
	if not script.ok then
		fail(tostring(script.error))
		return
	end

	progress(0.5, "Downloading...")
	local source, reason = script.code, nil
	if not source then
		source, reason = fetch(script.url)
	end
	if not source then
		fail("Download failed: " .. tostring(reason))
		return
	end
	progress(0.75, "Opening the menu...")
	local expires
	if answer then
		expires = answer.seconds_left and os.time() + answer.seconds_left or "Lifetime"
	end
	local chunk, compileError = start(source, found.site, expires, function()
		env[loadedFlag] = nil -- closed menu: the loader may be run again
	end)
	if not chunk then
		fail("Script error: " .. tostring(compileError))
		return
	end

	-- run the loader again after a teleport; the saved key is reused
	if queue_on_teleport and not env.NexusQueued then
		env.NexusQueued = true
		pcall(queue_on_teleport, 'loadstring(game:HttpGet("' .. API .. "/loader?t=" .. os.time() .. '"))()')
	end

	watchNews()
	env[loadedFlag] = true
	local ok, err = pcall(chunk)
	if not ok then
		env[loadedFlag] = nil
		fail("Error: " .. tostring(err))
		warn("[" .. TAG .. "] " .. tostring(err))
	elseif window then
		window.scriptReady = true
	end
end

boot()
