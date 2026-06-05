local DialogueRunner = {}
DialogueRunner.__index = DialogueRunner

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FlagClient = require(ReplicatedStorage.Systems.FlagClient)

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

local function evalCondition(value, condition)
	if type(condition) == "table" then
		if condition.gte then condition = ">= " .. condition.gte
		elseif condition.lte then condition = "<= " .. condition.lte
		elseif condition.gt then condition = "> " .. condition.gt
		elseif condition.lt then condition = "< " .. condition.lt
		elseif condition.eq ~= nil then condition = "== " .. condition.eq
		else error("Invalid condition table") end
	end

	if type(condition) == "boolean" then
		condition = condition and ">= 1" or "== 0"
	end

	if type(condition) == "number" then
		condition = "== " .. condition
	end

	assert(type(condition) == "string", "Condition must be string")

	local op, rhs
	if condition:sub(1,2) == ">=" then op = ">="; rhs = condition:sub(3)
	elseif condition:sub(1,2) == "<=" then op = "<="; rhs = condition:sub(3)
	elseif condition:sub(1,2) == "==" then op = "=="; rhs = condition:sub(3)
	elseif condition:sub(1,2) == "~=" then op = "~="; rhs = condition:sub(3)
	elseif condition:sub(1,1) == ">" then op = ">"; rhs = condition:sub(2)
	elseif condition:sub(1,1) == "<" then op = "<"; rhs = condition:sub(2)
	else error("Invalid condition syntax: " .. condition) end

	rhs = tonumber(rhs:match("^%s*(.-)%s*$"))
	assert(rhs, "Condition RHS must be number")

	if type(value) == "boolean" then value = value and 1 or 0 end
	value = tonumber(value) or 0

	if op == "==" then return value == rhs end
	if op == "~=" then return value ~= rhs end
	if op == ">=" then return value >= rhs end
	if op == "<=" then return value <= rhs end
	if op == ">" then return value > rhs end
	if op == "<" then return value < rhs end
end

function DialogueRunner.new(dialogueData, initialState)
	assert(type(dialogueData) == "table", "DialogueRunner: dialogueData must be a table")

	local self = setmetatable({}, DialogueRunner)

	self.dialogue = deepCopy(dialogueData)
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

local function injectBranch(dialogue, index, branch)
	if type(branch) == "table" then
		for i = #branch, 1, -1 do
			table.insert(dialogue, index, branch[i])
		end
	end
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

		elseif step.set then
			for k, v in pairs(step.set) do
				self.state.variables[k] = v
				FlagClient:SetFlag(k, v)
			end
			self.state.index += 1

		elseif step["if"] then
			local key, condition = next(step["if"])
			local result = evalCondition(self:_getValue(key), condition)
			local branch = result and step["then"] or step["else"]
			self.state.index += 1
			injectBranch(self.dialogue, self.state.index, branch)

		elseif step.setFlag then
			self.state.flags[step.setFlag] = true
			self.state.index += 1

		elseif step.clearFlag then
			self.state.flags[step.clearFlag] = nil
			self.state.index += 1

		elseif step.persistFlag then
			FlagClient:SetFlag(step.persistFlag, true)
			self.state.index += 1

		elseif step.persistStat then
			FlagClient:AddStat(step.persistStat, step.amount or 1)
			self.state.index += 1

		elseif step.completeChapter then
			FlagClient:CompleteChapter(step.completeChapter)
			self.state.index += 1

		elseif step.setCurrentChapter then
			FlagClient:SetChapter(step.setCurrentChapter)
			self.state.index += 1

		elseif step.ifFlag then
			local value = self.state.flags[step.ifFlag] == true
			local branch = value and step["then"] or step["else"]
			self.state.index += 1
			injectBranch(self.dialogue, self.state.index, branch)

		elseif step.jump then
			self.state.index = step.jump

		else
			return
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
		table.remove(self.dialogue, self.state.index)
		injectBranch(self.dialogue, self.state.index, choice.next)
		return
	end

	self.state.index += 1
	if self.state.index > #self.dialogue then
		self.state.finished = true
	end
end

function DialogueRunner:isFinished()
	return self.state.finished
end

return DialogueRunner