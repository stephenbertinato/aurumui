-- Slider. Drag the track, click to jump, or type the value into the field.
-- The readout is live while dragging; typing commits on Enter or focus loss.

local SliderControl = {}

function SliderControl.create(section, opts)
	opts = opts or {}
	local minimum = tonumber(opts.min) or 0
	local maximum = tonumber(opts.max) or 100
	if maximum <= minimum then
		maximum = minimum + 1
	end
	local step = tonumber(opts.step) or 0
	local value = Util.clamp(tonumber(opts.default) or minimum, minimum, maximum)
	local dragging = false
	local editing = false

	local function format()
		if type(opts.format) == "function" then
			return opts.format(value)
		end
		local decimals = 0
		if step > 0 and step < 1 then
			decimals = 2
		end
		return Util.formatNumber(value, decimals) .. (opts.suffix or "")
	end

	local function quantize(input)
		local nextValue = Util.clamp(input, minimum, maximum)
		if step > 0 then
			nextValue = minimum + Util.round((nextValue - minimum) / step) * step
			nextValue = Util.clamp(nextValue, minimum, maximum)
		end
		return nextValue
	end

	return section:_place(Theme.Size.rowTall, "Slider", function(row, self)
		local label = Label(row, {
			Name = "Label",
			Text = opts.text or "Slider",
			TextSize = Theme.Type.body,
			Size = UDim2.new(1, -(Theme.Size.control + Theme.Space.lg), 0, Theme.Line.section),
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(0, Theme.Space.xs),
		})
		label.TextYAlignment = Enum.TextYAlignment.Center
		label.Size = UDim2.new(1, -(Theme.Size.control + Theme.Space.lg), 0, Theme.Line.section)
		label.Position = UDim2.fromOffset(0, Theme.Space.xs)

		local readout = New("TextBox", {
			Name = "Readout",
			BackgroundColor3 = Theme.Color.bg3,
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			Text = format(),
			TextSize = Theme.Type.muted,
			Font = Theme.Font.muted,
			TextColor3 = Theme.Color.text,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			ClearTextOnFocus = false,
			MultiLine = false,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.fromOffset(Theme.Size.keycap * 2, Theme.Size.keycap),
		}, row)
		Corner(readout, Theme.Radius.control)
		local readoutStroke = Stroke(readout, Theme.Color.line, Theme.Size.hairline, 0.4)

		local track = New("Frame", {
			Name = "Track",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 1, -Theme.Size.track),
			Size = UDim2.new(1, 0, 0, Theme.Size.track),
		}, row)

		local rail = New("Frame", {
			Name = "Rail",
			BackgroundColor3 = Theme.Color.bg3,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 0.5, -Theme.Size.sliderTrack / 2),
			Size = UDim2.new(1, 0, 0, Theme.Size.sliderTrack),
		}, track)
		Corner(rail, Theme.Radius.pill)
		local fill = New("Frame", {
			Name = "Fill",
			BackgroundColor3 = Theme.Color.accent,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 0, 1, 0),
		}, rail)
		Corner(fill, Theme.Radius.pill)
		local knob = New("Frame", {
			Name = "Knob",
			BackgroundColor3 = Theme.Color.text,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.fromOffset(Theme.Size.sliderKnob, Theme.Size.sliderKnob),
			ZIndex = 2,
		}, track)
		Corner(knob, Theme.Radius.pill)
		Stroke(knob, Theme.Color.bg0, Theme.Size.hairline, 0.2)

		-- The click target covers the track band only, and sits above the knob.
		local hit = Button(row, {
			Name = "TrackHit",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, Theme.Size.track),
			Position = UDim2.new(0, 0, 1, -Theme.Size.track),
			Active = true,
			Selectable = true,
			ZIndex = 3,
		})
		Corner(hit, Theme.Radius.pill)

		local function ratio()
			return (value - minimum) / (maximum - minimum)
		end

		local function render(animate)
			local alpha = ratio()
			if animate then
				Anim.to(self:Key("fill"), fill, "Size", UDim2.new(alpha, 0, 1, 0), Theme.Motion.hover, "out")
				Anim.spring(self:Key("knob"), knob, "Position", UDim2.new(alpha, 0, 0.5, 0), Theme.Motion.knob)
			else
				fill.Size = UDim2.new(alpha, 0, 1, 0)
				knob.Position = UDim2.new(alpha, 0, 0.5, 0)
			end
			if not editing then
				readout.Text = format()
			end
		end

		local function apply(nextValue, animate, emit)
			local quantized = quantize(nextValue)
			if quantized == value and emit then
				return
			end
			value = quantized
			render(animate)
			if emit ~= false then
				self:_emit(value)
				if type(opts.onChanged) == "function" then
					pcall(opts.onChanged, value)
				end
			end
		end

		local function commitText()
			local parsed = tonumber(Util.trim(readout.Text))
			editing = false
			if parsed then
				apply(parsed, true, true)
			end
			readout.Text = format()
			readout.TextColor3 = Theme.Color.text
			readoutStroke.Transparency = 0.4
		end

		local function trackFromPointer()
			local mouse = Util.service("UserInputService"):GetMouseLocation()
			local absolute = track.AbsolutePosition
			local width = track.AbsoluteSize.X
			if width <= 0 then
				return
			end
			apply(minimum + ((mouse.X - absolute.X) / width) * (maximum - minimum), false, true)
		end

		self:Track(hit.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				trackFromPointer()
			end
		end)
		self:Track(Util.service("UserInputService").InputChanged, function(input)
			if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
				trackFromPointer()
			end
		end)
		self:Track(Util.service("UserInputService").InputEnded, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
		self:Track(hit.MouseEnter, function()
			knob.Size = UDim2.fromOffset(Theme.Size.sliderKnob + Theme.Space.xs, Theme.Size.sliderKnob + Theme.Space.xs)
		end)
		self:Track(hit.MouseLeave, function()
			knob.Size = UDim2.fromOffset(Theme.Size.sliderKnob, Theme.Size.sliderKnob)
		end)
		self:Track(readout.Focused, function()
			editing = true
			readoutStroke.Color = Theme.Color.accent
			readoutStroke.Transparency = 0
			readout.Text = Util.formatNumber(value, 0)
			readout:CaptureFocus()
		end)
		self:Track(readout.FocusLost, commitText)

		self._set = function(_, nextValue)
			local parsed = tonumber(nextValue)
			if parsed == nil then
				return
			end
			apply(parsed, true, true)
		end
		self._get = function()
			return value
		end
		self._render = render
		render(false)
	end)
end
