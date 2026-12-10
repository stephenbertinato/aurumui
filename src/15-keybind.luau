-- Keybind. Click the keycap, press a key, Escape cancels, Backspace clears.
-- One binding may own a key; a second one is rejected and says why.

local KeybindControl = {}
local Registry = setmetatable({}, { __mode = "v" })
local Capturing = nil

local function release(component)
	if Capturing == component then
		Capturing = nil
	end
end

local function keyName(key)
	if key == nil then
		return "Unbound"
	end
	return key.Name or tostring(key)
end

local function findOwner(key, self)
	if key == nil then
		return nil
	end
	for _, other in pairs(Registry) do
		if other ~= self and other._key == key then
			return other
		end
	end
	return nil
end

function KeybindControl.create(section, opts)
	opts = opts or {}
	local key = opts.default
	local capturing = false
	local conflict = nil

	local component = section:_place(Theme.Size.row, "Keybind", function(row, self)
		Label(row, {
			Name = "Label",
			Text = opts.text or "Keybind",
			TextSize = Theme.Type.body,
			Size = UDim2.new(1, -(Theme.Size.control + Theme.Space.lg), 0, Theme.Size.row),
		})

		local keycap = Button(row, {
			Name = "Keycap",
			Role = "control",
			BackgroundTransparency = 0,
			Size = UDim2.fromOffset(Theme.Size.control, Theme.Size.keycap + Theme.Space.xs),
			Position = UDim2.new(1, -Theme.Size.control, 0, (Theme.Size.row - (Theme.Size.keycap + Theme.Space.xs)) / 2),
			AutoButtonColor = false,
			Selectable = true,
		})
		Corner(keycap, Theme.Radius.control)
		local stroke = Stroke(keycap, "line", Theme.Size.hairline, 0.3)
		local caption = Label(keycap, {
			Name = "Caption",
			Text = keyName(key),
			TextSize = Theme.Type.muted,
			Font = Theme.Font.muted,
			TextRole = "text",
			TextXAlignment = Enum.TextXAlignment.Center,
			Size = UDim2.fromScale(1, 1),
		})

		Paint.bind(caption, "TextColor3", function()
			if capturing then
				return "accent"
			end
			if conflict then
				return "danger"
			end
			return key == nil and "muted" or "text"
		end)
		Paint.bind(stroke, "Color", function()
			if capturing then
				return "accent"
			end
			if conflict then
				return "danger"
			end
			return "line"
		end)

		local function render()
			if capturing then
				caption.Text = "Press a key, Escape cancels"
				Paint.refresh()
				stroke.Transparency = 0
				return
			end
			if conflict then
				caption.Text = "In use: " .. keyName(conflict)
				Paint.refresh()
				stroke.Transparency = 0.2
				return
			end
			caption.Text = keyName(key)
			Paint.refresh()
			stroke.Transparency = 0.3
		end

		local function stopCapture()
			capturing = false
			release(self)
			if self._captureConnection then
				self._captureConnection:Disconnect()
				self._captureConnection = nil
			end
			render()
		end

		local function applyKey(nextKey, emit)
			conflict = findOwner(nextKey, self)
			if conflict then
				render()
				return false
			end
			if self._key and Registry[keyName(self._key)] == self then
				Registry[keyName(self._key)] = nil
			end
			key = nextKey
			if key ~= nil then
				Registry[keyName(key)] = self
			end
			self._key = key
			render()
			if emit then
				self:_emit(key)
				if type(opts.onChanged) == "function" then
					pcall(opts.onChanged, key)
				end
			end
			return true
		end

		local function beginCapture()
			if capturing then
				stopCapture()
				return
			end
			if Capturing and Capturing ~= self then
				Capturing:ClearCapture()
			end
			Capturing = self
			capturing = true
			conflict = nil
			render()
			self._captureConnection = Util.service("UserInputService").InputBegan:Connect(function(input)
				if not capturing then
					return
				end
				if input.UserInputType ~= Enum.UserInputType.Keyboard then
					return
				end
				local pressed = input.KeyCode
				if pressed == Enum.KeyCode.Escape then
					stopCapture()
					return
				end
				if pressed == Enum.KeyCode.Backspace or pressed == Enum.KeyCode.Delete then
					if self._key and Registry[keyName(self._key)] == self then
						Registry[keyName(self._key)] = nil
					end
					key = nil
					self._key = nil
					stopCapture()
					self:_emit(nil)
					return
				end
				if applyKey(pressed, true) then
					stopCapture()
				end
			end)
		end

		self:Track(keycap.Activated, beginCapture)
		self:Track(keycap.MouseEnter, function()
			if not capturing then
				stroke.Transparency = 0
			end
		end)
		self:Track(keycap.MouseLeave, function()
			if not capturing then
				stroke.Transparency = conflict and 0.2 or 0.3
			end
		end)

		self._set = function(_, nextKey)
			if nextKey == nil then
				key = nil
				self._key = nil
				render()
				self:_emit(nil)
				return
			end
			applyKey(nextKey, true)
		end
		self._get = function()
			return key
		end
		self.ClearCapture = function()
			stopCapture()
		end
		self._key = key
		if key ~= nil then
			Registry[keyName(key)] = self
		end
		render()
	end)

	component._onDestroy = function(self)
		release(self)
		if self._captureConnection then
			self._captureConnection:Disconnect()
		end
		if self._key then
			Registry[keyName(self._key)] = nil
		end
	end

	return component
end

function KeybindControl.clearCapturing()
	if Capturing then
		Capturing:ClearCapture()
	end
end
