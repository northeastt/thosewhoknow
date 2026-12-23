local Connection = {}
Connection.__index = Connection

function Connection:Disconnect()
	if not self.Connected then
		return
	end
	self.Connected = false
	local connections = self.signal.connections
	local index = table.find(connections, self)
	if index then
		table.remove(connections, index)
	end
end

local Signal = {}
Signal.__index = Signal

function Signal.new()
	return setmetatable({ connections = {} }, Signal)
end

function Signal:Connect(handler)
	local connection = setmetatable({
		Connected = true,
		signal = self,
		handler = handler,
	}, Connection)
	table.insert(self.connections, connection)
	return connection
end

function Signal:Fire(...)
	for _, connection in table.clone(self.connections) do
		if connection.Connected then
			task.spawn(connection.handler, ...)
		end
	end
end

return Signal
