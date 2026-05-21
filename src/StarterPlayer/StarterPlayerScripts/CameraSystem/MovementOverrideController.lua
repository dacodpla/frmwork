-- MovementOverrideController
-- Temporarily preserves movement orientation after camera switches

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local MovementOverrideController = {}

local overrideCameraCF = nil
local overrideEndTime = 0

local OVERRIDE_TIME = 0.25

-------------------------------------------------
-- START OVERRIDE
-------------------------------------------------

function MovementOverrideController:Begin(camera)

	overrideCameraCF = camera.CFrame
	overrideEndTime = tick() + OVERRIDE_TIME

end

-------------------------------------------------
-- GET MOVE VECTOR
-------------------------------------------------

function MovementOverrideController:GetCameraFrame(camera)

	if overrideCameraCF and tick() < overrideEndTime then
		return overrideCameraCF
	end

	overrideCameraCF = nil
	return camera.CFrame

end

return MovementOverrideController