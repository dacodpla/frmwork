return {
	{
		speaker = "Ayaka",
		text = 123 -- ❌ not string
	},
	{
		["if"] = {
			var = "affection",
			op = "=>", -- ❌ invalid operator
			value = 5
		},
		["then"] = 99 -- ❌ jump out of range
	},
	{
		choices = {
			{
				next = 3 -- ❌ missing text
			}
		}
	},
	{
		add = {
			affection = "a lot" -- ❌ must be number
		}
	}
}
