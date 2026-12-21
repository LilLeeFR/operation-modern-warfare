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
    Lighting.Technology = Enum.Technology.Future
    Lighting.GlobalShadows = true
    atmosphere = Lighting:FindFirstChild("OMW_Atmosphere")
    if not atmosphere then
        atmosphere = Instance.new("Atmosphere")
        atmosphere.Name = "OMW_Atmosphere"
        atmosphere.Parent = Lighting
    end
    clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
    if not clouds then
        clouds = Instance.new("Clouds")
        clouds.Parent = workspace.Terrain
    end
    applyLighting()
    applyWeather("Clear")
    Players.PlayerAdded:Connect(function(player)
        task.delay(2, function()
            if player.Parent == Players and stateRemote then
                stateRemote:FireClient(player, "Weather", {Id = currentWeather, Name = EnvironmentConfig.Weather[currentWeather].DisplayName})
            end
        end)
    end)
    task.spawn(function()
        local elapsed = 0
        while true do
            task.wait(5)
            clockTime = (clockTime + (5 / EnvironmentConfig.DayLengthSeconds) * 24) % 24
            applyLighting()
            elapsed += 5
            if elapsed >= EnvironmentConfig.WeatherChangeInterval then
                elapsed = 0
                local weatherIds = {"Clear", "Rain", "Fog", "Sandstorm"}
                local nextWeather = weatherIds[random:NextInteger(1, #weatherIds)]
                applyWeather(nextWeather)
            end
        end
    end)
    Logger.Info("Dynamic day/night and weather systems initialized.")
end

return EnvironmentService
