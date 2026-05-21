-- TestDialogue.lua
-- Simple dialogue for UI testing (with typewriter speed overrides)

return {
	{ set = { affection = 6 } },

	{
		["if"] = { affection = ">= 5" },
		["then"] = {
			{
				speaker = "Ayaka",
				text = "This is <b>bold</b> and <i>italic</i> and <font color=\"#ff0000\">red</font>.",
				typeSpeed = 0.04, -- slower, softer tone
				typeSound = "Speak",
				--typeShake = {
				--	intensity = 5,
				--	speed = 40
				--}
			}
		},
		["else"] = {
			{
				speaker = "Ayaka",
				text = "Do I know you?",
				typeSpeed = 0.02,
				typeSound = "Speak"
			}
		}
	},

	{
		speaker = "Ayaka",
		text = "<shake>What do</shake> <wave>you want to do?</wave>",
		typeSpeed = 0.02,
		typeSound = "Speak"
	},

	{
		choices = {
			{
				text = "Hey, I just want to tell you that you're cute.",
				next = {
					{
						speaker = "Ayaka",
						text = "Heh. You're weird.",
						typeSpeed = 0.015, -- slightly faster, playful
						typeSound = "Speak"
					}
				}
			},
			{
				text = "Stay silent",
				next = {
					{
						speaker = "Ayaka",
						text = "...",
						typeSpeed = 0.08, -- very slow for dramatic pause
						typeSound = "Speak"
					}
				}
			},
			{
				text = "Leave",
				next = {
					{
						speaker = "Ayaka",
						text = "Oh. Okay.",
						typeSpeed = 0.03, -- slightly hesitant pacing
						typeSound = "Speak"
					}
				}
			}
		}
	},

	{
		speaker = "Ayaka",
		text = "See you around.",
		typeSpeed = 0.02,
		typeSound = "Speak",
		present = {
			anim = "Lean",
			face = "Squint"
		}
	}
}