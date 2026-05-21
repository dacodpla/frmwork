return {
	{ set = { affection = 5 } },

	{
		["if"] = { affection = ">= 5" },
		["then"] = {
			{ speaker = "Ayaka", text = "SYNC WORKS" }
		},
		["else"] = {
			{ speaker = "Ayaka", text = "BROKEN" }
		}
	}
}