local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local animFolder = ReplicatedStorage:WaitForChild("PlayerAnimations")

local idleId = animFolder:WaitForChild("Idle").AnimationId
local walkId = animFolder:WaitForChild("Walk").AnimationId

local function setAnim(parent, name, id)
	local existing = parent:FindFirstChild(name)
	if existing then existing:Destroy() end
	local anim = Instance.new("Animation")
	anim.Name = name
	anim.AnimationId = id
	anim.Parent = parent
end

local function getOrCreate(parent, name)
	local child = parent:FindFirstChild(name)
	if not child then
		child = Instance.new("Folder")
		child.Name = name
		child.Parent = parent
	end
	return child
end

local function applyAnimations(character)
	local animate = character:WaitForChild("Animate")
	task.wait() -- let Animate script finish its synchronous init before we modify it
	setAnim(getOrCreate(animate, "idle"), "Animation1", idleId)
	setAnim(getOrCreate(animate, "walk"), "WalkAnim", walkId)
end

applyAnimations(player.Character or player.CharacterAdded:Wait())
player.CharacterAdded:Connect(applyAnimations)
