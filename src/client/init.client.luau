local Players = game:GetService("Players")

local Input = require(script.Input)
local Outbox = require(script.Outbox)
local Session = require(script.Session)

local player = Players.LocalPlayer
local input = Input.new(player)
local outbox = Outbox.new()
local session = nil

local function endSession()
	if session then
		session:Destroy()
		session = nil
	end
end

local function startSession(model: Model)
	endSession()
	local humanoid = model:WaitForChild("Humanoid")
	model:WaitForChild("HumanoidRootPart")
	model:WaitForChild("Torso")
	humanoid:WaitForChild("Animator")
	if player.Character ~= model then
		return
	end
	session = Session.new(model, input, outbox)
end

player.CharacterAdded:Connect(startSession)
player.CharacterRemoving:Connect(endSession)
if player.Character then
	startSession(player.Character)
end
