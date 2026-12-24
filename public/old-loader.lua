--[[ ===========================================================================
	NEXUS SCRIPTS: message for people who still run the OLD loader (v8 on Junkie)
	Served at https://nexsushub-scripts.vercel.app/old-loader.lua
	It shows the new loader's code with a copy button, and can start it right away.
=========================================================================== ]]

local LINK   = "https://awzhjhdllxdpgjtwrwro.supabase.co/functions/v1/api/loader"
local LOADER = 'loadstring(game:HttpGet("' .. LINK .. '"))()'

local StarterGui = game:GetService("StarterGui")
local Players    = game:GetService("Players")

local function notify(text)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = "NEXUS SCRIPTS", Text = text, Duration = 6 })
	end)
end

local function copyLoader()
	return type(setclipboard) == "function" and (pcall(setclipboard, LOADER))
end

if not game:IsLoaded() then
	game.Loaded:Wait()
end
warn("[NEXUS SCRIPTS] This loader is old. Use the new one:\n" .. LOADER)

-- where the window goes: the executor's own container, else CoreGui, else PlayerGui
local parent
pcall(function()
	parent = gethui and gethui()
end)
if not parent then
	pcall(function()
		parent = game:GetService("CoreGui")
		local _ = parent:GetChildren()
	end)
end
parent = parent or Players.LocalPlayer:WaitForChild("PlayerGui")

local old = parent:FindFirstChild("NexusNewLoader")
if old then
	old:Destroy()
end

-- ---------------------------------------------------------------------------
local function make(class, props, children)
	local object = Instance.new(class)
	for name, value in pairs(props) do
		if name ~= "Parent" then
			object[name] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = object
	end
	object.Parent = props.Parent
	return object
end
local function corner(radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius) })
end
local function line(transparency)
	return make("UIStroke", {
		Color = Color3.new(1, 1, 1), Transparency = transparency,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local WHITE, MUTED = Color3.new(1, 1, 1), Color3.fromRGB(164, 174, 194)

local gui = make("ScreenGui", {
	Name = "NexusNewLoader", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local window = make("Frame", {
	Parent = gui, Size = UDim2.fromOffset(440, 264), Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(13, 18, 30), BorderSizePixel = 0, Active = true,
}, { corner(18), line(0.85) })
local scale = make("UIScale", { Parent = window })

local function text(props)
	props.Parent = window
	props.BackgroundTransparency = 1
	props.TextXAlignment = Enum.TextXAlignment.Left
	props.TextYAlignment = Enum.TextYAlignment.Top
	props.TextWrapped = true
	return make("TextLabel", props)
end
text({ Text = "There is a new loader", Font = Enum.Font.GothamBold, TextSize = 22, TextColor3 = WHITE,
	Position = UDim2.fromOffset(24, 22), Size = UDim2.new(1, -90, 0, 28) })
text({ Text = "This one is old and no longer works. Copy the new code and use it from now on. It is the same for every game.",
	Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = MUTED,
	Position = UDim2.fromOffset(24, 56), Size = UDim2.new(1, -48, 0, 38) })

make("TextBox", {
	Parent = window, Text = LOADER, TextEditable = false, ClearTextOnFocus = false, TextWrapped = true,
	Font = Enum.Font.Code, TextSize = 13, TextColor3 = WHITE,
	TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = Color3.fromRGB(5, 7, 13), BorderSizePixel = 0,
	Position = UDim2.fromOffset(24, 108), Size = UDim2.new(1, -48, 0, 66),
}, { corner(10), line(0.88), make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }) })

local function button(label, position, size, background, color)
	return make("TextButton", {
		Parent = window, Text = label, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = color,
		BackgroundColor3 = background, BorderSizePixel = 0, Position = position, Size = size,
	}, { corner(22) })
end
local half  = UDim2.new(0.5, -30, 0, 44)
local copy  = button("Copy new loader", UDim2.fromOffset(24, 196), half, WHITE, Color3.new(0, 0, 0))
local start = button("Start it now", UDim2.new(0.5, 6, 0, 196), half, Color3.fromRGB(0, 89, 255), WHITE)
local close = button("X", UDim2.new(1, -52, 0, 16), UDim2.fromOffset(36, 36), Color3.fromRGB(32, 39, 56), WHITE)

-- small screens
local camera = workspace.CurrentCamera
local function fit()
	local size = camera.ViewportSize
	scale.Scale = math.clamp(math.min(size.X / 480, size.Y / 300), 0.5, 1)
end
fit()
local resized = camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local function shut()
	resized:Disconnect()
	gui:Destroy()
end

copy.Activated:Connect(function()
	local ok = copyLoader()
	copy.Text = ok and "Copied" or "Select the code above"
	task.wait(1.6)
	if copy.Parent then
		copy.Text = "Copy new loader"
	end
end)
close.Activated:Connect(shut)
start.Activated:Connect(function()
	start.Text = "Starting..."
	local ok, source = pcall(function()
		return game:HttpGet(LINK)
	end)
	local run = ok and loadstring(source)
	if not run then
		start.Text = "Start it now"
		notify("Could not download the new loader. Try again.")
		return
	end
	shut()
	run()
end)

gui.Parent = parent
notify("This loader is old. Copy the new one from the window.")
