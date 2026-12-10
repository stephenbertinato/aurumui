-- tests/mock/roblox.luau
-- A small headless model of the Roblox instance tree, enough to build the real
-- AurumUI library and measure its geometry. It is NOT a Roblox emulator: no
-- rendering, no input, no tweening. Geometry is computed by tests/mock/layout.luau.

local Mock = {}
Mock.instances = {}
Mock.created = 0

-- ---------------------------------------------------------------------------
-- Vector2
-- ---------------------------------------------------------------------------
local Vector2 = {}
local V2Methods = {}
local function newV2(x, y)
	return setmetatable({ X = x or 0, Y = y or 0 }, Vector2)
end
Vector2.__index = function(self, key)
	if key == "Magnitude" then
		return math.sqrt(self.X * self.X + self.Y * self.Y)
	end
	if key == "Unit" then
		local m = math.sqrt(self.X * self.X + self.Y * self.Y)
		if m == 0 then return newV2(0, 0) end
		return newV2(self.X / m, self.Y / m)
	end
	return V2Methods[key]
end
Vector2.__add = function(a, b) return newV2(a.X + b.X, a.Y + b.Y) end
Vector2.__sub = function(a, b) return newV2(a.X - b.X, a.Y - b.Y) end
Vector2.__mul = function(a, b)
	if type(b) == "number" then return newV2(a.X * b, a.Y * b) end
	return newV2(a.X * b.X, a.Y * b.Y)
end
Vector2.__div = function(a, b)
	if type(b) == "number" then return newV2(a.X / b, a.Y / b) end
	return newV2(a.X / b.X, a.Y / b.Y)
end
Vector2.__unm = function(a) return newV2(-a.X, -a.Y) end
Vector2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
Vector2.__tostring = function(a) return string.format("Vector2(%g, %g)", a.X, a.Y) end
function V2Methods:Lerp(other, t)
	return newV2(self.X + (other.X - self.X) * t, self.Y + (other.Y - self.Y) * t)
end
function V2Methods:Dot(other) return self.X * other.X + self.Y * other.Y end
Vector2.new = newV2
Vector2.zero = newV2(0, 0)
Vector2.one = newV2(1, 1)

-- ---------------------------------------------------------------------------
-- UDim / UDim2
-- ---------------------------------------------------------------------------
local UDim = {}
UDim.__index = UDim
local function newUDim(scale, offset)
	return setmetatable({ Scale = scale or 0, Offset = offset or 0 }, UDim)
end
UDim.__add = function(a, b) return newUDim(a.Scale + b.Scale, a.Offset + b.Offset) end
UDim.__sub = function(a, b) return newUDim(a.Scale - b.Scale, a.Offset - b.Offset) end
UDim.__eq = function(a, b) return a.Scale == b.Scale and a.Offset == b.Offset end
UDim.__tostring = function(a) return string.format("UDim(%g, %g)", a.Scale, a.Offset) end
UDim.new = newUDim

local UDim2 = {}
local U2Methods = {}
UDim2.__index = function(self, key)
	if key == "Width" then return self.X end
	if key == "Height" then return self.Y end
	return U2Methods[key]
end
UDim2.__add = function(a, b)
	return setmetatable({ X = a.X + b.X, Y = a.Y + b.Y }, UDim2)
end
UDim2.__sub = function(a, b)
	return setmetatable({ X = a.X - b.X, Y = a.Y - b.Y }, UDim2)
end
UDim2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
UDim2.__tostring = function(a)
	return string.format("UDim2(%g, %g, %g, %g)", a.X.Scale, a.X.Offset, a.Y.Scale, a.Y.Offset)
end
function U2Methods:Lerp(other, t)
	return UDim2.new(
		self.X.Scale + (other.X.Scale - self.X.Scale) * t,
		self.X.Offset + (other.X.Offset - self.X.Offset) * t,
		self.Y.Scale + (other.Y.Scale - self.Y.Scale) * t,
		self.Y.Offset + (other.Y.Offset - self.Y.Offset) * t
	)
end
local function newUDim2(xs, xo, ys, yo)
	return setmetatable({ X = newUDim(xs, xo), Y = newUDim(ys, yo) }, UDim2)
end
UDim2.new = newUDim2
UDim2.fromOffset = function(w, h) return newUDim2(0, w, 0, h) end
UDim2.fromScale = function(x, y) return newUDim2(x, 0, y, 0) end
UDim2.fromOffsetAndScale = function() return newUDim2(0, 0, 0, 0) end

-- ---------------------------------------------------------------------------
-- Color3 / ColorSequence
-- ---------------------------------------------------------------------------
local Color3 = {}
local C3Methods = {}
local function newColor(r, g, b)
	return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, Color3)
end
Color3.__index = function(self, key)
	if key == "r" then return self.R end
	if key == "g" then return self.G end
	if key == "b" then return self.B end
	return C3Methods[key]
end
Color3.__eq = function(a, b) return a.R == b.R and a.G == b.G and a.B == b.B end
Color3.__tostring = function(a)
	return string.format("Color3(%d, %d, %d)", math.floor(a.R * 255 + 0.5), math.floor(a.G * 255 + 0.5), math.floor(a.B * 255 + 0.5))
end
Color3.new = newColor
Color3.fromRGB = function(r, g, b)
	return newColor(math.clamp((r or 0) / 255, 0, 1), math.clamp((g or 0) / 255, 0, 1), math.clamp((b or 0) / 255, 0, 1))
end
Color3.fromHSV = function(h, s, v)
	local i = math.floor(h * 6)
	local f = h * 6 - i
	local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
	local r, g, b = 0, 0, 0
	local m = i % 6
	if m == 0 then r, g, b = v, t, p
	elseif m == 1 then r, g, b = q, v, p
	elseif m == 2 then r, g, b = p, v, t
	elseif m == 3 then r, g, b = p, q, v
	elseif m == 4 then r, g, b = t, p, v
	else r, g, b = v, p, q end
	return newColor(r, g, b)
end
Color3.fromHex = function(hex)
	local clean = tostring(hex):gsub("#", ""):gsub("%s", "")
	if #clean == 3 then
		clean = clean:sub(1, 1):rep(2) .. clean:sub(2, 2):rep(2) .. clean:sub(3, 3):rep(2)
	end
	local r = tonumber(clean:sub(1, 2), 16) or 0
	local g = tonumber(clean:sub(3, 4), 16) or 0
	local b = tonumber(clean:sub(5, 6), 16) or 0
	return Color3.fromRGB(r, g, b)
end
function C3Methods:Lerp(other, t)
	return newColor(
		self.R + (other.R - self.R) * t,
		self.G + (other.G - self.G) * t,
		self.B + (other.B - self.B) * t
	)
end
function C3Methods:ToHex()
	local function h(v) return string.format("%02X", math.floor(math.clamp(v, 0, 1) * 255 + 0.5)) end
	return h(self.R) .. h(self.G) .. h(self.B)
end

local ColorSequenceKeypoint = {}
ColorSequenceKeypoint.__index = ColorSequenceKeypoint
ColorSequenceKeypoint.new = function(time, color)
	return setmetatable({ Time = time, Value = color }, ColorSequenceKeypoint)
end
local ColorSequence = {}
ColorSequence.new = function(a, b)
	if type(a) == "table" and a[1] then
		return { Keypoints = a }
	end
	return { Keypoints = { ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(1, b or a) } }
end
local NumberSequenceKeypoint = {}
NumberSequenceKeypoint.new = function(time, value)
	return { Time = time, Value = value }
end
local NumberSequence = {}
NumberSequence.new = function(a, b)
	if type(a) == "table" then return { Keypoints = a } end
	return { Keypoints = { NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b or a) } }
end

-- ---------------------------------------------------------------------------
-- Enum (items are created on demand and cached, so identity comparisons work)
-- ---------------------------------------------------------------------------
local enumCache = {}
local enumCategoryMT = {}
enumCategoryMT.__index = function(self, item)
	local key = rawget(self, "__name") .. "." .. tostring(item)
	local value = enumCache[key]
	if not value then
		value = { Name = tostring(item), Value = 0, EnumType = rawget(self, "__name") }
		enumCache[key] = value
	end
	return value
end
enumCategoryMT.__tostring = function(self) return "Enum." .. rawget(self, "__name") end
local function enumCategory(name)
	return setmetatable({ __name = name }, enumCategoryMT)
end
local Enum = setmetatable({}, {
	__index = function(self, name)
		local cat = enumCategory(name)
		rawset(self, name, cat)
		return cat
	end,
})

-- Fonts are Enum items but the text metric code reads .Name, which is enough.
Enum.Font = enumCategory("Font")

-- ---------------------------------------------------------------------------
-- Signals
-- ---------------------------------------------------------------------------
local function newSignal(debugName)
	local signal = { _handlers = {}, _name = debugName or "signal", fired = 0 }
	function signal:Connect(fn)
		local conn = { Connected = true, _fn = fn }
		function conn:Disconnect()
			if not self.Connected then return end
			self.Connected = false
			for i, other in ipairs(signal._handlers) do
				if other == self then
					table.remove(signal._handlers, i)
					break
				end
			end
		end
		table.insert(signal._handlers, conn)
		return conn
	end
	function signal:Once(fn)
		local conn
		conn = self:Connect(function(...)
			conn:Disconnect()
			fn(...)
		end)
		return conn
	end
	function signal:Wait() return nil end
	function signal:Fire(...)
		self.fired = self.fired + 1
		for _, conn in ipairs(self._handlers) do
			if conn.Connected then
				local ok, err = pcall(conn._fn, ...)
				if not ok then
					print("[mock] handler error in " .. self._name .. ": " .. tostring(err))
				end
			end
		end
	end
	return signal
end
Mock.newSignal = newSignal

-- ---------------------------------------------------------------------------
-- Instance classes
-- ---------------------------------------------------------------------------
local CLASS_PARENT = {
	Instance = nil,
	GuiBase2d = "Instance",
	GuiObject = "GuiBase2d",
	GuiButton = "GuiObject",
	LayerCollector = "Instance",
	Frame = "GuiObject",
	CanvasGroup = "GuiObject",
	TextLabel = "GuiObject",
	TextButton = "GuiButton",
	TextBox = "GuiObject",
	ImageLabel = "GuiObject",
	ImageButton = "GuiButton",
	ScrollingFrame = "GuiObject",
	VideoFrame = "GuiObject",
	ViewportFrame = "GuiObject",
	ScreenGui = "LayerCollector",
	BillboardGui = "LayerCollector",
	SurfaceGui = "LayerCollector",
	PlayerGui = "LayerCollector",
	CoreGui = "Instance",
	UIComponent = "Instance",
	UIPadding = "UIComponent",
	UIListLayout = "UIComponent",
	UIGridLayout = "UIComponent",
	UICorner = "UIComponent",
	UIStroke = "UIComponent",
	UIGradient = "UIComponent",
	UIScale = "UIComponent",
	UIAspectRatioConstraint = "UIComponent",
	UITextSizeConstraint = "UIComponent",
	Folder = "Instance",
	Camera = "Instance",
}

local EVENT_NAMES = {
	Activated = true,
	MouseButton1Click = true,
	MouseButton1Down = true,
	MouseButton1Up = true,
	MouseButton2Click = true,
	MouseEnter = true,
	MouseLeave = true,
	InputBegan = true,
	InputEnded = true,
	InputChanged = true,
	Focused = true,
	FocusLost = true,
	Changed = true,
	ChildAdded = true,
	ChildRemoved = true,
	DescendantAdded = true,
	Destroying = true,
	MouseWheelForward = true,
	MouseWheelBackward = true,
	TextChanged = true,
	SelectionChanged = true,
}

local Color3White = newColor(1, 1, 1)
local DEFAULTS = {
	Size = newUDim2(0, 0, 0, 0),
	Position = newUDim2(0, 0, 0, 0),
	AnchorPoint = newV2(0, 0),
	Visible = true,
	BackgroundColor3 = Color3White,
	BackgroundTransparency = 0,
	BorderSizePixel = 1,
	BorderColor3 = newColor(0.1, 0.16, 0.2),
	ClipsDescendants = false,
	ZIndex = 1,
	LayoutOrder = 0,
	Text = "",
	TextColor3 = Color3White,
	TextSize = 14,
	TextTransparency = 0,
	TextWrapped = false,
	TextTruncate = Enum.TextTruncate.None,
	RichText = false,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextYAlignment = Enum.TextYAlignment.Center,
	Font = Enum.Font.Gotham,
	PlaceholderText = "",
	PlaceholderColor3 = newColor(0.7, 0.7, 0.7),
	PlaceholderTransparency = 0,
	ClearTextOnFocus = true,
	MultiLine = false,
	Image = "",
	ImageColor3 = Color3White,
	ImageTransparency = 0,
	ImageRectSize = newV2(0, 0),
	ImageRectOffset = newV2(0, 0),
	ScaleType = Enum.ScaleType.Stretch,
	Rotation = 0,
	Active = false,
	Selectable = false,
	AutoButtonColor = true,
	Interactable = true,
	CanvasSize = newUDim2(0, 0, 0, 0),
	CanvasPosition = newV2(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.None,
	ScrollingDirection = Enum.ScrollingDirection.XY,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = Color3White,
	ScrollBarImageTransparency = 0,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
	PaddingTop = newUDim(0, 0),
	PaddingBottom = newUDim(0, 0),
	PaddingLeft = newUDim(0, 0),
	PaddingRight = newUDim(0, 0),
	Padding = newUDim(0, 0),
	FillDirection = Enum.FillDirection.Vertical,
	HorizontalAlignment = Enum.HorizontalAlignment.Left,
	VerticalAlignment = Enum.VerticalAlignment.Top,
	SortOrder = Enum.SortOrder.LayoutOrder,
	CornerRadius = newUDim(0, 0),
	Thickness = 1,
	Color = Color3White,
	Transparency = 0,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
	LineJoinMode = Enum.LineJoinMode.Round,
	GroupTransparency = 0,
	IgnoreGuiInset = false,
	DisplayOrder = 1,
	ResetOnSpawn = false,
	Name = "",
}

local INSTANCE_METHODS = {}

local function getEvent(inst, key)
	local event = inst._events[key]
	if not event then
		event = newSignal(inst.ClassName .. "." .. key)
		inst._events[key] = event
	end
	return event
end

local function isGuiObject(inst)
	if not inst then return false end
	local cls = rawget(inst, "ClassName")
	while cls do
		if cls == "GuiObject" then return true end
		cls = CLASS_PARENT[cls]
	end
	return false
end
Mock.isGuiObject = isGuiObject

local INSTANCE_MT = {}

INSTANCE_MT.__index = function(self, key)
	if key == "ClassName" then return rawget(self, "ClassName") end
	if key == "Parent" then return rawget(self, "_parent") end
	if key == "AbsoluteSize" then return newV2(0, 0) end
	if key == "AbsolutePosition" then return newV2(0, 0) end
	local method = INSTANCE_METHODS[key]
	if method then return method end
	if EVENT_NAMES[key] then return getEvent(self, key) end
	local props = rawget(self, "_props")
	local value = props[key]
	if value ~= nil then return value end
	local default = DEFAULTS[key]
	if default ~= nil then return default end
	return nil
end

INSTANCE_MT.__newindex = function(self, key, value)
	if key == "Parent" then
		local old = rawget(self, "_parent")
		if old == value then return end
		if old then
			for i, child in ipairs(old._children) do
				if child == self then
					table.remove(old._children, i)
					break
				end
			end
			getEvent(old, "ChildRemoved"):Fire(self)
		end
		rawset(self, "_parent", value)
		if value then
			table.insert(value._children, self)
			getEvent(value, "ChildAdded"):Fire(self)
		end
		return
	end
	local props = rawget(self, "_props")
	props[key] = value
	getEvent(self, "Changed"):Fire(key)
	local signal = self._changed[key]
	if signal then signal:Fire(value) end
end

INSTANCE_MT.__tostring = function(self)
	return rawget(self, "ClassName") .. ":" .. tostring(rawget(self, "_props").Name or "?")
end

function INSTANCE_METHODS:IsA(className)
	local cls = rawget(self, "ClassName")
	while cls do
		if cls == className then return true end
		cls = CLASS_PARENT[cls]
	end
	return false
end

function INSTANCE_METHODS:GetChildren()
	local copy = {}
	for i, child in ipairs(self._children) do copy[i] = child end
	return copy
end

function INSTANCE_METHODS:GetDescendants()
	local out = {}
	local function walk(node)
		for _, child in ipairs(node._children) do
			table.insert(out, child)
			walk(child)
		end
	end
	walk(self)
	return out
end

function INSTANCE_METHODS:FindFirstChild(name, recursive)
	for _, child in ipairs(self._children) do
		if child._props.Name == name then return child end
	end
	if recursive then
		for _, child in ipairs(self._children) do
			local found = child:FindFirstChild(name, true)
			if found then return found end
		end
	end
	return nil
end

function INSTANCE_METHODS:FindFirstChildOfClass(className)
	for _, child in ipairs(self._children) do
		if rawget(child, "ClassName") == className then return child end
	end
	return nil
end

function INSTANCE_METHODS:FindFirstChildWhichIsA(className, recursive)
	for _, child in ipairs(self._children) do
		if child:IsA(className) then return child end
	end
	if recursive then
		for _, child in ipairs(self._children) do
			local found = child:FindFirstChildWhichIsA(className, true)
			if found then return found end
		end
	end
	return nil
end

function INSTANCE_METHODS:WaitForChild(name)
	return self:FindFirstChild(name)
end

function INSTANCE_METHODS:GetPropertyChangedSignal(property)
	local signals = self._changed
	local signal = signals[property]
	if not signal then
		signal = newSignal((self._props.Name or self.ClassName) .. "." .. property)
		signals[property] = signal
	end
	return signal
end

function INSTANCE_METHODS:GetAttribute(name) return self._attrs and self._attrs[name] end

function INSTANCE_METHODS:SetAttribute(name, value)
	self._attrs = self._attrs or {}
	self._attrs[name] = value
end

function INSTANCE_METHODS:CaptureFocus()
	getEvent(self, "Focused"):Fire()
end

function INSTANCE_METHODS:ReleaseFocus()
	getEvent(self, "FocusLost"):Fire()
end

function INSTANCE_METHODS:ClearAllChildren()
	for _, child in ipairs(self._children) do
		child.Parent = nil
	end
	self._children = {}
end

function INSTANCE_METHODS:Destroy()
	if rawget(self, "_destroyed") then return end
	rawset(self, "_destroyed", true)
	getEvent(self, "Destroying"):Fire()
	for _, child in ipairs(self._children) do
		child:Destroy()
	end
	self.Parent = nil
	self._children = {}
end

local function makeInstance(className, parent)
	local inst = setmetatable({
		ClassName = className,
		_props = { Name = className },
		_children = {},
		_events = {},
		_changed = {},
		_parent = nil,
		_destroyed = false,
	}, INSTANCE_MT)
	Mock.created = Mock.created + 1
	table.insert(Mock.instances, inst)
	if parent then inst.Parent = parent end
	return inst
end
Mock.newInstance = makeInstance

local Instance = {
	new = function(className, parent) return makeInstance(className, parent) end,
}
Mock.Instance = Instance

-- ---------------------------------------------------------------------------
-- Text measurement (approximates Gotham at the requested TextSize)
-- ---------------------------------------------------------------------------
local function glyphFactor(ch)
	if ch == " " then return 0.3 end
	if ch:match("%u") then return 0.62 end
	if ch:match("%d") then return 0.56 end
	if ch == "i" or ch == "l" or ch == "j" or ch == "t" or ch == "f" or ch == "I" then return 0.3 end
	if ch == "m" or ch == "w" or ch == "M" or ch == "W" then return 0.82 end
	if ch:match("[%.,:;'!|]") then return 0.28 end
	return 0.52
end

local function measureLine(text, size)
	text = tostring(text or "")
	local width = 0
	for i = 1, #text do
		width = width + glyphFactor(text:sub(i, i)) * size
	end
	return width
end

local function measureText(text, size, font, frameSize)
	text = tostring(text or "")
	size = tonumber(size) or 14
	local lines = {}
	for line in (text .. "\n"):gmatch("(.-)\n") do
		table.insert(lines, line)
	end
	if #lines == 0 then lines = { "" } end
	local available = frameSize and frameSize.X or 0
	if available and available > 0 then
		local wrapped = {}
		for _, line in ipairs(lines) do
			local current = ""
			for word in line:gmatch("%S+") do
				local candidate = (current == "" and word) or (current .. " " .. word)
				if measureLine(candidate, size) > available and current ~= "" then
					table.insert(wrapped, current)
					current = word
				else
					current = candidate
				end
			end
			table.insert(wrapped, current)
		end
		lines = wrapped
	end
	local widest = 0
	for _, line in ipairs(lines) do
		widest = math.max(widest, measureLine(line, size))
	end
	return newV2(widest, #lines * size * 1.2)
end

Mock.measureText = measureText

local TextService = {
	GetTextSize = function(self, text, size, font, frameSize)
		return measureText(text, size, font, frameSize)
	end,
}

-- ---------------------------------------------------------------------------
-- Services
-- ---------------------------------------------------------------------------
local camera = {
	ClassName = "Camera",
	ViewportSize = newV2(1920, 1080),
	_changed = {},
}
function camera:GetPropertyChangedSignal(prop)
	local signal = self._changed[prop]
	if not signal then
		signal = newSignal("Camera." .. tostring(prop))
		self._changed[prop] = signal
	end
	return signal
end
function camera:Fire(prop) end

local workspace = makeInstance("Workspace")
workspace:FindFirstChild("Camera")
Mock.camera = camera
Mock.workspace = workspace

local PlayerGui = makeInstance("PlayerGui")
PlayerGui._props.Name = "PlayerGui"

local player = {
	Name = "LayoutTest",
	UserId = 1,
	PlayerGui = PlayerGui,
	Character = nil,
}
function player:FindFirstChild(name)
	if name == "PlayerGui" then return PlayerGui end
	return nil
end
function player:WaitForChild(name)
	return self:FindFirstChild(name)
end

local RenderStepped = newSignal("RenderStepped")
local Heartbeat = newSignal("Heartbeat")
local InputBegan = newSignal("InputBegan")
local InputEnded = newSignal("InputEnded")
local InputChanged = newSignal("InputChanged")

local RunService = {
	RenderStepped = RenderStepped,
	Heartbeat = Heartbeat,
	Stepped = newSignal("Stepped"),
	IsStudio = false,
	IsClient = function() return true end,
	IsServer = function() return false end,
}
local UserInputService = {
	InputBegan = InputBegan,
	InputEnded = InputEnded,
	InputChanged = InputChanged,
	TouchEnabled = false,
	MouseEnabled = true,
	KeyboardEnabled = true,
	GamepadEnabled = false,
	GetMouseLocation = function() return newV2(0, 0) end,
	GetFocusedTextBox = function() return nil end,
}
local GuiService = {
	GetGuiInset = function() return newV2(0, 36) end,
	TopbarInset = newV2(0, 36),
	SelectedObject = nil,
}

-- ---------------------------------------------------------------------------
-- Real JSON (the config tests need it) and an in-memory file system.
-- ---------------------------------------------------------------------------
local function jsonEscape(text)
	return (tostring(text):gsub('[%c"\\]', function(char)
		if char == '"' then return '\\"' end
		if char == "\\" then return "\\\\" end
		if char == "\n" then return "\\n" end
		if char == "\r" then return "\\r" end
		if char == "\t" then return "\\t" end
		return string.format("\\u%04x", string.byte(char))
	end))
end

local function jsonEncode(value)
	local kind = type(value)
	if value == nil then
		return "null"
	elseif kind == "boolean" then
		return value and "true" or "false"
	elseif kind == "number" then
		return tostring(value)
	elseif kind == "string" then
		return '"' .. jsonEscape(value) .. '"'
	elseif kind ~= "table" then
		return '"' .. jsonEscape(tostring(value)) .. '"'
	end
	local count = 0
	for _ in pairs(value) do
		count = count + 1
	end
	local isArray = count > 0 and #value == count
	local parts = {}
	if isArray then
		for index = 1, #value do
			parts[index] = jsonEncode(value[index])
		end
		return "[" .. table.concat(parts, ",") .. "]"
	end
	local keys = {}
	for key in pairs(value) do
		if type(key) == "string" then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	for index, key in ipairs(keys) do
		parts[index] = '"' .. jsonEscape(key) .. '":' .. jsonEncode(value[key])
	end
	return "{" .. table.concat(parts, ",") .. "}"
end

local function jsonDecode(text)
	local position = 1
	local function skip()
		while position <= #text and string.match(string.sub(text, position, position), "%s") do
			position = position + 1
		end
	end
	local parseValue
	local function parseString()
		position = position + 1
		local out = {}
		while position <= #text do
			local char = string.sub(text, position, position)
			if char == '"' then
				position = position + 1
				return table.concat(out)
			elseif char == "\\" then
				local nextChar = string.sub(text, position + 1, position + 1)
				if nextChar == "n" then
					table.insert(out, "\n")
				elseif nextChar == "t" then
					table.insert(out, "\t")
				elseif nextChar == "r" then
					table.insert(out, "\r")
				elseif nextChar == "u" then
					local hex = string.sub(text, position + 2, position + 5)
					table.insert(out, utf8 and utf8.char(tonumber(hex, 16)) or "?")
					position = position + 4
				else
					table.insert(out, nextChar)
				end
				position = position + 2
			else
				table.insert(out, char)
				position = position + 1
			end
		end
		error("unterminated string")
	end
	local function parseNumber()
		local start = position
		while position <= #text and string.match(string.sub(text, position, position), "[-+0-9%.eE]") do
			position = position + 1
		end
		return tonumber(string.sub(text, start, position - 1))
	end
	parseValue = function()
		skip()
		local char = string.sub(text, position, position)
		if char == "{" then
			position = position + 1
			local object = {}
			skip()
			if string.sub(text, position, position) == "}" then
				position = position + 1
				return object
			end
			while true do
				skip()
				local key = parseString()
				skip()
				if string.sub(text, position, position) ~= ":" then
					error("expected colon")
				end
				position = position + 1
				object[key] = parseValue()
				skip()
				local sep = string.sub(text, position, position)
				position = position + 1
				if sep == "}" then
					return object
				elseif sep ~= "," then
					error("expected comma")
				end
			end
		elseif char == "[" then
			position = position + 1
			local array = {}
			skip()
			if string.sub(text, position, position) == "]" then
				position = position + 1
				return array
			end
			while true do
				table.insert(array, parseValue())
				skip()
				local sep = string.sub(text, position, position)
				position = position + 1
				if sep == "]" then
					return array
				elseif sep ~= "," then
					error("expected comma")
				end
			end
		elseif char == '"' then
			return parseString()
		elseif string.sub(text, position, position + 3) == "true" then
			position = position + 4
			return true
		elseif string.sub(text, position, position + 4) == "false" then
			position = position + 5
			return false
		elseif string.sub(text, position, position + 3) == "null" then
			position = position + 4
			return nil
		elseif char == "" then
			error("unexpected end")
		else
			return parseNumber()
		end
	end
	local ok, value = pcall(parseValue)
	if not ok then
		return nil
	end
	return value
end

local FileSystem = {}
local files = {}
local failOn = nil

function FileSystem.reset()
	files = {}
	failOn = nil
end

function FileSystem.fail(name)
	failOn = name
end

function FileSystem.write(name, contents)
	if failOn == name then
		failOn = nil
		error("mock: disk write failed")
	end
	files[name] = contents
end

function FileSystem.read(name)
	return files[name] or error("mock: no such file")
end

function FileSystem.exists(name)
	return files[name] ~= nil
end

function FileSystem.remove(name)
	files[name] = nil
end

function FileSystem.dump()
	return files
end

Mock.fs = FileSystem
Mock.jsonEncode = jsonEncode
Mock.jsonDecode = jsonDecode

local HttpService = {
	JSONEncode = function(self, value) return jsonEncode(value) end,
	JSONDecode = function(self, text) return jsonDecode(text) end,
	GenerateGUID = function() return "{00000000-0000-0000-0000-000000000000}" end,
}
local StarterGui = {
	SetCoreGuiEnabled = function() end,
	ResetPlayerGuiOnSpawn = false,
}
local CoreGui = makeInstance("CoreGui")
CoreGui._props.Name = "CoreGui"

local services = {
	RunService = RunService,
	UserInputService = UserInputService,
	TextService = TextService,
	GuiService = GuiService,
	HttpService = HttpService,
	StarterGui = StarterGui,
	CoreGui = CoreGui,
	Workspace = workspace,
	Players = { LocalPlayer = player, GetPlayers = function() return { player } end },
	TweenService = nil,
}

local game = {
	GetService = function(self, name)
		local service = services[name]
		if service == nil and name ~= "TweenService" then
			service = makeInstance(name)
			services[name] = service
		end
		return service
	end,
	IsLoaded = function() return true end,
	PlaceId = 0,
	JobId = "layout-test",
}
Mock.game = game
Mock.services = services
Mock.player = player
Mock.playerGui = PlayerGui
Mock.coreGui = CoreGui

-- ---------------------------------------------------------------------------
-- Task library
-- ---------------------------------------------------------------------------
local taskLib = {
	spawn = function(fn, ...)
		local co = coroutine.create(fn)
		local ok, err = coroutine.resume(co, ...)
		if not ok then print("[mock] task.spawn error: " .. tostring(err)) end
		return co
	end,
	defer = function(fn, ...)
		local co = coroutine.create(fn)
		coroutine.resume(co, ...)
		return co
	end,
	delay = function() return nil end,
	wait = function() return 0 end,
	cancel = function() end,
}

-- ---------------------------------------------------------------------------
-- Viewport control + stepping
-- ---------------------------------------------------------------------------
function Mock.setViewport(width, height)
	camera.ViewportSize = newV2(width, height)
	Mock.viewport = camera.ViewportSize
	local signal = camera._changed.ViewportSize
	if signal then signal:Fire(camera.ViewportSize) end
	return camera.ViewportSize
end
Mock.viewport = camera.ViewportSize
workspace.CurrentCamera = camera

function Mock.step(dt)
	dt = dt or (1 / 60)
	RenderStepped:Fire(dt)
	Heartbeat:Fire(dt)
end

function Mock.settle(frames)
	frames = frames or 180
	for _ = 1, frames do Mock.step(1 / 60) end
end

function Mock.fire(inst, eventName, ...)
	getEvent(inst, eventName):Fire(...)
end

function Mock.countClass(className)
	local count = 0
	for _, inst in ipairs(Mock.instances) do
		if inst.ClassName == className then count = count + 1 end
	end
	return count
end

function Mock.screenRoot()
	for i = #Mock.instances, 1, -1 do
		local inst = Mock.instances[i]
		if inst.ClassName == "ScreenGui" and inst.Parent ~= nil then return inst end
	end
	return nil
end

-- ---------------------------------------------------------------------------
-- Globals table (the bundler aliases these as locals)
-- ---------------------------------------------------------------------------
Mock.globals = {
	Instance = Instance,
	game = game,
	workspace = workspace,
	UDim = UDim,
	UDim2 = UDim2,
	Vector2 = Vector2,
	Color3 = Color3,
	ColorSequence = ColorSequence,
	ColorSequenceKeypoint = ColorSequenceKeypoint,
	NumberSequence = NumberSequence,
	NumberSequenceKeypoint = NumberSequenceKeypoint,
	Enum = Enum,
	task = taskLib,
	writefile = FileSystem.write,
	readfile = FileSystem.read,
	isfile = FileSystem.exists,
	delfile = FileSystem.remove,
	typeof = function(value)
		local mt = getmetatable(value)
		if mt == UDim2 then return "UDim2" end
		if mt == UDim then return "UDim" end
		if mt == Color3 then return "Color3" end
		if mt == Vector2 then return "Vector2" end
		if mt == INSTANCE_MT then return "Instance" end
		return type(value)
	end,
	warn = function(...)
		local parts = {}
		for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)) end
		print("[warn] " .. table.concat(parts, " "))
	end,
	getgenv = nil,
	gethui = nil,
}

Mock.Vector2 = Vector2
Mock.UDim2 = UDim2
Mock.UDim = UDim
Mock.Color3 = Color3
Mock.Enum = Enum
Mock.TextService = TextService
Mock.RunService = RunService
Mock.UserInputService = UserInputService

return Mock
