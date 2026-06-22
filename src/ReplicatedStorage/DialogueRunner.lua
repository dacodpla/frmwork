local DialogueRunner = {}
DialogueRunner.__index = DialogueRunner

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FlagClient = require(ReplicatedStorage.Systems.FlagClient)
local ConditionEvaluator = require(ReplicatedStorage.ConditionEvaluator)

DialogueRunner._customHandlers = {}

function DialogueRunner.registerStepHandler(key, fn)
	DialogueRunner._customHandlers[key] = fn
end

local _fenceId = 0

local function deepCopy(original)
	if type(original) ~= "table" then return original end
	local copy = {}
	for k, v in pairs(original) do copy[k] = deepCopy(v) end
	return copy
end

local function shallowCopy(t)
	local c = {}
	for k, v in pairs(t) do c[k] = v end
	return c
end

local function injectBranch(dialogue, index, branch)
	if type(branch) == "table" then
		for i = #branch, 1, -1 do
			table.insert(dialogue, index, branch[i])
		end
	end
end

local function buildLabelMap(dialogue)
	local map = {}
	for i, step in ipairs(dialogue) do
		if step.label then
			map[step.label] = i
		end
	end
	return map
end

function DialogueRunner.new(dialogueData, initialState)
	assert(type(dialogueData) == "table", "DialogueRunner: dialogueData must be a table")

	local self = setmetatable({}, DialogueRunner)

	self.dialogue = deepCopy(dialogueData)
	self._labelMap = buildLabelMap(self.dialogue)
	self.state = {
		index = (initialState and initialState.index) or 1,
		variables = shallowCopy((initialState and initialState.variables) or {}),
		flags = shallowCopy((initialState and initialState.flags) or {}),
		finished = false,
	}

	return self
end

function DialogueRunner:_getValue(key)
	if self.state.variables[key] ~= nil then return self.state.variables[key] end
	if self.state.flags[key] ~= nil then return self.state.flags[key] end
	local serverValue = FlagClient:Get(key)
	if serverValue ~= nil then return serverValue end
	return 0
end

function DialogueRunner:_processImmediate()
	while not self.state.finished do
		local step = self.dialogue[self.state.index]
		if not step then
			self.state.finished = true
			return
		end

		if step.endDialogue then
			self.state.finished = true
			return

		elseif step._branchFence then
			-- End-of-branch marker; advance past it to reach the next real step.
			self.state.index = self.state.index + 1

		elseif step.label then
			self.state.index = self.state.index + 1

		elseif step.set then
			for k, v in pairs(step.set) do
				self.state.variables[k] = v
				FlagClient:SetFlag(k, v)
			end
			self.state.index = self.state.index + 1

		elseif step["if"] then
			local key, condition = next(step["if"])
			local result = ConditionEvaluator.eval(self:_getValue(key), condition)
			local branch = result and step["then"] or step["else"]
			self.state.index = self.state.index + 1
			injectBranch(self.dialogue, self.state.index, branch)
			self._labelMap = buildLabelMap(self.dialogue)

		elseif step.setFlag then
			self.state.flags[step.setFlag] = true
			self.state.index = self.state.index + 1

		elseif step.clearFlag then
			self.state.flags[step.clearFlag] = nil
			self.state.index = self.state.index + 1

		elseif step.persistFlag then
			FlagClient:SetFlag(step.persistFlag, true)
			self.state.index = self.state.index + 1

		elseif step.persistStat then
			FlagClient:AddStat(step.persistStat, step.amount or 1)
			self.state.index = self.state.index + 1

		elseif step.completeChapter then
			FlagClient:CompleteChapter(step.completeChapter)
			self.state.index = self.state.index + 1

		elseif step.setCurrentChapter then
			FlagClient:SetChapter(step.setCurrentChapter)
			self.state.index = self.state.index + 1

		elseif step.ifFlag then
			local value = self.state.flags[step.ifFlag] == true
			local branch = value and step["then"] or step["else"]
			self.state.index = self.state.index + 1
			injectBranch(self.dialogue, self.state.index, branch)
			self._labelMap = buildLabelMap(self.dialogue)

		elseif step.jump then
			if type(step.jump) == "string" then
				local target = self._labelMap[step.jump]
				if target then
					self.state.index = target
				else
					warn("[DialogueRunner] jump: label not found: " .. step.jump)
					self.state.index = self.state.index + 1
				end
			else
				self.state.index = step.jump
			end

		elseif step.include then
			local mod = ReplicatedStorage:FindFirstChild("Dialogues")
				and ReplicatedStorage.Dialogues:FindFirstChild(step.include)
			if not mod then
				warn("[DialogueRunner] include: dialogue not found: " .. tostring(step.include))
				self.state.index = self.state.index + 1
			else
				local included = require(mod)
				self.state.index = self.state.index + 1
				injectBranch(self.dialogue, self.state.index, included)
				self._labelMap = buildLabelMap(self.dialogue)
			end

		else
			local handled = false
			for key, handler in pairs(DialogueRunner._customHandlers) do
				if step[key] ~= nil then
					handler(self, step)
					self.state.index = self.state.index + 1
					handled = true
					break
				end
			end
			if not handled then return end
		end
	end
end

function DialogueRunner:peek()
	if self.state.finished then return nil end
	self:_processImmediate()
	if self.state.finished then return nil end
	return self.dialogue[self.state.index]
end

function DialogueRunner:advance(choiceIndex)
	if self.state.finished then return end

	self:_processImmediate()
	if self.state.finished then return end

	local step = self.dialogue[self.state.index]
	if not step then
		self.state.finished = true
		return
	end

	if step.choices then
		if not choiceIndex then return end
		local choice = step.choices[choiceIndex]
		if not choice then return end

		local insertPos = self.state.index + 1

		-- Remove old injected branch from a previous visit to this choices step.
		if step._fenceId then
			for i = insertPos, #self.dialogue do
				local s = self.dialogue[i]
				if s._branchFence and s._fenceId == step._fenceId then
					for j = i, insertPos, -1 do
						table.remove(self.dialogue, j)
					end
					break
				end
			end
		end

		-- Tag this choices step with a new fence ID and inject the branch.
		_fenceId = _fenceId + 1
		step._fenceId = _fenceId

		local branch = deepCopy(choice.next or {})
		table.insert(branch, { _branchFence = true, _fenceId = _fenceId })

		self.state.index = insertPos
		injectBranch(self.dialogue, insertPos, branch)
		self._labelMap = buildLabelMap(self.dialogue)
		return
	end

	self.state.index = self.state.index + 1
	if self.state.index > #self.dialogue then
		self.state.finished = true
	end
end

function DialogueRunner:isFinished()
	return self.state.finished
end

return DialogueRunner
