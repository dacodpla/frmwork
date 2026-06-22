local Players = game:GetService("Players")

local player = Players.LocalPlayer

local DialogueModeController = {}
DialogueModeController.__index = DialogueModeController

function DialogueModeController.new()
	local self = setmetatable({}, DialogueModeController)
	self._active = false
	self._characterState = nil
	self._promptState = {}
	return self
end

local function getHumanoid()
	local character = player.Character
	if not character then return nil end
	return character:FindFirstChildOfClass("Humanoid")
end

local function getAllProximityPrompts()
	local prompts = {}
	for _, instance in ipairs(workspace:GetDescendants()) do
		if instance:IsA("ProximityPrompt") then
			table.insert(prompts, instance)
		end
	end
	return prompts
end

function DialogueModeController:enter()
	if self._active then return end
	self._active = true

	local humanoid = getHumanoid()
	if humanoid then
		self._characterState = {
			WalkSpeed = humanoid.WalkSpeed,
			JumpPower = humanoid.JumpPower,
			AutoRotate = humanoid.AutoRotate,
		}
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.AutoRotate = false
	end

	table.clear(self._promptState)
	for _, prompt in ipairs(getAllProximityPrompts()) do
		self._promptState[prompt] = { Enabled = prompt.Enabled }
		prompt.Enabled = false
	end
end

function DialogueModeController:exit()
	if not self._active then return end
	self._active = false

	if self._characterState then
		local humanoid = getHumanoid()
		if humanoid then
			humanoid.WalkSpeed = self._characterState.WalkSpeed
			humanoid.JumpPower = self._characterState.JumpPower
			humanoid.AutoRotate = self._characterState.AutoRotate
		end
		self._characterState = nil
	end

	for prompt, state in pairs(self._promptState) do
		if prompt and prompt.Parent then
			prompt.Enabled = state.Enabled
		end
	end
	table.clear(self._promptState)
end

function DialogueModeController:isActive()
	return self._active
end

return DialogueModeController
