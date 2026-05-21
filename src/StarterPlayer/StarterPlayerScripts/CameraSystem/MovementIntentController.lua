-- MovementIntentController
-- Preserves movement direction briefly across camera switches

local Players = game:GetService("Players")

local player = Players.LocalPlayer

local MovementIntentController = {}

local preservedDirection = nil
local expireTime = 0

local PRESERVE_TIME = 0.25

-------------------------------------------------
-- CAPTURE INTENT
-------------------------------------------------

function MovementIntentController:Capture()

	local character = player.Character
	if not character then return end

	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local vel = root.AssemblyLinearVelocity

	if vel.Magnitude > 0.5 then
		preservedDirection = vel.Unit
		expireTime = tick() + PRESERVE_TIME
	end

end

-------------------------------------------------
-- APPLY INTENT
-------------------------------------------------

function MovementIntentController:Apply()

	if not preservedDirection then return end

	if tick() > expireTime then
		preservedDirection = nil
		return
	end

	local character = player.Character
	if not character then return end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	humanoid:Move(preservedDirection, true)

end

return MovementIntentController