local FlagRegistry = {}

FlagRegistry.Definitions = {

	-- FLAGS (booleans)
	MetAyaka = { type = "flag" },
	DidQuest_Intro = { type = "flag" },

	-- STATS (numbers)
	Affection_Ayaka = { type = "stat" },
	SpamStat = { type = "stat" },
	TestValue = { type = "stat" },
	RudePoints = { type = "stat" },

	-- PROGRESSION
	CurrentChapter = { type = "stat" },

}

-------------------------------------------------
-- GET TYPE
-------------------------------------------------

function FlagRegistry:GetType(name)
	local def = self.Definitions[name]

	if not def then
		error("FlagRegistry: Unknown key -> " .. name)
	end

	return def.type
end

return FlagRegistry