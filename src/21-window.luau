-- Window, tabs and sections.
--
-- The window is a CanvasGroup so open/close is one transparency property plus
-- one Position. Drag and resize clamp to the viewport; size and position are
-- saved when the gesture ends.

local Window = {}
Window.__index = Window

local Tab = {}
Tab.__index = Tab

local STATE_FILE = "aurumui_state.json"
local MemoryState = {}
local windowSequence = 0

local function stateKey(title)
	return tostring(title or "Window")
end

local function readState(title)
	local key = stateKey(title)
	local text = Util.readFile(STATE_FILE)
	if text then
		local ok, decoded = pcall(function()
			return Util.service("HttpService"):JSONDecode(text)
		end)
		if ok and type(decoded) == "table" and type(decoded[key]) == "table" then
			return decoded[key]
		end
	end
	return MemoryState[key]
end

local function writeState(title, value)
	local key = stateKey(title)
	MemoryState[key] = value
	if not Util.hasFileApi() then
		return
	end
	local all = {}
	local text = Util.readFile(STATE_FILE)
	if text then
		local ok, decoded = pcall(function()
			return Util.service("HttpService"):JSONDecode(text)
		end)
		if ok and type(decoded) == "table" then
			all = decoded
		end
	end
	all[key] = value
	local encodedOk, encoded = pcall(function()
		return Util.service("HttpService"):JSONEncode(all)
	end)
	if encodedOk and type(encoded) == "string" then
		Util.writeFile(STATE_FILE, encoded)
	end
end

local function titleButton(parent, iconName, x, onClick)
	local button = Button(parent, {
		Name = iconName,
		Size = UDim2.fromOffset(Theme.Size.close, Theme.Size.close),
		Position = UDim2.new(1, x, 0, Theme.Space.md),
		AutoButtonColor = false,
		Selectable = true,
	})
	local hover = New("Frame", {
		Name = "Hover",
		BackgroundColor3 = Theme.Color.hover,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, button)
	Corner(hover, Theme.Radius.inner)
	local icon = Icon(button, iconName, Theme.Color.muted, Theme.Size.iconBox - Theme.Space.xs)
	icon.root.Position = UDim2.fromOffset(
		(Theme.Size.close - (Theme.Size.iconBox - Theme.Space.xs)) / 2,
		(Theme.Size.close - (Theme.Size.iconBox - Theme.Space.xs)) / 2
	)
	button.Activated:Connect(onClick)
	button.MouseEnter:Connect(function()
		Anim.to("title:" .. iconName .. ":hover", hover, "BackgroundTransparency", 0, Theme.Motion.hover, "out")
		icon.tint(Theme.Color.text)
	end)
	button.MouseLeave:Connect(function()
		Anim.to("title:" .. iconName .. ":hover", hover, "BackgroundTransparency", 1, Theme.Motion.hover, "in")
		icon.tint(Theme.Color.muted)
	end)
	return button, icon
end

function Window.new(config)
	config = config or {}
	windowSequence = windowSequence + 1
	local self = setmetatable({
		_kind = "Window",
		_config = config,
		_prefix = "w" .. windowSequence .. ":",
		_tabs = {},
		_active = nil,
		_connections = Connections.new(),
		_collapsed = false,
		_width = Theme.Size.windowW,
		_height = Theme.Size.windowH,
		_minW = Theme.Size.windowMinW,
		_minH = Theme.Size.windowMinH,
		_maxW = Theme.Size.windowMaxW,
		_maxH = Theme.Size.windowMaxH,
		_destroyed = false,
	}, Window)

	local minimum = config.minSize
	if minimum and minimum.X and minimum.Y then
		self._minW = minimum.X
		self._minH = minimum.Y
	end
	local maximum = config.maxSize
	if maximum and maximum.X and maximum.Y then
		self._maxW = maximum.X
		self._maxH = maximum.Y
	end

	local state = readState(config.title or "Window") or {}
	local viewport = Util.viewport()
	local width = Util.clamp(tonumber(state.w) or config.width or Theme.Size.windowW, self._minW, self._maxW)
	local height = Util.clamp(tonumber(state.h) or config.height or Theme.Size.windowH, self._minH, self._maxH)
	width = math.min(width, math.max(viewport.X - Theme.Space.lg, self._minW))
	height = math.min(height, math.max(viewport.Y - Theme.Space.lg, self._minH))
	local x = tonumber(state.x) or math.floor((viewport.X - width) / 2)
	local y = tonumber(state.y) or math.floor((viewport.Y - height) / 2)
	x = Util.clamp(x, 0, math.max(0, viewport.X - width))
	y = Util.clamp(y, 0, math.max(0, viewport.Y - height))

	self._width = width
	self._height = height
	self._x = x
	self._y = y

	local playerGui = Util.service("Players").LocalPlayer:WaitForChild("PlayerGui")
	self._gui = New("ScreenGui", {
		Name = "AurumUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 100,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)

	self._root = New("CanvasGroup", {
		Name = "Window",
		BackgroundColor3 = Theme.Color.bg0,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, height),
		GroupTransparency = 1,
		ClipsDescendants = true,
	}, self._gui)
	Corner(self._root, Theme.Size.windowRadius)
	Stroke(self._root, Theme.Color.line, Theme.Size.hairline, 0.15)

	-- Titlebar ---------------------------------------------------------------
	local titlebar = New("Frame", {
		Name = "Titlebar",
		BackgroundColor3 = Theme.Color.bg1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, Theme.Size.titlebar),
	}, self._root)
	New("Frame", {
		Name = "TitlebarLine",
		BackgroundColor3 = Theme.Color.lineSoft,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -Theme.Size.hairline),
		Size = UDim2.new(1, 0, 0, Theme.Size.hairline),
	}, titlebar)

	local drag = Button(titlebar, {
		Name = "Drag",
		Size = UDim2.new(1, -(Theme.Size.close * 2 + Theme.Space.lg + Theme.Space.md), 0, Theme.Size.titlebar),
		AutoButtonColor = false,
		Active = true,
		Selectable = false,
	})
	New("Frame", {
		Name = "BrandDot",
		BackgroundColor3 = Theme.Color.accent,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, Theme.Space.lg, 0.5, 0),
		Size = UDim2.fromOffset(Theme.Space.sm, Theme.Space.sm),
	}, drag)
	Label(drag, {
		Name = "Title",
		Text = config.title or "AurumUI",
		TextSize = Theme.Type.body,
		Font = Theme.Font.section,
		Position = UDim2.fromOffset(Theme.Space.lg + Theme.Space.sm + Theme.Space.sm, 0),
		Size = UDim2.new(1, -(Theme.Space.lg * 2 + Theme.Space.sm), 1, 0),
	})

	titleButton(titlebar, "close", -Theme.Space.md - Theme.Size.close, function()
		self:Destroy()
	end)
	local collapseIcon = select(2, titleButton(titlebar, "chevronDown", -Theme.Space.md - Theme.Size.close - Theme.Space.sm - Theme.Size.close, function()
		self:SetCollapsed(not self._collapsed)
	end))
	self._collapseIcon = collapseIcon

	-- Sidebar ----------------------------------------------------------------
	local sidebar = New("Frame", {
		Name = "Sidebar",
		BackgroundColor3 = Theme.Color.bg1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, Theme.Size.titlebar),
		Size = UDim2.new(0, Theme.Size.sidebar, 1, -Theme.Size.titlebar),
	}, self._root)
	New("Frame", {
		Name = "SidebarLine",
		BackgroundColor3 = Theme.Color.lineSoft,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -Theme.Size.hairline, 0, 0),
		Size = UDim2.new(0, Theme.Size.hairline, 1, 0),
	}, sidebar)

	local brand = New("Frame", {
		Name = "Brand",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, Theme.Size.brand),
	}, sidebar)
	Label(brand, {
		Name = "Name",
		Text = "AurumUI",
		TextSize = Theme.Type.section,
		Font = Theme.Font.title,
		TextColor3 = Theme.Color.text,
		Position = UDim2.fromOffset(Theme.Space.lg, Theme.Space.md),
		Size = UDim2.new(1, -(Theme.Space.lg * 2), 0, Theme.Line.section),
	})
	Label(brand, {
		Name = "Subtitle",
		Text = config.subtitle or "Miner's Haven",
		TextSize = Theme.Type.muted,
		Font = Theme.Font.muted,
		TextColor3 = Theme.Color.muted,
		Position = UDim2.fromOffset(Theme.Space.lg, Theme.Space.md + Theme.Line.section + Theme.Space.xs),
		Size = UDim2.new(1, -(Theme.Space.lg * 2), 0, Theme.Line.muted),
	})

	self._tabsHost = New("Frame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, Theme.Size.brand + Theme.Space.sm),
		Size = UDim2.new(0, Theme.Size.sidebar, 0, 0),
	}, sidebar)
	Stack(self._tabsHost, Theme.Space.xs)

	self._indicator = New("Frame", {
		Name = "TabIndicator",
		BackgroundColor3 = Theme.Color.accent,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, Theme.Size.brand + Theme.Space.sm),
		Size = UDim2.fromOffset(Theme.Size.indicator, Theme.Space.xl - Theme.Space.xs),
		ZIndex = 3,
	}, sidebar)
	Corner(self._indicator, Theme.Radius.pill)

	Label(sidebar, {
		Name = "Version",
		Text = "v" .. AURUM_VERSION,
		TextSize = Theme.Type.muted,
		Font = Theme.Font.muted,
		TextColor3 = Theme.Color.muted,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, Theme.Space.lg, 1, -Theme.Space.lg),
		Size = UDim2.new(1, -(Theme.Space.lg * 2), 0, Theme.Line.muted),
	})

	-- Content ----------------------------------------------------------------
	self._content = New("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(Theme.Size.sidebar, Theme.Size.titlebar),
		Size = UDim2.new(1, -Theme.Size.sidebar, 1, -Theme.Size.titlebar),
	}, self._root)

	-- Resize grip ------------------------------------------------------------
	local grip = Button(self._root, {
		Name = "Grip",
		Size = UDim2.fromOffset(Theme.Space.xxl, Theme.Space.xxl),
		Position = UDim2.new(1, -Theme.Space.xxl, 1, -Theme.Space.xxl),
		AutoButtonColor = false,
		Active = true,
	})
	local gripIcon = Icon(grip, "grip", Theme.Color.muted, Theme.Size.iconBox)
	gripIcon.root.Position = UDim2.fromOffset(
		(Theme.Space.xxl - Theme.Size.iconBox) / 2 + Theme.Space.xs,
		(Theme.Space.xxl - Theme.Size.iconBox) / 2 + Theme.Space.xs
	)
	self._grip = grip

	-- Drag -------------------------------------------------------------------
	local dragging = false
	local dragStart = Vector2.new(0, 0)
	local dragOrigin = Vector2.new(0, 0)

	self._connections:track(drag.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = Util.service("UserInputService"):GetMouseLocation()
			dragOrigin = Vector2.new(self._x, self._y)
			Anim.cancel(self._prefix .. "pos")
		end
	end)

	local resizing = false
	local resizeStart = Vector2.new(0, 0)
	local resizeOrigin = Vector2.new(0, 0)
	self._connections:track(grip.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			resizing = true
			resizeStart = Util.service("UserInputService"):GetMouseLocation()
			resizeOrigin = Vector2.new(self._width, self._height)
		end
	end)

	self._connections:track(Util.service("UserInputService").InputChanged, function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		local mouse = Util.service("UserInputService"):GetMouseLocation()
		if dragging then
			local delta = mouse - dragStart
			self:_setPosition(dragOrigin.X + delta.X, dragOrigin.Y + delta.Y)
		elseif resizing then
			local delta = mouse - resizeStart
			self:_setSize(resizeOrigin.X + delta.X, resizeOrigin.Y + delta.Y)
		end
	end)

	self._connections:track(Util.service("UserInputService").InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging or resizing then
				dragging = false
				resizing = false
				self:_save()
			end
		end
	end)

	-- Hide key ----------------------------------------------------------------
	self._hideKey = Enum.KeyCode.RightShift
	if config.key == false then
		self._hideKey = nil
	elseif config.key ~= nil then
		self._hideKey = config.key
	end
	self._connections:track(Util.service("UserInputService").InputBegan, function(input)
		if self._hideKey == nil or input.KeyCode ~= self._hideKey then
			return
		end
		local focused = nil
		pcall(function()
			focused = Util.service("UserInputService"):GetFocusedTextBox()
		end)
		if focused then
			return
		end
		self:SetVisible(not self:IsVisible())
	end)

	-- Show -------------------------------------------------------------------
	self._root.Position = UDim2.fromOffset(x, y + Theme.Space.sm)
	Anim.to(self._prefix .. "open", self._root, "GroupTransparency", 0, Theme.Motion.open, "out")
	Anim.to(self._prefix .. "pos", self._root, "Position", UDim2.fromOffset(x, y), Theme.Motion.open, "out")

	return self
end

function Window:_layoutTabs()
	local count = #self._tabs
	self._tabsHost.Size = UDim2.new(
		0,
		Theme.Size.sidebar,
		0,
		count > 0 and (count * Theme.Size.tabRow + (count - 1) * Theme.Space.xs) or 0
	)
end

function Window:_pageWidth()
	return math.max(self._width - Theme.Size.sidebar, Theme.Size.windowMinW - Theme.Size.sidebar)
end

function Window:_setPosition(x, y)
	local viewport = Util.viewport()
	self._x = Util.clamp(x, 0, math.max(0, viewport.X - self._width))
	self._y = Util.clamp(y, 0, math.max(0, viewport.Y - self._height))
	self._root.Position = UDim2.fromOffset(self._x, self._y)
end

function Window:_setSize(width, height)
	local viewport = Util.viewport()
	width = Util.clamp(width, self._minW, math.min(self._maxW, viewport.X))
	height = Util.clamp(height, self._minH, math.min(self._maxH, viewport.Y))
	self._width = width
	self._height = height
	if not self._collapsed then
		self._root.Size = UDim2.fromOffset(width, height)
	end
	self:_setPosition(self._x, self._y)
	for _, tab in ipairs(self._tabs) do
		tab:_layout()
	end
end

function Window:_save()
	writeState(self._config.title or "Window", {
		x = Util.round(self._x),
		y = Util.round(self._y),
		w = Util.round(self._width),
		h = Util.round(self._height),
		collapsed = self._collapsed,
	})
end

function Window:Tab(name, icon)
	local tab = Tab.new(self, name, icon)
	table.insert(self._tabs, tab)
	self:_layoutTabs()
	if #self._tabs == 1 then
		self:SelectTab(1)
	end
	return tab
end

function Window:SelectTab(target)
	local tab = target
	if type(target) == "number" then
		tab = self._tabs[target]
	end
	if not tab then
		return self
	end
	self._active = tab
	for _, candidate in ipairs(self._tabs) do
		candidate:_setActive(candidate == tab)
	end
	Anim.spring(self._prefix .. "indicator", self._indicator, "Position", UDim2.fromOffset(0, tab:_indicatorY()), Theme.Motion.indicator)
	return self
end

function Window:SetTitle(title)
	self._config.title = tostring(title or "")
	local label = self._root:FindFirstChild("Titlebar")
	if label then
		local drag = label:FindFirstChild("Drag")
		local text = drag and drag:FindFirstChild("Title")
		if text then
			text.Text = self._config.title
		end
	end
	return self
end

function Window:SetKey(key)
	self._hideKey = key
	return self
end

function Window:SetVisible(visible)
	self._gui.Enabled = visible ~= false
	return self
end

function Window:IsVisible()
	return self._gui.Enabled
end

function Window:SetCollapsed(collapsed)
	if self._collapsed == (collapsed == true) then
		return self
	end
	self._collapsed = collapsed == true
	local body = self._root:FindFirstChild("Sidebar")
	local content = self._root:FindFirstChild("Content")
	if self._collapsed then
		self._collapseIcon.root.Rotation = 180
		Anim.to(self._prefix .. "size", self._root, "Size", UDim2.fromOffset(self._width, Theme.Size.titlebar), Theme.Motion.open, "inOut", function()
			if self._collapsed then
				if body then
					body.Visible = false
				end
				if content then
					content.Visible = false
				end
			end
		end)
		local titlebar = self._root:FindFirstChild("Titlebar")
		if titlebar then
			local drag = titlebar:FindFirstChild("Drag")
			if drag then
				drag.Size = UDim2.new(1, -(Theme.Size.close * 2 + Theme.Space.lg + Theme.Space.md), 0, Theme.Size.titlebar)
			end
		end
	else
		if body then
			body.Visible = true
		end
		if content then
			content.Visible = true
		end
		self._collapseIcon.root.Rotation = 0
		Anim.to(self._prefix .. "size", self._root, "Size", UDim2.fromOffset(self._width, self._height), Theme.Motion.open, "out")
	end
	self:_save()
	return self
end

function Window:GetSize()
	return Vector2.new(self._width, self._height)
end

function Window:SetSize(width, height)
	self:_setSize(width, height)
	self:_save()
	return self
end

function Window:Notify(opts)
	return Notifications.push(opts)
end

function Window:Destroy()
	if self._destroyed then
		return
	end
	self._destroyed = true
	self:_save()
	Anim.cancelPrefix(self._prefix)
	self._connections:clear()
	for _, tab in ipairs(self._tabs) do
		pcall(tab.Destroy, tab)
	end
	if self._gui then
		self._gui:Destroy()
		self._gui = nil
	end
end

-- Tab ----------------------------------------------------------------------
function Tab.new(window, name, icon)
	local index = #window._tabs + 1
	local self = setmetatable({
		_kind = "Tab",
		_window = window,
		_name = tostring(name or "Tab"),
		_iconName = icon,
		_sections = {},
		_index = index,
	}, Tab)

	local host = window._tabsHost
	self._button = Button(host, {
		Name = "Tab_" .. self._name,
		BackgroundColor3 = Theme.Color.bg3,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, Theme.Size.tabRow),
		AutoButtonColor = false,
		Selectable = true,
	})
	self._button.LayoutOrder = index
	Corner(self._button, Theme.Radius.control)

	self._hover = New("Frame", {
		Name = "Hover",
		BackgroundColor3 = Theme.Color.hover,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 0,
	}, self._button)
	Corner(self._hover, Theme.Radius.control)

	local textX = Theme.Space.lg
	if icon then
		textX = Theme.Space.lg + Theme.Size.tabIcon + Theme.Space.sm
		self._icon = Icon(self._button, icon, Theme.Color.muted, Theme.Size.tabIcon)
		self._icon.root.Position = UDim2.fromOffset(Theme.Space.lg, (Theme.Size.tabRow - Theme.Size.tabIcon) / 2)
	else
		self._icon = nil
	end
	self._label = Label(self._button, {
		Name = "Label",
		Text = self._name,
		TextSize = Theme.Type.body,
		Font = Theme.Font.body,
		TextColor3 = Theme.Color.muted,
		Position = UDim2.fromOffset(textX, 0),
		Size = UDim2.new(1, -(textX + Theme.Space.sm), 1, 0),
	})

	self._page = New("ScrollingFrame", {
		Name = "Page_" .. self._name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.fromOffset(window:_pageWidth(), 0),
		ScrollBarThickness = Theme.Size.scrollbar,
		ScrollBarImageColor3 = Theme.Color.line,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		Visible = false,
	}, window._content)
	Pad(self._page, Theme.Size.pagePad, Theme.Size.pagePad, Theme.Size.pagePad, Theme.Size.pagePad)
	Stack(self._page, Theme.Space.lg)

	local header = New("Frame", {
		Name = "PageHeader",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -(Theme.Size.pagePad * 2), 0, Theme.Size.pageHeader),
	}, self._page)
	header.LayoutOrder = 0
	Label(header, {
		Name = "PageTitle",
		Text = self._name,
		TextSize = Theme.Type.title,
		Font = Theme.Font.title,
		TextColor3 = Theme.Color.text,
		Size = UDim2.new(1, 0, 0, Theme.Line.title),
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	Label(header, {
		Name = "PageNote",
		Text = window._config.subtitle or "",
		TextSize = Theme.Type.muted,
		Font = Theme.Font.muted,
		TextColor3 = Theme.Color.muted,
		Position = UDim2.fromOffset(0, Theme.Line.title + Theme.Space.xs),
		Size = UDim2.new(1, 0, 0, Theme.Line.muted),
	})

	self._content = self._page

	self._connections = Connections.new()
	self._connections:track(self._button.Activated, function()
		window:SelectTab(self)
	end)
	self._connections:track(self._button.MouseEnter, function()
		if window._active ~= self then
			Anim.to("tab:" .. index .. ":hover", self._hover, "BackgroundTransparency", 0, Theme.Motion.hover, "out")
		end
	end)
	self._connections:track(self._button.MouseLeave, function()
		Anim.to("tab:" .. index .. ":hover", self._hover, "BackgroundTransparency", 1, Theme.Motion.hover, "in")
	end)

	self:_layout()
	return self
end

function Tab:_indicatorY()
	return Theme.Size.brand + Theme.Space.sm + (self._index - 1) * (Theme.Size.tabRow + Theme.Space.xs) + (Theme.Size.tabRow - (Theme.Space.xl - Theme.Space.xs)) / 2
end

function Tab:_layout()
	local sectionsHeight = 0
	for index, section in ipairs(self._sections) do
		sectionsHeight = sectionsHeight + section._root.Size.Y.Offset
		if index > 1 then
			sectionsHeight = sectionsHeight + Theme.Space.lg
		end
	end
	local total = Theme.Size.pagePad * 2 + Theme.Size.pageHeader + (#self._sections > 0 and Theme.Space.lg + sectionsHeight or 0)
	self._page.CanvasSize = UDim2.fromOffset(self._window:_pageWidth(), total)
end

function Tab:_setActive(active)
	self._page.Visible = active
	if active then
		self._label.TextColor3 = Theme.Color.text
		self._label.Font = Theme.Font.section
		self._hover.BackgroundTransparency = 1
		if self._icon then
			self._icon.tint(Theme.Color.accent)
		end
	else
		self._label.TextColor3 = Theme.Color.muted
		self._label.Font = Theme.Font.body
		if self._icon then
			self._icon.tint(Theme.Color.muted)
		end
	end
end

function Tab:Section(title, opts)
	local section = Section.new(self, title, opts)
	table.insert(self._sections, section)
	section._root.LayoutOrder = #self._sections
	self:_layout()
	return section
end

function Tab:SetNote(note)
	local header = self._page:FindFirstChild("PageHeader")
	if header then
		local label = header:FindFirstChild("PageNote")
		if label then
			label.Text = tostring(note or "")
		end
	end
end

function Tab:Select()
	self._window:SelectTab(self)
	return self
end

function Tab:Destroy()
	self._connections:clear()
	for _, section in ipairs(self._sections) do
		pcall(section.Destroy, section)
	end
	self._sections = {}
	if self._page then
		self._page:Destroy()
	end
	if self._button then
		self._button:Destroy()
	end
end
