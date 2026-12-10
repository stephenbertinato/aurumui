-- Color picker. A swatch in the row; a saturation/value square, a hue strip
-- and a hex field in the popover. Drag inside the square to pick.

local ColorControl = {}

function ColorControl.create(section, opts)
	opts = opts or {}
	local value = opts.default or Theme.Color.accent
	local hue, saturation, brightness = Util.colorToHsv(value)
	local panel = nil
	local closePanel = nil

	local component = section:_place(Theme.Size.row, "ColorPicker", function(row, self)
		Label(row, {
			Name = "Label",
			Text = opts.text or "Color",
			TextSize = Theme.Type.body,
			Size = UDim2.new(1, -(Theme.Size.control + Theme.Space.lg), 0, Theme.Size.row),
		})

		local hexLabel = Label(row, {
			Name = "Hex",
			Text = Util.hexFromColor(value),
			TextSize = Theme.Type.muted,
			Font = Theme.Font.muted,
			TextColor3 = Theme.Color.muted,
			TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.new(1, -(Theme.Size.swatch + Theme.Space.sm + Theme.Size.keycap * 2), 0, (Theme.Size.row - Theme.Line.muted) / 2),
			Size = UDim2.fromOffset(Theme.Size.keycap * 2, Theme.Line.muted),
		})

		local swatch = Button(row, {
			Name = "Swatch",
			BackgroundColor3 = value,
			BackgroundTransparency = 0,
			Size = UDim2.fromOffset(Theme.Size.swatch, Theme.Size.swatch),
			Position = UDim2.new(1, -Theme.Size.swatch, 0, (Theme.Size.row - Theme.Size.swatch) / 2),
			AutoButtonColor = false,
			Selectable = true,
		})
		Corner(swatch, Theme.Radius.inner)
		Stroke(swatch, Theme.Color.lineStrong, Theme.Size.hairline, 0.2)

		local function refreshSwatch()
			swatch.BackgroundColor3 = value
			hexLabel.Text = Util.hexFromColor(value)
		end

		local function commit(nextColor, emit)
			value = nextColor
			refreshSwatch()
			if panel and panel.preview then
				panel.preview.BackgroundColor3 = value
			end
			if emit ~= false then
				self:_emit(value)
				if type(opts.onChanged) == "function" then
					pcall(opts.onChanged, value)
				end
			end
		end

		closePanel = function()
			if not panel then
				return
			end
			local current = panel
			panel = nil
			pcall(function()
				if current.keys then
					current.keys:Disconnect()
				end
				if current.outside then
					current.outside:Disconnect()
				end
				current.root:Destroy()
			end)
			if Layer.current and Layer.current.owner == self then
				Layer.current = nil
			end
		end

		local function open()
			if panel then
				closePanel()
				return
			end
			Layer.open({ owner = self, close = closePanel })
			local gui = Layer.screen("popover")
			local viewport = Util.viewport()
			local anchor = swatch.AbsolutePosition
			local width = Theme.Size.menuW
			local pad = Theme.Space.sm
			local squareHeight = Theme.Size.pickerSquare
			local hueHeight = Theme.Size.pickerHue
			local height = pad * 2 + squareHeight + Theme.Space.sm + hueHeight + Theme.Space.md + Theme.Size.field

			local x = Util.clamp(anchor.X - width + Theme.Size.swatch, Theme.Space.sm, viewport.X - width - Theme.Space.sm)
			local below = anchor.Y + Theme.Size.swatch + Theme.Space.xs
			local y = below
			if below + height > viewport.Y - Theme.Space.sm then
				y = math.max(Theme.Space.sm, anchor.Y - height - Theme.Space.xs)
			end

			local root = New("Frame", {
				Name = "ColorPanel",
				BackgroundColor3 = Theme.Color.bg2,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(width, height),
				ZIndex = 2,
			}, gui)
			Corner(root, Theme.Radius.panel)
			Stroke(root, Theme.Color.line, Theme.Size.hairline, 0.15)
			Pad(root, pad, pad, pad, pad)

			local preview = New("Frame", {
				Name = "Preview",
				BackgroundColor3 = value,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, squareHeight),
			}, root)
			Corner(preview, Theme.Radius.inner)

			local sv = Button(preview, {
				Name = "SV",
				BackgroundColor3 = Util.hsvToColor(hue, 1, 1),
				BackgroundTransparency = 0,
				Size = UDim2.fromScale(1, 1),
				AutoButtonColor = false,
				Selectable = true,
			})
			Corner(sv, Theme.Radius.inner)

			local white = New("Frame", {
				Name = "White",
				BackgroundColor3 = Theme.Color.white,
				BorderSizePixel = 0,
				Size = UDim2.fromScale(1, 1),
			}, sv)
			New("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Rotation = 0,
			}, white)

			local black = New("Frame", {
				Name = "Black",
				BackgroundColor3 = Theme.Color.black,
				BorderSizePixel = 0,
				Size = UDim2.fromScale(1, 1),
			}, sv)
			New("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(1, 0),
				}),
				Rotation = 270,
			}, black)

			local cursor = New("Frame", {
				Name = "Cursor",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(saturation, 0, 1 - brightness, 0),
				Size = UDim2.fromOffset(Theme.Size.swatch, Theme.Size.swatch),
				ZIndex = 3,
			}, sv)
			Corner(cursor, Theme.Radius.pill)
			Stroke(cursor, Theme.Color.white, Theme.Size.iconStroke, 0)

			local hueStrip = Button(root, {
				Name = "Hue",
				BackgroundColor3 = Theme.Color.white,
				BackgroundTransparency = 0,
				Position = UDim2.fromOffset(0, squareHeight + Theme.Space.sm),
				Size = UDim2.new(1, 0, 0, hueHeight),
				AutoButtonColor = false,
				Selectable = true,
			})
			Corner(hueStrip, Theme.Radius.pill)
			New("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0.00, Theme.Spectrum[1]),
					ColorSequenceKeypoint.new(0.17, Theme.Spectrum[2]),
					ColorSequenceKeypoint.new(0.33, Theme.Spectrum[3]),
					ColorSequenceKeypoint.new(0.50, Theme.Spectrum[4]),
					ColorSequenceKeypoint.new(0.67, Theme.Spectrum[5]),
					ColorSequenceKeypoint.new(0.83, Theme.Spectrum[6]),
					ColorSequenceKeypoint.new(1.00, Theme.Spectrum[1]),
				}),
			}, hueStrip)
			local hueCursor = New("Frame", {
				Name = "HueCursor",
				BackgroundColor3 = Theme.Color.text,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(hue, 0, 0.5, 0),
				Size = UDim2.fromOffset(Theme.Space.xs, Theme.Space.sm + Theme.Space.xs),
			}, hueStrip)
			Corner(hueCursor, Theme.Radius.pill)

			local hexField = New("Frame", {
				Name = "HexField",
				BackgroundColor3 = Theme.Color.field,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, squareHeight + Theme.Space.sm + hueHeight + Theme.Space.md),
				Size = UDim2.new(1, 0, 0, Theme.Size.field),
			}, root)
			Corner(hexField, Theme.Radius.control)
			local hexStroke = Stroke(hexField, Theme.Color.line, Theme.Size.hairline, 0.15)
			Label(hexField, {
				Name = "Hash",
				Text = "#",
				TextSize = Theme.Type.body,
				Font = Theme.Font.muted,
				TextColor3 = Theme.Color.muted,
				Position = UDim2.fromOffset(Theme.Space.sm, 0),
				Size = UDim2.new(0, Theme.Space.sm, 1, 0),
			})
			local hexBox = New("TextBox", {
				Name = "Hex",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Text = Util.hexFromColor(value),
				TextSize = Theme.Type.body,
				Font = Theme.Font.body,
				TextColor3 = Theme.Color.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Center,
				MaxVisibleGraphemes = 6,
				ClearTextOnFocus = false,
				MultiLine = false,
				Position = UDim2.fromOffset(Theme.Space.lg, 0),
				Size = UDim2.new(1, -(Theme.Space.lg + Theme.Space.sm), 1, 0),
			}, hexField)

			panel = {
				root = root,
				preview = preview,
				sv = sv,
				white = white,
				black = black,
				cursor = cursor,
				hueStrip = hueStrip,
				hueCursor = hueCursor,
				hexBox = hexBox,
				hexStroke = hexStroke,
			}

			local dragging = nil

			local function applyHsv(nextHue, nextSaturation, nextBrightness, emit)
				hue = math.max(0, math.min(1, nextHue))
				saturation = Util.clamp(nextSaturation, 0, 1)
				brightness = Util.clamp(nextBrightness, 0, 1)
				local color = Util.hsvToColor(hue, saturation, brightness)
				sv.BackgroundColor3 = Util.hsvToColor(hue, 1, 1)
				cursor.Position = UDim2.new(saturation, 0, 1 - brightness, 0)
				hueCursor.Position = UDim2.new(hue, 0, 0.5, 0)
				hexBox.Text = Util.hexFromColor(color)
				commit(color, emit)
			end

			local function pointIn(frame, point)
				local base = frame.AbsolutePosition
				local size = frame.AbsoluteSize
				if size.X <= 0 or size.Y <= 0 then
					return 0, 0
				end
				return Util.clamp((point.X - base.X) / size.X, 0, 1), Util.clamp((point.Y - base.Y) / size.Y, 0, 1)
			end

			local function updateFromPointer()
				local mouse = Util.service("UserInputService"):GetMouseLocation()
				if dragging == "sv" then
					local sx, sy = pointIn(sv, mouse)
					applyHsv(hue, sx, 1 - sy, true)
				elseif dragging == "hue" then
					local hx = pointIn(hueStrip, mouse)
					applyHsv(hx, saturation, brightness, true)
				end
			end

			sv.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = "sv"
					updateFromPointer()
				end
			end)
			hueStrip.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = "hue"
					updateFromPointer()
				end
			end)
			local keys = Util.service("UserInputService").InputBegan:Connect(function(input)
				if input.KeyCode == Enum.KeyCode.Escape then
					closePanel()
				end
			end)
			local moveKey = self:Track(Util.service("UserInputService").InputChanged, function(input)
				if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
					updateFromPointer()
				end
			end)
			local endKey = self:Track(Util.service("UserInputService").InputEnded, function()
				dragging = nil
			end)
			panel.moveKey = moveKey
			panel.endKey = endKey

			hexBox.Focused:Connect(function()
				hexStroke.Color = Theme.Color.accent
				hexStroke.Transparency = 0
			end)
			hexBox.FocusLost:Connect(function()
				local parsed = Util.colorFromHex(hexBox.Text)
				if parsed then
					hue, saturation, brightness = Util.colorToHsv(parsed)
					applyHsv(hue, saturation, brightness, true)
				else
					hexBox.Text = Util.hexFromColor(value)
				end
				hexStroke.Color = Theme.Color.line
				hexStroke.Transparency = 0.15
			end)

			local outside = Layer.watchOutside(root, swatch, function()
				closePanel()
			end)
			panel.keys = keys
			panel.outside = outside
		end

		self:Track(swatch.Activated, open)
		self:Track(swatch.MouseEnter, function()
			Anim.to(self:Key("swatchHover"), swatch, "BackgroundTransparency", 0, Theme.Motion.hover, "out")
		end)
		self._set = function(_, nextColor)
			if nextColor == nil or nextColor.R == nil or nextColor.G == nil or nextColor.B == nil then
				return
			end
			hue, saturation, brightness = Util.colorToHsv(nextColor)
			commit(nextColor, true)
			if panel then
				panel.sv.BackgroundColor3 = Util.hsvToColor(hue, 1, 1)
				panel.cursor.Position = UDim2.new(saturation, 0, 1 - brightness, 0)
				panel.hueCursor.Position = UDim2.new(hue, 0, 0.5, 0)
				panel.hexBox.Text = Util.hexFromColor(value)
			end
		end
		self._get = function()
			return value
		end
		self._onDestroy = function()
			closePanel()
		end
		refreshSwatch()
		self._swatch = swatch
	end)
	return component
end
