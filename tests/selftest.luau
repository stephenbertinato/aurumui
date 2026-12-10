-- tests/selftest.luau
-- Proves the mock instance model and the layout resolver agree with exact
-- numbers. Run: .tools/luau.exe tests/selftest.luau

local Mock = require("./mock/roblox")
local Layout = require("./mock/layout")

local pass, fail = 0, 0
local function check(name, actual, expected, tolerance)
	tolerance = tolerance or 0.001
	local ok = math.abs(actual - expected) <= tolerance
	if ok then
		pass = pass + 1
	else
		fail = fail + 1
		print(string.format("FAIL %s: got %.3f expected %.3f", name, actual, expected))
	end
end

local V2 = Mock.Vector2
local UDim2 = Mock.UDim2
local UDim = Mock.UDim
local Instance = Mock.Instance

local screen = Instance.new("ScreenGui")

-- Root frame: offset position, fixed size.
local root = Instance.new("Frame", screen)
root.Name = "Panel"
root.Position = UDim2.new(0, 100, 0, 60)
root.Size = UDim2.new(0, 400, 0, 300)
root.BackgroundTransparency = 1

local pad = Instance.new("UIPadding", root)
pad.PaddingLeft = UDim.new(0, 16)
pad.PaddingRight = UDim.new(0, 16)
pad.PaddingTop = UDim.new(0, 12)
pad.PaddingBottom = UDim.new(0, 12)

local list = Instance.new("UIListLayout", root)
list.Padding = UDim.new(0, 8)
list.FillDirection = Mock.Enum.FillDirection.Vertical
list.HorizontalAlignment = Mock.Enum.HorizontalAlignment.Left
list.VerticalAlignment = Mock.Enum.VerticalAlignment.Top

local function row(name, order, height, widthMode)
	local frame = Instance.new("Frame", root)
	frame.Name = name
	frame.LayoutOrder = order
	frame.Size = widthMode == "scale" and UDim2.new(1, 0, 0, height) or UDim2.new(0, 368, 0, height)
	return frame
end

row("A", 1, 40)
row("B", 2, 40)
row("C", 3, 60, "scale")

-- Absolutely positioned child with a bottom-right anchor, outside the list.
local card = Instance.new("Frame", screen)
card.Name = "Card"
card.Position = UDim2.new(0, 800, 0, 500)
card.Size = UDim2.new(0, 100, 0, 100)
card.BackgroundTransparency = 1
local pinned = Instance.new("Frame", card)
pinned.Name = "Pinned"
pinned.AnchorPoint = V2.new(1, 1)
pinned.Position = UDim2.new(1, -16, 1, -12)
pinned.Size = UDim2.new(0, 20, 0, 20)

local entries = Layout.rects(screen, V2.new(1280, 720))
local function find(name)
	return Layout.find(entries, function(entry) return entry.inst.Name == name end)
end

local panel = find("Panel")
check("panel.x", panel.x, 100)
check("panel.y", panel.y, 60)
check("panel.w", panel.w, 400)
check("panel.h", panel.h, 300)

local a, b, c = find("A"), find("B"), find("C")
check("A.x padded", a.x, 116)
check("A.y padded", a.y, 72)
check("A.h", a.h, 40)
check("B.y stacked", b.y, 120)
check("C.y stacked", c.y, 168)
check("C.h", c.h, 60)
-- UIPadding must not change the base that scale sizes resolve against.
check("C.w scale uses parent", c.w, 400, 0.001)

local pinnedEntry = find("Pinned")
check("pinned.x", pinnedEntry.x, 800 + 100 - 16 - 20)
check("pinned.y", pinnedEntry.y, 500 + 100 - 12 - 20)

-- ScrollingFrame: canvas space, canvas size larger than the frame.
local scroll = Instance.new("ScrollingFrame", screen)
scroll.Name = "Scroll"
scroll.Position = UDim2.new(0, 0, 0, 400)
scroll.Size = UDim2.new(0, 300, 0, 100)
scroll.CanvasSize = UDim2.new(0, 300, 0, 500)
local first = Instance.new("Frame", scroll)
first.Name = "First"
first.Position = UDim2.new(0, 0, 0, 0)
first.Size = UDim2.new(0, 300, 0, 40)

local scrollEntries = Layout.rects(screen, V2.new(1280, 720))
local firstEntry = Layout.find(scrollEntries, function(entry) return entry.inst.Name == "First" end)
check("scroll child x", firstEntry.x, 0)
check("scroll child y", firstEntry.y, 400)

-- Auto layout sanity: no list child overlaps another.
local overlapped = Layout.overlaps(a, b)
check("A/B do not overlap", overlapped and 1 or 0, 0)

print(string.format("SELFTEST: %d passed, %d failed", pass, fail))
if fail > 0 then
	error("selftest failed", 0)
end
