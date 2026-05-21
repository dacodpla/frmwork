-- TypewriterPresenter
-- RichText-safe typewriter + per-line sound + optional shake

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")

local TypewriterSoundsFolder = ReplicatedStorage:WaitForChild("TypewriterSounds")

local TypewriterPresenter = {}
TypewriterPresenter.__index = TypewriterPresenter

-------------------------------------------------
-- Constructor
-------------------------------------------------

function TypewriterPresenter.new(config)
	assert(config, "config table required")
	assert(config.dialogueLabel, "dialogueLabel required")

	local self = setmetatable({}, TypewriterPresenter)

	self._label = config.dialogueLabel
	self._label.RichText = true

	self._defaultSpeed = config.defaultSpeed or 0.02

	self._typing = false
	self._skipRequested = false
	self._activeTask = nil
	self._currentStep = nil

	self._visibleText = ""
	self._tokens = {}

	self._soundInstance = nil

	self._shakeConnection = nil
	self._originalPosition = self._label.Position

	return self
end

-------------------------------------------------
-- Sound
-------------------------------------------------

function TypewriterPresenter:_setupSound(soundName)
	if self._soundInstance then
		self._soundInstance:Destroy()
		self._soundInstance = nil
	end

	if not soundName then
		return
	end

	local template = TypewriterSoundsFolder:FindFirstChild(soundName)
	if not template or not template:IsA("Sound") then
		warn("[TypewriterPresenter] Sound not found:", soundName)
		return
	end

	local sound = template:Clone()
	sound.Parent = SoundService
	self._soundInstance = sound
end

function TypewriterPresenter:_playSound()
	if not self._soundInstance then return end
	self._soundInstance:Stop()
	self._soundInstance.TimePosition = 0
	self._soundInstance:Play()
end

-------------------------------------------------
-- RichText Tokenizer
-------------------------------------------------

function TypewriterPresenter:_tokenize(text)
	local tokens = {}
	local i = 1
	local length = #text

	while i <= length do
		local char = text:sub(i, i)

		if char == "<" then
			local closeIndex = text:find(">", i)
			if closeIndex then
				local tag = text:sub(i, closeIndex)
				table.insert(tokens, { type = "tag", value = tag })
				i = closeIndex + 1
			else
				table.insert(tokens, { type = "char", value = char })
				i += 1
			end
		else
			table.insert(tokens, { type = "char", value = char })
			i += 1
		end
	end

	return tokens
end

-------------------------------------------------
-- Typing Routine
-------------------------------------------------

function TypewriterPresenter:_startTyping(text, speed, soundName)
	if self._activeTask then
		task.cancel(self._activeTask)
		self._activeTask = nil
	end

	self:_setupSound(soundName)

	self._tokens = self:_tokenize(text or "")
	self._visibleText = ""
	self._label.Text = ""

	self._typing = true
	self._skipRequested = false

	self._activeTask = task.spawn(function()
		local index = 0
		local accumulator = 0
		local total = #self._tokens
		local openTags = {}

		while index < total and not self._skipRequested do
			local dt = RunService.Heartbeat:Wait()
			accumulator += dt

			while accumulator >= speed and index < total do
				accumulator -= speed
				index += 1

				local token = self._tokens[index]

				if token.type == "tag" then
					-- Detect closing tag
					if string.sub(token.value, 2, 2) == "/" then
						table.remove(openTags) -- pop
						self._visibleText ..= token.value
					else
						-- Opening tag
						table.insert(openTags, token.value)
						self._visibleText ..= token.value
					end
				else
					self._visibleText ..= token.value
					if token.value ~= " " and token.value ~= "\n" then
						self:_playSound()
					end
				end

				-- Build safe string with temporary closing tags
				local safeText = self._visibleText

				for i = #openTags, 1, -1 do
					local tag = openTags[i]
					local tagName = string.match(tag, "<(%w+)")
					if tagName then
						safeText ..= "</" .. tagName .. ">"
					end
				end

				self._label.Text = safeText
			end
		end

		-- Skip reveal
		if self._skipRequested then
			local fullText = ""
			for _, token in ipairs(self._tokens) do
				fullText ..= token.value
			end
			self._visibleText = fullText
			self._label.Text = fullText
		end

		self._typing = false
		self._activeTask = nil
	end)
end

-------------------------------------------------
-- Shake
-------------------------------------------------

function TypewriterPresenter:_startShake(config)
	self:_stopShake()

	local intensity = (config and config.intensity) or 3
	self._originalPosition = self._label.Position

	self._shakeConnection = RunService.RenderStepped:Connect(function()
		local offsetX = (math.random() - 0.5) * 2 * intensity
		local offsetY = (math.random() - 0.5) * 2 * intensity
		self._label.Position = self._originalPosition + UDim2.fromOffset(offsetX, offsetY)
	end)
end

function TypewriterPresenter:_stopShake()
	if self._shakeConnection then
		self._shakeConnection:Disconnect()
		self._shakeConnection = nil
	end

	self._label.Position = self._originalPosition
end

-------------------------------------------------
-- Public API
-------------------------------------------------

function TypewriterPresenter:onStepEntered(step)
	if not step or not step.text then return end
	if step == self._currentStep then return end

	self._currentStep = step

	-- Shake
	if step.typeShake then
		self:_startShake(step.typeShake)
	else
		self:_stopShake()
	end

	local speed = step.typeSpeed or self._defaultSpeed
	local soundName = step.typeSound

	self:_startTyping(step.text, speed, soundName)
end

function TypewriterPresenter:isTyping()
	return self._typing
end

function TypewriterPresenter:skip()
	if self._typing then
		self._skipRequested = true
	end
end

function TypewriterPresenter:reset()
	if self._activeTask then
		task.cancel(self._activeTask)
		self._activeTask = nil
	end

	self:_stopShake()

	if self._soundInstance then
		self._soundInstance:Destroy()
		self._soundInstance = nil
	end

	self._typing = false
	self._skipRequested = false
	self._visibleText = ""
	self._tokens = {}
	self._currentStep = nil

	self._label.Text = ""
end

return TypewriterPresenter