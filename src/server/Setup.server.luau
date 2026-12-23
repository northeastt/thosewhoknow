local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ragdoll = require(ReplicatedStorage.Framework.Motion.Ragdoll)

local RAGDOLL_STATUS = "Status_Ragdolled"

local function onCharacter(character: Model)
	character:WaitForChild("Humanoid")
	character:WaitForChild("Torso")
	Ragdoll.Build(character)
	character:GetAttributeChangedSignal(RAGDOLL_STATUS):Connect(function()
		Ragdoll.SetJoints(character, character:GetAttribute(RAGDOLL_STATUS) == true)
	end)
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end

Ragdoll.RegisterGroups()
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end
