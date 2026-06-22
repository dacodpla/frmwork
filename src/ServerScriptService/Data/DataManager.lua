local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local DefaultData = require(script.Parent.DefaultData)

local DATASTORE_NAME = "VN_PlayerData_v1"
local AUTOSAVE_INTERVAL = 120

local Store = DataStoreService:GetDataStore(DATASTORE_NAME)
local PlayerData = {}

local DataManager = {}

DataManager.PlayerLoaded = Instance.new("BindableEvent")

local function deepCopy(tbl)
	local copy = {}
	for k, v in pairs(tbl) do
		copy[k] = type(v) == "table" and deepCopy(v) or v
	end
	return copy
end

function DataManager:Load(player)
	local key = "player_" .. player.UserId
	local success, data = pcall(function()
		return Store:GetAsync(key)
	end)
	PlayerData[player] = (success and data) and data or deepCopy(DefaultData)
	DataManager.PlayerLoaded:Fire(player)
end

function DataManager:Save(player)
	local data = PlayerData[player]
	if not data then return end
	pcall(function()
		Store:SetAsync("player_" .. player.UserId, data)
	end)
end

function DataManager:Get(player)
	return PlayerData[player]
end

function DataManager:Wipe(player)
	PlayerData[player] = deepCopy(DefaultData)
	self:Save(player)
end

Players.PlayerAdded:Connect(function(player) DataManager:Load(player) end)

Players.PlayerRemoving:Connect(function(player)
	DataManager:Save(player)
	PlayerData[player] = nil
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for player in pairs(PlayerData) do DataManager:Save(player) end
	end
end)

game:BindToClose(function()
	for player in pairs(PlayerData) do DataManager:Save(player) end
end)

return DataManager
