local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(ReplicatedStorage.Shared.Config.MapConfig)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local MapBuilder = require(script.Parent.MapBuilder)
local TerrainService = require(script.Parent.TerrainService)

local MapService = {}

local function chooseMap(): string
    local selected = Workspace:GetAttribute("OMW_SelectedMap")
    if typeof(selected) == "string" and MapConfig.Maps[selected] then
        return selected
    end
    return MapConfig.DefaultMap
end

function MapService.Initialize(): boolean
    Logger.Info("MapService starting map generation...")

    local mapId = chooseMap()
    local definition = MapConfig.Maps[mapId]
    if not definition then
        Logger.Error("Map generation failed: missing map definition for " .. tostring(mapId))
        return false
    end

    -- Bootstrap already builds the default map. Reuse it when the selected
    -- deployment map has not changed instead of rebuilding the whole world.
    local existingMap = Workspace:FindFirstChild("OMW_ActiveMap")
    if existingMap and existingMap:IsA("Folder") and existingMap:GetAttribute("MapId") == mapId
        and existingMap:FindFirstChild("MilitaryBases")
        and existingMap:GetAttribute("WorldBoundaryVersion") == 1 then
        Logger.Info("Reusing generated battlefield: " .. mapId)
        return true
    end

    local ok, result = pcall(function()
        TerrainService.Prepare(MapConfig.MapSize, definition.Theme)
        return MapBuilder.Build(mapId, definition, MapConfig)
    end)

    if not ok then
        local partialMap = Workspace:FindFirstChild("OMW_ActiveMap")
        if partialMap then
            partialMap:Destroy()
        end
        Logger.Error("Map generation failed for " .. mapId .. ": " .. tostring(result))
        return false
    end

    local generatedMap = result :: Folder
    if not generatedMap:IsA("Folder") then
        Logger.Error("Map generation failed: MapBuilder did not return a Folder.")
        return false
    end

    local defaultSpawn = Workspace:FindFirstChild("SpawnLocation")
    if defaultSpawn and defaultSpawn:IsA("SpawnLocation") then
        defaultSpawn.Enabled = false
        Logger.Info("Disabled the template SpawnLocation.")
    end

    local generatedCount = #generatedMap:GetDescendants()
    Logger.Info(string.format(
        "Generated battlefield: %s (%s) with %d objects.",
        definition.DisplayName,
        mapId,
        generatedCount
    ))
    return true
end

return MapService
