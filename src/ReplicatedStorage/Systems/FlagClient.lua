local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remote = ReplicatedStorage.Remotes.FlagRemote
local FlagRegistry = require(ReplicatedStorage.Systems.FlagRegistry)

local FlagClient = {}

FlagClient.Loaded = false
FlagClient.Flags = {}
FlagClient.FlagChanged = Instance.new("BindableEvent")

function FlagClient:SetFlag(flagName, value)
	assert(type(flagName) == "string", "flagName must be string")
	assert(FlagRegistry:GetType(flagName) == "flag", "SetFlag used on non-flag: " .. flagName)
	assert(type(value) == "boolean", "SetFlag requires boolean value for: " .. flagName)

	self.Flags[flagName] = value
	self.FlagChanged:Fire(flagName, value)
	Remote:FireServer("SetFlag", flagName, value)
end

function FlagClient:AddStat(statName, amount)
	assert(type(statName) == "string", "statName must be string")
	assert(FlagRegistry:GetType(statName) == "stat", "AddStat used on non-stat: " .. statName)

	amount = amount ~= nil and amount or 1
	assert(type(amount) == "number", "AddStat requires number amount for: " .. statName)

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

function FlagClient:GetAll()
	return FlagClient.Flags
end

function FlagClient:Get(flagName)
	return FlagClient.Flags[flagName]
end

function FlagClient:Load(flagsTable)
	FlagClient.Flags = flagsTable or {}
	FlagClient.Loaded = true
	for k, v in pairs(FlagClient.Flags) do
		FlagClient.FlagChanged:Fire(k, v)
	end
end

Remote.OnClientEvent:Connect(function(action, ...)
	if action == "LoadFlags" then
		FlagClient:Load(...)
	elseif action == "UpdateFlag" then
		local key, value = ...
		FlagClient.Flags[key] = value
		FlagClient.FlagChanged:Fire(key, value)
	end
end)

return FlagClient
