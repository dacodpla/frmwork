-- FacePresenter
-- Dialogue-aware face override system with preload + restore

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FacePresenter = {}

-------------------------------------------------
-- Assets
-------------------------------------------------

local FacePresetsFolder = ReplicatedStorage:WaitForChild("FacePresets")

-- [faceName] = textureId
local faceTextures = {}

-------------------------------------------------
-- State
-------------------------------------------------

-- [Model] = originalTexture
local originalFaces = {}

-------------------------------------------------
-- Preload
-------------------------------------------------

local function preloadFaces()
	for _, decal in ipairs(FacePresetsFolder:GetChildren()) do
		if decal:IsA("Decal") then
			faceTextures[decal.Name] = decal.Texture
		end
	end
end

-------------------------------------------------
-- Utilities
-------------------------------------------------

local function getFaceDecal(model)
	local head = model:FindFirstChild("Head")
	if not head then return nil end

	return head:FindFirstChild("face")
end

-------------------------------------------------
-- Apply / Restore
-------------------------------------------------

local function applyFace(model, faceName)
	local head = model:FindFirstChild("Head")
	if not head then return end

	local old = head:FindFirstChild("face")
	if not old then return end

	if not originalFaces[model] then
		originalFaces[model] = old.Texture
	end

	local texture = faceTextures[faceName]
	if not texture then return end

	-- 🔥 FORCE INVALIDATION
	local new = old:Clone()
	new.Texture = texture
	new.Parent = head
	old:Destroy()
end


local function restoreFace(model)
	local head = model:FindFirstChild("Head")
	if not head then return end

	local old = head:FindFirstChild("face")
	local original = originalFaces[model]
	if not old or not original then return end

	local new = old:Clone()
	new.Texture = original
	new.Parent = head
	old:Destroy()

	originalFaces[model] = nil
end


-------------------------------------------------
-- Public API
-------------------------------------------------

function FacePresenter.init(hub)
	preloadFaces()

	hub:onStepEntered(function(step)
		if not step.speaker then return end
		if not step.present or not step.present.face then return end

		local SpeakerRegistry = require(script.Parent.SpeakerRegistry)

		local model = SpeakerRegistry[step.speaker]
		if not model then return end

		applyFace(model, step.present.face)
	end)

	hub:registerResetter(function()
		for model, _ in pairs(originalFaces) do
			restoreFace(model)
		end
	end)
end

return FacePresenter
