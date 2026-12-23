local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Framework = ReplicatedStorage:WaitForChild("Framework")
local Config = require(Framework.Config.Dash)
local DashRules = require(Framework.Rules.DashRules)
local MapCast = require(Framework.Util.MapCast)
local MoveRules = require(Framework.Rules.MoveRules)
local Mover = require(Framework.Motion.Mover)
local Signal = require(Framework.Util.Signal)
local Facing = require(script.Parent.Facing)

local Dash = {}
Dash.__index = Dash

local GROUP = "Dash"

function Dash.new(character, locomotion, outbox)
	local self = setmetatable({
		Started = Signal.new(),
		Ended = Signal.new(),
		character = character,
		locomotion = locomotion,
		outbox = outbox,
		current = nil,
	}, Dash)

	character.Cleanup:Add(character.Status.Added:Connect(function(name)
		if name == "Attacking" then
			self:BlendClip(Config.Blend.AttackOverDash)
		end
	end))
	return self
end

function Dash:Direction(): string
	local isGamepad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	return MoveRules.direction(self.locomotion.Input, if isGamepad then Config.GamepadSideBias else 1)
end

function Dash:Heading(direction: string): Vector3
	local camera = workspace.CurrentCamera.CFrame
	if direction == "Forward" then
		local moveDirection = self.character.Humanoid.MoveDirection
		return if moveDirection.Magnitude > 0 then moveDirection.Unit else self.character:FlatLook()
	end

	local right = Vector3.new(camera.RightVector.X, 0, camera.RightVector.Z).Unit
	if direction == "Back" then
		return right:Cross(Vector3.yAxis)
	end
	return if direction == "Right" then right else -right
end

function Dash:Request(): (boolean, string?)
	local status = self.character.Status
	local direction = self:Direction()
	local isAllowed, reason = DashRules.canDash(direction, status)
	if not isAllowed then
		return false, reason
	end

	local isEvasive = DashRules.isEvasive(direction, status)
	if isEvasive then
		for _, name in { "Flung", "Ragdolled", "NoTurn" } do
			status:Dismiss(name)
		end
	end
	self:Run(direction, isEvasive)
	return true
end

function Dash:Run(direction: string, isEvasive: boolean)
	local character = self.character
	local status = character.Status
	local kind = Config.Kinds[direction]
	local isOverAttack = status:Has("Attacking")

	status:Add(kind.CooldownName, kind.Cooldown)
	status:Add("DashLock", kind.Duration)
	status:Add("NoLean", kind.Duration)
	status:Add("Dashing", Config.DashingTime)
	status:Add("NoParkour", Config.NoParkourTime)
	status:Add("QuietJump", Config.QuietJumpTime)
	if kind.FacesCamera then
		Facing.HoldFor(Config.FaceCameraTime)
	end

	local run = {
		direction = direction,
		duration = kind.Duration,
		startedAt = os.clock(),
	}
	run.mover = Mover.Start(character.Root, {
		Velocity = self:Heading(direction) * DashRules.speedAt(direction, 0),
		Force = Vector3.new(Config.HorizontalForce, self:VerticalForce(), Config.HorizontalForce),
		OnStop = function(reason)
			self:Finish(run, reason)
		end,
	})
	run.track = self:PlayClip(direction, isOverAttack)
	run.step = RunService.PreSimulation:Connect(function()
		self:Step(run)
	end)
	self.current = run

	if isOverAttack then
		self:BlendClip(Config.Blend.DashOverAttack)
	end
	task.delay(Config.Blend.SkillCheckDelay, function()
		if self.current == run and status:Has("Skill") then
			self:BlendClip(Config.Blend.SkillOverDash)
		end
	end)

	self.outbox:Send("Dash", { Direction = direction, Evasive = isEvasive })
	self.Started:Fire(direction, isEvasive)
end

function Dash:Step(run)
	local elapsed = os.clock() - run.startedAt
	if elapsed >= run.duration then
		run.mover:Stop("Finished")
		return
	end
	run.mover:SetVelocity(self:Heading(run.direction) * DashRules.speedAt(run.direction, elapsed))
end

function Dash:Finish(run, reason: string)
	if run.step then
		run.step:Disconnect()
	end
	if self.current == run then
		self.current = nil
	end
	if run.track and (reason ~= "Finished" or run.track.Looped) then
		run.track:Stop(Config.Blend.Fade)
	end
	self.Ended:Fire(run.direction, reason)
end

function Dash:Feint(): boolean
	local run = self.current
	if not run or run.direction ~= "Forward" then
		return false
	end
	run.mover:Stop("Feinted")
	local root = self.character.Root
	root.AssemblyLinearVelocity *= Vector3.yAxis
	return true
end

function Dash:PlayClip(direction: string, isOverAttack: boolean): AnimationTrack?
	local clips = self.character.Clips
	local options = { Fade = Config.Blend.Fade }
	local attackClip = isOverAttack and clips:Play(GROUP, "Attack" .. direction, options)
	return attackClip or clips:Play(GROUP, direction, options)
end

function Dash:BlendClip(weight: number)
	local track = self.current and self.current.track
	if not track or not DashRules.isSide(self.current.direction) then
		return
	end
	track:AdjustWeight(weight, Config.Blend.Fade)
	task.delay(Config.Blend.StopAfter, function()
		track:Stop(Config.Blend.Fade)
	end)
end

function Dash:VerticalForce(): number
	local force = Config.VerticalForce
	if self.character.Status:Has("AirHold") then
		return force.AirHold
	end
	local down = -Vector3.yAxis * Config.LedgeProbe
	local ground = workspace:Raycast(self.character.Root.Position, down, MapCast.params(self.character.Model))
	return if ground then force.Ground else force.Ledge
end

return Dash
