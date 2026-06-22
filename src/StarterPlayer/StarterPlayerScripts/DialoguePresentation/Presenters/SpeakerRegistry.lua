local registry = {}

local Characters = game:GetService("Workspace"):WaitForChild("Characters")

local function register(model)
	local name = model:GetAttribute("SpeakerName") or model.Name
	registry[name] = model
end

for _, model in ipairs(Characters:GetChildren()) do
	register(model)
end

Characters.ChildAdded:Connect(register)

Characters.ChildRemoved:Connect(function(model)
	local name = model:GetAttribute("SpeakerName") or model.Name
	if registry[name] == model then
		registry[name] = nil
	end
end)

function registry.getDefaultSound(speakerName)
	local model = registry[speakerName]
	if not model then return nil end
	return model:GetAttribute("TypeSound")
end

return registry
