local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local ps = player:WaitForChild("PlayerScripts")
local PresentationRoot = ps:WaitForChild("DialoguePresentation")

local DialoguePresentationHub = require(PresentationRoot:WaitForChild("DialoguePresentationHub"))
local CharacterAnimator = require(PresentationRoot.Presenters:WaitForChild("CharacterAnimator"))
local FacePresenter = require(PresentationRoot.Presenters:WaitForChild("FacePresenter"))
local HeadPresenter = require(PresentationRoot.Presenters:WaitForChild("HeadPresenter"))
local ViewportController = require(PresentationRoot.Presenters:WaitForChild("ViewportController"))
local ViewportAnimator = require(PresentationRoot.Presenters:WaitForChild("ViewportAnimator"))
local ViewportFaceSync = require(PresentationRoot.Presenters:WaitForChild("ViewportFaceSync"))

local hub = DialoguePresentationHub.new()

CharacterAnimator.init(hub)
FacePresenter.init(hub)
HeadPresenter.init(hub)
ViewportController.init(hub)
ViewportAnimator.init(hub)
ViewportFaceSync.init(hub)

RunService.RenderStepped:Connect(function()
	hub:update()
end)
