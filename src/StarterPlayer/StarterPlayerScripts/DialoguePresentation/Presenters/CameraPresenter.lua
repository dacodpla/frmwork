local Players = game:GetService("Players")

local player = Players.LocalPlayer
local ps = player:WaitForChild("PlayerScripts")
local CameraSystem = ps:WaitForChild("CameraSystem")
local CameraModeController = require(CameraSystem:WaitForChild("CameraModeController"))
local ModesFolder = CameraSystem:WaitForChild("Modes")

local CameraPresenter = {}

local _cameraSetByDialogue = false

local function resolveMode(modeName)
	local mod = ModesFolder:FindFirstChild(modeName .. "Mode")
	if not mod then
		warn("[CameraPresenter] Camera mode not found: " .. tostring(modeName) .. "Mode")
		return nil
	end
	return require(mod)
end

function CameraPresenter.init(hub)
	hub:onStepEntered(function(step)
		if not step.present then return end
		local cam = step.present.camera

		if not cam then return end

		local modeName, options
		if type(cam) == "string" then
			modeName = cam
			options = { Smooth = true, LockMouse = false }
		elseif type(cam) == "table" then
			modeName = cam.mode
			local cameraPart = cam.part and game:GetService("Workspace"):FindFirstChild(cam.part, true)
			if cam.part and not cameraPart then
				warn("[CameraPresenter] Part not found in Workspace: " .. cam.part)
			end
			options = {
				Smooth = cam.smooth ~= false,
				TweenTime = cam.tweenTime,
				CameraPart = cameraPart,
				LockMouse = false,
			}
		else
			return
		end

		local modeModule = resolveMode(modeName)
		if not modeModule then return end

		_cameraSetByDialogue = true
		CameraModeController:SetMode(modeModule, options)
	end)

	hub:registerResetter(function()
		if _cameraSetByDialogue then
			_cameraSetByDialogue = false
			CameraModeController:Revert({ Smooth = true })
		end
	end)
end

return CameraPresenter
