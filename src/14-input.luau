-- Text input with validation. The error line is part of the row, so a failed
-- validation never pushes the row grid around.

local InputControl = {}

function InputControl.create(section, opts)
	opts = opts or {}
	local value = tostring(opts.default or "")
	local errorText = nil
	local height = Theme.Space.sm + Theme.Size.field + Theme.Space.xs + Theme.Line.muted + Theme.Space.xs

	return section:_place(height, "Input", function(row, self)
		local label = Label(row, {
			Name = "Label",
			Text = opts.text or "Input",
			TextSize = Theme.Type.body,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(0, Theme.Space.sm),
			Size = UDim2.new(1, -(Theme.Size.control + Theme.Space.lg), 0, Theme.Line.section),
		})
		label.TextYAlignment = Enum.TextYAlignment.Center
		if opts.description then
			Label(row, {
				Name = "Description",
				Text = opts.description,
				TextSize = Theme.Type.muted,
				Font = Theme.Font.muted,
				TextRole = "muted",
				Position = UDim2.fromOffset(0, Theme.Space.sm + Theme.Line.section),
				Size = UDim2.new(1, -(Theme.Size.control + Theme.Space.lg), 0, Theme.Line.muted),
			})
		end

		local field, stroke = Row.field(row, { name = "Field" })
		field.Position = UDim2.new(1, -Theme.Size.control, 0, Theme.Space.sm)
		field.Size = UDim2.fromOffset(Theme.Size.control, Theme.Size.field)

		local box = New("TextBox", {
			Name = "TextBox",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = value,
			PlaceholderText = opts.placeholder or "",
			PlaceholderRole = "muted",
			TextRole = "text",
			TextSize = Theme.Type.body,
			Font = Theme.Font.body,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			ClearTextOnFocus = false,
			MultiLine = false,
			Size = UDim2.new(1, 0, 1, 0),
		}, field)

		local errorLabel = Label(row, {
			Name = "Error",
			Text = "",
			TextSize = Theme.Type.muted,
			Font = Theme.Font.muted,
			TextRole = "danger",
			TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.new(1, -Theme.Size.control, 0, Theme.Space.sm + Theme.Size.field + Theme.Space.xs),
			Size = UDim2.fromOffset(Theme.Size.control, Theme.Line.muted),
			Visible = false,
		})

		local focused = false
		Paint.bind(stroke, "Color", function()
			if errorText then
				return "danger"
			end
			return focused and "accent" or "line"
		end)

		local function renderError(message)
			errorText = message
			if message then
				errorLabel.Text = message
				errorLabel.Visible = true
				stroke.Transparency = 0.15
			else
				errorLabel.Visible = false
				errorLabel.Text = ""
				stroke.Transparency = 0.1
			end
			Paint.refresh()
		end

		local function validate(candidate, emit)
			local ok = true
			local message = nil
			if type(opts.validate) == "function" then
				local success, valid, reason = pcall(opts.validate, candidate)
				if success then
					ok = valid ~= false
					message = valid == false and (reason or opts.error or "Invalid value") or nil
				else
					ok = false
					message = "Validation error"
				end
			end
			renderError(not ok and message or nil)
			if emit then
				self:_emit(candidate, ok)
			end
			return ok
		end

		local function commit()
			local candidate = box.Text
			if validate(candidate, true) then
				value = candidate
			end
		end

		self:Track(box.Focused, function()
			focused = true
			Paint.refresh()
			stroke.Transparency = 0
		end)
		self:Track(box.FocusLost, function()
			focused = false
			commit()
			Paint.refresh()
		end)
		self:Track(box:GetPropertyChangedSignal("Text"), function()
			if errorText then
				renderError(nil)
			end
		end)

		self._set = function(_, nextValue)
			value = tostring(nextValue or "")
			box.Text = value
			validate(value, true)
			self:_emit(value)
		end
		self._get = function()
			return value
		end
		self.SetError = function(handle, message)
			renderError(message)
			return handle
		end
		self.GetError = function()
			return errorText
		end
		validate(value, false)
		self._box = box
	end)
end
