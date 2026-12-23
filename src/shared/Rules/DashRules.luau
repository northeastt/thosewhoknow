local Framework = script.Parent.Parent
local Config = require(Framework.Config.Dash)
local Curves = require(script.Parent.Curves)

local DashRules = {}

function DashRules.isSide(direction: string): boolean
	return direction == "Left" or direction == "Right"
end

function DashRules.isEvasive(direction: string, status): boolean
	if direction == "Forward" or status:Has("EvasiveCooldown") then
		return false
	end
	return status:Has("Ragdolled", "Flung")
end

function DashRules.canDash(direction: string, status): (boolean, string?)
	local isSide = DashRules.isSide(direction)
	local isEvasive = DashRules.isEvasive(direction, status)

	if isSide and isEvasive and status:Has("Flung") then
		return true
	end
	for _, blocker in { "Skill", "DashLock", "Stunned" } do
		if status:Has(blocker) then
			return false, blocker
		end
	end
	if isSide and status:Has("NoSideDash") then
		return false, "NoSideDash"
	end
	if isEvasive then
		return true
	end
	if status:Has("Ragdolled") then
		return false, "Ragdolled"
	end

	local cooldown = Config.Kinds[direction].CooldownName
	if status:Has(cooldown) then
		return false, cooldown
	end
	return true
end

function DashRules.speedAt(direction: string, elapsed: number): number
	local kind = Config.Kinds[direction]
	if kind.Curve == "Keyed" then
		return Curves.keyed(kind.Points, elapsed)
	elseif kind.Curve == "Falloff" then
		return math.max(kind.EndSpeed, kind.StartSpeed * kind.KeepPerFrame ^ (elapsed * 60))
	end
	local alpha = math.clamp(elapsed / kind.Duration, 0, 1)
	return math.lerp(kind.StartSpeed, kind.EndSpeed, Curves.cubicOut(alpha))
end

return DashRules
