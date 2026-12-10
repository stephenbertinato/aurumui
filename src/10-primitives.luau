-- Primitives: Label, Paragraph, Divider, Badge, Progress, Empty, Loading,
-- Search and Tooltip. They share the section row grid with the controls.

local Primitives = {}

function Primitives.Label(section, opts)
	opts = opts or {}
	local value = tostring(opts.text or "")
	return section:_place(Theme.Size.labelRow, "Label", function(row, component)
		local label = Label(row, {
			Name = "Text",
			Text = value,
			TextSize = opts.size or Theme.Type.body,
			TextColor3 = opts.color or Theme.Color[opts.tone or "text"] or Theme.Color.text,
			Font = opts.font or (opts.muted and Theme.Font.muted or Theme.Font.body),
			Size = UDim2.new(1, 0, 1, 0),
		})
		component._set = function(self, nextValue)
			value = tostring(nextValue or "")
			label.Text = value
			self:_emit(value)
		end
		component._get = function()
			return value
		end
	end)
end

function Primitives.Paragraph(section, opts)
	opts = opts or {}
	local value = tostring(opts.text or "")
	return section:_place(Theme.Size.paragraph, "Paragraph", function(row, component)
		local label = Label(row, {
			Name = "Text",
			Text = value,
			TextSize = Theme.Type.muted,
			TextColor3 = Theme.Color.muted,
			Font = Theme.Font.muted,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(1, 0, 1, 0),
		})
		component._set = function(self, nextValue)
			value = tostring(nextValue or "")
			label.Text = value
			self:_emit(value)
		end
		component._get = function()
			return value
		end
	end)
end

function Primitives.Divider(section)
	return section:_place(Theme.Space.xs, "Divider", function(row, component)
		New("Frame", {
			Name = "Divider",
			BackgroundColor3 = Theme.Color.lineSoft,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.new(1, 0, 0, Theme.Size.hairline),
		}, row)
		component._get = function()
			return nil
		end
	end)
end

local function toneColor(tone)
	if tone == "success" or tone == "warning" or tone == "danger" or tone == "accent" then
		return Theme.Color[tone]
	end
	return Theme.Color.muted
end

function Primitives.Badge(section, opts)
	opts = opts or {}
	local value = tostring(opts.text or "Badge")
	local tone = opts.tone or "neutral"

	return section:_place(
		Theme.Space.xxl - Theme.Space.xs,
		"Badge",
		function(row, component)
			Label(row, {
				Name = "Label",
				Text = opts.label or "",
				TextSize = Theme.Type.body,
				Size = UDim2.new(1, -(Theme.Size.control + Theme.Space.lg), 0, Theme.Space.xl),
				TextYAlignment = Enum.TextYAlignment.Center,
			})
			local pill = New("Frame", {
				Name = "Pill",
				BackgroundColor3 = Theme.Color.bg3,
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(0, Theme.Size.badge),
				Position = UDim2.new(1, 0, 0, (Theme.Space.xxl - Theme.Space.xs - Theme.Size.badge) / 2),
			}, row)
			Corner(pill, Theme.Radius.pill)
			pill.AnchorPoint = Vector2.new(1, 0)
			Stroke(pill, Theme.Color.line, Theme.Size.hairline, 0.4)

			local dot = New("Frame", {
				Name = "Tone",
				BackgroundColor3 = toneColor(tone),
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(Theme.Space.sm - Theme.Space.xs, Theme.Space.sm - Theme.Space.xs),
				Position = UDim2.new(0, Theme.Space.sm, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
			}, pill)
			Corner(dot, Theme.Radius.pill)
			local pillLabel = Label(pill, {
				Name = "Text",
				Text = value,
				TextSize = Theme.Type.muted,
				Font = Theme.Font.muted,
				TextColor3 = toneColor(tone),
				Position = UDim2.fromOffset(Theme.Space.sm + Theme.Space.sm, 0),
				Size = UDim2.new(1, -(Theme.Space.sm * 3), 1, 0),
			})

			local function measure()
				local width = Util.measure(value, Theme.Type.muted, Theme.Font.muted).X
				pill.Size = UDim2.fromOffset(math.ceil(width) + Theme.Space.sm * 3, Theme.Size.badge)
			end
			measure()

			component._set = function(self, nextValue)
				value = tostring(nextValue or "")
				pillLabel.Text = value
				measure()
				self:_emit(value)
			end
			component._get = function()
				return value
			end
			component.SetTone = function(_, nextTone)
				tone = nextTone or "neutral"
				dot.BackgroundColor3 = toneColor(tone)
				pillLabel.TextColor3 = toneColor(tone)
			end
		end
	)
end

function Primitives.Progress(section, opts)
	opts = opts or {}
	local value = Util.clamp(tonumber(opts.value) or 0, 0, 1)
	local labelText = tostring(opts.text or "Progress")
	local component

	local function formatText()
		local percent = math.floor(value * 100 + 0.5)
		if opts.format then
			return opts.format(value, percent)
		end
		return percent .. "%"
	end

	component = section:_place(Theme.Size.progress, "Progress", function(row, self)
		Label(row, {
			Name = "Label",
			Text = labelText,
			TextSize = Theme.Type.body,
			Size = UDim2.new(1, -Theme.Space.xxl * 3, 0, Theme.Line.body),
		})
		local amount = Label(row, {
			Name = "Value",
			Text = formatText(),
			TextSize = Theme.Type.muted,
			Font = Theme.Font.muted,
			TextColor3 = Theme.Color.muted,
			TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.new(1, -Theme.Space.xxl * 3, 0, 0),
			Size = UDim2.fromOffset(Theme.Space.xxl * 3, Theme.Line.body),
		})
		local track = New("Frame", {
			Name = "Track",
			BackgroundColor3 = Theme.Color.bg3,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, Theme.Space.xl + Theme.Space.sm),
			Size = UDim2.new(1, 0, 0, Theme.Size.progressBar),
			ClipsDescendants = true,
		}, row)
		Corner(track, Theme.Radius.pill)
		local fill = New("Frame", {
			Name = "Fill",
			BackgroundColor3 = Theme.Color.accent,
			BorderSizePixel = 0,
			Size = UDim2.new(value, 0, 1, 0),
		}, track)
		Corner(fill, Theme.Radius.pill)

		local function apply(nextValue, animate)
			value = Util.clamp(tonumber(nextValue) or 0, 0, 1)
			amount.Text = formatText()
			if animate then
				Anim.to(self:Key("fill"), fill, "Size", UDim2.new(value, 0, 1, 0), Theme.Motion.hover, "out")
			else
				fill.Size = UDim2.new(value, 0, 1, 0)
			end
			self:_emit(value)
		end
		self._set = function(_, nextValue)
			apply(nextValue, true)
		end
		self._get = function()
			return value
		end
		self._apply = apply
		amount.Text = formatText()
	end)
	return component
end

function Primitives.Empty(section, opts)
	opts = opts or {}
	local title = tostring(opts.title or "Nothing here")
	local text = tostring(opts.text or "")

	return section:_place(Theme.Size.empty, "Empty", function(row, component)
		local box = New("Frame", {
			Name = "EmptyBox",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, 0),
		}, row)
		local icon = Icon(box, "info", Theme.Color.muted, Theme.Size.iconBox)
		icon.root.Position = UDim2.new(0.5, -Theme.Size.iconBox / 2, 0, Theme.Space.sm)
		local titleLabel = Label(box, {
			Name = "Title",
			Text = title,
			TextSize = Theme.Type.body,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(0, Theme.Space.xxl + Theme.Space.sm),
			Size = UDim2.new(1, 0, 0, Theme.Line.body),
		})
		local textLabel = Label(box, {
			Name = "Text",
			Text = text,
			TextSize = Theme.Type.muted,
			Font = Theme.Font.muted,
			TextColor3 = Theme.Color.muted,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(0, Theme.Space.xxl + Theme.Space.sm + Theme.Line.body + Theme.Space.xs),
			Size = UDim2.new(1, 0, 0, Theme.Line.muted),
		})
		component._set = function(self, nextTitle)
			title = tostring(nextTitle or "")
			titleLabel.Text = title
			self:_emit(title)
		end
		component._get = function()
			return title
		end
		component._setText = function(nextText)
			text = tostring(nextText or "")
			textLabel.Text = text
		end
	end)
end

function Primitives.Loading(section, opts)
	opts = opts or {}
	local labelText = tostring(opts.text or "Loading")
	local running = true
	local component

	component = section:_place(Theme.Size.loadingRow, "Loading", function(row, self)
		Label(row, {
			Name = "Label",
			Text = labelText,
			TextSize = Theme.Type.muted,
			Font = Theme.Font.muted,
			TextColor3 = Theme.Color.muted,
			Size = UDim2.new(1, 0, 0, Theme.Line.body),
		})
		local track = New("Frame", {
			Name = "Track",
			BackgroundColor3 = Theme.Color.bg3,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, Theme.Line.body + Theme.Space.sm),
			Size = UDim2.new(1, 0, 0, Theme.Size.indicator),
			ClipsDescendants = true,
		}, row)
		Corner(track, Theme.Radius.pill)
		local fill = New("Frame", {
			Name = "Sweep",
			BackgroundColor3 = Theme.Color.accent,
			BorderSizePixel = 0,
			Size = UDim2.new(0.4, 0, 1, 0),
			Position = UDim2.new(-0.4, 0, 0, 0),
		}, track)
		Corner(fill, Theme.Radius.pill)

		local function loop()
			if not running then
				return
			end
			fill.Position = UDim2.new(-0.4, 0, 0, 0)
			Anim.to(self:Key("sweep"), fill, "Position", UDim2.new(0.6, 0, 0, 0), 0.9, "inOut", loop)
		end

		self._set = function(_, nextText)
			labelText = tostring(nextText or "")
			row:FindFirstChild("Label").Text = labelText
			self:_emit(labelText)
		end
		self._get = function()
			return labelText
		end
		self._start = function()
			running = true
			loop()
		end
		self._onDestroy = function()
			running = false
		end
		loop()
	end)
	return component
end

function Primitives.Tooltip(section, opts)
	opts = opts or {}
	local text = tostring(opts.text or "")
	local labelText = tostring(opts.label or "Details")

	local component = section:_place(Theme.Size.field, "Tooltip", function(row, self)
		local label = Label(row, {
			Name = "Label",
			Text = labelText,
			TextSize = Theme.Type.body,
			Size = UDim2.new(1, -(Theme.Size.iconBox + Theme.Space.sm), 0, Theme.Size.field),
		})
		local icon = Icon(row, "info", Theme.Color.muted, Theme.Size.iconBox)
		icon.root.Position = UDim2.new(1, -Theme.Size.iconBox, 0, (Theme.Size.field - Theme.Size.iconBox) / 2)

		self._set = function(_, nextText)
			text = tostring(nextText or "")
			self:SetTooltip(text)
			self:_emit(text)
		end
		self._get = function()
			return text
		end
		label.MouseEnter:Connect(function()
			icon.tint(Theme.Color.text)
		end)
		label.MouseLeave:Connect(function()
			icon.tint(Theme.Color.muted)
		end)
	end)
	component:SetTooltip(text)
	return component
end

function Primitives.Search(section, opts)
	opts = opts or {}
	local query = tostring(opts.default or "")
	local component

	component = section:_place(Theme.Size.field, "Search", function(row, self)
		local field, stroke = Row.field(row, { name = "SearchField" })
		field.Size = UDim2.new(1, 0, 1, 0)
		local searchIcon = Icon(field, "search", Theme.Color.muted, Theme.Size.iconBox)
		searchIcon.root.Position = UDim2.fromOffset(0, (Theme.Size.field - Theme.Size.iconBox) / 2)

		local box = New("TextBox", {
			Name = "Input",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = query,
			PlaceholderText = opts.placeholder or "Search",
			PlaceholderColor3 = Theme.Color.muted,
			TextColor3 = Theme.Color.text,
			TextSize = Theme.Type.body,
			Font = Theme.Font.body,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			ClearTextOnFocus = false,
			MultiLine = false,
			Position = UDim2.fromOffset(Theme.Size.iconBox + Theme.Space.sm, 0),
			Size = UDim2.new(1, -(Theme.Size.iconBox + Theme.Space.sm + Theme.Size.close), 1, 0),
		}, field)

		local clear = Button(field, {
			Name = "Clear",
			Size = UDim2.fromOffset(Theme.Size.close, Theme.Size.field),
			Position = UDim2.new(1, -Theme.Size.close, 0, 0),
			Visible = #query > 0,
		})
		local clearIcon = Icon(clear, "close", Theme.Color.muted, Theme.Size.iconBox - Theme.Space.xs)
		clearIcon.root.Position = UDim2.fromOffset((Theme.Size.close - (Theme.Size.iconBox - Theme.Space.xs)) / 2, (Theme.Size.field - (Theme.Size.iconBox - Theme.Space.xs)) / 2)

		local function apply(nextQuery, emit)
			query = tostring(nextQuery or "")
			box.Text = query
			clear.Visible = #query > 0
			if emit then
				self:_emit(query)
			end
		end

		self:Track(box:GetPropertyChangedSignal("Text"), function()
			if query ~= box.Text then
				apply(box.Text, true)
			end
		end)
		self:Track(box.Focused, function()
			stroke.Color = Theme.Color.accent
			Anim.to(self:Key("focus"), stroke, "Transparency", 0, Theme.Motion.hover, "out")
		end)
		self:Track(box.FocusLost, function()
			stroke.Color = Theme.Color.line
		end)
		self:Track(clear.Activated, function()
			apply("", true)
			box:CaptureFocus()
		end)

		self._set = function(_, nextQuery)
			apply(nextQuery, false)
		end
		self._get = function()
			return query
		end
		self._box = box
	end)
	return component
end

