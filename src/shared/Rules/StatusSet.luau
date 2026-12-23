local Signal = require(script.Parent.Parent.Util.Signal)

local StatusSet = {}
StatusSet.__index = StatusSet

function StatusSet.new(now: (() -> number)?)
	return setmetatable({
		now = now or os.clock,
		timed = {},
		remote = {},
		Added = Signal.new(),
		Removed = Signal.new(),
	}, StatusSet)
end

function StatusSet:Has(...: string): boolean
	for index = 1, select("#", ...) do
		local name = select(index, ...)
		if self.timed[name] or self.remote[name] ~= nil then
			return true
		end
	end
	return false
end

function StatusSet:Value(name: string): any
	local entry = self.timed[name]
	if entry and entry.value ~= nil then
		return entry.value
	end
	return self.remote[name]
end

function StatusSet:Add(name: string, duration: number?, value: any)
	local wasActive = self:Has(name)
	local endsAt = self.now() + (duration or math.huge)
	local entry = self.timed[name]
	if entry then
		entry.endsAt = math.max(entry.endsAt, endsAt)
		entry.value = value
	else
		self.timed[name] = { endsAt = endsAt, value = value }
	end
	if not wasActive then
		self.Added:Fire(name, value)
	end
end

function StatusSet:Remove(name: string)
	if not self.timed[name] then
		return
	end
	self.timed[name] = nil
	if not self:Has(name) then
		self.Removed:Fire(name)
	end
end

function StatusSet:Dismiss(name: string)
	local wasActive = self:Has(name)
	self.timed[name] = nil
	self.remote[name] = nil
	if wasActive then
		self.Removed:Fire(name)
	end
end

function StatusSet:SetRemote(name: string, value: any)
	if value == false then
		value = nil
	end
	local wasActive = self:Has(name)
	self.remote[name] = value
	local isActive = self:Has(name)
	if isActive and not wasActive then
		self.Added:Fire(name, value)
	elseif wasActive and not isActive then
		self.Removed:Fire(name)
	end
end

function StatusSet:Step()
	local now = self.now()
	local expired = {}
	for name, entry in self.timed do
		if entry.endsAt <= now then
			table.insert(expired, name)
		end
	end
	for _, name in expired do
		local entry = self.timed[name]
		if entry and entry.endsAt <= now then
			self:Remove(name)
		end
	end
end

return StatusSet
