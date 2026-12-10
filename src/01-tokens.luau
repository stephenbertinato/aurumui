-- Design tokens.
--
-- Every number that decides a size, a gap or a duration lives in this file.
-- Nothing else in the library is allowed to hold a hardcoded pixel value.
-- tools/check.mjs enforces that rule.

local Theme = {}

-- Motion -------------------------------------------------------------------
-- One table. Every duration is in seconds. Springs are critically damped
-- unless damping is below 1 on purpose (the tab indicator has a little life).
Theme.Motion = {
	hover = 0.10,
	press = 0.08,
	open = 0.18,
	close = 0.14,
	dropdown = 0.12,
	toast = 0.20,
	tooltip = 0.10,
	toastLife = 4.0,
	spring = { stiffness = 900, damping = 1.00, mass = 1 },
	panel = { stiffness = 420, damping = 1.00, mass = 1 },
	indicator = { stiffness = 520, damping = 0.90, mass = 1 },
	knob = { stiffness = 700, damping = 1.00, mass = 1 },
	epsilon = 0.35,
}

-- Themes ------------------------------------------------------------------
-- Components read ROLES from Theme.Color. Raw hex values exist only in the
-- theme definitions below, and tools/contrast.luau checks every theme.
Theme.ThemeNames = { "dark", "light", "ember" }
Theme.Name = "dark"

-- Every theme must define every role. The gate and the theme test both check
-- this list, so a missing role fails the build instead of painting magenta.
Theme.Roles = {
	"window", "sidebar", "card", "panel", "control", "field",
	"line", "lineStrong", "lineSoft",
	"text", "muted", "placeholder",
	"accent", "onAccent", "success", "warning", "danger",
}

Theme.Definitions = {
	dark = {
		window = "0E1013",
		sidebar = "13161A",
		card = "181C21",
		panel = "13161A",
		control = "20252B",
		field = "20252B",
		line = "2A3038",
		lineStrong = "3A434D",
		lineSoft = "23282F",
		text = "E9EBEE",
		muted = "A0A8B3",
		placeholder = "8C95A2",
		accent = "D6A44C",
		onAccent = "0E1013",
		success = "55B77F",
		warning = "DDA34C",
		danger = "E2776E",
	},
	light = {
		window = "F5F6F8",
		sidebar = "ECEFF3",
		card = "FFFFFF",
		panel = "ECEFF3",
		control = "E7EBF0",
		field = "F2F4F7",
		line = "D2D8E0",
		lineStrong = "B9C2CD",
		lineSoft = "E4E8EE",
		text = "16191E",
		muted = "5C6572",
		placeholder = "5F6874",
		accent = "8A610F",
		onAccent = "FFFFFF",
		success = "256B43",
		warning = "8C5A00",
		danger = "B03A2F",
	},
	ember = {
		window = "14100D",
		sidebar = "1A1512",
		card = "201A16",
		panel = "1A1512",
		control = "28211B",
		field = "28211B",
		line = "3A2F26",
		lineStrong = "4A3C31",
		lineSoft = "2B231D",
		text = "F3ECE4",
		muted = "B4A69A",
		placeholder = "A09386",
		accent = "E08B5A",
		onAccent = "1A120C",
		success = "74C08F",
		warning = "E5B45F",
		danger = "EF8479",
	},
}

local function hexColor(value)
	return Color3.fromRGB(
		tonumber(value:sub(1, 2), 16),
		tonumber(value:sub(3, 4), 16),
		tonumber(value:sub(5, 6), 16)
	)
end

Theme.Color = {}

local built = {}

local function buildTheme(definition)
	local colors = {}
	for _, role in ipairs(Theme.Roles) do
		local hex = definition[role]
		if type(hex) ~= "string" then
			warn("[AurumUI] theme is missing the role: " .. role)
		else
			colors[role] = hexColor(hex)
		end
	end
	-- Derived fills stay inside the active theme. Never new hex values.
	colors.hover = colors.control:Lerp(colors.text, 0.07)
	colors.press = colors.control:Lerp(colors.text, 0.12)
	colors.white = Color3.new(1, 1, 1)
	colors.black = Color3.new(0, 0, 0)
	colors.transparent = Color3.fromRGB(0, 0, 0)
	return colors
end

-- The one function that swaps a theme. Paint.refresh() repaints every live
-- instance that registered a role, so windows are never rebuilt.
function Theme.apply(name)
	if Theme.Definitions[name] == nil then
		return false, "unknown theme"
	end
	if built[name] == nil then
		built[name] = buildTheme(Theme.Definitions[name])
	end
	local colors = built[name]
	for key in pairs(Theme.Color) do
		Theme.Color[key] = nil
	end
	for key, value in pairs(colors) do
		Theme.Color[key] = value
	end
	Theme.Name = name
	if Paint then
		Paint.refresh()
	end
	return true
end

-- Colours for one theme without switching to it. Used by the audit and gate.
function Theme.colorsFor(name)
	if Theme.Definitions[name] == nil then
		return nil
	end
	if built[name] == nil then
		built[name] = buildTheme(Theme.Definitions[name])
	end
	return built[name]
end

Theme.apply("dark")

-- Spacing ------------------------------------------------------------------
-- The only gaps and paddings the library may use.
Theme.Space = {
	xs = 4,
	sm = 8,
	md = 12,
	lg = 16,
	xl = 24,
	xxl = 32,
}

-- Type ---------------------------------------------------------------------
-- Four sizes, four roles. Sentence case everywhere.
Theme.Type = {
	title = 20,
	section = 14,
	body = 13,
	muted = 12,
}

Theme.Line = {
	title = 24,
	section = 20,
	body = 20,
	muted = 16,
}

-- The only spectrum in the library. Used by the color picker's hue strip;
-- it is not part of the interface palette.
Theme.Spectrum = {
	Color3.fromHSV(0.00, 1, 1),
	Color3.fromHSV(1 / 6, 1, 1),
	Color3.fromHSV(2 / 6, 1, 1),
	Color3.fromHSV(3 / 6, 1, 1),
	Color3.fromHSV(4 / 6, 1, 1),
	Color3.fromHSV(5 / 6, 1, 1),
}

Theme.Font = {
	title = Enum.Font.GothamBold,
	section = Enum.Font.GothamMedium,
	body = Enum.Font.Gotham,
	muted = Enum.Font.Gotham,
}

-- Radii --------------------------------------------------------------------
-- Small, consistent, role-based. No 24px pills on rectangles.
Theme.Radius = {
	inner = 4,
	control = 6,
	panel = 8,
	pill = 999,
}

-- Metrics ------------------------------------------------------------------
-- Every value is a multiple of 4, except line weights (hairline, indicator,
-- icon stroke, scrollbar) which are deliberate thin lines.
Theme.Size = {
	hairline = 1,
	indicator = 2,
	iconStroke = 2,
	scrollbar = 4,

	titlebar = 48,
	brand = 64,
	sidebar = 192,
	tabRow = 32,
	tabInset = 12,
	tabIcon = 16,
	tabIconGap = 8,
	tabIndicatorInset = 8,

	pagePad = 24,
	pageHeader = 44,
	pageGap = 16,

	cardPad = 16,
	cardHeader = 20,
	cardGap = 12,
	sectionNote = 96,
	cardRadius = 8,

	row = 36,
	rowTall = 52,
	rowGap = 8,
	control = 200,
	field = 32,
	fieldPad = 8,
	button = 32,
	iconButton = 28,
	iconBox = 16,
	iconGap = 8,

	toggleW = 36,
	toggleH = 20,
	knob = 16,
	knobInset = 2,
	track = 20,
	sliderTrack = 4,
	sliderKnob = 12,

	dropdownRow = 32,
	dropdownMax = 200,
	dropdownPad = 4,

	swatch = 24,
	tableHeader = 28,
	tableRow = 32,
	tableMax = 200,

	badge = 20,
	badgePad = 8,
	progress = 48,
	progressBar = 4,

	toast = 72,
	toastW = 320,
	overlayPad = 24,
	modalW = 400,
	modalPad = 24,
	modalButton = 96,
	menuW = 200,
	menuRow = 32,
	menuPad = 4,
	tooltip = 28,
	tooltipMax = 280,

	empty = 96,
	loadingRow = 40,
	paragraph = 40,
	labelRow = 20,

	close = 24,
	grip = 12,
	windowRadius = 8,
	windowMinW = 640,
	windowMinH = 440,
	windowMaxW = 1180,
	windowMaxH = 800,
	windowW = 880,
	windowH = 580,
	keycap = 24,
	keypad = 8,
	modalMin = 200,
	pickerSquare = 120,
	pickerHue = 12,
}

-- Text colors on the neutral ramp. Used for contrast auditing and for the
-- documented rule that a label never borrows a fill color.
Theme.TextPairs = {
	{ name = "body on window", fg = "text", bg = "window", min = 4.5 },
	{ name = "body on sidebar", fg = "text", bg = "sidebar", min = 4.5 },
	{ name = "body on card", fg = "text", bg = "card", min = 4.5 },
	{ name = "body on control", fg = "text", bg = "control", min = 4.5 },
	{ name = "muted on window", fg = "muted", bg = "window", min = 4.5 },
	{ name = "muted on sidebar", fg = "muted", bg = "sidebar", min = 4.5 },
	{ name = "muted on card", fg = "muted", bg = "card", min = 4.5 },
	{ name = "muted on control", fg = "muted", bg = "control", min = 4.5 },
	{ name = "muted on field", fg = "muted", bg = "field", min = 4.5 },
	{ name = "placeholder on field", fg = "placeholder", bg = "field", min = 4.5 },
	{ name = "accent label on card", fg = "accent", bg = "card", min = 4.5 },
	{ name = "accent on control", fg = "accent", bg = "control", min = 4.5 },
	{ name = "success on card", fg = "success", bg = "card", min = 4.5 },
	{ name = "warning on card", fg = "warning", bg = "card", min = 4.5 },
	{ name = "danger on card", fg = "danger", bg = "card", min = 4.5 },
	{ name = "label on accent fill", fg = "onAccent", bg = "accent", min = 4.5 },
}
