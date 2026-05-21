-- TestDialogue.lua
-- Simple dialogue for UI testing

return {
	{
		persistFlag = "TestFlag"
	},
	{
		["if"] = { TestFlag = true },
		["then"] = {
	{ text = "FLAG WORKED" }
	},
		["else"] = {
			{ speaker = "Takumi", text = "Do I know you?" }
		}
	},

--	{
--		speaker = "Takumi",
--		text = "What do you want to do?"
--	},

--	{
--		choices = {
--			{
--				text = "Smile",
--				next = {
--					{ speaker = "Takumi", text = "Heh. You're weird." }
--				}
--			},
--			{
--				text = "Stay silent",
--				next = {
--					{ speaker = "Takumi", text = "..." }
--				}
--			},
--			{
--				text = "Leave",
--				next = {
--					{ speaker = "Takumi", text = "Oh. Okay." }
--				}
--			}
--		}
--	},

--	{
--		speaker = "Takumi",
--		text = "See you around.",
--		present = {
--			anim = "Lean",
--			face = "Squint"

--		}
--	}
}
