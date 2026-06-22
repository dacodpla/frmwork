local RunService = game:GetService("RunService")

local ViewportController = require(script.Parent.ViewportController)

local ViewportAnimator = {}

local motorPairs = {}
local connection = nil

local npcSources    = nil
local playerSources = nil

local function collectMotorPairs(worldModel, viewportModel)
	for _, worldMotor in ipairs(worldModel:GetDescendants()) do
		if worldMotor:IsA("Motor6D") then
			local viewportMotor = viewportModel:FindFirstChild(worldMotor.Name, true)
			if viewportMotor and viewportMotor:IsA("Motor6D") then
				table.insert(motorPairs, { worldMotor = worldMotor, viewportMotor = viewportMotor })
			end
		end
	end
end

local function rebuild()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	table.clear(motorPairs)
	if npcSources    then collectMotorPairs(npcSources[1],    npcSources[2])    end
	if playerSources then collectMotorPairs(playerSources[1], playerSources[2]) end
	if #motorPairs == 0 then return end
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
	npcSources    = nil
	playerSources = nil
end

function ViewportAnimator.init(hub)
	ViewportController.onNPCChanged(function(_, worldModel, viewportModel)
		npcSources = { worldModel, viewportModel }
		rebuild()
	end)

	ViewportController.onPlayerChanged(function(worldModel, viewportModel)
		playerSources = { worldModel, viewportModel }
		rebuild()
	end)

	hub:registerResetter(function() stopMirroring() end)
end

return ViewportAnimator
