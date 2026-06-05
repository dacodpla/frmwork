local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local DataManager
local ok, err = pcall(function()
	DataManager = require(game.ServerScriptService.Data.DataManager)
end)
if not ok then
	warn("[DebugBridge] Failed to load DataManager:", err)
end

local debugFolder = ReplicatedStorage:FindFirstChild("Debug")
if not debugFolder then
	debugFolder = Instance.new("Folder")
	debugFolder.Name = "Debug"
	debugFolder.Parent = ReplicatedStorage
end

local remote = debugFolder:FindFirstChild("GetPlayerData")
if not remote then
	remote = Instance.new("RemoteFunction")
	remote.Name = "GetPlayerData"
	remote.Parent = debugFolder
end

local emptyData = { error = ""; PersistentFlags = {}; Stats = {}; Progress = {} }

remote.OnServerInvoke = function(player)
	if not player or not player:IsA("Player") then
		warn("[DebugBridge] Invalid player argument")
		return nil
	end

	if not DataManager then
		local result = table.clone(emptyData)
		result.error = "DataManager not loaded"
		return result
	end

	local success, result = pcall(function()
		return DataManager:Get(player)
	end)

	if not success then
		warn("[DebugBridge] Error getting data for", player.Name, ":", result)
		local data = table.clone(emptyData)
		data.error = tostring(result)
		return data
	end

	if not result then
		local data = table.clone(emptyData)
		data.error = "No data returned"
		return data
	end

	return result
end
