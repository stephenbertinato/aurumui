-- Toggle. The knob is a spring; the track changes color without moving.

local ToggleControl = {}

function ToggleControl.create(section, opts)
	opts = opts or {}
	local value = opts.default == true
	local height = (type(opts.description) == "string" and opts.description ~= "") and Theme.Size.rowTall or Theme.Size.row

	return section:_place(height, "Toggle", function(row, self)
		local switchWidth = Theme.Size.toggleW
		local control = New("Frame", {
			Name = "ToggleControl",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.new(1, -switchWidth, 0, (height - Theme.Size.toggleH) / 2),
			Size = UDim2.fromOffset(switchWidth, Theme.Size.toggleH),
		}, row)

		local track = Button(control, {
			Name = "Track",
			Role = "control",
			BackgroundTransparency = 0,
			Size = UDim2.fromOffset(switchWidth, Theme.Size.toggleH),
			AutoButtonColor = false,
			Selectable = true,
		})
		Corner(track, Theme.Radius.pill)
		local stroke = Stroke(track, "line", Theme.Size.hairline, value and 1 or 0.2)

		local knob = New("Frame", {
			Name = "Knob",
			Role = "text",
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(value and (switchWidth - Theme.Size.knob - Theme.Size.knobInset) or Theme.Size.knobInset, Theme.Size.knobInset),
			Size = UDim2.fromOffset(Theme.Size.knob, Theme.Size.knob),
		}, track)
		Corner(knob, Theme.Radius.pill)
		Paint.bind(track, "BackgroundColor3", function()
			return value and "accent" or "control"
		end)
		Paint.bind(knob, "BackgroundColor3", function()
			return value and "text" or "muted"
		end)

		-- Label column, built here so the row can use its full width when the
		-- description is absent.
		local label = Label(row, {
			Name = "Label",
			Text = opts.text or "Toggle",
			TextSize = Theme.Type.body,
			TextRole = "text",
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(0, (height - (opts.description and (Theme.Line.section + Theme.Line.muted) or Theme.Line.section)) / 2),
			Size = UDim2.new(1, -(switchWidth + Theme.Space.lg), 0, Theme.Line.section),
		})
		label.TextYAlignment = Enum.TextYAlignment.Center
		if opts.description then
			Label(row, {
				Name = "Description",
				Text = opts.description,
				TextSize = Theme.Type.muted,
				Font = Theme.Font.muted,
				TextRole = "muted",
				Position = UDim2.fromOffset(0, (height - (Theme.Line.section + Theme.Line.muted)) / 2 + Theme.Line.section),
				Size = UDim2.new(1, -(switchWidth + Theme.Space.lg), 0, Theme.Line.muted),
			})
		end

		local function render(nextValue, animate)
			value = nextValue == true
			stroke.Transparency = value and 1 or 0.2
			Paint.refresh()
			local target = UDim2.fromOffset(
				value and (switchWidth - Theme.Size.knob - Theme.Size.knobInset) or Theme.Size.knobInset,
				Theme.Size.knobInset
			)
			if animate then
				Anim.spring(self:Key("knob"), knob, "Position", target, Theme.Motion.knob)
			else
				knob.Position = target
			end
		end

		local function flip()
			render(not value, true)
			self:_emit(value)
			if type(opts.onChanged) == "function" then
				pcall(opts.onChanged, value)
			end
		end

		self:Track(track.Activated, flip)
		self:Track(track.MouseEnter, function()
			stroke.Transparency = value and 1 or 0.55
		end)
		self:Track(track.MouseLeave, function()
			stroke.Transparency = value and 1 or 0.2
		end)

		self._set = function(_, nextValue)
			render(nextValue, true)
			self:_emit(value)
		end
		self._get = function()
			return value
		end
		self._render = render
		self._track = track
		self._label = label
		render(value, false)
	end)
end
