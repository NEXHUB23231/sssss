---------------------------------------------------------------- what players see: news, polls, giveaways, prizes, blocks
local function copyText(s) return (pcall(function() setclipboard(tostring(s)) end)) end
local function sideTitle(w, big, small)
	emblem(w.root, 44, UDim2.fromOffset(46, 42)).ZIndex = 3
	local name = clear("TextLabel", { ZIndex = 3, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 28, 1, -48), Size = UDim2.fromOffset(w.left - 50, 90), Text = tostring(big), Font = HEAVY, TextSize = w.small and 27 or 34, TextColor3 = WHITE, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Bottom }, w.root)
	text(w.root, small, BOLD, 16, w.Accent, UDim2.new(0, 29, 1, -44), UDim2.fromOffset(w.left - 50, 20)).ZIndex = 3
	return name
end
local function wrapped(parent, str, font, size, color, pos, area)
	local t = text(parent, str, font, size, color, pos, area)
	t.TextWrapped, t.TextTruncate, t.TextYAlignment = true, Enum.TextTruncate.None, Enum.TextYAlignment.Top
	return t
end

-- a bar that drops from the top of the screen; several wait for each other
function UI:ShowAnnouncement(o)
	raise()
	self.news = self.news or {}
	if self.banner then table.insert(self.news, o) return end
	local vp = ENV.NexusHubPreview or (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local hub = ENV.NexusHubWindow
	local tone = ({ Warning = rgb(255, 170, 70), Event = rgb(176, 148, 255) })[o.Style or ""] or (type(hub) == "table" and hub.Accent) or ACCENTS.Gold
	local W = math.min(560, vp.X - 40)
	local H = 58 + math.ceil(TextService:GetTextSize(tostring(o.Text or ""), 16, REG, Vector2.new(W - 138, 1000)).Y)
	local g = screen("NexusPremiumNews", 10005)
	self.banner = g
	local f = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.Card, Position = UDim2.new(0.5, 0, 0, -H - 20), Size = UDim2.fromOffset(W, H) }, g)
	corner(f, 18)
	new("UIStroke", { Color = tone, Thickness = 1.5 }, f)
	aurora(f, 18, 0, UDim2.new(), UDim2.fromScale(1, 1), 0.22, 0)(tone)
	local tile = new("Frame", { BackgroundColor3 = tone, Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(46, 46) }, f)
	corner(tile, 14)
	icon(tile, iconId(o.Style == "Warning" and "shield" or (o.Style == "Event" and "star" or "bell")), 23, INK, UDim2.fromScale(0.5, 0.5))
	text(f, o.Title or "News", HEAVY, 19, C.Text, UDim2.fromOffset(78, 15), UDim2.new(1, -130, 0, 24))
	wrapped(f, o.Text or "", REG, 16, C.Soft, UDim2.fromOffset(78, 41), UDim2.new(1, -138, 1, -50))
	local x = clear("TextButton", { Name = "CloseNews", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(34, 34), Text = "×", Font = MED, TextSize = 23, TextColor3 = C.SubText }, f)
	tw(f, 0.55, { Position = UDim2.new(0.5, 0, 0, 18) }, BACK)
	if fxOn then
		tile.Rotation = -40
		tw(tile, 0.7, { Rotation = 0 }, BACK)
	end
	local gone
	local function close()
		if gone then return end
		gone = true
		raise()
		tw(f, 0.28, { Position = UDim2.new(0.5, 0, 0, -H - 20) })
		task.wait(0.3)
		g:Destroy()
		self.banner = nil
		local nextOne = table.remove(self.news, 1)
		if nextOne then self:ShowAnnouncement(nextOne) end
	end
	x.Activated:Connect(close)
	local life = tonumber(o.Duration) or 12
	if life > 0 then
		local line = new("Frame", { AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = tone, Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3) }, f)
		TweenService:Create(line, TweenInfo.new(life, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 3) }):Play()
		task.delay(life, close)
	end
	return close
end

-- OnVote(number of the answer) returns true and the votes so far, { 12, 5, 3 }
function UI:ShowPoll(o)
	local w = shell("NexusPremiumPollWindow", o)
	local s, rows, voted = w.small, {}, false
	sideTitle(w, "Your vote counts", "Poll")
	local y0 = s and 18 or 40
	wrapped(w.body, o.Question or "", HEAVY, s and 20 or 24, C.Text, UDim2.fromOffset(0, y0), UDim2.new(1, -34, 0, 60))
	local note = text(w.body, "Pick one answer.", MED, 15, C.Soft, UDim2.new(0, 0, 1, -38), UDim2.new(1, 0, 0, 20))
	w.say = function(str, color) raise() note.Text, note.TextColor3 = tostring(str), color or C.Soft end
	local RH = s and 38 or 48
	local function results(votes, mine)
		local sum = 0
		for i in ipairs(rows) do sum = sum + (tonumber(votes[i]) or 0) end
		for i, r in ipairs(rows) do
			local a = sum > 0 and (tonumber(votes[i]) or 0) / sum or 0
			tw(r.fill, 0.8, { Size = UDim2.fromScale(a, 1) })
			r.fill.BackgroundTransparency = i == mine and 0.35 or 0.75
			r.pct.Text = math.floor(a * 100 + 0.5) .. "%"
		end
		w.say(sum == 1 and "Thanks. 1 vote so far." or "Thanks. " .. commas(sum) .. " votes so far.", w.Accent)
	end
	for i, answer in ipairs(o.Options or {}) do
		if i > 5 then break end
		local b = clear("CanvasGroup", { BackgroundColor3 = C.Card, Position = UDim2.fromOffset(30, y0 + 72 + (i - 1) * (RH + 8)), Size = UDim2.new(1, 0, 0, RH) }, w.body)
		b.BackgroundTransparency = 0
		corner(b, 12)
		local st = new("UIStroke", { Color = C.Well }, b)
		local fill = new("Frame", { BackgroundColor3 = w.Accent, BackgroundTransparency = 0.75, Size = UDim2.fromScale(0, 1) }, b)
		text(b, answer, BOLD, 16, C.Text, UDim2.fromOffset(16, 0), UDim2.new(1, -84, 1, 0))
		local pct = text(b, "", BOLD, 16, C.Text, UDim2.new(1, -66, 0, 0), UDim2.new(0, 50, 1, 0), RIGHT)
		local hit = clear("TextButton", { Name = "Answer " .. i, ZIndex = 3, AutoButtonColor = false, Text = "", Size = UDim2.fromScale(1, 1) }, b)
		rows[i] = { fill = fill, pct = pct }
		hit.MouseEnter:Connect(function() if not voted then tw(st, 0.15, { Color = w.Accent }) tw(b, 0.15, { BackgroundColor3 = C.Active }) end end)
		hit.MouseLeave:Connect(function() if not voted then tw(st, 0.2, { Color = C.Well }) tw(b, 0.2, { BackgroundColor3 = C.Card }) end end)
		hit.Activated:Connect(function()
			if voted then return end
			voted = true
			st.Color = w.Accent
			w.say("Sending...")
			local ok, good, votes = pcall(o.OnVote or error, i, w)
			raise()
			if w.dead then return end
			if ok and good then return results(type(votes) == "table" and votes or { [i] = 1 }, i) end
			voted = false
			st.Color = C.Well
			w.say(ok and type(votes) == "string" and votes or "Could not send your vote. Try again.", BAD)
		end)
		TweenService:Create(b, TweenInfo.new(fxOn and 0.45 or 0, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false, fxOn and 0.15 + i * 0.07 or 0), { Position = UDim2.fromOffset(0, y0 + 72 + (i - 1) * (RH + 8)) }):Play()
	end
	return w
end

-- OnJoin() returns true and the number of players in the giveaway
function UI:ShowGiveaway(o)
	local w = shell("NexusPremiumGiveawayWindow", o)
	local s = w.small
	sideTitle(w, o.Prize or "Prize", (tonumber(o.Winners) or 1) == 1 and "1 winner" or tostring(o.Winners) .. " winners")
	local y0 = s and 24 or 52
	text(w.body, "Giveaway", HEAVY, s and 25 or 30, C.Text, UDim2.fromOffset(0, y0), UDim2.new(1, -34, 0, 34))
	text(w.body, "Time left to join", MED, 15, C.Soft, UDim2.fromOffset(0, y0 + 36), UDim2.new(1, 0, 0, 20))
	local clock = text(w.body, "", HEAVY, s and 46 or 60, w.Accent, UDim2.fromOffset(-2, y0 + 62), UDim2.new(1, 0, 0, 66))
	local count = text(w.body, "", MED, 16, C.Soft, UDim2.fromOffset(0, y0 + 134), UDim2.new(1, 0, 0, 20))
	local note = text(w.body, "Winners get the key right here.", MED, 15, C.Soft, UDim2.new(0, 0, 1, -38), UDim2.new(1, 0, 0, 20))
	w.say = function(str, color) raise() note.Text, note.TextColor3 = tostring(str), color or C.Soft end
	local function players(n) count.Text = n and (n == 1 and "1 player joined" or commas(n) .. " players joined") or "" end
	players(tonumber(o.Joined))
	local joined, over
	local function mark(b)
		joined = true
		b:Say("You are in")
		w.say("Good luck. You can close this window.", w.Accent)
	end
	local go = w:Button("Join", true, UDim2.new(0, 0, 1, -94), UDim2.new(1, 0, 0, 48), function(b)
		if joined or over then return end
		w.busy = true
		b:Say("Joining...")
		local ok, good, n = pcall(o.OnJoin or error, w)
		raise()
		w.busy = false
		if w.dead then return end
		if not (ok and good) then
			b:Say("Join")
			return w.say(ok and type(n) == "string" and n or "Could not join. Try again.", BAD)
		end
		players(tonumber(n))
		mark(b)
		burst(w.body, UDim2.new(0.5, 0, 1, -80), w.Accent)
	end)
	if o.AlreadyIn then mark(go) end
	task.spawn(function()
		while not w.dead do
			raise()
			local left = math.max(0, math.ceil((tonumber(o.EndsAt) or 0) - UI:Now()))
			clock.Text = string.format("%02d:%02d:%02d", math.floor(left / 3600), math.floor(left / 60) % 60, left % 60)
			if left == 0 then
				over = true
				go:Say("Ended")
				w.say("Picking the winners now.")
				return
			end
			task.wait(1)
		end
	end)
	return w
end

-- a key given to the player: giveaway prize or a gift
function UI:ShowPrize(o)
	local w = shell("NexusPremiumPrizeWindow", o)
	local s = w.small
	local cw = math.min(330, w.left - 40)
	local home = UDim2.new(0, math.floor(w.left / 2) + 4, 0.5, 0)
	local card, metal, shine = metalCard(w.root, w, UDim2.fromOffset(cw, math.floor(cw * 0.6)), home)
	card.ZIndex = 3
	local e = emblem(card, 40, UDim2.fromOffset(36, 32))
	if e:IsA("ImageLabel") then e.ImageColor3 = rgb(82, 62, 24) else e.TextColor3 = INK end
	text(card, "NEXUSHUB", HEAVY, 18, INK, UDim2.fromOffset(62, 21), UDim2.new(1, -80, 0, 22))
	text(card, o.Key or "", BOLD, s and 15 or 17, INK, UDim2.new(0, 20, 0.5, -10), UDim2.new(1, -36, 0, 26))
	text(card, LP.DisplayName, BOLD, 15, INK, UDim2.new(0, 20, 1, -38), UDim2.new(0.5, 0, 0, 20))
	text(card, o.Plan or "", BOLD, 14, INK, UDim2.new(0.5, 0, 1, -38), UDim2.new(0.5, -20, 0, 20), RIGHT)
	w.move = function(x, y)
		tw(card, 0.6, { Position = home + UDim2.fromOffset(x * 16, y * 12) })
		tw(metal, 0.6, { Offset = Vector2.new(x * 0.5, 0), Rotation = 32 + y * 26 })
	end
	card.Size = UDim2.fromOffset(0, math.floor(cw * 0.6))
	tw(card, 0.6, { Size = UDim2.fromOffset(cw, math.floor(cw * 0.6)) }, BACK)
	local y0 = s and 40 or 84
	text(w.body, o.Title or "You got a key", HEAVY, s and 27 or 34, C.Text, UDim2.fromOffset(0, y0), UDim2.new(1, -10, 0, 40))
	wrapped(w.body, o.Text or "Copy it and paste it in the loader.", MED, 16, C.Soft, UDim2.fromOffset(0, y0 + 46), UDim2.new(1, 0, 0, 66))
	local note = text(w.body, "", MED, 15, C.Soft, UDim2.new(0, 0, 1, -38), UDim2.new(1, 0, 0, 20))
	w.say = function(str, color) raise() note.Text, note.TextColor3 = tostring(str), color or C.Soft end
	w:Button("Copy key", true, UDim2.new(0, 0, 1, -94), UDim2.new(1, 0, 0, 48), function()
		w.say(copyText(o.Key) and "Copied." or tostring(o.Key), w.Accent)
	end)
	task.delay(0.35, function() if not w.dead then burst(w.root, home, w.Accent) shine(0.8) end end)
	return w
end

-- Kind: "kick", "ban" or "closed". Turns the running hub off and explains why.
function UI:ShowBlocked(o)
	local hub = ENV.NexusHubWindow
	if type(hub) == "table" and not hub.admin then pcall(function() hub:Destroy() end) end
	local kind = o.Kind or "ban"
	local w = shell("NexusPremiumBlockedWindow", { Picture = o.Picture, Required = true, Accent = "Ruby" })
	local s = w.small
	sideTitle(w, kind == "closed" and "Back soon" or "NEXUSHUB", kind == "closed" and "The loader is closed" or "Access")
	local y0 = s and 30 or 62
	local tile = new("Frame", { BackgroundColor3 = C.Card:Lerp(BAD, 0.2), Position = UDim2.fromOffset(0, y0), Size = UDim2.fromOffset(54, 54) }, w.body)
	corner(tile, 16)
	icon(tile, iconId(kind == "closed" and "wrench" or "lock"), 26, BAD, UDim2.fromScale(0.5, 0.5))
	text(w.body, o.Title or (kind == "kick" and "You were removed" or (kind == "closed" and "The loader is closed" or "You are blocked")), HEAVY, s and 23 or 27, C.Text, UDim2.fromOffset(0, y0 + 66), UDim2.new(1, 0, 0, 34))
	local till = tonumber(o.Until)
	local when = kind == "ban" and (till and "Until " .. os.date("%d.%m.%Y, %H:%M", till) or "No end date") or (kind == "kick" and "You can start the loader again." or "Try again later.")
	text(w.body, when, BOLD, 15, w.Accent, UDim2.fromOffset(0, y0 + 101), UDim2.new(1, 0, 0, 20))
	wrapped(w.body, o.Reason and o.Reason ~= "" and tostring(o.Reason) or "No reason was given.", MED, 16, C.Soft, UDim2.fromOffset(0, y0 + 130), UDim2.new(1, 0, 0, 80))
	local note = text(w.body, "", MED, 15, C.Soft, UDim2.new(0, 0, 1, -38), UDim2.new(1, 0, 0, 20))
	w.say = function(str, color) raise() note.Text, note.TextColor3 = tostring(str), color or C.Soft end
	w:Button("Discord", true, UDim2.new(0, 0, 1, -94), UDim2.new(0.6, -5, 0, 46), function()
		local link = "https://" .. (tostring(o.Discord or "dc.gg/nexsushub"):gsub("^https?://", ""))
		w.say(copyText(link) and "Discord link copied." or link)
	end)
	w:Button("Close", false, UDim2.new(0.6, 5, 1, -94), UDim2.new(0.4, -5, 0, 46), function() w:Close() end)
	return w
end

-- One event from the server. Windows wait until the previous one is closed; blocks come at once.
local SLOTS = { "NexusPremiumPollWindow", "NexusPremiumGiveawayWindow", "NexusPremiumPrizeWindow", "NexusPremiumBlockedWindow", "NexusPremiumUpdateWindow", "NexusPremiumPremiereWindow", "NexusPremiumKeyWindow", "NexusHubLoaderUI" }
function UI:HandleEvent(e, on)
	on = on or {}
	local k = e.type
	if k == "announcement" then return self:ShowAnnouncement({ Title = e.title, Text = e.text, Style = e.style, Duration = e.duration }) end
	if k == "kick" or k == "ban" or k == "closed" then
		self:ShowBlocked({ Kind = k, Reason = e.reason, Until = e["until"], Discord = on.Discord })
		if e.fromGame then pcall(function() LP:Kick("NEXUSHUB: " .. tostring(e.reason or "")) end) end
		return
	end
	self.waiting = self.waiting or {}
	table.insert(self.waiting, function()
		if k == "poll" then
			self:ShowPoll({ Question = e.question, Options = e.options, OnVote = function(i) return on.OnVote(e.id, i) end })
		elseif k == "giveaway" then
			self:ShowGiveaway({ Prize = e.prize, Winners = e.winners, EndsAt = e.endsAt, Joined = e.joined, OnJoin = function() return on.OnJoin(e.id) end })
		elseif k == "key" then
			self:ShowPrize({ Title = e.title, Text = e.text, Key = e.key, Plan = e.plan })
		end
	end)
	if self.queueOn then return end
	self.queueOn = true
	task.spawn(function()
		while #self.waiting > 0 do
			local free = true
			for _, s in ipairs(SLOTS) do if ENV[s] then free = false end end
			if free then
				raise()
				pcall(table.remove(self.waiting, 1))
			end
			task.wait(0.5)
		end
		self.queueOn = false
	end)
end

-- Put this in the loader. Fetch() asks your server and returns a list of events for this player.
--   local stop = UI:Listen({ Every = 15, Fetch = function() return {...} end, OnVote = function(id, answer) end, OnJoin = function(id) end })
function UI:Listen(o)
	local file, seen, order, on = "NexusHub/seen.json", {}, {}, true
	pcall(function()
		if isfile(file) then for _, id in ipairs(HttpService:JSONDecode(readfile(file))) do seen[id] = true order[#order + 1] = id end end
	end)
	local blocked
	task.spawn(function()
		while on do
			local ok, list = pcall(o.Fetch)
			raise()
			if on and ok and type(list) == "table" then
				local fresh = false
				for _, e in ipairs(list) do
					local id = tostring(e.id)
					if e.type == "ban" or e.type == "closed" then
						-- a block stays as long as the server sends it
						if blocked ~= id then blocked = id self:HandleEvent(e, o) end
					elseif not seen[id] then
						seen[id], fresh = true, true
						order[#order + 1] = id
						self:HandleEvent(e, o)
					end
				end
				if fresh then
					while #order > 200 do table.remove(order, 1) end
					pcall(function() if not isfolder("NexusHub") then makefolder("NexusHub") end writefile(file, HttpService:JSONEncode(order)) end)
				end
			end
			task.wait(math.max(5, tonumber(o.Every) or 15))
		end
	end)
	return function() on = false end
end
