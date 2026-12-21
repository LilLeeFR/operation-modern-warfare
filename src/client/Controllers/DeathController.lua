local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Controller = {}
local player = Players.LocalPlayer
local initialized = false
local gui
local overlay
local countdown
local blur
local renderConnection
local deathToken = 0

local function stopDeathPresentation(character)
    deathToken += 1
    if renderConnection then
        renderConnection:Disconnect()
        renderConnection = nil
    end
    if overlay then overlay.Visible = false end
    if blur then blur.Size = 0 end
    local camera = Workspace.CurrentCamera
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if camera then
        camera.CameraType = Enum.CameraType.Custom
        if humanoid then camera.CameraSubject = humanoid end
    end
end

local function beginDeathPresentation(character, humanoid)
    deathToken += 1
    local token = deathToken
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    overlay.Visible = true
    blur.Size = 18
    countdown.Text = "YOU WERE ELIMINATED\nRESPAWNING IN 5"
    local camera = Workspace.CurrentCamera
    if camera then
        camera.CameraType = Enum.CameraType.Scriptable
        camera.FieldOfView = 72
    end
    if renderConnection then renderConnection:Disconnect() end
    renderConnection = RunService.RenderStepped:Connect(function()
        if token ~= deathToken or not root.Parent then return end
        local focus = root.Position + Vector3.new(0, 1.5, 0)
        local cameraPosition = root.Position + Vector3.new(0, 6, 14)
        if camera then camera.CFrame = CFrame.lookAt(cameraPosition, focus) end
    end)
    task.spawn(function()
        for seconds = 5, 1, -1 do
            if token ~= deathToken then return end
            countdown.Text = "YOU WERE ELIMINATED\nRESPAWNING IN " .. seconds
            task.wait(1)
        end
        if token == deathToken then
            countdown.Text = "DEPLOYING..."
        end
    end)
end

local function bindCharacter(character)
    stopDeathPresentation(character)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if not humanoid then return end
    humanoid.Died:Connect(function()
        beginDeathPresentation(character, humanoid)
    end)
end

function Controller.Initialize()
    if initialized then return end
    initialized = true
    gui = Instance.new("ScreenGui")
    gui.Name = "OMW_DeathPresentation"
    gui.IgnoreGuiInset = true
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 90
    overlay = Instance.new("Frame")
    overlay.Name = "DeathVignette"
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.BackgroundColor3 = Color3.fromRGB(112, 10, 14)
    overlay.BackgroundTransparency = 0.58
    overlay.BorderSizePixel = 0
    overlay.Visible = false
    overlay.Parent = gui
    local gradient = Instance.new("UIGradient")
    gradient.Rotation = 90
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(45, 0, 0)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(155, 18, 24)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(45, 0, 0)),
    })
    gradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.12),
        NumberSequenceKeypoint.new(0.5, 0.55),
        NumberSequenceKeypoint.new(1, 0.12),
    })
    gradient.Parent = overlay
    countdown = Instance.new("TextLabel")
    countdown.AnchorPoint = Vector2.new(0.5, 0.5)
    countdown.Position = UDim2.fromScale(0.5, 0.52)
    countdown.Size = UDim2.fromOffset(420, 120)
    countdown.BackgroundTransparency = 1
    countdown.Font = Enum.Font.GothamBlack
    countdown.TextColor3 = Color3.fromRGB(255, 238, 238)
    countdown.TextStrokeTransparency = 0.35
    countdown.TextSize = 27
    countdown.TextWrapped = true
    countdown.Parent = overlay
    blur = Lighting:FindFirstChild("OMW_DeathBlur")
    if not blur then
        blur = Instance.new("BlurEffect")
        blur.Name = "OMW_DeathBlur"
        blur.Size = 0
        blur.Parent = Lighting
    end
    gui.Parent = player:WaitForChild("PlayerGui")
    player.CharacterAdded:Connect(bindCharacter)
    if player.Character then task.spawn(bindCharacter, player.Character) end
end

return Controller
