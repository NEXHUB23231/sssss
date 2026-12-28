
---------------------------------------------------------------- announcements: a banner, a big window, or bars that stay on the screen
-- the last one: { Id, Title, Text, Style, Link, EndsAt }; SetPins(list) shows exactly these bars and removes the others
local STYLES = {
	Warning = { rgb(255, 170, 70), "shield" }, Event = { rgb(176, 148, 255), "star" }, Update = { rgb(92, 176, 255), "rocket" }, Gift = { rgb(94, 220, 150), "gift" },
}
local function look(style)
	local hub, x = ENV.__HUB__, STYLES[style or ""]
	if x then return x[1], iconId(x[2]) end
	return type(hub) == "table" and hub.Accent or ACCENTS.Gold, iconId("bell")
end
local function screenSize() return ENV.NexusHubPreview or (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720) end
local function hasLink(o) return type(o.Link) == "string" and o.Link ~= "" end
local function copyLink(o) return copyText((o.Link:find("^https?://") and "" or "https://") .. o.Link) and "Link copied" or o.Link end

-- drops from the top of the screen; several wait for each other
function UI:ShowAnnouncement(o)
	raise()
	self.news = self.news or {}
	if self.banner then table.insert(self.news, o) return end
	local vp, tone, pic = screenSize(), look(o.Style)
	local W = math.min(600, vp.X - 32)
	local TH = math.ceil(TextService:GetTextSize(tostring(o.Text or ""), 17, MED, Vector2.new(W - 136, 1000)).Y)
	local H = math.max(84, 60 + TH) + (hasLink(o) and 46 or 0)
	local top = self.pinGui and 58 or 18
	local g = screen("NexusPremiumNews", 10005)
	self.banner = g
	local f = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.Card, Position = UDim2.new(0.5, 0, 0, -H - 20), Size = UDim2.fromOffset(W, H) }, g)
	corner(f, 20)
	local st = new("UIStroke", { Color = tone, Thickness = 1.5 }, f)
	new("UIGradient", { Rotation = 20, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.55, 0.75), NumberSequenceKeypoint.new(1, 0.35) }) }, st)
	aurora(f, 20, 0, UDim2.new(), UDim2.fromScale(1, 1), 0.3, 0)(tone)
	local tile = new("Frame", { BackgroundColor3 = tone, Position = UDim2.fromOffset(17, 17), Size = UDim2.fromOffset(50, 50) }, f)
	corner(tile, 15)
	new("UIGradient", { Rotation = 60, Color = ColorSequence.new(WHITE, rgb(196, 196, 206)) }, tile)
	icon(tile, pic, 25, rgb(18, 18, 22), UDim2.fromScale(0.5, 0.5))
	text(f, o.Title or "News", HEAVY, 21, C.Text, UDim2.fromOffset(82, 15), UDim2.new(1, -134, 0, 26))
	wrapped(f, o.Text or "", MED, 17, C.Soft, UDim2.fromOffset(82, 43), UDim2.new(1, -136, 0, TH + 4))
	local x = clear("TextButton", { Name = "CloseNews", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(36, 36), Text = "×", Font = MED, TextSize = 24, TextColor3 = C.SubText }, f)
	if hasLink(o) then
		local b = new("TextButton", { Name = "CopyNewsLink", AutoButtonColor = false, Position = UDim2.new(0, 82, 1, -50), Size = UDim2.fromOffset(136, 34), BackgroundColor3 = tone, Text = "Copy link", Font = BOLD, TextSize = 15, TextColor3 = rgb(18, 18, 22) }, f)
		corner(b, 11)
		b.Activated:Connect(function() b.Text = copyLink(o) end)
	end
	tw(f, 0.55, { Position = UDim2.new(0.5, 0, 0, top) }, BACK)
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

-- the whole message in the middle of the screen
function UI:ShowMessage(o)
	local w = shell("NexusPremiumMessageWindow", {})
	local s, tone, pic = w.small, look(o.Style)
	sideTitle(w, "NEXUSHUB", o.Style == "Warning" and "Please read" or "News")
	local y0 = s and 18 or 40
	local tile = new("Frame", { BackgroundColor3 = tone, Position = UDim2.fromOffset(0, y0), Size = UDim2.fromOffset(50, 50) }, w.body)
	corner(tile, 15)
	icon(tile, pic, 25, rgb(18, 18, 22), UDim2.fromScale(0.5, 0.5))
	local head = wrapped(w.body, o.Title or "News", HEAVY, s and 21 or 25, C.Text, UDim2.fromOffset(0, y0 + 60), UDim2.new(1, 0, 0, 58))
	local hh = math.min(58, math.ceil(TextService:GetTextSize(head.Text, s and 21 or 25, HEAVY, Vector2.new(math.max(160, w.W - w.left - 60), 1000)).Y))
	local area = clear("ScrollingFrame", { Position = UDim2.fromOffset(0, y0 + 66 + hh), Size = UDim2.new(1, 0, 1, -(y0 + 66 + hh) - 90), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = tone, BorderSizePixel = 0 }, w.body)
	local t = wrapped(area, o.Text or "", MED, 16, C.Soft, UDim2.new(), UDim2.new(1, -10, 0, 0))
	t.AutomaticSize = Enum.AutomaticSize.Y
	w.say = function() end
	if hasLink(o) then
		w:Button("Copy link", true, UDim2.new(0, 0, 1, -72), UDim2.new(0.6, -5, 0, 46), function(b) b:Say(copyLink(o)) end)
		w:Button("Close", false, UDim2.new(0.6, 5, 1, -72), UDim2.new(0.4, -5, 0, 46), function() w:Close() end)
	else
		w:Button("OK", true, UDim2.new(0, 0, 1, -72), UDim2.new(1, 0, 0, 46), function() w:Close() end)
	end
	return w
end

local function clockText(s)
	if s >= 86400 then return string.format("%dd %02d:%02d:%02d", math.floor(s / 86400), math.floor(s / 3600) % 24, math.floor(s / 60) % 60, s % 60) end
	if s >= 3600 then return string.format("%d:%02d:%02d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60) end
	return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end
function UI:SetPins(list)
	raise()
	local sig = {}
	for _, p in ipairs(list or {}) do sig[#sig + 1] = tostring(p.Id) .. "|" .. tostring(p.Title) .. "|" .. tostring(p.Text) .. "|" .. tostring(p.Style) end
	sig = table.concat(sig, "\n")
	if sig == (self.pinSig or "") then return end
	self.pinSig = sig
	if self.pinGui then self.pinGui:Destroy() self.pinGui = nil end
	if #(list or {}) == 0 then return end
	local g = screen("NexusPremiumPins", 10004)
	self.pinGui = g
	local vp, H = screenSize(), 40
	local max = math.min(720, vp.X - (vp.X < 900 and 260 or 40))
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = C.Card, ClipsDescendants = true, Position = UDim2.new(0.5, 0, 0, -H - 10), Size = UDim2.fromOffset(H, H) }, g)
	corner(f, 13)
	local st = new("UIStroke", { Thickness = 1.5 }, f)
	local tile = new("Frame", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(28, 28), ZIndex = 3 }, f)
	corner(tile, 9)
	local pic = icon(tile, "", 16, rgb(18, 18, 22), UDim2.fromScale(0.5, 0.5))
	pic.ZIndex = 4
	local lane = clear("Frame", { ClipsDescendants = true, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -78, 1, 0) }, f)
	local head = text(lane, "", HEAVY, 16, C.Text, UDim2.new(), UDim2.fromOffset(10, H))
	local body = text(lane, "", MED, 16, C.Soft, UDim2.new(), UDim2.fromOffset(10, H))
	local clock = text(f, "", HEAVY, 16, C.Text, UDim2.new(1, -40, 0, 0), UDim2.fromOffset(10, H), RIGHT)
	clock.AnchorPoint = Vector2.new(1, 0)
	local hit = clear("TextButton", { Name = "OpenBar", AutoButtonColor = false, Text = "", ZIndex = 5, Size = UDim2.new(1, -36, 1, 0) }, f)
	local hide = clear("TextButton", { Name = "HideBar", AutoButtonColor = false, Text = "–", Font = BOLD, TextSize = 20, TextColor3 = C.SubText, ZIndex = 6, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(36, H) }, f)
	local function wide(s, font) return math.ceil(TextService:GetTextSize(s, 16, font, Vector2.new(5000, 40)).X) end
	local at, small, slide = 1, self.pinSmall == true, nil
	local function current() return list[at] end
	local function show()
		raise()
		local p = current()
		local tone, id = look(p.Style)
		local ends = tonumber(p.EndsAt)
		st.Color, tile.BackgroundColor3, pic.Image, clock.TextColor3 = tone, tone, id, tone
		if slide then slide:Cancel() slide = nil end
		lane.Visible, hide.Visible, clock.Visible = not small, not small, not small and ends ~= nil
		hit.Size = small and UDim2.fromScale(1, 1) or UDim2.new(1, -36, 1, 0)
		if small then tw(f, 0.3, { Size = UDim2.fromOffset(H, H) }) return end
		local str = tostring(p.Text or ""):gsub("%s+", " ")
		local a, b, c = wide(tostring(p.Title or ""), HEAVY), wide(str, MED), ends and 96 or 0
		local full = a + 12 + b
		local W = math.min(max, 42 + full + c + 44)
		local room = W - 42 - c - 40
		head.Text, body.Text = tostring(p.Title or ""), str
		head.Size, body.Size = UDim2.fromOffset(a + 4, H), UDim2.fromOffset(b + 6, H)
		head.Position, body.Position = UDim2.new(), UDim2.fromOffset(a + 12, 0)
		lane.Size, clock.Size = UDim2.fromOffset(room, H), UDim2.fromOffset(90, H)
		tw(f, 0.35, { Size = UDim2.fromOffset(W, H) })
		if full > room then
			-- too long for the bar: the text runs from right to left behind the title
			local over = full - room + 24
			local info = TweenInfo.new(math.max(3, over / 45), Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, true, 1.5)
			slide = TweenService:Create(body, info, { Position = UDim2.fromOffset(a + 12 - over, 0) })
			head.ZIndex, head.BackgroundTransparency, head.BackgroundColor3 = 2, 0, C.Card
			slide:Play()
		end
	end
	hide.Activated:Connect(function() small = true self.pinSmall = true show() end)
	hit.Activated:Connect(function()
		if small then small = false self.pinSmall = false show() return end
		self:ShowMessage(current())
	end)
	show()
	tw(f, 0.5, { Position = UDim2.new(0.5, 0, 0, 8) }, BACK)
	task.spawn(function()
		local n = 0
		while self.pinGui == g do
			raise()
			local ends = tonumber(current().EndsAt)
			if ends then
				local s = math.floor(ends - self:Now())
				clock.Text = s > 0 and clockText(s) or "Now"
			end
			task.wait(1)
			n = n + 1
			if n % 9 == 0 and #list > 1 and not small and self.pinGui == g then
				at = at % #list + 1
				tw(lane, 0, { Position = UDim2.fromOffset(42, H) })
				show()
				tw(lane, 0.35, { Position = UDim2.fromOffset(42, 0) })
			end
		end
	end)
end
