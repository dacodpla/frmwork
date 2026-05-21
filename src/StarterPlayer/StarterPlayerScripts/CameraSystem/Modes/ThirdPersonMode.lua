-- ThirdPersonMode
-- Refactored modular version of your third person camera

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local ThirdPersonMode = {}
ThirdPersonMode.__index = ThirdPersonMode

-- ============================================
-- CONFIGURATION (Hardcoded for now)
-- ============================================
local CONFIG = {
	Distance = 12,
	MinPitch = math.rad(-70),
	MaxPitch = math.rad(70),
	Sensitivity = 0.003,
	Smoothness = 0.15,
	HeightOffset = 2,
	FieldOfView = 70,
	-- Camera collision settings
	CollisionEnabled = true,
	CollisionPadding = 0.5, -- Extra padding from walls to prevent clipping
	MaxCollisionDistance = 100 -- Maximum distance to check for collisions
}

-- ============================================
-- INTERNAL STATE
-- ============================================
local yaw = 0
local pitch = 0
local currentCFrame = CFrame.new()

local renderConnection = nil
local inputChangedConnection = nil

local active = false

-- ============================================
-- INTERNAL FUNCTIONS
-- ============================================

local function disableScrollZoom()
	return Enum.ContextActionResult.Sink
end

local function startInput()
	UserInputService.MouseIconEnabled = false
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter

	ContextActionService:BindAction("DisableScroll", disableScrollZoom, false, Enum.UserInputType.MouseWheel)
	ContextActionService:BindAction("DisableZoomIn", disableScrollZoom, false, Enum.KeyCode.I)
	ContextActionService:BindAction("DisableZoomOut", disableScrollZoom, false, Enum.KeyCode.O)

	inputChangedConnection = UserInputService.InputChanged:Connect(function(input, gameProcessed)
		if gameProcessed then return end

		if input.UserInputType == Enum.UserInputType.MouseMovement then
			local delta = input.Delta

			yaw = yaw - delta.X * CONFIG.Sensitivity
			pitch = pitch - delta.Y * CONFIG.Sensitivity
			pitch = math.clamp(pitch, CONFIG.MinPitch, CONFIG.MaxPitch)
		end
	end)
end

local function stopInput()
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true

	ContextActionService:UnbindAction("DisableScroll")
	ContextActionService:UnbindAction("DisableZoomIn")
	ContextActionService:UnbindAction("DisableZoomOut")

	if inputChangedConnection then
		inputChangedConnection:Disconnect()
		inputChangedConnection = nil
	end
end

local function createRaycastParams(character)
	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = {character}
	raycastParams.IgnoreWater = true
	return raycastParams
end

local function getCameraCollisionPosition(origin, target, character)
	if not CONFIG.CollisionEnabled then
		return target
	end

	local direction = (target - origin)
	local totalDistance = direction.Magnitude
	
	if totalDistance < 0.001 then
		return target
	end

	local raycastParams = createRaycastParams(character)
	local currentOrigin = origin
	local remainingDistance = totalDistance
	local maxIterations = 20 -- Prevent infinite loops
	local iterations = 0

	while remainingDistance > 0.001 and iterations < maxIterations do
		iterations = iterations + 1
		
		local rayDirection = direction.Unit * remainingDistance
		local rayResult = Workspace:Raycast(currentOrigin, rayDirection, raycastParams)

		if rayResult then
			local hitPart = rayResult.Instance
			
			-- Check if the hit part has CanCollide enabled
			if hitPart and hitPart:IsA("BasePart") and hitPart.CanCollide then
				-- This part blocks the camera
				local hitPosition = rayResult.Position
				local normal = rayResult.Normal
				local collisionPosition = hitPosition + normal * CONFIG.CollisionPadding
				return collisionPosition
			else
				-- Part has CanCollide disabled, continue raycasting past it
				local hitPosition = rayResult.Position
				local smallOffset = direction.Unit * 0.01
				currentOrigin = hitPosition + smallOffset
				remainingDistance = (target - currentOrigin).Magnitude
				
				-- Add the non-collidable part to the filter so we don't hit it again
				if hitPart then
					local currentFilter = raycastParams.FilterDescendantsInstances
					local newFilter = {}
					for _, instance in ipairs(currentFilter) do
						table.insert(newFilter, instance)
					end
					table.insert(newFilter, hitPart)
					raycastParams.FilterDescendantsInstances = newFilter
				end
			end
		else
			-- No hit, we can reach the target position
			break
		end
	end

	return target
end

local function startRenderLoop()
	renderConnection = RunService.RenderStepped:Connect(function()
		local character = player.Character
		if not character then return end

		local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
		if not humanoidRootPart then return end

		camera.FieldOfView = CONFIG.FieldOfView
		camera.CameraType = Enum.CameraType.Scriptable

		local playerCFrame = humanoidRootPart.CFrame
		local playerPosition = playerCFrame.Position + Vector3.new(0, CONFIG.HeightOffset, 0)

		local rotation = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
		local offset = rotation * CFrame.new(0, 0, CONFIG.Distance)

		local desiredCameraPosition = playerPosition + offset.Position
		
		-- Apply camera collision
		local actualCameraPosition = getCameraCollisionPosition(playerPosition, desiredCameraPosition, character)

		local targetCFrame = CFrame.lookAt(actualCameraPosition, playerPosition)

		currentCFrame = currentCFrame:Lerp(targetCFrame, CONFIG.Smoothness)
		camera.CFrame = currentCFrame
	end)
end

local function stopRenderLoop()
	if renderConnection then
		renderConnection:Disconnect()
		renderConnection = nil
	end
end

-- ============================================
-- PUBLIC API
-- ============================================

function ThirdPersonMode:Activate()
	if active then return end
	active = true

	camera.CameraType = Enum.CameraType.Scriptable
	currentCFrame = camera.CFrame

	startInput()
	startRenderLoop()

	print("[Camera] ThirdPersonMode Activated")
end

function ThirdPersonMode:Deactivate()
	if not active then return end
	active = false

	stopInput()
	stopRenderLoop()

	print("[Camera] ThirdPersonMode Deactivated")
end

function ThirdPersonMode:IsContinuous()
	return true
end

function ThirdPersonMode:GetCurrentCFrame()
	return camera.CFrame
end

return ThirdPersonMode