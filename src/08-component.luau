-- Component base.
--
-- Every control returns one of these: Set, Get, OnChanged, Destroy, plus
-- SetTooltip and SetVisible. Subclasses provide _set and _get. The base owns
-- animation keys, connections and the tooltip binding, so Destroy is complete.

local Component = {}
Component.__index = Component

local sequence = 0

function Component.new(kind, root)
	sequence = sequence + 1
	return setmetatable({
		_kind = kind,
		_kindName = kind,
		_root = root,
		_changed = Signal.new(kind),
		_connections = Connections.new(),
		_prefix = "c" .. sequence .. ":",
		_destroyed = false,
		_tooltip = nil,
		_tooltipConnection = nil,
	}, Component)
end

function Component:Key(name)
	return self._prefix .. (name or "")
end

function Component:Track(signal, handler)
	return self._connections:track(signal, handler)
end

function Component:OnChanged(handler)
	if type(handler) ~= "function" then
		return self
	end
	self._changed:Connect(handler)
	if not self._destroyed and self.Get then
		local ok, value = pcall(self.Get, self)
		if ok and value ~= nil then
			handler(value)
		end
	end
	return self
end

function Component:Set(value)
	if self._destroyed then
		return self
	end
	if self._set then
		local ok, err = pcall(self._set, self, value)
		if not ok then
			warn("[AurumUI] " .. tostring(self._kindName) .. ":Set failed: " .. tostring(err))
		end
	end
	return self
end

function Component:Get()
	if self._get then
		return self._get(self)
	end
	return nil
end

function Component:SetTooltip(text)
	self._tooltip = text
	if self._tooltipConnection then
		self._tooltipConnection:Disconnect()
		self._tooltipConnection = nil
	end
	if type(text) == "string" and text ~= "" and self._root then
		local enter = self:Track(self._root.MouseEnter, function()
			Tooltip.show(text, self._root)
		end)
		local leave = self:Track(self._root.MouseLeave, function()
			Tooltip.hide()
		end)
		self._tooltipConnection = {
			Disconnect = function()
				if enter then
					enter:Disconnect()
				end
				if leave then
					leave:Disconnect()
				end
			end,
		}
	end
	return self
end

-- Per-component colour override. The role is overridden for this component's
-- whole subtree and survives a theme swap, because Paint resolves overrides
-- before it reads the palette.
function Component:SetColor(role, color)
	if self._root and type(role) == "string" then
		Paint.override(self._root, role, color)
	end
	return self
end

function Component:ClearColor(role)
	if self._root then
		if role then
			local map = Paint._overrides[self._root]
			if map then
				map[role] = nil
			end
			Paint.refresh()
		else
			Paint.clearOverrides(self._root)
		end
	end
	return self
end

function Component:SetVisible(visible)
	if self._root then
		self._root.Visible = visible ~= false
	end
	return self
end

function Component:Destroy()
	if self._destroyed then
		return
	end
	self._destroyed = true
	Anim.cancelPrefix(self._prefix)
	self._changed:DisconnectAll()
	self._connections:clear()
	if self._tooltipConnection then
		self._tooltipConnection:Disconnect()
		self._tooltipConnection = nil
	end
	if self._onDestroy then
		pcall(self._onDestroy, self)
	end
	if self._root then
		self._root:Destroy()
		self._root = nil
	end
end

function Component:_emit(value)
	self._changed:Fire(value)
end

-- Row scaffolding ----------------------------------------------------------
-- One inner padding, one shared left edge, one baseline for every row.
local Row = {}

function Row.inline(parent, opts)
	opts = opts or {}
	local height = opts.height or Theme.Size.row
	local root = New("Frame", {
		Name = opts.name or "Row",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, height),
		ClipsDescendants = false,
	}, parent)

	local hasDescription = type(opts.description) == "string" and opts.description ~= ""
	local textHeight = hasDescription and (Theme.Line.section + Theme.Line.muted) or Theme.Line.section
	local textTop = (height - textHeight) / 2

	local label = Label(root, {
		Name = "Label",
		Text = opts.label or "",
		TextSize = opts.labelSize or Theme.Type.body,
		Font = opts.labelFont or Theme.Font.body,
		TextColor3 = opts.labelColor,
		TextRole = (not opts.labelColor) and (opts.labelRole or "text") or nil,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(0, textTop),
		Size = UDim2.new(1, 0, 0, Theme.Line.section),
	})
	label.TextYAlignment = Enum.TextYAlignment.Center

	if hasDescription then
		Label(root, {
			Name = "Description",
			Text = opts.description,
			TextSize = Theme.Type.muted,
			Font = Theme.Font.muted,
			TextRole = "muted",
			Position = UDim2.fromOffset(0, textTop + Theme.Line.section),
			Size = UDim2.new(1, 0, 0, Theme.Line.muted),
		})
	end

	local controlWidth = opts.controlWidth or Theme.Size.control
	local controlHeight = opts.controlHeight or Theme.Size.field
	if opts.controlWidth == 0 then
		controlWidth = 0
	end

	local control = New("Frame", {
		Name = "Control",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -controlWidth, 0, (height - controlHeight) / 2),
		Size = UDim2.fromOffset(controlWidth, controlHeight),
	}, root)

	if opts.description then
		-- The label column must stop before the control, never under it.
		label.Size = UDim2.new(1, -(controlWidth + Theme.Space.lg), 0, Theme.Line.section)
		local description = root:FindFirstChild("Description")
		if description then
			description.Size = UDim2.new(1, -(controlWidth + Theme.Space.lg), 0, Theme.Line.muted)
		end
	else
		label.Size = UDim2.new(1, -(controlWidth + Theme.Space.lg), 0, height)
	end

	return root, control, label, height
end

-- A block row: full width, fixed height, no right column.
function Row.block(parent, height, name)
	return New("Frame", {
		Name = name or "Row",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, height),
	}, parent)
end

-- Field chrome shared by text input, dropdown, keybind and search.
function Row.field(parent, opts)
	opts = opts or {}
	local field = Button(parent, {
		Name = opts.name or "Field",
		Role = "field",
		BackgroundTransparency = 0,
		AutoButtonColor = false,
		Size = opts.size or UDim2.new(1, 0, 1, 0),
		Text = "",
	})
	Corner(field, Theme.Radius.control)
	local stroke = Stroke(field, "line", Theme.Size.hairline, 0.1)
	Pad(field, 0, Theme.Space.sm, 0, Theme.Space.sm)
	field.BackgroundTransparency = 0
	return field, stroke
end
