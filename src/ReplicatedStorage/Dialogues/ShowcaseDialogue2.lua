--[[
	ShowcaseDialogue2.lua
	Tests every new choreography feature added in the second framework pass.

	Features on display:
	  Speaker-default TypeSound  — no typeSound on any say(); ticking comes
	                               from Ayaka's TypeSound attribute on her model
	  fade("in")                 — opens the scene from black
	  sfx                        — "DoorSlam" fires mid-scene (add to RS/SFX)
	  flash("white")             — sudden light burst after the slam
	  screenshake                — heavy impact, shakes the dialogue box
	  sfx (second)               — "Thud" on the shake beat
	  npcMove                    — Ayaka walks to WP_1 while next line fires
	  timeskip                   — "A few minutes later" card between scenes
	  fade("out")                — closes the scene to black
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DialogueBuilder   = require(ReplicatedStorage:WaitForChild("DialogueBuilder"))

local b = DialogueBuilder.new()

-- ── Open from black ───────────────────────────────────────────────────────────
-- If a chapter loads with the overlay already at opaque, this fades back in.
-- If the overlay starts transparent, this is instant and advances immediately.
b:fade("in", 0.6)

-- ── Establish the scene ───────────────────────────────────────────────────────
-- No typeSound on any of these — Ayaka's model TypeSound attribute handles it.
b:say("Ayaka", "You're late.", { face = "Suspicious" })
b:say("Ayaka", "I was starting to think you weren't coming.")

-- ── SFX: door slams somewhere down the hall ───────────────────────────────────
-- Immediate — plays while Ayaka is still on screen, runner advances past it.
b:sfx("DoorSlam")
b:say("Ayaka", "...Did you hear that?", { face = "Surprised" })

-- ── Flash: sudden sharp noise reads as a burst of light ───────────────────────
b:flash("white", 0.18)
b:say("Ayaka", "<b>Something's wrong.</b>", { face = "Suspicious", typeSpeed = 0.03 })

-- ── Shake + SFX: heavy impact from the corridor ───────────────────────────────
b:shake(0.45, 7)
b:sfx("Thud")
b:say("Ayaka", "...", { typeSpeed = 0.08 })
b:say("Ayaka", "That came from the hall.", { face = "Neutral" })

-- ── NPC movement: Ayaka walks to WP_1 (non-blocking) ─────────────────────────
-- npcMove fires immediately and the runner continues — the next say() starts
-- while Ayaka is still mid-walk, demonstrating the non-blocking behaviour.
b:npcMove("Ayaka", "WP_1")
b:say("Ayaka", "Stay here.", { face = "Suspicious" })

-- ── Choice: how does the player respond? ──────────────────────────────────────
b:choices(function(c)

	c:option("I'll go check.", function(sub)
		sub:say("Player", "I'll go check.")
		sub:say("Ayaka", "Be careful.", { face = "Neutral" })
	end)

	c:option("It's probably nothing.", function(sub)
		sub:say("Player", "It's probably nothing.")
		sub:say("Ayaka", "...You say that a lot.", { face = "Suspicious" })
	end)

	c:option("Stay quiet.", function(sub)
		sub:say("Ayaka", "...", { typeSpeed = 0.09 })
		sub:say("Ayaka", "Right. Okay.", { face = "Neutral" })
	end)

end)

-- ── Time skip ─────────────────────────────────────────────────────────────────
-- Full sequence: fade to black → card text → hold 1.2s → fade back in.
b:timeskip("A few minutes later", 1.2)

-- ── Resume after the skip ────────────────────────────────────────────────────
b:say("Ayaka", "Nothing. Probably just the building.", { face = "Neutral" })
b:say("Ayaka", "Anyway.", { face = "Suspicious" })
b:say("Ayaka", "What did you actually come here for?")

-- ── Fade to black to close ───────────────────────────────────────────────────
b:fade("out", 0.5)

b:end_()

return b:build()
