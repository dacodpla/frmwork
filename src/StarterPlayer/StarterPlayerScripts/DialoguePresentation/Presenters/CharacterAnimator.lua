local SpeakerRegistry = require(script.Parent.SpeakerRegistry)

local CharacterAnimator = {}

local animationCache = {}
local idleTracks = {}
local overrideTracks = {}

local function getAnimator(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then return humanoid:FindFirstChildOfClass("Animator") end
	return nil
end

local function normalizeHumanoid(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	humanoid.PlatformStand = false
	humanoid.AutoRotate = true
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	if humanoid:GetState() == Enum.HumanoidStateType.Physics then
		humanoid:ChangeState(Enum.HumanoidStateType.Running)
	end
end

local function preloadAnimations(model)
	if animationCache[model] then return end
	local animator = getAnimator(model)
	if not animator then return end
	local folder = model:FindFirstChild("Animations")
	if not folder then return end
	animationCache[model] = {}
	for _, anim in ipairs(folder:GetChildren()) do
		if anim:IsA("Animation") then
			local track = animator:LoadAnimation(anim)
			track:Stop(0)
			animationCache[model][anim.Name] = track
		end
	end
end

local function getTrack(model, animName)
	local cache = animationCache[model]
	return cache and cache[animName] or nil
end

local function startIdle(model)
	if idleTracks[model] then
		if not idleTracks[model].IsPlaying then idleTracks[model]:Play(0) end
		return
	end
	local idleName = model:GetAttribute("IdleAnimation")
	if not idleName then return end
	local track = getTrack(model, idleName)
	if not track then return end
	track.Priority = Enum.AnimationPriority.Idle
	track.Looped = true
	track:Play(0)
	idleTracks[model] = track
end

local function clearOverride(model)
	local track = overrideTracks[model]
	if track then
		track:Stop(0)
		overrideTracks[model] = nil
	end
	startIdle(model)
end

local function playOverride(model, animName)
	if idleTracks[model] then idleTracks[model]:Stop(0) end
	if overrideTracks[model] then overrideTracks[model]:Stop(0) end
	local track = getTrack(model, animName)
	if not track then return end
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = true
	track:Play(0)
	overrideTracks[model] = track
end

function CharacterAnimator.init(hub)
	for _, worldModel in pairs(SpeakerRegistry) do
		if typeof(worldModel) ~= "Instance" then continue end
		normalizeHumanoid(worldModel)
		preloadAnimations(worldModel)
		startIdle(worldModel)
	end

	hub:onStepEntered(function(step)
		for _, model in pairs(SpeakerRegistry) do
			if typeof(model) ~= "Instance" then continue end
			clearOverride(model)
		end
		if not step.speaker then return end
		local speakerModel = SpeakerRegistry[step.speaker]
		if not speakerModel then return end
		if step.present and step.present.anim then
			playOverride(speakerModel, step.present.anim)
		end
	end)

	hub:registerResetter(function()
		for model in pairs(overrideTracks) do clearOverride(model) end
	end)
end

return CharacterAnimator
