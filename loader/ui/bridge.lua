
-- ---------------------------------------------------------------------------
-- NEXUS SCRIPTS bridge: hands NEXUSHUB UI to scripts written for scriptnow UI.
-- Both have the same functions, so only the differences are handled here.
-- opt: Discord, Website, KeyExpires, Touch, OnClose, OnPremiumKey(key) -> ok, message
function UI.ForScripts(opt)
	opt = opt or {}
	local Http = game:GetService("HttpService")
	local Kit = setmetatable({}, { __index = UI })
	Kit.Touch = opt.Touch == true

	-- options that NEXUSHUB UI already has in its own Settings and Themes tabs
	local BUILT_IN = { ["Anti AFK"] = true, ["Auto Rejoin"] = true, ["Rejoin Now"] = true, ["Theme"] = true }
	local function nothing() end
	local function skipped() return setmetatable({}, { __index = function() return nothing end }) end

	-- the script's Settings tab becomes the menu's own one; its extra options are kept
	local function settingsTab(real)
		local own
		return setmetatable({}, { __index = function(_, k)
			local f = real[k]
			if type(f) ~= "function" then return f end
			return function(_, o, ...)
				if k:sub(1, 6) == "Create" and k ~= "CreateSection" then
					if type(o) == "table" and BUILT_IN[o.Name] then return skipped() end
					own = own or real:CreateSection({ Name = "This game", Icon = "gamepad-2" })
					return own[k](own, o, ...)
				end
				return f(real, o, ...)
			end
		end })
	end

	-- options saved with the old menu are taken over once
	local function takeOldConfig(win, folder)
		pcall(function()
			local old = "ScriptNowUI/" .. folder .. "/default.json"
			local free = "NexusHub/" .. folder:gsub("[^%w%-_ ]", "_") .. "/default.json"
			if UI.IsPremium and isfile(free) then old = free end
			if isfile(win:_file("default")) or not isfile(old) then return end
			local data = Http:JSONDecode(readfile(old))
			if old ~= free then data.NX_AntiAFK, data.NX_AutoRejoin = data["Anti AFK"], data["Auto Rejoin"] end
			if not isfolder("NexusHub") then makefolder("NexusHub") end
			if not isfolder(win.folder) then makefolder(win.folder) end
			writefile(win:_file("default"), Http:JSONEncode(data))
		end)
	end

	-- phone scripts draw their own open button; this menu has one already
	local function removeOldButton()
		local places = {}
		pcall(function() places[#places + 1] = gethui() end)
		pcall(function() places[#places + 1] = game:GetService("CoreGui") end)
		for _, place in ipairs(places) do
			pcall(function()
				for _, g in ipairs(place:GetChildren()) do
					local b = g:FindFirstChild("NexusOpen")
					if b then b:Destroy() end
				end
			end)
		end
	end

	function Kit:CreateWindow(o)
		local c = {}
		for k, v in pairs(o or {}) do c[k] = v end
		c.Theme = type(c.Theme) == "string" and c.Theme or "Nexus"
		if UI.IsPremium then c.Theme = nil end
		c.Size = nil
		c.Touch = c.Touch or opt.Touch -- the Premium menu: phone layout when the loader says so
		if UI.IsPremium then c.Loadstring = nil end -- the loader itself comes back after a rejoin
		c.Discord = c.Discord or opt.Discord
		c.Website = c.Website or opt.Website
		c.KeyExpires = opt.KeyExpires
		c.OnClose = function()
			if o and o.OnClose then pcall(o.OnClose) end
			if opt.OnClose then pcall(opt.OnClose) end
		end
		local win = UI:CreateWindow(c)
		local create, load_, building = win.CreateTab, win.LoadConfig, false
		win.CreateTab = function(self, t)
			local name = type(t) == "table" and t.Name or t
			if name ~= "Settings" or building then return create(self, t) end
			building = true
			local real = self:CreateSettingsTab()
			building = false
			return settingsTab(real)
		end
		win.LoadConfig = function(self, name)
			building = true
			removeOldButton()
			if name == nil then takeOldConfig(self, tostring(c.ConfigFolder or c.Title or "Hub")) end
			local a, b = load_(self, name)
			if opt.OnPremiumKey and not self.premiumBox then
				self.premiumBox = true
				pcall(function()
					local busy = false
					local s = self:CreateSettingsTab():CreateSection({ Name = "Premium", Icon = "gem" })
					s:CreateInput({ Name = "Premium key", Icon = "key", Placeholder = "Paste your key", Callback = function(v)
						v = tostring(v or ""):gsub("%s", "")
						if v == "" or busy then return end
						busy = true
						local ok, text = opt.OnPremiumKey(v)
						busy = false
						UI:Notify({ Title = ok and "Premium is on" or "Premium key", Content = tostring(text), Duration = 6 })
					end })
					s:CreateLabel("With Premium every free script opens without a key and without checkpoints.")
				end)
			end
			return a, b
		end
		return win
	end
	return Kit
end

return UI
