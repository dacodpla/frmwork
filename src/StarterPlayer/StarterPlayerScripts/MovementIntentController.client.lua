-- MovementIntentController
-- Preserves player movement direction during camera switches

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

local camera = workspace.CurrentCamera

-------------------------------------------------
-- State
-------------------------------------------------

local overrideDirection = nil
local overrideEndTime = 0
local OVERRIDE_DURATION = 0.3

-------------------------------------------------
-- API
-------------------------------------------------

_G.BeginMovementIntentOverride = function()

	local moveDir = humanoid.MoveDirection

	if moveDir.Magnitude > 0 then
		overrideDirection = moveDir.Unit
		overrideEndTime = tick() + OVERRIDE_DURATION
	end

end

-------------------------------------------------
-- Movement Loop
-------------------------------------------------

RunService.RenderStepped:Connect(function()

	if overrideDirection and tick() < overrideEndTime then

		humanoid:Move(overrideDirection, false)

	else

		overrideDirection = nil

	end

end)