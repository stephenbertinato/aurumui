-- Instance helpers. Creation is explicit: properties are set before the
-- parent, so nothing is measured or laid out twice.
--
-- Colours are never passed as Color3 at call sites. A table can pass Role,
-- TextRole, PlaceholderRole, ImageRole or ScrollRole, and the binding is
-- registered with Paint so a theme swap repaints the instance in place.

local ROLE_PROPS = {
	Role = "BackgroundColor3",
	TextRole = "TextColor3",
	PlaceholderRole = "PlaceholderColor3",
	ImageRole = "ImageColor3",
	ScrollRole = "ScrollBarImageColor3",
}

local function New(class, props, parent)
	local instance = Instance.new(class)
	local bindings = nil
	if props then
		for key, value in next, props do
			local property = ROLE_PROPS[key]
			if property then
				bindings = bindings or {}
				table.insert(bindings, { prop = property, role = value })
			else
				instance[key] = value
			end
		end
	end
	if parent then
		instance.Parent = parent
	end
	if bindings then
		for _, entry in ipairs(bindings) do
			Paint.bind(instance, entry.prop, entry.role)
		end
	end
	return instance
end

local function Corner(instance, radius)
	return New("UICorner", { CornerRadius = UDim.new(0, radius) }, instance)
end

-- `color` is a palette role string, or a Color3 for a fixed color (the white
-- colour-picker cursor, for example).
local function Stroke(instance, color, thickness, transparency)
	local stroke = New("UIStroke", {
		Thickness = thickness,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
	}, instance)
	if type(color) == "string" then
		Paint.bind(stroke, "Color", color)
	else
		stroke.Color = color
	end
	return stroke
end

local function Pad(instance, top, right, bottom, left)
	return New("UIPadding", {
		PaddingTop = UDim.new(0, top),
		PaddingRight = UDim.new(0, right or top),
		PaddingBottom = UDim.new(0, bottom or top),
		PaddingLeft = UDim.new(0, left or right or top),
	}, instance)
end

local function Stack(parent, padding, horizontal)
	return New("UIListLayout", {
		Padding = UDim.new(0, padding or 0),
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, parent)
end

-- A text label with the library's defaults: no background, one line,
-- truncated rather than allowed to spill, vertically centred.
local function Label(parent, props)
	local role = props.TextRole or "text"
	local explicit = props.TextColor3
	local defaults = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = Theme.Font.body,
		TextColor3 = explicit or Theme.Color[role],
		TextSize = Theme.Type.body,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}
	for key, value in next, props do
		if key ~= "TextRole" then
			defaults[key] = value
		end
	end
	local label = New("TextLabel", defaults, parent)
	if not explicit then
		Paint.bind(label, "TextColor3", role)
	end
	return label
end

local function Button(parent, props)
	local role = props.TextRole or "text"
	local explicit = props.TextColor3
	local defaults = {
		AutoButtonColor = false,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		Font = Theme.Font.body,
		Text = "",
		TextSize = Theme.Type.body,
		TextColor3 = explicit or Theme.Color[role],
		Selectable = false,
	}
	for key, value in next, props do
		if key ~= "TextRole" then
			defaults[key] = value
		end
	end
	local button = New("TextButton", defaults, parent)
	if not explicit then
		Paint.bind(button, "TextColor3", role)
	end
	return button
end
