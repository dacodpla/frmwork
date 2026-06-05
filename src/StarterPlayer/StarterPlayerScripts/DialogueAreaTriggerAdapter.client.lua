local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local controller = require(player:WaitForChild("PlayerScripts"):WaitForChild("DialogueService"))

local TRIGGER_TAG = "DialogueTrigger"
local DEBUG = true

print("[AreaTrigger] Script started")

local root = nil
local wasInside = {}
local triggered = {}
local triggers = {}

local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AreaTriggerRemote")

local function resolveDialogue(dialogueId)
	if type(dialogueId) ~= "string" then return nil end
	local folder = ReplicatedStorage:FindFirstChild("Dialogues")
	if not folder then return nil end
	local module = folder:FindFirstChild(dialogueId)
	if not module or not module:IsA("ModuleScript") then return nil end
	local ok, result = pcall(require, module)
	return ok and result or nil
end

local function updateCharacter()
	local char = player.Character or player.CharacterAdded:Wait()
	root = char:WaitForChild("HumanoidRootPart")
end

updateCharacter()
player.CharacterAdded:Connect(updateCharacter)

local function addTrigger(trigger)
	if not trigger:IsA("BasePart") then return end
	triggers[trigger] = true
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

for _, t in ipairs(CollectionService:GetTagged(TRIGGER_TAG)) do addTrigger(t) end

CollectionService:GetInstanceAddedSignal(TRIGGER_TAG):Connect(addTrigger)
CollectionService:GetInstanceRemovedSignal(TRIGGER_TAG):Connect(removeTrigger)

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

		if not isInside then
			wasInside[trigger] = false
			continue
		end

		if wasInside[trigger] then continue end
		wasInside[trigger] = true

		local dialogueId = trigger:GetAttribute("Dialogue")
		local canRepeat = trigger:GetAttribute("CanRepeat") == true

		if not canRepeat and triggered[trigger] then continue end
		if controller:isActive() then continue end

		local changeDialogue = trigger:GetAttribute("ChangeDialogue")
		local targetName = trigger:GetAttribute("Target")
		local targetTag = trigger:GetAttribute("TargetTag")

		if changeDialogue and (targetName or targetTag) then
			remote:FireServer({ newDialogue = changeDialogue, target = targetName, targetTag = targetTag })
		end

		if dialogueId then
			local dialogueData = resolveDialogue(dialogueId)
			if not dialogueData then continue end
			triggered[trigger] = true
			if DEBUG then print("[AreaTrigger] Firing dialogue:", dialogueId) end
			controller:requestStart(dialogueData)
		end
	end
end)
