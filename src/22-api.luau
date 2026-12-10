-- Public surface. Every component is created from a section (or a group,
-- which has the same methods).

local function bind(container)
	container.Button = function(self, opts)
		return ButtonControl.create(self, opts)
	end
	container.Toggle = function(self, opts)
		return ToggleControl.create(self, opts)
	end
	container.Slider = function(self, opts)
		return SliderControl.create(self, opts)
	end
	container.Dropdown = function(self, opts)
		return DropdownControl.create(self, opts)
	end
	container.Input = function(self, opts)
		return InputControl.create(self, opts)
	end
	container.Keybind = function(self, opts)
		return KeybindControl.create(self, opts)
	end
	container.ColorPicker = function(self, opts)
		return ColorControl.create(self, opts)
	end
	container.Label = function(self, opts)
		return Primitives.Label(self, opts)
	end
	container.Paragraph = function(self, opts)
		return Primitives.Paragraph(self, opts)
	end
	container.Divider = function(self)
		return Primitives.Divider(self)
	end
	container.Badge = function(self, opts)
		return Primitives.Badge(self, opts)
	end
	container.Progress = function(self, opts)
		return Primitives.Progress(self, opts)
	end
	container.Table = function(self, opts)
		return TableControl.create(self, opts)
	end
	container.Search = function(self, opts)
		return Primitives.Search(self, opts)
	end
	container.Empty = function(self, opts)
		return Primitives.Empty(self, opts)
	end
	container.Loading = function(self, opts)
		return Primitives.Loading(self, opts)
	end
	container.Tooltip = function(self, opts)
		return Primitives.Tooltip(self, opts)
	end
end

bind(Section)
bind(Group)

local AurumUI = {}
local windows = {}

AurumUI.Name = AURUM_NAME
AurumUI.Version = AURUM_VERSION
AurumUI.Theme = Theme
AurumUI.Motion = Theme.Motion

function AurumUI:Create(config)
	local window = Window.new(config)
	table.insert(windows, window)
	return window
end

function AurumUI:Notify(opts)
	return Notifications.push(opts)
end

function AurumUI:Modal(opts)
	return ModalControl.new(opts)
end

function AurumUI:ContextMenu(opts)
	return ContextMenu.new(opts)
end

function AurumUI:ContrastAudit()
	local report = {}
	for _, pair in ipairs(Theme.TextPairs) do
		local foreground = Theme.Color[pair.fg]
		local background = Theme.Color[pair.bg]
		local ratio = Util.contrast(foreground, background)
		table.insert(report, {
			name = pair.name,
			foreground = pair.fg,
			background = pair.bg,
			ratio = ratio,
			minimum = pair.min,
			ok = ratio >= pair.min,
		})
	end
	return report
end

function AurumUI:PrintContrastReport()
	local report = self:ContrastAudit()
	local worst = nil
	local failures = 0
	print("AurumUI contrast audit")
	for _, entry in ipairs(report) do
		print(string.format("  %-26s %-16s %6.2f:1  min %.1f  %s", entry.name, entry.foreground .. " on " .. entry.background, entry.ratio, entry.minimum, entry.ok and "ok" or "FAIL"))
		if not worst or entry.ratio < worst.ratio then
			worst = entry
		end
		if not entry.ok then
			failures = failures + 1
		end
	end
	if worst then
		print(string.format("  lowest pair: %s at %.2f:1", worst.name, worst.ratio))
	end
	if failures > 0 then
		warn(string.format("AurumUI contrast: %d pair(s) below 4.5:1", failures))
	end
	return report
end

function AurumUI:Destroy()
	KeybindControl.clearCapturing()
	Notifications.clear()
	for index = #windows, 1, -1 do
		pcall(windows[index].Destroy, windows[index])
		table.remove(windows, index)
	end
	Anim.clear()
	Layer.clear()
	Tooltip.destroy()
end

return AurumUI
