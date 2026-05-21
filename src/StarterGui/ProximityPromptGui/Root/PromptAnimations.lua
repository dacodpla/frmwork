-- PromptAnimations
-- Pure UI animation helpers (no game logic)

local TweenService = game:GetService("TweenService")

local Animations = {}

-- Tween presets (easy to tweak globally)
Animations.Tweens = {
	ComicIn = TweenInfo.new(
		0.35,
		Enum.EasingStyle.Back,
		Enum.EasingDirection.Out
	),

	ComicOut = TweenInfo.new(
		0.2,
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	),

	HoverPulse = TweenInfo.new(
		5,
		Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut,
		-1, -- loop
		true -- reverses
	),
}

----------------------------------------------------------------
-- Utilities
----------------------------------------------------------------

local function getOrCreateScale(guiObject)
	local scale = guiObject:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Scale = 1
		scale.Parent = guiObject
	end
	return scale
end

----------------------------------------------------------------
-- Public API
----------------------------------------------------------------

-- Comic / bouncy spawn
function Animations.PlaySpawn(guiObject)
	local scale = getOrCreateScale(guiObject)

	scale.Scale = 0.9
	guiObject.Visible = true

	local tween = TweenService:Create(
		scale,
		Animations.Tweens.ComicIn,
		{ Scale = 1 }
	)

	tween:Play()
	return tween
end

-- Comic despawn
function Animations.PlayDespawn(guiObject, onComplete)
	local scale = getOrCreateScale(guiObject)

	local tween = TweenService:Create(
		scale,
		Animations.Tweens.ComicOut,
		{ Scale = 0.9}
	)

	tween.Completed:Once(function()
		guiObject.Visible = false
		if onComplete then
			onComplete()
		end
	end)

	tween:Play()
	return tween
end

-- Subtle idle pulse (optional, VN-style)
function Animations.StartIdlePulse(guiObject)
	local scale = getOrCreateScale(guiObject)

	local tween = TweenService:Create(
		scale,
		Animations.Tweens.HoverPulse,
		{ Scale = 1.01 }
	)

	tween:Play()
	return tween
end

-- Stop idle animation cleanly
function Animations.StopIdlePulse(guiObject)
	local scale = guiObject:FindFirstChildOfClass("UIScale")
	if scale then
		scale.Scale = 1
	end
end

return Animations
