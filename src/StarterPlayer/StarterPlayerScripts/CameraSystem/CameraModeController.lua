local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local MovementIntentController = require(script.Parent.MovementIntentController)
local MovementOverrideController = require(script.Parent.MovementOverrideController)
local ThirdPersonMode = require(script.Parent.Modes.ThirdPersonMode)

local CameraModeController = {}

local currentMode = nil
local previousMode = nil
local currentTrigger = nil
local activeTween = nil

local DEFAULT_TWEEN_TIME = 0.6

local function stopTween()
	if activeTween then
		activeTween:Cancel()
		activeTween = nil
	end
end

local function getCameraPart(triggerPart)
	if not triggerPart then return nil end
	local cameraName = triggerPart:GetAttribute("CameraPart")
	if not cameraName then return nil end
	return Workspace:FindFirstChild(cameraName, true)
end

local function getTargetFromTrigger(triggerPart)
	local camPart = getCameraPart(triggerPart)
	if not camPart then return camera.CFrame, nil end
	return camPart.CFrame, camPart:GetAttribute("FOV")
end

function CameraModeController:SetMode(newMode, options)
	options = options or {}

	if not newMode then
		warn("[Camera] Attempted to set nil mode")
		return
	end

	local smooth = options.Smooth or false
	local tweenTime = options.TweenTime
	local trigger = options.TriggerPart
	local directPart = options.CameraPart

	if newMode == currentMode and trigger == currentTrigger then return end

	MovementOverrideController:Begin(camera)
	MovementIntentController:Capture()

	previousMode = currentMode
	stopTween()

	if currentMode and currentMode.Deactivate then currentMode:Deactivate() end

	local targetCFrame, targetFOV
	if trigger then
		targetCFrame, targetFOV = getTargetFromTrigger(trigger)
	elseif directPart then
		targetCFrame = directPart.CFrame
		targetFOV = directPart:GetAttribute("FOV")
	else
		targetCFrame = newMode.GetCurrentCFrame and newMode:GetCurrentCFrame(options) or camera.CFrame
	end

	local duration = math.clamp(
		(typeof(tweenTime) == "number" and tweenTime > 0) and tweenTime or DEFAULT_TWEEN_TIME,
		0.05, 10
	)

	if smooth then
		local goals = { CFrame = targetCFrame }
		if typeof(targetFOV) == "number" then goals.FieldOfView = targetFOV end

		local tween = TweenService:Create(camera, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals)
		activeTween = tween

		tween.Completed:Connect(function()
			if activeTween ~= tween then return end
			activeTween = nil
			if newMode.Activate then newMode:Activate(options) end
			MovementIntentController:Apply()
		end)

		tween:Play()
	else
		camera.CFrame = targetCFrame
		if typeof(targetFOV) == "number" then camera.FieldOfView = targetFOV end
		if newMode.Activate then newMode:Activate(options) end
		MovementIntentController:Apply()
	end

	currentMode = newMode
	currentTrigger = trigger
end

function CameraModeController:Revert(options)
	if previousMode then self:SetMode(previousMode, options) end
end

if not player.Character then player.CharacterAdded:Wait() end

CameraModeController:SetMode(ThirdPersonMode)

return CameraModeController
