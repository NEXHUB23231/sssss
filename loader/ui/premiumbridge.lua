
-- ---------------------------------------------------------------------------
-- The loader talks to this menu the same way as to the free one.
UI.IsPremium = true
for _, name in ipairs({ "Dark", "Midnight", "Light" }) do UI.Themes[name] = UI.Themes[name] or {} end -- names scripts look up

function UI:CreateLoader(o)
	local w
	local closed, onClose = false, o.OnClose
	w = self:CreateKey({
		Game = o.Game, Version = o.GameVersion, KeyFile = o.KeyFile, Discord = o.Discord, BuyText = "Get Premium", Perks = { "No ads", "No checkpoints" },
		OnBuy = o.OnGetKey, OnTrial = o.OnTrial, OnCheckKey = o.OnCheckKey, OnLoad = o.OnLoad,
		OnClose = function()
			closed = true
			if onClose then onClose() end
		end,
	})
	if o.Status and not closed then w:SetStatus(o.Status, "bad") end
	return w
end

-- lib: the free update or premiere file; it keeps its checks for new versions, only the window is replaced
function UI:DressUpdate(lib)
	lib.UI = { Notify = function(_, n)
		n.Content = tostring(n.Content):gsub("round logo on the right", "button on the right edge")
		UI:Notify(n)
	end }
	function lib:Show(o)
		local c = {}
		for k, v in pairs(o) do c[k] = v end
		if self.window then self.window:Close(true) end
		if c.Kind == "news" then
			c.Title, c.From = c.Title or "What is new", nil
		elseif c.Kind == "updating" then
			c.Title, c.Line = c.Title or "Script is being updated", "It will be back soon."
			c.Changes, c.From = { c.Message or "We are fixing the script after a game update." }, nil
		end
		local w = UI:ShowUpdate(c)
		self.window = w
		w.Window = { Toggle = function(_, on) if not on and w.later then w.later() end end }
		return w
	end
	return lib
end
function UI:DressPremiere(lib)
	lib.UI = self
	function lib:Show(o)
		if self.window then self.window:Close(true) end
		self.window = UI:ShowPremiere(o)
		return self.window
	end
	return lib
end
