local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DialogueTriggerAdapter = {}

local function resolveDialogue(dialogueId)
	local folder = ReplicatedStorage:FindFirstChild("Dialogues")
	if not folder then return nil end
	local module = folder:FindFirstChild(dialogueId)
	if not module or not module:IsA("ModuleScript") then return nil end
	local ok, result = pcall(require, module)
	if not ok then
		warn("[DialogueTriggerAdapter] Failed to require dialogue:", dialogueId, result)
		return nil
	end
	return result
end

local function tryStart(controller, dialogueId)
	if controller:isActive() then return end

	local completionFlag = dialogueId .. "Completed"
	if controller.hasFlag and controller:hasFlag(completionFlag) then return end

	local dialogueData = resolveDialogue(dialogueId)
	if not dialogueData then
		warn("[DialogueTriggerAdapter] Dialogue not found:", dialogueId)
		return
	end

	controller:requestStart(dialogueData)
end

function DialogueTriggerAdapter.bind(config)
	assert(type(config) == "table", "[DialogueTriggerAdapter] config table required")

	local trigger = config.trigger
	local dialogueId = config.dialogueId
	local controller = config.controller

	assert(typeof(trigger) == "Instance", "[DialogueTriggerAdapter] trigger must be Instance")
	assert(type(dialogueId) == "string", "[DialogueTriggerAdapter] dialogueId must be string")
	assert(type(controller) == "table" and controller.requestStart, "[DialogueTriggerAdapter] invalid controller")

	if trigger:IsA("ProximityPrompt") then
		trigger.Triggered:Connect(function() tryStart(controller, dialogueId) end)
	elseif trigger:IsA("ClickDetector") then
		trigger.MouseClick:Connect(function() tryStart(controller, dialogueId) end)
	elseif trigger:IsA("GuiButton") then
		trigger.Activated:Connect(function() tryStart(controller, dialogueId) end)
	else
		warn("[DialogueTriggerAdapter] Unsupported trigger type:", trigger.ClassName)
	end
end

return DialogueTriggerAdapter
