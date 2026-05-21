---- ViewportTransitionPresenter
---- Handles UI enter / exit animations for viewport frames ONLY
---- No model logic, no animation logic, no dialogue control

--local Players = game:GetService("Players")
--local TweenService = game:GetService("TweenService")

--local player = Players.LocalPlayer
--local playerGui = player:WaitForChild("PlayerGui")

---------------------------------------------------
---- Presenter
---------------------------------------------------

--local ViewportTransitionPresenter = {}
--ViewportTransitionPresenter.__index = ViewportTransitionPresenter

---------------------------------------------------
---- Construction
---------------------------------------------------

--function ViewportTransitionPresenter.new()
--	local self = setmetatable({}, ViewportTransitionPresenter)

--	self._gui = playerGui:WaitForChild("DialogueGui")

--	self._vpPlayer = self._gui:WaitForChild("ViewportPlayer")
--	self._vpNPC = self._gui:WaitForChild("ViewportChar")

--	self._activeTweens = {}

--	self:_prime()

--	return self
--end

---------------------------------------------------
---- Initial state
---------------------------------------------------

--function ViewportTransitionPresenter:_prime()
--	-- Start hidden and slightly offscreen
--	self:_setHidden(self._vpPlayer, 1)
--	self:_setHidden(self._vpNPC, -1)
--end

---------------------------------------------------
---- Helpers
---------------------------------------------------

--function ViewportTransitionPresenter:_cancelTweens(vp)
--	if self._activeTweens[vp] then
--		self._activeTweens[vp]:Cancel()
--		self._activeTweens[vp] = nil
--	end
--end

--function ViewportTransitionPresenter:_setHidden(vp: ViewportFrame, direction: number)
--	vp.Visible = false
--	vp.BackgroundTransparency = 1

--	-- Slide direction:
--	--  1  = from right
--	-- -1  = from left
--	vp.Position = UDim2.fromScale(
--		0.5 + (0.25 * direction),
--		vp.Position.Y.Scale
--	)
--end

---------------------------------------------------
---- Enter animation
---------------------------------------------------

--function ViewportTransitionPresenter:_enter(vp: ViewportFrame)
--	self:_cancelTweens(vp)

--	vp.Visible = true

--	local tween = TweenService:Create(
--		vp,
--		TweenInfo.new(
--			0.35,
--			Enum.EasingStyle.Quint,
--			Enum.EasingDirection.Out
--		),
--		{
--			Position = UDim2.fromScale(0.5, vp.Position.Y.Scale),
--			BackgroundTransparency = 1
--		}
--	)

--	self._activeTweens[vp] = tween
--	tween:Play()
--end

---------------------------------------------------
---- Exit animation
---------------------------------------------------

--function ViewportTransitionPresenter:_exit(vp: ViewportFrame, direction: number)
--	self:_cancelTweens(vp)

--	local tween = TweenService:Create(
--		vp,
--		TweenInfo.new(
--			0.25,
--			Enum.EasingStyle.Quad,
--			Enum.EasingDirection.In
--		),
--		{
--			Position = UDim2.fromScale(
--				0.5 + (0.25 * direction),
--				vp.Position.Y.Scale
--			),
--			BackgroundTransparency = 1
--		}
--	)

--	self._activeTweens[vp] = tween

--	tween.Completed:Once(function()
--		vp.Visible = false
--	end)

--	tween:Play()
--end

---------------------------------------------------
---- Hub integration
---------------------------------------------------

--function ViewportTransitionPresenter.init(hub)
--	local self = ViewportTransitionPresenter.new()

--	-- Dialogue lifecycle
--	hub:onDialogueStart(function()
--		self:_enter(self._vpNPC)
--		self:_enter(self._vpPlayer)
--	end)

--	hub:onDialogueEnd(function()
--		self:_exit(self._vpNPC, -1)
--		self:_exit(self._vpPlayer, 1)
--	end)
--end

--return ViewportTransitionPresenter
