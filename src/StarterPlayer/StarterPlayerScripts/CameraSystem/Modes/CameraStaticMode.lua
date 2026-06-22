local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local CameraStaticMode = {}

local cameraPart = nil
local fov = nil

function CameraStaticMode:IsContinuous()
	return false
end

function CameraStaticMode:Activate(options)
	local directPart = options and options.CameraPart
	local triggerPart = options and options.TriggerPart

	if directPart then
		cameraPart = directPart
	elseif triggerPart then
		local cameraPartName = triggerPart:GetAttribute("CameraPart")
		if not cameraPartName then return end
		cameraPart = Workspace:FindFirstChild(cameraPartName, true)
		if not cameraPart then
			warn("CameraStaticMode: Camera part not found:", cameraPartName)
			return
		end
	else
		return
	end

	fov = cameraPart:GetAttribute("FOV")

	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	if typeof(fov) == "number" then camera.FieldOfView = fov end
	camera.CFrame = cameraPart.CFrame

	if not options or options.LockMouse ~= false then
		UserInputService.MouseIconEnabled = false
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	end
end

function CameraStaticMode:Deactivate()
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
	cameraPart = nil
	fov = nil
end

function CameraStaticMode:GetCurrentCFrame()
	return cameraPart and cameraPart.CFrame or Workspace.CurrentCamera.CFrame
end

return CameraStaticMode
