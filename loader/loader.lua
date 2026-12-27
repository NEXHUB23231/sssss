--[[ ===========================================================================
	NEXUS SCRIPTS loader  v22  (free and Premium: the website fills in TIER)
	- asks the website which script fits this game (PlaceId, GameId as a backup)
	- key window and menus: NEXUSHUB UI (loader/ui); keys are checked by the website's server
	- every script gets the NEXUSHUB menu, also the ones written for scriptnow UI
	- before a premiere it opens a countdown, and an update window when a script changes
	- shows the announcement from Admin > Announcements, also while playing
	- tells the game panel who is online; shows its news, polls, giveaways, prizes and blocks
	- loads the PC or mobile version, and reloads itself after a teleport

	ADD A GAME: Admin > Scripts on the website. This file does not change.
=========================================================================== ]]

local API  = "__API__"
local REST, ANON = "__REST__", "__ANON__" -- the public database address, for "who is online"
local SLUG = "__SLUG__" -- empty: pick the script by game
local PREMIUM = "__TIER__" == "premium" -- the Premium loader takes Premium keys only

local CONFIG = {
	version       = "v22",
	tries         = 3,    -- download attempts before giving up
	liveEvery     = 30,   -- seconds between checks for something from the game panel
	newsEvery     = 600,  -- seconds between checks for an announcement or a new version
	newsStays     = 20,   -- seconds the announcement stays on screen
	oncePerServer = true, -- block a second load on the same server
	keyFile       = PREMIUM and "nexus_premium_key" or "nexus_scripts_key", -- saved key: workspace/NexusHub/<this>.txt
	discord       = "dc.gg/nexsushub",
}

-- ---------------------------------------------------------------------------
local HttpService = game:GetService("HttpService")
local UIS         = game:GetService("UserInputService")
local StarterGui  = game:GetService("StarterGui")
local env         = (getgenv and getgenv()) or _G

local TAG = (PREMIUM and "NEXUS PREMIUM " or "NEXUS SCRIPTS ") .. CONFIG.version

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

-- the menu library: the Premium one with a Premium key, else the normal one
local premiumLook = PREMIUM
local menus = {}
local function openMenu(site)
	local name = premiumLook and "premium" or "menu"
	local reason
	if not menus[name] then
		menus[name], reason = library(name, site)
	end
	if not menus[name] and name == "premium" then
		return library("menu", site) -- better the normal menu than none
	end
	return menus[name], reason
end

local function savedKey(file, vip)
	local key
	pcall(function()
		key = readfile("NexusHub/" .. file .. ".txt")
	end)
	if (not key or key == "") and vip then
		-- a Premium key that was pasted into the normal loader; a free key stays where it is
		pcall(function()
			local other = readfile("NexusHub/nexus_scripts_key.txt")
			key = string.find(other, "^%s*NEXUS%-PREMIUM") and other or nil
		end)
	elseif not key or key == "" then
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

local function savePremium(key)
	pcall(function()
		if not isfolder("NexusHub") then
			makefolder("NexusHub")
		end
		writefile("NexusHub/nexus_premium_key.txt", key)
	end)
end

-- returns the accepted key, the server's answer and the open window (nil when a
-- saved key was used); nil if the player closed the window
local function askKey(found, device, rid, rname, exec)
	local answer
	local vip = PREMIUM or found.premium == true -- a Premium script asks for a Premium key in every loader
	local file = vip and "nexus_premium_key" or CONFIG.keyFile
	local function check(key)
		local result = api("check", { key = key, device = device, rid = rid, rname = rname, exec = exec })
		if result.ok and vip and not result.premium then
			return false, "This is a free key. Get Premium on our website"
		end
		if result.ok then
			answer = result
		end
		return result.ok == true, result.ok and "Key accepted." or tostring(result.error or "Invalid key"),
			result.ok and (result.seconds_left and os.time() + result.seconds_left or "Lifetime") or nil
	end

	-- a saved Premium key goes first; without a working one the free key is used as always
	if not vip then
		local premium = savedKey("nexus_premium_key", true)
		if premium ~= "" and check(premium) then
			return premium, answer
		end
	end
	-- this device has Premium already: no key window and no checkpoints
	local mine = api("mine", { device = device, rid = rid }).key
	if type(mine) == "string" and check(mine) then
		savePremium(mine)
		return mine, answer
	end

	local old = savedKey(file, vip)
	local note
	if old ~= "" then
		local good, text = check(old)
		if good then
			return old, answer
		end
		note = text
		if not string.find(text, "No connection", 1, true) then
			pcall(function()
				delfile("NexusHub/" .. file .. ".txt") -- saved again once it works
			end)
		end
	end

	local lib, reason
	if vip then
		lib, reason = library("premium", found.site)
		menus.premium = lib
	end
	if not lib then
		lib, reason = library("keywindow", found.site)
	end
	if not lib then
		notify("Key window failed to load: " .. tostring(reason))
		return nil
	end
	local accepted, closed
	local window = lib:CreateLoader({
		Game = found.name, GameVersion = "v" .. found.version, Version = CONFIG.version, KeyFile = file, SaveKey = true,
		OnTrial = found.trial and function()
			local trial = api("trial/start", { device = device, rid = rid, rname = rname })
			return trial.ok and trial.key or nil, tostring(trial.error)
		end or nil,
		OnPremium = not vip and function()
			return tostring(found.site or "") .. "/shop"
		end or nil,
		Status = note, Discord = "https://" .. CONFIG.discord, Website = found.site,
		OnGetKey = function()
			if vip then
				return tostring(found.site or "") .. "/shop", "Open it in your browser to get Premium."
			end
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

local function start(source, site, expires, onClose, premium, onPremiumKey)
	local menu, reason = openMenu(site)
	if not menu then
		notify("NEXUSHUB menu failed to load: " .. tostring(reason))
		return loadstring(source)
	end
	if expires then
		env.NexusHubKeyExpires = expires
	end
	if premium and premium.code then
		local ok, problem = pcall(function()
			loadstring(premium.code)()(menu, { Plan = premium.plan, Expires = expires, Shop = tostring(site) .. "/shop" })
		end)
		if not ok then
			warn("[" .. TAG .. "] Premium menu: " .. tostring(problem))
		end
	end
	env.NexusHubUI = menu.ForScripts({
		Discord = CONFIG.discord, KeyExpires = expires, OnClose = onClose,
		Touch = isMobile(), OnPremiumKey = not premium and onPremiumKey or nil,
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
-- small windows of NEXUSHUB UI: "premiere" (countdown) and "update"
local function smallWindow(name, global, site)
	local old = env[global]
	if type(old) == "table" then
		pcall(function()
			if old.watch then
				old.watch:Stop()
			end
			if old.window then
				old.window:Close()
			end
		end)
	end
	local menu, reason = openMenu(site)
	if not menu then
		return nil, reason
	end
	local lib, problem = library(name, site)
	if lib and menu.IsPremium then
		return name == "update" and menu:DressUpdate(lib) or menu:DressPremiere(lib)
	elseif lib then
		lib.UI = menu
	end
	return lib, problem
end

-- lines of a text from the admin panel; "Fixed: the menu" becomes a title with a text
local function listOf(text, titles)
	local list = {}
	for line in string.gmatch(tostring(text or ""), "[^\r\n]+") do
		line = string.gsub(string.gsub(line, "%*%*", ""), "^[%s%-%*#]+", "")
		if line ~= "" and #list < 12 then
			local title, rest = string.match(line, "^(%a+):%s*(.+)$")
			table.insert(list, titles and title and { title, rest } or line)
		end
	end
	return list
end

-- ---------------------------------------------------------------------------
-- The game panel: every half a minute the website hears that this loader is open and
-- answers with news, polls, giveaways, prizes, kicks and blocks for this player.
local ask = request or http_request or (syn and syn.request) or (http and http.request)

local function eventWindows(site)
	if not menus.premium then
		menus.premium = library("premium", site)
	end
	return menus.premium
end

local function startLive(found)
	local mine = {}
	env.NexusLive = mine -- a loader that was run again takes over
	local device = deviceId()
	local id, name = whoIsPlaying()
	local display = ""
	pcall(function()
		display = game:GetService("Players").LocalPlayer.DisplayName
	end)
	local about = { p_device = device, p_id = id, p_name = name, p_display = display, p_game = tostring(found.name or "") }
	local direct = ask ~= nil and ANON ~= ""

	local function getEvents()
		if direct then
			local ok, answer = pcall(ask, {
				Url = REST .. "/rpc/live", Method = "POST", Body = HttpService:JSONEncode(about),
				Headers = { ["Content-Type"] = "application/json", apikey = ANON },
			})
			if ok and type(answer) == "table" and tonumber(answer.StatusCode) == 200 then
				local good, list = pcall(HttpService.JSONDecode, HttpService, answer.Body)
				return good and type(list) == "table" and list or {}
			end
			return {}
		end
		local answer = api("live", { device = device, rid = id, rname = name, dname = display, game = about.p_game })
		return type(answer.events) == "table" and answer.events or {}
	end
	-- the windows are downloaded only when there is something new to show
	local function anythingNew(list)
		local seen = {}
		pcall(function()
			for _, old in ipairs(HttpService:JSONDecode(readfile("NexusHub/seen.json"))) do
				seen[old] = true
			end
		end)
		for _, e in ipairs(list) do
			if not seen[tostring(e.id)] then
				return true
			end
		end
		return false
	end

	local every = direct and CONFIG.liveEvery or CONFIG.liveEvery * 2
	task.spawn(function()
		local list
		while env.NexusLive == mine do
			list = getEvents()
			if anythingNew(list) then
				break
			end
			task.wait(every)
		end
		local ui = env.NexusLive == mine and eventWindows(found.site)
		if not ui then
			return
		end
		local stop
		stop = ui:Listen({
			Every = every, Discord = CONFIG.discord,
			Fetch = function()
				if env.NexusLive ~= mine then
					if stop then
						stop()
					end
					return {}
				end
				local first = list
				list = nil
				return first or getEvents()
			end,
			OnVote = function(poll, answer)
				local r = api("live/vote", { device = device, rid = id, poll = poll, answer = answer })
				return r.ok == true, r.votes or r.error
			end,
			OnJoin = function(giveaway)
				local r = api("live/join", { device = device, rid = id, giveaway = giveaway })
				return r.ok == true, r.joined or r.error
			end,
		})
	end)
end

-- a banned player or a closed loader; false when the window could not be shown
local function showBlock(found)
	local ui = eventWindows(found.site)
	if not ui or type(found.block) ~= "table" then
		return false
	end
	return (pcall(function()
		ui:HandleEvent(found.block, { Discord = CONFIG.discord })
	end))
end

-- with a Premium key the game's Premium script is looked for, else the free one
local vipPlayer = PREMIUM
local function find()
	return api("find", {
		place = idToText(game.PlaceId), universe = idToText(game.GameId), s = SLUG, tier = vipPlayer and "premium" or nil,
		device = deviceId(), rid = (whoIsPlaying()),
	})
end

local launch, boot

-- "What's new" once per version, and a check for new versions while playing
local function follow(found, justUpdated)
	local lib = smallWindow("update", "NexusHubUpdate", found.site)
	if not lib then
		watchNews()
		return
	end
	local version = "v" .. found.version
	local wasUpdating = found.state == "updating"
	local news = {
		Id = found.slug, Game = found.name, To = version, Changes = listOf(found.changes, true),
		Date = os.date("%d %b %Y", found.updated), Discord = CONFIG.discord, Website = found.site,
	}
	if justUpdated then
		pcall(function()
			writefile("NexusHub/seen_" .. found.slug .. ".txt", version)
		end)
	elseif not wasUpdating and #news.Changes > 0 then
		lib:News(news)
	end
	lib:Watch({
		Game = found.name, Version = version, Discord = CONFIG.discord, Website = found.site, Every = CONFIG.newsEvery,
		GetLatest = function()
			local now = find()
			showNews(now.news)
			if not now.ok or now.slug ~= found.slug then
				return nil
			end
			local latest = "v" .. now.version
			if now.state == "updating" then
				wasUpdating = true
			elseif wasUpdating and latest == version then
				latest = version .. " (fixed)" -- the update is out, but the version number stayed
			end
			return {
				Version = latest, Changes = listOf(now.changes, true), Date = os.date("%d %b %Y", now.updated),
				Updating = now.state == "updating",
				Message = "The script still starts, but some features may not work until the update is out.",
			}
		end,
		OnUpdate = function(view)
			local now = find()
			if not now.ok then
				error(tostring(now.error), 0)
			end
			local ok, problem = launch(now, view, true)
			if not ok then
				error(problem, 0)
			end
		end,
	})
end

-- key, download and start; view is an open small window that shows the progress.
-- Returns true, or false and the reason
launch = function(found, view, updated)
	local loadedFlag = "NexusLoaded_" .. game.JobId .. "_" .. found.slug
	if CONFIG.oncePerServer and env[loadedFlag] and not updated then
		return false, found.name .. " is already loaded on this server"
	end

	local device, key = deviceId(), ""
	local rid, rname, exec = whoIsPlaying()
	local answer, window
	if found.needs_key or PREMIUM then
		key, answer, window = askKey(found, device, rid, rname, exec)
		if not key then
			return false, "No key entered"
		end
	end
	env.SCRIPT_KEY = key
	-- one loader for everyone: a Premium key opens the Premium script of this game, when there is one
	if answer and answer.premium and not vipPlayer then
		vipPlayer = true
		local better = find()
		if better.ok and better.premium and better.slug ~= found.slug then
			found = better
			loadedFlag = "NexusLoaded_" .. game.JobId .. "_" .. found.slug
			if CONFIG.oncePerServer and env[loadedFlag] and not updated then
				if window then
					window:Close()
				end
				return false, found.name .. " is already loaded on this server"
			end
		end
	end

	local function progress(part, text)
		if window then
			window:SetProgress(part, text)
		end
		if view then
			view:SetProgress(part, text)
		end
	end
	local function fail(text)
		if window then
			window:Close()
		end
		return false, text
	end

	progress(0.25, "Finding the script...")
	notify("Loading " .. found.name .. " " .. found.version .. "...")
	local script = api("script", {
		s = found.slug, key = key, device = device, mobile = isMobile() and "1" or "0",
		rid = rid, rname = rname, exec = exec,
	})
	if not script.ok then
		return fail(tostring(script.error))
	end

	premiumLook = PREMIUM or script.premium ~= nil
	progress(0.5, "Downloading...")
	local source, reason = script.code, nil
	if not source then
		-- the time again, so an update is not served from the game's memory
		source, reason = fetch(script.url .. (string.find(script.url, "?", 1, true) and "&" or "?") .. "t=" .. os.time())
	end
	if not source then
		return fail("Download failed: " .. tostring(reason))
	end
	progress(0.75, "Opening the menu...")
	local expires
	if answer then
		expires = answer.seconds_left and os.time() + answer.seconds_left or "Lifetime"
	end
	local round = {}
	local chunk, compileError = start(source, found.site, expires, function()
		if env.NexusRound == round then -- closed menu: the loader may be run again
			env[loadedFlag] = nil
			env.NexusLive = nil
			if env.NexusHubUpdate and env.NexusHubUpdate.watch then
				env.NexusHubUpdate.watch:Stop()
			end
		end
	end, script.premium, function(new)
		-- a Premium key pasted in the free menu: checked, saved, and the hub opens again as Premium
		local result = api("check", { key = new, device = device, rid = rid, rname = rname, exec = exec })
		if not result.ok then
			return false, tostring(result.error or "Invalid key")
		elseif not result.premium then
			return false, "This is a free key, not a Premium one."
		end
		savePremium(new)
		task.delay(1.5, function()
			pcall(function()
				env.NexusHubWindow:Destroy()
			end)
			task.wait(0.5)
			boot()
		end)
		return true, "Opening the Premium menu..."
	end)
	if not chunk then
		return fail("Script error: " .. tostring(compileError))
	end

	-- run the loader again after a teleport; the saved key is reused
	if queue_on_teleport and not env.NexusQueued then
		env.NexusQueued = true
		pcall(queue_on_teleport, 'loadstring(game:HttpGet("' .. API .. (PREMIUM and "/premium?t=" or "/loader?t=") .. os.time() .. '"))()')
	end

	env.NexusRound = round
	if updated and env.NexusHubWindow then
		pcall(function()
			env.NexusHubWindow:Destroy() -- the old version, with everything it was doing
		end)
		task.wait(0.2)
	end
	env[loadedFlag] = true
	local ok, err = pcall(chunk)
	if not ok then
		env[loadedFlag] = nil
		warn("[" .. TAG .. "] " .. tostring(err))
		return fail("Error: " .. tostring(err))
	end
	if window then
		window.scriptReady = true
	end
	task.spawn(follow, found, updated)
	return true
end

local function premiere(found)
	local lib, reason = smallWindow("premiere", "NexusHubPremiere", found.site)
	if not lib then
		notify(tostring(found.error) .. " (" .. tostring(reason) .. ")")
		return
	end
	lib:Show({
		Game = found.name, Version = "v" .. found.version, Features = listOf(found.about),
		StartsAt = lib:Now() + found.opens_in + 1, -- counted by the website, so nobody starts early
		Link = tostring(found.site) .. "/scripts/" .. found.slug, Discord = CONFIG.discord, Website = found.site,
		OnStart = function(view)
			local now = find()
			for _ = 1, 5 do
				if now.kind ~= "premiere" then
					break
				end
				task.wait(1)
				now = find()
			end
			if not now.ok then
				error(tostring(now.error), 0)
			end
			local ok, problem = launch(now, view)
			if not ok then
				error(problem, 0)
			end
		end,
	})
end

boot = function()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end

	local found = find()
	showNews(found.news)
	if found.kind == "blocked" and showBlock(found) then
		return
	end
	if found.kind == "premiere" then
		startLive(found)
		return premiere(found)
	end
	if found.kind == "offline" then
		local lib = smallWindow("update", "NexusHubUpdate", found.site)
		if lib then
			lib:Show({
				Kind = "updating", Game = found.name, To = "v" .. found.version, Title = "Script is offline",
				Message = "It is turned off until it is fixed. Try again later.", Discord = CONFIG.discord, Website = found.site,
			})
			return
		end
	end
	if not found.ok then
		notify(tostring(found.error) .. " (PlaceId " .. idToText(game.PlaceId) .. ")")
		return
	end
	startLive(found)
	local ok, problem = launch(found)
	if not ok then
		if not env.NexusHubWindow then
			env.NexusLive = nil
		end
		notify(problem)
	end
end

boot()
