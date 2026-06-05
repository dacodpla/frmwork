local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpeakerRegistry = require(script.Parent.SpeakerRegistry)

local HeadPresenter = {}

local HeadsFolder = ReplicatedStorage:WaitForChild("DynamicHeads")

local headPresets = {}
local originalHeads = {}

local function preloadHeads()
	for _, acc in ipairs(HeadsFolder:GetChildren()) do
		if acc:IsA("Accessory") then
			headPresets[acc.Name] = acc
		end
	end
end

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

local function applyHead(model, headName)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local head = model:FindFirstChild("Head")
	if not humanoid or not head then return end

	if not head:FindFirstChild("FaceCenterAttachment") then
		local att = Instance.new("Attachment")
		att.Name = "FaceCenterAttachment"
		att.Position = Vector3.new(0, 0, 0.6)
		att.Parent = head
	end

	if not originalHeads[model] then
		local existing = findDynamicHead(model)
		if existing then
			originalHeads[model] = existing:Clone()
			existing:Destroy()
		end
	else
		local existing = findDynamicHead(model)
		if existing then existing:Destroy() end
	end

	local preset = headPresets[headName or "default"]
	if not preset then return end
	preset:Clone().Parent = model
end

local function restoreHead(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	local current = findDynamicHead(model)
	if current then current:Destroy() end
	local original = originalHeads[model]
	if original then humanoid:AddAccessory(original:Clone()) end
	originalHeads[model] = nil
end

function HeadPresenter.init(hub)
	preloadHeads()

	hub:onStepEntered(function(step)
		if not step.speaker or not step.present or not step.present.head then return end
		local model = SpeakerRegistry[step.speaker]
		if model then applyHead(model, step.present.head) end
	end)

	hub:registerResetter(function()
		for model in pairs(originalHeads) do restoreHead(model) end
	end)
end

return HeadPresenter
