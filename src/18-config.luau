-- Config: typed, versioned, atomically saved state.
--
-- Every persisted value has a schema: key, type, default and validator. The
-- file is written to a temp path, verified, then swapped in with the previous
-- good file kept as a backup. A crash mid-save leaves a readable config, and a
-- corrupt file falls back to defaults with one visible warning.
--
-- Executors do not expose rename(), so the swap writes the verified temp file
-- over the final one and keeps the old file at .bak. When the environment does
-- expose a rename, it is used instead.

Config = Config or {}

Config.VERSION = AURUM_CONFIG_VERSION
Config.FILE = AURUM_CONFIG_FILE
Config.TEMP = AURUM_CONFIG_FILE .. ".tmp"
Config.BACKUP = AURUM_CONFIG_FILE .. ".bak"

Config.data = nil
Config.status = "new"
Config.lastWarning = nil

local schemas = {}
local values = {}
local configWindows = {}
local windowOrder = {}
local dirty = false
local dueAt = nil
local saveConnection = nil

local function now()
	return Util.now()
end

local function notifyWarning(text)
	Config.lastWarning = text
	warn("[AurumUI] " .. text)
	if type(Config.warningSink) == "function" then
		pcall(Config.warningSink, { title = "Config", text = text, tone = "warning", duration = 6 })
	end
end

local function defaults()
	return {
		version = Config.VERSION,
		theme = "dark",
		windows = {},
		values = {},
	}
end

local function isVersion(value)
	return type(value) == "number" and value >= 1
end

local function migrate(raw)
	if type(raw) ~= "table" then
		return nil
	end
	local data
	if isVersion(raw.version) then
		data = raw
		data.windows = type(data.windows) == "table" and data.windows or {}
		data.values = type(data.values) == "table" and data.values or {}
		if data.version > Config.VERSION then
			return nil
		end
	else
		-- Legacy 1.0.0 file: a flat map of window title -> geometry.
		data = defaults()
		data.version = 1
		for key, value in pairs(raw) do
			if type(value) == "table" and (value.x or value.y or value.w or value.h or value.collapsed) then
				data.windows[key] = value
			end
		end
	end
	if data.version < Config.VERSION then
		data.version = Config.VERSION
		data.theme = type(data.theme) == "string" and data.theme or "dark"
	end
	if not isVersion(data.version) then
		return nil
	end
	return data
end

local function decode(text)
	if type(text) ~= "string" or text == "" then
		return nil
	end
	local ok, result = pcall(function()
		return Util.service("HttpService"):JSONDecode(text)
	end)
	if not ok or type(result) ~= "table" then
		return nil
	end
	return migrate(result)
end

local function readText(path)
	local text = Util.readFile(path)
	if type(text) == "string" and text ~= "" then
		return text
	end
	return nil
end

-- Load once. Corrupt, then backup, then temp. Never raises.
function Config.ensure()
	if Config.data ~= nil then
		return Config.data
	end
	local warnedThisLoad = false
	local data = nil
	if Util.hasFileApi() then
		local finalText = readText(Config.FILE)
		if finalText then
			data = decode(finalText)
			if data == nil then
				Config.status = "corrupt"
				if not warnedThisLoad then
					warnedThisLoad = true
					notifyWarning("Config file was corrupt. Defaults were restored.")
				end
			end
		end
		if data == nil then
			local backupText = readText(Config.BACKUP)
			if backupText then
				data = decode(backupText)
				if data and not warnedThisLoad then
					Config.status = "recovered"
					warnedThisLoad = true
					notifyWarning("Config recovered from the last good save.")
				end
			end
		end
		if data == nil then
			local tempText = readText(Config.TEMP)
			if tempText then
				data = decode(tempText)
				if data and not warnedThisLoad then
					Config.status = "recovered"
					warnedThisLoad = true
					notifyWarning("Config recovered from an interrupted save.")
				end
			end
		end
		if data == nil and finalText == nil then
			Config.status = "missing"
			if not warnedThisLoad then
				warnedThisLoad = true
				notifyWarning("No saved config yet. Defaults are in use.")
			end
		end
	end
	Config.data = data or defaults()
	if Config.data.version ~= Config.VERSION then
		Config.data.version = Config.VERSION
	end
	for _, key in ipairs(Theme.ThemeNames) do
		if Config.data.theme == key then
			Theme.apply(key)
			break
		end
	end
	return Config.data
end

-- Window state --------------------------------------------------------------
function Config.windowState(title)
	local data = Config.ensure()
	local key = tostring(title or "Window")
	local state = data.windows[key]
	if type(state) ~= "table" then
		state = {}
		data.windows[key] = state
	end
	return state
end

function Config.setWindow(window, patch)
	local key = window._configKey
	if not key then
		return
	end
	local state = Config.windowState(key)
	for field, value in pairs(patch) do
		state[field] = value
	end
	Config.markDirty()
end

-- Schema --------------------------------------------------------------------
local function slug(text)
	local value = tostring(text or ""):lower():gsub("[^%w]+", "-"):gsub("^-", ""):gsub("-$", "")
	if value == "" then
		value = "value"
	end
	return value
end

local function isFinite(value)
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function typeName(value)
	if value == nil then
		return "nil"
	end
	return type(value)
end

local function coerce(schema, raw)
	local kind = schema.type
	if kind == "boolean" then
		if type(raw) == "boolean" then
			return raw, true
		end
		return nil, false
	elseif kind == "number" then
		if isFinite(raw) then
			return raw, true
		end
		return nil, false
	elseif kind == "string" then
		if type(raw) == "string" then
			return raw, true
		end
		return nil, false
	elseif kind == "keybind" then
		if raw == nil or raw == "" then
			return nil, true
		end
		if type(raw) == "string" then
			local ok, key = pcall(function()
				return Enum.KeyCode[raw]
			end)
			if ok and key ~= nil then
				return key, true
			end
		end
		return nil, false
	elseif kind == "color" then
		if type(raw) == "table" and raw.R and raw.G and raw.B then
			return raw, true
		end
		if type(raw) == "string" then
			local color = Util.colorFromHex(raw)
			if color then
				return color, true
			end
		end
		return nil, false
	elseif kind == "array" then
		if type(raw) == "table" then
			local clean = {}
			for index, item in ipairs(raw) do
				if type(item) ~= "string" then
					return nil, false
				end
				clean[index] = item
			end
			return clean, true
		end
		return nil, false
	elseif kind == "table" then
		if type(raw) == "table" then
			return raw, true
		end
		return nil, false
	end
	return raw, true
end

local function encodeValue(kind, value)
	if kind == "keybind" then
		if value == nil then
			return ""
		end
		return type(value) == "table" and value.Name or tostring(value)
	elseif kind == "color" then
		if type(value) == "table" then
			return Util.hexFromColor(value)
		end
		return nil
	elseif kind == "array" then
		local copy = {}
		for index, item in ipairs(value or {}) do
			copy[index] = tostring(item)
		end
		return copy
	end
	return value
end

-- Called from the public container wrappers, once per value component.
function Config.registerComponent(component, section, opts, kind)
	local tab = section and section._tab
	local window = tab and tab._window
	if component == nil or window == nil then
		return
	end
	local data = Config.ensure()
	local windowKey = window._configKey or tostring(window._config.title or "Window")
	Config.windowState(windowKey)
	local name = opts.text or opts.placeholder or kind
	local key
	if type(opts.configKey) == "string" and opts.configKey ~= "" then
		key = opts.configKey
	else
		local base = slug(tostring(tab._name) .. "/" .. tostring(section._titleText or (type(section._title) == "string" and section._title) or "Section") .. "/" .. tostring(kind) .. "/" .. tostring(name))
		key = base
		local suffix = 2
		while schemas[windowKey] and schemas[windowKey][key] do
			key = base .. "-" .. suffix
			suffix = suffix + 1
		end
	end
	local current = component:Get()
	local schema = {
		key = key,
		kind = kind,
		type = (opts.config and opts.config.type) or "string",
		default = (opts.config and opts.config.default ~= nil) and opts.config.default or encodeValue((opts.config and opts.config.type) or "string", current),
		validate = (opts.config and opts.config.validate) or opts.validate,
		get = function()
			return component:Get()
		end,
		set = function(value)
			component:Set(value)
		end,
	}
	if kind == "Toggle" then
		schema.type = schema.type == "string" and "boolean" or schema.type
	elseif kind == "Slider" then
		schema.type = schema.type == "string" and "number" or schema.type
	elseif kind == "Keybind" then
		schema.type = schema.type == "string" and "keybind" or schema.type
	elseif kind == "ColorPicker" then
		schema.type = schema.type == "string" and "color" or schema.type
	elseif kind == "Dropdown" then
		schema.type = schema.type == "string" and (opts.multi and "array" or "string") or schema.type
	end
	if opts.config and opts.config.type == nil then
		schema.default = encodeValue(schema.type, current)
	end
	schemas[windowKey] = schemas[windowKey] or {}
	schemas[windowKey][key] = schema
	values[windowKey] = values[windowKey] or {}
	values[windowKey][key] = schema.default

	local stored = data.values[windowKey]
	local raw = nil
	if type(stored) == "table" then
		raw = stored[key]
	end
	if raw ~= nil then
		local converted, ok = coerce(schema, raw)
		local valid = ok
		if valid and type(schema.validate) == "function" then
			local success, accepted = pcall(schema.validate, converted)
			valid = success and accepted ~= false
		end
		if valid then
			pcall(schema.set, converted)
			Config.status = "loaded"
		else
			print(string.format("[AurumUI] config %s: %s did not pass validation; default restored", key, typeName(raw)))
			Config.status = "repaired"
		end
	end

	local connected = component:OnChanged(function(valueNow)
		values[windowKey][key] = encodeValue(schema.type, valueNow)
		Config.markDirty()
	end)
	if connected == nil then
		-- Older code path; OnChanged returns the component.
	end
	component._configKey = key
	component._configSchema = schema
	Config.markDirty()
end

function Config.markDirtyAll()
	dirty = true
	if dueAt == nil then
		dueAt = now() + AURUM_CONFIG_DEBOUNCE
	end
	if saveConnection == nil then
		local heartbeat = Util.service("RunService").Heartbeat
		saveConnection = heartbeat:Connect(function()
			if dirty and dueAt and now() >= dueAt then
				Config.flush()
			end
		end)
	end
end

function Config.markDirty()
	Config.markDirtyAll()
end

local function buildJSON()
	local data = Config.ensure()
	local decodedValues = {}
	for windowKey, schemasForWindow in pairs(schemas) do
		decodedValues[windowKey] = {}
		for key, schema in pairs(schemasForWindow) do
			decodedValues[windowKey][key] = {
				type = schema.type,
				value = encodeValue(schema.type, schema.get()),
			}
		end
	end
	local output = {
		version = Config.VERSION,
		theme = Theme.Name,
		windows = data.windows,
		values = decodedValues,
	}
	local ok, text = pcall(function()
		return Util.service("HttpService"):JSONEncode(output)
	end)
	if not ok then
		return nil
	end
	return text
end

function Config.flush()
	dirty = false
	dueAt = nil
	if saveConnection then
		saveConnection:Disconnect()
		saveConnection = nil
	end
	local text = buildJSON()
	if type(text) ~= "string" then
		return false
	end
		if not Util.hasFileApi() then
		return true
	end
	local written = Util.writeFile(Config.TEMP, text)
	if not written or Util.readFile(Config.TEMP) ~= text then
		Config.status = "write-failed"
		warn("[AurumUI] config: temp write failed; existing config kept")
		return false
	end
	local previous = Util.readFile(Config.FILE)
	if previous and previous ~= "" then
		Util.writeFile(Config.BACKUP, previous)
	end
	if not Util.renameFile(Config.TEMP, Config.FILE) then
		Util.writeFile(Config.FILE, text)
	end
	if Util.readFile(Config.FILE) ~= text then
		Config.status = "write-failed"
		warn("[AurumUI] config: final write failed; backup kept")
		if previous then
			Util.writeFile(Config.FILE, previous)
		end
		return false
	end
	Util.removeFile(Config.TEMP)
	Config.status = "saved"
	return true
end

function Config.export(asJSON)
	if asJSON then
		return buildJSON()
	end
	local data = Config.ensure()
	local output = {
		version = Config.VERSION,
		theme = Theme.Name,
		windows = {},
		values = {},
	}
	for key, value in pairs(data.windows) do
		local copy = {}
		for field, fieldValue in pairs(value) do
			copy[field] = fieldValue
		end
		output.windows[key] = copy
	end
	for windowKey, schemasForWindow in pairs(schemas) do
		output.values[windowKey] = {}
		for key, schema in pairs(schemasForWindow) do
			output.values[windowKey][key] = {
				type = schema.type,
				value = encodeValue(schema.type, schema.get()),
			}
		end
	end
	return output
end

local function applyImported(imported)
	Config.data = imported
	Config.data.windows = Config.data.windows or {}
	Config.data.values = Config.data.values or {}
	for _, themeName in ipairs(Theme.ThemeNames) do
		if imported.theme == themeName then
			Theme.apply(themeName)
			break
		end
	end
	for windowKey, schemasForWindow in pairs(schemas) do
		local stored = Config.data.values[windowKey]
		if type(stored) == "table" then
			for key, schema in pairs(schemasForWindow) do
				local entry = stored[key]
				if type(entry) == "table" then
					local converted, ok = coerce(schema, entry.value)
					if ok then
						pcall(schema.set, converted)
					else
						print(string.format("[AurumUI] config %s: wrong type in file; default restored", key))
						pcall(schema.set, schema.default)
						Config.status = "repaired"
					end
				end
			end
		end
	end
	for windowKey, window in pairs(configWindows) do
		local state = Config.data.windows[windowKey]
		if type(state) == "table" then
			if tonumber(state.x) and tonumber(state.y) then
				window:SetPosition(tonumber(state.x), tonumber(state.y))
			end
			if tonumber(state.w) and tonumber(state.h) then
				window:SetSize(tonumber(state.w), tonumber(state.h))
			end
			if state.collapsed ~= nil then
				window:SetCollapsed(state.collapsed == true)
			end
			if type(state.tab) == "string" then
				window:SelectTab(state.tab)
			end
		end
	end
	Config.markDirty()
end

function Config.import(data)
	local parsed = data
	if type(data) == "string" then
		parsed = decode(data)
	end
	if type(parsed) ~= "table" then
		return false
	end
	parsed = migrate(parsed)
	if parsed == nil then
		return false
	end
	applyImported(parsed)
	return true
end

function Config.attach(window, title)
	window._configKey = tostring(title or "Window")
	configWindows[window._configKey] = window
	table.insert(windowOrder, window)
	Config.windowState(window._configKey)
end

function Config.reset()
	Config.data = defaults()
	Theme.apply("dark")
	for _, window in ipairs(windowOrder) do
		if not window._destroyed then
			window:SetPosition(window._defaultX or window._x, window._defaultY or window._y)
			window:SetSize(Theme.Size.windowW, Theme.Size.windowH)
			window:SetCollapsed(false)
			if window._tabs[1] then
				window:SelectTab(window._tabs[1])
			end
			for key, schema in pairs(schemas[window._configKey] or {}) do
				local ok = pcall(schema.set, schema.default)
				if not ok then
					warn("[AurumUI] config: could not reset " .. key)
				end
			end
			values[window._configKey] = {}
		end
	end
	Util.removeFile(Config.FILE)
	Util.removeFile(Config.BACKUP)
	Config.flush()
	return true
end

function Config.reload()
	local text = readText(Config.FILE) or readText(Config.BACKUP)
	if text == nil then
		Config.data = nil
		return false
	end
	local parsed = decode(text)
	if parsed == nil then
		Config.status = "corrupt"
		return false
	end
	applyImported(parsed)
	if Config.status ~= "repaired" then
		Config.status = "loaded"
	end
	return true
end

function Config.renameWindow(window, newTitle)
	local target = tostring(newTitle or "Window")
	if window._configKey == target then
		return
	end
	local data = Config.ensure()
	local old = window._configKey
	if old and data.windows[old] then
		data.windows[target] = data.windows[old]
		data.windows[old] = nil
	end
	configWindows[old] = nil
	window._configKey = target
	configWindows[target] = window
	Config.windowState(target)
	Config.markDirty()
end

function Config.forgetWindow(window)
	if window and window._configKey then
		configWindows[window._configKey] = nil
	end
end
