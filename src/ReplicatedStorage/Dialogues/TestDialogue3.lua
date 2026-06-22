return {
	-------------------------------------------------
	-- RETURNING PLAYER CHECK
	-------------------------------------------------

	{
		["if"] = { MetAyaka = true },

		["then"] = {

			{
				speaker = "Ayaka",
				text = "Oh... it's <i>you</i> again.",
				typeSpeed = 0.03,
				typeSound = "Speak"
			},

			{
				speaker = "Ayaka",
				text = "<wave>Did you come back just to bother me?</wave>",
				typeSpeed = 0.02
			},


		},

		["else"] = {

			{
				speaker = "Ayaka",
				text = "Oh. I haven't seen you around before.",
				typeSpeed = 0.03,
				typeSound = "Speak",
				present = {
					anim = "Idle",
					face = "Neutral"
				}
			},

			{
				speaker = "Ayaka",
				text = "Who are you?",
				typeSpeed = 0.02
			},

			{
				persistFlag = "MetAyaka"
			}

		}
	},

	-------------------------------------------------
	-- PLAYER APPROACH
	-------------------------------------------------

	{
		speaker = "Ayaka",
		text = "<shake>So?</shake> Why are you staring at me?",
		typeSpeed = 0.02
	},

	-------------------------------------------------
	-- PLAYER CHOICE
	-------------------------------------------------

	{
		choices = {

			-------------------------------------------------
			-- FLIRT OPTION
			-------------------------------------------------

			{
				text = "I just wanted to say you're cute.",

				next = {


					{
						persistStat = "Affection_Ayaka",
						amount = 1
					},

					{
						speaker = "Ayaka",
						text = "<b>W-What?!</b>",
						typeSpeed = 0.015,
						present = {
							anim = "Surprised",
							face = "Blush"
						}
					},

					{
						speaker = "Ayaka",
						text = "...You're weird.",
						typeSpeed = 0.03
					}

				}
			},

			-------------------------------------------------
			-- SILENT OPTION
			-------------------------------------------------

			{
				text = "Stay silent",

				next = {

					{
						speaker = "Ayaka",
						text = "...",
						typeSpeed = 0.09,
						typeSound = "Speak"
					},

					{
						speaker = "Ayaka",
						text = "Are you always this awkward?",
						typeSpeed = 0.03
					}

				}
			},

			-------------------------------------------------
			-- RUDE OPTION
			-------------------------------------------------

			{
				text = "None of your business.",

				next = {


					{
						persistStat = "RudePoints",
						amount = 1
					},

					{
						speaker = "Ayaka",
						text = "<shake>Wow.</shake>",
						typeSpeed = 0.02
					},

					{
						speaker = "Ayaka",
						text = "You're kind of a jerk.",
						typeSpeed = 0.03
					}

				}
			},

			-------------------------------------------------
			-- LEAVE OPTION
			-------------------------------------------------

			{
				text = "Leave",

				next = {

					{
						speaker = "Ayaka",
						text = "Oh. Okay.",
						typeSpeed = 0.04
					},

					{
						speaker = "Ayaka",
						text = "That was... short.",
						typeSpeed = 0.03
					},
					
					{endDialogue = true}

				}
			}
		}
	},

	-------------------------------------------------
	-- AFFECTION CHECK
	-------------------------------------------------

	{
		["if"] = { Affection_Ayaka = { gte = 3 } },

		["then"] = {

			{
				speaker = "Ayaka",
				text = "Anyway... I guess you're not <i>that</i> bad.",
				typeSpeed = 0.03
			},

			{
				speaker = "Ayaka",
				text = "Maybe I'll see you around.",
				typeSpeed = 0.02,
				present = {
					anim = "Lean",
					face = "Squint"
				}
			}

		},

		["else"] = {

			{
				speaker = "Ayaka",
				text = "Well... this was weird.",
				typeSpeed = 0.03
			}

		}
	},

	-------------------------------------------------
	-- PERSISTENT STORY PROGRESSION
	-------------------------------------------------

	{
		completeChapter = 1
	},

	{
		setCurrentChapter = 2
	},

	-------------------------------------------------
	-- FINAL LINE
	-------------------------------------------------

	{
		speaker = "Ayaka",
		text = "See you around.",
		typeSpeed = 0.02
	}

}