local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Framework = ReplicatedStorage:WaitForChild("Framework")
local Signal = require(Framework.Util.Signal)

local Outbox = {}
Outbox.__index = Outbox

function Outbox.new()
	return setmetatable({ lastId = 0, Sent = Signal.new() }, Outbox)
end

function Outbox:Send(name: string, payload): number
	self.lastId += 1
	self.Sent:Fire({
		Id = self.lastId,
		Name = name,
		At = workspace:GetServerTimeNow(),
		Payload = payload,
	})
	return self.lastId
end

return Outbox
