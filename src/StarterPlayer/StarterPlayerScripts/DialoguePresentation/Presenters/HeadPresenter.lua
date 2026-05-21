-- HeadPresenter
-- Dialogue-aware dynamic head override system with preload + restore

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeadPresenter = {}

-------------------------------------------------
-- Assets
-------------------------------------------------

local HeadsFolder = ReplicatedStorage:WaitForChild("DynamicHeads")

-- [headName] = Accessory
local headPresets = {}

-------------------------------------------------
-- State
-------------------------------------------------

-- [Model] = originalAccessory (cloned)
local originalHeads = {}

-------------------------------------------------
-- Preload
-------------------------------------------------

local function preloadHeads()
	for _, acc in ipairs(HeadsFolder:GetChildren()) do
		if acc:IsA("Accessory") then
			headPresets[acc.Name] = acc
		end
	end
end

-------------------------------------------------
-- Utilities
-------------------------------------------------

local function findDynamicHead(model)
	for _, acc in ipairs(model:GetChildren()) do
		if acc:IsA("Accessory") and acc:FindFirstChild("Handle") then
			if acc.Handle:FindFirstChild("FaceCenterAttachment") then
				return acc
			end
		end
	end
	return nil
end

-------------------------------------------------
-- Apply / Restore
-------------------------------------------------

local function applyHead(model, headName)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local head = model:FindFirstChild("Head")
	if not humanoid or not head then return end

	-- Ensure attachment exists
	if not head:FindFirstChild("FaceCenterAttachment") then
		local att = Instance.new("Attachment")
		att.Name = "FaceCenterAttachment"
		att.Position = Vector3.new(0, 0, 0.6)
		att.Parent = head
	end

	-- Save original
	if not originalHeads[model] then
		local existing = findDynamicHead(model)
		if existing then
			originalHeads[model] = existing:Clone()
			existing:Destroy()
		end
	else
		local existing = findDynamicHead(model)
		if existing then
			existing:Destroy()
		end
	end

	local preset = headPresets[headName or "default"]
	if not preset then return end

	local clone = preset:Clone()
	clone.Parent = model
end

local function restoreHead(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	local current = findDynamicHead(model)
	if current then
		current:Destroy()
	end

	local original = originalHeads[model]
	if original then
		humanoid:AddAccessory(original:Clone())
	end

	originalHeads[model] = nil
end

-------------------------------------------------
-- Public API
-------------------------------------------------

function HeadPresenter.init(hub)
	preloadHeads()

	hub:onStepEntered(function(step)
		if not step.speaker then return end
		if not step.present or not step.present.head then return end

		local SpeakerRegistry = require(script.Parent.SpeakerRegistry)

		local model = SpeakerRegistry[step.speaker]
		if not model then return end


		applyHead(model, step.present.head)
	end)

	hub:registerResetter(function()
		for model, _ in pairs(originalHeads) do
			restoreHead(model)
		end
	end)
end

return HeadPresenter
