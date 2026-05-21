-- DialoguePresentationBootstrap
-- Wires dialogue presentation systems together

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local ps = player:WaitForChild("PlayerScripts")

local PresentationRoot = ps:WaitForChild("DialoguePresentation")

local DialoguePresentationHub = require(
	PresentationRoot:WaitForChild("DialoguePresentationHub")
)

local CharacterAnimator = require(
	PresentationRoot.Presenters:WaitForChild("CharacterAnimator")
)

local FacePresenter = require(
	PresentationRoot.Presenters:WaitForChild("FacePresenter")
)

local HeadPresenter = require(
	PresentationRoot.Presenters:WaitForChild("HeadPresenter")
)

local ViewportController = require(
	PresentationRoot.Presenters:WaitForChild("ViewportController")
)

local ViewportAnimator = require(
	PresentationRoot.Presenters:WaitForChild("ViewportAnimator")
)

--local ViewportTransitionPresenter = require(
--	PresentationRoot.Presenters:WaitForChild("ViewportTransitionPresenter")
--)

local ViewportFaceSync = require(
	PresentationRoot.Presenters:WaitForChild("ViewportFaceSync")
)

-- Create hub
local hub = DialoguePresentationHub.new()

-- Register presenters
CharacterAnimator.init(hub)
FacePresenter.init(hub)
HeadPresenter.init(hub)
ViewportController.init(hub)
ViewportAnimator.init(hub)
--ViewportTransitionPresenter.init(hub)
ViewportFaceSync.init(hub)

-- Drive hub updates
RunService.RenderStepped:Connect(function()
	hub:update()
end)
