-- DialogueAreaTriggerAdapter.lua

print("[AreaTrigger] Script started")

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local controller = require(
	player:WaitForChild("PlayerScripts")
		:WaitForChild("DialogueService")
)

-- 🔧 CONFIG
local TRIGGER_TAG = "DialogueTrigger"
local DEBUG = true -- toggle visibility here

-- 🔁 State
local root
local wasInside = {}
local triggered = {}
local triggers = {}

-- 🌐 Remote (optional)
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AreaTriggerRemote")

local function resolveDialogue(dialogueId)
	if type(dialogueId) ~= "string" then
		warn("[AreaTrigger] Invalid dialogueId:", dialogueId)
		return nil
	end

	local folder = ReplicatedStorage:FindFirstChild("Dialogues")
	if not folder then
		warn("[AreaTrigger] Dialogues folder missing")
		return nil
	end

	local module = folder:FindFirstChild(dialogueId)
	if not module or not module:IsA("ModuleScript") then
		warn("[AreaTrigger] Dialogue not found:", dialogueId)
		return nil
	end

	local ok, result = pcall(require, module)
	if not ok then
		warn("[AreaTrigger] Failed to require:", dialogueId, result)
		return nil
	end

	return result
end

-- 🧍 Character handling (respawn-safe)
local function updateCharacter()
	local char = player.Character or player.CharacterAdded:Wait()
	root = char:WaitForChild("HumanoidRootPart")
end

updateCharacter()
player.CharacterAdded:Connect(updateCharacter)

-- 📦 Trigger cache
local function addTrigger(trigger)
	if not trigger:IsA("BasePart") then return end
	triggers[trigger] = true
	
	print("[AreaTrigger] Added trigger:", trigger.Name)
	
	-- 🎨 Debug visualization
	if DEBUG then
		trigger.Transparency = 0.5
		trigger.Color = Color3.fromRGB(255, 0, 0)
		trigger.Material = Enum.Material.SmoothPlastic
	else
		trigger.Transparency = 1
	end

	trigger.CanCollide = false
end

local function removeTrigger(trigger)
	triggers[trigger] = nil
	wasInside[trigger] = nil
	triggered[trigger] = nil
end

-- Initial load
for _, t in ipairs(CollectionService:GetTagged(TRIGGER_TAG)) do
	addTrigger(t)
end

print("[AreaTrigger] Found triggers:", #CollectionService:GetTagged("DialogueTrigger"))

CollectionService:GetInstanceAddedSignal(TRIGGER_TAG):Connect(addTrigger)
CollectionService:GetInstanceRemovedSignal(TRIGGER_TAG):Connect(removeTrigger)

-- 🚀 Main loop
RunService.RenderStepped:Connect(function()
	if not root then return end

	for trigger in pairs(triggers) do
		if not trigger:IsDescendantOf(workspace) then continue end

		local localPos = trigger.CFrame:PointToObjectSpace(root.Position)
		local halfSize = trigger.Size * 0.5

		local isInside =
			math.abs(localPos.X) <= halfSize.X and
			math.abs(localPos.Y) <= halfSize.Y and
			math.abs(localPos.Z) <= halfSize.Z

		-- Reset when exiting
		if not isInside then
			wasInside[trigger] = false
			continue
		end

		-- Enter detection
		if isInside and not wasInside[trigger] then
			wasInside[trigger] = true

			local dialogueId = trigger:GetAttribute("Dialogue")
			local canRepeat = trigger:GetAttribute("CanRepeat") == true

			if not canRepeat and triggered[trigger] then
				continue
			end

			-- 🚫 Prevent overlap
			if controller:isActive() then
				continue
			end

			-- 🔄 Server-side mutation (optional)
			local changeDialogue = trigger:GetAttribute("ChangeDialogue")
			local targetName = trigger:GetAttribute("Target")
			local targetTag = trigger:GetAttribute("TargetTag")

			if changeDialogue and (targetName or targetTag) then
				remote:FireServer({
					newDialogue = changeDialogue,
					target = targetName,
					targetTag = targetTag
				})
			end

			-- 💬 Start dialogue
			if dialogueId then
				local dialogueData = resolveDialogue(dialogueId)
				if not dialogueData then
					continue
				end

				triggered[trigger] = true
				controller:requestStart(dialogueData)
			end
		end
	end
end)