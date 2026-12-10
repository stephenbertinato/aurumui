-- Section: a card with a header and a stacked body.
-- Group: a header and a hairline divider inside a section, for a second level
-- of grouping. Both own their row bookkeeping, so heights are always the sum
-- of their children and the page canvas only changes when a row is added.

local Section = {}
Section.__index = Section

local Group = {}
Group.__index = Group

local function headerOffset()
	return Theme.Size.cardPad + Theme.Size.cardHeader + Theme.Size.cardGap
end

function Section.new(tab, title, opts)
	opts = opts or {}
	local self = setmetatable({
		_kind = "Section",
		_tab = tab,
		_title = title or "Section",
		_rows = {},
		_group = nil,
		_inset = tab and (Theme.Size.pagePad * 2) or 0,
	}, Section)

	self._root = New("Frame", {
		Name = "Section_" .. tostring(title or "Section"),
		BackgroundColor3 = Theme.Color.bg2,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -(tab and (Theme.Size.pagePad * 2) or 0), 0, headerOffset() + Theme.Size.cardPad),
	}, tab and tab._content or nil)
	Corner(self._root, Theme.Size.cardRadius)
	Stroke(self._root, Theme.Color.lineSoft, Theme.Size.hairline, 0.25)

	self._title = Label(self._root, {
		Name = "SectionTitle",
		Text = title or "Section",
		Font = Theme.Font.section,
		TextSize = Theme.Type.section,
		TextColor3 = Theme.Color.text,
		Position = UDim2.fromOffset(Theme.Size.cardPad, Theme.Size.cardPad),
		Size = UDim2.new(1, -(Theme.Size.cardPad * 2 + (opts.note and Theme.Size.sectionNote or 0)), 0, Theme.Size.cardHeader),
	})

	self._note = Label(self._root, {
		Name = "SectionNote",
		Text = opts.note or "",
		Font = Theme.Font.muted,
		TextSize = Theme.Type.muted,
		TextColor3 = Theme.Color.muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromOffset(Theme.Size.cardPad, Theme.Size.cardPad),
		Size = UDim2.new(0.5, -Theme.Size.cardPad, 0, Theme.Size.cardHeader),
	})

	self._body = New("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(Theme.Size.cardPad, headerOffset()),
		Size = UDim2.new(1, -(Theme.Size.cardPad * 2), 0, 0),
	}, self._root)
	Stack(self._body, Theme.Space.sm)

	self:_layout()
	return self
end

function Section:_layout()
	local bodyHeight = 0
	for index, row in ipairs(self._rows) do
		bodyHeight = bodyHeight + row.height
		if index > 1 then
			bodyHeight = bodyHeight + Theme.Space.sm
		end
	end
	self._body.Size = UDim2.new(1, -(Theme.Size.cardPad * 2), 0, bodyHeight)
	self._root.Size = UDim2.new(1, -self._inset, 0, headerOffset() + bodyHeight + Theme.Size.cardPad)
	if self._tab then
		self._tab:_layout()
	end
end

function Section:_place(height, kind, builder)
	local row = New("Frame", {
		Name = kind or "Row",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, height),
	}, self._body)
	local component = Component.new(kind or "Component", row)
	component._section = self
	builder(row, component)
	table.insert(self._rows, { root = row, height = height, component = component })
	self:_layout()
	return component
end

function Section:_resize(component, height)
	for _, row in ipairs(self._rows) do
		if row.component == component then
			row.height = height
			row.root.Size = UDim2.new(1, 0, 0, height)
			self:_layout()
			return
		end
	end
end

function Section:_drop(component)
	for index, row in ipairs(self._rows) do
		if row.component == component then
			table.remove(self._rows, index)
			self:_layout()
			return
		end
	end
end

function Section:Group(title, description)
	return Group.new(self, title, description)
end

function Section:Destroy()
	if self._destroyed then
		return
	end
	self._destroyed = true
	for index = #self._rows, 1, -1 do
		local row = self._rows[index]
		if row.component and row.component.Destroy then
			pcall(row.component.Destroy, row.component)
		end
		table.remove(self._rows, index)
	end
	if self._root then
		self._root:Destroy()
		self._root = nil
	end
end

function Section:SetTitle(title)
	self._title.Text = tostring(title or "")
end

-- Group --------------------------------------------------------------------
function Group.new(section, title, description)
	local self = setmetatable({
		_kind = "Group",
		_section = section,
		_rows = {},
	}, Group)

	self._root = New("Frame", {
		Name = "Group_" .. tostring(title or "Group"),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
	}, section._body)
	self._header = New("Frame", {
		Name = "GroupHeader",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, Theme.Space.xl),
	}, self._root)
	Label(self._header, {
		Name = "GroupTitle",
		Text = title or "Group",
		Font = Theme.Font.muted,
		TextSize = Theme.Type.muted,
		TextColor3 = Theme.Color.muted,
		Size = UDim2.new(1, 0, 0, Theme.Line.muted),
	})
	if description then
		Label(self._header, {
			Name = "GroupDescription",
			Text = description,
			Font = Theme.Font.muted,
			TextSize = Theme.Type.muted,
			TextColor3 = Theme.Color.muted,
			TextXAlignment = Enum.TextXAlignment.Right,
			Size = UDim2.new(1, 0, 0, Theme.Line.muted),
		})
	end
	New("Frame", {
		Name = "Divider",
		BackgroundColor3 = Theme.Color.lineSoft,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -Theme.Size.hairline),
		Size = UDim2.new(1, 0, 0, Theme.Size.hairline),
	}, self._header)

	self._body = New("Frame", {
		Name = "GroupBody",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, Theme.Space.xl + Theme.Space.sm),
		Size = UDim2.new(1, 0, 0, 0),
	}, self._root)
	Stack(self._body, Theme.Space.sm)

	-- Groups are rows of the parent section too, so height flows upward.
	self._sectionRow = { root = self._root, height = Theme.Size.cardHeader, component = nil, group = self }
	table.insert(section._rows, self._sectionRow)

	self:_layout()
	return self
end

function Group:_layout()
	local bodyHeight = 0
	for index, row in ipairs(self._rows) do
		bodyHeight = bodyHeight + row.height
		if index > 1 then
			bodyHeight = bodyHeight + Theme.Space.sm
		end
	end
	self._body.Size = UDim2.new(1, 0, 0, bodyHeight)
	local total = Theme.Space.xl + Theme.Space.sm + bodyHeight
	self._root.Size = UDim2.new(1, 0, 0, total)
	if self._sectionRow then
		self._sectionRow.height = total
	end
	self._section:_layout()
end

function Group:_place(height, kind, builder)
	local row = New("Frame", {
		Name = kind or "Row",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, height),
	}, self._body)
	local component = Component.new(kind or "Component", row)
	component._section = self
	builder(row, component)
	table.insert(self._rows, { root = row, height = height, component = component })
	self:_layout()
	return component
end

function Group:_resize(component, height)
	for _, row in ipairs(self._rows) do
		if row.component == component then
			row.height = height
			row.root.Size = UDim2.new(1, 0, 0, height)
			self:_layout()
			return
		end
	end
end

function Group:_drop(component)
	for index, row in ipairs(self._rows) do
		if row.component == component then
			table.remove(self._rows, index)
			self:_layout()
			return
		end
	end
end

function Group:Group(title, description)
	return Group.new(self._section, title, description)
end
