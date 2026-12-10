-- Small helpers. No dependency outside the Roblox API.

local Util = {}
local Services = {}

function Util.service(name)
	local service = Services[name]
	if service == nil then
		service = game:GetService(name)
		Services[name] = service
	end
	return service
end

function Util.viewport()
	local ok, size = pcall(function()
		local camera = workspace.CurrentCamera
		return camera and camera.ViewportSize
	end)
	if ok and size and size.X > 0 and size.Y > 0 then
		return size
	end
	return Vector2.new(1920, 1080)
end

function Util.executorEnv()
	if type(getgenv) == "function" then
		local ok, env = pcall(getgenv)
		if ok and type(env) == "table" then
			return env
		end
	end
	return nil
end

function Util.hasFileApi()
	if type(writefile) == "function" and type(readfile) == "function" then
		return true
	end
	local env = Util.executorEnv()
	return env ~= nil
		and type(env.writefile) == "function"
		and type(env.readfile) == "function"
end

function Util.writeFile(name, contents)
	if not Util.hasFileApi() then
		return false
	end
	local env = Util.executorEnv()
	local writer = (env and env.writefile) or writefile
	local ok = pcall(writer, name, contents)
	return ok
end

function Util.fileExists(name)
	local env = Util.executorEnv()
	local fn = (env and env.isfile) or isfile
	if type(fn) == "function" then
		local ok, exists = pcall(fn, name)
		return ok and exists == true
	end
	return Util.readFile(name) ~= nil
end

function Util.removeFile(name)
	local env = Util.executorEnv()
	local fn = env and env.delfile
	if type(fn) == "function" then
		pcall(fn, name)
		return true
	end
	return false
end

function Util.renameFile(from, to)
	local env = Util.executorEnv()
	if env and type(env.rename) == "function" then
		local ok = pcall(env.rename, from, to)
		if ok then
			return true
		end
	end
	return false
end

function Util.readFile(name)
	if not Util.hasFileApi() then
		return nil
	end
	local env = Util.executorEnv()
	local reader = (env and env.readfile) or readfile
	local ok, contents = pcall(reader, name)
	if ok and type(contents) == "string" then
		return contents
	end
	return nil
end

function Util.jsonEncode(value)
	local ok, text = pcall(function()
		return Util.service("HttpService"):JSONEncode(value)
	end)
	if ok and type(text) == "string" then
		return text
	end
	return nil
end

function Util.jsonDecode(text)
	if type(text) ~= "string" or text == "" then
		return nil
	end
	local ok, value = pcall(function()
		return Util.service("HttpService"):JSONDecode(text)
	end)
	if ok and type(value) == "table" then
		return value
	end
	return nil
end

function Util.slug(text)
	local value = tostring(text or ""):lower():gsub("[^%w]+", "-"):gsub("^-", ""):gsub("-$", "")
	if value == "" then
		return "value"
	end
	return value
end

function Util.clamp(value, low, high)
	if value < low then
		return low
	end
	if value > high then
		return high
	end
	return value
end

function Util.round(value)
	return math.floor(value + 0.5)
end

function Util.lerp(a, b, t)
	return a + (b - a) * t
end

function Util.sign(value)
	if value < 0 then
		return -1
	end
	return 1
end

function Util.mix(a, b, t)
	return a:Lerp(b, Util.clamp(t, 0, 1))
end

function Util.channel(value)
	value = value / 255
	if value <= 0.04045 then
		return value / 12.92
	end
	return ((value + 0.055) / 1.055) ^ 2.4
end

function Util.luminance(color)
	return 0.2126 * Util.channel(color.R * 255)
		+ 0.7152 * Util.channel(color.G * 255)
		+ 0.0722 * Util.channel(color.B * 255)
end

function Util.contrast(a, b)
	local la, lb = Util.luminance(a), Util.luminance(b)
	local lighter, darker = math.max(la, lb), math.min(la, lb)
	return (lighter + 0.05) / (darker + 0.05)
end

function Util.measure(text, size, font)
	local ok, result = pcall(function()
		return Util.service("TextService"):GetTextSize(text, size, font, Vector2.new(0, 0))
	end)
	if ok and result then
		return result
	end
	return Vector2.new(#tostring(text) * size * 0.55, size)
end

function Util.formatNumber(value, decimals)
	decimals = decimals or 0
	if decimals <= 0 then
		return tostring(Util.round(value))
	end
	return string.format("%." .. decimals .. "f", value)
end

function Util.trim(text)
	return (tostring(text):gsub("^%s+", ""):gsub("%s+$", ""))
end

function Util.copy(source)
	local result = {}
	for key, value in next, source do
		result[key] = value
	end
	return result
end

function Util.count(source)
	local total = 0
	for _ in next, source do
		total = total + 1
	end
	return total
end

function Util.find(list, predicate)
	for index, value in ipairs(list) do
		if predicate(value, index) then
			return value, index
		end
	end
	return nil
end

function Util.hsvToColor(hue, saturation, value)
	hue = hue % 1
	saturation = Util.clamp(saturation, 0, 1)
	value = Util.clamp(value, 0, 1)
	local sector = hue * 6
	local index = math.floor(sector)
	local fraction = sector - index
	local p = value * (1 - saturation)
	local q = value * (1 - fraction * saturation)
	local t = value * (1 - (1 - fraction) * saturation)
	local r, g, b
	if index == 0 then
		r, g, b = value, t, p
	elseif index == 1 then
		r, g, b = q, value, p
	elseif index == 2 then
		r, g, b = p, value, t
	elseif index == 3 then
		r, g, b = p, q, value
	elseif index == 4 then
		r, g, b = t, p, value
	else
		r, g, b = value, p, q
	end
	return Color3.new(r, g, b)
end

function Util.colorToHsv(color)
	local r, g, b = color.R, color.G, color.B
	local maximum = math.max(r, g, b)
	local minimum = math.min(r, g, b)
	local delta = maximum - minimum
	local hue = 0
	if delta > 0 then
		if maximum == r then
			hue = ((g - b) / delta) % 6
		elseif maximum == g then
			hue = (b - r) / delta + 2
		else
			hue = (r - g) / delta + 4
		end
		hue = hue / 6
	end
	local saturation = maximum > 0 and delta / maximum or 0
	return hue, saturation, maximum
end

function Util.hexFromColor(color)
	return string.format(
		"%02X%02X%02X",
		math.floor(color.R * 255 + 0.5),
		math.floor(color.G * 255 + 0.5),
		math.floor(color.B * 255 + 0.5)
	)
end

function Util.colorFromHex(text)
	local clean = tostring(text or ""):gsub("^#", ""):gsub("%s", "")
	if #clean ~= 6 or clean:find("%X") then
		return nil
	end
	local r = tonumber(clean:sub(1, 2), 16)
	local g = tonumber(clean:sub(3, 4), 16)
	local b = tonumber(clean:sub(5, 6), 16)
	if not (r and g and b) then
		return nil
	end
	return Color3.fromRGB(r, g, b)
end

function Util.now()
	if type(os) == "table" and type(os.clock) == "function" then
		return os.clock()
	end
	return 0
end
