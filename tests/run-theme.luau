-- tests/run-theme.luau
-- Live theme switching, role resolution, per-component overrides, icon gate.
-- Run: node tests/build-bundle.mjs && .tools/luau.exe tests/run-theme.luau

local bundle = require("./.build/bundle")
local Mock = bundle.Mock
local UI = bundle.UI
local Theme = UI.Theme
local Color3 = Mock.Color3

local passed, failed = 0, 0
local function expect(name, condition, extra)
	if condition then
		passed = passed + 1
	else
		failed = failed + 1
		print(string.format("FAIL %s%s", name, extra ~= nil and (" - " .. tostring(extra)) or ""))
	end
end

local function near(a, b)
	return math.abs(a.R - b.R) < 0.005 and math.abs(a.G - b.G) < 0.005 and math.abs(a.B - b.B) < 0.005
end

local function findNamed(root, name)
	for _, child in ipairs(root:GetChildren()) do
		local found = child.Name == name and child or findNamed(child, name)
		if found then
			return found
		end
	end
	return nil
end

Mock.setViewport(1280, 720)
Mock.fs.reset()
Mock.fs.write("aurumui_config.json", Mock.jsonEncode({ version = 2, theme = "dark", windows = {}, values = {} }))
UI.Config.data = nil

local win = UI:Create({ title = "Theme test", key = false })
local tab = win:Tab("Home", "house")
local sec = tab:Section("Values")
local toggle = sec:Toggle({ text = "Enabled", default = true })
local slider = sec:Slider({ text = "Amount", default = 20 })
local input = sec:Input({ text = "Webhook" })
local dropdown = sec:Dropdown({ text = "Mode", items = { "One", "Two" } })

local root = findNamed(win._gui, "Window")
local card = findNamed(root, "Section_Values")
expect("window root found", root ~= nil)
expect("card found", card ~= nil)

-- Dark is the default, and components read roles, not hex.
expect("default theme is dark", UI:GetTheme() == "dark", UI:GetTheme())
expect("window uses the window role", near(root.BackgroundColor3, Theme.Color.window))
expect("card uses the card role", near(card.BackgroundColor3, Theme.Color.card))

-- Live switch: same instances, new role values, no rebuild.
local cardRef = card
expect("switch to light", UI:SetTheme("light") == true)
expect("theme name updates", UI:GetTheme() == "light", UI:GetTheme())
expect("same card instance", findNamed(root, "Section_Values") == cardRef)
expect("window repainted", near(root.BackgroundColor3, Theme.Color.window))
expect("card repainted", near(cardRef.BackgroundColor3, Theme.Color.card))
expect("light is not dark", not near(Theme.Color.window, Color3.fromRGB(14, 16, 19)))

expect("switch to ember", UI:SetTheme("ember") == true)
expect("ember repainted", near(cardRef.BackgroundColor3, Theme.Color.card))
expect("unknown theme rejected", UI:SetTheme("nope") == false)

-- A failed lookup must never crash or leave a nil colour.
local bogus = nil
local ok = pcall(function()
	bogus = Theme.colorsFor("nope")
end)
expect("colorsFor handles unknown", ok and bogus == nil)

-- Per-component override: wins over the theme, survives a swap, clears.
UI:SetTheme("dark")
toggle:SetColor("accent", Color3.fromRGB(1, 2, 3))
local track = findNamed(toggle._root, "Track")
expect("override applied", track ~= nil and near(track.BackgroundColor3, Color3.fromRGB(1, 2, 3)))
UI:SetTheme("light")
expect("override survives theme", near(track.BackgroundColor3, Color3.fromRGB(1, 2, 3)))
toggle:ClearColor("accent")
expect("override cleared", near(track.BackgroundColor3, Theme.Color.accent), tostring(track.BackgroundColor3))

-- Every role exists in every theme.
for _, themeName in ipairs(Theme.ThemeNames) do
	local colors = Theme.colorsFor(themeName)
	for _, role in ipairs(Theme.Roles) do
		expect("role " .. themeName .. " " .. role, colors[role] ~= nil)
	end
end

-- Every pair in every theme passes. The external tool repeats this.
for _, themeName in ipairs(Theme.ThemeNames) do
	local report = UI:ContrastAudit(themeName)
	for _, entry in ipairs(report or {}) do
		expect("contrast " .. themeName .. " " .. entry.name, entry.ratio >= 4.5, string.format("%.2f", entry.ratio))
	end
end

-- Icons resolve by Lucide name; a missing name is a visible placeholder.
local iconBox = sec:Label({ text = "Icons" })
expect("icon set is vendored", type(UI.Icon) == "table" or typeof(UI.Icon) ~= "nil")
expect("house exists", UI.Icon.has("house") == true)
expect("chevon name is canonical", UI.Icon.has("chevron-down") == true)
expect("old alias is gone", UI.Icon.has("chevronDown") == false)
expect("grip-vertical exists", UI.Icon.has("grip-vertical") == true)
expect("trash-2 exists", UI.Icon.has("trash-2") == true)

UI:SetTheme("dark")
win:Destroy()
UI:Destroy()

print(string.format("THEME: %d passed, %d failed", passed, failed))
if failed > 0 then
	error("theme failures", 0)
end
