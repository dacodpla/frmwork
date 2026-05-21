-- DialogueRunner v1 (LIVE SYNC FIXED)

local DialogueRunner = {}
DialogueRunner.__index = DialogueRunner

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local player = Players.LocalPlayer

local FlagClient = require(game.ReplicatedStorage.Systems.FlagClient)

-------------------------------------------------
-- Utils
-------------------------------------------------

local function deepCopy(original)
	if type(original) ~= "table" then
		return original
	end

	local copy = {}

	for k, v in pairs(original) do
		copy[k] = deepCopy(v)
	end

	return copy
end

local function shallowCopy(t)
	local c = {}
	for k, v in pairs(t) do
		c[k] = v
	end
	return c
end

local function assertDialogue(dialogue)
	assert(type(dialogue) == "table", "DialogueRunner: dialogueData must be a table")
end

-------------------------------------------------
-- Condition evaluation
-------------------------------------------------

local function evalCondition(value, condition)

	-- convert table → string
	if type(condition) == "table" then
		if condition.gte then
			condition = ">= " .. condition.gte
		elseif condition.lte then
			condition = "<= " .. condition.lte
		elseif condition.gt then
			condition = "> " .. condition.gt
		elseif condition.lt then
			condition = "< " .. condition.lt
		elseif condition.eq ~= nil then
			condition = "== " .. condition.eq
		else
			error("Invalid condition table")
		end
	end

	if type(condition) == "boolean" then
		condition = condition and ">= 1" or "== 0"
	end

	if type(condition) == "number" then
		condition = "== " .. condition
	end

	assert(type(condition) == "string", "Condition must be string")

	local op, rhs
	if condition:sub(1,2) == ">=" then
		op = ">="; rhs = condition:sub(3)
	elseif condition:sub(1,2) == "<=" then
		op = "<="; rhs = condition:sub(3)
	elseif condition:sub(1,2) == "==" then
		op = "=="; rhs = condition:sub(3)
	elseif condition:sub(1,2) == "~=" then
		op = "~="; rhs = condition:sub(3)
	elseif condition:sub(1,1) == ">" then
		op = ">"; rhs = condition:sub(2)
	elseif condition:sub(1,1) == "<" then
		op = "<"; rhs = condition:sub(2)
	else
		error("Invalid condition syntax: " .. condition)
	end

	rhs = tonumber(rhs:match("^%s*(.-)%s*$"))
	assert(rhs, "Condition RHS must be number")

	if type(value) == "boolean" then
		value = value and 1 or 0
	end

	value = tonumber(value) or 0

	if op == "==" then return value == rhs end
	if op == "~=" then return value ~= rhs end
	if op == ">=" then return value >= rhs end
	if op == "<=" then return value <= rhs end
	if op == ">" then return value > rhs end
	if op == "<" then return value < rhs end
end

-------------------------------------------------
-- Constructor
-------------------------------------------------

function DialogueRunner.new(dialogueData, initialState)
	assertDialogue(dialogueData)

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

-------------------------------------------------
-- 🔥 LIVE VALUE RESOLUTION (CORE FIX)
-------------------------------------------------

function DialogueRunner:_getValue(key)

	-- 1. local variables (highest priority)
	if self.state.variables[key] ~= nil then
		return self.state.variables[key]
	end

	-- 2. local flags
	if self.state.flags[key] ~= nil then
		return self.state.flags[key]
	end

	-- 3. 🔥 SERVER SYNC (ALWAYS LIVE)
	local serverValue = FlagClient:Get(key)

	if serverValue ~= nil then
		return serverValue
	end

	return 0
end

-------------------------------------------------
-- Immediate processing
-------------------------------------------------

function DialogueRunner:_processImmediate()

	while not self.state.finished do

		local step = self.dialogue[self.state.index]
		if not step then
			self.state.finished = true
			return
		end

		-- END DIALOGUE
		if step.endDialogue then
			self.state.finished = true
			return
		end

		-------------------------------------------------
		-- SET (LOCAL + SERVER SYNC)
		-------------------------------------------------

		if step.set then
			for k, v in pairs(step.set) do
				self.state.variables[k] = v

				-- 🔥 CRITICAL: push to server
				FlagClient:SetFlag(k, v)
			end

			self.state.index += 1

			-------------------------------------------------
			-- IF
			-------------------------------------------------

		elseif step["if"] then

			local key, condition = next(step["if"])

			local value = self:_getValue(key)

			local result = evalCondition(value, condition)

			local branch = result and step["then"] or step["else"]

			self.state.index += 1

			if type(branch) == "table" then
				for i = #branch, 1, -1 do
					table.insert(self.dialogue, self.state.index, branch[i])
				end
			end

			-------------------------------------------------
			-- LOCAL FLAGS
			-------------------------------------------------

		elseif step.setFlag then
			self.state.flags[step.setFlag] = true
			self.state.index += 1

		elseif step.clearFlag then
			self.state.flags[step.clearFlag] = nil
			self.state.index += 1

			-------------------------------------------------
			-- 🔥 PERSISTENT FLAGS
			-------------------------------------------------

		elseif step.persistFlag then
			FlagClient:SetFlag(step.persistFlag, true)
			self.state.index += 1

		elseif step.persistStat then
			local amount = step.amount or 1
			FlagClient:AddStat(step.persistStat, amount)
			self.state.index += 1

		elseif step.completeChapter then
			FlagClient:CompleteChapter(step.completeChapter)
			self.state.index += 1

		elseif step.setCurrentChapter then
			FlagClient:SetChapter(step.setCurrentChapter)
			self.state.index += 1

			-------------------------------------------------
			-- IF FLAG (LOCAL ONLY)
			-------------------------------------------------

		elseif step.ifFlag then
			local value = self.state.flags[step.ifFlag] == true
			local branch = value and step["then"] or step["else"]

			self.state.index += 1

			if type(branch) == "table" then
				for i = #branch, 1, -1 do
					table.insert(self.dialogue, self.state.index, branch[i])
				end
			end

			-------------------------------------------------
			-- JUMP
			-------------------------------------------------

		elseif step.jump then
			self.state.index = step.jump

		else
			return
		end
	end
end

-------------------------------------------------
-- Public API
-------------------------------------------------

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

	-------------------------------------------------
	-- CHOICES
	-------------------------------------------------

	if step.choices then
		local choice = step.choices[choiceIndex]

		table.remove(self.dialogue, self.state.index)

		if type(choice.next) == "table" then
			for i = #choice.next, 1, -1 do
				table.insert(self.dialogue, self.state.index, choice.next[i])
			end
		end

		return
	end

	-------------------------------------------------
	-- NORMAL STEP (dialogue line)
	-------------------------------------------------

	self.state.index += 1

	if self.state.index > #self.dialogue then
		self.state.finished = true
	end
end

function DialogueRunner:isFinished()
	return self.state.finished
end

return DialogueRunner