local ConditionEvaluator = {}

function ConditionEvaluator.eval(value, condition)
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

	assert(type(condition) == "string", "Condition must be string, boolean, number, or table")

	local op, rhs
	if condition:sub(1,2) == ">=" then op = ">="; rhs = condition:sub(3)
	elseif condition:sub(1,2) == "<=" then op = "<="; rhs = condition:sub(3)
	elseif condition:sub(1,2) == "==" then op = "=="; rhs = condition:sub(3)
	elseif condition:sub(1,2) == "~=" then op = "~="; rhs = condition:sub(3)
	elseif condition:sub(1,1) == ">" then op = ">"; rhs = condition:sub(2)
	elseif condition:sub(1,1) == "<" then op = "<"; rhs = condition:sub(2)
	else error("Invalid condition syntax: " .. condition) end

	rhs = tonumber(rhs:match("^%s*(.-)%s*$"))
	assert(rhs, "Condition RHS must be a number")

	if type(value) == "boolean" then value = value and 1 or 0 end
	value = tonumber(value) or 0

	if op == "==" then return value == rhs end
	if op == "~=" then return value ~= rhs end
	if op == ">=" then return value >= rhs end
	if op == "<=" then return value <= rhs end
	if op == ">" then return value > rhs end
	if op == "<" then return value < rhs end
end

-- Evaluates a condition map table: { flagName = conditionExpr, ... }
-- All keys must pass for the result to be true.
function ConditionEvaluator.evalMap(conditionMap, getValue)
	for key, cond in pairs(conditionMap) do
		if not ConditionEvaluator.eval(getValue(key), cond) then
			return false
		end
	end
	return true
end

return ConditionEvaluator
