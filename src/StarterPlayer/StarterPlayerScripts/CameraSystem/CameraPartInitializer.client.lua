-- CameraPartInitializer
-- Hides camera rig parts during gameplay while keeping them visible in Studio

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local CAMERAS_FOLDER_NAME = "Cameras"

local camerasFolder = Workspace:FindFirstChild(CAMERAS_FOLDER_NAME)

if not camerasFolder then
	warn("[Camera] Cameras folder not found in Workspace")
	return
end

-- Only run during play mode
if not RunService:IsRunning() then
	return
end

-------------------------------------------------
-- Hide function
-------------------------------------------------

local function hideInstance(instance)

	if instance:IsA("BasePart") then
		instance.LocalTransparencyModifier = 1
		instance.CanCollide = false
	end

end

-------------------------------------------------
-- Initial pass
-------------------------------------------------

for _, obj in ipairs(camerasFolder:GetDescendants()) do
	hideInstance(obj)
end

-------------------------------------------------
-- Handle cameras added during runtime
-------------------------------------------------

camerasFolder.DescendantAdded:Connect(function(obj)
	hideInstance(obj)
end)

print("[Camera] Camera parts hidden for player")