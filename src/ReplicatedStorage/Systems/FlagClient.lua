local FlagClient = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remote = ReplicatedStorage.Remotes.FlagRemote
local FlagRegistry = require(ReplicatedStorage.Systems.FlagRegistry)

FlagClient.Loaded = false

-- Local cache (source of truth for client)
FlagClient.Flags = {}

-- 🔥 NEW: signal for reactive systems (UI, presentation, etc.)
FlagClient.FlagChanged = Instance.new("BindableEvent")

-------------------------------------------------
-- WRITE FUNCTIONS (Client → Server + Local Sync)
-------------------------------------------------

function FlagClient:SetFlag(flagName, value)
	assert(type(flagName) == "string", "flagName must be string")

	local flagType = FlagRegistry:GetType(flagName)

	if flagType ~= "flag" then
		error("SetFlag used on non-flag: " .. flagName)
	end

	if type(value) ~= "boolean" then
		error("SetFlag requires boolean value for: " .. flagName)
	end

	self.Flags[flagName] = value
	self.FlagChanged:Fire(flagName, value)

	Remote:FireServer("SetFlag", flagName, value)
end

function FlagClient:AddStat(statName, amount)
	assert(type(statName) == "string", "statName must be string")

	local statType = FlagRegistry:GetType(statName)

	if statType ~= "stat" then
		error("AddStat used on non-stat: " .. statName)
	end

	if amount == nil then
		amount = 1
	elseif type(amount) ~= "number" then
		error("AddStat requires number amount for: " .. statName)
	end

	local newValue = (self.Flags[statName] or 0) + amount

	self.Flags[statName] = newValue
	self.FlagChanged:Fire(statName, newValue)

	Remote:FireServer("AddStat", statName, amount)
end

function FlagClient:SetChapter(chapter)
	FlagClient.Flags["CurrentChapter"] = chapter
	FlagClient.FlagChanged:Fire("CurrentChapter", chapter)

	Remote:FireServer("SetChapter", chapter)
end

function FlagClient:CompleteChapter(chapter)
	local key = "CompletedChapter_" .. chapter

	FlagClient.Flags[key] = true
	FlagClient.FlagChanged:Fire(key, true)

	Remote:FireServer("CompleteChapter", chapter)
end

-------------------------------------------------
-- READ FUNCTIONS
-------------------------------------------------

function FlagClient:GetAll()
	return FlagClient.Flags
end

function FlagClient:Get(flagName)
	return FlagClient.Flags[flagName]
end

-------------------------------------------------
-- SERVER → CLIENT SYNC (CRITICAL)
-------------------------------------------------

function FlagClient:Load(flagsTable)
	print("[CLIENT] Flags loaded!", flagsTable)

	FlagClient.Flags = flagsTable or {}
	FlagClient.Loaded = true

	-- 🔥 Fire updates for all flags (useful for UI init)
	for k, v in pairs(FlagClient.Flags) do
		FlagClient.FlagChanged:Fire(k, v)
	end
end

Remote.OnClientEvent:Connect(function(action, ...)

	if action == "LoadFlags" then
		local flagsTable = ...
		FlagClient:Load(flagsTable)

	elseif action == "UpdateFlag" then
		-- ✅ FIXED: correct unpacking
		local key, value = ...

		FlagClient.Flags[key] = value
		FlagClient.FlagChanged:Fire(key, value)
	end

end)

return FlagClient