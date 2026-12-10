-- Dropdown. Searchable, scrollable, multi-select, keyboard navigable.
-- The list opens in the popover layer so it is never clipped by a card.

local DropdownControl = {}

local function copyList(list)
	local result = {}
	for index, value in ipairs(list or {}) do
		result[index] = value
	end
	return result
end

function DropdownControl.create(section, opts)
	opts = opts or {}
	local items = copyList(opts.items)
	local multi = opts.multi == true
	local searchable = opts.search ~= false
	local placeholder = opts.placeholder or "Select"

	local selected = nil
	if multi then
		selected = copyList(opts.default)
	else
		selected = opts.default
	end

	local panel = nil
	local closePanel = nil

	local function isSelected(item)
		if multi then
			for _, value in ipairs(selected) do
				if value == item then
					return true
				end
			end
			return false
		end
		return selected == item
	end

	local function displayText()
		if multi then
			if #selected == 0 then
				return placeholder
			end
			local ordered = {}
			for _, item in ipairs(items) do
				if isSelected(item) then
					table.insert(ordered, item)
				end
			end
			return table.concat(ordered, ", ")
		end
		if selected == nil or selected == "" then
			return placeholder
		end
		return tostring(selected)
	end

	local component = section:_place(Theme.Size.row, "Dropdown", function(row, self)
		Label(row, {
			Name = "Label",
			Text = opts.text or "Dropdown",
			TextSize = Theme.Type.body,
			Size = UDim2.new(1, -(Theme.Size.control + Theme.Space.lg), 0, Theme.Size.row),
		})

		local field = Button(row, {
			Name = "Field",
			BackgroundColor3 = Theme.Color.field,
			BackgroundTransparency = 0,
			Size = UDim2.fromOffset(Theme.Size.control, Theme.Size.field),
			Position = UDim2.new(1, -Theme.Size.control, 0, (Theme.Size.row - Theme.Size.field) / 2),
			AutoButtonColor = false,
			Selectable = true,
		})
		Corner(field, Theme.Radius.control)
		local stroke = Stroke(field, Theme.Color.line, Theme.Size.hairline, 0.15)
		local hover = New("Frame", {
			Name = "Hover",
			BackgroundColor3 = Theme.Color.hover,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
		}, field)
		Corner(hover, Theme.Radius.control)

		local valueLabel = Label(field, {
			Name = "Value",
			Text = displayText(),
			TextSize = Theme.Type.body,
			TextColor3 = selected ~= nil and Theme.Color.text or Theme.Color.muted,
			Position = UDim2.fromOffset(Theme.Space.sm, 0),
			Size = UDim2.new(1, -(Theme.Space.sm * 2 + Theme.Size.iconBox + Theme.Space.sm), 1, 0),
		})
		local chevron = Icon(field, "chevronDown", Theme.Color.muted, Theme.Size.iconBox)
		chevron.root.Position = UDim2.new(1, -(Theme.Size.iconBox + Theme.Space.sm), 0, (Theme.Size.field - Theme.Size.iconBox) / 2)

		local function hasValue()
			if multi then
				return #selected > 0
			end
			return selected ~= nil
		end

		local function refresh()
			valueLabel.Text = displayText()
			valueLabel.TextColor3 = hasValue() and Theme.Color.text or Theme.Color.muted
		end

		local function pick(item)
			if multi then
				local found = false
				for index, value in ipairs(selected) do
					if value == item then
						table.remove(selected, index)
						found = true
						break
					end
				end
				if not found then
					table.insert(selected, item)
				end
				refresh()
				self:_emit(copyList(selected))
				if type(opts.onChanged) == "function" then
					pcall(opts.onChanged, copyList(selected))
				end
				return
			end
			selected = item
			refresh()
			if closePanel then
				closePanel()
			end
			self:_emit(selected)
			if type(opts.onChanged) == "function" then
				pcall(opts.onChanged, selected)
			end
		end

		closePanel = function()
			if not panel then
				return
			end
			local current = panel
			panel = nil
			chevron.root.Rotation = 0
			if panel == nil then
				stroke.Color = Theme.Color.line
				stroke.Transparency = 0.15
			end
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

		local function buildRows(query)
			local filtered = {}
			for _, item in ipairs(items) do
				if query == "" or string.find(string.lower(item), string.lower(query), 1, true) then
					table.insert(filtered, item)
				end
			end
			return filtered
		end

		local function open()
			if panel then
				closePanel()
				return
			end
			local gui = Layer.screen("popover")
			local viewport = Util.viewport()
			local fieldPosition = field.AbsolutePosition
			local fieldSize = field.AbsoluteSize
			local width = Theme.Size.menuW
			local padding = Theme.Size.dropdownPad
			local searchHeight = searchable and Theme.Size.field or 0
			local visibleRows = math.max(1, math.min(#items, 5))
			local bodyHeight = visibleRows * Theme.Size.dropdownRow
			local height = padding * 2 + searchHeight + (searchable and Theme.Space.xs or 0) + bodyHeight
			height = math.min(height, Theme.Size.dropdownMax)

			local x = Util.clamp(fieldPosition.X, Theme.Space.sm, viewport.X - width - Theme.Space.sm)
			local below = fieldPosition.Y + fieldSize.Y + Theme.Space.xs
			local y = below
			if below + height > viewport.Y - Theme.Space.sm then
				y = math.max(Theme.Space.sm, fieldPosition.Y - height - Theme.Space.xs)
			end

			local handle = { owner = self }
			Layer.open(handle)

			local root = New("Frame", {
				Name = "DropdownPanel",
				BackgroundColor3 = Theme.Color.bg2,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(width, height),
				ZIndex = 2,
			}, gui)
			Corner(root, Theme.Radius.panel)
			Stroke(root, Theme.Color.line, Theme.Size.hairline, 0.15)
			Pad(root, padding, padding, padding, padding)

			local searchBox = nil
			if searchable then
				local searchFrame = New("Frame", {
					Name = "SearchFrame",
					BackgroundColor3 = Theme.Color.field,
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, Theme.Size.field),
				}, root)
				Corner(searchFrame, Theme.Radius.control)
				searchBox = New("TextBox", {
					Name = "Search",
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					PlaceholderText = "Search",
					PlaceholderColor3 = Theme.Color.muted,
					Text = "",
					TextSize = Theme.Type.body,
					TextColor3 = Theme.Color.text,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Center,
					TextTruncate = Enum.TextTruncate.AtEnd,
					ClearTextOnFocus = false,
					MultiLine = false,
					Position = UDim2.fromOffset(Theme.Space.sm, 0),
					Size = UDim2.new(1, -Theme.Space.md, 1, 0),
				}, searchFrame)
			end

			local scroller = New("ScrollingFrame", {
				Name = "Items",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, searchable and (Theme.Size.field + Theme.Space.xs) or 0),
				Size = UDim2.new(1, 0, 0, height - padding * 2 - (searchable and (Theme.Size.field + Theme.Space.xs) or 0)),
				CanvasSize = UDim2.fromOffset(0, bodyHeight),
				ScrollBarThickness = Theme.Size.scrollbar,
				ScrollBarImageColor3 = Theme.Color.line,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ElasticBehavior = Enum.ElasticBehavior.Never,
			}, root)
			Stack(scroller, 0)

			local highlighted = 1
			local rowButtons = {}

			local function renderRows(query)
				for _, child in ipairs(scroller:GetChildren()) do
					if child.ClassName == "TextButton" then
						child:Destroy()
					end
				end
				rowButtons = {}
				local filtered = buildRows(query)
				for index, item in ipairs(filtered) do
					local rowButton = Button(scroller, {
						Name = "Item" .. index,
						BackgroundColor3 = Theme.Color.bg3,
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, Theme.Size.dropdownRow),
						AutoButtonColor = false,
						Selectable = true,
					})
					rowButton.LayoutOrder = index
					Corner(rowButton, Theme.Radius.inner)
					local rowLabel = Label(rowButton, {
						Name = "Text",
						Text = item,
						TextSize = Theme.Type.body,
						TextColor3 = isSelected(item) and Theme.Color.text or Theme.Color.muted,
						Position = UDim2.fromOffset(Theme.Space.sm, 0),
						Size = UDim2.new(1, -(Theme.Space.sm * 2 + Theme.Size.iconBox), 1, 0),
					})
					if isSelected(item) then
						local check = Icon(rowButton, "check", Theme.Color.accent, Theme.Size.iconBox, 0)
						check.root.Position = UDim2.new(1, -(Theme.Size.iconBox + Theme.Space.sm), 0, (Theme.Size.dropdownRow - Theme.Size.iconBox) / 2)
					end
					local rowHover = New("Frame", {
						Name = "Hover",
						BackgroundColor3 = Theme.Color.hover,
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						Size = UDim2.fromScale(1, 1),
						ZIndex = 0,
					}, rowButton)
					Corner(rowHover, Theme.Radius.inner)

					table.insert(rowButtons, { button = rowButton, item = item, hover = rowHover, label = rowLabel })

					rowButton.MouseEnter:Connect(function()
						Anim.to("dd:hover" .. index, rowHover, "BackgroundTransparency", 0, Theme.Motion.hover, "out")
					end)
					rowButton.MouseLeave:Connect(function()
						if highlighted ~= index then
							Anim.to("dd:hover" .. index, rowHover, "BackgroundTransparency", 1, Theme.Motion.hover, "in")
						end
					end)
					rowButton.Activated:Connect(function()
						pick(item)
						if multi then
							renderRows(searchBox and searchBox.Text or "")
						end
					end)
				end
				scroller.CanvasSize = UDim2.fromOffset(0, #filtered * Theme.Size.dropdownRow)
				local visible = math.max(1, math.min(#filtered, 5))
				scroller.Size = UDim2.new(1, 0, 0, visible * Theme.Size.dropdownRow)
				root.Size = UDim2.fromOffset(
					width,
					padding * 2 + (searchable and (Theme.Size.field + Theme.Space.xs) or 0) + visible * Theme.Size.dropdownRow
				)
				highlighted = math.min(highlighted, math.max(1, #filtered))
				for index, entry in ipairs(rowButtons) do
					entry.button.BackgroundTransparency = index == highlighted and 0.88 or 1
				end
			end

			local function moveHighlight(delta)
				local count = #rowButtons
				if count == 0 then
					return
				end
				highlighted = (highlighted - 1 + delta) % count + 1
				for index, entry in ipairs(rowButtons) do
					entry.button.BackgroundTransparency = index == highlighted and 0.88 or 1
					entry.hover.BackgroundTransparency = index == highlighted and 1 or entry.hover.BackgroundTransparency
				end
			end

			renderRows("")

			if searchBox then
				searchBox:GetPropertyChangedSignal("Text"):Connect(function()
					renderRows(searchBox.Text)
				end)
				task.defer(function()
					pcall(function()
						searchBox:CaptureFocus()
					end)
				end)
			end

			local keys = Util.service("UserInputService").InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.Keyboard then
					if input.KeyCode == Enum.KeyCode.Down then
						moveHighlight(1)
					elseif input.KeyCode == Enum.KeyCode.Up then
						moveHighlight(-1)
					elseif input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
						local entry = rowButtons[highlighted]
						if entry then
							pick(entry.item)
							if multi then
								renderRows(searchBox and searchBox.Text or "")
							end
						end
					elseif input.KeyCode == Enum.KeyCode.Escape then
						closePanel()
					end
				end
			end)

			scroller.CanvasPosition = Vector2.new(0, math.max(0, (highlighted - 1) * Theme.Size.dropdownRow - Theme.Size.dropdownRow))
			local outside = Layer.watchOutside(root, field, function()
				closePanel()
			end)

			panel = {
				root = root,
				keys = keys,
				scroller = scroller,
				outside = outside,
			}
			chevron.root.Rotation = 180
			stroke.Color = Theme.Color.accent
			stroke.Transparency = 0
		end

		self:Track(field.Activated, open)
		self:Track(field.MouseEnter, function()
			Anim.to(self:Key("fieldHover"), hover, "BackgroundTransparency", 0, Theme.Motion.hover, "out")
		end)
		self:Track(field.MouseLeave, function()
			Anim.to(self:Key("fieldHover"), hover, "BackgroundTransparency", 1, Theme.Motion.hover, "in")
		end)

		self._set = function(_, nextValue)
			if multi then
				selected = copyList(type(nextValue) == "table" and nextValue or {})
			elseif type(nextValue) == "table" then
				selected = nextValue[1]
			else
				selected = nextValue
			end
			refresh()
			self:_emit(self:_get())
		end
		self._get = function()
			if multi then
				return copyList(selected)
			end
			return selected
		end
		self.Close = function()
			closePanel()
		end
		self._onDestroy = function()
			closePanel()
		end
		refresh()
		self._field = field
		self._chevron = chevron
	end)
	return component
end
