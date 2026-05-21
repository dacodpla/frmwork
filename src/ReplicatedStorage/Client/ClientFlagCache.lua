local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remote = ReplicatedStorage.Remotes.FlagRemote

local ClientFlagCache = {}
local flags = {}

-------------------------------------------------
-- LOAD ALL FLAGS
-------------------------------------------------

Remote.OnClientEvent:Connect(function(action, ...)

	if action == "LoadFlags" then
		local serverFlags = ...
		flags = serverFlags or {}

		print("[ClientFlagCache] Loaded flags:", flags)

	elseif action == "UpdateFlag" then
		local name, value = ...
		flags[name] = value

		print("[ClientFlagCache] Updated:", name, value)
	end

end)

-------------------------------------------------
-- API
-------------------------------------------------

function ClientFlagCache:Get(name)
	return flags[name]
end

function ClientFlagCache:GetAll()
	return flags
end

return ClientFlagCache