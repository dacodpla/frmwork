local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService      = game:GetService("SoundService")

local DialogueRunner = require(ReplicatedStorage:WaitForChild("DialogueRunner"))
local SFXFolder      = ReplicatedStorage:WaitForChild("SFX")

local M = {}

function M.init(_hub)
	DialogueRunner.registerStepHandler("sfx", function(_runner, step)
		local name     = step.sfx
		local template = SFXFolder:FindFirstChild(name)
		if not template or not template:IsA("Sound") then
			warn("[SFXPresenter] Sound not found in ReplicatedStorage/SFX: " .. tostring(name))
			return
		end
		local sound = template:Clone()
		sound.Parent = SoundService
		sound:Play()
		sound.Ended:Connect(function()
			sound:Destroy()
		end)
	end)
end

return M
