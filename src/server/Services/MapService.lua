local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MapConfig = require(ReplicatedStorage.Shared.Config.MapConfig)
local MapBuilder = require(script.Parent.MapBuilder)
local TerrainService = require(script.Parent.TerrainService)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)

local MapService = {}
local function chooseMap()
    local selected = workspace:GetAttribute("OMW_SelectedMap")
    if typeof(selected) == "string" and MapConfig.Maps[selected] then return selected end
    return MapConfig.DefaultMap
end

function MapService.Initialize()
    local mapId = chooseMap()
    local definition = MapConfig.Maps[mapId]
    if not definition then
        Logger.Warn("Selected map definition is missing.")
        return false
    end
    local ok, result = pcall(function()
        TerrainService.Prepare(MapConfig.MapSize, definition.Theme)
        return MapBuilder.Build(mapId, definition, MapConfig)
    end)
    if not ok then
        Logger.Warn("Map generation failed: " .. tostring(result))
        return false
    end
    Logger.Info("Generated battlefield: " .. definition.DisplayName .. " (" .. tostring(result:GetAttribute("GeneratedPartBudget")) .. " instances)")
    return true
end

return MapService
