local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FADE_TIME = 0.6
local STOP_ON_END = false

local MusicPresenter = {}

local _currentSound = nil
local _currentTrackName = nil
local _fadeTween = nil

local function cancelFade()
	if _fadeTween then
		_fadeTween:Cancel()
		_fadeTween = nil
	end
end

local function fadeOut(sound, onDone)
	cancelFade()
	_fadeTween = TweenService:Create(sound, TweenInfo.new(FADE_TIME), { Volume = 0 })
	_fadeTween.Completed:Connect(function()
		sound:Stop()
		sound:Destroy()
		if onDone then onDone() end
	end)
	_fadeTween:Play()
end

local function fadeIn(sound, targetVolume)
	sound.Volume = 0
	sound:Play()
	cancelFade()
	_fadeTween = TweenService:Create(sound, TweenInfo.new(FADE_TIME), { Volume = targetVolume })
	_fadeTween:Play()
end

local function playTrack(trackName)
	local musicFolder = ReplicatedStorage:FindFirstChild("Music")
	if not musicFolder then
		warn("[MusicPresenter] ReplicatedStorage.Music folder not found")
		return
	end

	local template = musicFolder:FindFirstChild(trackName)
	if not template or not template:IsA("Sound") then
		warn("[MusicPresenter] Track not found: " .. tostring(trackName))
		return
	end

	local targetVolume = template.Volume > 0 and template.Volume or 1

	local function startNew()
		local sound = template:Clone()
		sound.Volume = 0
		sound.Looped = true
		sound.Parent = SoundService
		_currentSound = sound
		_currentTrackName = trackName
		fadeIn(sound, targetVolume)
	end

	if _currentSound and _currentSound.IsPlaying then
		local old = _currentSound
		_currentSound = nil
		_currentTrackName = nil
		fadeOut(old, startNew)
	else
		startNew()
	end
end

local function stopMusic()
	if _currentSound then
		local old = _currentSound
		_currentSound = nil
		_currentTrackName = nil
		fadeOut(old, nil)
	end
end

function MusicPresenter.init(hub)
	hub:onStepEntered(function(step)
		if not step.present then return end
		if step.present.music == nil then return end

		if step.present.music == false or step.present.music == "" then
			stopMusic()
		elseif type(step.present.music) == "string" then
			if step.present.music ~= _currentTrackName then
				playTrack(step.present.music)
			end
		end
	end)

	hub:registerResetter(function()
		if STOP_ON_END then
			stopMusic()
		end
	end)
end

return MusicPresenter
