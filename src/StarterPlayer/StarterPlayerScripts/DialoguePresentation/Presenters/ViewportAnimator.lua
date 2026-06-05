local RunService = game:GetService("RunService")

local ViewportController = require(script.Parent.ViewportController)

local ViewportAnimator = {}

local motorPairs = {}
local connection = nil

local function collectMotorPairs(worldModel, viewportModel)
	table.clear(motorPairs)
	for _, worldMotor in ipairs(worldModel:GetDescendants()) do
		if worldMotor:IsA("Motor6D") then
			local viewportMotor = viewportModel:FindFirstChild(worldMotor.Name, true)
			if viewportMotor and viewportMotor:IsA("Motor6D") then
				table.insert(motorPairs, { worldMotor = worldMotor, viewportMotor = viewportMotor })
			end
		end
	end
end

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
	table.clear(motorPairs)
end

function ViewportAnimator.init(hub)
	ViewportController.onNPCChanged(function(_, worldModel, viewportModel)
		stopMirroring()
		collectMotorPairs(worldModel, viewportModel)
		startMirroring()
	end)

	hub:registerResetter(function() stopMirroring() end)
end

return ViewportAnimator
