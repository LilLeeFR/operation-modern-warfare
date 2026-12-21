local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local EnvironmentConfig = require(ReplicatedStorage.Shared.Config.EnvironmentConfig)
local WorldFoundationService = {}

local function ensureFolder(parent: Instance, name: string): Folder
    local folder = parent:FindFirstChild(name)
    if folder and folder:IsA("Folder") then
        return folder
    end
    if folder then
        folder:Destroy()
    end
    folder = Instance.new("Folder")
    folder.Name = name
    folder.Parent = parent
    return folder
end

local function configureLighting()
    Lighting.Technology = EnvironmentConfig.Lighting.Technology
    Lighting.ClockTime = EnvironmentConfig.StartingClockTime
    Lighting.Brightness = EnvironmentConfig.Lighting.Brightness
    Lighting.Ambient = EnvironmentConfig.Lighting.Ambient
    Lighting.OutdoorAmbient = EnvironmentConfig.Lighting.OutdoorAmbient

    local atmosphere = Lighting:FindFirstChild("SwordmastersAtmosphere")
    if not atmosphere then
        atmosphere = Instance.new("Atmosphere")
        atmosphere.Name = "SwordmastersAtmosphere"
        atmosphere.Parent = Lighting
    end
    atmosphere.Density = EnvironmentConfig.Atmosphere.Density
    atmosphere.Haze = EnvironmentConfig.Atmosphere.Haze
    atmosphere.Glare = EnvironmentConfig.Atmosphere.Glare
    atmosphere.Color = EnvironmentConfig.Atmosphere.Color
    atmosphere.Decay = EnvironmentConfig.Atmosphere.Decay
end

function WorldFoundationService.Initialize()
    local world = ensureFolder(Workspace, "SWORDMASTERS_World")
    ensureFolder(world, "Environment")
    ensureFolder(world, "Buildings")
    ensureFolder(world, "Interactables")
    ensureFolder(world, "NPCs")
    ensureFolder(world, "SpawnedObjects")
    ensureFolder(world, "DestructionDebris")

    local spawn = world:FindFirstChild("SwordmastersSpawn")
    if not spawn then
        spawn = Instance.new("SpawnLocation")
        spawn.Name = "SwordmastersSpawn"
        spawn.Size = Vector3.new(12, 1, 12)
        spawn.CFrame = CFrame.new(0, 3, 0)
        spawn.Anchored = true
        spawn.Neutral = true
        spawn.Duration = 0
        spawn.Material = Enum.Material.Slate
        spawn.Color = Color3.fromRGB(91, 103, 83)
        spawn.Parent = world
    end

    Workspace:SetAttribute("SwordmastersWorldName", GameConfig.World.Name)
    Workspace:SetAttribute("SwordmastersWorldSeed", GameConfig.World.Seed)
    configureLighting()
end

return WorldFoundationService
