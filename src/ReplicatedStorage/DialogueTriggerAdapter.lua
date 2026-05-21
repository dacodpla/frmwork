-- DialogueTriggerAdapter v0
-- Thin client-side adapter between world triggers and DialogueController

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DialogueTriggerAdapter = {}

local DIALOGUE_FOLDER_PATH = {
	"Dialogues" -- ReplicatedStorage/Dialogues/*
}

-- Utility: resolve dialogue ModuleScript by ID
local function resolveDialogue(dialogueId)
	local current = ReplicatedStorage
	for _, segment in ipairs(DIALOGUE_FOLDER_PATH) do
		current = current:FindFirstChild(segment)
		if not current then
			return nil
		end
	end

	local module = current:FindFirstChild(dialogueId)
	if not module or not module:IsA("ModuleScript") then
		return nil
	end

	local ok, result = pcall(require, module)
	if not ok then
		warn("[DialogueTriggerAdapter] Failed to require dialogue:", dialogueId, result)
		return nil
	end

	return result
end

-- Internal: attempt to start dialogue safely
local function tryStart(controller, dialogueId, context)
	-- Do not interrupt active dialogue
	if controller:isActive() then
		return
	end

	-- One-time dialogue guard
	local completionFlag = dialogueId .. "Completed"
	if controller.hasFlag and controller:hasFlag(completionFlag) then
		return
	end

	local dialogueData = resolveDialogue(dialogueId)
	if not dialogueData then
		warn("[DialogueTriggerAdapter] Dialogue not found or invalid:", dialogueId)
		return
	end

	controller:requestStart(dialogueData, context)
end


-- Public API
function DialogueTriggerAdapter.bind(config)
	assert(type(config) == "table", "[DialogueTriggerAdapter] config table required")

	local trigger = config.trigger
	local dialogueId = config.dialogueId
	local controller = config.controller
	local context = config.context

	assert(typeof(trigger) == "Instance", "[DialogueTriggerAdapter] trigger must be Instance")
	assert(type(dialogueId) == "string", "[DialogueTriggerAdapter] dialogueId must be string")
	assert(type(controller) == "table" and controller.requestStart, "[DialogueTriggerAdapter] invalid controller")

	-- Normalize context
	if context ~= nil and type(context) ~= "table" then
		warn("[DialogueTriggerAdapter] context must be table if provided")
		context = nil
	end

	-- ProximityPrompt
	if trigger:IsA("ProximityPrompt") then
		trigger.Triggered:Connect(function()
			tryStart(controller, dialogueId, context)
		end)
		return
	end

	-- ClickDetector
	if trigger:IsA("ClickDetector") then
		trigger.MouseClick:Connect(function()
			tryStart(controller, dialogueId, context)
		end)
		return
	end

	-- GuiButton
	if trigger:IsA("GuiButton") then
		trigger.Activated:Connect(function()
			tryStart(controller, dialogueId, context)
		end)
		return
	end

	warn(
		"[DialogueTriggerAdapter] Unsupported trigger type:",
		trigger.ClassName
	)
end

return DialogueTriggerAdapter
