local Actions = {}

local DASH_BLOCKERS = {
	DashLock = true,
	SideDashCooldown = true,
	FrontDashCooldown = true,
}
local SKILLS = { "Skill1", "Skill2", "Skill3", "Skill4" }

function Actions.new(character, input, outbox, dash, lockOn)
	local cleanup = character.Cleanup
	local isDashHeld = false

	local function onHold(name: string, pressed: (() -> ())?)
		cleanup:Add(input:OnPressed(name, function()
			if pressed then
				pressed()
			end
			outbox:Send(name, { Held = true })
		end))
		cleanup:Add(input:OnReleased(name, function()
			outbox:Send(name, { Held = false })
		end))
	end

	onHold("Attack", function()
		lockOn:FaceSoftTarget()
	end)
	onHold("Block")

	cleanup:Add(input:OnPressed("Dash", function()
		isDashHeld = true
		dash:Request()
	end))
	cleanup:Add(input:OnReleased("Dash", function()
		isDashHeld = false
	end))
	cleanup:Add(character.Status.Removed:Connect(function(name)
		if isDashHeld and DASH_BLOCKERS[name] then
			dash:Request()
		end
	end))

	cleanup:Add(input:OnPressed("Jump", function()
		if dash:Feint() then
			outbox:Send("Feint")
		end
	end))
	cleanup:Add(input:OnPressed("LockOn", function()
		lockOn:Toggle()
	end))
	cleanup:Add(input:OnPressed("Awaken", function()
		outbox:Send("Awaken")
	end))
	for slot, name in SKILLS do
		cleanup:Add(input:OnPressed(name, function()
			outbox:Send("Skill", { Slot = slot })
		end))
	end
end

return Actions
