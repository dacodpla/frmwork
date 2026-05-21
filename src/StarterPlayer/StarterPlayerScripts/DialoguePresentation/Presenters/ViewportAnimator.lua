-- ViewportAnimator
-- Mirrors R6 Motor6D transforms from world models into viewport clones
-- Binds on viewport clone creation (CORRECT SIGNAL)

local RunService = game:GetService("RunService")

local ViewportController = require(script.Parent.ViewportController)

local ViewportAnimator = {}

-------------------------------------------------
-- Internal state
-------------------------------------------------

local motorPairs = {}
local connection: RBXScriptConnection? = nil

-------------------------------------------------
-- Utilities
-------------------------------------------------

local function clearMotorPairs()
	table.clear(motorPairs)
end

local function collectMotorPairs(worldModel: Model, viewportModel: Model)
	clearMotorPairs()

	for _, worldMotor in ipairs(worldModel:GetDescendants()) do
		if worldMotor:IsA("Motor6D") then
			local viewportMotor =
				viewportModel:FindFirstChild(worldMotor.Name, true)

			if viewportMotor and viewportMotor:IsA("Motor6D") then
				table.insert(motorPairs, {
					worldMotor = worldMotor,
					viewportMotor = viewportMotor,
				})
			end
		end
	end
end

-------------------------------------------------
-- Mirroring loop
-------------------------------------------------

local function startMirroring()
	if connection then return end
	
		connection = RunService.RenderStepped:Connect(function()
		for _, pair in ipairs(motorPairs) do
			if pair.worldMotor.Parent and pair.viewportMotor.Parent then
				pair.viewportMotor.Transform = pair.worldMotor.Transform
			end
		end
	end)
end

local function stopMirroring()
	if connection then
		connection:Disconnect()
		connection = nil
	end

	clearMotorPairs()
end

-------------------------------------------------
-- Binding (CALLED BY CONTROLLER)
-------------------------------------------------

local function bind(worldModel: Model, viewportModel: Model)
	stopMirroring()
	collectMotorPairs(worldModel, viewportModel)
	startMirroring()
end

-------------------------------------------------
-- Integration
-------------------------------------------------

function ViewportAnimator.init(hub)
	-- 🔑 Bind EXACTLY when NPC clone is created
	ViewportController.onNPCChanged(function(_, worldModel, viewportModel)
		bind(worldModel, viewportModel)
	end)

	hub:registerResetter(function()
		stopMirroring()
	end)
end

return ViewportAnimator
