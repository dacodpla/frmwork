local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpeakerRegistry = require(script.Parent.SpeakerRegistry)

local FacePresenter = {}

local FacePresetsFolder = ReplicatedStorage:WaitForChild("FacePresets")

local faceTextures = {}
local originalFaces = {}

local function preloadFaces()
	for _, decal in ipairs(FacePresetsFolder:GetChildren()) do
		if decal:IsA("Decal") then
			faceTextures[decal.Name] = decal.Texture
		end
	end
end

local function applyFace(model, faceName)
	local head = model:FindFirstChild("Head")
	if not head then return end
	local old = head:FindFirstChild("face")
	if not old then return end
	if not originalFaces[model] then originalFaces[model] = old.Texture end
	local texture = faceTextures[faceName]
	if not texture then return end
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

function FacePresenter.init(hub)
	preloadFaces()

	hub:onStepEntered(function(step)
		if not step.speaker or not step.present or not step.present.face then return end
		local model = SpeakerRegistry[step.speaker]
		if model then applyFace(model, step.present.face) end
	end)

	hub:registerResetter(function()
		for model in pairs(originalFaces) do restoreFace(model) end
	end)
end

return FacePresenter
