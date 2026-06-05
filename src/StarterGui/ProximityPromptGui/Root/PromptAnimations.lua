local TweenService = game:GetService("TweenService")

local Animations = {}

Animations.Tweens = {
	ComicIn = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	ComicOut = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	HoverPulse = TweenInfo.new(5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
}

local function getOrCreateScale(guiObject)
	local scale = guiObject:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Scale = 1
		scale.Parent = guiObject
	end
	return scale
end

function Animations.PlaySpawn(guiObject)
	local scale = getOrCreateScale(guiObject)
	scale.Scale = 0.9
	guiObject.Visible = true
	local tween = TweenService:Create(scale, Animations.Tweens.ComicIn, { Scale = 1 })
	tween:Play()
	return tween
end

function Animations.PlayDespawn(guiObject, onComplete)
	local scale = getOrCreateScale(guiObject)
	local tween = TweenService:Create(scale, Animations.Tweens.ComicOut, { Scale = 0.9 })
	tween.Completed:Once(function()
		guiObject.Visible = false
		if onComplete then onComplete() end
	end)
	tween:Play()
	return tween
end

function Animations.StartIdlePulse(guiObject)
	local scale = getOrCreateScale(guiObject)
	local tween = TweenService:Create(scale, Animations.Tweens.HoverPulse, { Scale = 1.01 })
	tween:Play()
	return tween
end

function Animations.StopIdlePulse(guiObject)
	local scale = guiObject:FindFirstChildOfClass("UIScale")
	if scale then scale.Scale = 1 end
end

return Animations
