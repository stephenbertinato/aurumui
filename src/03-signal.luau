-- Minimal signal. Components keep their own connections so Destroy can cut
-- every callback without touching the instance tree.

local Signal = {}
Signal.__index = Signal

function Signal.new(name)
	return setmetatable({ name = name, handlers = {} }, Signal)
end

function Signal:Connect(handler)
	if type(handler) ~= "function" then
		return { Disconnect = function() end }
	end
	local entry = { handler = handler, connected = true }
	table.insert(self.handlers, entry)
	return {
		Disconnect = function()
			if not entry.connected then
				return
			end
			entry.connected = false
			for index, candidate in ipairs(self.handlers) do
				if candidate == entry then
					table.remove(self.handlers, index)
					return
				end
			end
		end,
	}
end

function Signal:Once(handler)
	local connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		handler(...)
	end)
	return connection
end

function Signal:Fire(...)
	local snapshot = {}
	for index, entry in ipairs(self.handlers) do
		snapshot[index] = entry
	end
	for _, entry in ipairs(snapshot) do
		if entry.connected then
			local ok, err = pcall(entry.handler, ...)
			if not ok then
				warn("[AurumUI] " .. self.name .. " handler failed: " .. tostring(err))
			end
		end
	end
end

function Signal:DisconnectAll()
	for _, entry in ipairs(self.handlers) do
		entry.connected = false
	end
	self.handlers = {}
end

-- Connections helper -------------------------------------------------------
local Connections = {}
Connections.__index = Connections

function Connections.new()
	return setmetatable({ items = {} }, Connections)
end

function Connections:add(connection)
	if connection then
		table.insert(self.items, connection)
	end
	return connection
end

function Connections:track(signal, handler)
	if signal and type(signal.Connect) == "function" then
		return self:add(signal:Connect(handler))
	end
	return nil
end

function Connections:clear()
	for _, connection in ipairs(self.items) do
		if connection and type(connection.Disconnect) == "function" then
			pcall(connection.Disconnect, connection)
		end
	end
	self.items = {}
end
