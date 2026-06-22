local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local playerGui = player:WaitForChild("PlayerGui")
local gui = playerGui:WaitForChild("ProximityPromptGui")
local root = gui:WaitForChild("Root")
local template = root:WaitForChild("PromptTemplate")

local Animations = require(root:WaitForChild("PromptAnimations"))

local activePrompts = {}

local function getKeyText(prompt)
	if prompt.KeyboardKeyCode ~= Enum.KeyCode.Unknown then
		return prompt.KeyboardKeyCode.Name
	end
	if prompt.GamepadKeyCode ~= Enum.KeyCode.Unknown then
		return prompt.GamepadKeyCode.Name
	end
	return ""
end

local function getPromptWorldPosition(prompt)
	local parent = prompt.Parent
	if parent:IsA("BasePart") then return parent.Position end
	if parent:IsA("Model") then
		local primary = parent.PrimaryPart
		if primary then return primary.Position end
	end
	return nil
end

local function onPromptShown(prompt)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then return end
	if activePrompts[prompt] then return end

	local ui = template:Clone()
	ui.Name = "Prompt_" .. prompt.Name
	ui.Visible = false
	ui.AnchorPoint = Vector2.new(0.5, 1)
	ui.Parent = root

	local actionKey = ui:FindFirstChild("ActionKey")
	if actionKey then actionKey.Text = getKeyText(prompt) end

	local actionText = ui:FindFirstChild("ActionText")
	if actionText then actionText.Text = prompt.ActionText or "" end

	local objectText = ui:FindFirstChild("ObjectText")
	if objectText then objectText.Text = prompt.ObjectText or "" end

	Animations.PlaySpawn(ui)
	local pulseTween = Animations.StartIdlePulse(ui)

	activePrompts[prompt] = { ui = ui, pulseTween = pulseTween }
end

local function onPromptHidden(prompt)
	local entry = activePrompts[prompt]
	if not entry then return end

	local ui = entry.ui
	if ui then
		Animations.StopIdlePulse(ui)
		Animations.PlayDespawn(ui, function()
			if ui then ui:Destroy() end
		end)
	end

	activePrompts[prompt] = nil
end

local REFERENCE_DISTANCE = 20
local OFFSET_PER_STUD = -1

RunService.RenderStepped:Connect(function()
	for prompt, entry in pairs(activePrompts) do
		local ui = entry.ui
		if not ui or not ui.Parent then
			activePrompts[prompt] = nil
			continue
		end

		local worldPos = getPromptWorldPosition(prompt)
		if not worldPos then
			ui.Visible = false
			continue
		end

		local screenPos, onScreen = camera:WorldToViewportPoint(worldPos)
		if not onScreen then
			ui.Visible = false
			continue
		end

		local uiOffset = prompt.UIOffset
		local distance = (worldPos - camera.CFrame.Position).Magnitude
		local offsetX = screenPos.X + uiOffset.X
		local offsetY = screenPos.Y + uiOffset.Y + (distance - REFERENCE_DISTANCE) * OFFSET_PER_STUD

		ui.Visible = true
		ui.Position = UDim2.fromOffset(offsetX, offsetY)
	end
end)

ProximityPromptService.PromptShown:Connect(onPromptShown)
ProximityPromptService.PromptHidden:Connect(onPromptHidden)
