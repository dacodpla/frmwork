--[[
	DialogueBuilder — fluent API for authoring dialogue tables.

	Usage:
		local b = DialogueBuilder.new()
		b:say("Ayaka", "Hello.", { face = "Smile" })
		b:choices(function(c)
			c:option("Be kind", function(sub)
				sub:say("Ayaka", "Thank you!")
			end)
			c:option("Leave", function(sub)
				sub:say("Ayaka", "Fine.")
			end)
		end)
		b:persistFlag("MetAyaka")
		b:end_()
		return b:build()
]]

local DialogueBuilder = {}
DialogueBuilder.__index = DialogueBuilder

function DialogueBuilder.new()
	local self = setmetatable({}, DialogueBuilder)
	self._steps = {}
	return self
end

local function appendTo(steps, step)
	table.insert(steps, step)
end

function DialogueBuilder:say(speaker, text, present)
	local step = { speaker = speaker, text = text }
	if present then step.present = present end
	appendTo(self._steps, step)
	return self
end

function DialogueBuilder:set(tbl)
	appendTo(self._steps, { set = tbl })
	return self
end

function DialogueBuilder:label(name)
	appendTo(self._steps, { label = name })
	return self
end

function DialogueBuilder:jump(target)
	appendTo(self._steps, { jump = target })
	return self
end

function DialogueBuilder:include(dialogueName)
	appendTo(self._steps, { include = dialogueName })
	return self
end

function DialogueBuilder:persistFlag(name)
	appendTo(self._steps, { persistFlag = name })
	return self
end

function DialogueBuilder:persistStat(name, amount)
	appendTo(self._steps, { persistStat = name, amount = amount or 1 })
	return self
end

function DialogueBuilder:setFlag(name)
	appendTo(self._steps, { setFlag = name })
	return self
end

function DialogueBuilder:clearFlag(name)
	appendTo(self._steps, { clearFlag = name })
	return self
end

function DialogueBuilder:setCurrentChapter(n)
	appendTo(self._steps, { setCurrentChapter = n })
	return self
end

function DialogueBuilder:completeChapter(n)
	appendTo(self._steps, { completeChapter = n })
	return self
end

-- if_(conditionMap, thenFn, elseFn?)
-- conditionMap: { flagName = conditionExpr } e.g. { Affection_Ayaka = ">= 10" }
-- thenFn / elseFn: function(builder) that appends steps to a sub-builder
function DialogueBuilder:if_(conditionMap, thenFn, elseFn)
	local thenBuilder = DialogueBuilder.new()
	thenFn(thenBuilder)

	local elseSteps = nil
	if elseFn then
		local elseBuilder = DialogueBuilder.new()
		elseFn(elseBuilder)
		elseSteps = elseBuilder:build()
	end

	appendTo(self._steps, {
		["if"] = conditionMap,
		["then"] = thenBuilder:build(),
		["else"] = elseSteps,
	})
	return self
end

-- choices(fn)
-- fn receives a choice collector with :option(text, subFn, condition?)
function DialogueBuilder:choices(fn)
	local options = {}

	local collector = {}
	function collector:option(text, subFn, condition)
		local sub = DialogueBuilder.new()
		if subFn then subFn(sub) end
		local entry = { text = text, next = sub:build() }
		if condition then entry.condition = condition end
		table.insert(options, entry)
	end

	fn(collector)
	appendTo(self._steps, { choices = options })
	return self
end

-- sfx("DoorSlam")  — plays a sound from ReplicatedStorage/SFX, immediate
function DialogueBuilder:sfx(name)
	appendTo(self._steps, { sfx = name })
	return self
end

-- shake(duration?, intensity?)  — shakes the dialogue box, immediate
function DialogueBuilder:shake(duration, intensity)
	appendTo(self._steps, { screenshake = { duration = duration or 0.3, intensity = intensity or 5 } })
	return self
end

-- flash(color?, duration?)  — color is "white" or "black", immediate
function DialogueBuilder:flash(color, duration)
	appendTo(self._steps, { flash = { color = color or "white", duration = duration or 0.15 } })
	return self
end

-- fade("out"/"in", duration?)  — blocks until fade completes, auto-advances
function DialogueBuilder:fade(direction, duration)
	local effect = (direction == "in") and "fadein" or "fade"
	appendTo(self._steps, { effect = effect, duration = duration or 0.5 })
	return self
end

-- timeskip("Three months later", holdDuration?)  — full card sequence, auto-advances
function DialogueBuilder:timeskip(text, duration)
	appendTo(self._steps, { timeskip = text, duration = duration or 1.5 })
	return self
end

-- npcMove("Ayaka", "WP_1")  — tells speaker to walk to a waypoint, immediate (non-blocking)
function DialogueBuilder:npcMove(speakerName, waypointName)
	appendTo(self._steps, { npcMove = { speaker = speakerName, waypoint = waypointName } })
	return self
end

function DialogueBuilder:end_()
	appendTo(self._steps, { endDialogue = true })
	return self
end

function DialogueBuilder:build()
	local result = {}
	for i, step in ipairs(self._steps) do
		result[i] = step
	end
	return result
end

return DialogueBuilder
