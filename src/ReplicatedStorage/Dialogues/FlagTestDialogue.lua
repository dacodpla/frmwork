return {
	{ speaker = "NPC", text = "This line should only appear once." },
	{ setFlag = "FlagTestDialogueCompleted" },

	{
		ifFlag = "FlagTestDialogueCompleted",
		["then"] = {}, -- do nothing
		["else"] = {
			{ speaker = "NPC", text = "If you see this again, flags are broken." }
		}
	},
	{ speaker = "NPC", text = "Hi Again" },
}
