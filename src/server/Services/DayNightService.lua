local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local EnvironmentConfig = require(ReplicatedStorage.Shared.Config.EnvironmentConfig)

local DayNightService = {}
local initialized = false
local clockTime = EnvironmentConfig.StartingClockTime
local updateAccumulator = 0

local NIGHT_AMBIENT = Color3.fromRGB(30, 38, 57)
local DAY_AMBIENT = Color3.fromRGB(112, 116, 125)
local NIGHT_OUTDOOR = Color3.fromRGB(48, 58, 78)
local DAY_OUTDOOR = Color3.fromRGB(157, 164, 169)

local function applyLighting()
    local sunHeight = math.sin(((clockTime - 6) / 12) * math.pi)
    local daylight = math.clamp((sunHeight + 0.08) / 1.08, 0, 1)

    Lighting.ClockTime = clockTime
    Lighting.Brightness = 0.35 + daylight * 1.85
    Lighting.Ambient = NIGHT_AMBIENT:Lerp(DAY_AMBIENT, daylight)
    Lighting.OutdoorAmbient = NIGHT_OUTDOOR:Lerp(DAY_OUTDOOR, daylight)

    Workspace:SetAttribute("SwordmastersClockTime", clockTime)
    Workspace:SetAttribute("SwordmastersDaylight", daylight)
end

function DayNightService.Initialize()
    if initialized then return end
    initialized = true
    clockTime = EnvironmentConfig.StartingClockTime
    applyLighting()

    local dayLength = math.max(60, EnvironmentConfig.DayLengthSeconds)
    RunService.Heartbeat:Connect(function(deltaTime: number)
        clockTime = (clockTime + deltaTime * 24 / dayLength) % 24
        updateAccumulator += deltaTime
        if updateAccumulator >= 0.25 then
            updateAccumulator %= 0.25
            applyLighting()
        end
    end)
end

return DayNightService
