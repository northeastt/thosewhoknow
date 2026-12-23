local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Framework = ReplicatedStorage:WaitForChild("Framework")
local Mover = require(Framework.Motion.Mover)
local Ragdoll = require(Framework.Motion.Ragdoll)

local Actions = require(script.Parent.Actions)
local Character = require(script.Parent.Character)
local Dash = require(script.Parent.Dash)
local Fling = require(script.Parent.Fling)
local Footsteps = require(script.Parent.Footsteps)
local Locomotion = require(script.Parent.Locomotion)
local LockOn = require(script.Parent.LockOn)
local Parkour = require(script.Parent.Parkour)
local Shake = require(script.Parent.Shake)

local Session = {}
Session.__index = Session

local function followRagdoll(character)
	local function apply(isLimp: boolean)
		Ragdoll.SetJoints(character.Model, isLimp)
		Ragdoll.SetBody(character.Humanoid, isLimp)
	end
	character.Cleanup:Add(character.Status.Added:Connect(function(name)
		if name == "Ragdolled" then
			apply(true)
		end
	end))
	character.Cleanup:Add(character.Status.Removed:Connect(function(name)
		if name == "Ragdolled" then
			apply(false)
		end
	end))
	if character.Status:Has("Ragdolled") then
		apply(true)
	end
end

function Session.new(model: Model, input, outbox)
	local character = Character.new(model)
	local locomotion = Locomotion.new(character)
	local dash = Dash.new(character, locomotion, outbox)
	local lockOn = LockOn.new(character)

	followRagdoll(character)
	Footsteps.new(character, locomotion)
	Parkour.new(character, locomotion, function()
		return input:IsHeld("Jump")
	end)
	Actions.new(character, input, outbox, dash, lockOn)

	return setmetatable({
		Character = character,
		Locomotion = locomotion,
		Dash = dash,
		LockOn = lockOn,
		Fling = Fling.new(character),
		Shake = Shake.new(character),
	}, Session)
end

function Session:Destroy()
	Mover.Stop(self.Character.Root, "Stopped")
	self.Character:Destroy()
end

return Session
