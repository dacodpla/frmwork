---- PlayerSpeakerResolver
---- Centralized policy for identifying and naming the player speaker

--local Players = game:GetService("Players")
--local player = Players.LocalPlayer

--local Resolver = {}

----------------------------------------------------
---- CONFIGURATION
----------------------------------------------------

--Resolver.Mode = "You"
---- "You"      → display as "You"
---- "Fixed"    → fixed name
---- "Custom"   → player-chosen name (stubbed)

--Resolver.FixedName = "Player"

----------------------------------------------------
---- INTERNAL
----------------------------------------------------

--function Resolver.isPlayer(step)
--	if not step then return false end

--	-- nil speaker = player (confirmed)
--	if step.speaker == nil then
--		return true
--	end

--	if step.speaker == "Player" or step.speaker == "@player" then
--		return true
--	end

--	return false
--end

--function Resolver.getDisplayName()
--	if Resolver.Mode == "You" then
--		return "You"
--	end

--	if Resolver.Mode == "Fixed" then
--		return Resolver.FixedName
--	end

--	if Resolver.Mode == "Custom" then
--		-- Future: datastore-backed profile name
--		return Resolver.FixedName
--	end

--	return "You"
--end

--return Resolver
