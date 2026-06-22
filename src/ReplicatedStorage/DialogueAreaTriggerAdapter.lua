-- DialogueAreaTriggerAdapter.lua

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayerScripts = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")

local player = Players.LocalPlayer

-- 🔗 Your controller (adjust path if needed)
local DialogueController = require(
	player:WaitForChild("StarterPlayerScripts"):WaitForChild("DialogueController")
)

local controller = DialogueController

-- 🔧 CONFIG
local TRIGGER_TAG = "DialogueTrigger"
local DEBUG = false -- toggle visibility here

-- 🔁 State
local root
local wasInside = {}
local triggered = {}
local triggers = {}

-- 🌐 Remote (optional)
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AreaTriggerRemote")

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

	-- 🎨 Debug visualization
	if DEBUG then
		trigger.Transparency = 0.5
		trigger.Color = Color3.fromRGB(255, 170, 0)
		trigger.Material = Enum.Material.ForceField
	end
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
				triggered[trigger] = true
				controller:requestStart(dialogueId)
			end
		end
	end
end)