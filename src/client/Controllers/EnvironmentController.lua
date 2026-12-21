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
local lightning
local weatherToken = 0
local random = Random.new()

local function setWeather(weatherId, displayName)
    weatherToken += 1
    local token = weatherToken
    weatherLabel.Text = "WEATHER: " .. string.upper(displayName or weatherId or "CLEAR")
    rainEmitter.Enabled = weatherId == "Rain" or weatherId == "Sandstorm" or weatherId == "Storm"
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
    elseif weatherId == "Storm" then
        rainEmitter.Texture = "rbxasset://textures/particles/raindrop_main.dds"
        rainEmitter.Rate = 760
        rainEmitter.Speed = NumberRange.new(115, 155)
        rainEmitter.Acceleration = Vector3.new(-18, -95, 0)
        rainEmitter.Size = NumberSequence.new(0.1)
        rainEmitter.Color = ColorSequence.new(Color3.fromRGB(155, 175, 200))
    else
        rainEmitter.Rate = 0
    end
    if lightning then lightning.Brightness = 0 end
    if weatherId == "Storm" then
        task.spawn(function()
            while weatherToken == token and rainPart and rainPart.Parent do
                task.wait(random:NextNumber(7, 15))
                if weatherToken ~= token then break end
                lightning.Brightness = random:NextNumber(3, 6)
                task.wait(0.12)
                lightning.Brightness = 0
                if random:NextNumber() > 0.65 then
                    task.wait(0.16)
                    lightning.Brightness = 2.5
                    task.wait(0.08)
                    lightning.Brightness = 0
                end
            end
        end)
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
    lightning = Instance.new("PointLight")
    lightning.Name = "OMW_LocalLightningFlash"
    lightning.Color = Color3.fromRGB(215, 225, 255)
    lightning.Range = 180
    lightning.Brightness = 0
    lightning.Parent = rainPart

    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local stateRemote = remotes:WaitForChild(RemoteNames.EnvironmentState)
    stateRemote.OnClientEvent:Connect(function(kind, payload)
        if kind == "Weather" and typeof(payload) == "table" then
            setWeather(payload.Id, payload.Name)
        elseif kind == "Clock" and typeof(payload) == "table" and typeof(payload.Time) == "number" then
            weatherLabel.Text = "TIME: " .. string.format("%02d:%02d", math.floor(payload.Time), math.floor((payload.Time % 1) * 60))
                .. "  |  " .. string.upper(workspace:GetAttribute("OMW_Weather") or "CLEAR")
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
