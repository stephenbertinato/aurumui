-- Instance helpers. Creation is explicit: properties are set before the
-- parent, so nothing is measured or laid out twice.

local function New(class, props, parent)
	local instance = Instance.new(class)
	if props then
		for key, value in next, props do
			instance[key] = value
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function Corner(instance, radius)
	return New("UICorner", { CornerRadius = UDim.new(0, radius) }, instance)
end

local function Stroke(instance, color, thickness, transparency)
	return New("UIStroke", {
		Color = color,
		Thickness = thickness,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
	}, instance)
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
	local defaults = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = Theme.Font.body,
		TextColor3 = Theme.Color.text,
		TextSize = Theme.Type.body,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}
	for key, value in next, props do
		defaults[key] = value
	end
	return New("TextLabel", defaults, parent)
end

local function Button(parent, props)
	local defaults = {
		AutoButtonColor = false,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		Font = Theme.Font.body,
		Text = "",
		TextSize = Theme.Type.body,
		TextColor3 = Theme.Color.text,
		Selectable = false,
	}
	for key, value in next, props do
		defaults[key] = value
	end
	return New("TextButton", defaults, parent)
end

