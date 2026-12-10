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

-- Palette ------------------------------------------------------------------
-- The only hex strings in the library. One neutral ramp (four steps), one
-- accent, and semantic colors used only for state.
Theme.Hex = {
	bg0 = "0E1013",
	bg1 = "13161A",
	bg2 = "181C21",
	bg3 = "20252B",
	line = "2A3038",
	lineSoft = "23282F",
	text = "E9EBEE",
	muted = "A0A8B3",
	accent = "D6A44C",
	onAccent = "0E1013",
	success = "55B77F",
	warning = "DDA34C",
	danger = "E2776E",
}

local function hexColor(value)
	return Color3.fromRGB(
		tonumber(value:sub(1, 2), 16),
		tonumber(value:sub(3, 4), 16),
		tonumber(value:sub(5, 6), 16)
	)
end

Theme.Color = {
	bg0 = hexColor(Theme.Hex.bg0),
	bg1 = hexColor(Theme.Hex.bg1),
	bg2 = hexColor(Theme.Hex.bg2),
	bg3 = hexColor(Theme.Hex.bg3),
	line = hexColor(Theme.Hex.line),
	lineSoft = hexColor(Theme.Hex.lineSoft),
	text = hexColor(Theme.Hex.text),
	muted = hexColor(Theme.Hex.muted),
	accent = hexColor(Theme.Hex.accent),
	onAccent = hexColor(Theme.Hex.onAccent),
	success = hexColor(Theme.Hex.success),
	warning = hexColor(Theme.Hex.warning),
	danger = hexColor(Theme.Hex.danger),
	white = Color3.new(1, 1, 1),
	black = Color3.new(0, 0, 0),
	transparent = Color3.fromRGB(0, 0, 0),
}

-- Derived fills. Mixed at load, never written as new hex values.
Theme.Color.hover = Theme.Color.bg3:Lerp(Theme.Color.text, 0.07)
Theme.Color.press = Theme.Color.bg3:Lerp(Theme.Color.text, 0.12)
Theme.Color.field = Theme.Color.bg3
Theme.Color.panel = Theme.Color.bg1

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
	{ name = "body on window", fg = "text", bg = "bg0", min = 4.5 },
	{ name = "body on sidebar", fg = "text", bg = "bg1", min = 4.5 },
	{ name = "body on card", fg = "text", bg = "bg2", min = 4.5 },
	{ name = "body on control", fg = "text", bg = "bg3", min = 4.5 },
	{ name = "muted on window", fg = "muted", bg = "bg0", min = 4.5 },
	{ name = "muted on sidebar", fg = "muted", bg = "bg1", min = 4.5 },
	{ name = "muted on card", fg = "muted", bg = "bg2", min = 4.5 },
	{ name = "muted on control", fg = "muted", bg = "bg3", min = 4.5 },
	{ name = "accent label on card", fg = "accent", bg = "bg2", min = 4.5 },
	{ name = "success on card", fg = "success", bg = "bg2", min = 4.5 },
	{ name = "warning on card", fg = "warning", bg = "bg2", min = 4.5 },
	{ name = "danger on card", fg = "danger", bg = "bg2", min = 4.5 },
	{ name = "label on accent fill", fg = "onAccent", bg = "accent", min = 4.5 },
}
