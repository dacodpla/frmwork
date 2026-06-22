-- FlagBridge.server.lua

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remote = ReplicatedStorage.Remotes.FlagRemote
local FlagService = require(script.Parent.FlagService)
local DataManager = require(script.Parent.DataManager)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FlagRegistry = require(ReplicatedStorage.Systems.FlagRegistry)

-------------------------------------------------
-- HELPERS
-------------------------------------------------

local function getAuthoritativeValue(player, flagName)
	local data = DataManager:Get(player)
	if not data then return nil end

	-- 🔥 HANDLE SPECIAL CASES FIRST (KEEP THESE)

	if flagName == "CurrentChapter" then
		return data.Progress and data.Progress.CurrentChapter
	end

	local chapter = string.match(flagName, "^CompletedChapter_(%d+)$")
	if chapter then
		return data.Progress 
			and data.Progress.CompletedChapters 
			and data.Progress.CompletedChapters[tonumber(chapter)]
	end

	-- 🔥 THEN USE TYPE SYSTEM

	local type = FlagRegistry:GetType(flagName)

	if type == "stat" then
		return data.Stats and data.Stats[flagName] or 0
	end

	if type == "flag" then
		return data.PersistentFlags and data.PersistentFlags[flagName]
	end

	return nil
end

-------------------------------------------------
-- SAFE SEND
-------------------------------------------------

local function sendUpdate(player, flagName)
	local value = getAuthoritativeValue(player, flagName)

	if value == nil then
		warn("[FlagBridge] BLOCKED NIL:", flagName)
		return
	end

	-- Debug visibility (optional but useful)
	print("[FlagBridge] Update →", flagName, value)

	Remote:FireClient(player, "UpdateFlag", flagName, value)
end

-------------------------------------------------
-- PLAYER LOAD
-------------------------------------------------

Players.PlayerAdded:Connect(function(player)

	local connection
	connection = DataManager.PlayerLoaded.Event:Connect(function(loadedPlayer)
		if loadedPlayer ~= player then return end
		connection:Disconnect()

		local data = DataManager:Get(player)
		if not data then return end

		local flags = {}

		-- Persistent
		for k, v in pairs(data.PersistentFlags or {}) do
			flags[k] = v
		end

		-- Stats
		for k, v in pairs(data.Stats or {}) do
			flags[k] = v
		end

		-- Progress
		if data.Progress then
			flags.CurrentChapter = data.Progress.CurrentChapter

			for chapter, completed in pairs(data.Progress.CompletedChapters or {}) do
				flags["CompletedChapter_" .. chapter] = completed
			end
		end

		print("[SERVER] Sending flags:", flags)

		Remote:FireClient(player, "LoadFlags", flags)
	end)

end)

-------------------------------------------------
-- REMOTE HANDLER (FINAL)
-------------------------------------------------

Remote.OnServerEvent:Connect(function(player, action, ...)

	if action == "SetFlag" then
		local flagName, value = ...

		FlagService:SetFlag(player, flagName, value)
		sendUpdate(player, flagName)

	elseif action == "AddStat" then
		local statName, amount = ...

		FlagService:AddStat(player, statName, amount)
		sendUpdate(player, statName)

	elseif action == "SetChapter" then
		local chapter = ...

		FlagService:SetCurrentChapter(player, chapter)
		sendUpdate(player, "CurrentChapter")

	elseif action == "CompleteChapter" then
		local chapter = ...

		FlagService:CompleteChapter(player, chapter)

		local key = "CompletedChapter_" .. chapter
		sendUpdate(player, key)

	else
		warn("[FlagBridge] Unknown action:", action)
	end

end)