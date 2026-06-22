--[[
	ShowcaseDialogue.lua
	Demonstrates every new framework feature in one coherent scene.

	Features on display:
	  DialogueBuilder    — entire dialogue authored with the fluent API
	  present.music      — AyakaTheme fades in on the first line
	  present.camera     — switches to a named Static camera part on entry
	  include            — pulls in SharedGreeting as a reusable fragment
	  if/then/else       — branches on whether MetAyaka flag is set
	  label + jump       — "main_choice" loops back when player stalls
	  conditional choice — "spend time" option hidden until Affection_Ayaka >= 5
	  persistFlag        — writes MetAyaka to the server on exit
	  persistStat        — increments Affection_Ayaka based on player choice
	  FlagRegistry soft  — AyakaScene_Visited is undeclared; prints a warn, keeps running
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DialogueBuilder = require(ReplicatedStorage:WaitForChild("DialogueBuilder"))

local b = DialogueBuilder.new()

-- ── Opening ──────────────────────────────────────────────────────────────────
-- Music fades in and camera cuts to a static shot on this very first line.
b:say("Ayaka", "...", {
	music  = "AyakaTheme",
	camera = { mode = "CameraStatic", part = "AyakaCamera", smooth = true, tweenTime = 0.8 },
	face   = "Neutral",
})

-- Soft-flag demo: AyakaScene_Visited is not in FlagRegistry.
-- The framework warns in the output but continues normally.
b:persistFlag("AyakaScene_Visited")

-- ── Include ───────────────────────────────────────────────────────────────────
-- Splices SharedGreeting steps inline at this position.
b:include("SharedGreeting")

-- ── Branching on persistent state ─────────────────────────────────────────────
b:if_({ MetAyaka = true },
	function(then_)
		then_:say("Ayaka", "Oh. It's you again.", { face = "Neutral" })
	end,
	function(else_)
		else_:say("Ayaka", "I don't think we've met before. I'm Ayaka.", { face = "Smile" })
	end
)

-- ── Named label — loop target ──────────────────────────────────────────────────
b:label("main_choice")

b:say("Ayaka", "What do you want from me?", { face = "Suspicious" })

-- ── Choices — one is conditional ─────────────────────────────────────────────
b:choices(function(c)
	-- Always visible.
	c:option("Just wanted to say hi.", function(sub)
		sub:say("Player", "Just wanted to say hi.")
		sub:say("Ayaka", "...Fine. Hi.", { face = "Neutral" })
		sub:persistStat("Affection_Ayaka", 1)
		sub:jump("ending")
	end)

	-- Only visible when Affection_Ayaka >= 5.
	c:option("I was hoping to spend some time with you.", function(sub)
		sub:say("Player", "I was hoping to spend some time with you.")
		sub:say("Ayaka", "Hmm. I suppose I have a moment.", { face = "Smile" })
		sub:persistStat("Affection_Ayaka", 3)
		sub:jump("ending")
	end, { Affection_Ayaka = ">= 5" })

	-- Always visible.
	c:option("I need your help with something.", function(sub)
		sub:say("Player", "I need your help with something.")
		sub:say("Ayaka", "With what, exactly?", { face = "Curious" })
		sub:say("Ayaka", "Tell me more and I'll consider it.")
		sub:jump("ending")
	end)
end)

-- ── Named label — end anchor ───────────────────────────────────────────────────
b:label("ending")

b:say("Ayaka", "Is there anything else?", { face = "Neutral" })

b:choices(function(c)
	c:option("No, that's all.", function(sub)
		sub:say("Player", "No, that's all.")
		sub:say("Ayaka", "Then I'll be on my way.", { face = "Neutral" })
	end)

	-- Jumps back to main_choice by name — no fragile line numbers.
	c:option("Actually, one more thing...", function(sub)
		sub:say("Player", "Actually, one more thing...")
		sub:say("Ayaka", "...", { face = "Suspicious" })
		sub:jump("main_choice")
	end)
end)

-- ── Persist flags on exit ──────────────────────────────────────────────────────
b:persistFlag("MetAyaka")

b:end_()

return b:build()
