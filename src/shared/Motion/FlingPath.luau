local Curves = require(script.Parent.Parent.Rules.Curves)

local FlingPath = {}
FlingPath.__index = FlingPath

local STEP = 1 / 30
local FLAT_GRAVITY = 0.45
local FLOOR_ANGLE = 0.6
local SURFACE_GAP = 0.05

function FlingPath.new(options, cast: (Vector3, Vector3) -> any)
	return setmetatable({
		position = options.Position,
		previous = options.Position,
		velocity = options.Velocity,
		gravity = options.Gravity,
		duration = options.Duration,
		bounceScale = options.BounceScale or 0.5,
		floorBounces = options.FloorBounces or 0,
		wallBounces = options.WallBounces or 0,
		time = 0,
		done = false,
		cast = cast,
	}, FlingPath)
end

function FlingPath:Bounce(normal: Vector3)
	local isFloor = math.acos(math.clamp(normal.Y, -1, 1)) < FLOOR_ANGLE
	local counter = if isFloor then "floorBounces" else "wallBounces"
	self[counter] -= 1
	if self[counter] < 0 then
		self.velocity = Vector3.zero
		self.done = true
		return
	end
	local reflected = self.velocity - 2 * self.velocity:Dot(normal) * normal
	self.velocity = reflected * self.bounceScale
end

function FlingPath:Step()
	self.previous = self.position

	local speed = self.velocity.Magnitude
	local steepness = if speed > 0 then math.abs(self.velocity.Y) / speed else 1
	local gravityScale = math.lerp(FLAT_GRAVITY, 1, Curves.smootherstep(steepness))
	self.velocity -= Vector3.yAxis * self.gravity * gravityScale * STEP

	local travel = self.velocity * STEP
	local hit = self.cast(self.position, travel)
	if hit then
		self.position = hit.Position + hit.Normal * SURFACE_GAP
		self:Bounce(hit.Normal)
	else
		self.position += travel
	end

	self.time += STEP
	if self.time >= self.duration then
		self.done = true
	end
end

function FlingPath:SampleAt(elapsed: number): (Vector3, Vector3, boolean)
	while not self.done and self.time < elapsed do
		self:Step()
	end
	local alpha = math.clamp(1 - (self.time - elapsed) / STEP, 0, 1)
	return self.previous:Lerp(self.position, alpha), self.velocity, self.done and elapsed >= self.time
end

return FlingPath
