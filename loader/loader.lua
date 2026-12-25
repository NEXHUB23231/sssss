--[[ ===========================================================================
	NEXUS SCRIPTS loader  v12
	- asks the website which script fits this game (PlaceId, GameId as a backup)
	- WindUI key window; keys are checked by the website's server
	- loads the PC or mobile version, and reloads itself after a teleport

	ADD A GAME: Admin > Scripts on the website. This file does not change.
=========================================================================== ]]

local API  = "__API__"
local SLUG = "__SLUG__" -- empty: pick the script by game

local CONFIG = {
	version       = "v12",
	tries         = 3,    -- download attempts before giving up
	oncePerServer = true, -- block a second load on the same server
	windui        = "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
	icon          = "rocket",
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
	local parts = {}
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
-- key window; returns the accepted key, or nil if the window could not open
local function askKey(found, device, rid, rname, exec)
	local source, reason = fetch(CONFIG.windui)
	local compiled = source and loadstring(source)
	if not compiled then
		notify("Key window failed to load: " .. tostring(reason or "bad file"))
		return nil
	end
	local ok, WindUI = pcall(compiled)
	if not ok then
		notify("Key window error: " .. tostring(WindUI))
		return nil
	end

	local accepted
	WindUI.Services.nexusscripts = {
		Name = "NEXUS SCRIPTS",
		Icon = "shield-check",
		Args = {},
		New = function()
			return {
				Verify = function(key)
					local result = api("check", {
						key = tostring(key), device = device, rid = rid, rname = rname, exec = exec,
					})
					if result.ok then
						accepted = tostring(key)
						return true, "Key valid"
					end
					return false, result.error or "Invalid key"
				end,
				Copy = function()
					-- a personal link: the key it gives is already locked to this device
					local link = tostring(found.site or "") .. "/key"
					local started = api("key/start", { device = device, rid = rid, rname = rname })
					if started.ok then
						link = link .. "?s=" .. started.token
					end
					if setclipboard then
						setclipboard(link)
					end
					return link
				end,
			}
		end,
	}

	-- waits here until the key is accepted; a saved key is checked on its own
	local Window = WindUI:CreateWindow({
		Title = "NEXUS SCRIPTS", Icon = CONFIG.icon, Author = found.name,
		Folder = "NexusScripts", Theme = "Dark", Transparent = true, Resizable = true,
		KeySystem = {
			Note = "Get a key, then paste it here. It works on this device only.",
			SaveKey = true,
			API = { {
				Title = "Get key",
				Desc  = "Click to copy link",
				Icon  = "key-round",
				Type  = "nexusscripts",
			} },
		},
	})
	while not accepted do
		task.wait(0.1)
	end
	task.wait(0.5)
	pcall(function()
		Window:Destroy()
	end)
	return accepted
end

-- ---------------------------------------------------------------------------
local function boot()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end

	local placeId, universeId = idToText(game.PlaceId), idToText(game.GameId)
	local found = api("find", { place = placeId, universe = universeId, s = SLUG })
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
	if found.needs_key then
		key = askKey(found, device, rid, rname, exec)
		if not key then
			return
		end
	end
	env.SCRIPT_KEY = key

	notify("Loading " .. found.name .. " " .. found.version .. "...")
	local script = api("script", {
		s = found.slug, key = key, device = device, mobile = isMobile() and "1" or "0",
		rid = rid, rname = rname, exec = exec,
	})
	if not script.ok then
		notify(tostring(script.error))
		return
	end

	local source, reason = script.code, nil
	if not source then
		source, reason = fetch(script.url)
	end
	if not source then
		notify("Download failed: " .. tostring(reason))
		return
	end
	local chunk, compileError = loadstring(source)
	if not chunk then
		notify("Script error: " .. tostring(compileError))
		return
	end

	-- run the loader again after a teleport; the saved key is reused
	if queue_on_teleport and not env.NexusQueued then
		env.NexusQueued = true
		pcall(queue_on_teleport, 'loadstring(game:HttpGet("' .. API .. "/loader" .. '"))()')
	end

	env[loadedFlag] = true
	local ok, err = pcall(chunk)
	if not ok then
		env[loadedFlag] = nil
		notify("Error: " .. tostring(err))
		warn("[" .. TAG .. "] " .. tostring(err))
	end
end

boot()
