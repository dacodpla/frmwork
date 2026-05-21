local DataManager = {}

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local DefaultData = require(script.Parent.DefaultData)

local DATASTORE_NAME = "VN_PlayerData_v1"
local AUTOSAVE_INTERVAL = 120

local Store = DataStoreService:GetDataStore(DATASTORE_NAME)

local PlayerData = {}

DataManager.PlayerLoaded = Instance.new("BindableEvent")

-------------------------------------------------
-- Utilities
-------------------------------------------------

local function deepCopy(tbl)
	local copy = {}

	for k, v in pairs(tbl) do
		if type(v) == "table" then
			copy[k] = deepCopy(v)
		else
			copy[k] = v
		end
	end

	return copy
end

-------------------------------------------------
-- Loading
-------------------------------------------------

function DataManager:Load(player)
	
	print("Loading data for", player.Name)

	local key = "player_" .. player.UserId

	local success, data = pcall(function()
		return Store:GetAsync(key)
	end)

	if success and data then
		PlayerData[player] = data
	else
		PlayerData[player] = deepCopy(DefaultData)
	end
	
	DataManager.PlayerLoaded:Fire(player)
	
end

-------------------------------------------------
-- Saving
-------------------------------------------------

function DataManager:Save(player)

	local data = PlayerData[player]
	if not data then return end

	local key = "player_" .. player.UserId

	pcall(function()
		Store:SetAsync(key, data)
	end)

end

-------------------------------------------------
-- Get data
-------------------------------------------------

function DataManager:Get(player)
	return PlayerData[player]
end

-------------------------------------------------
-- Wipe save
-------------------------------------------------

function DataManager:Wipe(player)

	PlayerData[player] = deepCopy(DefaultData)

	self:Save(player)

end

-------------------------------------------------
-- Player events
-------------------------------------------------

Players.PlayerAdded:Connect(function(player)

	DataManager:Load(player)

end)

Players.PlayerRemoving:Connect(function(player)

	DataManager:Save(player)

	PlayerData[player] = nil

end)

-------------------------------------------------
-- Autosave
-------------------------------------------------

task.spawn(function()

	while true do
		task.wait(AUTOSAVE_INTERVAL)

		for player in pairs(PlayerData) do
			DataManager:Save(player)
		end

	end

end)

-------------------------------------------------
-- Shutdown save
-------------------------------------------------

game:BindToClose(function()

	for player in pairs(PlayerData) do
		DataManager:Save(player)
	end

end)

return DataManager