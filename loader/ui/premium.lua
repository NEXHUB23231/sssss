-- NEXUSHUB PREMIUM: what a Premium key adds to the menu. The server sends this file only with a working Premium key.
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

	------------------------------------------------ themes only Premium has
	local function theme(name, back, side, element, hover, well, line, sub, accent, second)
		UI.Themes[name] = {
			Background = back, Sidebar = side, Element = element, ElementHover = hover, Well = well, Line = line,
			Text = rgb(250, 248, 242), SubText = sub, Accent = accent, Switch = accent, Accent2 = second, Glass = 0.03,
		}
	end
	theme("Black Gold", rgb(10, 9, 7), rgb(16, 14, 10), rgb(24, 21, 15), rgb(36, 31, 21), rgb(48, 41, 27), rgb(58, 49, 31), rgb(178, 166, 138), rgb(226, 172, 54), rgb(255, 224, 150))
	theme("Diamond", rgb(7, 11, 15), rgb(11, 17, 23), rgb(16, 25, 33), rgb(24, 37, 48), rgb(33, 50, 64), rgb(39, 59, 75), rgb(148, 176, 194), rgb(120, 214, 255), rgb(226, 246, 255))
	theme("Blood Ruby", rgb(12, 6, 8), rgb(19, 9, 12), rgb(29, 14, 18), rgb(44, 20, 26), rgb(58, 27, 34), rgb(69, 32, 40), rgb(196, 150, 158), rgb(230, 32, 66), rgb(255, 142, 110))
	theme("Black Opal", rgb(8, 7, 13), rgb(13, 11, 21), rgb(20, 18, 32), rgb(31, 27, 49), rgb(42, 37, 65), rgb(50, 44, 77), rgb(166, 158, 196), rgb(150, 104, 255), rgb(70, 232, 208))
	if UI.ThemeNames then
		for i, name in ipairs({ "Black Gold", "Diamond", "Blood Ruby", "Black Opal" }) do table.insert(UI.ThemeNames, i, name) end
	end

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
		local tab = win:CreateTab({ Name = "Premium", Icon = "gem", Title = "NEXUSHUB Premium", Desc = "Thank you for the support." })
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
				embeds = { { title = win.titleLabel.Text, description = hidden and "Session report" or ("Session report for " .. LP.Name), color = 14855222, fields = fields } },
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
		if o.DefaultTabs == false then return create(self, o) end -- update and premiere windows follow the hub's theme
		local c = {}
		for k, v in pairs(o) do c[k] = v end
		if type(c.Theme) ~= "table" then c.Theme = "Black Gold" end
		if c.Theme == "Black Gold" and not UI.ThemeNames then c.Theme = UI.Themes["Black Gold"] end
		local win = create(self, c)
		pcall(function()
			local tag = Instance.new("TextLabel")
			tag.Name, tag.BorderSizePixel, tag.LayoutOrder = "PremiumTag", 0, 12
			tag.AutomaticSize, tag.Size = Enum.AutomaticSize.X, UDim2.fromOffset(0, 20)
			tag.Text, tag.Font, tag.TextSize = "PREMIUM", Enum.Font.BuilderSansBold, 13
			tag.TextColor3 = rgb(24, 18, 6)
			local p = Instance.new("UIPadding")
			p.PaddingLeft, p.PaddingRight, p.Parent = UDim.new(0, 8), UDim.new(0, 8), tag
			local r = Instance.new("UICorner")
			r.CornerRadius, r.Parent = UDim.new(0, 6), tag
			win:_bind(tag, "BackgroundColor3", "Accent2")
			tag.Parent = win.titleLabel.Parent
		end)
		premiumTab(win)
		-- a look saved with the free menu is replaced once, later choices stay
		local load_ = win.LoadConfig
		win.LoadConfig = function(self_, name)
			local a, b = load_(self_, name)
			pcall(function()
				local mark = win.folder .. "/premium.txt"
				if not isfile(mark) then
					if win.flags.NX_Theme then win.flags.NX_Theme:Set("Black Gold") end
					if not isfolder("NexusHub") then makefolder("NexusHub") end
					if not isfolder(win.folder) then makefolder(win.folder) end
					writefile(mark, "1")
				end
			end)
			return a, b
		end
		return win
	end
end
