-- examples/test-all.luau
-- Every component in one tab. A broken control is visible at a glance.
-- Run in an executor. Press Right Shift to hide the window.

local SOURCE = "https://raw.githubusercontent.com/stephenbertinato/aurumui/main/dist/AurumUI.luau"
local loaded, UI = pcall(function()
	return loadstring(game:HttpGet(SOURCE))()
end)
if not loaded or type(UI) ~= "table" then
	warn("[AurumUI test-all] could not load the library: " .. tostring(UI))
	return
end

UI:PrintContrastReport()

local win = UI:Create({
	title = "AurumUI test all",
	subtitle = "v" .. UI.Version,
	key = Enum.KeyCode.RightShift,
})

local tab = win:Tab("All", "settings")
local log = nil
local function report(name, value)
	if log then
		log:Set(name .. ": " .. tostring(value))
	end
end

-- Text ----------------------------------------------------------------------
local text = tab:Section("Text")
text:Label({ text = "Label, body size" })
text:Label({ text = "Label, muted", muted = true })
text:Paragraph({ text = "Paragraph wraps when the text is longer than the card. This paragraph is long enough to show a second line on a narrow window." })
text:Divider()
text:Tooltip({ label = "Tooltip with hover", text = "Tooltip body." })
text:Badge({ label = "Badge", text = "Beta", tone = "accent" })

-- Inputs --------------------------------------------------------------------
local inputs = tab:Section("Inputs")
inputs:Button({ text = "Button", icon = "play", onActivate = function() report("Button", "clicked") end })
inputs:Button({
	text = "Button with confirm",
	confirm = true,
	confirmText = "Click again",
	onActivate = function() report("Confirm button", "confirmed") end,
})
inputs:Toggle({ text = "Toggle", description = "With a description line.", default = true, onChanged = function(value) report("Toggle", value) end })
inputs:Slider({ text = "Slider", min = 0, max = 100, step = 1, default = 35, suffix = "%", onChanged = function(value) report("Slider", value) end })
inputs:Dropdown({ text = "Dropdown, multi", items = { "Alpha", "Beta", "Gamma", "Delta" }, multi = true, search = true, onChanged = function(value) report("Dropdown", #value) end })
inputs:Dropdown({ text = "Dropdown, single", items = { "One", "Two", "Three" }, default = "Two", onChanged = function(value) report("Single", value) end })
inputs:Input({
	text = "Input with validation",
	placeholder = "Required",
	validate = function(value) return #value > 0, "Required" end,
	onChanged = function(value) report("Input", #value) end,
})
inputs:Keybind({ text = "Keybind", default = Enum.KeyCode.F3, onChanged = function(key) report("Keybind", key) end })
inputs:ColorPicker({ text = "Color picker", default = Color3.fromRGB(214, 164, 76), onChanged = function(color) report("Color", tostring(color)) end })

-- Data ----------------------------------------------------------------------
local data = tab:Section("Data")
local progress = data:Progress({ text = "Progress", value = 0.45 })
progress:Set(0.45)
data:Table({
	columns = {
		{ key = "name", label = "Name", width = 2 },
		{ key = "value", label = "Value" },
		{ key = "state", label = "State" },
	},
	rows = {
		{ name = "Coal", value = "12/s", state = "On" },
		{ name = "Iron", value = "8/s", state = "On" },
		{ name = "Gold", value = "3/s", state = "Off" },
		{ name = "Crystal", value = "1/s", state = "Off" },
		{ name = "Emerald", value = "0/s", state = "Off" },
		{ name = "Ruby", value = "0/s", state = "Off" },
	},
	onSelect = function(row) report("Table row", row.name) end,
})
data:Search({ placeholder = "Search", onChanged = function(value) report("Search", value) end })
data:Empty({ title = "Empty state", text = "Shown when a list has no rows." })
data:Loading({ text = "Loading state" })

local groups = tab:Section("Groups")
local advanced = groups:Group("Advanced", "Second level")
advanced:Label({ text = "Grouped rows share the card and the divider." })
advanced:Label({ text = "The group header is muted, the divider is a hairline.", muted = true })

local state = tab:Section("State")
log = state:Label({ text = "Change a control to see its value here.", muted = true })

-- Overlays ------------------------------------------------------------------
local overlays = tab:Section("Overlays")

local modal = UI:Modal({
	title = "Confirm dialog",
	text = "Modals dim the background, trap Escape and confirm with Enter.",
	confirmText = "Confirm",
	cancelText = "Cancel",
	onConfirm = function() report("Modal", "confirmed") end,
	onCancel = function() report("Modal", "cancelled") end,
})

overlays:Button({ text = "Open modal", onActivate = function() modal:Open() end })

local menu = UI:ContextMenu({
	items = {
		{ text = "First action", icon = "play", onActivate = function() report("Menu", "first") end },
		{ text = "Second action", icon = "search", onActivate = function() report("Menu", "second") end },
		{ separator = true },
		{ text = "Danger action", tone = "danger", icon = "trash-2", onActivate = function() report("Menu", "danger") end },
	},
})

overlays:Button({
	text = "Open context menu",
	onActivate = function()
		local mouse = game:GetService("UserInputService"):GetMouseLocation()
		menu:OpenAt(mouse.X, mouse.Y)
	end,
})

overlays:Button({
	text = "Show all notification tones",
	onActivate = function()
		for _, tone in ipairs({ "neutral", "accent", "success", "warning", "danger" }) do
			UI:Notify({ title = tone, text = "A " .. tone .. " notification.", tone = tone, duration = 6 })
		end
	end,
})

UI:Notify({ title = "test-all", text = "Every component is on this tab.", tone = "success", duration = 6 })
