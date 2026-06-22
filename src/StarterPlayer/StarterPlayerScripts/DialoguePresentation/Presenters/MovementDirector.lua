local RunService        = game:GetService("RunService")
local Workspace         = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DialogueRunner  = require(ReplicatedStorage:WaitForChild("DialogueRunner"))
local SpeakerRegistry = require(script.Parent:WaitForChild("SpeakerRegistry"))

local WaypointsFolder = Workspace:WaitForChild("Waypoints")

local WALK_SPEED = 8  -- studs per second

local activeConnections = {}  -- model -> RBXScriptConnection
local walkTracks        = {}  -- model -> AnimationTrack (loaded once, reused)

local M = {}

local function getAnimator(model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	return hum and hum:FindFirstChildOfClass("Animator")
end

-- Loads the walk track on first use and caches it.
-- Reads WalkAnimation attribute from the model, falls back to "Walk".
local function getWalkTrack(model)
	if walkTracks[model] then return walkTracks[model] end
	local animator = getAnimator(model)
	if not animator then return nil end
	local folder   = model:FindFirstChild("Animations")
	if not folder  then return nil end
	local animName = model:GetAttribute("WalkAnimation") or "Walk"
	local anim     = folder:FindFirstChild(animName)
	if not anim    then return nil end
	local track = animator:LoadAnimation(anim)
	track.Priority = Enum.AnimationPriority.Action
	track.Looped   = true
	walkTracks[model] = track
	return track
end

-- Stops movement and walk animation for a model.
-- Safe to call even if nothing is active.
local function cancelMove(model)
	local conn = activeConnections[model]
	if conn then
		conn:Disconnect()
		activeConnections[model] = nil
	end
	local track = walkTracks[model]
	if track and track.IsPlaying then
		track:Stop(0.1)
	end
end

function M.init(hub)
	-- npcMove is immediate: fires movement and runner advances right away.
	-- The Heartbeat loop and walk animation run independently while dialogue continues.
	DialogueRunner.registerStepHandler("npcMove", function(_runner, step)
		local cfg = step.npcMove

		local model = SpeakerRegistry[cfg.speaker]
		if not model then
			warn("[MovementDirector] Speaker not found: " .. tostring(cfg.speaker))
			return
		end

		if not model.PrimaryPart then
			warn("[MovementDirector] Model has no PrimaryPart: " .. tostring(cfg.speaker))
			return
		end

		local waypoint = WaypointsFolder:FindFirstChild(cfg.waypoint)
		if not waypoint then
			warn("[MovementDirector] Waypoint not found: " .. tostring(cfg.waypoint))
			return
		end

		-- Cancel any movement already in progress for this model.
		cancelMove(model)

		local startPos   = model:GetPivot().Position
		local targetPos  = waypoint.Position
		-- Walk on flat ground — keep the model's current Y.
		local flatTarget = Vector3.new(targetPos.X, startPos.Y, targetPos.Z)
		local distance   = (flatTarget - startPos).Magnitude

		if distance < 0.1 then return end

		local duration  = distance / WALK_SPEED
		local direction = (flatTarget - startPos).Unit
		local startTime = tick()

		-- Play walk animation. Action priority overrides CharacterAnimator's Idle.
		-- When movement completes, cancelMove() stops it and Idle resumes naturally.
		local walkTrack = getWalkTrack(model)
		if walkTrack and not walkTrack.IsPlaying then
			walkTrack:Play(0.1)
		end

		-- Heartbeat loop: direct PivotTo — reliable, no physics dependency.
		activeConnections[model] = RunService.Heartbeat:Connect(function()
			local alpha = math.min((tick() - startTime) / duration, 1)
			local pos   = startPos:Lerp(flatTarget, alpha)
			model:PivotTo(CFrame.lookAt(pos, pos + direction))

			if alpha >= 1 then
				cancelMove(model)
			end
		end)
	end)

	hub:registerResetter(function()
		for model in pairs(activeConnections) do
			cancelMove(model)
		end
	end)
end

return M
