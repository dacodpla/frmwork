---- FlagSystemDeepDebug.client.lua
---- UPDATED FOR CURRENT FLAG SYSTEM (CLIENT-DRIVEN)

--local ReplicatedStorage = game:GetService("ReplicatedStorage")

--local FlagClient = require(ReplicatedStorage.Systems.FlagClient)

---------------------------------------------------
---- CONFIG
---------------------------------------------------

--local WAIT_TIME = 1
--local TRACE_ID = 0

---------------------------------------------------
---- UTIL
---------------------------------------------------

--local function nextTrace()
--	TRACE_ID += 1
--	return TRACE_ID
--end

--local function log(tag, ...)
--	print(string.format("[%s][%0.3f]", tag, os.clock()), ...)
--end

--local function snapshotFlags()
--	local flags = FlagClient:GetAll()
--	local copy = {}

--	for k, v in pairs(flags) do
--		copy[k] = v
--	end

--	return copy
--end

--local function diff(before, after)
--	local changes = {}

--	for k, v in pairs(after) do
--		if before[k] ~= v then
--			table.insert(changes, k .. ": " .. tostring(before[k]) .. " -> " .. tostring(v))
--		end
--	end

--	return changes
--end

---------------------------------------------------
---- EVENT LISTENERS
---------------------------------------------------

--FlagClient.FlagChanged.Event:Connect(function(name, value)
--	log("CLIENT_EVENT", name, "=", value)
--end)

---------------------------------------------------
---- CORE TEST WRAPPER
---------------------------------------------------

--local function runTest(name, fn)
--	print("\n==============================")
--	print("TEST:", name)
--	print("==============================")

--	local trace = nextTrace()

--	local before = snapshotFlags()
--	log("BEFORE", before)

--	-- 🔥 PROTECTED EXECUTION
--	local success, err = pcall(function()
--		fn(trace)
--	end)

--	if not success then
--		log("ERROR", err)
--	end

--	task.wait(WAIT_TIME)

--	local after = snapshotFlags()
--	log("AFTER", after)

--	local changes = diff(before, after)

--	if #changes == 0 then
--		log("RESULT", "⚠️ NO CHANGE DETECTED")
--	else
--		for _, c in ipairs(changes) do
--			log("CHANGE", c)
--		end
--	end
--end

---------------------------------------------------
---- TEST CASES
---------------------------------------------------

--task.spawn(function()
--	print("\n===== WAITING FOR FLAG LOAD =====")
--	repeat task.wait() until FlagClient.Loaded

--	task.wait(1)

--	-------------------------------------------------
--	-- TEST 1: SET FLAG (VALID)
--	-------------------------------------------------
--	runTest("SetFlag HasMet_Ayaka -> true", function(trace)
--		local before = FlagClient:Get("HasMet_Ayaka")
--		log("INTENT", "Set HasMet_Ayaka from", before, "to true", "Trace:", trace)

--		FlagClient:SetFlag("HasMet_Ayaka", true)
--	end)

--	-------------------------------------------------
--	-- TEST 2: ADD STAT (VALID)
--	-------------------------------------------------
--	runTest("AddStat Affection_Ayaka +1", function(trace)
--		local before = FlagClient:Get("Affection_Ayaka")
--		log("INTENT", "Add +1 to Affection_Ayaka (was " .. tostring(before) .. ")", "Trace:", trace)

--		FlagClient:AddStat("Affection_Ayaka", 1)
--	end)

--	-------------------------------------------------
--	-- TEST 3: SPAM ADD (VALID)
--	-------------------------------------------------
--	runTest("Spam AddStat x5", function(trace)
--		for i = 1, 5 do
--			FlagClient:AddStat("SpamStat", 1)
--		end
--	end)

--	-------------------------------------------------
--	-- TEST 4: INVALID TYPE (should error)
--	-------------------------------------------------
--	runTest("INVALID: SetFlag with number", function(trace)
--		log("INTENT", "This should ERROR (correct behavior)")

--		FlagClient:SetFlag("HasMet_Ayaka", 123) -- ❌ invalid	
--	end)

--	-------------------------------------------------
--	-- TEST 5: INVALID TYPE (stat misuse)
--	-------------------------------------------------
--	runTest("INVALID: AddStat on flag", function(trace)
--		log("INTENT", "This should ERROR (correct behavior)")

--		FlagClient:AddStat("HasMet_Ayaka", 1) -- ❌ invalid
--	end)

--	-------------------------------------------------
--	-- TEST 6: MIXED OPERATIONS (REALISTIC FLOW)
--	-------------------------------------------------
--	runTest("Mixed Operations Stress", function(trace)
--		FlagClient:SetFlag("HasMet_Ayaka", true)

--		for i = 1, 3 do
--			FlagClient:AddStat("SpamStat", 2)
--			FlagClient:AddStat("SpamStat", -1)
--		end
--	end)

--	print("\n===== DEBUG COMPLETE =====")
--end)