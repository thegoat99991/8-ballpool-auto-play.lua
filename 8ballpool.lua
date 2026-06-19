-- AutoPlayClient (client-side)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local PoolConfig = require(ReplicatedStorage:WaitForChild("Pool"):WaitForChild("PoolConfig"))
local BallPhysics = require(ReplicatedStorage:WaitForChild("Pool"):WaitForChild("BallPhysics"))

local ShootEvent = ReplicatedStorage:WaitForChild("ShootEvent")
local ShotResultEvent = ReplicatedStorage:WaitForChild("ShotResultEvent")

local player = Players.LocalPlayer
local autoPlayEnabled = false
local isShooting = false
local assignedType = nil

-- GUI Creation
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "KingsScriptGUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = player:WaitForChild("PlayerGui")

-- Main Frame (Draggable)
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 300, 0, 200)
mainFrame.Position = UDim2.new(0.5, -150, 0.5, -100)
mainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
mainFrame.BackgroundTransparency = 0.1
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui

local frameCorner = Instance.new("UICorner")
frameCorner.CornerRadius = UDim.new(0, 12)
frameCorner.Parent = mainFrame

local frameStroke = Instance.new("UIStroke")
frameStroke.Color = Color3.fromRGB(255, 215, 0)
frameStroke.Thickness = 2
frameStroke.Parent = mainFrame

-- Header
local headerFrame = Instance.new("Frame")
headerFrame.Size = UDim2.new(1, 0, 0, 45)
headerFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 50)
headerFrame.BackgroundTransparency = 0.2
headerFrame.BorderSizePixel = 0
headerFrame.Parent = mainFrame

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0, 12)
headerCorner.Parent = headerFrame

local headerTitle = Instance.new("TextLabel")
headerTitle.Size = UDim2.new(1, -40, 1, 0)
headerTitle.Position = UDim2.new(0, 10, 0, 0)
headerTitle.BackgroundTransparency = 1
headerTitle.Text = "King's Script"
headerTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
headerTitle.Font = Enum.Font.GothamBold
headerTitle.TextSize = 20
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.Parent = headerFrame

-- Close Button
local closeButton = Instance.new("TextButton")
closeButton.Size = UDim2.new(0, 30, 0, 30)
closeButton.Position = UDim2.new(1, -35, 0, 7)
closeButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
closeButton.Text = "X"
closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 16
closeButton.Parent = headerFrame

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 6)
closeCorner.Parent = closeButton

closeButton.MouseButton1Click:Connect(function()
    screenGui:Destroy()
end)

-- Toggle Button
local toggleButton = Instance.new("TextButton")
toggleButton.Size = UDim2.new(0.8, 0, 0, 45)
toggleButton.Position = UDim2.new(0.1, 0, 0, 55)
toggleButton.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
toggleButton.Text = "Auto Play: OFF"
toggleButton.TextColor3 = Color3.fromRGB(200, 200, 200)
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 16
toggleButton.Parent = mainFrame

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 8)
toggleCorner.Parent = toggleButton

-- Status Label
local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(0.9, 0, 0, 30)
statusLabel.Position = UDim2.new(0.05, 0, 0, 110)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Status: Ready"
statusLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 14
statusLabel.Parent = mainFrame

-- Shot Counter
local shotCounter = Instance.new("TextLabel")
shotCounter.Size = UDim2.new(0.9, 0, 0, 25)
shotCounter.Position = UDim2.new(0.05, 0, 0, 145)
shotCounter.BackgroundTransparency = 1
shotCounter.Text = "Shots: 0 | Potted: 0"
shotCounter.TextColor3 = Color3.fromRGB(100, 100, 100)
shotCounter.Font = Enum.Font.Gotham
shotCounter.TextSize = 12
shotCounter.Parent = mainFrame

-- Stats
local totalShots = 0
local totalPotted = 0

-- Trajectory Visualization
local trajectoryLines = {}

local function updateTrajectoryVisualization(ballPositions)
    -- Clear previous lines
    for _, line in ipairs(trajectoryLines) do
        line:Destroy()
    end
    trajectoryLines = {}
    
    local cueBallPos = ballPositions[0]
    if not cueBallPos then return end
    
    assignedType = getAssignedType()
    if not assignedType then return end
    
    local pocketableBalls = BallPhysics.findPocketableBalls(ballPositions, assignedType, cueBallPos)
    
    if #pocketableBalls == 0 then
        -- Draw extended trajectory for any ball
        for ballNum, pos in pairs(ballPositions) do
            if ballNum ~= 0 then
                local direction = (pos - cueBallPos).Unit
                local line = Instance.new("Beam")
                line.Attachment0 = Attachment.new(cueBallPos)
                line.Attachment1 = Attachment.new(pos + direction * 10)
                line.Width = 0.1
                line.Color = ColorSequence.new(Color3.fromRGB(255, 255, 0))
                line.Enabled = true
                line.Parent = workspace
                table.insert(trajectoryLines, line)
            end
        end
    else
        -- Draw trajectory to pocketable balls
        for _, shot in ipairs(pocketableBalls) do
            local aimDirection = BallPhysics.calculateAimAngle(cueBallPos, ballPositions[shot.ballNumber], shot.pocketPosition)
            local line = Instance.new("Beam")
            line.Attachment0 = Attachment.new(cueBallPos)
            line.Attachment1 = Attachment.new(ballPositions[shot.ballNumber] + aimDirection * 10)
            line.Width = 0.1
            line.Color = ColorSequence.new(Color3.fromRGB(255, 255, 0))
            line.Enabled = true
            line.Parent = workspace
            table.insert(trajectoryLines, line)
        end
    end
end

local function getAssignedType()
    local gameData = ReplicatedStorage:FindFirstChild("GameData")
    if gameData then
        local assignedTypeValue = gameData:FindFirstChild("AssignedType")
        if assignedTypeValue then
            return assignedTypeValue.Value
        end
    end
    return nil
end

local function findBestShot()
    local ballPositions = BallPhysics.getBallPositions()
    local cueBallPos = ballPositions[0]
    
    if not cueBallPos then return nil end
    
    assignedType = getAssignedType()
    if not assignedType then return nil end
    
    local pocketableBalls = BallPhysics.findPocketableBalls(ballPositions, assignedType, cueBallPos)
    
    if #pocketableBalls == 0 then
        for ballNum, pos in pairs(ballPositions) do
            if ballNum ~= 0 then
                local direction = (pos - cueBallPos).Unit
                return {
                    aimDirection = direction,
                    power = PoolConfig.MIN_SHOT_POWER + 20,
                    targetBallNumber = ballNum
                }
            end
        end
        return nil
    end
    
    local bestShot = pocketableBalls[1]
    local aimDirection = BallPhysics.calculateAimAngle(cueBallPos, ballPositions[bestShot.ballNumber], bestShot.pocketPosition)
    local power = BallPhysics.calculateShotPower(bestShot.distance)
    
    return {
        aimDirection = aimDirection,
        power = power,
        targetBallNumber = bestShot.ballNumber
    }
end

local function executeAutoShot()
    if isShooting or not autoPlayEnabled then return end
    
    isShooting = true
    statusLabel.Text = "Status: Calculating..."
    
    local shotData = findBestShot()
    
    if not shotData then
        statusLabel.Text = "Status: No valid shot"
        isShooting = false
        return
    end
    
    statusLabel.Text = "Status: Aiming..."
    task.wait(0.3)
    
    statusLabel.Text = "Status: Shooting!"
    totalShots = totalShots + 1
    ShootEvent:FireServer(shotData)
    
    task.wait(PoolConfig.SHOT_COOLDOWN)
    isShooting = false
    
    if autoPlayEnabled then
        executeAutoShot()
    end
end

-- Toggle button functionality
toggleButton.MouseButton1Click:Connect(function()
    autoPlayEnabled = not autoPlayEnabled
    if autoPlayEnabled then
        toggleButton.Text = "Auto Play: ON"
        toggleButton.BackgroundColor3 = Color3.fromRGB(50, 150, 50)
        statusLabel.Text = "Status: Auto Play Active"
        executeAutoShot()
    else
        toggleButton.Text = "Auto Play: OFF"
        toggleButton.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
        statusLabel.Text = "Status: Ready"
    end
end)

-- Listen for shot results
ShotResultEvent.OnClientEvent:Connect(function(result)
    if result.player == player then
        if result.ballPotted then
            totalPotted = totalPotted + 1
        end
        shotCounter.Text = "Shots: " .. totalShots .. " | Potted: " .. totalPotted
    end
end)

-- Cleanup on destroy
screenGui.Destroying:Connect(function()
    autoPlayEnabled = false
    for _, line in ipairs(trajectoryLines) do
        line:Destroy()
    end
end)

-- Add notification system
spawn(function()
    local notification = Instance.new("Message")
    notification.Text = "King's Script Activated"
    notification.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
    wait(2)
    notification:Destroy()
end)