-- NEXUSHUB PREMIUM extras: the Premium tab. The server sends this file only with a working Premium key.
-- return function(UI, info)   info: Plan, Expires (unix time or "Lifetime"), Shop (link)
return function(UI, info)
	if UI.Premium then
		UI.Premium = info -- extended while playing
		return
	end
	UI.Premium = info
	local LP = game:GetService("Players").LocalPlayer
	local Http = game:GetService("HttpService")
	local Lighting = game:GetService("Lighting")
	local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

	------------------------------------------------ helpers
	local function timeLeft()
		local e = UI.Premium.Expires
		if type(e) ~= "number" then return "Does not run out" end
		local s = math.max(0, e - os.time())
		if s >= 86400 then return math.floor(s / 86400) .. "d " .. math.floor(s % 86400 / 3600) .. "h" end
		return math.floor(s / 3600) .. "h " .. math.floor(s % 3600 / 60) .. "m"
	end
	local function copy(text, title)
		local ok = pcall(function() setclipboard(text) end)
		UI:Notify({ Title = ok and title or "Open this link", Content = text, Duration = 4 })
	end
	-- remembers what a feature changed and puts it back
	local function memory()
		local old = {}
		return function(inst, prop, value)
			pcall(function()
				local v = inst[prop]
				inst[prop] = value
				old[#old + 1] = { inst, prop, v }
			end)
		end, function()
			for i = #old, 1, -1 do pcall(function() old[i][1][old[i][2]] = old[i][3] end) end
			old = {}
		end
	end

	------------------------------------------------ the Premium tab
	local function premiumTab(win)
		local tab = win:CreateTab({ Name = "Premium", Icon = "gem", Title = "Premium", Desc = "Thank you for the support" })
		local me = tab:CreateSection({ Name = "Your Premium", Icon = "gem", Side = "Left" })
		local plan = me:CreateInfo({ Name = "Plan", Value = UI.Premium.Plan })
		local left = me:CreateInfo({ Name = "Time left", Value = timeLeft() })
		task.spawn(function()
			while not win.dead do
				plan:Set(UI.Premium.Plan)
				left:Set(timeLeft())
				task.wait(20)
			end
		end)
		if type(UI.Premium.Expires) == "number" then
			me:CreateButton({ Name = "Extend Premium", Desc = "New time is added to the same key", Icon = "rocket", Callback = function() copy(UI.Premium.Shop, "Shop link copied") end })
		end

		local fast = tab:CreateSection({ Name = "Performance and view", Icon = "gauge", Side = "Left" })
		fast:CreateToggle({ Name = "FPS boost", Desc = "Turns off shadows, particles and effects", Icon = "rocket", Flag = "NXP_Fps", Callback = function(on, active)
			if not on then return end
			local set, restore = memory()
			set(Lighting, "GlobalShadows", false)
			local kinds = { ParticleEmitter = true, Trail = true, Beam = true, Smoke = true, Fire = true, Sparkles = true, BloomEffect = true, BlurEffect = true, SunRaysEffect = true, DepthOfFieldEffect = true }
			local function calm(x) if kinds[x.ClassName] and x.Enabled then set(x, "Enabled", false) end end
			for _, place in ipairs({ workspace, Lighting }) do
				for i, x in ipairs(place:GetDescendants()) do
					calm(x)
					if i % 2000 == 0 then task.wait() end
				end
			end
			local c = workspace.DescendantAdded:Connect(function(x) task.defer(calm, x) end)
			while active() do task.wait(0.5) end
			c:Disconnect()
			restore()
		end })
		fast:CreateToggle({ Name = "Full bright", Desc = "No dark places, day or night", Icon = "sun", Flag = "NXP_Bright", Callback = function(on, active)
			if not on then return end
			local set, restore = memory()
			set(Lighting, "Brightness", 2)
			set(Lighting, "ClockTime", 14)
			set(Lighting, "FogEnd", 100000)
			set(Lighting, "Ambient", rgb(178, 178, 178))
			set(Lighting, "OutdoorAmbient", rgb(178, 178, 178))
			while active() do
				Lighting.ClockTime, Lighting.FogEnd = 14, 100000 -- many games keep changing these
				task.wait(0.5)
			end
			restore()
		end })
		fast:CreateSlider({ Name = "Field of view", Icon = "eye", Min = 50, Max = 120, Step = 1, Default = 70, Flag = "NXP_Fov", Callback = function(v)
			pcall(function() workspace.CurrentCamera.FieldOfView = v end)
		end })

		------------------------------------ for videos and streams
		local rec = tab:CreateSection({ Name = "Recording", Icon = "camera", Side = "Right" })
		local hidden = false
		rec:CreateToggle({ Name = "Hide my name", Desc = "In this menu and above your head, on your screen", Icon = "eye", Flag = "NXP_Hide", Callback = function(on, active)
			hidden = on
			if not on then return end
			local set, restore = memory()
			while active() do
				for _, x in ipairs(win.gui:GetDescendants()) do
					if x:IsA("TextLabel") and (string.find(x.Text, LP.DisplayName, 1, true) or string.find(x.Text, LP.Name, 1, true)) then
						set(x, "Text", string.find(x.Text, "Hi, ", 1, true) and "Hi" or "Hidden")
					elseif x:IsA("ImageLabel") and string.find(x.Image, "AvatarHeadShot", 1, true) then
						set(x, "Image", "")
					end
				end
				local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
				if hum and hum.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then set(hum, "DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None) end
				task.wait(1)
			end
			restore()
		end })

		if win:_tab("Discord") then return tab end -- this script has its own Discord messages

		------------------------------------ progress in the player's own Discord channel
		local rep = tab:CreateSection({ Name = "Discord report", Icon = "bell", Side = "Right" })
		local ask = request or http_request or (syn and syn.request) or (http and http.request)
		local since, hook, minutes = os.time(), "", 30
		local function send()
			if not ask then return false, "Your executor cannot send reports" end
			local link = string.match(hook, "^https://[%w%.]*discord%.com/api/webhooks/%d+/[%w%-_]+") or string.match(hook, "^https://discordapp%.com/api/webhooks/%d+/[%w%-_]+")
			if not link then return false, "Paste a webhook link from your Discord channel first" end
			local fields = { { name = "Time in game", value = math.floor((os.time() - since) / 60) .. " min", inline = true } }
			local stats = LP:FindFirstChild("leaderstats")
			for _, x in ipairs(stats and stats:GetChildren() or {}) do
				if x:IsA("ValueBase") and #fields < 12 then fields[#fields + 1] = { name = string.sub(x.Name, 1, 80), value = string.sub(tostring(x.Value), 1, 200) .. " ", inline = true } end
			end
			local on = {}
			for _, x in ipairs(win.toggles) do if x:Get() then on[#on + 1] = tostring(x._name) end end
			fields[#fields + 1] = { name = "Running", value = #on > 0 and string.sub(table.concat(on, ", "), 1, 900) or "Nothing" }
			local ok, r = pcall(ask, { Url = link, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = Http:JSONEncode({
				username = "NEXUSHUB Premium", allowed_mentions = { parse = {} },
				embeds = { { title = win.title or "NEXUSHUB Premium", description = hidden and "Session report" or ("Session report for " .. LP.Name), color = 14855222, fields = fields } },
			}) })
			local code = ok and type(r) == "table" and tonumber(r.StatusCode) or 0
			if code >= 200 and code < 300 then return true end
			return false, code == 404 and "This webhook was deleted" or "Discord did not take the report"
		end
		rep:CreateInput({ Name = "Webhook link", Placeholder = "https://discord.com/api/...", Flag = "NXP_Hook", Callback = function(v) hook = string.gsub(tostring(v), "%s", "") end })
		rep:CreateSlider({ Name = "Every", Icon = "gauge", Min = 5, Max = 120, Step = 5, Default = 30, Suffix = " min", Flag = "NXP_Every", Callback = function(v) minutes = v end })
		rep:CreateToggle({ Name = "Send reports", Desc = "Your stats and what is running", Icon = "bell", Flag = "NXP_Report", Callback = function(on, active)
			local last = os.time()
			while active() do
				if os.time() - last >= minutes * 60 then
					last = os.time()
					send()
				end
				task.wait(2)
			end
		end })
		rep:CreateButton({ Name = "Send one now", Desc = "To check that it works", Icon = "arrow-up", Callback = function()
			local ok, why = send()
			UI:Notify({ Title = ok and "Report sent" or "Not sent", Content = ok and "Look at your Discord channel." or why, Duration = 4 })
		end })
		return tab
	end

	------------------------------------------------ every hub window
	local create = UI.CreateWindow
	function UI:CreateWindow(o)
		if o.DefaultTabs == false then return create(self, o) end
		local win = create(self, o)
		-- after the script's own tabs, but before the saved options are read
		local load_, made = win.LoadConfig, false
		local function add()
			if made or win.dead then return end
			made = true
			premiumTab(win)
		end
		win.LoadConfig = function(self, name)
			add()
			return load_(self, name)
		end
		task.delay(6, add)
		return win
	end
end
