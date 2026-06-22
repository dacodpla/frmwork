local Players     = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService   = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local DialogueRunner  = require(ReplicatedStorage:WaitForChild("DialogueRunner"))
local DialogueService = require(player:WaitForChild("PlayerScripts"):WaitForChild("DialogueService"))

local M = {}

function M.init(hub)
	local playerGui   = player:WaitForChild("PlayerGui")
	local dialogueGui = playerGui:WaitForChild("DialogueGui")
	local root        = dialogueGui:WaitForChild("Root")

	-- Destroy any Studio-placed version so we own the hierarchy entirely.
	-- This prevents wrong-parent bugs (e.g. overlay accidentally inside Root).
	local existing = dialogueGui:FindFirstChild("ScreenOverlay")
	if existing then existing:Destroy() end

	local overlay = Instance.new("Frame")
	overlay.Name                 = "ScreenOverlay"
	overlay.Size                 = UDim2.fromScale(1, 1)
	overlay.Position             = UDim2.fromScale(0, 0)
	overlay.BackgroundColor3     = Color3.new(0, 0, 0)
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel      = 0
	overlay.ZIndex               = 100
	overlay.Parent               = dialogueGui

	local timeskipLabel = Instance.new("TextLabel")
	timeskipLabel.Name                 = "TimeskipLabel"
	timeskipLabel.Size                 = UDim2.new(0.6, 0, 0, 60)
	timeskipLabel.AnchorPoint          = Vector2.new(0.5, 0.5)
	timeskipLabel.Position             = UDim2.fromScale(0.5, 0.5)
	timeskipLabel.BackgroundTransparency = 1
	timeskipLabel.TextTransparency     = 1
	timeskipLabel.TextColor3           = Color3.new(1, 1, 1)
	timeskipLabel.TextScaled           = true
	timeskipLabel.Font                 = Enum.Font.GothamMedium
	timeskipLabel.Text                 = ""
	timeskipLabel.Visible              = false
	timeskipLabel.ZIndex               = 101
	timeskipLabel.Parent               = overlay

	-- Cancellation token shared by all blocking sequences (fade, timeskip).
	-- Incrementing it invalidates any in-flight sequence's advance() call.
	local sequenceId = 0

	-- Shake state
	local shakeConnection = nil
	local shakeBase       = nil

	local function stopShake()
		if shakeConnection then
			shakeConnection:Disconnect()
			shakeConnection = nil
		end
		if shakeBase then
			root.Position = shakeBase
			shakeBase = nil
		end
	end

	local function resetOverlay()
		overlay.BackgroundTransparency = 1
		overlay.BackgroundColor3 = Color3.new(0, 0, 0)
		timeskipLabel.TextTransparency = 1
		timeskipLabel.Visible = false
	end

	-- ----------------------------------------------------------------
	-- IMMEDIATE: Screen shake
	-- { screenshake = { duration = 0.3, intensity = 5 } }
	-- ----------------------------------------------------------------
	DialogueRunner.registerStepHandler("screenshake", function(_runner, step)
		stopShake()
		local cfg       = step.screenshake
		local duration  = (type(cfg) == "table" and cfg.duration)  or 0.3
		local intensity = (type(cfg) == "table" and cfg.intensity) or 5

		shakeBase = root.Position
		local elapsed = 0

		shakeConnection = RunService.RenderStepped:Connect(function(dt)
			elapsed += dt
			if elapsed >= duration then
				stopShake()
				return
			end
			local t = 1 - (elapsed / duration)
			root.Position = shakeBase + UDim2.fromOffset(
				(math.random() - 0.5) * 2 * intensity * t,
				(math.random() - 0.5) * 2 * intensity * t
			)
		end)
	end)

	-- ----------------------------------------------------------------
	-- IMMEDIATE: Flash  (fire-and-forget)
	-- { flash = { color = "white", duration = 0.15 } }
	-- { flash = "white" }
	-- ----------------------------------------------------------------
	DialogueRunner.registerStepHandler("flash", function(_runner, step)
		local cfg      = step.flash
		local colorKey = (type(cfg) == "table" and cfg.color)    or cfg or "white"
		local duration = (type(cfg) == "table" and cfg.duration) or 0.15

		local color = (colorKey == "white") and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
		overlay.BackgroundColor3 = color
		overlay.BackgroundTransparency = 0

		task.spawn(function()
			local t = TweenService:Create(
				overlay,
				TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ BackgroundTransparency = 1 }
			)
			t:Play()
			t.Completed:Wait()
			overlay.BackgroundColor3 = Color3.new(0, 0, 0)
		end)
	end)

	-- ----------------------------------------------------------------
	-- DISPLAY STEPS: fade, fadein, timeskip
	-- These are not immediate — the runner returns them from peek().
	-- The presenter auto-advances after the animation completes.
	-- ----------------------------------------------------------------
	hub:onStepEntered(function(step)

		-- Fade to black
		if step.effect == "fade" then
			sequenceId += 1
			local myId    = sequenceId
			local duration = step.duration or 0.5
			overlay.BackgroundColor3 = Color3.new(0, 0, 0)
			task.spawn(function()
				local t = TweenService:Create(
					overlay,
					TweenInfo.new(duration, Enum.EasingStyle.Quad),
					{ BackgroundTransparency = 0 }
				)
				t:Play()
				t.Completed:Wait()
				if sequenceId == myId then
					DialogueService:advance()
				end
			end)

		-- Fade in from black
		elseif step.effect == "fadein" then
			sequenceId += 1
			local myId    = sequenceId
			local duration = step.duration or 0.5
			overlay.BackgroundColor3 = Color3.new(0, 0, 0)
			overlay.BackgroundTransparency = 0
			task.spawn(function()
				local t = TweenService:Create(
					overlay,
					TweenInfo.new(duration, Enum.EasingStyle.Quad),
					{ BackgroundTransparency = 1 }
				)
				t:Play()
				t.Completed:Wait()
				if sequenceId == myId then
					DialogueService:advance()
				end
			end)

		-- Time skip card: fade out → text → hold → fade in → advance
		elseif step.timeskip then
			sequenceId += 1
			local myId    = sequenceId
			local holdDuration = step.duration or 1.5

			task.spawn(function()
				overlay.BackgroundColor3 = Color3.new(0, 0, 0)
				overlay.BackgroundTransparency = 1
				timeskipLabel.Text = tostring(step.timeskip)
				timeskipLabel.TextTransparency = 1
				timeskipLabel.Visible = true

				local function tw(instance, duration, props)
					local t = TweenService:Create(instance, TweenInfo.new(duration, Enum.EasingStyle.Quad), props)
					t:Play()
					t.Completed:Wait()
				end

				tw(overlay,       0.4, { BackgroundTransparency = 0 })
				if sequenceId ~= myId then return end

				tw(timeskipLabel, 0.3, { TextTransparency = 0 })
				if sequenceId ~= myId then return end

				task.wait(holdDuration)
				if sequenceId ~= myId then return end

				tw(timeskipLabel, 0.3, { TextTransparency = 1 })
				if sequenceId ~= myId then return end
				timeskipLabel.Visible = false

				tw(overlay, 0.4, { BackgroundTransparency = 1 })
				if sequenceId ~= myId then return end

				DialogueService:advance()
			end)
		end
	end)

	hub:registerResetter(function()
		sequenceId += 1  -- cancel any in-flight sequence
		stopShake()
		timeskipLabel.TextTransparency = 1
		timeskipLabel.Visible = false
		-- If the overlay is opaque (e.g. dialogue ended on a fade-out step),
		-- tween it back rather than snapping so it doesn't pop.
		-- For chapter transitions the teleport loading screen covers this.
		if overlay.BackgroundTransparency < 1 then
			TweenService:Create(
				overlay,
				TweenInfo.new(0.3, Enum.EasingStyle.Quad),
				{ BackgroundTransparency = 1 }
			):Play()
		end
	end)
end

return M
