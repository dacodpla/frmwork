-- ViewportFaceSync
-- Mirrors R6 face decals (Head.face) from world models into viewport clones
-- Render-only, no animation or camera logic

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local SpeakerRegistry = require(script.Parent.SpeakerRegistry)
local ViewportController = require(script.Parent.ViewportController)

local player = Players.LocalPlayer

local ViewportFaceSync = {}

-------------------------------------------------
-- Internal state
-------------------------------------------------

-- { worldFace = Decal, viewportFace = Decal }
local facePairs = {}

local connection: RBXScriptConnection? = nil

-------------------------------------------------
-- Utilities
-------------------------------------------------

local function getFaceDecal(model: Model): Decal?
	local head = model:FindFirstChild("Head")
	if not head then return nil end
	return head:FindFirstChild("face")
end

local function collectFacePair(worldModel: Model, viewportModel: Model)
	local worldFace = getFaceDecal(worldModel)
	local viewportFace = getFaceDecal(viewportModel)

	if not worldFace or not viewportFace then
		return
	end

	table.insert(facePairs, {
		worldFace = worldFace,
		viewportFace = viewportFace,
	})
end

-------------------------------------------------
-- Mirroring loop
-------------------------------------------------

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

-------------------------------------------------
-- Hub integration
-------------------------------------------------

function ViewportFaceSync.init(hub)
	-- Rebind faces when speaker changes
	hub:onStepEntered(function(step)
		stopSync()
		if not step.speaker then return end

		local worldModel =
			(step.speaker == "Player")
			and player.Character
			or SpeakerRegistry[step.speaker]

		if not worldModel then return end

		local viewportModel =
			ViewportController.getViewportClone(worldModel)

		if not viewportModel then return end

		collectFacePair(worldModel, viewportModel)
		startSync()
	end)

	-- 🔑 Single reset authority
	hub:registerResetter(function()
		stopSync()
	end)
end

return ViewportFaceSync
