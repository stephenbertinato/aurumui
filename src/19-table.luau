-- Table. A header row and a scrolling body. Columns share the width by flex
-- weight, so the table survives a window resize without recomputation.

local TableControl = {}

local function copyRows(rows)
	local result = {}
	for index, row in ipairs(rows or {}) do
		local copy = {}
		for key, value in pairs(row) do
			copy[key] = value
		end
		result[index] = copy
	end
	return result
end

function TableControl.create(section, opts)
	opts = opts or {}
	local columns = opts.columns or {
		{ key = "name", label = "Name" },
		{ key = "value", label = "Value" },
	}
	local rows = copyRows(opts.rows)
	local selected = nil
	local bodyRows = math.max(1, math.min(#rows, 5))
	local totalHeight = Theme.Size.tableHeader + Theme.Size.tableRow * bodyRows

	return section:_place(totalHeight, "Table", function(row, self)
		local header = New("Frame", {
			Name = "Header",
			BackgroundColor3 = Theme.Color.bg1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, Theme.Size.tableHeader),
		}, row)
		Corner(header, Theme.Radius.inner)
		New("Frame", {
			Name = "Hairline",
			BackgroundColor3 = Theme.Color.lineSoft,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 1, -Theme.Size.hairline),
			Size = UDim2.new(1, 0, 0, Theme.Size.hairline),
		}, header)

		local body = New("ScrollingFrame", {
			Name = "Body",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, Theme.Size.tableHeader),
			Size = UDim2.new(1, 0, 0, Theme.Size.tableRow * bodyRows),
			CanvasSize = UDim2.fromOffset(0, Theme.Size.tableRow * #rows),
			ScrollBarThickness = Theme.Size.scrollbar,
			ScrollBarImageColor3 = Theme.Color.line,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ElasticBehavior = Enum.ElasticBehavior.Never,
		}, row)
		Stack(body, 0)

		local model = { header = header, body = body, row = row }

		local function weights()
			local total = 0
			for _, column in ipairs(columns) do
				total = total + (tonumber(column.width) or 1)
			end
			return total, columns
		end

		local function placeCells(container, cells, height)
			local total = weights()
			local cursor = 0
			for index, column in ipairs(columns) do
				local share = (tonumber(column.width) or 1) / total
				local cell = New("Frame", {
					Name = "Cell_" .. tostring(column.key or index),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Position = UDim2.new(cursor, 0, 0, 0),
					Size = UDim2.new(share, 0, 0, height),
				}, container)
				Label(cell, {
					Name = "Text",
					Text = cells[column] or "",
					TextSize = Theme.Type.muted,
					Font = Theme.Font.muted,
					TextColor3 = Theme.Color.muted,
					Position = UDim2.fromOffset(Theme.Space.sm, 0),
					Size = UDim2.new(1, -(Theme.Space.sm * 2), 1, 0),
				})
				cursor = cursor + share
			end
		end

		local function buildHeader()
			local total = weights()
			local cursor = 0
			for index, column in ipairs(columns) do
				local share = (tonumber(column.width) or 1) / total
				local cell = New("Frame", {
					Name = "Head_" .. tostring(column.key or index),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Position = UDim2.new(cursor, 0, 0, 0),
					Size = UDim2.new(share, 0, 0, Theme.Size.tableHeader),
				}, header)
				Label(cell, {
					Name = "Text",
					Text = column.label or column.key or "",
					TextSize = Theme.Type.muted,
					Font = Theme.Font.section,
					TextColor3 = Theme.Color.muted,
					Position = UDim2.fromOffset(Theme.Space.sm, 0),
					Size = UDim2.new(1, -(Theme.Space.sm * 2), 1, 0),
				})
				cursor = cursor + share
			end
		end

		local function renderRows()
			for _, child in ipairs(body:GetChildren()) do
				if child.ClassName == "TextButton" then
					child:Destroy()
				end
			end
			for index, data in ipairs(rows) do
				local rowButton = Button(body, {
					Name = "Row" .. index,
					BackgroundColor3 = Theme.Color.bg3,
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, Theme.Size.tableRow),
					AutoButtonColor = false,
					Selectable = true,
				})
				rowButton.LayoutOrder = index
				placeCells(rowButton, data, Theme.Size.tableRow)
				local hover = New("Frame", {
					Name = "Hover",
					BackgroundColor3 = Theme.Color.hover,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 1, 0),
					ZIndex = 0,
				}, rowButton)
				Corner(hover, Theme.Radius.inner)

				local function select()
					selected = data
					for _, other in ipairs(body:GetChildren()) do
						if other.ClassName == "TextButton" then
							other.BackgroundTransparency = (other == rowButton) and 0.86 or 1
						end
					end
					self:_emit(data)
					if type(opts.onSelect) == "function" then
						pcall(opts.onSelect, data)
					end
				end

				self:Track(rowButton.MouseEnter, function()
					Anim.to(self:Key("rowHover" .. index), hover, "BackgroundTransparency", 0, Theme.Motion.hover, "out")
				end)
				self:Track(rowButton.MouseLeave, function()
					Anim.to(self:Key("rowHover" .. index), hover, "BackgroundTransparency", 1, Theme.Motion.hover, "in")
				end)
				self:Track(rowButton.Activated, select)
			end
			local visibleRows = math.max(1, math.min(#rows, 5))
			body.CanvasSize = UDim2.fromOffset(0, Theme.Size.tableRow * #rows)
			body.Size = UDim2.new(1, 0, 0, Theme.Size.tableRow * visibleRows)
			local nextHeight = Theme.Size.tableHeader + Theme.Size.tableRow * visibleRows
			if nextHeight ~= totalHeight then
				totalHeight = nextHeight
				self._section:_resize(self, nextHeight)
			end
		end

		buildHeader()
		renderRows()

		self._set = function(_, nextRows)
			rows = copyRows(type(nextRows) == "table" and nextRows or {})
			selected = nil
			renderRows()
			self:_emit(rows)
		end
		self._get = function()
			return copyRows(rows)
		end
		self.SetRows = function(handle, nextRows)
			self:_set(nextRows)
			return handle
		end
		self.GetRows = function()
			return copyRows(rows)
		end
		self.GetSelected = function()
			return selected
		end
		self.SetEmpty = function(_, message)
			model.empty = message
		end
	end)
end
