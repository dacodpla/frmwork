local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataManager = require(script.Parent.DataManager)
local FlagRegistry = require(ReplicatedStorage.Systems.FlagRegistry)

local FlagService = {}

local function getData(player)
	local data = DataManager:Get(player)
	if not data then error("FlagService: Player data not loaded for " .. player.Name) end
	return data
end

function FlagService:SetFlag(player, flagName, value)
	assert(FlagRegistry:GetType(flagName) == "flag", "SetFlag used on non-flag: " .. flagName)
	local data = getData(player)
	data.PersistentFlags = data.PersistentFlags or {}
	data.PersistentFlags[flagName] = value
	return value
end

function FlagService:GetFlag(player, flagName)
	local data = getData(player)
	if data.PersistentFlags and data.PersistentFlags[flagName] ~= nil then
		return data.PersistentFlags[flagName]
	end
	if data.Stats and data.Stats[flagName] ~= nil then
		return data.Stats[flagName]
	end
	if flagName == "CurrentChapter" then
		return data.Progress.CurrentChapter
	end
	local chapter = string.match(flagName, "^CompletedChapter_(%d+)$")
	if chapter then
		return data.Progress.CompletedChapters[tonumber(chapter)]
	end
	return nil
end

function FlagService:HasFlag(player, flagName)
	assert(type(flagName) == "string" and #flagName > 0, "Flag name must be a non-empty string")
	return getData(player).PersistentFlags[flagName] == true
end

function FlagService:AddStat(player, statName, amount)
	assert(FlagRegistry:GetType(statName) == "stat", "AddStat used on non-stat: " .. statName)
	local data = getData(player)
	data.Stats = data.Stats or {}
	local newValue = (data.Stats[statName] or 0) + amount
	data.Stats[statName] = newValue
	return newValue
end

function FlagService:GetStat(player, statName)
	assert(type(statName) == "string" and #statName > 0, "Stat name must be a non-empty string")
	return getData(player).Stats[statName] or 0
end

function FlagService:SetCurrentChapter(player, chapter)
	assert(type(chapter) == "number", "Chapter must be number")
	getData(player).Progress.CurrentChapter = chapter
end

function FlagService:CompleteChapter(player, chapter)
	assert(type(chapter) == "number", "Chapter must be number")
	getData(player).Progress.CompletedChapters[chapter] = true
end

function FlagService:IsChapterComplete(player, chapter)
	assert(type(chapter) == "number", "Chapter must be number")
	return getData(player).Progress.CompletedChapters[chapter] == true
end

function FlagService:GetCurrentChapter(player)
	return getData(player).Progress.CurrentChapter
end

return FlagService
