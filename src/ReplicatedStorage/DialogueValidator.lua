-- DialogueValidator v0
-- Static validator for dialogue definition tables
-- Pure, side-effect free, manual invocation only

local DialogueValidator = {}

-- Supported operators for conditions
local VALID_OPS = {
	["=="] = true,
	["~="] = true,
	[">"] = true,
	["<"] = true,
	[">="] = true,
	["<="] = true,
}

-- Helpers ----------------------------------------------------

local function makeError(errors, dialogueId, step, msg)
	if step then
		table.insert(
			errors,
			string.format("%s :: Step %d :: %s", dialogueId, step, msg)
		)
	else
		table.insert(
			errors,
			string.format("%s :: %s", dialogueId, msg)
		)
	end
end

local function makeWarning(warnings, dialogueId, step, msg)
	if step then
		table.insert(
			warnings,
			string.format("%s :: Step %d :: %s", dialogueId, step, msg)
		)
	else
		table.insert(
			warnings,
			string.format("%s :: %s", dialogueId, msg)
		)
	end
end

local function isArray(t)
	if type(t) ~= "table" then
		return false
	end
	local i = 1
	for _ in pairs(t) do
		if t[i] == nil then
			return false
		end
		i += 1
	end
	return true
end

-- Validation -------------------------------------------------

function DialogueValidator.validate(dialogueId, dialogue)
	dialogueId = dialogueId or "UnknownDialogue"

	local errors = {}
	local warnings = {}

	-- Root validation
	if type(dialogue) ~= "table" then
		makeError(errors, dialogueId, nil, "Dialogue must be a table")
		return {
			valid = false,
			errors = errors,
			warnings = warnings,
		}
	end

	if not isArray(dialogue) then
		makeError(errors, dialogueId, nil, "Dialogue root must be an array")
	end

	if #dialogue == 0 then
		makeError(errors, dialogueId, nil, "Dialogue must contain at least one step")
	end

	-- Step validation
	for index, step in ipairs(dialogue) do
		if type(step) ~= "table" then
			makeError(errors, dialogueId, index, "Step must be a table")
			continue
		end

		-- text
		if step.text ~= nil and type(step.text) ~= "string" then
			makeError(errors, dialogueId, index, "`text` must be string")
		end

		-- speaker
		if step.speaker ~= nil and type(step.speaker) ~= "string" then
			makeError(errors, dialogueId, index, "`speaker` must be string")
		end

		-- set
		if step.set ~= nil then
			if type(step.set) ~= "table" then
				makeError(errors, dialogueId, index, "`set` must be table")
			else
				for k, _ in pairs(step.set) do
					if type(k) ~= "string" then
						makeError(errors, dialogueId, index, "`set` keys must be strings")
					end
				end
			end
		end

		-- add
		if step.add ~= nil then
			if type(step.add) ~= "table" then
				makeError(errors, dialogueId, index, "`add` must be table")
			else
				for k, v in pairs(step.add) do
					if type(v) ~= "number" then
						makeError(
							errors,
							dialogueId,
							index,
							string.format("`add.%s` must be number", k)
						)
					end
				end
			end
		end

		-- flag
		if step.flag ~= nil and type(step.flag) ~= "string" then
			makeError(errors, dialogueId, index, "`flag` must be string")
		end

		-- once
		if step.once ~= nil and type(step.once) ~= "boolean" then
			makeError(errors, dialogueId, index, "`once` must be boolean")
		end

		-- if
		if step["if"] ~= nil then
			if type(step["if"]) ~= "table" then
				makeError(errors, dialogueId, index, "`if` must be table")
			else
				local cond = step["if"]
				if type(cond.var) ~= "string" then
					makeError(errors, dialogueId, index, "`if.var` must be string")
				end
				if not VALID_OPS[cond.op] then
					makeError(errors, dialogueId, index, "`if.op` is invalid or unsupported")
				end
				if cond.value == nil then
					makeError(errors, dialogueId, index, "`if.value` missing")
				end
			end
		end

		-- then
		if step["then"] ~= nil then
			if step["if"] == nil then
				makeWarning(warnings, dialogueId, index, "`then` used without `if`")
			end

			local t = step["then"]
			if type(t) == "number" then
				if t < 1 or t > #dialogue then
					makeError(errors, dialogueId, index, "`then` jump out of range")
				end
			elseif type(t) == "table" then
				if not isArray(t) then
					makeError(errors, dialogueId, index, "`then` inline block must be array")
				end
			elseif t ~= nil then
				makeError(errors, dialogueId, index, "`then` must be number, table, or nil")
			end
		end

		-- choices
		if step.choices ~= nil then
			if type(step.choices) ~= "table" or not isArray(step.choices) then
				makeError(errors, dialogueId, index, "`choices` must be array")
			else
				for cIndex, choice in ipairs(step.choices) do
					if type(choice) ~= "table" then
						makeError(
							errors,
							dialogueId,
							index,
							string.format("choice %d must be table", cIndex)
						)
					else
						if type(choice.text) ~= "string" then
							makeError(
								errors,
								dialogueId,
								index,
								string.format("choice %d missing `text`", cIndex)
							)
						end

						if choice.next ~= nil then
							if type(choice.next) == "number" then
								if choice.next < 1 or choice.next > #dialogue then
									makeError(
										errors,
										dialogueId,
										index,
										string.format("choice %d `next` jump out of range", cIndex)
									)
								end
							elseif type(choice.next) == "table" then
								if not isArray(choice.next) then
									makeError(
										errors,
										dialogueId,
										index,
										string.format("choice %d inline block must be array", cIndex)
									)
								end
							else
								makeError(
									errors,
									dialogueId,
									index,
									string.format("choice %d `next` invalid type", cIndex)
								)
							end
						end
					end
				end
			end
		end
	end

	return {
		valid = #errors == 0,
		errors = errors,
		warnings = warnings,
	}
end

return DialogueValidator
