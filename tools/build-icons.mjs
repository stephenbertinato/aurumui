// tools/build-icons.mjs
// Vendored Lucide geometry -> one white-on-transparent atlas (2x and 4x) +
// assets/lucide/icons.json + the compiled data table inside src/05-icons.luau.
//
// Run: node tools/build-icons.mjs
// The Luau runtime below is generated into src/05-icons.luau, so the dist never
// reads JSON and never fetches an icon at runtime.

import fs from "node:fs";
import path from "node:path";
import sharp from "sharp";

const ROOT = process.cwd();
const SVG_DIR = path.join(ROOT, "assets/lucide/svg");
const OUT_DIR = path.join(ROOT, "assets/lucide");
const ICON_SRC = path.join(ROOT, "src/05-icons.luau");

const NAMES = [
  "house", "route", "database", "settings", "bug", "search", "check", "x",
  "chevron-down", "chevron-right", "chevron-left", "plus", "play",
  "grip-vertical", "info", "triangle-alert", "clock", "zap", "move",
  "trash-2", "refresh-cw", "save", "download", "upload", "minus", "circle-alert",
];

// 1.5 units of optical padding on every side (cell / 16) so a 2px stroke with
// round caps never touches the cell edge. Both densities use the same ratio.
const DENSITIES = { 2: { cell: 48, pad: 3 }, 4: { cell: 96, pad: 6 } };
const COLUMNS = 8;
const STROKE = 2;

function attributes(source) {
  const out = {};
  for (const match of source.matchAll(/([a-zA-Z][a-zA-Z0-9-]*)="([^"]*)"/g)) out[match[1]] = match[2];
  return out;
}

function elements(svg) {
  const found = [];
  for (const match of svg.matchAll(/<(path|line|circle|rect|polyline|ellipse)\b([^>]*?)\/?>/g)) {
    found.push({ tag: match[1], attrs: attributes(match[2]) });
  }
  return found;
}

function num(value, fallback = 0) {
  const parsed = Number.parseFloat(value);
  return Number.isFinite(parsed) ? parsed : fallback;
}

function circlePath(cx, cy, rx, ry) {
  return [
    `M ${cx - rx} ${cy}`,
    `A ${rx} ${ry} 0 0 1 ${cx} ${cy - ry}`,
    `A ${rx} ${ry} 0 0 1 ${cx + rx} ${cy}`,
    `A ${rx} ${ry} 0 0 1 ${cx} ${cy + ry}`,
    `A ${rx} ${ry} 0 0 1 ${cx - rx} ${cy}`,
    "Z",
  ].join(" ");
}

function roundedRect(x, y, width, height, rx, ry) {
  const radiusX = Math.min(rx || 0, width / 2);
  const radiusY = ry || rx || 0;
  if (radiusX <= 0 || radiusY <= 0) {
    return `M ${x} ${y} H ${x + width} V ${y + height} H ${x} Z`;
  }
  return [
    `M ${x + radiusX} ${y}`,
    `H ${x + width - radiusX}`,
    `A ${radiusX} ${radiusY} 0 0 1 ${x + width} ${y + radiusY}`,
    `V ${y + height - radiusY}`,
    `A ${radiusX} ${radiusY} 0 0 1 ${x + width - radiusX} ${y + height}`,
    `H ${x + radiusX}`,
    `A ${radiusX} ${radiusY} 0 0 1 ${x} ${y + height - radiusY}`,
    `V ${y + radiusY}`,
    `A ${radiusX} ${radiusY} 0 0 1 ${x + radiusX} ${y}`,
    "Z",
  ].join(" ");
}

function toPath(element) {
  const a = element.attrs;
  switch (element.tag) {
    case "path":
      return a.d ? a.d.trim() : "";
    case "line":
      return `M ${num(a.x1)} ${num(a.y1)} L ${num(a.x2)} ${num(a.y2)}`;
    case "circle":
      return circlePath(num(a.cx), num(a.cy), num(a.r, 1), num(a.r, 1));
    case "ellipse":
      return circlePath(num(a.cx), num(a.cy), num(a.rx, 1), num(a.ry, 1));
    case "rect": {
      const x = num(a.x), y = num(a.y), w = num(a.width), h = num(a.height);
      return roundedRect(x, y, w, h, num(a.rx), num(a.ry, num(a.rx)));
    }
    case "polyline": {
      const points = (a.points || "").trim().split(/[\s,]+/).map(Number).filter((n) => Number.isFinite(n));
      if (points.length < 4) return "";
      let d = `M ${points[0]} ${points[1]}`;
      for (let i = 2; i + 1 < points.length; i += 2) d += ` L ${points[i]} ${points[i + 1]}`;
      return d;
    }
    default:
      return "";
  }
}

function cellSvg(paths, cell, pad) {
  const scale = (cell - pad * 2) / 24;
  const body = paths.map((d) => `<path d="${d}"/>`).join("");
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${cell}" height="${cell}" viewBox="0 0 ${cell} ${cell}">
    <g transform="translate(${pad} ${pad}) scale(${scale})" fill="none" stroke="#ffffff" stroke-width="${STROKE}" stroke-linecap="round" stroke-linejoin="round">${body}</g>
  </svg>`;
}

async function renderCell(paths, cell, pad) {
  const svg = Buffer.from(cellSvg(paths, cell, pad));
  return sharp(svg).ensureAlpha().raw().toBuffer();
}

function parseVersion() {
  const pkg = JSON.parse(fs.readFileSync(path.join(ROOT, "node_modules/lucide-static/package.json"), "utf8"));
  return pkg.version;
}

function luauTable(icons) {
  const rows = [];
  for (const name of NAMES) {
    const entry = icons[name];
    const paths = entry.paths.map((d) => `\t\t\t${JSON.stringify(d)},`).join("\n");
    const rect = (density) => {
      const r = entry.rects[density];
      return `{ x = ${r.x}, y = ${r.y}, w = ${r.w}, h = ${r.h}, u0 = ${r.u0.toFixed(6)}, v0 = ${r.v0.toFixed(6)}, u1 = ${r.u1.toFixed(6)}, v1 = ${r.v1.toFixed(6)} }`;
    };
    rows.push(`\t["${name}"] = {\n\t\tpaths = {\n${paths}\n\t\t},\n\t\trects = { [2] = ${rect(2)}, [4] = ${rect(4)} },\n\t},`);
  }
  return `local ICONS = {\n${rows.join("\n")}\n}`;
}

async function main() {
  const svgFiles = fs.readdirSync(SVG_DIR).filter((file) => file.endsWith(".svg"));
  const missing = NAMES.filter((name) => !svgFiles.includes(`${name}.svg`));
  if (missing.length) throw new Error(`missing vendored SVGs: ${missing.join(", ")}`);

  const icons = {};
  for (const name of NAMES) {
    const svg = fs.readFileSync(path.join(SVG_DIR, `${name}.svg`), "utf8");
    const paths = elements(svg).map(toPath).filter((d) => d.length > 0);
    if (!paths.length) throw new Error(`no drawable geometry in ${name}.svg`);
    icons[name] = { paths, rects: {} };
  }

  const rows = Math.ceil(NAMES.length / COLUMNS);
  const width = COLUMNS * DENSITIES[4].cell;
  const fourHeight = rows * DENSITIES[4].cell;
  const twoHeight = rows * DENSITIES[2].cell;
  const height = fourHeight + twoHeight;
  const atlas = Buffer.alloc(width * height * 4, 0);

  async function place(name, density) {
    const { cell, pad } = DENSITIES[density];
    const index = NAMES.indexOf(name);
    const col = index % COLUMNS;
    const row = Math.floor(index / COLUMNS);
    const x = col * cell;
    const y = density === 4 ? row * cell : fourHeight + row * cell;
    const raw = await renderCell(icons[name].paths, cell, pad);
    if (raw.length !== cell * cell * 4) throw new Error(`unexpected raster size for ${name} at ${density}x`);
    for (let py = 0; py < cell; py += 1) {
      const src = py * cell * 4;
      const dst = ((y + py) * width + x) * 4;
      raw.copy(atlas, dst, src, src + cell * 4);
    }
    icons[name].rects[density] = {
      x, y, w: cell, h: cell,
      u0: x / width, v0: y / height, u1: (x + cell) / width, v1: (y + cell) / height,
    };
  }

  for (const density of [4, 2]) {
    for (const name of NAMES) await place(name, density);
  }

  for (const name of NAMES) {
    for (const density of [2, 4]) {
      const rect = icons[name].rects[density];
      if (!rect || rect.w <= 0 || rect.h <= 0) throw new Error(`${name} is missing a ${density}x rect`);
      if (rect.x < 0 || rect.y < 0 || rect.x + rect.w > width || rect.y + rect.h > height) {
        throw new Error(`${name} ${density}x rect is outside the atlas`);
      }
    }
    const r2 = icons[name].rects[2];
    let pixels = 0;
    for (let py = r2.y; py < r2.y + r2.h; py += 1) {
      for (let px = r2.x; px < r2.x + r2.w; px += 1) {
        if (atlas[(py * width + px) * 4 + 3] > 8) pixels += 1;
      }
    }
    if (pixels < 12) throw new Error(`${name} rendered an empty atlas cell`);
  }

  await sharp(atlas, { raw: { width, height, channels: 4 } }).png().toFile(path.join(OUT_DIR, "atlas.png"));

  const lucideVersion = parseVersion();
  const json = {
    version: 1,
    lucideVersion,
    stroke: STROKE,
    grid: 24,
    atlas: { width, height, file: "atlas.png" },
    densities: { 2: { cell: DENSITIES[2].cell }, 4: { cell: DENSITIES[4].cell } },
    icons: Object.fromEntries(NAMES.map((name) => [name, icons[name].rects])),
  };
  fs.writeFileSync(path.join(OUT_DIR, "icons.json"), JSON.stringify(json, null, 2) + "\n");

  const header = [
    "-- AurumUI icons: real Lucide geometry, loaded from an atlas or rasterised",
    "-- into an EditableImage at runtime. Generated by tools/build-icons.mjs.",
    "-- Do not edit the table or the runtime by hand.",
    "",
  ].join("\n");
  fs.writeFileSync(ICON_SRC, header + luauTable(icons) + "\n\n" + RUNTIME);

  console.log(`icons: ${NAMES.length} at 2x and 4x`);
  console.log(`atlas: assets/lucide/atlas.png ${width}x${height}, density cells 48 and 96`);
  console.log(`lucide: ${lucideVersion}`);
  console.log(`wrote: src/05-icons.luau`);
}

const RUNTIME = String.raw`-- Runtime ------------------------------------------------------------------

local Icon = {}
Icon.names = {}
Icon.AtlasId = ""
Icon._live = {}
Icon._cache = {}
Icon._atlasValid = nil

for name in pairs(ICONS) do
	Icon.names[name] = true
end

local warned = {}
local function warnOnce(key, message)
	if warned[key] then
		return
	end
	warned[key] = true
	warn(message)
end

local function roleColor(role)
	if Paint then
		local ok, color = pcall(Paint.color, role)
		if ok and color then
			return color
		end
	end
	if Theme and Theme.Color and Theme.Color[role] then
		return Theme.Color[role]
	end
	if type(role) == "userdata" then
		return role
	end
	return Color3.new(1, 1, 1)
end

local function bindTint(instance, role)
	if Paint then
		Paint.bind(instance, "ImageColor3", role)
	else
		instance.ImageColor3 = roleColor(role)
	end
end

local function dangerColor()
	if Theme and Theme.Color and Theme.Color.danger then
		return Theme.Color.danger
	end
	return Color3.fromRGB(226, 119, 110)
end

-- SVG path flattening -------------------------------------------------------
-- Lucide paths use M, L, H, V, C, S, Q, T, A and Z, absolute and relative.

local function tokenizePath(d)
	local tokens = {}
	local index = 1
	while index <= #d do
		local char = string.sub(d, index, index)
		if string.match(char, "%a") then
			table.insert(tokens, char)
			index = index + 1
		elseif string.match(char, "[%s,]") then
			index = index + 1
		else
			local number = string.match(d, "^-?%d*%.?%d+[eE][-+]?%d+", index)
				or string.match(d, "^-?%d*%.?%d+", index)
				or string.match(d, "^-?%d+", index)
			if number then
				table.insert(tokens, tonumber(number))
				index = index + #number
			else
				index = index + 1
			end
		end
	end
	return tokens
end

local function flattenPath(d)
	local tokens = tokenizePath(d)
	local subpaths = {}
	local current = nil
	local cx, cy = 0, 0
	local startX, startY = 0, 0
	local lastControlX, lastControlY = nil, nil
	local command = nil
	local index = 1

	local function begin(x, y)
		current = { { x, y } }
		table.insert(subpaths, current)
		cx, cy = x, y
		startX, startY = x, y
	end

	local function addPoint(x, y)
		if not current then
			begin(cx, cy)
		end
		table.insert(current, { x, y })
		cx, cy = x, y
	end

	local function cubic(x1, y1, x2, y2, x3, y3)
		local x0, y0 = cx, cy
		for step = 1, 16 do
			local t = step / 16
			local u = 1 - t
			addPoint(
				u * u * u * x0 + 3 * u * u * t * x1 + 3 * u * t * t * x2 + t * t * t * x3,
				u * u * u * y0 + 3 * u * u * t * y1 + 3 * u * t * t * y2 + t * t * t * y3
			)
		end
		lastControlX, lastControlY = x2, y2
	end

	local function quadratic(x1, y1, x2, y2)
		local x0, y0 = cx, cy
		for step = 1, 12 do
			local t = step / 12
			local u = 1 - t
			addPoint(
				u * u * x0 + 2 * u * t * x1 + t * t * x2,
				u * u * y0 + 2 * u * t * y1 + t * t * y2
			)
		end
		lastControlX, lastControlY = x1, y1
	end

	local function arc(x1, y1, rx, ry, rotation, largeArc, sweep, x2, y2)
		if rx == 0 or ry == 0 then
			addPoint(x2, y2)
			return
		end
		local phi = math.rad(rotation)
		local cosPhi, sinPhi = math.cos(phi), math.sin(phi)
		local dx, dy = (x1 - x2) / 2, (y1 - y2) / 2
		local x1p = cosPhi * dx + sinPhi * dy
		local y1p = -sinPhi * dx + cosPhi * dy
		rx, ry = math.abs(rx), math.abs(ry)
		local lambda = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry)
		if lambda > 1 then
			local factor = math.sqrt(lambda)
			rx, ry = rx * factor, ry * factor
		end
		local sign = (largeArc ~= sweep) and 1 or -1
		local numerator = rx * rx * ry * ry - rx * rx * y1p * y1p - ry * ry * x1p * x1p
		local denominator = rx * rx * y1p * y1p + ry * ry * x1p * x1p
		local coefficient = 0
		if denominator > 0 then
			coefficient = sign * math.sqrt(math.max(0, numerator / denominator))
		end
		local cxp = coefficient * (rx * y1p / ry)
		local cyp = coefficient * (-ry * x1p / rx)
		local centerX = cosPhi * cxp - sinPhi * cyp + (x1 + x2) / 2
		local centerY = sinPhi * cxp + cosPhi * cyp + (y1 + y2) / 2

		local function angle(ux, uy, vx, vy)
			local dot = ux * vx + uy * vy
			local len = math.sqrt((ux * ux + uy * uy) * (vx * vx + vy * vy))
			if len == 0 then
				return 0
			end
			local result = math.acos(math.clamp(dot / len, -1, 1))
			if ux * vy - uy * vx < 0 then
				result = -result
			end
			return result
		end

		local theta1 = angle(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry)
		local delta = angle((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry)
		if not sweep and delta > 0 then
			delta = delta - math.pi * 2
		elseif sweep and delta < 0 then
			delta = delta + math.pi * 2
		end
		local steps = math.max(8, math.ceil(math.abs(delta) / (math.pi / 16)))
		for step = 1, steps do
			local theta = theta1 + delta * (step / steps)
			local px = centerX + rx * math.cos(theta) * cosPhi - ry * math.sin(theta) * sinPhi
			local py = centerY + rx * math.cos(theta) * sinPhi + ry * math.sin(theta) * cosPhi
			addPoint(px, py)
		end
	end

	while index <= #tokens do
		local token = tokens[index]
		if type(token) == "string" then
			command = token
			index = index + 1
		end
		if not command then
			break
		end
		local upper = string.upper(command)
		local relative = command ~= upper
		local counts = { M = 2, L = 2, H = 1, V = 1, C = 6, S = 4, Q = 4, T = 2, A = 7, Z = 0 }
		local need = counts[upper]
		if not need then
			break
		end
		if need == 0 then
			if current then
				table.insert(current, { startX, startY })
			end
			cx, cy = startX, startY
			lastControlX, lastControlY = nil, nil
			command = nil
		else
			if index + need - 1 > #tokens then
				break
			end
			local a = {}
			for k = 1, need do
				a[k] = tokens[index + k - 1]
			end
			index = index + need
			if upper == "A" then
				if relative then
					a[6] = cx + a[6]
					a[7] = cy + a[7]
				end
				arc(cx, cy, a[1], a[2], a[3], a[4] ~= 0, a[5] ~= 0, a[6], a[7])
			elseif upper == "H" then
				lastControlX, lastControlY = nil, nil
				local x = a[1]
				if relative then
					x = cx + x
				end
				addPoint(x, cy)
			elseif upper == "V" then
				lastControlX, lastControlY = nil, nil
				local y = a[1]
				if relative then
					y = cy + y
				end
				addPoint(cx, y)
			elseif upper == "M" then
				local x, y = a[1], a[2]
				if relative then
					x, y = cx + x, cy + y
				end
				begin(x, y)
				lastControlX, lastControlY = nil, nil
				command = relative and "l" or "L"
			elseif upper == "L" or upper == "T" then
				local x, y = a[1], a[2]
				if upper == "L" then
					lastControlX, lastControlY = nil, nil
				end
				if relative then
					x, y = cx + x, cy + y
				end
				if upper == "T" and lastControlX then
					local reflectX, reflectY = 2 * cx - lastControlX, 2 * cy - lastControlY
					quadratic(reflectX, reflectY, x, y)
				else
					if upper == "T" then
						lastControlX, lastControlY = nil, nil
					end
					addPoint(x, y)
				end
			elseif upper == "C" then
				local x1, y1, x2, y2, x3, y3 = a[1], a[2], a[3], a[4], a[5], a[6]
				if relative then
					x1, y1 = cx + x1, cy + y1
					x2, y2 = cx + x2, cy + y2
					x3, y3 = cx + x3, cy + y3
				end
				cubic(x1, y1, x2, y2, x3, y3)
			elseif upper == "S" then
				local x2, y2, x3, y3 = a[1], a[2], a[3], a[4]
				if relative then
					x2, y2 = cx + x2, cy + y2
					x3, y3 = cx + x3, cy + y3
				end
				local x1, y1 = cx, cy
				if lastControlX then
					x1, y1 = 2 * cx - lastControlX, 2 * cy - lastControlY
				end
				cubic(x1, y1, x2, y2, x3, y3)
			elseif upper == "Q" then
				local x1, y1, x2, y2 = a[1], a[2], a[3], a[4]
				if relative then
					x1, y1 = cx + x1, cy + y1
					x2, y2 = cx + x2, cy + y2
				end
				quadratic(x1, y1, x2, y2)
			end
		end
	end
	return subpaths
end

-- Rasterise a 2px stroke on the 24 unit grid, with round caps and joins.

local function rasterize(entry, size)
	local pad = size / 24
	local scale = (size - pad * 2) / 24
	local strokes = {}
	for _, d in ipairs(entry.paths) do
		for _, subpath in ipairs(flattenPath(d)) do
			for pointIndex = 2, #subpath do
				local a, b = subpath[pointIndex - 1], subpath[pointIndex]
				local x1, y1 = a[1] * scale + pad, a[2] * scale + pad
				local x2, y2 = b[1] * scale + pad, b[2] * scale + pad
				table.insert(strokes, {
					x1 = x1, y1 = y1, x2 = x2, y2 = y2,
					minX = math.min(x1, x2), maxX = math.max(x1, x2),
					minY = math.min(y1, y2), maxY = math.max(y1, y2),
				})
			end
		end
	end
	local pixels = buffer.create(size * size * 4)
	local radius = scale
	local reach = radius + 1
	for py = 0, size - 1 do
		for px = 0, size - 1 do
			local x, y = px + 0.5, py + 0.5
			local best = reach
			for _, stroke in ipairs(strokes) do
				if x >= stroke.minX - reach and x <= stroke.maxX + reach and y >= stroke.minY - reach and y <= stroke.maxY + reach then
					local vx, vy = stroke.x2 - stroke.x1, stroke.y2 - stroke.y1
					local wx, wy = x - stroke.x1, y - stroke.y1
					local lengthSquared = vx * vx + vy * vy
					local t = 0
					if lengthSquared > 0 then
						t = math.clamp((wx * vx + wy * vy) / lengthSquared, 0, 1)
					end
					local dx, dy = wx - vx * t, wy - vy * t
					local distance = math.sqrt(dx * dx + dy * dy)
					if distance < best then
						best = distance
					end
				end
			end
			local coverage = math.clamp(radius + 0.5 - best, 0, 1)
			if coverage > 0.0039 then
				local offset = (py * size + px) * 4
				buffer.writeu8(pixels, offset, 255)
				buffer.writeu8(pixels, offset + 1, 255)
				buffer.writeu8(pixels, offset + 2, 255)
				buffer.writeu8(pixels, offset + 3, math.floor(coverage * 255 + 0.5))
			end
		end
	end
	return pixels
end

local function rasterContent(name, entry, box)
	local key = name .. ":" .. tostring(box)
	if Icon._cache[key] then
		return Icon._cache[key]
	end
	if not AssetService or not AssetService.CreateEditableImage or not buffer or not Content then
		return nil
	end
	local size = box * 4
	local ok, pixels = pcall(rasterize, entry, size)
	if not ok then
		warnOnce("raster:" .. name, "[AurumUI] could not rasterise the icon " .. name .. ": " .. tostring(pixels))
		return nil
	end
	local okImage, content = pcall(function()
		local editable = AssetService:CreateEditableImage({ Size = Vector2.new(size, size) })
		editable:WritePixelsBuffer(Vector2.zero, Vector2.new(size, size), pixels)
		return Content.fromObject(editable)
	end)
	if not okImage or not content then
		return nil
	end
	Icon._cache[key] = content
	return content
end

-- Rendering -----------------------------------------------------------------

local function clearRoot(root)
	for _, child in ipairs(root:GetChildren()) do
		child:Destroy()
	end
end

local function drawPlaceholder(root, name, box, transparency)
	local slash = New("Frame", {
		Name = "PlaceholderSlash",
		BackgroundColor3 = dangerColor(),
		BackgroundTransparency = transparency or 0,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(math.floor(box * 0.62), Theme.Size.iconStroke or 2),
		Rotation = 45,
	}, root)
	if Paint then
		Paint.bind(slash, "BackgroundColor3", "danger")
	end
	Corner(slash, Theme.Radius.pill)
	local top = New("Frame", {
		Name = "PlaceholderSlash",
		BackgroundColor3 = dangerColor(),
		BackgroundTransparency = transparency or 0,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(math.floor(box * 0.62), Theme.Size.iconStroke or 2),
		Rotation = -45,
	}, root)
	if Paint then
		Paint.bind(top, "BackgroundColor3", "danger")
	end
	Corner(top, Theme.Radius.pill)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = Theme.Size.iconStroke or 2
	stroke.Color = dangerColor()
	stroke.Parent = root
	if Paint then
		Paint.bind(stroke, "Color", "danger")
	end
end

local function drawAtlas(root, name, role, box, transparency)
	if Icon._atlasValid == false then
		return false
	end
	local entry = ICONS[name]
	if not entry then
		return false
	end
	local density = box >= 20 and 4 or 2
	local rect = entry.rects[density]
	if not rect then
		return false
	end
	local image = New("ImageLabel", {
		Name = "Glyph",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(box, box),
		Image = Icon.AtlasId,
		ImageRectOffset = Vector2.new(rect.x, rect.y),
		ImageRectSize = Vector2.new(rect.w, rect.h),
		ImageTransparency = transparency or 0,
		ScaleType = Enum.ScaleType.Fit,
	}, root)
	bindTint(image, role)
	return true
end

local function drawRaster(root, name, role, box, transparency)
	local entry = ICONS[name]
	if not entry then
		return false
	end
	local content = rasterContent(name, entry, box)
	if not content then
		return false
	end
	local image = New("ImageLabel", {
		Name = "Glyph",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(box, box),
		Image = content,
		ImageTransparency = transparency or 0,
		ScaleType = Enum.ScaleType.Fit,
	}, root)
	bindTint(image, role)
	return true
end

local function validateAtlas()
	if Icon.AtlasId == "" then
		return
	end
	if not ContentProvider or not Instance then
		return
	end
	Icon._atlasValid = nil
	task.spawn(function()
		local probe = Instance.new("ImageLabel")
		probe.Image = Icon.AtlasId
		local ok = pcall(function()
			ContentProvider:PreloadAsync({ probe })
		end)
		probe:Destroy()
		if ok then
			Icon._atlasValid = true
			return
		end
		Icon._atlasValid = false
		warnOnce("atlas", "[AurumUI] the icon atlas did not load; using the built-in Lucide vector fallback")
		for _, record in ipairs(Icon._live) do
			if record.root.Parent ~= nil then
				record.render()
			end
		end
	end)
end

local function allowedBox(box)
	if box and box >= 22 then
		return 24
	elseif box and box >= 18 then
		return 20
	end
	return 16
end

local function createIcon(parent, name, role, box, transparency)
	box = allowedBox(box)
	role = role or "muted"
	local root = New("Frame", {
		Name = "Icon_" .. tostring(name),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(box, box),
		ClipsDescendants = false,
	}, parent)

	local result = { root = root, image = nil, placeholder = false }
	local record = {
		root = root,
		name = name,
		role = role,
		box = box,
		transparency = transparency or 0,
	}
	record.render = function()
		clearRoot(root)
		root.Size = UDim2.fromOffset(record.box, record.box)
		if not ICONS[record.name] then
			warnOnce("name:" .. tostring(record.name), string.format("[AurumUI] unknown Lucide icon %q; showing the red placeholder", tostring(record.name)))
			result.placeholder = true
			drawPlaceholder(root, record.name, record.box, record.transparency)
			result.image = nil
			return
		end
		result.placeholder = false
		local drawn = false
		if Icon.AtlasId ~= "" then
			local ok = pcall(drawAtlas, root, record.name, record.role, record.box, record.transparency)
			drawn = ok and true or false
		end
		if not drawn then
			local ok = pcall(drawRaster, root, record.name, record.role, record.box, record.transparency)
			drawn = ok and true or false
		end
		if not drawn then
			result.placeholder = true
			drawPlaceholder(root, record.name, record.box, record.transparency)
			result.image = nil
			return
		end
		result.image = root:FindFirstChild("Glyph")
	end
	record.render()
	table.insert(Icon._live, record)

	result.tint = function(nextRole, nextTransparency)
		if nextRole ~= nil then
			record.role = nextRole
		end
		if nextTransparency ~= nil then
			record.transparency = nextTransparency
		end
		record.render()
		if result.image and nextTransparency ~= nil then
			result.image.ImageTransparency = nextTransparency
		end
	end

	result.setSize = function(nextBox)
		record.box = allowedBox(nextBox)
		record.render()
	end

	return result
end

function Icon.setAtlas(id)
	Icon.AtlasId = type(id) == "string" and id or ""
	Icon._atlasValid = nil
	for _, record in ipairs(Icon._live) do
		if record.root.Parent ~= nil then
			record.render()
		end
	end
	if Icon.AtlasId ~= "" then
		validateAtlas()
	end
end

function Icon.has(name)
	return ICONS[name] ~= nil
end

setmetatable(Icon, {
	__call = function(_, ...)
		return createIcon(...)
	end,
})

-- Exposed for tests and for tools that need the geometry.
Icon._data = ICONS
Icon._flatten = flattenPath
Icon._rasterize = rasterize
`;

main().catch((error) => {
  console.error(`build-icons: ${error.message}`);
  process.exit(1);
});
