local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

-------------------------------------------------
-- Configuration
-------------------------------------------------
local REFRESH_COOLDOWN = 0.5 -- Minimum time between refreshes
local INIT_TIMEOUT = 10 -- Seconds to wait for remote initialization

-------------------------------------------------
-- State
-------------------------------------------------
local lastRefreshTime = 0
local isRefreshing = false
local remote = nil
local initialized = false
local initError = nil

-------------------------------------------------
-- UI Setup
-------------------------------------------------
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local screen = Instance.new("ScreenGui")
screen.Name = "FlagInspector"
screen.Enabled = false
screen.ResetOnSpawn = false
screen.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 400, 0, 550)
frame.Position = UDim2.new(0, 20, 0, 20)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
frame.BorderSizePixel = 0
frame.Parent = screen

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = frame

-- Title bar
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 40)
titleBar.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
titleBar.BorderSizePixel = 0
titleBar.Parent = frame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 8)
titleCorner.Parent = titleBar

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -100, 1, 0)
title.Position = UDim2.new(0, 15, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Flag Inspector (F8 to toggle)"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = titleBar

-- Close button
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -35, 0.5, -15)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.Parent = titleBar

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 6)
closeCorner.Parent = closeBtn

closeBtn.MouseButton1Click:Connect(function()
    screen.Enabled = false
end)

-- Refresh button
local refreshBtn = Instance.new("TextButton")
refreshBtn.Size = UDim2.new(0, 80, 0, 28)
refreshBtn.Position = UDim2.new(1, -95, 0.5, -14)
refreshBtn.BackgroundColor3 = Color3.fromRGB(60, 140, 200)
refreshBtn.Text = "Refresh"
refreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
refreshBtn.Font = Enum.Font.Gotham
refreshBtn.TextSize = 12
refreshBtn.Parent = titleBar

local refreshCorner = Instance.new("UICorner")
refreshCorner.CornerRadius = UDim.new(0, 6)
refreshCorner.Parent = refreshBtn

-- Status label
local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -20, 0, 25)
statusLabel.Position = UDim2.new(0, 10, 0, 45)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Initializing..."
statusLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
statusLabel.Font = Enum.Font.Code
statusLabel.TextSize = 12
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = frame

-- Content frame with scrolling
local contentFrame = Instance.new("ScrollingFrame")
contentFrame.Size = UDim2.new(1, -20, 1, -80)
contentFrame.Position = UDim2.new(0, 10, 0, 75)
contentFrame.BackgroundTransparency = 1
contentFrame.ScrollBarThickness = 6
contentFrame.ScrollBarImageColor3 = Color3.fromRGB(100, 100, 100)
contentFrame.Parent = frame

local text = Instance.new("TextLabel")
text.Size = UDim2.new(1, -10, 1, 0)
text.BackgroundTransparency = 1
text.TextXAlignment = Enum.TextXAlignment.Left
text.TextYAlignment = Enum.TextYAlignment.Top
text.Font = Enum.Font.Code
text.TextSize = 13
text.TextColor3 = Color3.fromRGB(230, 230, 230)
text.TextWrapped = false
text.Text = ""
text.Parent = contentFrame

-------------------------------------------------
-- Data formatting
-------------------------------------------------
local function formatValue(v)
    local t = type(v)
    if t == "string" then
        return "\"" .. v .. "\""
    elseif t == "number" then
        return tostring(v)
    elseif t == "boolean" then
        return v and "true" or "false"
    elseif t == "nil" then
        return "nil"
    else
        return tostring(v)
    end
end

local function formatTable(tbl, indent, maxDepth)
    indent = indent or ""
    maxDepth = maxDepth or 10
    
    if maxDepth <= 0 then
        return {indent .. "..."}
    end
    
    local lines = {}
    local sortedKeys = {}
    
    for k in pairs(tbl) do
        table.insert(sortedKeys, k)
    end
    table.sort(sortedKeys, function(a, b)
        return tostring(a) < tostring(b)
    end)
    
    for _, k in ipairs(sortedKeys) do
        local v = tbl[k]
        if type(v) == "table" then
            table.insert(lines, indent .. tostring(k) .. ":")
            local sub = formatTable(v, indent .. "  ", maxDepth - 1)
            for _, line in ipairs(sub) do
                table.insert(lines, line)
            end
        else
            table.insert(lines, indent .. tostring(k) .. " = " .. formatValue(v))
        end
    end
    
    return lines
end

-------------------------------------------------
-- Remote initialization with retry
-------------------------------------------------
local function initializeRemote()
    if remote then return true end
    
    local debugFolder = ReplicatedStorage:FindFirstChild("Debug")
    if not debugFolder then
        return false, "Debug folder not found"
    end
    
    remote = debugFolder:FindFirstChild("GetPlayerData")
    if not remote or not remote:IsA("RemoteFunction") then
        return false, "RemoteFunction not found"
    end
    
    return true
end

-------------------------------------------------
-- Refresh function
-------------------------------------------------
local function refresh()
    if isRefreshing then return end
    if tick() - lastRefreshTime < REFRESH_COOLDOWN then return end
    
    isRefreshing = true
    lastRefreshTime = tick()
    
    -- Update status
    statusLabel.Text = "Fetching data..."
    statusLabel.TextColor3 = Color3.fromRGB(100, 150, 255)
    
    -- Ensure remote is initialized
    local success, err = initializeRemote()
    if not success then
        statusLabel.Text = "Error: " .. (err or "Unknown error")
        statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
        text.Text = "Waiting for DebugBridge to initialize...\n\nPress F9 to retry or wait a moment."
        isRefreshing = false
        return
    end
    
    -- Fetch data with pcall
    local ok, data = pcall(function()
        return remote:InvokeServer()
    end)
    
    if not ok then
        statusLabel.Text = "Error fetching data"
        statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
        text.Text = "Error: " .. tostring(data)
        isRefreshing = false
        return
    end
    
    if not data then
        statusLabel.Text = "No data received"
        statusLabel.TextColor3 = Color3.fromRGB(255, 200, 100)
        text.Text = "Server returned no data."
        isRefreshing = false
        return
    end
    
    -- Check for error in data
    if data.error then
        statusLabel.Text = "Server error: " .. data.error
        statusLabel.TextColor3 = Color3.fromRGB(255, 150, 100)
    else
        statusLabel.Text = "Last updated: " .. os.date("%H:%M:%S")
        statusLabel.TextColor3 = Color3.fromRGB(100, 200, 100)
    end
    
    -- Format and display data
    local lines = {}
    
    table.insert(lines, "=== PersistentFlags ===")
    local flags = formatTable(data.PersistentFlags or {})
    for _, l in ipairs(flags) do
        table.insert(lines, l)
    end
    
    table.insert(lines, "")
    table.insert(lines, "=== Stats ===")
    local stats = formatTable(data.Stats or {})
    for _, l in ipairs(stats) do
        table.insert(lines, l)
    end
    
    table.insert(lines, "")
    table.insert(lines, "=== Progress ===")
    local prog = formatTable(data.Progress or {})
    for _, l in ipairs(prog) do
        table.insert(lines, l)
    end
    
    text.Text = table.concat(lines, "\n")
    
    -- Update canvas size
    local textSize = game:GetService("TextService"):GetTextSize(
        text.Text,
        text.TextSize,
        text.Font,
        Vector2.new(contentFrame.AbsoluteSize.X, math.huge)
    )
    contentFrame.CanvasSize = UDim2.new(0, 0, 0, textSize.Y + 20)
    
    isRefreshing = false
end

-------------------------------------------------
-- Button connections
-------------------------------------------------
refreshBtn.MouseButton1Click:Connect(refresh)

-------------------------------------------------
-- Auto-refresh loop
-------------------------------------------------
task.spawn(function()
    -- Wait for remote to be available
    local startTime = tick()
    while tick() - startTime < INIT_TIMEOUT do
        if initializeRemote() then
            initialized = true
            break
        end
        task.wait(0.5)
    end
    
    if not initialized then
        initError = "Failed to connect to DebugBridge after " .. INIT_TIMEOUT .. " seconds"
        statusLabel.Text = initError
        statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
    end
    
    -- Main refresh loop
    while true do
        if screen.Enabled then
            refresh()
        end
        task.wait(2)
    end
end)

-------------------------------------------------
-- Toggle key (F8) and manual refresh (F9)
-------------------------------------------------
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    
    if input.KeyCode == Enum.KeyCode.F8 then
        screen.Enabled = not screen.Enabled
    elseif input.KeyCode == Enum.KeyCode.F9 then
        if screen.Enabled then
            refresh()
        end
    end
end)

print("[FlagInspector] Client initialized")