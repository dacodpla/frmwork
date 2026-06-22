local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local ViewportTransitionPresenter = {}
ViewportTransitionPresenter.__index = ViewportTransitionPresenter

local DIM_INFO = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)

local BRIGHT = { Ambient = Color3.fromRGB(178, 178, 178), LightColor = Color3.new(1, 1, 1) }
local DIM    = { Ambient = Color3.fromRGB(35, 35, 35),    LightColor = Color3.fromRGB(35, 35, 35) }

function ViewportTransitionPresenter.new()
	local self = setmetatable({}, ViewportTransitionPresenter)
	self._gui      = playerGui:WaitForChild("DialogueGui")
	self._vpPlayer = self._gui:WaitForChild("ViewportPlayer")
	self._vpNPC    = self._gui:WaitForChild("ViewportChar")
	return self
end

function ViewportTransitionPresenter:_setFocus(isPlayer)
	local activeVp   = isPlayer and self._vpPlayer or self._vpNPC
	local inactiveVp = isPlayer and self._vpNPC    or self._vpPlayer
	TweenService:Create(activeVp,   DIM_INFO, BRIGHT):Play()
	TweenService:Create(inactiveVp, DIM_INFO, DIM   ):Play()
end

function ViewportTransitionPresenter.init(hub)
	local self = ViewportTransitionPresenter.new()

	hub:onStepEntered(function(step)
		if step.speaker then
			self:_setFocus(step.speaker == "Player")
		end
	end)

	hub:registerResetter(function()
		self._vpNPC.Ambient       = BRIGHT.Ambient
		self._vpNPC.LightColor    = BRIGHT.LightColor
		self._vpPlayer.Ambient    = BRIGHT.Ambient
		self._vpPlayer.LightColor = BRIGHT.LightColor
	end)
end

return ViewportTransitionPresenter
