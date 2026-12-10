-- examples/demo.luau
-- Full demo for AurumUI: one test for every component, labelled.
-- Run in an executor. In Studio, replace the loadstring block with:
--   local UI = require(game.ReplicatedStorage.AurumUI)
--
-- Placeholder tabs: Home, Ore Routing, Database, Settings, Debug.

local SOURCE = "https://raw.githubusercontent.com/stephenbertinato/aurumui/main/dist/AurumUI.luau"
local loaded, UI = pcall(function()
	return loadstring(game:HttpGet(SOURCE))()
end)
if not loaded or type(UI) ~= "table" then
	warn("[AurumUI demo] could not load the library: " .. tostring(UI))
	return
end

-- The contract requires every text/background pair to be >= 4.5:1. This
-- prints the computed pairs for the run.
UI:PrintContrastReport()

local win = UI:Create({
	title = "Miner's Haven",
	subtitle = "AurumUI " .. UI.Version,
	key = Enum.KeyCode.RightShift,
})

local function notify(title, text, tone)
	UI:Notify({ title = title, text = text, tone = tone or "neutral", duration = 4 })
end

-- Home ----------------------------------------------------------------------
local home = win:Tab("Home", "house")

local overview = home:Section("Overview", { note = "v" .. UI.Version })
overview:Paragraph({
	text = "AurumUI is a window library for Miner's Haven scripts. Every control on these tabs is live.",
})
overview:Label({ text = "Press Right Shift to hide or show the window.", muted = true })
overview:Badge({ label = "Status", text = "Connected", tone = "success" })
overview:Divider()

local actions = home:Section("Actions")
local testButton = actions:Button({
	text = "Run connection test",
	icon = "zap",
	onActivate = function(self)
		self:SetLoading(true)
		task.delay(1.2, function()
			self:SetLoading(false)
			notify("Connection ok", "Handshake finished in 1.2 s.", "success")
		end)
	end,
})
testButton:SetTooltip("Starts a fake handshake and shows the loading state.")

local autoReconnect = actions:Toggle({
	text = "Auto reconnect",
	description = "Retry the handshake after a drop.",
	default = true,
	configKey = "autoReconnect",
})
autoReconnect:OnChanged(function(value)
	notify("Auto reconnect", value and "Enabled." or "Disabled.", "neutral")
end)

-- Ore routing ---------------------------------------------------------------
local routing = win:Tab("Ore Routing", "route")
local routeSection = routing:Section("Route", { note = "1 route" })

local target = routeSection:Dropdown({
	text = "Target",
	configKey = "target",
	items = { "Furnace", "Storage", "Sale", "Refinery" },
	default = "Furnace",
	multi = true,
	search = false,
	placeholder = "Pick one or more",
})
target:SetTooltip("Multi-select. Click the field again to close the list.")

local rate = routeSection:Slider({
	text = "Rate",
	configKey = "rate",
	min = 0,
	max = 100,
	step = 5,
	default = 40,
	suffix = "%",
})

local progress = routeSection:Progress({ text = "Route progress", value = 0.4 })
rate:OnChanged(function(value)
	progress:Set(value / 100)
end)

local ores = routeSection:Table({
	columns = {
		{ key = "ore", label = "Ore", width = 2 },
		{ key = "rate", label = "Rate" },
		{ key = "target", label = "Target" },
	},
	rows = {
		{ ore = "Coal", rate = "12/s", target = "Furnace" },
		{ ore = "Iron", rate = "8/s", target = "Storage" },
		{ ore = "Gold", rate = "3/s", target = "Sale" },
		{ ore = "Crystal", rate = "1/s", target = "Refinery" },
	},
	onSelect = function(row)
		notify("Row selected", tostring(row.ore) .. " -> " .. tostring(row.target), "neutral")
	end,
})

-- Database ------------------------------------------------------------------
local database = win:Tab("Database", "database")
local searchSection = database:Section("Search")
local results = searchSection:Label({ text = "4 of 4 ores", muted = true })
local empty = searchSection:Empty({ title = "No ore found", text = "Try a different name." })
empty:SetVisible(false)

local query = searchSection:Search({ placeholder = "Search ore" })
query:OnChanged(function(value)
	local matched = 0
	for _, row in ipairs(ores:GetRows()) do
		if value == "" or string.find(string.lower(row.ore), string.lower(value), 1, true) then
			matched = matched + 1
		end
	end
	results:Set(matched .. " of " .. #ores:GetRows() .. " ores")
	empty:SetVisible(matched == 0)
end)

local details = database:Section("Details")
details:Table({
	columns = {
		{ key = "field", label = "Field", width = 2 },
		{ key = "value", label = "Value" },
	},
	rows = {
		{ field = "Source", value = "Miner's Haven" },
		{ field = "Schema", value = "v3" },
		{ field = "Rows", value = "4" },
	},
})

-- Settings ------------------------------------------------------------------
local settings = win:Tab("Settings", "settings")
local behaviour = settings:Section("Behaviour")

local strict = behaviour:Toggle({
	configKey = "strictMode",
	text = "Strict routing",
	description = "Reject a route with no free target.",
	default = false,
})

local webhook = behaviour:Input({
	text = "Webhook",
	configKey = "webhook",
	placeholder = "https://discord.com/api/webhooks/...",
	default = "",
	description = "Validated when the field loses focus.",
	validate = function(value)
		if value == "" then
			return true
		end
		local ok = string.find(value, "^https://", 1, false) ~= nil
		return ok, "Must start with https://"
	end,
})

local overlayKey = behaviour:Keybind({ text = "Overlay key", default = Enum.KeyCode.F2, configKey = "overlayKey" })
local accent = behaviour:ColorPicker({ text = "Highlight", default = Color3.fromRGB(214, 164, 76), configKey = "highlight" })
local accentLog = behaviour:Label({ text = "Highlight follows the picker.", muted = true })

local themeSection = settings:Section("Theme", { note = UI:GetTheme() })
local themeLabel = themeSection:Label({ text = "Theme: " .. UI:GetTheme(), muted = true })
for _, themeName in ipairs(UI.Themes) do
	themeSection:Button({
		text = "Use " .. themeName,
		icon = "refresh-cw",
		onActivate = function()
			UI:SetTheme(themeName)
			themeLabel:Set("Theme: " .. UI:GetTheme())
			themeSection:SetTitle("Theme")
			notify("Theme", "Now using " .. UI:GetTheme() .. ".", "accent")
		end,
	})
end

local configSection = settings:Section("Config")
configSection:Button({ text = "Save config", icon = "save", onActivate = function()
	UI:SaveConfig()
	notify("Config", "Saved.", "success")
end })
configSection:Button({ text = "Reset config", icon = "refresh-cw", confirm = true, onActivate = function()
	UI:ResetConfig()
	notify("Config", "Reset to defaults.", "warning")
end })
configSection:Button({ text = "Load config", icon = "download", onActivate = function()
	UI:LoadConfig()
	notify("Config", "Loaded from disk.", "neutral")
end })

local confirmSection = settings:Section("Destructive action")
local modal = UI:Modal({
	title = "Reset routes?",
	text = "Every route will be removed. This cannot be undone.",
	confirmText = "Reset",
	cancelText = "Keep",
	danger = true,
	onConfirm = function()
		notify("Routes reset", "All routes were removed.", "warning")
	end,
})
confirmSection:Button({
	text = "Reset all routes",
	tone = "danger",
	confirm = true,
	confirmText = "Click again to confirm",
	onActivate = function()
		modal:Open()
	end,
})

-- Debug ---------------------------------------------------------------------
local debugTab = win:Tab("Debug", "bug")
local diagnostics = debugTab:Section("Diagnostics")
diagnostics:Loading({ text = "Scanning for ore nodes" })

local tip = diagnostics:Tooltip({
	label = "Hover for a tooltip",
	text = "Tooltips follow the pointer and clamp inside the screen.",
})
tip:SetTooltip("This text is shown on hover.")

diagnostics:Button({
	text = "Show every notification tone",
	icon = "info",
	onActivate = function()
		notify("Neutral", "A neutral message.", "neutral")
		notify("Success", "The route completed.", "success")
		notify("Warning", "The hopper is almost full.", "warning")
		notify("Danger", "The connection dropped.", "danger")
	end,
})

local menu = UI:ContextMenu({
	items = {
		{ text = "Inspect ore", icon = "search" },
		{ text = "Copy id", icon = "database" },
		{ separator = true },
		{ text = "Remove ore", icon = "trash-2", tone = "danger", onActivate = function()
			notify("Removed", "The ore was removed from the route.", "danger")
		end },
	},
})

diagnostics:Button({
	text = "Open context menu",
	icon = "move",
	onActivate = function()
		local mouse = game:GetService("UserInputService"):GetMouseLocation()
		menu:Open(mouse.X, mouse.Y)
	end,
})

diagnostics:Label({
	text = "Hidden state: " .. tostring(strict:Get()) .. ", webhook: " .. tostring(webhook:Get()) .. ", key: " .. tostring(overlayKey:Get()),
	muted = true,
})

accent:OnChanged(function(color)
	accentLog:Set("Highlight: " .. string.format("%02X%02X%02X", math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5)))
end)

notify("AurumUI ready", "Right Shift hides the window.", "accent")
