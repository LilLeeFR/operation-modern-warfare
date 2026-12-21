local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EnvironmentConfig = require(ReplicatedStorage.Shared.Config.EnvironmentConfig)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)

local EnvironmentService = {}
local stateRemote
local atmosphere
local clouds
local colorCorrection
local bloom
local sunRays
local depthOfField
local currentWeather = "Clear"
local clockTime = EnvironmentConfig.StartingClockTime
local random = Random.new()

local function applyLighting()
    Lighting.ClockTime = clockTime
    local daylight = math.clamp((math.sin((clockTime - 6) / 12 * math.pi) + 0.2) / 1.2, 0, 1)
    Lighting.Brightness = 0.55 + daylight * 2.1
    Lighting.ExposureCompensation = -0.15 + daylight * 0.2
    Lighting.OutdoorAmbient = Color3.fromRGB(35, 40, 50):Lerp(Color3.fromRGB(145, 145, 135), daylight)
    Lighting.Ambient = Color3.fromRGB(22, 25, 34):Lerp(Color3.fromRGB(105, 105, 100), daylight)
    Lighting.GlobalShadows = true
    Lighting.ShadowSoftness = 0.42
    Lighting.EnvironmentDiffuseScale = 0.38
    Lighting.EnvironmentSpecularScale = 0.62
    Lighting.FogStart = 0
    Lighting.FogEnd = 1800
    if bloom then bloom.Intensity = 0.1 + daylight * 0.08 end
    if sunRays then sunRays.Intensity = 0.01 + daylight * 0.025 end
    if depthOfField then
        depthOfField.FocusDistance = 120
        depthOfField.InFocusRadius = 90
        depthOfField.NearIntensity = 0
        depthOfField.FarIntensity = 0.035 + daylight * 0.015
    end
    if colorCorrection then
        colorCorrection.Brightness = -0.08 + daylight * 0.06
        colorCorrection.Contrast = 0.12 - daylight * 0.05
        colorCorrection.Saturation = -0.12 + daylight * 0.08
        colorCorrection.TintColor = Color3.fromRGB(178, 190, 215):Lerp(Color3.fromRGB(255, 248, 232), daylight)
    end
    workspace:SetAttribute("OMW_ClockTime", clockTime)
    workspace:SetAttribute("OMW_Daylight", daylight)
end

local function applyWeather(weatherId)
    local profile = EnvironmentConfig.Weather[weatherId]
    if not profile then return false end
    currentWeather = weatherId
    atmosphere.Density = profile.Density
    atmosphere.Haze = profile.Haze
    atmosphere.Color = profile.Color
    atmosphere.Decay = profile.Color:Lerp(Color3.fromRGB(80, 85, 95), 0.35)
    clouds.Cover = profile.Cover
    clouds.Density = profile.CloudDensity
    clouds.Color = profile.Color
    workspace:SetAttribute("OMW_Weather", weatherId)
    if stateRemote then
        stateRemote:FireAllClients("Weather", {Id = weatherId, Name = profile.DisplayName})
    end
    Logger.Info("Weather changed to " .. profile.DisplayName .. ".")
    return true
end

function EnvironmentService.SetWeather(weatherId)
    return applyWeather(weatherId)
end

function EnvironmentService.SetClockTime(value)
    if typeof(value) ~= "number" then return false end
    clockTime = value % 24
    applyLighting()
    return true
end

function EnvironmentService.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    stateRemote = remotes:WaitForChild(RemoteNames.EnvironmentState)
    Lighting.GlobalShadows = true
    atmosphere = Lighting:FindFirstChild("OMW_Atmosphere")
    if not atmosphere then
        atmosphere = Instance.new("Atmosphere")
        atmosphere.Name = "OMW_Atmosphere"
        atmosphere.Parent = Lighting
    end
    atmosphere.Offset = 0.18
    atmosphere.Glare = 0.12
    atmosphere.Decay = Color3.fromRGB(105, 115, 130)
    clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
    if not clouds then
        clouds = Instance.new("Clouds")
        clouds.Parent = workspace.Terrain
    end
    bloom = Lighting:FindFirstChild("OMW_CinematicBloom")
    if not bloom then
        bloom = Instance.new("BloomEffect")
        bloom.Name = "OMW_CinematicBloom"
        bloom.Size = 22
        bloom.Threshold = 1.15
        bloom.Intensity = 0.1
        bloom.Parent = Lighting
    end
    sunRays = Lighting:FindFirstChild("OMW_SunRays")
    if not sunRays then
        sunRays = Instance.new("SunRaysEffect")
        sunRays.Name = "OMW_SunRays"
        sunRays.Spread = 0.72
        sunRays.Intensity = 0.02
        sunRays.Parent = Lighting
    end
    depthOfField = Lighting:FindFirstChild("OMW_CinematicDepthOfField")
    if not depthOfField then
        depthOfField = Instance.new("DepthOfFieldEffect")
        depthOfField.Name = "OMW_CinematicDepthOfField"
        depthOfField.Parent = Lighting
    end
    depthOfField.Enabled = true
    depthOfField.NearIntensity = 0
    depthOfField.FarIntensity = 0.04
    depthOfField.FocusDistance = 120
    depthOfField.InFocusRadius = 90
    colorCorrection = Lighting:FindFirstChild("OMW_EnvironmentColor")
    if not colorCorrection then
        colorCorrection = Instance.new("ColorCorrectionEffect")
        colorCorrection.Name = "OMW_EnvironmentColor"
        colorCorrection.Parent = Lighting
    end
    applyLighting()
    applyWeather("Clear")
    Players.PlayerAdded:Connect(function(player)
        task.delay(2, function()
            if player.Parent == Players and stateRemote then
                stateRemote:FireClient(player, "Weather", {Id = currentWeather, Name = EnvironmentConfig.Weather[currentWeather].DisplayName})
                stateRemote:FireClient(player, "Clock", {Time = clockTime, Daylight = workspace:GetAttribute("OMW_Daylight")})
            end
        end)
    end)
    task.spawn(function()
        local elapsed = 0
        local clockSyncElapsed = 0
        while true do
            task.wait(5)
            clockTime = (clockTime + (5 / EnvironmentConfig.DayLengthSeconds) * 24) % 24
            applyLighting()
            clockSyncElapsed += 5
            if clockSyncElapsed >= 30 and stateRemote then
                clockSyncElapsed = 0
                stateRemote:FireAllClients("Clock", {Time = clockTime, Daylight = workspace:GetAttribute("OMW_Daylight")})
            end
            elapsed += 5
            if elapsed >= EnvironmentConfig.WeatherChangeInterval then
                elapsed = 0
                local weatherIds = {"Clear", "Rain", "Fog", "Sandstorm", "Storm"}
                local nextWeather = weatherIds[random:NextInteger(1, #weatherIds)]
                applyWeather(nextWeather)
            end
        end
    end)
    Logger.Info("Dynamic day/night and weather systems initialized.")
end

return EnvironmentService
