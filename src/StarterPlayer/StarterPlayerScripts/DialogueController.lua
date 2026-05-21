-- DialogueController v1
-- Thin client-side owner of a dialogue session (one or more DialogueRunners)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

-- Core runner (pure, deterministic)
local DialogueRunner = require(
	ReplicatedStorage:WaitForChild("DialogueRunner")
)

local FlagClient = require(
	ReplicatedStorage:WaitForChild("Systems"):WaitForChild("FlagClient")
)

-- Side-effect controller (movement, prompts, etc.)
local DialogueModeController = require(
	player:WaitForChild("PlayerScripts")
		:WaitForChild("DialogueModeController")
)

local DialogueController = {}
DialogueController.__index = DialogueController

-------------------------------------------------
-- Constructor
-------------------------------------------------

function DialogueController.new()
	local self = setmetatable({}, DialogueController)

	self._runner = nil

	-- Dialogue session state
	self._sessionActive = false
	self._sessionDepth = 0

	-- Side-effect controller
	self._modeController = DialogueModeController.new()

	-- Optional saved state
	self._savedState = nil

	return self
end

-------------------------------------------------
-- Internal session helpers
-------------------------------------------------

function DialogueController:_beginSession()
	if self._sessionActive then
		return
	end

	self._sessionActive = true
	self._modeController:enter()
	
	-- Free the mouse for dialogue interaction
	UserInputService.MouseIconEnabled = true
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
end

function DialogueController:_endSession()
	if not self._sessionActive then
		return
	end

	self._sessionActive = false
	self._sessionDepth = 0
	self._modeController:exit()
	
	-- Lock the mouse back for camera control
	UserInputService.MouseIconEnabled = false
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
end

-------------------------------------------------
-- Public API
-------------------------------------------------

-- Attempt to start a dialogue
-- Returns true if accepted, false if one is already active
function DialogueController:requestStart(dialogueData, initialState)
	
	local timeout = 5
	local start = tick()

	while not FlagClient.Loaded do
		if tick() - start > timeout then
			warn("[DialogueController] FlagClient failed to load, continuing anyway")
			break
		end
		task.wait()
	end
	
	if self._runner then
		return false
	end

	-- Start session if needed
	if not self._sessionActive then
		self:_beginSession()
	end

	self._sessionDepth += 1
	self._runner = DialogueRunner.new(dialogueData, {
		persistent = FlagClient:GetAll()
	})

	return true
end

-- Whether a dialogue is currently active
function DialogueController:isActive()
	return self._runner ~= nil and not self._runner:isFinished()
end

-- Peek current presentational step
function DialogueController:peek()
	if not self._runner then
		return nil
	end

	local step = self._runner:peek()

	if self._runner:isFinished() then
		self._runner = nil
		self._sessionDepth -= 1

		-- End session only if nothing else starts
		if self._sessionDepth <= 0 then
			self:_endSession()
		end
	end

	return step
end

-- Advance dialogue (optionally with choice index)
function DialogueController:advance(choiceIndex)
	if not self._runner then
		return
	end

	self._runner:advance(choiceIndex)

	if self._runner:isFinished() then
		self._runner = nil
		self._sessionDepth -= 1

		if self._sessionDepth <= 0 then
			self:_endSession()
		end
	end
end

-- Force-stop dialogue immediately (hard exit)
function DialogueController:stop()
	self._runner = nil
	self:_endSession()
end

-- Save current runner state
function DialogueController:saveState()
	if not self._runner then
		return nil
	end

	self._savedState = self._runner:getState()
	return self._savedState
end

-- Restore runner state (does NOT auto-start session)
function DialogueController:restoreState(dialogueData, state)
	assert(dialogueData, "dialogueData required")
	assert(state, "state required")

	if not self._sessionActive then
		self:_beginSession()
	end

	self._sessionDepth += 1
	self._runner = DialogueRunner.new(dialogueData, state)
end

-- Stop dialogue and return its state
function DialogueController:requestStop()
	if not self._runner then
		return nil
	end

	local state = self._runner:getState()
	self._runner = nil
	self:_endSession()

	return state
end

-- Query flag on active runner
function DialogueController:hasFlag(flagName)
	assert(type(flagName) == "string", "flagName must be string")

	if self._runner then
		return self._runner.state.flags[flagName] == true
	end

	return false
end

return DialogueController
