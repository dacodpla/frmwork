-- DialogueService
-- Single shared DialogueController instance

local Players = game:GetService("Players")
local player = Players.LocalPlayer

local DialogueController = require(
	player:WaitForChild("PlayerScripts")
		:WaitForChild("DialogueController")
)

local controller = DialogueController.new()

return controller
