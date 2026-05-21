local CameraStaticMode = {}

local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local cameraPart
local fov

function CameraStaticMode:IsContinuous()
	return false
end

function CameraStaticMode:Activate(options)
	local triggerPart = options and options.TriggerPart
	if not triggerPart then return end

	local cameraPartName = triggerPart:GetAttribute("CameraPart")
	if not cameraPartName then return end

	cameraPart = Workspace:FindFirstChild(cameraPartName, true)
	if not cameraPart then
		warn("CameraStaticMode: Camera part not found:", cameraPartName)
		return
	end

	fov = cameraPart:GetAttribute("FOV")

	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable

	-- Hide mouse cursor like ThirdPersonMode
	UserInputService.MouseIconEnabled = false
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter

	if typeof(fov) == "number" then
		camera.FieldOfView = fov
	end

	camera.CFrame = cameraPart.CFrame
end

function CameraStaticMode:Deactivate()
	-- Restore mouse cursor
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true

	cameraPart = nil
	fov = nil
end

function CameraStaticMode:GetCurrentCFrame()
	if cameraPart then
		return cameraPart.CFrame
	end
	return Workspace.CurrentCamera.CFrame
end

return CameraStaticMode