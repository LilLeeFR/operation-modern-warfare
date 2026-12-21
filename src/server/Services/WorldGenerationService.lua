local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MapConfig = require(ReplicatedStorage.Shared.Config.MapConfig)

local WorldGenerationService = {}
local generated = false

local REGION_ORDER = {
    "VillageHeartland",
    "AncientForest",
    "HighlandMarches",
    "RuinedFrontier",
}

local REGION_MATERIALS = {
    VillageHeartland = Enum.Material.Grass,
    AncientForest = Enum.Material.Ground,
    HighlandMarches = Enum.Material.Grass,
    RuinedFrontier = Enum.Material.Ground,
}

local function chooseRegion(cellX: number, cellZ: number): string
    local random = Random.new(MapConfig.Seed + cellX * 73856093 + cellZ * 19349663)
    local totalWeight = 0
    for _, name in ipairs(REGION_ORDER) do
        totalWeight += MapConfig.Regions[name].Weight
    end
    local choice = random:NextNumber(0, totalWeight)
    for _, name in ipairs(REGION_ORDER) do
        choice -= MapConfig.Regions[name].Weight
        if choice <= 0 then
            return name
        end
    end
    return REGION_ORDER[1]
end

local function terrainHeight(worldX: number, worldZ: number, regionName: string): number
    local broad = math.noise(worldX / 1050, worldZ / 1050, MapConfig.Seed)
    local detail = math.noise(worldX / 310, worldZ / 310, MapConfig.Seed + 17)
    local height = MapConfig.GroundY + 30 + broad * 22 + detail * 5
    if regionName == "HighlandMarches" then
        height += 18 + math.abs(broad) * 20
    elseif regionName == "AncientForest" then
        height += 4
    elseif regionName == "RuinedFrontier" then
        height -= 2
    end
    return math.max(8, math.floor(height))
end

local function removeTemplateBaseplate()
    local baseplate = Workspace:FindFirstChild("Baseplate")
    if baseplate and baseplate:IsA("BasePart") then
        baseplate:Destroy()
    end
end

local function generateTerrain()
    local terrain = Workspace.Terrain
    terrain:Clear()

    local size = MapConfig.WorldSize
    local chunkSize = MapConfig.Build.TerrainChunkSize
    local chunksX = math.ceil(size.X / chunkSize)
    local chunksZ = math.ceil(size.Y / chunkSize)
    local startX = -size.X / 2
    local startZ = -size.Y / 2
    local bottomY = -64

    for xIndex = 0, chunksX - 1 do
        for zIndex = 0, chunksZ - 1 do
            local centerX = startX + xIndex * chunkSize + chunkSize / 2
            local centerZ = startZ + zIndex * chunkSize + chunkSize / 2
            local regionName = chooseRegion(xIndex, zIndex)
            local surfaceY = terrainHeight(centerX, centerZ, regionName)
            local columnHeight = surfaceY - bottomY

            terrain:FillBlock(
                CFrame.new(centerX, bottomY + columnHeight / 2, centerZ),
                Vector3.new(chunkSize, columnHeight, chunkSize),
                Enum.Material.Rock
            )
            terrain:FillBlock(
                CFrame.new(centerX, surfaceY - 4, centerZ),
                Vector3.new(chunkSize, 8, chunkSize),
                REGION_MATERIALS[regionName] or Enum.Material.Grass
            )
            terrain:FillBlock(
                CFrame.new(centerX, surfaceY - 0.5, centerZ),
                Vector3.new(chunkSize, 1, chunkSize),
                Enum.Material.Grass
            )
        end
        if xIndex % 2 == 1 then
            task.wait()
        end
    end
end

function WorldGenerationService.Initialize()
    if generated or Workspace:GetAttribute("SwordmastersWorldGenerated") == true then
        return
    end
    generated = true
    Workspace:SetAttribute("SwordmastersWorldGenerated", false)
    removeTemplateBaseplate()
    generateTerrain()

    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local spawn = world and world:FindFirstChild("SwordmastersSpawn")
    if spawn and spawn:IsA("SpawnLocation") then
        local size = MapConfig.WorldSize
        local chunkSize = MapConfig.Build.TerrainChunkSize
        local startX = -size.X / 2
        local startZ = -size.Y / 2
        local cellX = math.floor((0 - startX) / chunkSize)
        local cellZ = math.floor((0 - startZ) / chunkSize)
        local spawnX = startX + cellX * chunkSize + chunkSize / 2
        local spawnZ = startZ + cellZ * chunkSize + chunkSize / 2
        local spawnY = terrainHeight(spawnX, spawnZ, chooseRegion(cellX, cellZ))
        spawn.CFrame = CFrame.new(spawnX, spawnY + MapConfig.Build.SpawnHeight, spawnZ)
    end

    Workspace:SetAttribute("SwordmastersWorldSeed", MapConfig.Seed)
    Workspace:SetAttribute("SwordmastersWorldGenerated", true)
end

return WorldGenerationService
