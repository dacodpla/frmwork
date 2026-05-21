-- CameraModeController
-- Deterministic camera state manager (trigger-aware + smooth transitions)

local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local MovementIntentController = require(script.Parent.MovementIntentController)
local MovementOverrideController = require(script.Parent.MovementOverrideController)

-- Modes
local ThirdPersonMode = require(script.Parent.Modes.ThirdPersonMode)

-- ============================================
-- STATE
-- ============================================

local CameraModeController = {}

local currentMode = nil
local previousMode = nil
local currentTrigger = nil

local activeTween = nil

local DEFAULT_TWEEN_TIME = 0.6

-- ============================================
-- INTERNAL HELPERS
-- ============================================

local function stopTween()
	if activeTween then
		activeTween:Cancel()
		activeTween = nil
	end
end

local function deactivateCurrent()
	if currentMode and currentMode.Deactivate then
		currentMode:Deactivate()
	end
end

local function activateMode(mode, options)
	if mode and mode.Activate then
		mode:Activate(options)
	end
end

-- ============================================
-- CAMERA PART RESOLUTION
-- ============================================

local function getCameraPart(triggerPart)
	if not triggerPart then return nil end

	local cameraName = triggerPart:GetAttribute("CameraPart")
	if not cameraName then return nil end

	return Workspace:FindFirstChild(cameraName, true)
end

local function getTargetFromTrigger(triggerPart)
	local camPart = getCameraPart(triggerPart)

	if not camPart then
		return camera.CFrame, nil
	end

	local fov = camPart:GetAttribute("FOV")

	return camPart.CFrame, fov
end

-- ============================================
-- MODE SWITCHING
-- ============================================

function CameraModeController:SetMode(newMode, options)

	options = options or {}

	local smooth = options.Smooth or false
	local tweenTime = options.TweenTime
	local trigger = options.TriggerPart

	if not newMode then
		warn("[Camera] Attempted to set nil mode")
		return
	end

	-- Prevent redundant activation
	if newMode == currentMode and trigger == currentTrigger then
		return
	end
	
	MovementOverrideController:Begin(camera)
	
	print("[Camera] Switching Mode")
	
	MovementIntentController:Capture()

	previousMode = currentMode

	stopTween()
	deactivateCurrent()

	local targetCFrame
	local targetFOV

	if trigger then
		targetCFrame, targetFOV = getTargetFromTrigger(trigger)
	else
		if newMode.GetCurrentCFrame then
			targetCFrame = newMode:GetCurrentCFrame(options)
		else
			targetCFrame = camera.CFrame
		end
	end

	-- ========================================
	-- RESOLVE TWEEN DURATION
	-- ========================================

	local duration = DEFAULT_TWEEN_TIME

	if typeof(tweenTime) == "number" and tweenTime > 0 then
		duration = tweenTime
	end

	duration = math.clamp(duration, 0.05, 10)

	-- ========================================
	-- SMOOTH TRANSITION
	-- ========================================

	if smooth then

		local goals = {
			CFrame = targetCFrame
		}

		if typeof(targetFOV) == "number" then
			goals.FieldOfView = targetFOV
		end

		local tweenInfo = TweenInfo.new(
			duration,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		)

		local tween = TweenService:Create(camera, tweenInfo, goals)
		activeTween = tween

		tween.Completed:Connect(function()

			if activeTween ~= tween then
				return
			end

			activeTween = nil

			activateMode(newMode, options)
			
			MovementIntentController:Apply()

		end)

		tween:Play()

	else

		-- Instant transition
		camera.CFrame = targetCFrame

		if typeof(targetFOV) == "number" then
			camera.FieldOfView = targetFOV
		end

		activateMode(newMode, options)
		
		MovementIntentController:Apply()

	end

	currentMode = newMode
	currentTrigger = trigger
end

-- ============================================
-- REVERT
-- ============================================

function CameraModeController:Revert(options)
	if previousMode then
		self:SetMode(previousMode, options)
	end
end

-- ============================================
-- INITIALIZATION
-- ============================================

if not player.Character then
	player.CharacterAdded:Wait()
end

CameraModeController:SetMode(ThirdPersonMode)

print("[Camera] Mode Controller Initialized")

return CameraModeController