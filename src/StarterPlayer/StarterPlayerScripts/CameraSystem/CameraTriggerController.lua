-- CameraTriggerController
-- Deterministic trigger-based camera switching (repeatable + single-use safe)

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local CameraModeController = require(script.Parent.CameraModeController)
local ModesFolder = script.Parent:WaitForChild("Modes")

local CameraTriggerController = {}

local DEBUG_MODE = true

local triggers = {}
local triggerStates = {}      -- [part] = inside bool
local consumedTriggers = {}   -- [part] = true if single-use consumed

-- ============================================
-- MODE RESOLUTION
-- ============================================

local function resolveMode(modeName)
	if not modeName then return nil end

	local module = ModesFolder:FindFirstChild(modeName .. "Mode")
	if module then
		return require(module)
	end

	warn("[Camera] Mode module not found:", modeName .. "Mode")
	return nil
end

-- ============================================
-- ZONE CHECK
-- ============================================

local function isInside(part, worldPosition)
	local relative = part.CFrame:PointToObjectSpace(worldPosition)
	local margin = 0.2
	local halfSize = (part.Size / 2) - Vector3.new(margin, margin, margin)

	return math.abs(relative.X) <= halfSize.X
		and math.abs(relative.Y) <= halfSize.Y
		and math.abs(relative.Z) <= halfSize.Z
end

-- ============================================
-- FIRE TRIGGER
-- ============================================

local function fireTrigger(part)

	local modeName = part:GetAttribute("CameraMode")
	local smooth = part:GetAttribute("Smooth")
	local tweenTime = part:GetAttribute("TweenTime")

	local mode = resolveMode(modeName)

	if mode then
		CameraModeController:SetMode(mode, {
			Smooth = smooth,
			TweenTime = tweenTime,
			TriggerPart = part
		})
	end

end

-- ============================================
-- INIT
-- ============================================

function CameraTriggerController:Init()

	for _, part in ipairs(CollectionService:GetTagged("CameraChangeTrigger")) do
		if part:IsA("BasePart") then
			table.insert(triggers, part)

			triggerStates[part] = false

			if not DEBUG_MODE then
				part.Transparency = 1
				part.CanCollide = false
			else
				part.Transparency = 0.5
			end
		end
	end

	RunService.RenderStepped:Connect(function()
		local character = player.Character
		if not character then return end

		local root = character:FindFirstChild("HumanoidRootPart")
		if not root then return end

		local position = root.Position

		for _, part in ipairs(triggers) do
			if not part:GetAttribute("Enabled") then
				continue
			end

			local insideNow = isInside(part, position)
			local wasInside = triggerStates[part]

			-- ENTER
			if insideNow and not wasInside then
				triggerStates[part] = true

				-- Single-use check
				if part:GetAttribute("SingleUse") then
					if consumedTriggers[part] then
						continue
					end
					consumedTriggers[part] = true
				end

				fireTrigger(part)
			end

			-- EXIT (this is what you were missing)
			if not insideNow and wasInside then
				triggerStates[part] = false
			end
		end
	end)

	print("[Camera] Trigger Controller Initialized (Repeatable Mode)")
end

return CameraTriggerController