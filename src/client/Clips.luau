local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clips = {}
Clips.__index = Clips

local DEFAULT_STYLE = "Default"

local function findChain(parent: Instance?, ...: string): Instance?
	for index = 1, select("#", ...) do
		parent = parent and parent:FindFirstChild((select(index, ...)))
	end
	return parent
end

function Clips.new(animator: Animator, style: string?)
	return setmetatable({
		animator = animator,
		style = style or DEFAULT_STYLE,
		tracks = {},
	}, Clips)
end

function Clips:Find(group: string, name: string): Animation?
	local styled = findChain(ReplicatedStorage, "Assets", "Animations", self.style, group, name)
	return styled or findChain(ReplicatedStorage, "Assets", "Animations", DEFAULT_STYLE, group, name)
end

function Clips:Get(group: string, name: string): AnimationTrack?
	local key = group .. "/" .. name
	local track = self.tracks[key]
	if track == nil then
		local animation = self:Find(group, name)
		track = if animation then self.animator:LoadAnimation(animation) else false
		self.tracks[key] = track
	end
	return track or nil
end

function Clips:Play(group: string, name: string, options): AnimationTrack?
	local track = self:Get(group, name)
	if not track then
		return nil
	end
	track.Priority = options.Priority or Enum.AnimationPriority.Action
	if options.Looped ~= nil then
		track.Looped = options.Looped
	end
	track:Play(options.Fade or 0.1, options.Weight or 1, options.Speed or 1)
	return track
end

function Clips:Stop(group: string, name: string, fade: number?)
	local track = self.tracks[group .. "/" .. name]
	if track then
		track:Stop(fade or 0.1)
	end
end

return Clips
