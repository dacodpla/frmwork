local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local SpeakerRegistry = require(script.Parent.SpeakerRegistry)
local ViewportController = require(script.Parent.ViewportController)

local player = Players.LocalPlayer

local ViewportFaceSync = {}

local facePairs = {}
local connection = nil

local function getFaceDecal(model)
	local head = model:FindFirstChild("Head")
	if not head then return nil end
	return head:FindFirstChild("face")
end

local function startSync()
	if connection then return end
	connection = RunService.RenderStepped:Connect(function()
		for _, pair in ipairs(facePairs) do
			if pair.worldFace.Parent and pair.viewportFace.Parent then
				pair.viewportFace.Texture = pair.worldFace.Texture
				pair.viewportFace.Transparency = pair.worldFace.Transparency
				pair.viewportFace.Color3 = pair.worldFace.Color3
			end
		end
	end)
end

local function stopSync()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	table.clear(facePairs)
end

function ViewportFaceSync.init(hub)
	hub:onStepEntered(function(step)
		stopSync()
		if not step.speaker then return end

		local worldModel = step.speaker == "Player"
			and player.Character
			or SpeakerRegistry[step.speaker]

		if not worldModel then return end

		local viewportModel = ViewportController.getViewportClone(worldModel)
		if not viewportModel then return end

		local worldFace = getFaceDecal(worldModel)
		local viewportFace = getFaceDecal(viewportModel)
		if worldFace and viewportFace then
			table.insert(facePairs, { worldFace = worldFace, viewportFace = viewportFace })
			startSync()
		end
	end)

	hub:registerResetter(function() stopSync() end)
end

return ViewportFaceSync
