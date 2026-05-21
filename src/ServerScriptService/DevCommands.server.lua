local Players = game:GetService("Players")

local DataManager = require(game.ServerScriptService.Data.DataManager)

Players.PlayerAdded:Connect(function(player)

	player.Chatted:Connect(function(message)

		if message == "/wipe" then
			DataManager:Wipe(player)
			print("Save wiped for", player.Name)
		end

	end)

end)