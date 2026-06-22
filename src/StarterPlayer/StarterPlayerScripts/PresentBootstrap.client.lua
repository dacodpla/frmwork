local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local ps = player:WaitForChild("PlayerScripts")
local PresentationRoot = ps:WaitForChild("DialoguePresentation")

local DialoguePresentationHub = require(PresentationRoot:WaitForChild("DialoguePresentationHub"))

local hub = DialoguePresentationHub.new()

for _, module in ipairs(PresentationRoot.Presenters:GetChildren()) do
	if module:IsA("ModuleScript") then
		local ok, presenter = pcall(require, module)
		if ok and type(presenter.init) == "function" then
			presenter.init(hub)
		elseif not ok then
			warn("[PresentBootstrap] Failed to load presenter '" .. module.Name .. "': " .. tostring(presenter))
		end
	end
end

RunService.RenderStepped:Connect(function()
	hub:update()
end)
