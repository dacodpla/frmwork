-- FocusMode
-- Cinematic VN-style diagonal focus camera

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local FocusMode = {}
FocusMode.__index = FocusMode

-- ============================================
-- CONFIG
-- ============================================

local CONFIG = {
	DefaultZoom = 90,
	FieldOfView = 10,
	FocusLerp = 0.07
}

-- ============================================
-- STATE
-- ============================================

local zoomValue = Instance.new("NumberValue")
zoomValue.Value = CONFIG.DefaultZoom

local renderConnection = nil
local currentFocusPosition = nil
local active = false

-- ============================================
-- INTERNAL
-- ============================================

local function getFocusModel()
	return _G.CameraFocusTarget or player.Character
end

local function startRenderLoop()
	renderConnection = RunService.RenderStepped:Connect(function()
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = CONFIG.FieldOfView

		local focusModel = getFocusModel()
		if not focusModel then return end

		local head = focusModel:FindFirstChild("Head")
		if not head then return end

		local targetPos = head.Position
		SoundService:SetListener(Enum.ListenerType.ObjectCFrame, head)

		if not currentFocusPosition then
			currentFocusPosition = targetPos
		end

		currentFocusPosition = currentFocusPosition:Lerp(targetPos, CONFIG.FocusLerp)

		local zoom = zoomValue.Value

		local camPos = Vector3.new(
			currentFocusPosition.X + zoom,
			currentFocusPosition.Y + zoom,
			currentFocusPosition.Z + zoom
		)

		camera.CFrame = CFrame.new(camPos, currentFocusPosition)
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

function FocusMode:Activate()
	if active then return end
	active = true

	currentFocusPosition = nil
	startRenderLoop()

	print("[Camera] FocusMode Activated")
end

function FocusMode:Deactivate()
	if not active then return end
	active = false

	stopRenderLoop()

	print("[Camera] FocusMode Deactivated")
end

function FocusMode:IsContinuous()
	return true
end

function FocusMode:GetCurrentCFrame()
	return camera.CFrame
end

-- ============================================
-- EXTRA API (For Dialogue System)
-- ============================================

function FocusMode:ZoomTo(distance, duration)
	local tween = TweenService:Create(
		zoomValue,
		TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{ Value = distance }
	)
	tween:Play()
end

function FocusMode:ResetFocus()
	_G.CameraFocusTarget = nil
	currentFocusPosition = nil
end

return FocusMode