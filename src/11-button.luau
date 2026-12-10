-- Button: full-width action row. Optional icon, loading state and
-- confirm-on-click. Confirm is a time window, not a second dialog.

local ButtonControl = {}

function ButtonControl.create(section, opts)
	opts = opts or {}
	local text = tostring(opts.text or "Button")
	local enabled = opts.enabled ~= false
	local loading = false
	local confirming = false
	local confirmGeneration = 0
	local tone = opts.tone or "default"
	local clicks = 0

	return section:_place(Theme.Size.row, "Button", function(row, self)
		local button = Button(row, {
			Name = "Button",
			Role = "control",
			BackgroundTransparency = 0,
			Size = UDim2.new(1, 0, 1, 0),
			AutoButtonColor = false,
			Selectable = true,
		})
		Corner(button, Theme.Radius.control)
		local stroke = Stroke(button, "line", Theme.Size.hairline, 0.15)

		local hover = New("Frame", {
			Name = "Hover",
			Role = "hover",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, 0),
		}, button)
		Corner(hover, Theme.Radius.control)

		local iconOffset = 0
		if opts.icon then
			iconOffset = Theme.Size.iconBox + Theme.Size.iconGap
			local icon = Icon(button, opts.icon, "text", Theme.Size.iconBox)
			icon.root.Position = UDim2.fromOffset(Theme.Space.md, (Theme.Size.row - Theme.Size.iconBox) / 2)
			self._icon = icon
		end

		local label = Label(button, {
			Name = "Text",
			Text = text,
			TextSize = Theme.Type.body,
			Font = Theme.Font.section,
			TextRole = "text",
			Position = UDim2.fromOffset(Theme.Space.md + iconOffset, 0),
			Size = UDim2.new(1, -(Theme.Space.md * 2 + iconOffset), 1, 0),
		})

		local hovered = false
		local pressed = false
		Paint.bind(label, "TextColor3", function()
			if confirming then
				return "danger"
			end
			if tone == "danger" then
				return "danger"
			end
			if tone == "accent" then
				return "accent"
			end
			return "text"
		end)
		Paint.bind(stroke, "Color", function()
			if tone == "danger" then
				return "danger"
			end
			return hovered and "lineStrong" or "line"
		end)
		Paint.bind(hover, "BackgroundColor3", function()
			return pressed and "press" or "hover"
		end)
		if tone == "danger" then
			stroke.Transparency = 0.6
		end

		local sweep = New("Frame", {
			Name = "Sweep",
			Role = "accent",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.new(0, Theme.Space.md, 1, -Theme.Size.indicator),
			Size = UDim2.new(1, -(Theme.Space.md * 2), 0, Theme.Size.indicator),
		}, button)
		Corner(sweep, Theme.Radius.pill)

		local function resetConfirm()
			confirming = false
			confirmGeneration = confirmGeneration + 1
			label.Text = text
		end

		local function sweepLoop()
			if not loading or not sweep.Parent then
				return
			end
			sweep.Position = UDim2.new(0, Theme.Space.md, 1, -Theme.Size.indicator)
			Anim.to(self:Key("sweep"), sweep, "Position", UDim2.new(1, -(Theme.Space.md * 2), 1, -Theme.Size.indicator), 1.1, "inOut", sweepLoop)
		end

		local function setLoading(state)
			loading = state == true
			sweep.BackgroundTransparency = 0
			if loading then
				sweepLoop()
			else
				Anim.cancel(self:Key("sweep"))
				sweep.BackgroundTransparency = 1
			end
			button.Active = enabled and not loading
			label.TextTransparency = loading and 0.35 or 0
		end

		local function fire()
			if not enabled or loading then
				return
			end
			clicks = clicks + 1
			self:_emit(clicks)
			if type(opts.onActivate) == "function" then
				local ok, err = pcall(opts.onActivate, self)
				if not ok then
					warn("[AurumUI] button failed: " .. tostring(err))
				end
			end
		end

		self:Track(button.MouseEnter, function()
			hovered = true
			Anim.to(self:Key("hover"), hover, "BackgroundTransparency", 0, Theme.Motion.hover, "out")
			stroke.Transparency = tone == "danger" and 0.35 or 0
		end)
		self:Track(button.MouseLeave, function()
			hovered = false
			Anim.to(self:Key("hover"), hover, "BackgroundTransparency", 1, Theme.Motion.hover, "in")
			stroke.Transparency = tone == "danger" and 0.6 or 0.15
		end)
		self:Track(button.MouseButton1Down, function()
			pressed = true
			Paint.refresh()
			Anim.to(self:Key("hover"), hover, "BackgroundTransparency", 0, Theme.Motion.press, "out")
		end)
		self:Track(button.MouseButton1Up, function()
			pressed = false
			Paint.refresh()
		end)
		self:Track(button.Activated, function()
			if opts.confirm then
				if confirming then
					resetConfirm()
					fire()
					return
				end
				confirming = true
				local generation = confirmGeneration + 1
				confirmGeneration = generation
				label.Text = opts.confirmText or "Click again to confirm"
				Paint.refresh()
				task.delay(opts.confirmWindow or 3, function()
					if confirmGeneration == generation and confirming then
						resetConfirm()
					end
				end)
				return
			end
			fire()
		end)

		self._set = function(_, nextText)
			text = tostring(nextText or "")
			resetConfirm()
			self:_emit(text)
		end
		self._get = function()
			return text
		end
		self.SetLoading = function(handle, state)
			setLoading(state)
			return handle
		end
		self.SetEnabled = function(handle, state)
			enabled = state ~= false
			button.Active = enabled and not loading
			label.TextTransparency = enabled and 0 or 0.5
			return handle
		end
		self._button = button
	end)
end
