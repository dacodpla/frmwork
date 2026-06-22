local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local SpeakerRegistry = require(script.Parent.SpeakerRegistry)

local ViewportController = {}
ViewportController.__index = ViewportController

ViewportController._instance = nil
ViewportController._clonesByWorldModel = {}
ViewportController._clonesBySpeaker = {}
ViewportController._currentNPCSpeaker = nil
ViewportController._onNPCChanged    = Instance.new("BindableEvent")
ViewportController._onPlayerChanged = Instance.new("BindableEvent")

function ViewportController.new()
	local self = setmetatable({}, ViewportController)

	self._gui = playerGui:WaitForChild("DialogueGui")
	self._vpPlayer = self._gui:WaitForChild("ViewportPlayer")
	self._vpNPC = self._gui:WaitForChild("ViewportChar")
	self._vpPlayerWorld = self:_initViewport(self._vpPlayer)
	self._vpNPCWorld = self:_initViewport(self._vpNPC)
	self._playerClone = nil
	self:_hideViewports()

	return self
end

function ViewportController:_initViewport(vp)
	vp.Visible = false
	vp.BackgroundTransparency = 1
	vp.BorderSizePixel = 0

	for _, child in ipairs(vp:GetChildren()) do
		if child:IsA("WorldModel") or child:IsA("Camera") then child:Destroy() end
	end

	local world = Instance.new("WorldModel")
	world.Name = "World"
	world.Parent = vp

	local cam = Instance.new("Camera")
	cam.Name = "Camera"
	cam.Parent = vp
	vp.CurrentCamera = cam

	return world
end

local function prepareClone(model)
	if not model then return nil end

	local wasArchivable = model.Archivable
	model.Archivable = true
	local clone = model:Clone()
	model.Archivable = wasArchivable

	if not clone then
		warn("[Viewport] Clone() returned nil for:", model.Name)
		return nil
	end

	local humanoid = clone:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		warn("[Viewport] Clone missing Humanoid:", model.Name)
		return nil
	end

	if not humanoid:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = humanoid
	end

	for _, inst in ipairs(clone:GetDescendants()) do
		if inst:IsA("BasePart") then
			inst.CanCollide = false
			inst.Massless = true
			inst.AssemblyLinearVelocity = Vector3.zero
			inst.AssemblyAngularVelocity = Vector3.zero
		elseif inst:IsA("Script") or inst:IsA("LocalScript") then
			inst:Destroy()
		end
	end

	local root = clone:FindFirstChild("HumanoidRootPart") or clone:FindFirstChildWhichIsA("BasePart")
	if not root then
		warn("[Viewport] No root part found for:", model.Name)
		return nil
	end

	clone.PrimaryPart = root
	root.Anchored = false
	humanoid.PlatformStand = true
	humanoid.AutoRotate = false
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)

	return clone
end

function ViewportController:_spawnForSpeaker(speakerName)
	if not speakerName or speakerName == "Player" then return end
	if speakerName == self._currentNPCSpeaker then return end

	if self._currentNPCSpeaker then
		local oldClone = self._clonesBySpeaker[self._currentNPCSpeaker]
		if oldClone then oldClone:Destroy() end
		self._clonesBySpeaker[self._currentNPCSpeaker] = nil
		self._clonesByWorldModel = {}
	end

	local worldModel = SpeakerRegistry[speakerName]
	if not worldModel then return end

	local viewportModel = worldModel
	local overrideName = worldModel:GetAttribute("ViewportModel")
	if overrideName then
		local folder = ReplicatedStorage:FindFirstChild("ViewportCharacters")
		if folder then
			local override = folder:FindFirstChild(overrideName)
			if override and override:IsA("Model") then viewportModel = override end
		end
	end

	local clone = prepareClone(viewportModel)
	if not clone then return end

	clone.Name = speakerName
	clone.Parent = self._vpNPCWorld

	self._clonesBySpeaker[speakerName] = clone
	self._clonesByWorldModel[worldModel] = clone
	self._currentNPCSpeaker = speakerName
	ViewportController._onNPCChanged:Fire(speakerName, worldModel, clone)

	self:_frameModel(self._vpNPC, clone)
	self:_showViewports()
end

function ViewportController:_spawnPlayer()
	local character = player.Character
	if not character then return end
	if self._clonesByWorldModel[character] then return end

	if self._playerClone then
		self._playerClone:Destroy()
		self._playerClone = nil
	end

	local clone = prepareClone(character)
	if not clone then return end

	clone.Name = "Player"
	clone.Parent = self._vpPlayerWorld

	self._playerClone = clone
	self._clonesByWorldModel[character] = clone

	self:_frameModel(self._vpPlayer, clone, 160)
	ViewportController._onPlayerChanged:Fire(character, clone)
end

local function orientModelToCamera(model, angle)
	if not model.PrimaryPart then return end
	model:SetPrimaryPartCFrame(CFrame.new(Vector3.zero) * CFrame.Angles(0, math.rad(angle or 200), 0))
end

function ViewportController:_frameModel(vp, model, facingAngle)
	local cam = vp.CurrentCamera
	if not cam then return end

	orientModelToCamera(model, facingAngle)

	local cf, size = model:GetBoundingBox()
	local focusPoint = cf.Position + Vector3.new(0, size.Y * 0.1, 0)
	local distance = math.max(size.Y, size.X) * 0.9
	cam.CFrame = CFrame.new(focusPoint + Vector3.new(0, size.Y * 0.1, distance), focusPoint)
end

function ViewportController:_hideViewports()
	self._vpPlayer.Visible = false
	self._vpNPC.Visible = false
end

function ViewportController:_showViewports()
	self._vpPlayer.Visible = true
	self._vpNPC.Visible = true
end

function ViewportController:_reset()
	for _, clone in pairs(self._clonesBySpeaker) do
		if clone then clone:Destroy() end
	end
	table.clear(self._clonesBySpeaker)
	table.clear(self._clonesByWorldModel)
	self._currentNPCSpeaker = nil
	if self._playerClone then
		self._playerClone:Destroy()
		self._playerClone = nil
	end
	self:_hideViewports()
end

function ViewportController.init(hub)
	local self = ViewportController.new()
	ViewportController._instance = self

	hub:onDialogueStart(function()
		self:_reset()
		self:_spawnPlayer()
		local DialogueService = require(
			player:WaitForChild("PlayerScripts"):WaitForChild("DialogueService")
		)
		local step = DialogueService:peek()
		if step and step.speaker then self:_spawnForSpeaker(step.speaker) end
	end)

	hub:onStepEntered(function(step)
		if step.speaker then self:_spawnForSpeaker(step.speaker) end
	end)

	hub:registerResetter(function() self:_reset() end)
end

function ViewportController.getViewportClone(worldModel)
	if not ViewportController._instance then return nil end
	return ViewportController._instance._clonesByWorldModel[worldModel]
end

function ViewportController.onNPCChanged(callback)
	return ViewportController._onNPCChanged.Event:Connect(callback)
end

function ViewportController.onPlayerChanged(callback)
	return ViewportController._onPlayerChanged.Event:Connect(callback)
end

return ViewportController
