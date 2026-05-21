local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remote = ReplicatedStorage.Remotes.FlagRemote
local Cache = require(script.Parent.ClientFlagCache)

local FlagProvider = {}

-------------------------------------------------
-- GET (READ FROM CACHE)
-------------------------------------------------

function FlagProvider:Get(name)
	return Cache:Get(name)
end

-------------------------------------------------
-- SET (WRITE TO SERVER)
-------------------------------------------------

function FlagProvider:Set(name, value)
	Remote:FireServer("SetFlag", name, value)
end

function FlagProvider:Add(name, amount)
	Remote:FireServer("AddStat", name, amount)
end

return FlagProvider