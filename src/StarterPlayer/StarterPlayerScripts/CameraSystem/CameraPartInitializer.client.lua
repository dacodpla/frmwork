local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

if not RunService:IsRunning() then return end

local camerasFolder = Workspace:FindFirstChild("Cameras")
if not camerasFolder then
	warn("[Camera] Cameras folder not found in Workspace")
	return
end

local function hideInstance(instance)
	if instance:IsA("BasePart") then
		instance.LocalTransparencyModifier = 1
		instance.CanCollide = false
	elseif instance:IsA("Decal") or instance:IsA("Texture") then
		instance.Transparency = 1
	end
end

for _, obj in ipairs(camerasFolder:GetDescendants()) do hideInstance(obj) end
camerasFolder.DescendantAdded:Connect(hideInstance)
