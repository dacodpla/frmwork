local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local DialogueRunner = require(ReplicatedStorage:WaitForChild("DialogueRunner"))
local FlagClient = require(ReplicatedStorage:WaitForChild("Systems"):WaitForChild("FlagClient"))
local DialogueModeController = require(
	player:WaitForChild("PlayerScripts"):WaitForChild("DialogueModeController")
)

local DialogueController = {}
DialogueController.__index = DialogueController

function DialogueController.new()
	local self = setmetatable({}, DialogueController)

	self._runner = nil
	self._sessionActive = false
	self._sessionDepth = 0
	self._modeController = DialogueModeController.new()

	return self
end

function DialogueController:_beginSession()
	if self._sessionActive then return end
	self._sessionActive = true
	self._modeController:enter()
	UserInputService.MouseIconEnabled = true
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
end

function DialogueController:_endSession()
	if not self._sessionActive then return end
	self._sessionActive = false
	self._sessionDepth = 0
	self._modeController:exit()
	UserInputService.MouseIconEnabled = false
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
end

function DialogueController:requestStart(dialogueData)
	local timeout = 5
	local start = tick()
	while not FlagClient.Loaded do
		if tick() - start > timeout then
			warn("[DialogueController] FlagClient failed to load, continuing anyway")
			break
		end
		task.wait()
	end

	if self._runner then return false end

	if not self._sessionActive then self:_beginSession() end

	self._sessionDepth += 1
	self._runner = DialogueRunner.new(dialogueData, { persistent = FlagClient:GetAll() })

	return true
end

function DialogueController:isActive()
	return self._runner ~= nil and not self._runner:isFinished()
end

function DialogueController:peek()
	if not self._runner then return nil end

	local step = self._runner:peek()

	if self._runner:isFinished() then
		self._runner = nil
		self._sessionDepth -= 1
		if self._sessionDepth <= 0 then self:_endSession() end
	end

	return step
end

function DialogueController:advance(choiceIndex)
	if not self._runner then return end

	self._runner:advance(choiceIndex)

	if self._runner:isFinished() then
		self._runner = nil
		self._sessionDepth -= 1
		if self._sessionDepth <= 0 then self:_endSession() end
	end
end

function DialogueController:stop()
	self._runner = nil
	self:_endSession()
end

function DialogueController:hasFlag(flagName)
	assert(type(flagName) == "string", "flagName must be string")
	if self._runner then
		return self._runner.state.flags[flagName] == true
	end
	return false
end

return DialogueController
