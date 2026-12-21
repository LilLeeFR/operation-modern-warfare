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

local function generateWaterFeatures()
    local terrain = Workspace.Terrain
    local lakeSites = {
        Vector2.new(-900, -650),
        Vector2.new(1050, 850),
        Vector2.new(-1250, 1150),
    }

    for _, site in ipairs(lakeSites) do
        local cellX = math.floor((site.X + MapConfig.WorldSize.X / 2) / MapConfig.Build.TerrainChunkSize)
        local cellZ = math.floor((site.Y + MapConfig.WorldSize.Y / 2) / MapConfig.Build.TerrainChunkSize)
        local regionName = chooseRegion(cellX, cellZ)
        local surfaceY = terrainHeight(site.X, site.Y, regionName)

        terrain:FillBall(
            Vector3.new(site.X, surfaceY - 8, site.Y),
            55,
            Enum.Material.Air
        )
        terrain:FillBlock(
            CFrame.new(site.X, surfaceY - 34, site.Y),
            Vector3.new(72, 56, 72),
            Enum.Material.Water
        )
    end
    Workspace:SetAttribute("SwordmastersLakeCount", #lakeSites)
end

local function createTree(parent: Instance, x: number, surfaceY: number, z: number, random: Random)
    local tree = Instance.new("Model")
    tree.Name = "ProceduralTree"
    tree.Parent = parent

    local height = random:NextNumber(13, 20)
    local trunk = Instance.new("Part")
    trunk.Name = "Trunk"
    trunk.Shape = Enum.PartType.Cylinder
    trunk.Size = Vector3.new(height, 2.4, 2.4)
    trunk.CFrame = CFrame.new(x, surfaceY + height / 2, z) * CFrame.Angles(0, 0, math.rad(90))
    trunk.Material = Enum.Material.Wood
    trunk.Color = Color3.fromRGB(91, 65, 43)
    trunk.Anchored = true
    trunk.CanCollide = true
    trunk.Parent = tree

    local crown = Instance.new("Part")
    crown.Name = "Canopy"
    crown.Shape = Enum.PartType.Ball
    local crownSize = random:NextNumber(12, 17)
    crown.Size = Vector3.new(crownSize, crownSize * 1.15, crownSize)
    crown.Position = Vector3.new(x, surfaceY + height + crownSize * 0.28, z)
    crown.Material = Enum.Material.Grass
    crown.Color = Color3.fromRGB(
        random:NextInteger(43, 66),
        random:NextInteger(92, 125),
        random:NextInteger(43, 68)
    )
    crown.Anchored = true
    crown.CanCollide = false
    crown.CanTouch = false
    crown.CanQuery = false
    crown.Parent = tree
end

local function generateVegetation()
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local environment = world and world:FindFirstChild("Environment")
    if not environment then
        return
    end

    local size = MapConfig.WorldSize
    local chunkSize = MapConfig.Build.TerrainChunkSize
    local startX = -size.X / 2
    local startZ = -size.Y / 2
    local treeCount = 0
    local rockCount = 0

    for cellX = 0, math.ceil(size.X / chunkSize) - 1 do
        for cellZ = 0, math.ceil(size.Y / chunkSize) - 1 do
            local regionName = chooseRegion(cellX, cellZ)
            local centerX = startX + cellX * chunkSize + chunkSize / 2
            local centerZ = startZ + cellZ * chunkSize + chunkSize / 2
            local surfaceY = terrainHeight(centerX, centerZ, regionName)
            local random = Random.new((MapConfig.Seed + cellX * 83492791 + cellZ * 297121507) % 2000000000)

            local treeAmount = 0
            if regionName == "AncientForest" then
                treeAmount = 7
            elseif regionName == "VillageHeartland" then
                treeAmount = 2
            end

            for _ = 1, treeAmount do
                local x = centerX + random:NextNumber(-chunkSize * 0.42, chunkSize * 0.42)
                local z = centerZ + random:NextNumber(-chunkSize * 0.42, chunkSize * 0.42)
                if (math.abs(x) > 150 or math.abs(z) > 150)
                    and (Vector2.new(x, z) - Vector2.new(-900, -650)).Magnitude > 85
                    and (Vector2.new(x, z) - Vector2.new(1050, 850)).Magnitude > 85
                    and (Vector2.new(x, z) - Vector2.new(-1250, 1150)).Magnitude > 85 then
                    createTree(environment, x, surfaceY, z, random)
                    treeCount += 1
                end
            end

            if regionName == "HighlandMarches" or regionName == "RuinedFrontier" then
                local rockAmount = random:NextInteger(1, 3)
                for _ = 1, rockAmount do
                    local rock = Instance.new("Part")
                    rock.Name = "WorldBoulder"
                    rock.Shape = Enum.PartType.Ball
                    local diameter = random:NextNumber(5, 12)
                    rock.Size = Vector3.new(diameter, diameter * 0.72, diameter)
                    rock.Position = Vector3.new(
                        centerX + random:NextNumber(-chunkSize * 0.4, chunkSize * 0.4),
                        surfaceY + diameter * 0.3,
                        centerZ + random:NextNumber(-chunkSize * 0.4, chunkSize * 0.4)
                    )
                    rock.Material = Enum.Material.Slate
                    rock.Color = Color3.fromRGB(91, 91, 86)
                    rock.Anchored = true
                    rock.Parent = environment
                    rockCount += 1
                end
            end
        end
        if cellX % 2 == 1 then
            task.wait()
        end
    end

    Workspace:SetAttribute("SwordmastersTreeCount", treeCount)
    Workspace:SetAttribute("SwordmastersBoulderCount", rockCount)
end

local function generateMainRoad()
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local environment = world and world:FindFirstChild("Environment")
    if not environment then
        return
    end

    local size = MapConfig.WorldSize
    local chunkSize = MapConfig.Build.TerrainChunkSize
    local startX = -size.X / 2
    local startZ = -size.Y / 2
    local cellZ = math.floor((0 - startZ) / chunkSize)
    local centerZ = startZ + cellZ * chunkSize + chunkSize / 2

    for cellX = 0, math.ceil(size.X / chunkSize) - 1 do
        local centerX = startX + cellX * chunkSize + chunkSize / 2
        local regionName = chooseRegion(cellX, cellZ)
        local surfaceY = terrainHeight(centerX, centerZ, regionName)
        local road = Instance.new("Part")
        road.Name = "KingdomRoadSegment"
        road.Size = Vector3.new(chunkSize, 0.6, 12)
        road.Position = Vector3.new(centerX, surfaceY + 0.25, centerZ)
        road.Material = Enum.Material.Cobblestone
        road.Color = Color3.fromRGB(105, 99, 87)
        road.Anchored = true
        road.CanCollide = true
        road.Parent = environment
    end
end

function WorldGenerationService.Initialize()
    if generated or Workspace:GetAttribute("SwordmastersWorldGenerated") == true then
        return
    end
    Workspace:SetAttribute("SwordmastersWorldGenerated", false)
    removeTemplateBaseplate()
    generateTerrain()
    generateWaterFeatures()
    generateMainRoad()
    generateVegetation()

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
    generated = true
end

return WorldGenerationService
