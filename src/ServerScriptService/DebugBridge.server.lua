local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

-- Safely require DataManager with error handling
local DataManager
local success, err = pcall(function()
	DataManager = require(game.ServerScriptService.Data.DataManager)
end)

if not success then
	warn("[DebugBridge] Failed to load DataManager:", err)
end

-- Ensure Debug folder exists
local debugFolder = ReplicatedStorage:FindFirstChild("Debug")
if not debugFolder then
	debugFolder = Instance.new("Folder")
	debugFolder.Name = "Debug"
	debugFolder.Parent = ReplicatedStorage
end

-- Create or reuse the RemoteFunction
local remote = debugFolder:FindFirstChild("GetPlayerData")
if not remote then
	remote = Instance.new("RemoteFunction")
	remote.Name = "GetPlayerData"
	remote.Parent = debugFolder
end

remote.OnServerInvoke = function(player)
	-- Validate player
	if not player or not player:IsA("Player") then
		warn("[DebugBridge] Invalid player argument")
		return nil
	end

	-- Check if DataManager loaded successfully
	if not DataManager then
		warn("[DebugBridge] DataManager not available")
		return {
			error = "DataManager not loaded";
			PersistentFlags = {};
			Stats = {};
			Progress = {};
		}
	end

	-- Safely get player data
	local success, result = pcall(function()
		return DataManager:Get(player)
	end)

	if not success then
		warn("[DebugBridge] Error getting data for", player.Name, ":", result)
		return {
			error = tostring(result);
			PersistentFlags = {};
			Stats = {};
			Progress = {};
		}
	end

	-- Ensure we have valid data structure
	if not result then
		return {
			error = "No data returned";
			PersistentFlags = {};
			Stats = {};
			Progress = {};
		}
	end

	return result
end

print("[DebugBridge] Initialized successfully")