return function(Framework)
	local AimRules = require(Framework.Rules.AimRules)
	local DashRules = require(Framework.Rules.DashRules)
	local FlingPath = require(Framework.Motion.FlingPath)
	local JumpFatigue = require(Framework.Rules.JumpFatigue)
	local MoveRules = require(Framework.Rules.MoveRules)
	local ShakeRules = require(Framework.Rules.ShakeRules)
	local StatusSet = require(Framework.Rules.StatusSet)

	local passed, failures = 0, {}

	local function check(name: string, actual: any, expected: any, tolerance: number?)
		local isMatch = actual == expected
		if tolerance and type(actual) == "number" then
			isMatch = math.abs(actual - expected) <= tolerance
		end
		if isMatch then
			passed += 1
		else
			table.insert(failures, `{name}: expected {expected}, got {actual}`)
		end
	end

	local function statusWith(...: string)
		local status = StatusSet.new(function()
			return 0
		end)
		for index = 1, select("#", ...) do
			status:Add((select(index, ...)))
		end
		return status
	end

	local function dashResult(direction: string, ...: string): string
		local isAllowed, reason = DashRules.canDash(direction, statusWith(...))
		return if isAllowed then "yes" else reason :: string
	end

	check("side dash starts at 185", DashRules.speedAt("Left", 0), 185, 1e-3)
	check("side dash at 0.1 s", DashRules.speedAt("Left", 0.1), 100.4, 0.1)
	check("side dash at 0.2 s", DashRules.speedAt("Left", 0.2), 50.8, 0.1)
	check("side dash at 0.3 s", DashRules.speedAt("Right", 0.3), 26.8, 0.1)
	check("side dash ends at 18.5", DashRules.speedAt("Right", 0.475), 18.5, 1e-3)
	local travelled = 0
	for tick = 0, 474 do
		travelled += DashRules.speedAt("Left", (tick + 0.5) / 1000) / 1000
	end
	check("side dash travels about 28.6 studs", travelled, 28.6, 0.1)
	check("front dash starts at 165", DashRules.speedAt("Forward", 0), 165, 1e-3)
	check("front dash at 0.2 s", DashRules.speedAt("Forward", 0.2), 124, 1e-3)
	check("back dash settles at 10", DashRules.speedAt("Back", 0.6), 10, 1e-3)

	check("free side dash", dashResult("Left"), "yes")
	check("side dash on cooldown", dashResult("Left", "SideDashCooldown"), "SideDashCooldown")
	check("side dash over an attack", dashResult("Left", "Attacking"), "yes")
	check("stun blocks side dash", dashResult("Left", "Stunned"), "Stunned")
	check("skill blocks dash", dashResult("Back", "Skill"), "Skill")
	check("ragdoll cancel ignores cooldown", dashResult("Left", "Ragdolled", "SideDashCooldown"), "yes")
	check("ragdoll cancel needs evasive", dashResult("Left", "Ragdolled", "EvasiveCooldown"), "Ragdolled")
	check("stunned ragdoll cannot cancel", dashResult("Left", "Ragdolled", "Stunned"), "Stunned")
	check("no forward ragdoll cancel", dashResult("Forward", "Ragdolled"), "Ragdolled")
	check("fling cancel works through stun", dashResult("Right", "Flung", "Stunned"), "yes")
	check("back fling cancel needs no stun", dashResult("Back", "Flung", "Stunned"), "Stunned")

	check("no input dashes forward", MoveRules.direction(Vector2.zero), "Forward")
	check("W+D dashes right", MoveRules.direction(Vector2.new(0.7071, 0.7071)), "Right")
	check("S+A dashes left", MoveRules.direction(Vector2.new(-0.7071, -0.7071)), "Left")
	check("S dashes back", MoveRules.direction(Vector2.new(0, -1)), "Back")
	local toRight = MoveRules.toCameraFrame(Vector3.new(1, 0, 0), Vector3.new(0, -0.5, -1))
	check("camera frame right", toRight.X, 1, 1e-4)
	check("camera frame forward", toRight.Y, 0, 1e-4)

	local walking = Vector2.new(1, 0)
	local running = Vector2.new(0, 1)
	check("strafe does not sprint", MoveRules.wantsSprint(walking, 14, statusWith()), false)
	check("forward sprints", MoveRules.wantsSprint(running, 14, statusWith()), true)
	check("rooted does not sprint", MoveRules.wantsSprint(running, 14, statusWith("Rooted")), false)
	check("walk speed", MoveRules.walkSpeed(false, 1, statusWith()), 14)
	check("run speed", MoveRules.walkSpeed(true, 1, statusWith()), 23.25)
	check("backpedal speed", MoveRules.walkSpeed(false, -1, statusWith()), 12.5)
	check("rooted speed", MoveRules.walkSpeed(true, 1, statusWith("Rooted")), 0)
	check("walk clip rate", MoveRules.clipSpeed("Walk", 13.5), 1, 1e-4)
	check("soft landing", MoveRules.landing(-30).Weight, 0.5)
	check("heavy landing", MoveRules.landing(-120).Clip, "LandHeavy")

	local fatigue = JumpFatigue.new()
	local locks = {}
	for jump = 1, 8 do
		local _, lockTime = fatigue:Jumped(jump * 0.5)
		locks[jump] = lockTime
	end
	check("seventh quick jump is free", locks[7], nil)
	check("eighth quick jump locks for 2 s", locks[8], 2)
	check("resting resets jump height", (fatigue:Jumped(10)), 7.2)

	local now = 0
	local status = StatusSet.new(function()
		return now
	end)
	local added, removed = 0, 0
	status.Added:Connect(function()
		added += 1
	end)
	status.Removed:Connect(function()
		removed += 1
	end)
	status:Add("Stunned", 1)
	now = 0.5
	status:Add("Stunned", 1)
	now = 1.2
	status:Step()
	check("overlapping stun extends", status:Has("Stunned"), true)
	now = 1.5
	status:Step()
	check("stun ends at the later time", status:Has("Stunned"), false)
	check("one start signal", added, 1)
	check("one end signal", removed, 1)
	status:Add("Skill", 1)
	status:SetRemote("Skill", true)
	now = 3
	status:Step()
	check("server status outlives local timer", status:Has("Skill"), true)
	status:SetRemote("Skill", nil)
	check("server clears status", status:Has("Skill"), false)

	local ahead = Vector3.new(0, 0, -10)
	local behind = Vector3.new(0, 0, 10)
	check("target ahead scores", AimRules.score(Vector3.new(0, 0, -1), ahead), 0.05, 1e-3)
	check("target behind is ignored", AimRules.score(Vector3.new(0, 0, -1), behind), nil)
	check("small gains do not switch", AimRules.pick({ a = 0.5, b = 0.45 }, "a"), "a")
	check("large gains switch", AimRules.pick({ a = 0.5, b = 0.3 }, "a"), "b")
	local look = Vector3.new(0, 0, -1)
	local target = Vector3.new(20, 0, -10)
	for _ = 1, 240 do
		look = AimRules.steer(look, target, 1 / 60)
	end
	check("lock-on settles in the rest zone", math.deg(look:Angle(target)) <= 7.01, true)
	check("lock-on look stays unit length", look.Magnitude, 1, 1e-3)

	local function floorCast(position: Vector3, travel: Vector3)
		if position.Y + travel.Y > 0 then
			return nil
		end
		local alpha = position.Y / -travel.Y
		return { Position = position + travel * alpha, Normal = Vector3.yAxis }
	end
	local function fling()
		return FlingPath.new({
			Position = Vector3.new(0, 5, 0),
			Velocity = Vector3.new(60, 40, 0),
			Gravity = 190,
			Duration = 5,
			FloorBounces = 1,
		}, floorCast)
	end
	local steady, choppy = fling(), fling()
	local lowest = math.huge
	for frame = 1, 120 do
		lowest = math.min(lowest, steady:SampleAt(frame / 60).Y)
	end
	for frame = 1, 13 do
		choppy:SampleAt(frame * 0.15)
	end
	local steadyEnd = steady:SampleAt(2)
	local choppyEnd = choppy:SampleAt(2)
	check("fling is the same at any frame rate", (steadyEnd - choppyEnd).Magnitude, 0, 1e-4)
	check("fling never sinks through the floor", lowest >= 0, true)
	check("fling ends after its bounces", (select(3, steady:SampleAt(5))), true)

	check("shake starts still", ShakeRules.envelope(0, 0.2), 0)
	check("shake ends still", ShakeRules.envelope(0.2, 0.2), 0)

	return passed, failures
end
