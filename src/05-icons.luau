-- Icons are drawn from line segments on a 16x16 grid, so the library ships
-- with no image assets. Strokes are 2px with rounded caps.
--
-- A path is a list of segments {x1, y1, x2, y2}. Dots are {dot = x, y, r}.

local IconPaths = {
	home = { { 3, 7.5, 8, 3.5 }, { 8, 3.5, 13, 7.5 }, { 4.5, 7, 4.5, 13 }, { 11.5, 7, 11.5, 13 }, { 4.5, 13, 11.5, 13 } },
	route = { { 4, 4, 4, 9.5 }, { 4, 9.5, 11, 9.5 }, { 11, 9.5, 11, 12 }, { dot = 4, y = 3, r = 1.6 }, { dot = 11, y = 13, r = 1.6 } },
	database = { { 3, 4, 13, 4 }, { 3, 8, 13, 8 }, { 3, 12, 13, 12 }, { 3, 4, 3, 8 }, { 3, 8, 3, 12 }, { 13, 4, 13, 8 }, { 13, 8, 13, 12 } },
	settings = { { 2.5, 4, 13.5, 4 }, { 2.5, 8, 13.5, 8 }, { 2.5, 12, 13.5, 12 }, { 6, 2.5, 6, 5.5 }, { 11, 6.5, 11, 9.5 }, { 4.5, 10.5, 4.5, 13.5 } },
	bug = { { 3, 5, 5.5, 7 }, { 13, 5, 10.5, 7 }, { 8, 2.5, 8, 5 }, { 4, 10, 6.5, 10 }, { 12, 10, 9.5, 10 }, { 5, 13.5, 7, 12 }, { 11, 13.5, 9, 12 }, { dot = 8, y = 9, r = 3.2 } },
	search = { { 10.6, 10.6, 13.5, 13.5 }, { dot = 7, y = 7, r = 4.2 } },
	check = { { 3.5, 8.5, 6.5, 11.5 }, { 6.5, 11.5, 12.5, 4.5 } },
	close = { { 4, 4, 12, 12 }, { 12, 4, 4, 12 } },
	chevronDown = { { 4, 6, 8, 10 }, { 8, 10, 12, 6 } },
	chevronRight = { { 6, 4, 10, 8 }, { 10, 8, 6, 12 } },
	chevronLeft = { { 10, 4, 6, 8 }, { 6, 8, 10, 12 } },
	plus = { { 8, 3.5, 8, 12.5 }, { 3.5, 8, 12.5, 8 } },
	play = { { 5, 3.5, 5, 12.5 }, { 5, 3.5, 12.5, 8 }, { 12.5, 8, 5, 12.5 } },
	grip = { { dot = 5, y = 5, r = 1.1 }, { dot = 8, y = 5, r = 1.1 }, { dot = 11, y = 5, r = 1.1 }, { dot = 5, y = 8, r = 1.1 }, { dot = 8, y = 8, r = 1.1 }, { dot = 11, y = 8, r = 1.1 }, { dot = 5, y = 11, r = 1.1 }, { dot = 8, y = 11, r = 1.1 }, { dot = 11, y = 11, r = 1.1 } },
	info = { { dot = 8, y = 8, r = 5.2 }, { 8, 7.4, 8, 11.4 }, { dot = 8, y = 5.2, r = 1.1 } },
	warning = { { 8, 3, 13.5, 13 }, { 13.5, 13, 2.5, 13 }, { 2.5, 13, 8, 3 }, { 8, 7, 8, 10 }, { dot = 8, y = 11.6, r = 1 } },
	clock = { { dot = 8, y = 8, r = 5.2 }, { 8, 8, 8, 4.8 }, { 8, 8, 10.8, 9.4 } },
	energy = { { 9, 2.5, 6, 8.5 }, { 6, 8.5, 8.5, 8.5 }, { 8.5, 8.5, 7, 13.5 }, { 7, 13.5, 11, 7 }, { 11, 7, 8.5, 7 } },
	drag = { { 8, 3, 8, 13 }, { 3, 8, 13, 8 }, { 4.5, 4.5, 8, 3 }, { 8, 3, 11.5, 4.5 }, { 4.5, 11.5, 8, 13 }, { 8, 13, 11.5, 11.5 } },
}

local IconSegmentCache = {}

local function buildSegments(name, thickness)
	local key = name .. ":" .. thickness
	local cached = IconSegmentCache[key]
	if cached then
		return cached
	end
	local path = IconPaths[name]
	if not path then
		return nil
	end
	local segments = {}
	for _, entry in ipairs(path) do
		if entry.dot then
			table.insert(segments, {
				x = entry.x or entry[1] or entry.dot,
				y = entry.y or entry[2],
				w = entry.r * 2,
				h = entry.r * 2,
				rotation = 0,
			})
		else
			local x1, y1, x2, y2 = entry[1], entry[2], entry[3], entry[4]
			local dx, dy = x2 - x1, y2 - y1
			local length = math.sqrt(dx * dx + dy * dy)
			table.insert(segments, {
				x = (x1 + x2) / 2,
				y = (y1 + y2) / 2,
				w = length,
				h = thickness,
				rotation = math.deg(math.atan2(dy, dx)),
			})
		end
	end
	IconSegmentCache[key] = segments
	return segments
end

-- Returns { root = Frame, tint = function(Color3) }.
-- The root is always `box` square and the drawing is centred in it.
local function Icon(parent, name, color, box, transparency)
	box = box or Theme.Size.iconBox
	local thickness = Theme.Size.iconStroke
	local scale = box / 16
	local root = New("Frame", {
		Name = "Icon_" .. tostring(name),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(box, box),
		ClipsDescendants = false,
	}, parent)

	local segments = buildSegments(name, thickness)
	local parts = {}
	if not segments then
		return {
			root = root,
			tint = function() end,
			parts = parts,
		}
	end

	for index, segment in ipairs(segments) do
		local line = New("Frame", {
			Name = "Seg" .. index,
			BackgroundColor3 = color,
			BackgroundTransparency = transparency or 0,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(segment.x * scale, segment.y * scale),
			Size = UDim2.fromOffset(segment.w * scale, segment.h * scale),
			Rotation = segment.rotation,
		}, root)
		if segment.rotation == 0 and segment.w == segment.h then
			Corner(line, Theme.Radius.pill)
		else
			Corner(line, Theme.Radius.pill)
		end
		table.insert(parts, line)
	end

	return {
		root = root,
		parts = parts,
		tint = function(nextColor, nextTransparency)
			for _, part in ipairs(parts) do
				part.BackgroundColor3 = nextColor
				if nextTransparency ~= nil then
					part.BackgroundTransparency = nextTransparency
				end
			end
		end,
	}
end
