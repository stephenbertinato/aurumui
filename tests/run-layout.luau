-- tests/run-layout.luau
-- Builds a real window with every component, resolves the geometry at three
-- viewports and asserts layout quality. Run:
--   node tests/build-bundle.mjs
--   .tools/luau.exe tests/run-layout.luau

local bundleOk, bundle = pcall(require, "./.build/bundle")
if not bundleOk or type(bundle) ~= "table" then
	print("LAYOUT: cannot load tests/.build/bundle.luau")
	print("LAYOUT: run: node tests/build-bundle.mjs")
	if bundleOk == false then print("LAYOUT: " .. tostring(bundle)) end
	error("layout: bundle missing", 0)
end

local Layout = require("./mock/layout")
local Mock = bundle.Mock
local UI = bundle.UI
local Vector2 = Mock.Vector2

if type(UI) ~= "table" or type(UI.Create) ~= "function" then
	print("LAYOUT: dist does not return a table with :Create")
	error("layout: bad api", 0)
end

local SCALE = { [0] = true, [4] = true, [8] = true, [12] = true, [16] = true, [24] = true, [32] = true }

local function onScale(value)
	local rounded = math.floor(value + 0.5)
	return SCALE[rounded] == true and math.abs(value - rounded) < 0.01
end

local function onGrid(value)
	local remainder = value % 4
	return remainder < 0.01 or remainder > 3.99
end

local function short(text)
	text = tostring(text)
	local firstLine = text:match("^[^\n]*") or text
	return firstLine:sub(1, 160)
end

-- ---------------------------------------------------------------------------
-- Demo tree
-- ---------------------------------------------------------------------------
local function buildWindow(report)
	local function apiError(label, message)
		table.insert(report.api, label .. ": " .. short(message))
	end

	local function attempt(label, fn, checkApi)
		local ok, result = pcall(fn)
		if not ok then
			apiError(label, result)
			return nil
		end
		if result == nil then
			apiError(label, "returned nil")
			return nil
		end
		if checkApi ~= false then
			for _, method in ipairs({ "Set", "Get", "OnChanged", "Destroy" }) do
				if type(result[method]) ~= "function" then
					apiError(label, "missing :" .. method)
				end
			end
		end
		return result
	end

	local createOk, win = pcall(function()
		return UI:Create({ title = "AurumUI", subtitle = "Layout harness" })
	end)
	if not createOk or type(win) ~= "table" then
		apiError("Window", createOk and "returned nil" or win)
		return nil
	end
	report.win = win

	local tab = attempt("Tab", function() return win:Tab("Home", "house") end, false)
	if not tab then return win end
	local section = attempt("Section", function() return tab:Section("Overview") end, false)
	if not section then return win end
	local sec = section

	attempt("Label", function() return sec:Label({ text = "Ore routing" }) end)
	attempt("Paragraph", function() return sec:Paragraph({ text = "Routes move ore from the hopper to the furnace." }) end)
	attempt("Button", function() return sec:Button({ text = "Run route", icon = "play", onActivate = function() end }) end)
	attempt("Toggle", function() return sec:Toggle({ text = "Auto route", description = "Route new ore", default = true }) end)
	attempt("Slider", function() return sec:Slider({ text = "Rate", min = 0, max = 100, step = 1, default = 50 }) end)
	attempt("Dropdown", function()
		return sec:Dropdown({ text = "Target", items = { "Furnace", "Storage", "Sale" }, default = "Furnace" })
	end)
	attempt("Input", function()
		return sec:Input({
			text = "Webhook",
			placeholder = "https://",
			default = "",
			validate = function(value) return #value > 0, "Required" end,
		})
	end)
	attempt("Keybind", function()
		return sec:Keybind({ text = "Toggle key", default = Mock.Enum.KeyCode.RightShift })
	end)
	attempt("ColorPicker", function()
		return sec:ColorPicker({ text = "Accent", default = Mock.Color3.fromRGB(216, 165, 74) })
	end)
	attempt("Badge", function() return sec:Badge({ text = "Beta", tone = "accent" }) end)
	attempt("Progress", function() return sec:Progress({ text = "Route progress", value = 0.4 }) end)
	attempt("Tooltip", function() return sec:Tooltip({ label = "Hover me", text = "A short tooltip" }) end)
	attempt("Divider", function() return sec:Divider() end)

	local records = attempt("Table", function()
		return sec:Table({
			columns = {
				{ key = "ore", label = "Ore" },
				{ key = "rate", label = "Rate" },
				{ key = "target", label = "Target" },
			},
			rows = {
				{ ore = "Coal", rate = "12/s", target = "Furnace" },
				{ ore = "Iron", rate = "8/s", target = "Storage" },
				{ ore = "Gold", rate = "3/s", target = "Sale" },
			},
		})
	end)

	local second = attempt("Section", function() return tab:Section("Status") end, false)
	if second then
		attempt("Search", function() return second:Search({ placeholder = "Search ore" }) end)
		attempt("Loading", function() return second:Loading({ text = "Scanning" }) end)
		attempt("Empty", function() return second:Empty({ title = "No routes", text = "Add a route to start." }) end)
	end

	for _, spare in ipairs({ { "Ore Routing", "route" }, { "Database", "database" }, { "Settings", "settings" }, { "Debug", "bug" } }) do
		local spareTab = attempt("Tab", function() return win:Tab(spare[1], spare[2]) end, false)
		if spareTab then
			local spareSection = attempt("Section", function() return spareTab:Section(spare[1]) end, false)
			if spareSection then
				attempt("Label", function() return spareSection:Label({ text = spare[1] }) end)
			end
		end
	end

	local notify = attempt("Notification", function()
		return UI:Notify({ title = "Route saved", text = "3 ores routed", tone = "success", duration = 5 })
	end)
	if notify then
		attempt("Notification", function()
			return UI:Notify({ title = "Warning", text = "Hopper is full", tone = "warning", duration = 8 })
		end)
	end

	local menu = attempt("ContextMenu", function()
		return UI:ContextMenu({
			items = {
				{ text = "Inspect", onActivate = function() end },
				{ text = "Remove", tone = "danger", onActivate = function() end },
			},
		})
	end, false)
	if menu then
		pcall(function() menu:Open(120, 120) end)
		pcall(function() menu:OpenAt(120, 120) end)
	end

	attempt("Modal", function()
		return UI:Modal({ title = "Remove route?", text = "This cannot be undone.", confirmText = "Remove", cancelText = "Keep" })
	end, false)

	-- Exercise the values so a failing Set/Get shows up in this run.
	if records then
		pcall(function() records:SetRows(records:GetRows()) end)
	end

	return win
end

-- ---------------------------------------------------------------------------
-- Inspection
-- ---------------------------------------------------------------------------
local function inspect(entries, report)
	local viewportRect = { x = 0, y = 0, w = report.vw, h = report.vh }
	local roots = Layout.roots(entries)
	local window = nil
	for _, entry in ipairs(roots) do
		if entry.w > 0 and entry.h > 0 and entry.visible ~= false then
			if not window or entry.w * entry.h > window.w * window.h then window = entry end
		end
	end
	report.window = window

	if not window then
		table.insert(report.failures, "no visible window root")
		return
	end
	report.checks = report.checks + 1
	if not Layout.contains(viewportRect, window) then
		table.insert(report.failures, "window outside viewport: " .. Layout.rectString(window))
	end
	if window.w < 320 or window.h < 240 then
		table.insert(report.failures, "window smaller than usable: " .. Layout.rectString(window))
	end

	for _, entry in ipairs(roots) do
		if entry.visible ~= false and entry.w > 0 and entry.h > 0 then
			report.checks = report.checks + 1
			if not Layout.contains(viewportRect, entry) then
				table.insert(report.failures, "root outside viewport: " .. Layout.rectString(entry))
			end
		end
	end

	-- Overflow and stacking
	local hitTargets = 0
	local listContainers = 0
	for _, entry in ipairs(entries) do
		if entry.visible ~= false and entry.w > 0 and entry.h > 0 then
			local parent = entry.parent
			if parent then
				local bounds = parent
				if parent.cls == "ScrollingFrame" and parent.canvas then bounds = parent.canvas end
				report.checks = report.checks + 1
				if not Layout.contains(bounds, entry) then
					table.insert(report.failures, "overflow: " .. Layout.rectString(entry) .. " outside " .. parent.path)
				end
			end
			if entry.cls == "TextButton" or entry.cls == "TextBox" then
				hitTargets = hitTargets + 1
			end
		end
	end

	-- Sibling overlap between interactive controls
	for _, parent in ipairs(entries) do
		if parent.visible ~= false and #parent.children > 1 then
			for i = 1, #parent.children - 1 do
				for j = i + 1, #parent.children do
					local a, b = parent.children[i], parent.children[j]
					local aHit = (a.cls == "TextButton" or a.cls == "TextBox" or a.inst.Active == true)
					local bHit = (b.cls == "TextButton" or b.cls == "TextBox" or b.inst.Active == true)
					if a.visible ~= false and b.visible ~= false and aHit and bHit
						and a.w > 0 and b.w > 0 and Layout.overlaps(a, b) then
						report.checks = report.checks + 1
						table.insert(report.failures, "controls overlap: " .. a.path .. " / " .. b.path)
					end
				end
			end
		end
	end

	-- Gaps and row grid inside list layouts
	for _, parent in ipairs(entries) do
		if parent.visible ~= false and parent.children and #parent.children >= 1 and Layout.hasListLayout(parent.inst) then
			listContainers = listContainers + 1
			local layout = Layout.listLayout(parent.inst)
			local vertical = true
			if layout and layout.FillDirection then
				vertical = tostring(layout.FillDirection.Name or layout.FillDirection) ~= "Horizontal"
			end
			local kids = {}
			for _, child in ipairs(parent.children) do
				if child.visible ~= false and child.w > 0 and child.h > 0 then table.insert(kids, child) end
			end
			for index, child in ipairs(kids) do
				local name = string.lower(tostring(child.inst.Name or ""))
				if child.h >= 8 and child.cls ~= "TextLabel" and not name:find("divider", 1, true) then
					report.checks = report.checks + 1
					if not onGrid(child.h) then
						table.insert(report.failures, string.format("row height %.2f is off the 4px grid: %s", child.h, child.path))
					end
				end
				if index > 1 and vertical then
					local previous = kids[index - 1]
					local gap = Layout.verticalGap(previous, child)
					report.checks = report.checks + 1
					if not onScale(gap) then
						table.insert(report.failures, string.format(
							"gap %.2f is not on the spacing scale between %s and %s",
							gap, previous.path, child.path
						))
					end
				end
			end
		end
	end

	-- Text must fit its box
	for _, entry in ipairs(entries) do
		if entry.visible ~= false and entry.cls == "TextLabel" and entry.w > 0 and type(entry.inst.Text) == "string" then
			local text = entry.inst.Text
			local truncate = entry.inst.TextTruncate
			local truncates = truncate ~= nil and tostring(truncate.Name or truncate) ~= "None"
			if text ~= "" and entry.inst.TextWrapped ~= true and not truncates then
				local size = tonumber(entry.inst.TextSize) or 14
				local measured = Mock.TextService:GetTextSize(text, size, entry.inst.Font, Vector2.new(0, 0))
				report.checks = report.checks + 1
				if measured.X > entry.w + 1 then
					table.insert(report.failures, string.format(
						"text overflows: %q needs %.1fpx in %.1fpx (%s)",
						text, measured.X, entry.w, entry.path
					))
				end
			end
		end
	end

	-- Tab selection indicator sits on the active tab
	local indicator = Layout.find(entries, function(entry)
		return entry.visible ~= false and string.lower(entry.path):find("indicator", 1, true) ~= nil
	end)
	local activeTab = Layout.byText(entries, "Home")
	if indicator and activeTab then
		local tabRow = activeTab.parent or activeTab
		report.checks = report.checks + 1
		if indicator.h >= indicator.w then
			local indicatorCenter = indicator.y + indicator.h / 2
			local tabCenter = tabRow.y + tabRow.h / 2
			if math.abs(indicatorCenter - tabCenter) > 3 then
				table.insert(report.failures, string.format(
					"tab indicator is %.1fpx off the active tab: %s / %s",
					math.abs(indicatorCenter - tabCenter), indicator.path, tabRow.path
				))
			end
		else
			local indicatorCenter = indicator.x + indicator.w / 2
			local tabCenter = tabRow.x + tabRow.w / 2
			if math.abs(indicatorCenter - tabCenter) > 3 then
				table.insert(report.failures, "tab indicator is not centered on the active tab: " .. indicator.path)
			end
		end
		if window then
			report.checks = report.checks + 1
			if indicator.x < window.x - 1 or indicator.x + indicator.w > window.x + window.w + 1 then
				table.insert(report.failures, "tab indicator is outside the window: " .. indicator.path)
			end
		end
	elseif not indicator then
		table.insert(report.failures, "no tab selection indicator found (name it Indicator)")
	end

	report.entries = #entries
	report.hits = hitTargets
	report.lists = listContainers
end

-- ---------------------------------------------------------------------------
-- Run
-- ---------------------------------------------------------------------------
local viewports = {
	{ 1280, 720 },
	{ 1920, 1080 },
	{ 2560, 1440 },
}

local totalChecks, totalFailures = 0, 0
local printedWarnings = false

-- Resolves every ScreenGui the library created (window, toasts, menus).
local function collectEntries()
	local entries = {}
	local seen = {}
	local function addScreen(screen)
		if not screen or seen[screen] then return end
		seen[screen] = true
		for _, entry in ipairs(Layout.rects(screen, Mock.viewport)) do
			table.insert(entries, entry)
		end
	end
	for _, parent in ipairs({ Mock.playerGui, Mock.coreGui }) do
		if parent then
			for _, child in ipairs(parent:GetChildren()) do
				if child.ClassName == "ScreenGui" then addScreen(child) end
			end
		end
	end
	addScreen(Mock.screenRoot())
	return entries
end

for _, viewport in ipairs(viewports) do
	local width, height = viewport[1], viewport[2]
	Mock.setViewport(width, height)
	local report = { vw = width, vh = height, checks = 0, failures = {}, api = {} }

	local ok, win = pcall(function() return buildWindow(report) end)
	Mock.settle(150)
	local entries = {}
	if ok then
		entries = collectEntries()
		if #entries > 0 then
			inspect(entries, report)
		else
			table.insert(report.failures, "library did not create any gui objects")
		end
	else
		table.insert(report.failures, "window build failed: " .. short(win))
	end

	print(string.format("== %dx%d", width, height))
	if report.window then
		print("window: " .. Layout.rectString(report.window))
	else
		print("window: none")
	end
	print(string.format("entries: %d, hit targets: %d, list containers: %d",
		report.entries or #entries, report.hits or 0, report.lists or 0))

	for _, message in ipairs(report.api) do
		print("API  " .. message)
	end
	local shown = 0
	for _, message in ipairs(report.failures) do
		if shown < 12 then print("FAIL " .. message) end
		shown = shown + 1
	end
	if shown > 12 then print(string.format("... %d more failures", shown - 12)) end
	if #report.failures == 0 and #report.api == 0 then
		print("result: PASS")
	else
		print(string.format("result: FAIL (%d failures, %d api)", #report.failures, #report.api))
	end

	if not printedWarnings and #Layout.warnings > 0 then
		printedWarnings = true
		local seen = {}
		for _, warning in ipairs(Layout.warnings) do
			if not seen[warning] then
				seen[warning] = true
				print("NOTE " .. warning)
			end
		end
	end

	totalChecks = totalChecks + report.checks
	totalFailures = totalFailures + #report.failures + #report.api
	if win then pcall(function() win:Destroy() end) end
	Layout.warnings = {}
end

print(string.format("LAYOUT: %d checks, %d failures", totalChecks, totalFailures))
if totalFailures > 0 then
	error("layout failures", 0)
end
