-- Overlays: notifications, modal confirm, context menu.

local Notifications = {}
local ModalControl = {}
local ContextMenu = {}

-- Notifications -------------------------------------------------------------
local toastState = {
	container = nil,
	entries = {},
	gui = nil,
}

local function toneFor(tone)
	if tone == "success" or tone == "warning" or tone == "danger" or tone == "accent" then
		return Theme.Color[tone]
	end
	return Theme.Color.muted
end

local function reflowToasts()
	local count = #toastState.entries
	if not toastState.container then
		return
	end
	toastState.container.Size = UDim2.fromOffset(
		Theme.Size.toastW,
		count > 0 and (count * Theme.Size.toast + (count - 1) * Theme.Space.sm) or 0
	)
end

local function ensureToastHost()
	if toastState.container then
		return
	end
	local gui = Layer.screen("notifications")
	toastState.gui = gui
	toastState.container = New("Frame", {
		Name = "Toasts",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -Theme.Size.overlayPad, 1, -Theme.Size.overlayPad),
		Size = UDim2.fromOffset(Theme.Size.toastW, 0),
	}, gui)
	Stack(toastState.container, Theme.Space.sm)
end

function Notifications.push(opts)
	opts = opts or {}
	ensureToastHost()

	local toast = Component.new("Notification", nil)
	local title = tostring(opts.title or "Notice")
	local body = tostring(opts.text or "")
	local tone = opts.tone or "neutral"
	local duration = tonumber(opts.duration) or Theme.Motion.toastLife
	local alive = true

	local root = New("CanvasGroup", {
		Name = "Toast",
		BackgroundColor3 = Theme.Color.bg2,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(Theme.Size.toastW, Theme.Size.toast),
		GroupTransparency = 1,
	}, toastState.container)
	Corner(root, Theme.Radius.panel)
	Stroke(root, Theme.Color.line, Theme.Size.hairline, 0.2)

	New("Frame", {
		Name = "Tone",
		BackgroundColor3 = toneFor(tone),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(Theme.Size.indicator, Theme.Size.toast),
	}, root)

	local titleLabel = Label(root, {
		Name = "Title",
		Text = title,
		TextSize = Theme.Type.body,
		Font = Theme.Font.section,
		TextColor3 = Theme.Color.text,
		Position = UDim2.fromOffset(Theme.Space.lg, Theme.Space.md),
		Size = UDim2.new(1, -(Theme.Space.lg + Theme.Size.close + Theme.Space.lg), 0, Theme.Line.body),
	})
	local bodyLabel = Label(root, {
		Name = "Text",
		Text = body,
		TextSize = Theme.Type.muted,
		Font = Theme.Font.muted,
		TextColor3 = Theme.Color.muted,
		Position = UDim2.fromOffset(Theme.Space.lg, Theme.Space.md + Theme.Line.body + Theme.Space.xs),
		Size = UDim2.new(1, -(Theme.Space.lg + Theme.Size.close + Theme.Space.lg), 0, Theme.Line.muted),
	})

	local closeButton = Button(root, {
		Name = "Close",
		Size = UDim2.fromOffset(Theme.Size.close, Theme.Size.close),
		Position = UDim2.new(1, -(Theme.Size.close + Theme.Space.md), 0, Theme.Space.md),
		AutoButtonColor = false,
		Selectable = true,
	})
	local closeHover = New("Frame", {
		Name = "Hover",
		BackgroundColor3 = Theme.Color.hover,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, closeButton)
	Corner(closeHover, Theme.Radius.inner)
	local closeIcon = Icon(closeButton, "close", Theme.Color.muted, Theme.Size.iconBox - Theme.Space.xs)
	closeIcon.root.Position = UDim2.fromOffset(
		(Theme.Size.close - (Theme.Size.iconBox - Theme.Space.xs)) / 2,
		(Theme.Size.close - (Theme.Size.iconBox - Theme.Space.xs)) / 2
	)

	toast._root = root

	local function drop()
		for index, entry in ipairs(toastState.entries) do
			if entry == toast then
				table.remove(toastState.entries, index)
				break
			end
		end
		reflowToasts()
	end

	local function dismiss()
		if not alive then
			return
		end
		alive = false
		Anim.to(toast:Key("out"), root, "GroupTransparency", 1, Theme.Motion.close, "in", function()
			toast:Destroy()
		end)
	end

	toast._set = function(_, nextBody)
		body = tostring(nextBody or "")
		bodyLabel.Text = body
		toast:_emit(body)
	end
	toast._get = function()
		return body
	end
	toast._onDestroy = function()
		alive = false
		drop()
	end
	toast.Close = dismiss
	toast.SetTitle = function(_, nextTitle)
		title = tostring(nextTitle or "")
		titleLabel.Text = title
	end
	toast.SetTone = function(_, nextTone)
		tone = nextTone or "neutral"
		root:FindFirstChild("Tone").BackgroundColor3 = toneFor(tone)
	end

	toast:Track(closeButton.Activated, dismiss)
	toast:Track(closeButton.MouseEnter, function()
		Anim.to(toast:Key("closeHover"), closeHover, "BackgroundTransparency", 0, Theme.Motion.hover, "out")
	end)
	toast:Track(closeButton.MouseLeave, function()
		Anim.to(toast:Key("closeHover"), closeHover, "BackgroundTransparency", 1, Theme.Motion.hover, "in")
	end)

	table.insert(toastState.entries, toast)
	reflowToasts()
	Anim.to(toast:Key("in"), root, "GroupTransparency", 0, Theme.Motion.toast, "out")

	if duration > 0 then
		task.delay(duration, function()
			if alive then
				dismiss()
			end
		end)
	end

	return toast
end

function Notifications.clear()
	for index = #toastState.entries, 1, -1 do
		local toast = toastState.entries[index]
		pcall(toast.Destroy, toast)
	end
	toastState.entries = {}
	reflowToasts()
end

-- Modal --------------------------------------------------------------------
function ModalControl.new(opts)
	opts = opts or {}
	local self = Component.new("Modal", nil)
	local open = false
	local built = nil
	local connections = Connections.new()

	self._opts = opts
	self._changed = Signal.new("Modal")

	local function teardown()
		connections:clear()
		if built then
			built.gui.Enabled = true
			built.card:Destroy()
			built.backdrop:Destroy()
			built = nil
		end
		open = false
	end

	local function close(result)
		if not open then
			return
		end
		local card, backdrop = built.card, built.backdrop
		open = false
		connections:clear()
		pcall(function()
			backdrop.BackgroundTransparency = 0.45
		end)
		Anim.to(self:Key("out"), backdrop, "BackgroundTransparency", 1, Theme.Motion.close, "in", function()
			pcall(function()
				card:Destroy()
				backdrop:Destroy()
			end)
			built = nil
		end)
		self:_emit(result)
		if result == "confirm" and type(opts.onConfirm) == "function" then
			pcall(opts.onConfirm)
		elseif result == "cancel" and type(opts.onCancel) == "function" then
			pcall(opts.onCancel)
		end
	end

	function self:Open()
		if open then
			return self
		end
		local gui = Layer.screen("modal")
		local width = Theme.Size.modalW
		local height = Theme.Size.modalPad * 2 + Theme.Line.title + Theme.Space.sm + Theme.Line.body * 2 + Theme.Space.xl + Theme.Size.button

		local backdrop = New("Frame", {
			Name = "ModalBackdrop",
			BackgroundColor3 = Theme.Color.bg0,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			Active = true,
			ZIndex = 1,
		}, gui)

		local card = New("Frame", {
			Name = "ModalCard",
			BackgroundColor3 = Theme.Color.bg2,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(width, height),
			ZIndex = 2,
		}, gui)
		Corner(card, Theme.Radius.panel)
		Stroke(card, Theme.Color.line, Theme.Size.hairline, 0.1)

		Label(card, {
			Name = "Title",
			Text = opts.title or "Confirm",
			TextSize = Theme.Type.title,
			Font = Theme.Font.title,
			Position = UDim2.fromOffset(Theme.Size.modalPad, Theme.Size.modalPad),
			Size = UDim2.new(1, -(Theme.Size.modalPad * 2), 0, Theme.Line.title),
		})
		local body = Label(card, {
			Name = "Text",
			Text = opts.text or "",
			TextSize = Theme.Type.muted,
			Font = Theme.Font.muted,
			TextColor3 = Theme.Color.muted,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(Theme.Size.modalPad, Theme.Size.modalPad + Theme.Line.title + Theme.Space.sm),
			Size = UDim2.new(1, -(Theme.Size.modalPad * 2), 0, Theme.Line.body * 2),
		})
		self._bodyLabel = body

		local decrement = New("Frame", {
			Name = "Decrement",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, -(Theme.Size.modalPad * 2), 0, Theme.Size.button),
			Position = UDim2.new(0, Theme.Size.modalPad, 1, -(Theme.Size.modalPad + Theme.Size.button)),
		}, card)

		local cancelButton = Button(decrement, {
			Name = "Cancel",
			BackgroundColor3 = Theme.Color.bg3,
			BackgroundTransparency = 0,
			Size = UDim2.fromOffset(Theme.Size.modalButton, Theme.Size.button),
			Position = UDim2.new(1, -(Theme.Size.modalButton * 2 + Theme.Space.sm), 0, 0),
			AutoButtonColor = false,
			Selectable = true,
		})
		Corner(cancelButton, Theme.Radius.control)
		Stroke(cancelButton, Theme.Color.line, Theme.Size.hairline, 0.2)
		Label(cancelButton, {
			Name = "Text",
			Text = opts.cancelText or "Cancel",
			TextSize = Theme.Type.body,
			TextColor3 = Theme.Color.text,
			TextXAlignment = Enum.TextXAlignment.Center,
			Size = UDim2.fromScale(1, 1),
		})

		local confirmButton = Button(decrement, {
			Name = "Confirm",
			BackgroundColor3 = opts.danger and Theme.Color.danger or Theme.Color.accent,
			BackgroundTransparency = 0,
			Size = UDim2.fromOffset(Theme.Size.modalButton, Theme.Size.button),
			Position = UDim2.new(1, -Theme.Size.modalButton, 0, 0),
			AutoButtonColor = false,
			Selectable = true,
		})
		Corner(confirmButton, Theme.Radius.control)
		Label(confirmButton, {
			Name = "Text",
			Text = opts.confirmText or "Confirm",
			TextSize = Theme.Type.body,
			Font = Theme.Font.section,
			TextColor3 = Theme.Color.onAccent,
			TextXAlignment = Enum.TextXAlignment.Center,
			Size = UDim2.fromScale(1, 1),
		})

		built = { gui = gui, card = card, backdrop = backdrop }
		open = true

		card.Position = UDim2.new(0.5, 0, 0.5, Theme.Space.sm)
		Anim.to(self:Key("card"), card, "Position", UDim2.fromScale(0.5, 0.5), Theme.Motion.open, "out")
		Anim.to(self:Key("back"), backdrop, "BackgroundTransparency", 0.45, Theme.Motion.open, "out")

		connections:track(confirmButton.Activated, function()
			close("confirm")
		end)
		connections:track(cancelButton.Activated, function()
			close("cancel")
		end)
		connections:track(backdrop.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				close("cancel")
			end
		end)
		connections:track(Util.service("UserInputService").InputBegan, function(input)
			if input.KeyCode == Enum.KeyCode.Escape then
				close("cancel")
			elseif input.KeyCode == Enum.KeyCode.Return then
				close("confirm")
			end
		end)
		return self
	end

	function self:Close()
		close("cancel")
		return self
	end

	function self:IsOpen()
		return open
	end

	self._set = function(_, nextText)
		opts.text = tostring(nextText or "")
		if self._bodyLabel then
			self._bodyLabel.Text = opts.text
		end
		self:_emit(opts.text)
	end
	self._get = function()
		return opts.text or ""
	end
	self._onDestroy = function()
		teardown()
	end
	return self
end

-- Context menu -------------------------------------------------------------
function ContextMenu.new(opts)
	opts = opts or {}
	local self = Component.new("ContextMenu", nil)
	local items = opts.items or {}
	local built = nil
	local open = false
	local connections = Connections.new()

	local function close()
		if not open then
			return
		end
		open = false
		connections:clear()
		if built then
			local root = built.root
			if built.outside then
				built.outside:Disconnect()
			end
			built = nil
			pcall(function()
				root:Destroy()
			end)
			pcall(function()
				if Layer.current and Layer.current.owner == self then
					Layer.current = nil
				end
			end)
		end
	end

	function self:OpenAt(x, y)
		close()
		local gui = Layer.screen("popover")
		local viewport = Util.viewport()
		local width = Theme.Size.menuW
		local rows = 0
		for _, item in ipairs(items) do
			rows = rows + (item.separator and Theme.Size.hairline or Theme.Size.menuRow)
		end
		local height = Theme.Size.menuPad * 2 + rows
		local px = Util.clamp(tonumber(x) or 0, Theme.Space.sm, viewport.X - width - Theme.Space.sm)
		local py = Util.clamp(tonumber(y) or 0, Theme.Space.sm, viewport.Y - height - Theme.Space.sm)

		local root = New("Frame", {
			Name = "ContextMenu",
			BackgroundColor3 = Theme.Color.bg2,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(px, py),
			Size = UDim2.fromOffset(width, height),
			ZIndex = 2,
		}, gui)
		Corner(root, Theme.Radius.panel)
		Stroke(root, Theme.Color.line, Theme.Size.hairline, 0.1)
		Pad(root, Theme.Size.menuPad, Theme.Size.menuPad, Theme.Size.menuPad, Theme.Size.menuPad)
		Stack(root, 0)

		local panel = {}
		for index, item in ipairs(items) do
			if item.separator then
				local line = New("Frame", {
					Name = "Divider",
					BackgroundColor3 = Theme.Color.lineSoft,
					BorderSizePixel = 0,
					Size = UDim2.new(1, -(Theme.Size.menuPad * 2), 0, Theme.Size.hairline),
				}, root)
				line.LayoutOrder = index
			else
				local entry = Button(root, {
					Name = "Item" .. index,
					BackgroundColor3 = Theme.Color.bg3,
					BackgroundTransparency = 1,
					Size = UDim2.new(1, -(Theme.Size.menuPad * 2), 0, Theme.Size.menuRow),
					AutoButtonColor = false,
					Selectable = item.enabled ~= false,
				})
				entry.LayoutOrder = index
				Corner(entry, Theme.Radius.inner)
				local hover = New("Frame", {
					Name = "Hover",
					BackgroundColor3 = Theme.Color.hover,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Size = UDim2.fromScale(1, 1),
					ZIndex = 0,
				}, entry)
				Corner(hover, Theme.Radius.inner)
				local textX = Theme.Space.sm
				if item.icon then
					textX = Theme.Space.sm + Theme.Size.iconBox + Theme.Space.sm
					local icon = Icon(entry, item.icon, item.tone == "danger" and Theme.Color.danger or Theme.Color.muted, Theme.Size.iconBox)
					icon.root.Position = UDim2.fromOffset(Theme.Space.sm, (Theme.Size.menuRow - Theme.Size.iconBox) / 2)
				end
				Label(entry, {
					Name = "Text",
					Text = item.text or "Item",
					TextSize = Theme.Type.body,
					TextColor3 = item.tone == "danger" and Theme.Color.danger or Theme.Color.text,
					Position = UDim2.fromOffset(textX, 0),
					Size = UDim2.new(1, -(textX + Theme.Space.sm), 1, 0),
				})
				connections:track(entry.MouseEnter, function()
					Anim.to(self:Key("menu" .. index), hover, "BackgroundTransparency", 0, Theme.Motion.hover, "out")
				end)
				connections:track(entry.MouseLeave, function()
					Anim.to(self:Key("menu" .. index), hover, "BackgroundTransparency", 1, Theme.Motion.hover, "in")
				end)
				connections:track(entry.Activated, function()
					if item.enabled == false then
						return
					end
					close()
					if type(item.onActivate) == "function" then
						pcall(item.onActivate)
					end
					self:_emit(item.text)
				end)
				table.insert(panel, entry)
			end
		end

		local outside = Layer.watchOutside(root, nil, close)
		Layer.open({ owner = self, close = close })
		connections:track(Util.service("UserInputService").InputBegan, function(input)
			if input.KeyCode == Enum.KeyCode.Escape then
				close()
			end
		end)

		built = { root = root, outside = outside }
		open = true
		return self
	end

	function self:Open(x, y)
		return self:OpenAt(x, y)
	end

	function self:Close()
		close()
		return self
	end

	self._set = function(_, nextItems)
		items = nextItems or {}
		self:_emit(items)
	end
	self._get = function()
		return items
	end
	self._onDestroy = function()
		close()
	end
	return self
end

