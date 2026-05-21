-- Minimal Dialogue UI v0 (Animated Patch – Pass 2)
-- Pure presentation layer, poll-based

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local controller = require(
	player:WaitForChild("PlayerScripts")
		:WaitForChild("DialogueService")
)

local DialoguePresentationHub = require(
	player:WaitForChild("PlayerScripts")
		:WaitForChild("DialoguePresentation")
		:WaitForChild("DialoguePresentationHub")
)

local TypewriterPresenter = require(
	player:WaitForChild("PlayerScripts")
		:WaitForChild("DialoguePresentation")
		:WaitForChild("Presenters")
		:WaitForChild("TypewriterPresenter")
)

-- UI references
local gui = script.Parent
local root = gui:WaitForChild("Root")

local speakerLabel = root:WaitForChild("SpeakerLabel")
local dialogueLabel = root:WaitForChild("DialogueLabel")
local choicesFrame = root:WaitForChild("ChoicesFrame")
local choiceTemplate = choicesFrame:WaitForChild("ChoiceButtonTemplate")

local barUp = gui:WaitForChild("BarUp")
local barDown = gui:WaitForChild("BarDown")

----------------------------------------------------------------
-- Animation config
----------------------------------------------------------------

local UI_TWEEN = TweenInfo.new(
	0.45,
	Enum.EasingStyle.Back,
	Enum.EasingDirection.Out
)

local BAR_TWEEN = TweenInfo.new(
	0.4,
	Enum.EasingStyle.Quint,
	Enum.EasingDirection.Out
)

-- Smooth intro/outro tweens
local INTRO_TWEEN = TweenInfo.new(
	0.5,
	Enum.EasingStyle.Back,
	Enum.EasingDirection.Out
)

local OUTRO_TWEEN = TweenInfo.new(
	0.3,
	Enum.EasingStyle.Back,
	Enum.EasingDirection.In
)

local CHOICE_STAGGER = 0.07
local CHOICE_SLIDE_OFFSET = 24

----------------------------------------------------------------
-- Cached positions (from you)
----------------------------------------------------------------

local BAR_UP_ON = UDim2.new(-0.007, 0, -0.394, 0)
local BAR_DOWN_ON = UDim2.new(-0.222, 0, 0.873, 0)

local BAR_UP_OFF = BAR_UP_ON + UDim2.new(0, 0, -0.3, 0)
local BAR_DOWN_OFF = BAR_DOWN_ON + UDim2.new(0, 0, 0.3, 0)

----------------------------------------------------------------
-- Store original positions/sizes for smooth intro/outro
----------------------------------------------------------------

local rootOriginalPosition = root.Position
local rootOriginalSize = root.Size
local rootOriginalAnchorPoint = root.AnchorPoint

----------------------------------------------------------------
-- Initial state
----------------------------------------------------------------

root.Visible = false
choicesFrame.Visible = false

barUp.Visible = true
barDown.Visible = true
barUp.Position = BAR_UP_OFF
barDown.Position = BAR_DOWN_OFF

----------------------------------------------------------------
-- State tracking
----------------------------------------------------------------

local currentStep = nil
local lastRenderedStep = nil
local lastTextStep = nil
local lastRenderedText = nil

local uiVisible = false

local uiPhase = "idle"

local ADVANCE_COOLDOWN = 0.5 -- seconds (tweakable)
local lastAdvanceTime = 0

----------------------------------------------------------------
-- Presentation Hub + Presenters
----------------------------------------------------------------

local hub = DialoguePresentationHub.new()

local typewriterPresenter = TypewriterPresenter.new({
	dialogueLabel = dialogueLabel,
	defaultSpeed = 0.02
})

-- Subscribe presenter to step events
hub:onStepEntered(function(step)
	typewriterPresenter:onStepEntered(step)
end)

-- Register presenter reset
hub:registerResetter(function()
	typewriterPresenter:reset()
end)

----------------------------------------------------------------
-- Utilities
----------------------------------------------------------------

local function tween(instance, info, props)
	local t = TweenService:Create(instance, info, props)
	t:Play()
	return t
end

local function clearChoices()
	for _, child in ipairs(choicesFrame:GetChildren()) do
		if child:IsA("TextButton") and child ~= choiceTemplate then
			child:Destroy()
		end
	end
end

----------------------------------------------------------------
-- UI visibility (SMOOTH INTRO/OUTRO!)
----------------------------------------------------------------

local function showUI()
	if uiVisible then return end
	uiVisible = true

	root.Visible = true

	-- Start from center, small
	root.Size = UDim2.new(0, 0, 0, 0)
	root.Position = UDim2.new(0.5, 0, 0.5, 0)
	root.AnchorPoint = Vector2.new(0.5, 0.5)

	-- Bars slide in
	tween(barUp, BAR_TWEEN, { Position = BAR_UP_ON })
	tween(barDown, BAR_TWEEN, { Position = BAR_DOWN_ON })

	-- Root grows to original position/size with smooth back easing
	tween(root, INTRO_TWEEN, { 
		Size = rootOriginalSize,
		Position = rootOriginalPosition,
		AnchorPoint = rootOriginalAnchorPoint
	})
end

local function hideUI()
	if not uiVisible then return end
	uiVisible = false

	-- Bars slide out
	tween(barUp, BAR_TWEEN, { Position = BAR_UP_OFF })
	tween(barDown, BAR_TWEEN, { Position = BAR_DOWN_OFF })

	-- Root shrinks to center with smooth back easing
	tween(root, OUTRO_TWEEN, {
		Size = UDim2.new(0, 0, 0, 0),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5)
	})
end

----------------------------------------------------------------
-- Render step
----------------------------------------------------------------

local function renderStep(step)
	if not step then
		root.Visible = false
		lastRenderedStep = nil
		hideUI()
		return
	end

	if lastRenderedStep == step then
		return
	end

	lastRenderedStep = step
	showUI()

	-- Track last text step
	if step.text then
		lastTextStep = step
	end

	-- Speaker + text
	if lastTextStep then
		if lastTextStep.speaker then
			speakerLabel.Text = lastTextStep.speaker
			speakerLabel.Visible = true
		else
			speakerLabel.Visible = false
		end

		dialogueLabel.Visible = true

		if lastRenderedText ~= lastTextStep.text then
			lastRenderedText = lastTextStep.text
			uiPhase = "waiting"
		end

	else
		speakerLabel.Visible = false
		dialogueLabel.Visible = false
	end

	-- Choices
	if step.choices then
		uiPhase = "choices"
		choicesFrame.Visible = true
		clearChoices()

		for index, choice in ipairs(step.choices) do
			local button = choiceTemplate:Clone()
			button.Visible = true
			button.Text = choice.text
			button.LayoutOrder = index
			button.Parent = choicesFrame

			local originalPos = button.Position
			local startPos = originalPos + UDim2.fromOffset(0, CHOICE_SLIDE_OFFSET)
			button.Position = startPos
			button.BackgroundTransparency = 1
			button.TextTransparency = 1

			button.MouseButton1Click:Connect(function()
				if uiPhase ~= "choices" then return end
				uiPhase = "waiting"

				local exitTween = TweenInfo.new(
					0.2,
					Enum.EasingStyle.Back,
					Enum.EasingDirection.In
				)

				tween(button, exitTween, {
					Position = originalPos - UDim2.fromOffset(0, CHOICE_SLIDE_OFFSET),
					BackgroundTransparency = 1,
					TextTransparency = 1
				})

				task.wait(0.1)
				controller:advance(index)
			end)

			task.delay((index - 1) * CHOICE_STAGGER, function()
				if uiPhase ~= "choices" then return end
				tween(button, UI_TWEEN, {
					Position = originalPos,
					BackgroundTransparency = 0,
					TextTransparency = 0
				})
			end)
		end
	else
		if uiPhase == "choices" then
			uiPhase = "waiting"
		end

		for _, child in ipairs(choicesFrame:GetChildren()) do
			if child:IsA("TextButton") and child ~= choiceTemplate then
				local exitTween = TweenInfo.new(
					0.25,
					Enum.EasingStyle.Back,
					Enum.EasingDirection.In
				)
				tween(child, exitTween, {
					Position = child.Position - UDim2.fromOffset(0, CHOICE_SLIDE_OFFSET),
					BackgroundTransparency = 1,
					TextTransparency = 1
				})
			end
		end

		task.delay(0.3, function()
			choicesFrame.Visible = false
			clearChoices()
		end)
	end
end

----------------------------------------------------------------
-- Input
----------------------------------------------------------------

dialogueLabel.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
		return
	end

	local now = os.clock()

	-- Skip typing always allowed
	if typewriterPresenter:isTyping() then
		typewriterPresenter:skip()
		return
	end

	-- Hard debounce for advancing steps
	if now - lastAdvanceTime < ADVANCE_COOLDOWN then
		return
	end

	lastAdvanceTime = now
	controller:advance()
end)


----------------------------------------------------------------
-- Poll loop (unchanged model)
----------------------------------------------------------------

task.spawn(function()
	while true do
		hub:update()

		if controller:isActive() then
			currentStep = controller:peek()
			renderStep(currentStep)

			---- 🔑 Pull visible text from presenter
			--dialogueLabel.Text = typewriterPresenter:getVisibleText()

		else
			if uiVisible then
				hideUI()
				-- Wait for outro animation to complete before hiding
				task.wait(OUTRO_TWEEN.Time)
				root.Visible = false
			end
			lastRenderedStep = nil
			lastRenderedText = nil
		end

		task.wait(0.05)
	end
end)



-- EXAMPLE START (for testing only)
-- Remove this later; triggers normally start dialogue
-- TEMP: auto-start test dialogue
--local ReplicatedStorage = game:GetService("ReplicatedStorage")

--task.delay(0.5, function()
--	local testDialogue = require(
--		ReplicatedStorage
--			:WaitForChild("Dialogues")
--			:WaitForChild("TestDialogue")
--	)

--	controller:requestStart(testDialogue)
--end)