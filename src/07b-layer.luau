-- Floating layers.
--
-- One ScreenGui per layer, created on first use. Only one popover can be open
-- at a time, and closing it always tears down the objects it created.

local Layer = {
	screens = {},
	current = nil,
	sequence = 0,
}

local ORDERS = {
	popover = 250,
	notifications = 260,
	modal = 270,
}

function Layer.screen(kind)
	local name = "AurumUI_" .. kind
	local existing = Layer.screens[kind]
	if existing then
		return existing
	end
	local playerGui = Util.service("Players").LocalPlayer:WaitForChild("PlayerGui")
	local gui = New("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = ORDERS[kind] or 250,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)
	Layer.screens[kind] = gui
	return gui
end

function Layer.closeCurrent()
	local handle = Layer.current
	Layer.current = nil
	if handle and type(handle.close) == "function" then
		pcall(handle.close)
	end
end

-- Registers an open popover. Any previous popover closes first.
function Layer.open(handle)
	Layer.closeCurrent()
	Layer.current = handle
	return handle
end

function Layer.isOpen()
	return Layer.current ~= nil
end

function Layer.clear()
	Layer.closeCurrent()
	for _, gui in pairs(Layer.screens) do
		if gui then
			gui:Destroy()
		end
	end
	Layer.screens = {}
end

function Layer.nextId()
	Layer.sequence = Layer.sequence + 1
	return Layer.sequence
end

-- Closes a popover when the pointer goes down outside it and outside its
-- anchor. No full-screen frame, so the window stays the largest root and the
-- rest of the interface keeps its input.
function Layer.watchOutside(panel, anchor, onOutside)
	return Util.service("UserInputService").InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local mouse = Util.service("UserInputService"):GetMouseLocation()
		local function inside(frame)
			if not frame then
				return false
			end
			local position = frame.AbsolutePosition
			local size = frame.AbsoluteSize
			return mouse.X >= position.X and mouse.X <= position.X + size.X
				and mouse.Y >= position.Y and mouse.Y <= position.Y + size.Y
		end
		if inside(panel) or inside(anchor) then
			return
		end
		onOutside()
	end)
end
