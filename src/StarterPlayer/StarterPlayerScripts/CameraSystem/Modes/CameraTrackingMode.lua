-- CameraTrackingMode
-- Fixed position camera that smoothly tracks the player

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local CameraTrackingMode = {}

local connection
local cameraPart
local acquireTween

local LOOK_LAG = 0.15
local ACQUIRE_TIME = 0.25

CameraTrackingMode.IsTracking = true

-------------------------------------------------
-- INTERNAL
-------------------------------------------------

local function getDesiredCFrame()

	local character = player.Character
	if not character then return nil end

	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end

	local position = cameraPart.Position

	return CFrame.lookAt(
		position,
		root.Position
	)

end

local function startTracking()

	connection = RunService.RenderStepped:Connect(function()

		local desired = getDesiredCFrame()
		if not desired then return end

		local overrideCF = require(script.Parent.Parent.MovementOverrideController):GetCameraFrame(camera)

		camera.CFrame = overrideCF:Lerp(desired, LOOK_LAG)

	end)

end

-------------------------------------------------
-- ACTIVATE
-------------------------------------------------

function CameraTrackingMode:Activate(options)

	local triggerPart = options and options.TriggerPart
	if not triggerPart then return end

	local cameraPartName = triggerPart:GetAttribute("CameraPart")
	if not cameraPartName then return end

	cameraPart = Workspace:FindFirstChild(cameraPartName, true)

	if not cameraPart then
		warn("[CameraTracking] Camera part not found:", cameraPartName)
		return
	end

	camera.CameraType = Enum.CameraType.Scriptable

	-- Hide mouse cursor like ThirdPersonMode
	UserInputService.MouseIconEnabled = false
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter

	local fov = cameraPart:GetAttribute("FOV")
	if typeof(fov) == "number" then
		camera.FieldOfView = fov
	end

	-- Compute first tracking orientation
	local desired = getDesiredCFrame()
	if not desired then
		startTracking()
		return
	end

	-- Smooth acquire tween
	acquireTween = TweenService:Create(
		camera,
		TweenInfo.new(
			ACQUIRE_TIME,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		),
		{ CFrame = desired }
	)

	acquireTween:Play()

	acquireTween.Completed:Connect(function()

		acquireTween = nil

		startTracking()

	end)

end

-------------------------------------------------
-- DEACTIVATE
-------------------------------------------------

function CameraTrackingMode:Deactivate()

	if connection then
		connection:Disconnect()
		connection = nil
	end

	if acquireTween then
		acquireTween:Cancel()
		acquireTween = nil
	end

	-- Restore mouse cursor
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true

	cameraPart = nil

end

-------------------------------------------------
-- INITIAL TARGET (for transitions)
-------------------------------------------------

function CameraTrackingMode:GetCurrentCFrame(options)

	local triggerPart = options and options.TriggerPart
	if not triggerPart then
		return camera.CFrame
	end

	local cameraPartName = triggerPart:GetAttribute("CameraPart")
	if not cameraPartName then
		return camera.CFrame
	end

	local cam = Workspace:FindFirstChild(cameraPartName, true)

	if cam then
		return cam.CFrame
	end

	return camera.CFrame

end

return CameraTrackingMode