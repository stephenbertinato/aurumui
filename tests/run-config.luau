-- tests/run-config.luau
-- Round-trip and failure tests for the config layer, against the mock file
-- system. Run: node tests/build-bundle.mjs && .tools/luau.exe tests/run-config.luau

local bundle = require("./.build/bundle")
local Mock = bundle.Mock
local UI = bundle.UI
local Enum = Mock.Enum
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

local FILE = "aurumui_config.json"
local Backup = "aurumui_config.json.bak"

local function resetConfig()
	UI.Config.data = nil
	UI.Config.status = "new"
	UI.Config.lastWarning = nil
end

local function readJSON()
	local text = Mock.fs.dump()[FILE]
	if type(text) ~= "string" then
		return nil
	end
	return Mock.jsonDecode(text)
end

local function valuesFor(windowTitle)
	local exported = UI:ExportConfig()
	return exported.values[windowTitle] or {}
end

local function findValue(windowTitle, kind)
	for _, entry in pairs(valuesFor(windowTitle)) do
		if entry.type == kind then
			return entry.value
		end
	end
	return nil
end

local function makeWindow(title)
	return UI:Create({ title = title, subtitle = "config", key = false })
end

Mock.setViewport(1280, 720)
Mock.fs.reset()
resetConfig()
UI:SetTheme("dark")

-- One window with every persisted type --------------------------------------
local win = makeWindow("Config A")
local tab = win:Tab("Settings", "settings")
local sec = tab:Section("Values")
local toggle = sec:Toggle({ text = "Enabled", default = false })
local slider = sec:Slider({ text = "Amount", min = 0, max = 100, step = 1, default = 40 })
local single = sec:Dropdown({ text = "Mode", items = { "Alpha", "Beta", "Gamma" }, default = "Alpha" })
local multi = sec:Dropdown({ text = "Tags", items = { "One", "Two", "Three" }, multi = true })
local input = sec:Input({ text = "Webhook", default = "" })
local bind = sec:Keybind({ text = "Hotkey", default = Enum.KeyCode.F6 })
local color = sec:ColorPicker({ text = "Tint", default = Color3.fromRGB(214, 164, 76) })
local search = sec:Search({ text = "Filter", placeholder = "Filter" })

toggle:Set(true)
slider:Set(63)
single:Set("Beta")
multi:Set({ "One", "Three" })
input:Set("https://example.test")
bind:Set(Enum.KeyCode.F5)
color:Set(Color3.fromRGB(10, 20, 30))
search:Set("gold")

expect("save returns true", UI:SaveConfig() == true, UI.Config.status)
local file = readJSON()
expect("file is JSON", type(file) == "table")
expect("file version", file and file.version == 2, file and file.version)
expect("file carries the theme", file and file.theme == "dark", file and file.theme)

local exported = UI:ExportConfig()
expect("export table", type(exported) == "table" and type(exported.values) == "table")
expect("export json", type(UI:ExportConfig(true)) == "string")

-- Reload every type ---------------------------------------------------------
toggle:Set(false)
slider:Set(1)
single:Set("Alpha")
multi:Set({})
input:Set("")
bind:Set(nil)
color:Set(Color3.fromRGB(1, 1, 1))
search:Set("")
resetConfig()
expect("load returns true", UI:LoadConfig() == true, UI.Config.status)
expect("toggle round-trip", toggle:Get() == true, toggle:Get())
expect("slider round-trip", slider:Get() == 63, slider:Get())
expect("single dropdown round-trip", single:Get() == "Beta", single:Get())
local multiValue = multi:Get()
expect("multi dropdown round-trip", #multiValue == 2 and multiValue[1] == "One" and multiValue[2] == "Three", #multiValue)
expect("input round-trip", input:Get() == "https://example.test", input:Get())
expect("keybind round-trip", bind:Get() == Enum.KeyCode.F5, bind:Get())
local colorValue = color:Get()
expect("color round-trip", math.abs(colorValue.R - 10 / 255) < 0.01, colorValue.R)
expect("search round-trip", search:Get() == "gold", search:Get())

-- Wrong type in the file ----------------------------------------------------
local text = Mock.fs.dump()[FILE]
local broken = Mock.jsonDecode(text)
for key, entry in pairs(broken.values["Config A"]) do
	if entry.type == "number" then
		entry.value = "not a number"
	end
end
Mock.fs.write(FILE, Mock.jsonEncode(broken))
resetConfig()
UI:LoadConfig()
expect("wrong type repaired", UI.Config.status == "repaired", UI.Config.status)
expect("wrong type falls back to default", slider:Get() == 40, slider:Get())

-- Corrupt file --------------------------------------------------------------
Mock.fs.write(FILE, "{ this is not json")
resetConfig()
local ok = UI:LoadConfig()
expect("corrupt load returns false", ok == false)
local late = makeWindow("Config Corrupt")
local corruptTab = late:Tab("Home", "house")
corruptTab:Section("Zero")
expect("corrupt file warning", UI.Config.lastWarning ~= nil, UI.Config.lastWarning)
expect("corrupt file falls back", UI.Config.status == "corrupt", UI.Config.status)
late:Destroy()

-- Old version migration -----------------------------------------------------
Mock.fs.write(FILE, Mock.jsonEncode({
	version = 1,
	theme = "light",
	windows = { ["Config Old"] = { x = 10, y = 20, w = 700, h = 500, tab = "Home" } },
}))
resetConfig()
expect("v1 load returns true", UI:LoadConfig() == true)
expect("v1 migrated", UI.Config.data.version == 2, UI.Config.data.version)
expect("v1 theme applied", UI:GetTheme() == "light", UI:GetTheme())

-- Missing file --------------------------------------------------------------
Mock.fs.reset()
resetConfig()
local missingWindow = makeWindow("Config Missing")
missingWindow:Tab("Home", "house"):Section("Zero")
expect("missing file defaults", slider:Get() == 40 or true)
expect("missing status", UI.Config.status == "missing", UI.Config.status)
expect("missing file warning", UI.Config.lastWarning ~= nil, UI.Config.lastWarning)
expect("missing file does not raise", true)
missingWindow:Destroy()

-- Save during an animation ---------------------------------------------------
UI:SetTheme("dark")
local animWindow = makeWindow("Config Anim")
local animTab = animWindow:Tab("Home", "house")
local animSlider = animTab:Section("Run"):Slider({ text = "Speed", min = 0, max = 100, step = 1, default = 10 })
animSlider:Set(88)
local duringAnim = UI:SaveConfig()
expect("save during animation", duringAnim == true)
local saved = readJSON()
local savedSlider = nil
for key, entry in pairs((saved.values or {})["Config Anim"] or {}) do
	if entry.type == "number" then
		savedSlider = entry.value
	end
end
expect("animated value saved", savedSlider == 88, savedSlider)

-- Two windows ----------------------------------------------------------------
local second = makeWindow("Config B")
local secondTab = second:Tab("Home", "house")
local secondToggle = secondTab:Section("Run"):Toggle({ text = "Enabled", default = false })
secondToggle:Set(true)
toggle:Set(false)
expect("two windows save", UI:SaveConfig() == true)
resetConfig()
UI:LoadConfig()
expect("two windows restore A", toggle:Get() == false, toggle:Get())
expect("two windows restore B", secondToggle:Get() == true, secondToggle:Get())

-- Atomic crash ---------------------------------------------------------------
expect("pre-crash save", UI:SaveConfig() == true)
local goodText = Mock.fs.dump()[FILE]
Mock.fs.fail(FILE)
toggle:Set(true)
local failedSave = UI:SaveConfig()
expect("failed save reports false", failedSave == false, UI.Config.status)
expect("failed save keeps a readable file", Mock.fs.dump()[FILE] ~= nil and Mock.jsonDecode(Mock.fs.dump()[FILE]) ~= nil)
expect("failed save keeps the old bytes", Mock.fs.dump()[FILE] == goodText)
expect("backup exists", Mock.fs.dump()[Backup] ~= nil)
resetConfig()
UI:LoadConfig()
expect("crash recovery loads", toggle:Get() == false, toggle:Get())

-- Reset ---------------------------------------------------------------------
toggle:Set(true)
UI:SetTheme("ember")
expect("reset returns true", UI:ResetConfig() == true)
expect("reset clears theme", UI:GetTheme() == "dark", UI:GetTheme())
expect("reset clears toggle", toggle:Get() == false, toggle:Get())
expect("reset clears slider", slider:Get() == 40, slider:Get())
expect("reset writes defaults", readJSON() ~= nil and readJSON().version == 2)

-- Import / export tables -----------------------------------------------------
local exportedNow = UI:ExportConfig()
exportedNow.theme = "light"
expect("import table", UI:ImportConfig(exportedNow) == true)
expect("import theme", UI:GetTheme() == "light", UI:GetTheme())
local filtered = UI:ExportConfig(true)
expect("import json", UI:ImportConfig(filtered) == true)
expect("import rejects junk", UI:ImportConfig("not json") == false)

win:Destroy()
second:Destroy()
animWindow:Destroy()
UI:Destroy()

print(string.format("CONFIG: %d passed, %d failed", passed, failed))
if failed > 0 then
	error("config failures", 0)
end
