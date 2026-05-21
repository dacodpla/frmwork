---- ViewportAnimationDebug.lua
---- Self-starting debug script
---- DELETE after use

--local Players = game:GetService("Players")
--local RunService = game:GetService("RunService")
--local ReplicatedStorage = game:GetService("ReplicatedStorage")

--local player = Players.LocalPlayer
--local ps = player:WaitForChild("PlayerScripts")

--local DialogueService =
--	require(ps:WaitForChild("DialogueService"))

--local PresentationRoot =
--	ps:WaitForChild("DialoguePresentation")

--local SpeakerRegistry =
--	require(PresentationRoot:WaitForChild("Presenters"):WaitForChild("SpeakerRegistry"))

--local ViewportController =
--	require(PresentationRoot:WaitForChild("Presenters"):WaitForChild("ViewportController"))

---- Helper function to resolve dialogue by ID (same as DialogueTriggerAdapter)
--local function resolveDialogue(dialogueId)
--	local dialoguesFolder = ReplicatedStorage:FindFirstChild("Dialogues")
--	if not dialoguesFolder then
--		warn("Dialogues folder not found in ReplicatedStorage")
--		return nil
--	end
	
--	local module = dialoguesFolder:FindFirstChild(dialogueId)
--	if not module or not module:IsA("ModuleScript") then
--		warn("Dialogue not found or not a ModuleScript:", dialogueId)
--		return nil
--	end
	
--	local ok, result = pcall(require, module)
--	if not ok then
--		warn("Failed to require dialogue:", dialogueId, result)
--		return nil
--	end
	
--	return result
--end

--print("=== VIEWPORT ANIMATION DEBUG START ===")

---------------------------------------------------
---- Start dialogue manually
---------------------------------------------------

--print("→ Resolving TestDialogue")
--local testDialogue = resolveDialogue("TestDialogue")

--if not testDialogue then
--	warn("✖ Could not resolve TestDialogue")
--	return
--end

--print("→ Requesting TestDialogue start")
--local success = DialogueService:requestStart(testDialogue)

--if not success then
--	warn("✖ Failed to start dialogue (already active?)")
--	return
--end

--print("✔ Dialogue started successfully")

---------------------------------------------------
---- Wait for dialogue + viewport clone
---------------------------------------------------

--local worldModel
--for _, model in pairs(SpeakerRegistry) do
--	worldModel = model
--	break
--end

--if not worldModel then
--	warn("✖ No speaker models found")
--	return
--end

--print("✔ Speaker:", worldModel.Name)

--local viewportClone = nil
--local timeout = os.clock() + 5

--while os.clock() < timeout do
--	viewportClone =
--		ViewportController.getViewportClone(worldModel)

--	if viewportClone then
--		break
--	end

--	RunService.RenderStepped:Wait()
--end

--if not viewportClone then
--	warn("✖ Viewport clone never spawned")
--	return
--end

--print("✔ Viewport clone spawned:", viewportClone.Name)

---------------------------------------------------
---- Validate animation capability
---------------------------------------------------

--local humanoid = viewportClone:FindFirstChildOfClass("Humanoid")
--if not humanoid then
--	warn("✖ NO Humanoid in viewport clone")
--	return
--end

--print("✔ Humanoid present")

--local animator = humanoid:FindFirstChildOfClass("Animator")
--if not animator then
--	warn("✖ NO Animator under Humanoid")
--	return
--end

--print("✔ Animator present")

---------------------------------------------------
---- Motor6D check
---------------------------------------------------

--local motors = {}
--for _, d in ipairs(viewportClone:GetDescendants()) do
--	if d:IsA("Motor6D") then
--		table.insert(motors, d)
--	end
--end

--print("Motor6D count:", #motors)

--if #motors == 0 then
--	warn("✖ No Motor6Ds — invalid rig")
--	return
--end

---------------------------------------------------
---- Check live motion
---------------------------------------------------

--local motor = motors[1]
--local last = motor.Transform
--local moved = false
--local start = os.clock()

--local conn
--conn = RunService.RenderStepped:Connect(function()
--	if motor.Transform ~= last then
--		moved = true
--	end
--	last = motor.Transform

--	if os.clock() - start > 1.5 then
--		conn:Disconnect()

--		if moved then
--			print("✔ Motor6D transforms ARE changing")
--		else
--			warn("✖ Motor6D transforms are NOT changing")
--		end

--		print("=== VIEWPORT ANIMATION DEBUG END ===")
--	end
--end)
