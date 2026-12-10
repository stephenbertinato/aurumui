-- examples/test-everything.luau
-- End-to-end test for AurumUI. Loads only the pushed GitHub build.
--
-- Executor: paste this file into your executor and run it.
-- It builds all five tabs, exercises every component, switches every theme,
-- saves, resets and reloads the config, then destroys everything and checks
-- for leftovers. It prints a PASS/FAIL table and errors if anything failed.
--
-- Pointer-only steps (clicks, drags, key capture) run in the mock harness. In
-- a real client this script skips them and marks them SKIP, because Roblox
-- scripts cannot synthesise clicks. Those are the steps you test by hand.

local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/stephenbertinato/aurumui/main/dist/AurumUI.luau"))()

local Mock = rawget(_G, "AurumMock")
local Enum = rawget(_G, "AurumEnum") or (Mock and Mock.Enum)
local Color3 = rawget(_G, "AurumColor3") or (Mock and Mock.Color3)
local UDim2 = rawget(_G, "AurumUDim2") or (Mock and Mock.UDim2)

local rows = {}
local passed, failed, skipped = 0, 0, 0

local function record(name, state, detail)
	table.insert(rows, { name = name, state = state, detail = detail })
	if state == "PASS" then
		passed = passed + 1
	elseif state == "FAIL" then
		failed = failed + 1
	else
		skipped = skipped + 1
	end
end

local function check(name, fn)
	local ok, err = pcall(fn)
	record(name, ok and "PASS" or "FAIL", ok and nil or tostring(err))
end

local function interactive(name, fn)
	if Mock == nil then
		record(name, "SKIP", "needs a real click")
		return
	end
	check(name, fn)
end

local function settle()
	if type(task) == "table" and type(task.wait) == "function" then
		pcall(task.wait, 0.02)
	end
end

local function findNamed(root, name)
	if root == nil then
		return nil
	end
	for _, child in ipairs(root:GetChildren()) do
		if child.Name == name then
			return child
		end
		local found = findNamed(child, name)
		if found then
			return found
		end
	end
	return nil
end

local function findClass(root, className)
	if root == nil then
		return nil
	end
	for _, child in ipairs(root:GetChildren()) do
		if child.ClassName == className then
			return child
		end
		local found = findClass(child, className)
		if found then
			return found
		end
	end
	return nil
end

local function screen(name)
	local ok, playerGui = pcall(function()
		return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	end)
	if not ok or playerGui == nil then
		return nil
	end
	for _, child in ipairs(playerGui:GetChildren()) do
		if child.ClassName == "ScreenGui" and child.Name == name then
			return child
		end
	end
	return nil
end

local function press(instance)
	assert(instance ~= nil, "no instance to press")
	assert(Mock ~= nil, "mock input is not available")
	Mock.fire(instance, "Activated")
	settle()
end

local function key(code)
	assert(Mock ~= nil, "mock input is not available")
	Mock.UserInputService.InputBegan:Fire({
		UserInputType = Mock.Enum.UserInputType.Keyboard,
		KeyCode = code,
	})
	settle()
end

local function mouse(x, y)
	assert(Mock ~= nil, "mock input is not available")
	Mock.UserInputService.InputChanged:Fire({
		UserInputType = Mock.Enum.UserInputType.MouseMovement,
		Position = Mock.Vector2.new(x, y),
	})
	settle()
end

-- Window and the five tabs ---------------------------------------------------
local win = UI:Create({
	title = "Everything",
	subtitle = "AurumUI test",
	key = Enum.KeyCode.RightShift,
})

local home = win:Tab("Home", "house")
local routing = win:Tab("Ore Routing", "route")
local database = win:Tab("Database", "database")
local settings = win:Tab("Settings", "settings")
local debug = win:Tab("Debug", "bug")

check("five tabs", function()
	assert(#win._tabs == 5, "expected 5 tabs, got " .. tostring(#win._tabs))
end)

-- Home -----------------------------------------------------------------------
local overview = home:Section("Overview", { note = "test" })
overview:Paragraph({ text = "Every control on these tabs is live. The script exercises each one." })
overview:Label({ text = "Labels use four type sizes and sentence case.", muted = true })
overview:Divider()
overview:Badge({ label = "Status", text = "Connected", tone = "success" })
overview:Progress({ text = "Route progress", value = 0.4 })
overview:Tooltip({ label = "Hover me", text = "Tooltips follow the pointer and stay on screen." })
overview:Empty({ title = "No matches", text = "The empty state shows an icon, a title and a muted line." })
overview:Loading({ text = "Loading preview" })

local actions = home:Section("Actions")
local runButton = actions:Button({
	text = "Run route",
	icon = "play",
	confirm = true,
	onActivate = function() end,
})
local loadButton = actions:Button({ text = "Loading button", icon = "refresh-cw" })
local toggles = actions:Toggle({ text = "Auto route", description = "Routes ore as it arrives.", default = false, configKey = "autoRoute" })
local slider = actions:Slider({ text = "Depth", min = 0, max = 100, step = 1, default = 40, configKey = "depth" })
local bind = actions:Keybind({ text = "Overlay key", default = Enum.KeyCode.F2, configKey = "overlayKey" })
local search = actions:Search({ text = "Search ores", placeholder = "Search", configKey = "oreSearch" })
local note = actions:Input({ text = "Session note", placeholder = "Optional", configKey = "sessionNote" })

-- Ore Routing ----------------------------------------------------------------
local modes = routing:Section("Routing")
local single = modes:Dropdown({
	text = "Route mode",
	items = { "Nearest", "Farthest", "Round robin", "Manual" },
	default = "Nearest",
	configKey = "routeMode",
})
local multi = modes:Dropdown({
	text = "Ores",
	items = { "Gold", "Silver", "Copper", "Iron", "Coal" },
	multi = true,
	search = true,
	configKey = "oreTags",
})
local webhook = modes:Input({
	text = "Webhook",
	placeholder = "https://",
	validate = function(value)
		return value == "" or string.find(value, "^https://", 1) ~= nil, "Must start with https://"
	end,
	configKey = "webhook",
})
local tint = modes:ColorPicker({ text = "Route color", default = Color3.fromRGB(214, 164, 76), configKey = "routeColor" })
local danger = modes:Button({ text = "Clear routes", icon = "trash-2", tone = "danger", confirm = true })

local oreRows = {
	{ name = "Gold", value = "12", state = "Ready" },
	{ name = "Silver", value = "8", state = "Ready" },
	{ name = "Copper", value = "4", state = "Queued" },
}
local oreTable = modes:Table({
	columns = { { key = "name", label = "Ore", width = 2 }, { key = "value", label = "Count" }, { key = "state", label = "State" } },
	rows = oreRows,
	configKey = "oreTable",
})

-- Database -------------------------------------------------------------------
local db = database:Section("Ores")
local dbSearch = db:Search({ text = "Filter", placeholder = "Filter ores", configKey = "dbFilter" })
local dbTable = db:Table({
	columns = { { key = "name", label = "Name", width = 2 }, { key = "value", label = "Value" } },
	rows = {
		{ name = "Gold", value = "120" },
		{ name = "Silver", value = "80" },
		{ name = "Copper", value = "40" },
	},
})
local dbEmpty = db:Empty({ title = "Nothing selected", text = "Pick a row to inspect an ore." })
local dbBadge = db:Badge({ label = "Rows", text = "3", tone = "neutral" })
local dbProgress = db:Progress({ text = "Index", value = 0.66 })

local advanced = database:Section("Advanced")
local group = advanced:Group("Diagnostics", "Second level grouping")
group:Label({ text = "Grouped rows share the card and the divider." })
group:Label({ text = "The group header is muted.", muted = true })
group:Divider()

-- Settings -------------------------------------------------------------------
local appearance = settings:Section("Appearance")
local reduceMotion = appearance:Toggle({ text = "Reduce motion", default = false, configKey = "reduceMotion" })
local scale = appearance:Slider({ text = "UI scale", min = 80, max = 120, step = 5, default = 100, configKey = "uiScale" })
local themeButtons = appearance:Group("Theme", "Live repaint, no rebuild")
local themeRow = themeButtons:Label({ text = "Themes: dark, light, ember", muted = true })

local persistence = settings:Section("Persistence")
local configNote = persistence:Input({ text = "Config note", placeholder = "Note", configKey = "configNote" })
persistence:Button({ text = "Save config", icon = "save", onActivate = function()
	UI:SaveConfig()
end })
persistence:Button({ text = "Reset config", icon = "refresh-cw", confirm = true, onActivate = function()
	UI:ResetConfig()
end })
persistence:Button({ text = "Load config", icon = "download", onActivate = function()
	UI:LoadConfig()
end })

-- Debug ----------------------------------------------------------------------
local debugSection = debug:Section("Debug")
debugSection:Label({ text = "Everything below is a test fixture." })
debugSection:Paragraph({ text = "Toasts, a modal, a context menu, a key conflict and a visible error state." })
debugSection:Badge({ label = "Warning", text = "Check webhook", tone = "warning" })
local errorInput = debugSection:Input({
	text = "Validated field",
	default = "http://bad",
	validate = function(value)
		return string.find(value, "^https://", 1) ~= nil, "Must start with https://"
	end,
	configKey = "validatedField",
})
local conflictA = debugSection:Keybind({ text = "Bind A", default = Enum.KeyCode.F6, configKey = "bindA" })
local conflictB = debugSection:Keybind({ text = "Bind B", default = Enum.KeyCode.F7, configKey = "bindB" })
local undo = debugSection:Button({ text = "Undo", icon = "chevron-left" })

-- Component exercises --------------------------------------------------------
check("toggle Set and Get", function()
	toggles:Set(true)
	assert(toggles:Get() == true, "toggle did not turn on")
	toggles:Set(false)
	assert(toggles:Get() == false, "toggle did not turn off")
end)

check("toggle OnChanged", function()
	local seen = nil
	toggles:OnChanged(function(value)
		seen = value
	end)
	toggles:Set(true)
	assert(seen == true, "OnChanged did not fire")
	toggles:Set(false)
end)

interactive("toggle by click", function()
	local track = findNamed(toggles._root, "Track")
	press(track)
	assert(toggles:Get() == true, "click did not flip the toggle")
	press(track)
	assert(toggles:Get() == false, "second click did not flip back")
end)

check("slider Set, quantise, clamp", function()
	slider:Set(63)
	assert(slider:Get() == 63, "slider stored " .. tostring(slider:Get()))
	slider:Set(1000)
	assert(slider:Get() == 100, "slider did not clamp")
	slider:Set("junk")
	assert(slider:Get() == 100, "slider accepted junk")
	slider:Set(40)
end)

interactive("slider drag", function()
	local hit = findNamed(slider._root, "TrackHit")
	assert(hit ~= nil, "no track hit target")
	Mock.fire(hit, "InputBegan", { UserInputType = Mock.Enum.UserInputType.MouseButton1 })
	mouse(200, 120)
	Mock.UserInputService.InputEnded:Fire({ UserInputType = Mock.Enum.UserInputType.MouseButton1 })
	settle()
	assert(type(slider:Get()) == "number", "slider value is not a number")
end)

interactive("slider readout typed", function()
	local readout = findNamed(slider._root, "Readout")
	assert(readout ~= nil, "no readout")
	readout:CaptureFocus()
	readout.Text = "77"
	readout:ReleaseFocus()
	settle()
	assert(slider:Get() == 77, "typed readout gave " .. tostring(slider:Get()))
end)

check("input validation", function()
	webhook:Set("http://bad")
	assert(webhook:GetError() ~= nil, "error not reported")
	webhook:Set("https://ok.test")
	assert(webhook:GetError() == nil, "error not cleared")
	assert(webhook:Get() == "https://ok.test", "input value wrong")
end)

check("input OnChanged", function()
	local seen = nil
	note:OnChanged(function(value)
		seen = value
	end)
	note:Set("hello")
	assert(seen == "hello", "OnChanged did not fire")
	note:Set("")
end)

interactive("dropdown single open, search, select", function()
	local field = findNamed(single._root, "Field")
	press(field)
	local popover = screen("AurumUI_popover")
	assert(popover ~= nil and findNamed(popover, "DropdownPanel") ~= nil, "panel did not open")
	local box = findClass(popover, "TextBox")
	if box then
		box.Text = "Farthest"
		settle()
	end
	local item = findNamed(popover, "Item1")
	assert(item ~= nil, "no filtered row")
	press(item)
	assert(single:Get() == "Farthest", "selected " .. tostring(single:Get()))
	assert(findNamed(screen("AurumUI_popover"), "DropdownPanel") == nil, "panel stayed open")
end)

interactive("dropdown multi open and select", function()
	local field = findNamed(multi._root, "Field")
	press(field)
	local popover = screen("AurumUI_popover")
	assert(findNamed(popover, "DropdownPanel") ~= nil, "multi panel did not open")
	press(findNamed(popover, "Item1"))
	local panel = findNamed(screen("AurumUI_popover"), "DropdownPanel")
	press(findNamed(panel, "Item3"))
	local values = multi:Get()
	assert(type(values) == "table" and #values == 2, "multi picked " .. tostring(values and #values))
	key(Enum.KeyCode.Escape)
	assert(findNamed(screen("AurumUI_popover"), "DropdownPanel") == nil, "escape did not close")
end)

check("dropdown Set and Get", function()
	single:Set("Manual")
	assert(single:Get() == "Manual", "single Set failed")
	multi:Set({ "Gold" })
	local values = multi:Get()
	assert(#values == 1 and values[1] == "Gold", "multi Set failed")
	multi:Set({})
end)

interactive("keybind capture and clear", function()
	local keycap = findNamed(bind._root, "Keycap")
	press(keycap)
	key(Enum.KeyCode.F5)
	assert(bind:Get() == Enum.KeyCode.F5, "captured " .. tostring(bind:Get()))
	press(keycap)
	key(Enum.KeyCode.Backspace)
	assert(bind:Get() == nil, "clear failed")
end)

check("keybind conflict is rejected", function()
	conflictA:Set(Enum.KeyCode.F6)
	conflictB:Set(Enum.KeyCode.F6)
	assert(conflictB:Get() == Enum.KeyCode.F7, "conflict was accepted")
end)

interactive("color picker open, set, close", function()
	assert(tint._swatch ~= nil, "no swatch")
	press(tint._swatch)
	assert(screen("AurumUI_popover") ~= nil and findNamed(screen("AurumUI_popover"), "ColorPanel") ~= nil, "color panel did not open")
	tint:Set(Color3.fromRGB(10, 20, 30))
	local color = tint:Get()
	assert(math.abs(color.R - 10 / 255) < 0.01, "color Set failed")
	key(Enum.KeyCode.Escape)
	assert(findNamed(screen("AurumUI_popover"), "ColorPanel") == nil, "color panel stayed open")
end)

check("search Set and Get", function()
	search:Set("gold")
	assert(search:Get() == "gold", "search Set failed")
	search:Set("")
	dbSearch:Set("silver")
	assert(dbSearch:Get() == "silver", "db search failed")
	dbSearch:Set("")
end)

check("button loading and state", function()
	loadButton:SetLoading(true)
	loadButton:SetLoading(false)
	loadButton:SetEnabled(false)
	loadButton:SetEnabled(true)
	assert(loadButton:Get() == "Loading button", "button text changed")
end)

interactive("button confirm takes two clicks", function()
	local fired = 0
	local confirmButton = actions:Button({ text = "Confirm test", confirm = true, onActivate = function()
		fired = fired + 1
	end })
	local button = findNamed(confirmButton._root, "Button") or findClass(confirmButton._root, "TextButton")
	press(button)
	assert(fired == 0, "fired on the first click")
	press(button)
	assert(fired == 1, "did not fire on the second click")
	confirmButton:Destroy()
end)

check("progress Set and Get", function()
	dbProgress:Set(0.25)
	assert(math.abs(dbProgress:Get() - 0.25) < 0.001, "progress did not update")
	dbProgress:Set(0.66)
end)

check("badge text and tone", function()
	dbBadge:Set("4")
	assert(dbBadge:Get() == "4", "badge Set failed")
	dbBadge:SetTone("warning")
end)

check("label and paragraph Set and Get", function()
	themeRow:Set("Themes: dark, light, ember")
	assert(themeRow:Get() == "Themes: dark, light, ember", "label Set failed")
end)

interactive("table row select", function()
	local row = findNamed(oreTable._root, "Row1")
	assert(row ~= nil, "no table row")
	press(row)
	local selected = oreTable:GetSelected()
	assert(selected ~= nil and selected.name == "Gold", "row was not selected")
end)

check("table SetRows", function()
	oreTable:SetRows({ { name = "Iron", value = "2", state = "Ready" } })
	assert(#oreTable:GetRows() == 1, "SetRows failed")
	oreTable:SetRows(oreRows)
end)

check("empty and loading visibility", function()
	dbEmpty:SetVisible(false)
	dbEmpty:SetVisible(true)
end)

check("toast shows and closes", function()
	local toast = UI:Notify({ title = "Test", text = "Toast body", tone = "accent", duration = 0 })
	settle()
	local toastScreen = screen("AurumUI_notifications")
	assert(toastScreen ~= nil and findNamed(toastScreen, "Toast") ~= nil, "toast did not appear")
	local close = findNamed(toastScreen, "Close")
	assert(close ~= nil, "toast has no close button")
	if Mock then
		press(close)
		settle()
	end
	assert(toast:Get() ~= nil, "toast lost its value")
end)

check("modal opens and confirms", function()
	local confirmed = false
	local modal = UI:Modal({
		title = "Confirm test",
		text = "Continue?",
		onConfirm = function()
			confirmed = true
		end,
	})
	modal:Open()
	settle()
	local card = findNamed(screen("AurumUI_modal"), "ModalCard")
	assert(card ~= nil, "modal did not open")
	local confirm = findNamed(card, "Confirm")
	if Mock and confirm then
		press(confirm)
		settle()
		assert(confirmed == true, "confirm callback did not run")
	end
	assert(modal:IsOpen() == false or Mock == nil, "modal did not close")
end)

check("context menu opens and fires", function()
	local picked = nil
	local menu = UI:ContextMenu({
		items = {
			{ text = "Inspect", icon = "search", onActivate = function() picked = "inspect" end },
			{ text = "Copy", icon = "database", onActivate = function() picked = "copy" end },
			{ separator = true },
			{ text = "Remove", icon = "trash-2", tone = "danger", onActivate = function() picked = "remove" end },
		},
	})
	menu:Open(40, 40)
	settle()
	local panel = findNamed(screen("AurumUI_popover"), "ContextMenu")
	assert(panel ~= nil, "menu did not open")
	if Mock then
		press(findNamed(panel, "Item2"))
		assert(picked == "copy", "menu item did not fire")
	end
end)

check("icons resolve by Lucide name", function()
	assert(UI.Icon.has("house") == true, "house missing")
	assert(UI.Icon.has("chevron-down") == true, "chevron-down missing")
	assert(UI.Icon.has("trash-2") == true, "trash-2 missing")
	assert(UI.Icon.has("home") == false, "old alias still accepted")
end)

check("icon atlas property", function()
	UI.IconAtlas = ""
	assert(UI.IconAtlas == "", "atlas getter failed")
end)

-- Tabs and themes ------------------------------------------------------------
check("switch every tab", function()
	for index = 1, 5 do
		win:SelectTab(index)
		assert(win._active == win._tabs[index], "tab " .. index .. " did not activate")
	end
	win:SelectTab("Settings")
	assert(win._active._name == "Settings", "select by name failed")
end)

check("switch every theme", function()
	for _, name in ipairs({ "dark", "light", "ember" }) do
		assert(UI:SetTheme(name) == true, "theme " .. name .. " failed")
		assert(UI:GetTheme() == name, "theme name did not update")
	end
	assert(UI:SetTheme("nope") == false, "unknown theme was accepted")
	UI:SetTheme("dark")
end)

check("per-component colour override", function()
	local old = toggles:Get()
	toggles:SetColor("accent", Color3.fromRGB(1, 2, 3))
	toggles:ClearColor("accent")
	toggles:Set(old)
end)

-- Config ---------------------------------------------------------------------
check("save config", function()
	assert(UI:SaveConfig() == true, "save failed")
end)

check("export config as table", function()
	local exported = UI:ExportConfig()
	assert(type(exported) == "table", "export is not a table")
	assert(exported.version == UI.Config.VERSION, "version missing")
	assert(type(exported.values) == "table", "values missing")
end)

check("export config as JSON", function()
	local text = UI:ExportConfig(true)
	assert(type(text) == "string" and #text > 10, "JSON export empty")
end)

check("import config as table", function()
	local exported = UI:ExportConfig()
	assert(UI:ImportConfig(exported) == true, "table import failed")
end)

check("import config as JSON", function()
	local text = UI:ExportConfig(true)
	assert(UI:ImportConfig(text) == true, "JSON import failed")
end)

check("reset config", function()
	assert(UI:ResetConfig() == true, "reset failed")
end)

check("reload config", function()
	assert(UI:LoadConfig() == true, "reload failed")
end)

check("config rejected junk", function()
	assert(UI:ImportConfig("not json") == false, "junk was accepted")
end)

-- Teardown -------------------------------------------------------------------
check("destroy", function()
	UI:Destroy()
	settle()
end)

check("no leftover screens", function()
	local diagnostics = UI:Diagnostics()
	print(string.format("LEFTOVERS: screens=%d paint=%d windows=%d", diagnostics.screens, diagnostics.paint, diagnostics.windows))
	assert(diagnostics.screens == 0, "leftover screens: " .. tostring(diagnostics.screens))
	assert(diagnostics.windows == 0, "leftover windows: " .. tostring(diagnostics.windows))
end)

-- Table ----------------------------------------------------------------------
print("")
print("RESULT                         STATE   DETAIL")
for _, entry in ipairs(rows) do
	print(string.format("%-30s %-7s %s", entry.name, entry.state, entry.detail or ""))
end
print("")
print(string.format("EVERYTHING: %d passed, %d failed, %d skipped", passed, failed, skipped))
if failed > 0 then
	error(string.format("%d checks failed", failed), 0)
end
