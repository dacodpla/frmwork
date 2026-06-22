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
		warn("[FlagRegistry] Unknown flag: '" .. tostring(name) .. "' — defaulting to 'flag'. Add it to FlagRegistry.Definitions.")
		return "flag"
	end
	return def.type
end

function FlagRegistry:declare(name, flagType)
	if not self.Definitions[name] then
		self.Definitions[name] = { type = flagType or "flag" }
	end
end

return FlagRegistry