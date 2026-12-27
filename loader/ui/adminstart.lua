
------------------------------------------------ the real server
-- Start it with: loadstring(game:HttpGet("https://nexsushub-scripts.vercel.app/ui/admin.lua?t=" .. os.time()))()
-- Admin keys are made on the website in Admin > Game panel. The server checks the key on every click.
do
	local API = "https://awzhjhdllxdpgjtwrwro.supabase.co/functions/v1/api/admin"
	local ask = request or http_request or (syn and syn.request) or (http and http.request)
	local adminKey = ""
	local function device()
		local id
		pcall(function() id = gethwid and gethwid() end)
		if not id or id == "" then pcall(function() id = game:GetService("RbxAnalyticsService"):GetClientId() end) end
		return tostring(id or "")
	end
	local function send(action, data)
		if not ask then error("Your executor cannot send requests.", 0) end
		local ok, r = pcall(ask, {
			Url = API, Method = "POST", Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode({ key = adminKey, device = device(), action = action, data = data }),
		})
		local good, answer = pcall(function() return HttpService:JSONDecode(r.Body) end)
		if not ok or not good or type(answer) ~= "table" then error("No connection to the server. Try again.", 0) end
		if not answer.ok then error(tostring(answer.error or "The server refused it."), 0) end
		return answer.answer
	end
	local name = "Admin"
	UI:CreateKey({
		Title = "Admin access", Placeholder = "Your admin key", Label = "ADMIN", Admin = true, Accent = "Crimson", NoLinks = true, SaveKey = false, Perks = {},
		EmptyText = "Type your admin key first.", Hint = "Admin keys are made on the website.",
		OnCheckKey = function(key)
			adminKey = (tostring(key):gsub("%s", ""))
			local ok, answer = pcall(send, "login")
			if not ok then return false, tostring(answer) end
			name = type(answer) == "table" and answer.name or name
			return true, "Welcome back"
		end,
		OnLoad = function()
			task.wait(0.2)
			-- Right Ctrl, because Right Shift opens the hub
			UI:CreateAdmin({ Send = send, Role = name, Every = 15, ToggleKey = Enum.KeyCode.RightControl })
		end,
	})
end
return UI
