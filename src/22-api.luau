-- Public surface. Every component is created from a section (or a group,
-- which has the same methods).

-- Components with a user value register a typed config schema. Buttons and
-- display primitives are not settings, so they are not persisted.
local function persisted(component, section, opts, kind)
	if Config and Config.registerComponent then
		Config.registerComponent(component, section, opts or {}, kind)
	end
	return component
end

local function bind(container)
	container.Button = function(self, opts)
		return ButtonControl.create(self, opts)
	end
	container.Toggle = function(self, opts)
		return persisted(ToggleControl.create(self, opts), self, opts, "Toggle")
	end
	container.Slider = function(self, opts)
		return persisted(SliderControl.create(self, opts), self, opts, "Slider")
	end
	container.Dropdown = function(self, opts)
		return persisted(DropdownControl.create(self, opts), self, opts, "Dropdown")
	end
	container.Input = function(self, opts)
		return persisted(InputControl.create(self, opts), self, opts, "Input")
	end
	container.Keybind = function(self, opts)
		return persisted(KeybindControl.create(self, opts), self, opts, "Keybind")
	end
	container.ColorPicker = function(self, opts)
		return persisted(ColorControl.create(self, opts), self, opts, "ColorPicker")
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
		return persisted(TableControl.create(self, opts), self, opts, "Table")
	end
	container.Search = function(self, opts)
		return persisted(Primitives.Search(self, opts), self, opts, "Search")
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
AurumUI.Themes = Theme.ThemeNames
AurumUI.Config = Config
AurumUI.Icon = Icon

-- Running the gate on every theme is part of the build, not a runtime extra.
local themeMeta = {
	__index = function(_, key)
		if key == "IconAtlas" then
			return Icon.AtlasId
		end
		return nil
	end,
	__newindex = function(targetTable, key, value)
		if key == "IconAtlas" then
			Icon.setAtlas(value)
		else
			rawset(targetTable, key, value)
		end
	end,
}
setmetatable(AurumUI, themeMeta)

function AurumUI:SetTheme(name)
	local ok, err = Theme.apply(name)
	if ok then
		for _, window in ipairs(windows) do
			window._config.theme = name
			if window._onThemeChanged then
				window:_onThemeChanged()
			end
		end
		if Config and Config.markDirty then
			Config.markDirtyAll()
		end
	end
	return ok, err
end

function AurumUI:GetTheme()
	return Theme.Name
end

function AurumUI:SaveConfig()
	return Config.flush()
end

function AurumUI:LoadConfig()
	return Config.reload()
end

function AurumUI:ResetConfig()
	return Config.reset()
end

function AurumUI:ExportConfig(asJSON)
	return Config.export(asJSON == true)
end

function AurumUI:ImportConfig(data)
	return Config.import(data)
end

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

function AurumUI:ContrastAudit(themeName)
	local colors = Theme.colorsFor(themeName or Theme.Name)
	if colors == nil then
		return nil
	end
	local report = {}
	for _, pair in ipairs(Theme.TextPairs) do
		local foreground = colors[pair.fg]
		local background = colors[pair.bg]
		local ratio = Util.contrast(foreground, background)
		table.insert(report, {
			theme = themeName or Theme.Name,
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

function AurumUI:PrintContrastReport(themeName)
	local names = themeName and { themeName } or Theme.ThemeNames
	local failures = 0
	print("AurumUI contrast audit")
	for _, name in ipairs(names) do
		local report = self:ContrastAudit(name)
		if report then
			local worst = nil
			local themeFailures = 0
			for _, entry in ipairs(report) do
				print(string.format("  %-6s %-26s %6.2f:1  min %.1f  %s", name, entry.foreground .. " on " .. entry.background, entry.ratio, entry.minimum, entry.ok and "ok" or "FAIL"))
				if not worst or entry.ratio < worst.ratio then
					worst = entry
				end
				if not entry.ok then
					themeFailures = themeFailures + 1
				end
			end
			if worst then
				print(string.format("  %-6s lowest pair: %s at %.2f:1", name, worst.name, worst.ratio))
			end
			failures = failures + themeFailures
		end
	end
	if failures > 0 then
		warn(string.format("AurumUI contrast: %d pair(s) below 4.5:1", failures))
	end
end

-- Live counts for test scripts and for debugging a leak in a long session.
function AurumUI:Diagnostics()
	local screens = 0
	pcall(function()
		local playerGui = Util.service("Players").LocalPlayer:WaitForChild("PlayerGui")
		for _, child in ipairs(playerGui:GetChildren()) do
			if type(child.Name) == "string" and string.sub(child.Name, 1, 7) == "AurumUI" then
				screens = screens + 1
			end
		end
	end)
	return {
		windows = #windows,
		paint = #Paint._bindings,
		screens = screens,
		theme = Theme.Name,
		iconAtlas = Icon.AtlasId,
	}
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
	Config.flush()
	Paint.clear()
end

return AurumUI
