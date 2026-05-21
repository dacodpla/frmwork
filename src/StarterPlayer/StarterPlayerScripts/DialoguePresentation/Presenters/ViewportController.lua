-- ViewportController
-- Owns viewport clones and nothing else
-- Instant NPC swap: only one NPC viewport clone exists at a time

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local SpeakerRegistry = require(script.Parent.SpeakerRegistry)

-------------------------------------------------
-- Controller
-------------------------------------------------

local ViewportController = {}
ViewportController.__index = ViewportController

-------------------------------------------------
-- Internal state
-------------------------------------------------

ViewportController._instance = nil

-- World model → viewport clone
ViewportController._clonesByWorldModel = {}

-- Speaker name → viewport clone
ViewportController._clonesBySpeaker = {}

-- Current active NPC speaker (ONLY ONE AT A TIME)
ViewportController._currentNPCSpeaker = nil

ViewportController._onNPCChanged = Instance.new("BindableEvent")

-------------------------------------------------
-- Construction
-------------------------------------------------

function ViewportController.new()
	local self = setmetatable({}, ViewportController)

	-- GUI references (do NOT create GUI here)
	self._gui = playerGui:WaitForChild("DialogueGui")

	self._vpPlayer = self._gui:WaitForChild("ViewportPlayer")
	self._vpNPC = self._gui:WaitForChild("ViewportChar")

	self._vpPlayerWorld = self:_initViewport(self._vpPlayer)
	self._vpNPCWorld = self:_initViewport(self._vpNPC)

	self:_hideViewports()

	return self
end

-------------------------------------------------
-- Viewport setup (internal)
-------------------------------------------------

function ViewportController:_initViewport(vp: ViewportFrame): WorldModel
	vp.Visible = false
	vp.BackgroundTransparency = 1
	vp.BorderSizePixel = 0

	-- Clear old instances defensively
	for _, child in ipairs(vp:GetChildren()) do
		if child:IsA("WorldModel") or child:IsA("Camera") then
			child:Destroy()
		end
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

-------------------------------------------------
-- Clone utilities
-------------------------------------------------

local function prepareClone(model: Model): Model?
	if not model then return nil end

	local clone = model:Clone()

	local humanoid = clone:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		warn("[Viewport] Clone missing Humanoid:", model.Name)
		return nil
	end

	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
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

	local root =
		clone:FindFirstChild("HumanoidRootPart")
		or clone:FindFirstChildWhichIsA("BasePart")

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

-------------------------------------------------
-- Spawning (INSTANT SWAP)
-------------------------------------------------

function ViewportController:_spawnForSpeaker(speakerName: string)
	if not speakerName then return end
	if speakerName == "Player" then return end -- NPC viewport only

	-- Same speaker → do nothing
	if speakerName == self._currentNPCSpeaker then
		return
	end

	-- Destroy previous NPC clone (hard swap)
	if self._currentNPCSpeaker then
		local oldClone = self._clonesBySpeaker[self._currentNPCSpeaker]
		if oldClone then
			oldClone:Destroy()
		end

		self._clonesBySpeaker[self._currentNPCSpeaker] = nil
		self._clonesByWorldModel = {}
	end

	local worldModel = SpeakerRegistry[speakerName]
	if not worldModel then return end

	-- Optional viewport override
	local viewportModel = worldModel
	local overrideName = worldModel:GetAttribute("ViewportModel")

	if overrideName then
		local folder = ReplicatedStorage:FindFirstChild("ViewportCharacters")
		if folder then
			local override = folder:FindFirstChild(overrideName)
			if override and override:IsA("Model") then
				viewportModel = override
			end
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

-------------------------------------------------
-- Camera framing (STATIC)
-------------------------------------------------

local function orientModelToCamera(model: Model)
	if not model.PrimaryPart then return end

	model:SetPrimaryPartCFrame(
		CFrame.new(Vector3.zero) * CFrame.Angles(0, math.rad(200), 0)
	)
end

function ViewportController:_frameModel(vp: ViewportFrame, model: Model)
	local cam = vp.CurrentCamera
	if not cam then return end

	orientModelToCamera(model)

	local cf, size = model:GetBoundingBox()
	local focusOffset = Vector3.new(0, size.Y * 0.1, 0)
	local focusPoint = cf.Position + focusOffset
	local distance = math.max(size.Y, size.X) * 0.9

	local camPosition =
		focusPoint
		+ Vector3.new(0, size.Y * 0.1, distance)

	cam.CFrame = CFrame.new(camPosition, focusPoint)
end

-------------------------------------------------
-- Visibility
-------------------------------------------------

function ViewportController:_hideViewports()
	self._vpPlayer.Visible = false
	self._vpNPC.Visible = false
end

function ViewportController:_showViewports()
	self._vpPlayer.Visible = true
	self._vpNPC.Visible = true
end

-------------------------------------------------
-- Reset (MANDATORY)
-------------------------------------------------

function ViewportController:_reset()
	for _, clone in pairs(self._clonesBySpeaker) do
		if clone then
			clone:Destroy()
		end
	end

	table.clear(self._clonesBySpeaker)
	table.clear(self._clonesByWorldModel)
	self._currentNPCSpeaker = nil

	self:_hideViewports()
end

-------------------------------------------------
-- Hub integration
-------------------------------------------------

function ViewportController.init(hub)
	local self = ViewportController.new()
	ViewportController._instance = self

	hub:onDialogueStart(function()
		self:_reset()

		local DialogueService = require(
			player
				:WaitForChild("PlayerScripts")
				:WaitForChild("DialogueService")
		)

		local step = DialogueService:peek()
		if step and step.speaker then
			self:_spawnForSpeaker(step.speaker)
		end
	end)

	hub:onStepEntered(function(step)
		if step.speaker then
			self:_spawnForSpeaker(step.speaker)
		end
	end)

	hub:registerResetter(function()
		self:_reset()
	end)
end

-------------------------------------------------
-- External API (READ-ONLY)
-------------------------------------------------

function ViewportController.getViewportClone(worldModel: Model): Model?
	if not ViewportController._instance then return nil end
	return ViewportController._instance._clonesByWorldModel[worldModel]
end

function ViewportController.onNPCChanged(callback)
	return ViewportController._onNPCChanged.Event:Connect(callback)
end


return ViewportController
