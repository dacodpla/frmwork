---- TriggerTest.client.lua
---- Minimal test glue for DialogueTriggerAdapter v0

--local Players = game:GetService("Players")
--local ReplicatedStorage = game:GetService("ReplicatedStorage")

--local player = Players.LocalPlayer

---- Use EXISTING DialogueService (no refactor)
--local controller = require(
--	player:WaitForChild("PlayerScripts")
--		:WaitForChild("DialogueService")
--)

--local DialogueTriggerAdapter = require(
--	ReplicatedStorage
--		:WaitForChild("DialogueTriggerAdapter")
--)

---- Get the ProximityPrompt
--local npc = workspace:WaitForChild("NPC_Part")
--local prompt = npc:WaitForChild("ProximityPrompt")

--DialogueTriggerAdapter.bind({
--	trigger = prompt,
--	dialogueId = "FlagTestDialogue",
--	controller = controller,
--	context = {
--		source = "NPC_Part",
--		triggerType = "ProximityPrompt"
--	}
--})

--print("Trigger bound")
