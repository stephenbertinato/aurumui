-- tests/mock/layout.luau
-- Resolves absolute rectangles from a mock Roblox instance tree.
-- Pure module: it only reads properties and children from the instances it gets.
-- Rules modelled: UDim2 scale/offset, AnchorPoint, UIPadding, UIListLayout
-- (vertical/horizontal, padding, alignment, LayoutOrder), ScrollingFrame canvas
-- space and clipping. AutomaticSize/AutomaticCanvasSize are reported, not solved.

local Layout = {}
Layout.warnings = {}

local function num(value)
	return tonumber(value) or 0
end

local function udim(value, base)
	if type(value) ~= "table" then return 0 end
	return num(value.Scale) * base + num(value.Offset)
end

local function vec(value)
	if type(value) ~= "table" then return 0, 0 end
	return num(value.X), num(value.Y)
end

Layout.udim = udim

local function clampSize(value)
	if value < 0 then return 0 end
	return value
end

local function childOfClass(inst, className)
	for _, child in ipairs(inst:GetChildren()) do
		if child.ClassName == className then return child end
	end
	return nil
end

local function guiChildren(inst)
	local list = {}
	for index, child in ipairs(inst:GetChildren()) do
		if child:IsA("GuiObject") then
			table.insert(list, { inst = child, order = index })
		end
	end
	local listLayout = childOfClass(inst, "UIListLayout")
	local sortOrder = "LayoutOrder"
	if listLayout and listLayout.SortOrder then
		sortOrder = tostring(listLayout.SortOrder.Name or listLayout.SortOrder)
	end
	table.sort(list, function(a, b)
		if sortOrder == "Name" then
			local an = tostring(a.inst.Name or "")
			local bn = tostring(b.inst.Name or "")
			if an ~= bn then return an < bn end
			return a.order < b.order
		end
		local ao = num(a.inst.LayoutOrder)
		local bo = num(b.inst.LayoutOrder)
		if ao ~= bo then return ao < bo end
		return a.order < b.order
	end)
	local out = {}
	for _, item in ipairs(list) do table.insert(out, item.inst) end
	return out
end

function Layout.contentBox(inst, rect)
	local pad = childOfClass(inst, "UIPadding")
	if not pad then
		return { x = rect.x, y = rect.y, w = rect.w, h = rect.h }
	end
	local left = udim(pad.PaddingLeft, rect.w)
	local right = udim(pad.PaddingRight, rect.w)
	local top = udim(pad.PaddingTop, rect.h)
	local bottom = udim(pad.PaddingBottom, rect.h)
	return {
		x = rect.x + left,
		y = rect.y + top,
		w = clampSize(rect.w - left - right),
		h = clampSize(rect.h - top - bottom),
	}
end

local function absoluteSize(inst, parentRect)
	local w = num(inst.Size.X.Scale) * parentRect.w + num(inst.Size.X.Offset)
	local h = num(inst.Size.Y.Scale) * parentRect.h + num(inst.Size.Y.Offset)
	return clampSize(w), clampSize(h)
end

local function newEntry(inst, rect, parentEntry, entries)
	local parentPath = parentEntry and parentEntry.path or ""
	local name = tostring(inst.Name or inst.ClassName)
	local entry = {
		inst = inst,
		cls = inst.ClassName,
		x = rect.x,
		y = rect.y,
		w = rect.w,
		h = rect.h,
		parent = parentEntry,
		children = {},
		path = parentPath .. "/" .. name,
		clipped = false,
	}
	table.insert(entries, entry)
	if parentEntry then
		table.insert(parentEntry.children, entry)
	end
	return entry
end

local resolveNode

local function markClipped(entry, clip)
	if not clip then return end
	entry.clipped = not Layout.contains(clip, entry, 0.5)
end

-- Positions the children of one container and recurses into them.
local function placeChildren(inst, rect, entry, entries)
	local kids = guiChildren(inst)
	local list = childOfClass(inst, "UIListLayout")
	local origin = rect
	local clip = nil

	if inst.ClassName == "ScrollingFrame" then
		local canvasW = math.max(rect.w, udim(inst.CanvasSize.X, rect.w))
		local canvasH = math.max(rect.h, udim(inst.CanvasSize.Y, rect.h))
		local automatic = inst.AutomaticCanvasSize
		local autoName = automatic and tostring(automatic.Name or automatic) or "None"
		if autoName == "Y" or autoName == "XY" or autoName == "Both" then canvasH = math.max(canvasH, 200000) end
		if autoName == "X" or autoName == "XY" or autoName == "Both" then canvasW = math.max(canvasW, 200000) end
		local cx, cy = vec(inst.CanvasPosition)
		-- Canvas space starts at the frame origin; padding is applied once by the
		-- layout below (children of a padded scrolling frame still get it).
		origin = { x = rect.x - cx, y = rect.y - cy, w = canvasW, h = canvasH }
		entry.canvas = origin
		clip = rect
		if automatic and automatic.Name ~= nil and tostring(automatic.Name) ~= "None" then
			table.insert(Layout.warnings, "AutomaticCanvasSize on " .. entry.path .. " is not measured")
		end
	end

	if not list then
		for _, kid in ipairs(kids) do
			local w, h = absoluteSize(kid, rect)
			local ax, ay = vec(kid.AnchorPoint)
			local x = origin.x + num(kid.Position.X.Scale) * origin.w + num(kid.Position.X.Offset) - ax * w
			local y = origin.y + num(kid.Position.Y.Scale) * origin.h + num(kid.Position.Y.Offset) - ay * h
			local childEntry = resolveNode(kid, { x = x, y = y, w = w, h = h }, entry, entries)
			markClipped(childEntry, clip)
		end
		return
	end

	local vertical = true
	if list.FillDirection and tostring(list.FillDirection.Name or list.FillDirection) == "Horizontal" then
		vertical = false
	end
	local content = Layout.contentBox(inst, origin)
	local pad = udim(list.Padding, vertical and content.h or content.w)
	local sizes = {}
	local total = 0
	for index, kid in ipairs(kids) do
		local w, h = absoluteSize(kid, rect)
		sizes[index] = { w = w, h = h }
		total = total + (vertical and h or w)
	end
	total = total + pad * math.max(0, #kids - 1)

	local mainSize = vertical and content.h or content.w
	local mainAlign = vertical and list.VerticalAlignment or list.HorizontalAlignment
	local alignName = mainAlign and tostring(mainAlign.Name or mainAlign) or "Top"
	local mainOffset = 0
	if alignName == "Center" then
		mainOffset = (mainSize - total) / 2
	elseif alignName == "Bottom" or alignName == "Right" then
		mainOffset = mainSize - total
	end

	local crossAlign = vertical
		and (list.HorizontalAlignment and tostring(list.HorizontalAlignment.Name or list.HorizontalAlignment) or "Left")
		or (list.VerticalAlignment and tostring(list.VerticalAlignment.Name or list.VerticalAlignment) or "Top")

	local cursor = (vertical and content.y or content.x) + mainOffset
	for index, kid in ipairs(kids) do
		local size = sizes[index]
		local x, y
		if vertical then
			local cross = 0
			if crossAlign == "Center" then
				cross = (content.w - size.w) / 2
			elseif crossAlign == "Right" then
				cross = content.w - size.w
			end
			x = content.x + cross
			y = cursor
			cursor = cursor + size.h + pad
		else
			local cross = 0
			if crossAlign == "Center" then
				cross = (content.h - size.h) / 2
			elseif crossAlign == "Bottom" then
				cross = content.h - size.h
			end
			x = cursor
			y = content.y + cross
			cursor = cursor + size.w + pad
		end
		local ax, ay = vec(kid.AnchorPoint)
		local childEntry = resolveNode(kid, { x = x - ax * size.w, y = y - ay * size.h, w = size.w, h = size.h }, entry, entries)
		markClipped(childEntry, clip)
	end
end

function resolveNode(inst, rect, parentEntry, entries)
	local entry = newEntry(inst, rect, parentEntry, entries)
	placeChildren(inst, rect, entry, entries)
	local automatic = inst.AutomaticSize
	if automatic and automatic.Name ~= nil and tostring(automatic.Name) ~= "None" then
		table.insert(Layout.warnings, "AutomaticSize (" .. tostring(automatic.Name) .. ") on " .. entry.path .. " is not measured")
	end
	return entry
end

-- Resolves every gui object under a ScreenGui. `viewport` is a Vector2.
function Layout.rects(screenGui, viewport)
	local entries = {}
	if not screenGui then return entries end
	local vw = viewport and (viewport.X or viewport[1]) or 1280
	local vh = viewport and (viewport.Y or viewport[2]) or 720
	for _, child in ipairs(screenGui:GetChildren()) do
		if child:IsA("GuiObject") then
			local w = num(child.Size.X.Scale) * vw + num(child.Size.X.Offset)
			local h = num(child.Size.Y.Scale) * vh + num(child.Size.Y.Offset)
			local ax, ay = vec(child.AnchorPoint)
			local x = num(child.Position.X.Scale) * vw + num(child.Position.X.Offset) - ax * w
			local y = num(child.Position.Y.Scale) * vh + num(child.Position.Y.Offset) - ay * h
			resolveNode(child, { x = x, y = y, w = w, h = h }, nil, entries)
		end
	end

	-- Visibility is inherited; entries are created parent-first.
	for _, entry in ipairs(entries) do
		local selfVisible = entry.inst.Visible ~= false
		if entry.parent then
			entry.visible = entry.parent.visible and selfVisible
		else
			entry.visible = selfVisible and screenGui.Enabled ~= false
		end
	end

	return entries
end

function Layout.roots(entries)
	local out = {}
	for _, entry in ipairs(entries) do
		if entry.parent == nil then table.insert(out, entry) end
	end
	return out
end

function Layout.overlaps(a, b, tolerance)
	tolerance = tolerance or 0.5
	local ix = math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x)
	local iy = math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
	return ix > tolerance and iy > tolerance
end

-- Vertical gap between two rects; negative when they overlap.
function Layout.verticalGap(a, b)
	if a.y + a.h <= b.y then return b.y - (a.y + a.h) end
	if b.y + b.h <= a.y then return a.y - (b.y + b.h) end
	return -1
end

function Layout.contains(outer, inner, tolerance)
	tolerance = tolerance or 0.5
	return inner.x >= outer.x - tolerance
		and inner.y >= outer.y - tolerance
		and inner.x + inner.w <= outer.x + outer.w + tolerance
		and inner.y + inner.h <= outer.y + outer.h + tolerance
end

function Layout.byText(entries, text)
	for _, entry in ipairs(entries) do
		if entry.inst.ClassName == "TextLabel" and entry.inst.Text == text then
			return entry
		end
	end
	return nil
end

function Layout.find(entries, predicate)
	for _, entry in ipairs(entries) do
		if predicate(entry) then return entry end
	end
	return nil
end

function Layout.rectString(entry)
	return string.format(
		"%s [%s] (%.1f, %.1f) %.1fx%.1f",
		entry.path, entry.cls, entry.x, entry.y, entry.w, entry.h
	)
end

function Layout.hasListLayout(inst)
	return childOfClass(inst, "UIListLayout") ~= nil
end

function Layout.listLayout(inst)
	return childOfClass(inst, "UIListLayout")
end

return Layout
