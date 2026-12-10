-- tests/run-interactions.luau
-- Drives the real library through its interactive paths under the mock
-- runtime: popovers, toasts, modal, context menu, key capture, window state.
-- Run: node tests/build-bundle.mjs && .tools/luau.exe tests/run-interactions.luau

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
		print(string.format("FAIL %s%s", name, extra and (" - " .. tostring(extra)) or ""))
	end
end

local function children(root)
	local found = {}
	local function walk(node)
		for _, child in ipairs(node:GetChildren()) do
			table.insert(found, child)
			walk(child)
		end
	end
	walk(root)
	return found
end

local function findNamed(root, name)
	for _, child in ipairs(children(root)) do
		if child.Name == name then
			return child
		end
	end
	return nil
end

local function findClass(root, className)
	for _, child in ipairs(children(root)) do
		if child.ClassName == className then
			return child
		end
	end
	return nil
end

local function screen(name)
	for _, child in ipairs(Mock.playerGui:GetChildren()) do
		if child.ClassName == "ScreenGui" and child.Name == name then
			return child
		end
	end
	return nil
end

local function press(instance)
	Mock.fire(instance, "Activated")
	Mock.settle(3)
end

local function key(code)
	Mock.UserInputService.InputBegan:Fire({
		UserInputType = Enum.UserInputType.Keyboard,
		KeyCode = code,
	})
	Mock.settle(2)
end

Mock.setViewport(1280, 720)
Mock.fs.write("aurumui_config.json", Mock.jsonEncode({ version = 2, theme = "dark", windows = {}, values = {} }))
UI.Config.data = nil

local win = UI:Create({ title = "Interaction test", subtitle = "mock", key = Enum.KeyCode.RightShift })
local tab = win:Tab("Home", "house")
local sec = tab:Section("Controls")

-- Toggle --------------------------------------------------------------------
local toggle = sec:Toggle({ text = "Toggle", default = false })
local toggleEvents = 0
toggle:OnChanged(function()
	toggleEvents = toggleEvents + 1
end)
toggle:Set(true)
expect("toggle Set/Get", toggle:Get() == true, toggle:Get())
expect("toggle OnChanged", toggleEvents >= 2, toggleEvents)

-- Slider --------------------------------------------------------------------
local slider = sec:Slider({ text = "Slider", min = 0, max = 100, step = 5, default = 40 })
local sliderValue = nil
slider:OnChanged(function(value)
	sliderValue = value
end)
slider:Set(63)
expect("slider quantises", slider:Get() == 65, slider:Get())
expect("slider emits", sliderValue == 65, sliderValue)
slider:Set("nonsense")
expect("slider ignores junk", slider:Get() == 65, slider:Get())

-- Input ---------------------------------------------------------------------
local input = sec:Input({
	text = "Webhook",
	validate = function(value)
		return value == "" or string.find(value, "^https://", 1) ~= nil, "Must start with https://"
	end,
})
input:Set("http://bad")
expect("input reports error", input:GetError() ~= nil, input:GetError())
input:Set("https://ok")
expect("input clears error", input:GetError() == nil, input:GetError())

-- Dropdown, single ----------------------------------------------------------
local single = sec:Dropdown({ text = "Single", items = { "Alpha", "Beta", "Gamma" }, default = "Alpha" })
press(findNamed(single._root, "Field"))
local popover = screen("AurumUI_popover")
expect("dropdown opens", popover ~= nil and findNamed(popover, "DropdownPanel") ~= nil)
if popover then
	local item = findNamed(popover, "Item2")
	expect("dropdown has rows", item ~= nil)
	if item then
		press(item)
	end
end
expect("dropdown single selects", single:Get() == "Beta", single:Get())
expect("dropdown single closes", findNamed(screen("AurumUI_popover"), "DropdownPanel") == nil)

-- Dropdown, multi and keyboard ----------------------------------------------
local multi = sec:Dropdown({ text = "Multi", items = { "One", "Two", "Three" }, multi = true, search = true })
press(findNamed(multi._root, "Field"))
Mock.settle(4)
popover = screen("AurumUI_popover")
expect("multi dropdown opens", popover ~= nil and findNamed(popover, "DropdownPanel") ~= nil)
if popover and findNamed(popover, "DropdownPanel") then
	local panel = findNamed(popover, "DropdownPanel")
	local row1 = findNamed(panel, "Item1")
	press(row1)
	expect("multi keeps panel open", findNamed(screen("AurumUI_popover"), "DropdownPanel") ~= nil)
	local panel2 = findNamed(screen("AurumUI_popover"), "DropdownPanel")
	if panel2 then
		press(findNamed(panel2, "Item3"))
	end
	local values = multi:Get()
	expect("multi stores values", type(values) == "table" and #values == 2, values and #values)
	key(Enum.KeyCode.Escape)
	expect("escape closes dropdown", findNamed(screen("AurumUI_popover"), "DropdownPanel") == nil)
end

-- Color picker --------------------------------------------------------------
local picker = sec:ColorPicker({ text = "Color", default = Color3.fromRGB(214, 164, 76) })
press(picker._swatch)
expect("color panel opens", findNamed(screen("AurumUI_popover"), "ColorPanel") ~= nil)
picker:Set(Color3.fromRGB(10, 20, 30))
local picked = picker:Get()
expect("color Set/Get", math.abs(picked.R - 10 / 255) < 0.01 and math.abs(picked.B - 30 / 255) < 0.01)
key(Enum.KeyCode.Escape)
expect("escape closes color panel", findNamed(screen("AurumUI_popover"), "ColorPanel") == nil)

-- Table ---------------------------------------------------------------------
local rows = {}
for index = 1, 8 do
	rows[index] = { name = "Ore " .. index, value = tostring(index) }
end
local tableControl = sec:Table({
	columns = { { key = "name", label = "Name", width = 2 }, { key = "value", label = "Value" } },
	rows = rows,
})
expect("table GetRows", #tableControl:GetRows() == 8, #tableControl:GetRows())
local body = findNamed(tableControl._root, "Body")
expect("table body clamps to five rows", body ~= nil and body.Size.Y.Offset == 160, body and body.Size.Y.Offset)
tableControl:SetRows({ { name = "One", value = "1" } })
expect("table resizes", body.Size.Y.Offset == 32, body.Size.Y.Offset)
local firstRow = findNamed(tableControl._root, "Row1")
if firstRow then
	press(firstRow)
end
expect("table selects", tableControl:GetSelected() ~= nil and tableControl:GetSelected().name == "One")

-- Keybind -------------------------------------------------------------------
local bindA = sec:Keybind({ text = "Bind A", default = Enum.KeyCode.F6 })
press(findNamed(bindA._root, "Keycap"))
key(Enum.KeyCode.F5)
expect("keybind captures", bindA:Get() == Enum.KeyCode.F5, bindA:Get())

local bindB = sec:Keybind({ text = "Bind B", default = Enum.KeyCode.F7 })
press(findNamed(bindB._root, "Keycap"))
key(Enum.KeyCode.F5)
expect("keybind rejects a conflict", bindB:Get() == Enum.KeyCode.F7, bindB:Get())
key(Enum.KeyCode.Backspace)
expect("keybind clears", bindB:Get() == nil, bindB:Get())

-- Search, empty, loading ----------------------------------------------------
local search = sec:Search({ placeholder = "Search" })
search:Set("gold")
expect("search Set/Get", search:Get() == "gold", search:Get())
local empty = sec:Empty({ title = "Nothing" })
empty:SetVisible(false)
expect("empty hides", empty._root.Visible == false)
empty:SetVisible(true)
local loading = sec:Loading({ text = "Working" })
expect("loading exists", loading._root ~= nil)

-- Notifications -------------------------------------------------------------
local toast = UI:Notify({ title = "Hello", text = "World", tone = "success", duration = 0 })
toast:Set("Changed")
expect("toast Set/Get", toast:Get() == "Changed", toast:Get())
Mock.settle(6)
local toastScreen = screen("AurumUI_notifications")
expect("toast appears", toastScreen ~= nil and findNamed(toastScreen, "Toast") ~= nil)
if toastScreen then
	local close = findNamed(toastScreen, "Close")
	expect("toast has a close button", close ~= nil)
	if close then
		press(close)
	end
	Mock.settle(20)
	expect("toast closes", findNamed(toastScreen, "Toast") == nil)
end
-- Modal ---------------------------------------------------------------------
local confirmed = false
local modal = UI:Modal({
	title = "Confirm",
	text = "Proceed?",
	onConfirm = function()
		confirmed = true
	end,
})
modal:Open()
Mock.settle(6)
local modalScreen = screen("AurumUI_modal")
expect("modal opens", modalScreen ~= nil and findNamed(modalScreen, "ModalCard") ~= nil)
if modalScreen then
	press(findNamed(modalScreen, "Confirm"))
end
Mock.settle(20)
expect("modal confirms", confirmed == true)
expect("modal closes", screen("AurumUI_modal") ~= nil and findNamed(screen("AurumUI_modal"), "ModalCard") == nil)

-- Context menu --------------------------------------------------------------
local menuHit = nil
local menu = UI:ContextMenu({
	items = {
		{ text = "First", onActivate = function() menuHit = "first" end },
		{ text = "Second", onActivate = function() menuHit = "second" end },
	},
})
menu:Open(40, 40)
Mock.settle(4)
local menuScreen = screen("AurumUI_popover")
expect("menu opens", menuScreen ~= nil and findNamed(menuScreen, "ContextMenu") ~= nil)
if menuScreen then
	press(findNamed(menuScreen, "Item2"))
end
expect("menu fires", menuHit == "second", menuHit)
expect("menu closes", findNamed(screen("AurumUI_popover"), "ContextMenu") == nil)

-- Window --------------------------------------------------------------------
win:SetSize(2000, 2000)
local size = win:GetSize()
expect("window clamps to max", size.X == 1180 and size.Y == 720, size.X .. "x" .. size.Y)

win:SetCollapsed(true)
Mock.settle(40)
local root = findNamed(win._gui, "Window")
expect("window collapses", root ~= nil and root.Size.Y.Offset == 48, root and root.Size.Y.Offset)
win:SetCollapsed(false)
Mock.settle(40)
expect("window expands", root.Size.Y.Offset == 720, root.Size.Y.Offset)

win:SetVisible(false)
expect("window hides", win:IsVisible() == false)
win:SetVisible(true)
expect("window shows", win:IsVisible() == true)

win:SetSize(700, 500)
win:SetTitle("Renamed")
expect("window title", win._config.title == "Renamed", win._config.title)
win:Destroy()
local reopened = UI:Create({ title = "Renamed" })
local reopenedSize = reopened:GetSize()
expect("window remembers size", reopenedSize.X == 700 and reopenedSize.Y == 500, reopenedSize.X .. "x" .. reopenedSize.Y)
reopened:Destroy()

-- Teardown ------------------------------------------------------------------
UI:Destroy()
expect("destroy leaves no window screen", screen("AurumUI") == nil)

print(string.format("INTERACTIONS: %d passed, %d failed", passed, failed))
if failed > 0 then
	error("interaction failures", 0)
end
