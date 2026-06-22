local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local DialogueTriggerAdapter = require(ReplicatedStorage:WaitForChild("DialogueTriggerAdapter"))
local controller = require(player:WaitForChild("PlayerScripts"):WaitForChild("DialogueService"))

local bound = {}

local function tryBindPrompt(prompt)
	if bound[prompt] then return end

	local dialogueId = prompt:GetAttribute("Dialogue") or prompt.Parent:GetAttribute("Dialogue")
	if type(dialogueId) ~= "string" then return end

	bound[prompt] = true
	DialogueTriggerAdapter.bind({
		trigger = prompt,
		dialogueId = dialogueId,
		controller = controller,
		context = { source = prompt.Parent },
	})
end

for _, inst in ipairs(Workspace:GetDescendants()) do
	if inst:IsA("ProximityPrompt") then tryBindPrompt(inst) end
end

Workspace.DescendantAdded:Connect(function(inst)
	if inst:IsA("ProximityPrompt") then tryBindPrompt(inst) end
end)
