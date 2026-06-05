local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local CameraTrackingMode = {}

CameraTrackingMode.IsTracking = true

local connection = nil
local cameraPart = nil
local acquireTween = nil

local LOOK_LAG = 0.15
local ACQUIRE_TIME = 0.25

local function getDesiredCFrame()
	local character = player.Character
	if not character then return nil end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	return CFrame.lookAt(cameraPart.Position, root.Position)
end

local function startTracking()
	connection = RunService.RenderStepped:Connect(function()
		local desired = getDesiredCFrame()
		if not desired then return end
		local overrideCF = require(script.Parent.Parent.MovementOverrideController):GetCameraFrame(camera)
		camera.CFrame = overrideCF:Lerp(desired, LOOK_LAG)
	end)
end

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
	UserInputService.MouseIconEnabled = false
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter

	local fov = cameraPart:GetAttribute("FOV")
	if typeof(fov) == "number" then camera.FieldOfView = fov end

	local desired = getDesiredCFrame()
	if not desired then
		startTracking()
		return
	end

	acquireTween = TweenService:Create(camera,
		TweenInfo.new(ACQUIRE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = desired }
	)
	acquireTween:Play()
	acquireTween.Completed:Connect(function()
		acquireTween = nil
		startTracking()
	end)
end

function CameraTrackingMode:Deactivate()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if acquireTween then
		acquireTween:Cancel()
		acquireTween = nil
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
	cameraPart = nil
end

function CameraTrackingMode:GetCurrentCFrame(options)
	local triggerPart = options and options.TriggerPart
	if not triggerPart then return camera.CFrame end
	local cameraPartName = triggerPart:GetAttribute("CameraPart")
	if not cameraPartName then return camera.CFrame end
	local cam = Workspace:FindFirstChild(cameraPartName, true)
	return cam and cam.CFrame or camera.CFrame
end

return CameraTrackingMode
