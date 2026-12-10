-- Tooltip host.
--
-- One ScreenGui, one frame, created on first use. Hovering any component can
-- show it; the component owns the connection and hides it on leave.

local Tooltip = {
	gui = nil,
	root = nil,
	label = nil,
	visible = false,
	generation = 0,
}

local function ensure()
	if Tooltip.gui then
		return
	end
	local playerGui = Util.service("Players").LocalPlayer:WaitForChild("PlayerGui")
	Tooltip.gui = New("ScreenGui", {
		Name = "AurumUI_Tooltip",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 300,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)
	Tooltip.root = New("Frame", {
		Name = "Tooltip",
		BackgroundColor3 = Theme.Color.bg3,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, Theme.Size.tooltip),
		Visible = false,
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, Tooltip.gui)
	Corner(Tooltip.root, Theme.Radius.control)
	Stroke(Tooltip.root, Theme.Color.line, Theme.Size.hairline, 0.2)
	Tooltip.label = Label(Tooltip.root, {
		Name = "Text",
		BackgroundTransparency = 1,
		Font = Theme.Font.muted,
		TextSize = Theme.Type.muted,
		TextColor3 = Theme.Color.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(Theme.Space.sm, 0),
		Size = UDim2.new(1, -Theme.Space.lg, 1, 0),
	})
end

function Tooltip.show(text, anchor)
	if type(text) ~= "string" or text == "" then
		return
	end
	local ok = pcall(ensure)
	if not ok or not Tooltip.root then
		return
	end
	Tooltip.generation = Tooltip.generation + 1
	local generation = Tooltip.generation

	local measured = Util.measure(text, Theme.Type.muted, Theme.Font.muted)
	local width = math.ceil(measured.X) + Theme.Space.lg
	width = Util.clamp(width, Theme.Size.tooltip * 2, Theme.Size.tooltipMax)
	Tooltip.label.Text = text
	Tooltip.root.Size = UDim2.fromOffset(width, Theme.Size.tooltip)

	local position = Vector2.new(0, 0)
	local okMouse, mouse = pcall(function()
		return Util.service("UserInputService"):GetMouseLocation()
	end)
	if okMouse and mouse then
		position = mouse
	end
	local viewport = Util.viewport()
	local x = Util.clamp(position.X + Theme.Space.md, 0, viewport.X - width - Theme.Space.sm)
	local y = Util.clamp(position.Y + Theme.Space.md + Theme.Space.xs, 0, viewport.Y - Theme.Size.tooltip - Theme.Space.sm)
	Tooltip.root.Position = UDim2.fromOffset(x, y)
	Tooltip.root.Visible = true
	Tooltip.visible = true
	Anim.cancel("tooltip:alpha")
	Anim.cancel("tooltip:slide")
	Anim.to("tooltip:alpha", Tooltip.root, "BackgroundTransparency", 0, Theme.Motion.tooltip, "out")
	Tooltip.root.Position = UDim2.fromOffset(x, y + Theme.Space.xs)
	Anim.to("tooltip:slide", Tooltip.root, "Position", UDim2.fromOffset(x, y), Theme.Motion.tooltip, "out")
	Tooltip.label.TextTransparency = 0

	-- If a newer tooltip replaced this one, do nothing.
	if generation ~= Tooltip.generation then
		return
	end
end

function Tooltip.hide()
	Tooltip.generation = Tooltip.generation + 1
	if not Tooltip.root or not Tooltip.visible then
		return
	end
	Tooltip.visible = false
	Anim.cancel("tooltip:alpha")
	Anim.cancel("tooltip:slide")
	Anim.to("tooltip:alpha", Tooltip.root, "BackgroundTransparency", 1, Theme.Motion.tooltip, "in", function()
		if not Tooltip.visible and Tooltip.root then
			Tooltip.root.Visible = false
		end
	end)
	Tooltip.label.TextTransparency = 1
end

function Tooltip.destroy()
	Anim.cancelPrefix("tooltip:")
	if Tooltip.gui then
		Tooltip.gui:Destroy()
		Tooltip.gui = nil
		Tooltip.root = nil
		Tooltip.label = nil
		Tooltip.visible = false
	end
end
