local FlagService = {}

local DataManager = require(script.Parent.DataManager)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FlagRegistry = require(ReplicatedStorage.Systems.FlagRegistry)

-------------------------------------------------
-- Internal validation
-------------------------------------------------

local function getDataOrError(player)

	local data = DataManager:Get(player)

	if not data then
		error("FlagService: Player data not loaded for " .. player.Name)
	end

	return data

end

local function validateName(name)

	assert(type(name) == "string", "Flag/Stat name must be a string")
	assert(#name > 0, "Flag/Stat name cannot be empty")

end

-------------------------------------------------
-- Persistent Flags
-------------------------------------------------

function FlagService:SetFlag(player, flagName, value)

	assert(FlagRegistry:GetType(flagName) == "flag",
		"SetFlag used on non-flag: " .. flagName)

	local data = DataManager:Get(player)

	data.PersistentFlags = data.PersistentFlags or {}
	data.PersistentFlags[flagName] = value

	return value
end


function FlagService:GetFlag(player, flagName)
	local data = DataManager:Get(player)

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

	validateName(flagName)

	local data = getDataOrError(player)

	return data.PersistentFlags[flagName] == true

end

-------------------------------------------------
-- Stats
-------------------------------------------------

function FlagService:SetStat(player, statName, value)

	validateName(statName)

	assert(type(value) == "number", "Stat value must be a number")

	local data = getDataOrError(player)

	data.Stats[statName] = value

end


function FlagService:AddStat(player, statName, amount)

	assert(FlagRegistry:GetType(statName) == "stat",
		"AddStat used on non-stat: " .. statName)

	local data = DataManager:Get(player)

	data.Stats = data.Stats or {}

	local current = data.Stats[statName] or 0
	local newValue = current + amount

	data.Stats[statName] = newValue

	return newValue
end


function FlagService:GetStat(player, statName)

	validateName(statName)

	local data = getDataOrError(player)

	return data.Stats[statName] or 0

end

-------------------------------------------------
-- Chapter Progress
-------------------------------------------------

function FlagService:SetCurrentChapter(player, chapter)

	assert(type(chapter) == "number", "Chapter must be number")

	local data = getDataOrError(player)

	data.Progress.CurrentChapter = chapter

end


function FlagService:CompleteChapter(player, chapter)

	assert(type(chapter) == "number", "Chapter must be number")

	local data = getDataOrError(player)

	data.Progress.CompletedChapters[chapter] = true

end


function FlagService:IsChapterComplete(player, chapter)

	assert(type(chapter) == "number", "Chapter must be number")

	local data = getDataOrError(player)

	return data.Progress.CompletedChapters[chapter] == true

end


function FlagService:GetCurrentChapter(player)

	local data = getDataOrError(player)

	return data.Progress.CurrentChapter

end

return FlagService