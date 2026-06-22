local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local CameraModeController = require(script.Parent.CameraModeController)
local ModesFolder = script.Parent:WaitForChild("Modes")

local CameraTriggerController = {}

local DEBUG_MODE = true

local triggers = {}
local triggerStates = {}
local consumedTriggers = {}

local function resolveMode(modeName)
	if not modeName then return nil end
	local module = ModesFolder:FindFirstChild(modeName .. "Mode")
	if module then return require(module) end
	warn("[Camera] Mode module not found:", modeName .. "Mode")
	return nil
end

local function isInside(part, worldPosition)
	local relative = part.CFrame:PointToObjectSpace(worldPosition)
	local halfSize = (part.Size / 2) - Vector3.new(0.2, 0.2, 0.2)
	return math.abs(relative.X) <= halfSize.X
		and math.abs(relative.Y) <= halfSize.Y
		and math.abs(relative.Z) <= halfSize.Z
end

local function fireTrigger(part)
	local mode = resolveMode(part:GetAttribute("CameraMode"))
	if mode then
		CameraModeController:SetMode(mode, {
			Smooth = part:GetAttribute("Smooth"),
			TweenTime = part:GetAttribute("TweenTime"),
			TriggerPart = part,
		})
	end
end

function CameraTriggerController:Init()
	for _, part in ipairs(CollectionService:GetTagged("CameraChangeTrigger")) do
		if part:IsA("BasePart") then
			table.insert(triggers, part)
			triggerStates[part] = false
			part.Transparency = DEBUG_MODE and 0.5 or 1
			part.CanCollide = false
			if DEBUG_MODE then
				print("[Camera] Registered trigger:", part.Name,
					"| Enabled:", part:GetAttribute("Enabled"),
					"| CameraMode:", part:GetAttribute("CameraMode"),
					"| CameraPart:", part:GetAttribute("CameraPart"))
			end
		end
	end

	print("[Camera] Trigger Controller Initialized —", #triggers, "trigger(s) registered")

	RunService.RenderStepped:Connect(function()
		local character = player.Character
		if not character then return end
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		local position = root.Position

		for _, part in ipairs(triggers) do
			if not part:GetAttribute("Enabled") then continue end

			local insideNow = isInside(part, position)
			local wasInside = triggerStates[part]

			if insideNow and not wasInside then
				triggerStates[part] = true
				if part:GetAttribute("SingleUse") then
					if consumedTriggers[part] then continue end
					consumedTriggers[part] = true
				end
				fireTrigger(part)
			elseif not insideNow and wasInside then
				triggerStates[part] = false
			end
		end
	end)
end

return CameraTriggerController
