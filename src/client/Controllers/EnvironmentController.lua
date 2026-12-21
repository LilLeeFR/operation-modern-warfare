local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local Controller = {}
local player = Players.LocalPlayer
local initialized = false
local gui
local weatherLabel
local rainPart
local rainEmitter
local renderConnection

local function setWeather(weatherId, displayName)
    weatherLabel.Text = "WEATHER: " .. string.upper(displayName or weatherId or "CLEAR")
    rainEmitter.Enabled = weatherId == "Rain" or weatherId == "Sandstorm"
    if weatherId == "Rain" then
        rainEmitter.Texture = "rbxasset://textures/particles/raindrop_main.dds"
        rainEmitter.Rate = 480
        rainEmitter.Speed = NumberRange.new(105, 145)
        rainEmitter.Acceleration = Vector3.new(0, -80, 0)
        rainEmitter.Size = NumberSequence.new(0.08)
        rainEmitter.Color = ColorSequence.new(Color3.fromRGB(175, 195, 215))
    elseif weatherId == "Sandstorm" then
        rainEmitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
        rainEmitter.Rate = 110
        rainEmitter.Speed = NumberRange.new(18, 32)
        rainEmitter.Acceleration = Vector3.new(28, 0, 0)
        rainEmitter.Size = NumberSequence.new(1.1)
        rainEmitter.Color = ColorSequence.new(Color3.fromRGB(190, 150, 100))
    else
        rainEmitter.Rate = 0
    end
end

function Controller.Initialize()
    if initialized then return end
    initialized = true
    gui = Instance.new("ScreenGui")
    gui.Name = "OMW_EnvironmentHUD"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 20
    weatherLabel = Instance.new("TextLabel")
    weatherLabel.AnchorPoint = Vector2.new(1, 0)
    weatherLabel.Position = UDim2.new(1, -20, 0, 18)
    weatherLabel.Size = UDim2.fromOffset(220, 32)
    weatherLabel.BackgroundColor3 = Color3.fromRGB(12, 18, 24)
    weatherLabel.BackgroundTransparency = 0.25
    weatherLabel.BorderSizePixel = 0
    weatherLabel.Font = Enum.Font.GothamBold
    weatherLabel.TextColor3 = Color3.fromRGB(238, 243, 247)
    weatherLabel.TextSize = 13
    weatherLabel.Text = "WEATHER: CLEAR"
    weatherLabel.Parent = gui
    Instance.new("UICorner", weatherLabel).CornerRadius = UDim.new(0, 6)

    rainPart = Instance.new("Part")
    rainPart.Name = "OMW_LocalWeatherEmitter"
    rainPart.Size = Vector3.new(1, 1, 1)
    rainPart.Transparency = 1
    rainPart.Anchored = true
    rainPart.CanCollide = false
    rainPart.CanTouch = false
    rainPart.CanQuery = false
    rainPart.Parent = workspace
    rainEmitter = Instance.new("ParticleEmitter")
    rainEmitter.Name = "WeatherParticles"
    rainEmitter.Enabled = false
    rainEmitter.EmissionDirection = Enum.NormalId.Bottom
    rainEmitter.SpreadAngle = Vector2.new(12, 12)
    rainEmitter.Lifetime = NumberRange.new(0.65, 1.1)
    rainEmitter.LightInfluence = 0
    rainEmitter.Parent = rainPart

    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local stateRemote = remotes:WaitForChild(RemoteNames.EnvironmentState)
    stateRemote.OnClientEvent:Connect(function(kind, payload)
        if kind == "Weather" and typeof(payload) == "table" then
            setWeather(payload.Id, payload.Name)
        end
    end)
    renderConnection = RunService.RenderStepped:Connect(function()
        local camera = workspace.CurrentCamera
        if camera and rainPart then
            rainPart.CFrame = camera.CFrame * CFrame.new(0, 5, -10)
        end
    end)
    gui.Parent = player:WaitForChild("PlayerGui")
end

return Controller
