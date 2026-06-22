local Players = game:GetService("Players")
local player = Players.LocalPlayer

local DialogueService = require(
	player:WaitForChild("PlayerScripts"):WaitForChild("DialogueService")
)

local Hub = {}
Hub.__index = Hub

function Hub.new()
	local self = setmetatable({}, Hub)
	self._stepListeners  = {}
	self._startListeners = {}
	self._endListeners   = {}
	self._resetters      = {}
	self._lastStep  = nil
	self._wasActive = false
	return self
end

function Hub:onDialogueStart(callback)
	table.insert(self._startListeners, callback)
end

function Hub:onDialogueEnd(callback)
	table.insert(self._endListeners, callback)
end

function Hub:onStepEntered(callback)
	table.insert(self._stepListeners, callback)
end

function Hub:registerResetter(callback)
	table.insert(self._resetters, callback)
end

function Hub:_emitStep(step)
	for _, fn in ipairs(self._stepListeners) do fn(step) end
end

function Hub:_resetPresentation()
	for _, reset in ipairs(self._resetters) do reset() end
end

function Hub:update()
	local active = DialogueService:isActive()

	if not active and self._wasActive then
		self._wasActive = false
		self._lastStep = nil
		self:_resetPresentation()
		for _, fn in ipairs(self._endListeners) do fn() end
		return
	end

	if not active then return end

	if not self._wasActive then
		self._wasActive = true
		for _, fn in ipairs(self._startListeners) do fn() end
	end

	local step = DialogueService:peek()
	if not step then return end

	if step ~= self._lastStep then
		self._lastStep = step
		self:_emitStep(step)
	end
end

return Hub
