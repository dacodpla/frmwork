local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local player = Players.LocalPlayer
local animFolder = ReplicatedStorage:WaitForChild("PlayerAnimations")

local idleAnim = animFolder:WaitForChild("Idle")
local walkAnim = animFolder:WaitForChild("Walk")

local function killAnimate(character)
	-- Destroy immediately if already present, and keep a guard for the race
	-- where Animate hasn't parented yet — both run, not either/or
	local existing = character:FindFirstChild("Animate")
	if existing then existing:Destroy() end

	local conn
	conn = character.ChildAdded:Connect(function(child)
		if child.Name == "Animate" then
			child:Destroy()
			conn:Disconnect()
		end
	end)
end

local function playAnimation(trackToPlay, trackToStop)
	if trackToStop.IsPlaying then trackToStop:Stop(0) end
	if not trackToPlay.IsPlaying then trackToPlay:Play(0) end
end

local function setupCharacter(character)
	killAnimate(character)

	local humanoid = character:WaitForChild("Humanoid")

	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	-- Flush any default tracks that snuck in before we got here
	for _, track in animator:GetPlayingAnimationTracks() do
		track:Stop(0)
	end

	local idleTrack = animator:LoadAnimation(idleAnim)
	local walkTrack = animator:LoadAnimation(walkAnim)
	idleTrack.Priority = Enum.AnimationPriority.Core
	walkTrack.Priority = Enum.AnimationPriority.Core

	-- Tag tracks so other systems know not to clobber them
	CollectionService:AddTag(idleTrack, "PersistentAnimation")
	CollectionService:AddTag(walkTrack, "PersistentAnimation")

	playAnimation(idleTrack, walkTrack)

	humanoid.Running:Connect(function(speed)
		if speed > 0.1 then
			playAnimation(walkTrack, idleTrack)
		else
			playAnimation(idleTrack, walkTrack)
		end
	end)

	humanoid.Died:Connect(function()
		if walkTrack.IsPlaying then walkTrack:Stop(0) end
		if idleTrack.IsPlaying then idleTrack:Stop(0) end
	end)
end

if player.Character then
	setupCharacter(player.Character)
end
player.CharacterAdded:Connect(setupCharacter)
