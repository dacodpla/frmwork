local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local controller = require(
	player:WaitForChild("PlayerScripts"):WaitForChild("DialogueService")
)

local FlagClient = require(ReplicatedStorage:WaitForChild("Systems"):WaitForChild("FlagClient"))
local ConditionEvaluator = require(ReplicatedStorage:WaitForChild("ConditionEvaluator"))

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

local gui = script.Parent
local root = gui:WaitForChild("Root")
local speakerLabel = root:WaitForChild("SpeakerLabel")
local dialogueLabel = root:WaitForChild("DialogueLabel")
local choicesFrame = root:WaitForChild("ChoicesFrame")
local choiceTemplate = choicesFrame:WaitForChild("ChoiceButtonTemplate")
local barUp = gui:WaitForChild("BarUp")
local barDown = gui:WaitForChild("BarDown")

local UI_TWEEN = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local BAR_TWEEN = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local INTRO_TWEEN = TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local OUTRO_TWEEN = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In)

local CHOICE_STAGGER = 0.07
local CHOICE_SLIDE_OFFSET = 24
local ADVANCE_COOLDOWN = 0.5

local BAR_UP_ON = UDim2.new(-0.007, 0, -0.394, 0)
local BAR_DOWN_ON = UDim2.new(-0.222, 0, 0.873, 0)
local BAR_UP_OFF = BAR_UP_ON + UDim2.new(0, 0, -0.3, 0)
local BAR_DOWN_OFF = BAR_DOWN_ON + UDim2.new(0, 0, 0.3, 0)

local rootOriginalPosition = root.Position
local rootOriginalSize = root.Size
local rootOriginalAnchorPoint = root.AnchorPoint

root.Visible = false
choicesFrame.Visible = false
barUp.Visible = true
barDown.Visible = true
barUp.Position = BAR_UP_OFF
barDown.Position = BAR_DOWN_OFF

local currentStep = nil
local lastRenderedStep = nil
local lastTextStep = nil
local lastRenderedText = nil
local uiVisible = false
local uiPhase = "idle"
local lastAdvanceTime = 0

local hub = DialoguePresentationHub.new()

local typewriterPresenter = TypewriterPresenter.new({
	dialogueLabel = dialogueLabel,
	defaultSpeed = 0.02,
})

hub:onStepEntered(function(step) typewriterPresenter:onStepEntered(step) end)
hub:registerResetter(function() typewriterPresenter:reset() end)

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

local function showUI()
	if uiVisible then return end
	uiVisible = true
	root.Visible = true
	root.Size = UDim2.new(0, 0, 0, 0)
	root.Position = UDim2.new(0.5, 0, 0.5, 0)
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	tween(barUp, BAR_TWEEN, { Position = BAR_UP_ON })
	tween(barDown, BAR_TWEEN, { Position = BAR_DOWN_ON })
	tween(root, INTRO_TWEEN, {
		Size = rootOriginalSize,
		Position = rootOriginalPosition,
		AnchorPoint = rootOriginalAnchorPoint,
	})
end

local function hideUI()
	if not uiVisible then return end
	uiVisible = false
	speakerLabel.Visible = false
	dialogueLabel.Visible = false
	tween(barUp, BAR_TWEEN, { Position = BAR_UP_OFF })
	tween(barDown, BAR_TWEEN, { Position = BAR_DOWN_OFF })
	local outro = tween(root, OUTRO_TWEEN, {
		Size = UDim2.new(0, 0, 0, 0),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
	})
	outro.Completed:Connect(function()
		if not uiVisible then
			root.Visible = false
		end
	end)
end

local function isEffectStep(step)
	return (step.effect or step.timeskip) and not step.text and not step.choices
end

local function renderStep(step)
	if not step then
		hideUI()
		lastRenderedStep = nil
		root.Visible = false
		return
	end

	if lastRenderedStep == step then return end
	lastRenderedStep = step

	if isEffectStep(step) then
		uiPhase = "effect"
		hideUI()
		return
	end
	showUI()

	if step.text then lastTextStep = step end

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

	if step.choices then
		uiPhase = "choices"
		choicesFrame.Visible = true
		clearChoices()

		local function choiceVisible(choice)
			if not choice.condition then return true end
			return ConditionEvaluator.evalMap(choice.condition, function(key)
				return FlagClient:Get(key)
			end)
		end

		-- Use original index so runner receives the correct choice position.
		local visibleOrder = 0
		for index, choice in ipairs(step.choices) do
			if choiceVisible(choice) then
				visibleOrder = visibleOrder + 1
				local button = choiceTemplate:Clone()
				button.Visible = true
				button.Text = choice.text
				button.LayoutOrder = visibleOrder
				button.Parent = choicesFrame

				local originalPos = button.Position
				button.Position = originalPos + UDim2.fromOffset(0, CHOICE_SLIDE_OFFSET)
				button.BackgroundTransparency = 1
				button.TextTransparency = 1

				local chosen = false
				local capturedIndex = index
				button.MouseButton1Click:Connect(function()
					if uiPhase ~= "choices" then return end
					if chosen then return end
					chosen = true
					tween(button, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
						Position = originalPos - UDim2.fromOffset(0, CHOICE_SLIDE_OFFSET),
						BackgroundTransparency = 1,
						TextTransparency = 1,
					})
					task.wait(0.1)
					uiPhase = "waiting"
					controller:advance(capturedIndex)
				end)

				local capturedOrder = visibleOrder
				task.delay((capturedOrder - 1) * CHOICE_STAGGER, function()
					if uiPhase ~= "choices" then return end
					tween(button, UI_TWEEN, {
						Position = originalPos,
						BackgroundTransparency = 0,
						TextTransparency = 0,
					})
				end)
			end
		end
	else
		if uiPhase == "choices" then uiPhase = "waiting" end

		local exitInfo = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		for _, child in ipairs(choicesFrame:GetChildren()) do
			if child:IsA("TextButton") and child ~= choiceTemplate then
				tween(child, exitInfo, {
					Position = child.Position - UDim2.fromOffset(0, CHOICE_SLIDE_OFFSET),
					BackgroundTransparency = 1,
					TextTransparency = 1,
				})
			end
		end
		task.delay(0.3, function()
			choicesFrame.Visible = false
			clearChoices()
		end)
	end
end

dialogueLabel.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	if uiPhase == "choices" then return end
	if uiPhase == "effect" then return end

	if typewriterPresenter:isTyping() then
		typewriterPresenter:skip()
		return
	end

	local now = os.clock()
	if now - lastAdvanceTime < ADVANCE_COOLDOWN then return end
	lastAdvanceTime = now
	controller:advance()
end)

task.spawn(function()
	while true do
		hub:update()

		if controller:isActive() then
			currentStep = controller:peek()
			renderStep(currentStep)
		else
			if uiVisible then
				hideUI()
				task.wait(OUTRO_TWEEN.Time)
				root.Visible = false
			end
			lastRenderedStep = nil
			lastRenderedText = nil
		end

		task.wait(0.05)
	end
end)
