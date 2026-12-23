local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Framework = ReplicatedStorage:WaitForChild("Framework")
local FlingPath = require(Framework.Motion.FlingPath)
local MapCast = require(Framework.Util.MapCast)

local Fling = {}
Fling.__index = Fling

function Fling.new(character)
	local self = setmetatable({ character = character, current = nil }, Fling)
	character.Cleanup:Add(character.Status.Removed:Connect(function(name)
		if name == "Flung" then
			self:Stop()
		end
	end))
	character.Cleanup:Add(function()
		self:Stop()
	end)
	return self
end

function Fling:Play(options)
	self:Stop()

	local root = self.character.Root
	local params = MapCast.params(self.character.Model)
	local path = FlingPath.new(options, function(position, travel)
		return workspace:Raycast(position, travel, params)
	end)

	root.Anchored = true
	local run = { velocity = options.Velocity }
	run.step = RunService.PreSimulation:Connect(function()
		local elapsed = workspace:GetServerTimeNow() - options.StartedAt
		local position, velocity, isDone = path:SampleAt(elapsed)
		run.velocity = velocity
		root.CFrame = CFrame.new(position) * root.CFrame.Rotation
		if isDone then
			self.character.Status:Dismiss("Flung")
		end
	end)
	self.current = run
	self.character.Status:Add("Flung")
end

function Fling:Stop()
	local run = self.current
	if not run then
		return
	end
	self.current = nil
	run.step:Disconnect()
	local root = self.character.Root
	root.Anchored = false
	root.AssemblyLinearVelocity = run.velocity
end

return Fling
