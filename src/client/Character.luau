local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Framework = ReplicatedStorage:WaitForChild("Framework")
local Cleanup = require(Framework.Util.Cleanup)
local StatusSet = require(Framework.Rules.StatusSet)
local Clips = require(script.Parent.Clips)

local Character = {}
Character.__index = Character

local STATUS_ATTRIBUTE = "^Status_(.+)$"

function Character.new(model: Model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")

	local self = setmetatable({
		Model = model,
		Humanoid = humanoid,
		Root = root,
		RootJoint = root:FindFirstChild("RootJoint"),
		Clips = Clips.new(humanoid:FindFirstChildOfClass("Animator"), model:GetAttribute("Style")),
		Status = StatusSet.new(),
		Cleanup = Cleanup.new(),
	}, Character)

	self:SyncStatus()
	self.Cleanup:Add(model.AttributeChanged:Connect(function(attribute)
		local name = string.match(attribute, STATUS_ATTRIBUTE)
		if name then
			self.Status:SetRemote(name, model:GetAttribute(attribute))
		end
	end))
	self.Cleanup:Add(RunService.PreAnimation:Connect(function()
		self.Status:Step()
	end))
	return self
end

function Character:SyncStatus()
	for attribute, value in self.Model:GetAttributes() do
		local name = string.match(attribute, STATUS_ATTRIBUTE)
		if name then
			self.Status:SetRemote(name, value)
		end
	end
end

function Character:FlatLook(): Vector3
	local look = self.Root.CFrame.LookVector
	return Vector3.new(look.X, 0, look.Z).Unit
end

function Character:Destroy()
	self.Cleanup:Run()
end

return Character
