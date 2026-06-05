local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local ThirdPersonMode = {}
ThirdPersonMode.__index = ThirdPersonMode

local CONFIG = {
	Distance = 12,
	MinPitch = math.rad(-70),
	MaxPitch = math.rad(70),
	Sensitivity = 0.003,
	Smoothness = 0.15,
	HeightOffset = 2,
	FieldOfView = 70,
	CollisionEnabled = true,
	CollisionPadding = 0.5,
}

local yaw = 0
local pitch = 0
local currentCFrame = CFrame.new()
local renderConnection = nil
local inputChangedConnection = nil
local active = false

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
			yaw = yaw - input.Delta.X * CONFIG.Sensitivity
			pitch = math.clamp(pitch - input.Delta.Y * CONFIG.Sensitivity, CONFIG.MinPitch, CONFIG.MaxPitch)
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

local function getCameraCollisionPosition(origin, target, character)
	if not CONFIG.CollisionEnabled then return target end

	local direction = target - origin
	local totalDistance = direction.Magnitude
	if totalDistance < 0.001 then return target end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.IgnoreWater = true

	local currentOrigin = origin
	local remaining = totalDistance
	local iterations = 0

	while remaining > 0.001 and iterations < 20 do
		iterations += 1
		local result = Workspace:Raycast(currentOrigin, direction.Unit * remaining, params)
		if not result then break end

		local hit = result.Instance
		if hit and hit:IsA("BasePart") and hit.CanCollide then
			return result.Position + result.Normal * CONFIG.CollisionPadding
		end

		-- Skip non-collidable part and continue
		local newFilter = table.clone(params.FilterDescendantsInstances)
		table.insert(newFilter, hit)
		params.FilterDescendantsInstances = newFilter
		currentOrigin = result.Position + direction.Unit * 0.01
		remaining = (target - currentOrigin).Magnitude
	end

	return target
end

local function startRenderLoop()
	renderConnection = RunService.RenderStepped:Connect(function()
		local character = player.Character
		if not character then return end
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root then return end

		camera.FieldOfView = CONFIG.FieldOfView
		camera.CameraType = Enum.CameraType.Scriptable

		local playerPosition = root.CFrame.Position + Vector3.new(0, CONFIG.HeightOffset, 0)
		local rotation = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
		local desiredPosition = playerPosition + (rotation * CFrame.new(0, 0, CONFIG.Distance)).Position
		local actualPosition = getCameraCollisionPosition(playerPosition, desiredPosition, character)

		currentCFrame = currentCFrame:Lerp(CFrame.lookAt(actualPosition, playerPosition), CONFIG.Smoothness)
		camera.CFrame = currentCFrame
	end)
end

local function stopRenderLoop()
	if renderConnection then
		renderConnection:Disconnect()
		renderConnection = nil
	end
end

function ThirdPersonMode:Activate()
	if active then return end
	active = true
	camera.CameraType = Enum.CameraType.Scriptable
	currentCFrame = camera.CFrame
	startInput()
	startRenderLoop()
end

function ThirdPersonMode:Deactivate()
	if not active then return end
	active = false
	stopInput()
	stopRenderLoop()
end

function ThirdPersonMode:IsContinuous()
	return true
end

function ThirdPersonMode:GetCurrentCFrame()
	return camera.CFrame
end

return ThirdPersonMode
