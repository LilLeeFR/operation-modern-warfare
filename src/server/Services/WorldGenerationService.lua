local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MapConfig = require(ReplicatedStorage.Shared.Config.MapConfig)

local WorldGenerationService = {}
local generated = false
local villageCenter: Vector3? = nil
local fortressCenter: Vector3? = nil
local farmsteadCenter: Vector3? = nil
local hamletCenter: Vector3? = nil
local castleCenter: Vector3? = nil

local REGION_ORDER = {
    "VillageHeartland",
    "AncientForest",
    "HighlandMarches",
    "RuinedFrontier",
}

local REGION_MATERIALS = {
    VillageHeartland = Enum.Material.Grass,
    AncientForest = Enum.Material.Ground,
    HighlandMarches = Enum.Material.Rock,
    RuinedFrontier = Enum.Material.Ground,
}

local SURFACE_MATERIALS = {
    VillageHeartland = Enum.Material.Grass,
    AncientForest = Enum.Material.Grass,
    HighlandMarches = Enum.Material.Rock,
    RuinedFrontier = Enum.Material.Ground,
}

local function chooseRegion(cellX: number, cellZ: number): string
    local chunkSize = MapConfig.Build.TerrainChunkSize
    local worldX = -MapConfig.WorldSize.X / 2 + (cellX + 0.5) * chunkSize
    local worldZ = -MapConfig.WorldSize.Y / 2 + (cellZ + 0.5) * chunkSize
    local regionalNoise = math.clamp(math.noise(worldX / 1050, worldZ / 1050, MapConfig.Seed + 31) + 0.5, 0, 1)
    local totalWeight = 0
    for _, name in ipairs(REGION_ORDER) do
        totalWeight += MapConfig.Regions[name].Weight
    end
    local sample = regionalNoise * totalWeight
    for _, name in ipairs(REGION_ORDER) do
        sample -= MapConfig.Regions[name].Weight
        if sample <= 0 then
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
            Vector3.new(108, 56, 108),
            Enum.Material.Water
        )
    end
    Workspace:SetAttribute("SwordmastersLakeCount", #lakeSites)
end

local function generateRiver()
    local terrain = Workspace.Terrain
    local segmentCount = 0
    local startX = -1700
    local endX = 1700
    local step = 48
    local worldStartX = -MapConfig.WorldSize.X / 2
    local worldStartZ = -MapConfig.WorldSize.Y / 2
    local chunkSize = MapConfig.Build.TerrainChunkSize

    for x = startX, endX, step do
        local z = -1050 + math.sin(x / 650) * 160
        local cellX = math.floor((x - worldStartX) / chunkSize)
        local cellZ = math.floor((z - worldStartZ) / chunkSize)
        local regionName = chooseRegion(cellX, cellZ)
        local surfaceY = terrainHeight(x, z, regionName)

        terrain:FillBall(
            Vector3.new(x, surfaceY - 8, z),
            34,
            Enum.Material.Air
        )
        terrain:FillBlock(
            CFrame.new(x, surfaceY - 25, z),
            Vector3.new(60, 28, 60),
            Enum.Material.Water
        )
        segmentCount += 1
    end

    Workspace:SetAttribute("SwordmastersRiverSegmentCount", segmentCount)
end

local function addBuildingPart(model: Model, name: string, size: Vector3, cframe: CFrame, material: Enum.Material, color: Color3, canCollide: boolean?)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.CFrame = cframe
    part.Material = material
    part.Color = color
    part.Anchored = true
    part.CanCollide = canCollide ~= false
    part.Parent = model
    return part
end

local function addInteriorSeat(model: Model, name: string, size: Vector3, cframe: CFrame, color: Color3)
    local seat = Instance.new("Seat")
    seat.Name = name
    seat.Size = size
    seat.CFrame = cframe
    seat.Material = Enum.Material.WoodPlanks
    seat.Color = color
    seat.Anchored = true
    seat.CanCollide = true
    seat.CanTouch = true
    seat.CanQuery = true
    seat.TopSurface = Enum.SurfaceType.Smooth
    seat.BottomSurface = Enum.SurfaceType.Smooth
    seat:SetAttribute("SwordmastersUsableSeat", true)
    seat.Parent = model
    return seat
end

local function createCottage(parent: Instance, x: number, groundY: number, z: number, variation: number)
    local cottage = Instance.new("Model")
    cottage.Name = "MedievalCottage"
    cottage.Parent = parent

    local woodColors = {
        Color3.fromRGB(112, 79, 51),
        Color3.fromRGB(126, 91, 58),
        Color3.fromRGB(98, 73, 53),
    }
    local wallColor = woodColors[variation]
    local stoneColor = Color3.fromRGB(105, 101, 91)
    local roofColor = Color3.fromRGB(65, 58, 49)

    addBuildingPart(cottage, "StoneFoundation", Vector3.new(26, 2, 22), CFrame.new(x, groundY + 1, z), Enum.Material.Cobblestone, stoneColor)
    addBuildingPart(cottage, "RearWall", Vector3.new(26, 16, 1), CFrame.new(x, groundY + 10, z + 10.5), Enum.Material.WoodPlanks, wallColor)
    addBuildingPart(cottage, "LeftWall", Vector3.new(1, 16, 22), CFrame.new(x - 12.5, groundY + 10, z), Enum.Material.WoodPlanks, wallColor)
    addBuildingPart(cottage, "RightWall", Vector3.new(1, 16, 22), CFrame.new(x + 12.5, groundY + 10, z), Enum.Material.WoodPlanks, wallColor)
    addBuildingPart(cottage, "FrontLeftWall", Vector3.new(9, 16, 1), CFrame.new(x - 8.5, groundY + 10, z - 10.5), Enum.Material.WoodPlanks, wallColor)
    addBuildingPart(cottage, "FrontRightWall", Vector3.new(9, 16, 1), CFrame.new(x + 8.5, groundY + 10, z - 10.5), Enum.Material.WoodPlanks, wallColor)
    addBuildingPart(cottage, "DoorHeader", Vector3.new(8, 3, 1), CFrame.new(x, groundY + 16.5, z - 10.5), Enum.Material.Wood, wallColor)
    addBuildingPart(cottage, "Door", Vector3.new(5, 11, 0.6), CFrame.new(x, groundY + 7.5, z - 10.1), Enum.Material.Wood, Color3.fromRGB(76, 48, 30))
    addBuildingPart(cottage, "DoorHandle", Vector3.new(0.35, 0.6, 0.25), CFrame.new(x + 1.6, groundY + 7.5, z - 10.5), Enum.Material.Metal, Color3.fromRGB(180, 157, 105), false)

    for _, side in ipairs({-1, 1}) do
        addBuildingPart(
            cottage,
            "RoofSlope",
            Vector3.new(15, 1.2, 24),
            CFrame.new(x + side * 5.2, groundY + 20, z) * CFrame.Angles(0, 0, math.rad(side * -35)),
            Enum.Material.Slate,
            roofColor
        )
        addBuildingPart(
            cottage,
            "FrontWindow",
            Vector3.new(3.2, 3.6, 0.35),
            CFrame.new(x + side * 8.5, groundY + 11, z - 11.1),
            Enum.Material.Glass,
            Color3.fromRGB(119, 159, 173),
            false
        )
    end

    addBuildingPart(cottage, "Chimney", Vector3.new(3, 9, 3), CFrame.new(x - 8, groundY + 24, z + 5), Enum.Material.Cobblestone, stoneColor)

    -- Furnished interior blockout: a shared table, benches, sleeping area,
    -- storage chest, and a stone hearth make each cottage enterable and legible.
    local furnitureWood = Color3.fromRGB(83, 57, 38)
    local furnitureLight = Color3.fromRGB(145, 108, 72)
    addBuildingPart(cottage, "InteriorTableTop", Vector3.new(7, 0.45, 4), CFrame.new(x, groundY + 4.15, z + 1), Enum.Material.WoodPlanks, furnitureLight)
    for _, offset in ipairs({
        Vector3.new(-3, 0, -1.5), Vector3.new(3, 0, -1.5),
        Vector3.new(-3, 0, 1.5), Vector3.new(3, 0, 1.5),
    }) do
        addBuildingPart(cottage, "InteriorTableLeg", Vector3.new(0.45, 2.0, 0.45),
            CFrame.new(x + offset.X, groundY + 3.0, z + 1 + offset.Z), Enum.Material.Wood, furnitureWood)
    end
    addInteriorSeat(cottage, "InteriorBenchLeft", Vector3.new(7, 0.5, 1.4),
        CFrame.new(x, groundY + 3.3, z - 2.8), furnitureWood)
    addInteriorSeat(cottage, "InteriorBenchRight", Vector3.new(7, 0.5, 1.4),
        CFrame.new(x, groundY + 3.3, z + 4.8), furnitureWood)

    addBuildingPart(cottage, "BedFrame", Vector3.new(5.5, 0.8, 8),
        CFrame.new(x - 7, groundY + 2.65, z + 4.5), Enum.Material.Wood, furnitureWood)
    addBuildingPart(cottage, "BedMattress", Vector3.new(5.2, 0.65, 7.7),
        CFrame.new(x - 7, groundY + 3.35, z + 4.5), Enum.Material.Fabric, Color3.fromRGB(173, 158, 129))
    addBuildingPart(cottage, "BedHeadboard", Vector3.new(5.5, 2.8, 0.45),
        CFrame.new(x - 7, groundY + 3.8, z + 8.25), Enum.Material.WoodPlanks, furnitureWood)

    addBuildingPart(cottage, "StorageChestBase", Vector3.new(3.6, 1.8, 2.4),
        CFrame.new(x + 7.2, groundY + 2.9, z - 4.5), Enum.Material.Wood, furnitureWood)
    addBuildingPart(cottage, "StorageChestLid", Vector3.new(3.8, 0.45, 2.6),
        CFrame.new(x + 7.2, groundY + 4.0, z - 4.5), Enum.Material.WoodPlanks, furnitureLight)
    addBuildingPart(cottage, "StorageChestBand", Vector3.new(0.18, 1.9, 2.55),
        CFrame.new(x + 7.2, groundY + 2.9, z - 4.5), Enum.Material.Metal, Color3.fromRGB(89, 84, 72), false)

    addBuildingPart(cottage, "HearthStoneBase", Vector3.new(5.2, 1.4, 3.6),
        CFrame.new(x + 7.4, groundY + 2.7, z + 6.2), Enum.Material.Cobblestone, stoneColor)
    addBuildingPart(cottage, "HearthBack", Vector3.new(5.2, 5.5, 0.8),
        CFrame.new(x + 7.4, groundY + 5.6, z + 8.0), Enum.Material.Cobblestone, stoneColor)
    addBuildingPart(cottage, "HearthOpening", Vector3.new(2.7, 2.3, 0.25),
        CFrame.new(x + 7.4, groundY + 3.7, z + 7.55), Enum.Material.Basalt, Color3.fromRGB(28, 25, 22), false)
    addBuildingPart(cottage, "WallShelf", Vector3.new(5, 0.35, 1.2),
        CFrame.new(x - 7, groundY + 9, z + 9.6), Enum.Material.WoodPlanks, furnitureLight)
    return cottage
end

local function generateRuinedFortress()
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local buildings = world and world:FindFirstChild("Buildings")
    if not buildings then
        return
    end

    local size = MapConfig.WorldSize
    local chunkSize = MapConfig.Build.TerrainChunkSize
    local selectedX, selectedZ
    local selectedRegion = "RuinedFrontier"
    local bestDistance = math.huge
    for cellX = 0, math.ceil(size.X / chunkSize) - 1 do
        for cellZ = 0, math.ceil(size.Y / chunkSize) - 1 do
            local regionName = chooseRegion(cellX, cellZ)
            if regionName == "RuinedFrontier" or regionName == "HighlandMarches" then
                local centerX = -size.X / 2 + cellX * chunkSize + chunkSize / 2
                local centerZ = -size.Y / 2 + cellZ * chunkSize + chunkSize / 2
                local distance = Vector2.new(centerX, centerZ).Magnitude
                if distance > 1050 and distance < bestDistance then
                    selectedX, selectedZ = centerX, centerZ
                    selectedRegion = regionName
                    bestDistance = distance
                end
            end
        end
    end
    if not selectedX or not selectedZ then
        selectedX, selectedZ = -1280, 1280
    end

    local cellX = math.floor((selectedX + size.X / 2) / chunkSize)
    local cellZ = math.floor((selectedZ + size.Y / 2) / chunkSize)
    local surfaceY = terrainHeight(selectedX, selectedZ, chooseRegion(cellX, cellZ))
    fortressCenter = Vector3.new(selectedX, surfaceY, selectedZ)
    Workspace.Terrain:FillBlock(
        CFrame.new(selectedX, surfaceY - 5, selectedZ),
        Vector3.new(190, 10, 190),
        Enum.Material.Ground
    )
    local fortress = Instance.new("Model")
    fortress.Name = "RuinedStoneFortress"
    fortress.Parent = buildings
    fortress:SetAttribute("LandmarkType", "Fortress")
    fortress:SetAttribute("Region", selectedRegion)

    local stone = Color3.fromRGB(91, 91, 88)
    local darkStone = Color3.fromRGB(62, 64, 63)
    addBuildingPart(fortress, "Courtyard", Vector3.new(92, 1, 92), CFrame.new(selectedX, surfaceY + 0.5, selectedZ), Enum.Material.Cobblestone, darkStone)

    for _, offset in ipairs({
        Vector2.new(-38, -38), Vector2.new(38, -38),
        Vector2.new(-38, 38), Vector2.new(38, 38),
    }) do
        local tower = Instance.new("Part")
        tower.Name = "FortressTower"
        tower.Shape = Enum.PartType.Cylinder
        tower.Size = Vector3.new(25, 13, 13)
        tower.CFrame = CFrame.new(selectedX + offset.X, surfaceY + 12.5, selectedZ + offset.Y) * CFrame.Angles(0, 0, math.rad(90))
        tower.Material = Enum.Material.Cobblestone
        tower.Color = stone
        tower.Anchored = true
        tower.Parent = fortress

        addBuildingPart(
            fortress,
            "TowerCrown",
            Vector3.new(14, 2, 14),
            CFrame.new(selectedX + offset.X, surfaceY + 26, selectedZ + offset.Y),
            Enum.Material.Slate,
            darkStone
        )
    end

    addBuildingPart(fortress, "NorthCurtainWall", Vector3.new(76, 18, 6), CFrame.new(selectedX, surfaceY + 10, selectedZ + 38), Enum.Material.Cobblestone, stone)
    addBuildingPart(fortress, "WestCurtainWall", Vector3.new(6, 18, 76), CFrame.new(selectedX - 38, surfaceY + 10, selectedZ), Enum.Material.Cobblestone, stone)
    addBuildingPart(fortress, "EastCurtainWall", Vector3.new(6, 18, 76), CFrame.new(selectedX + 38, surfaceY + 10, selectedZ), Enum.Material.Cobblestone, stone)
    addBuildingPart(fortress, "SouthGateLeft", Vector3.new(30, 18, 6), CFrame.new(selectedX - 23, surfaceY + 10, selectedZ - 38), Enum.Material.Cobblestone, stone)
    addBuildingPart(fortress, "SouthGateRight", Vector3.new(30, 18, 6), CFrame.new(selectedX + 23, surfaceY + 10, selectedZ - 38), Enum.Material.Cobblestone, stone)
    addBuildingPart(fortress, "GateLintel", Vector3.new(18, 5, 7), CFrame.new(selectedX, surfaceY + 19.5, selectedZ - 38), Enum.Material.Slate, darkStone)

    local keepZ = selectedZ + 8
    local keepFrontZ = keepZ - 12
    addBuildingPart(fortress, "KeepFoundation", Vector3.new(30, 3, 30), CFrame.new(selectedX, surfaceY + 1.5, keepZ), Enum.Material.Cobblestone, darkStone)
    addBuildingPart(fortress, "KeepInteriorFloor", Vector3.new(22, 0.4, 22), CFrame.new(selectedX, surfaceY + 3.2, keepZ), Enum.Material.Cobblestone, darkStone)

    -- Four separate walls leave a real, walk-through entry instead of a solid block.
    addBuildingPart(fortress, "KeepWestWall", Vector3.new(2, 22, 26), CFrame.new(selectedX - 12, surfaceY + 14, keepZ), Enum.Material.Slate, stone)
    addBuildingPart(fortress, "KeepEastWall", Vector3.new(2, 22, 26), CFrame.new(selectedX + 12, surfaceY + 14, keepZ), Enum.Material.Slate, stone)
    addBuildingPart(fortress, "KeepRearWall", Vector3.new(26, 22, 2), CFrame.new(selectedX, surfaceY + 14, keepZ + 12), Enum.Material.Slate, stone)
    addBuildingPart(fortress, "KeepFrontLeftWall", Vector3.new(10, 22, 2), CFrame.new(selectedX - 8, surfaceY + 14, keepFrontZ), Enum.Material.Slate, stone)
    addBuildingPart(fortress, "KeepFrontRightWall", Vector3.new(10, 22, 2), CFrame.new(selectedX + 8, surfaceY + 14, keepFrontZ), Enum.Material.Slate, stone)
    addBuildingPart(fortress, "KeepFrontLintel", Vector3.new(6, 11, 2), CFrame.new(selectedX, surfaceY + 19.5, keepFrontZ), Enum.Material.Slate, darkStone)
    addBuildingPart(fortress, "Door", Vector3.new(6, 12, 0.7), CFrame.new(selectedX, surfaceY + 9, keepFrontZ), Enum.Material.Wood, Color3.fromRGB(70, 45, 30))
    addBuildingPart(fortress, "DoorHandle", Vector3.new(0.35, 0.7, 0.25), CFrame.new(selectedX + 2, surfaceY + 9, keepFrontZ - 0.45), Enum.Material.Metal, Color3.fromRGB(180, 157, 105), false)
    addBuildingPart(fortress, "KeepRoof", Vector3.new(32, 3, 32), CFrame.new(selectedX, surfaceY + 26.5, keepZ), Enum.Material.Slate, darkStone)

    -- A simple throne area and council table make the keep interior usable.
    addInteriorSeat(fortress, "KeepThroneSeat", Vector3.new(4, 0.5, 4),
        CFrame.new(selectedX, surfaceY + 3.8, keepZ + 7), Color3.fromRGB(105, 66, 42))
    addBuildingPart(fortress, "KeepThroneBack", Vector3.new(4, 5, 0.7),
        CFrame.new(selectedX, surfaceY + 6.3, keepZ + 9), Enum.Material.Wood, Color3.fromRGB(83, 49, 31))
    addBuildingPart(fortress, "KeepCouncilTable", Vector3.new(10, 0.6, 4),
        CFrame.new(selectedX, surfaceY + 5.2, keepZ - 3), Enum.Material.WoodPlanks, Color3.fromRGB(116, 81, 52))
    for _, side in ipairs({-1, 1}) do
        addBuildingPart(fortress, "KeepCouncilTableLeg", Vector3.new(0.6, 2.4, 0.6),
            CFrame.new(selectedX + side * 4.2, surfaceY + 4.0, keepZ - 3), Enum.Material.Wood, Color3.fromRGB(83, 57, 38))
    end

    Workspace:SetAttribute("SwordmastersFortressCount", 1)
end

local function createMarketStall(parent: Model, name: string, x: number, groundY: number, z: number, clothColor: Color3)
    local stall = Instance.new("Model")
    stall.Name = name
    stall.Parent = parent
    local wood = Color3.fromRGB(105, 73, 48)
    addBuildingPart(stall, "MarketCounter", Vector3.new(12, 1, 3), CFrame.new(x, groundY + 3.2, z), Enum.Material.WoodPlanks, wood)
    for _, side in ipairs({-1, 1}) do
        for _, depth in ipairs({-1, 1}) do
            addBuildingPart(stall, "AwningPost", Vector3.new(0.7, 8, 0.7), CFrame.new(x + side * 5.5, groundY + 5, z + depth * 4), Enum.Material.Wood, wood)
        end
    end
    addBuildingPart(stall, "MarketAwning", Vector3.new(14, 0.7, 10), CFrame.new(x, groundY + 9.3, z), Enum.Material.Fabric, clothColor, false)
    addBuildingPart(stall, "MarketCrate", Vector3.new(2.2, 1.8, 2.2), CFrame.new(x - 3.5, groundY + 4.6, z), Enum.Material.Wood, Color3.fromRGB(125, 91, 58))
    addBuildingPart(stall, "MarketBasket", Vector3.new(2, 1.4, 2), CFrame.new(x + 3.5, groundY + 4.5, z), Enum.Material.Wood, Color3.fromRGB(142, 113, 76))
    return stall
end

local function createVillageInn(parent: Model, x: number, groundY: number, z: number)
    local inn = Instance.new("Model")
    inn.Name = "VillageInn"
    inn.Parent = parent
    local timber = Color3.fromRGB(100, 68, 45)
    local darkTimber = Color3.fromRGB(68, 45, 31)
    local stone = Color3.fromRGB(105, 101, 91)
    addBuildingPart(inn, "InnFoundation", Vector3.new(36, 2, 32), CFrame.new(x, groundY + 1, z), Enum.Material.Cobblestone, stone)
    addBuildingPart(inn, "InnInteriorFloor", Vector3.new(34, 0.4, 30), CFrame.new(x, groundY + 2.2, z), Enum.Material.WoodPlanks, Color3.fromRGB(120, 87, 59))
    addBuildingPart(inn, "InnRearWall", Vector3.new(36, 18, 1), CFrame.new(x, groundY + 11, z + 15.5), Enum.Material.WoodPlanks, timber)
    addBuildingPart(inn, "InnWestWall", Vector3.new(1, 18, 32), CFrame.new(x - 17.5, groundY + 11, z), Enum.Material.WoodPlanks, timber)
    addBuildingPart(inn, "InnEastWall", Vector3.new(1, 18, 32), CFrame.new(x + 17.5, groundY + 11, z), Enum.Material.WoodPlanks, timber)
    addBuildingPart(inn, "InnFrontLeftWall", Vector3.new(12, 18, 1), CFrame.new(x - 12, groundY + 11, z - 15.5), Enum.Material.WoodPlanks, timber)
    addBuildingPart(inn, "InnFrontRightWall", Vector3.new(12, 18, 1), CFrame.new(x + 12, groundY + 11, z - 15.5), Enum.Material.WoodPlanks, timber)
    addBuildingPart(inn, "InnDoorHeader", Vector3.new(12, 5, 1), CFrame.new(x, groundY + 17.5, z - 15.5), Enum.Material.Wood, darkTimber)
    addBuildingPart(inn, "Door", Vector3.new(10, 13, 0.7), CFrame.new(x, groundY + 8.5, z - 15.1), Enum.Material.Wood, darkTimber)
    addBuildingPart(inn, "DoorHandle", Vector3.new(0.35, 0.7, 0.25), CFrame.new(x + 3.6, groundY + 8.5, z - 15.55), Enum.Material.Metal, Color3.fromRGB(180, 157, 105), false)
    addBuildingPart(inn, "InnRoofWest", Vector3.new(21, 1.4, 36), CFrame.new(x - 7.5, groundY + 21, z) * CFrame.Angles(0, 0, math.rad(-34)), Enum.Material.Slate, Color3.fromRGB(63, 56, 48))
    addBuildingPart(inn, "InnRoofEast", Vector3.new(21, 1.4, 36), CFrame.new(x + 7.5, groundY + 21, z) * CFrame.Angles(0, 0, math.rad(34)), Enum.Material.Slate, Color3.fromRGB(63, 56, 48))
    addBuildingPart(inn, "InnTableTop", Vector3.new(8, 0.5, 4), CFrame.new(x + 6, groundY + 4.2, z + 1), Enum.Material.WoodPlanks, Color3.fromRGB(139, 101, 67))
    for _, side in ipairs({-1, 1}) do
        addBuildingPart(inn, "InnTableLeg", Vector3.new(0.5, 2, 0.5), CFrame.new(x + 6 + side * 3, groundY + 3, z + 1), Enum.Material.Wood, darkTimber)
    end
    addInteriorSeat(inn, "InnBenchLeft", Vector3.new(7, 0.5, 1.4), CFrame.new(x + 6, groundY + 3.3, z - 2), darkTimber)
    addInteriorSeat(inn, "InnBenchRight", Vector3.new(7, 0.5, 1.4), CFrame.new(x + 6, groundY + 3.3, z + 4), darkTimber)
    addBuildingPart(inn, "InnBedFrame", Vector3.new(5, 0.8, 8), CFrame.new(x - 10, groundY + 2.7, z + 5), Enum.Material.Wood, darkTimber)
    addBuildingPart(inn, "InnBedMattress", Vector3.new(4.8, 0.6, 7.8), CFrame.new(x - 10, groundY + 3.4, z + 5), Enum.Material.Fabric, Color3.fromRGB(173, 158, 129))
    addBuildingPart(inn, "InnHearthBase", Vector3.new(5, 1.2, 3.5), CFrame.new(x + 11, groundY + 2.8, z + 10), Enum.Material.Cobblestone, stone)
    local hearth = addBuildingPart(inn, "InnHearthOpening", Vector3.new(2.4, 2.2, 0.25), CFrame.new(x + 11, groundY + 4.1, z + 8.2), Enum.Material.Basalt, Color3.fromRGB(32, 27, 23), false)
    local hearthLight = Instance.new("PointLight")
    hearthLight.Name = "WarmHearthLight"
    hearthLight.Color = Color3.fromRGB(255, 166, 91)
    hearthLight.Brightness = 0.8
    hearthLight.Range = 14
    hearthLight.Parent = hearth
    return inn
end

local function createVillageSmithy(parent: Model, x: number, groundY: number, z: number)
    local smithy = Instance.new("Model")
    smithy.Name = "VillageSmithy"
    smithy.Parent = parent
    local timber = Color3.fromRGB(89, 58, 39)
    local stone = Color3.fromRGB(92, 89, 82)
    addBuildingPart(smithy, "SmithyFoundation", Vector3.new(36, 2, 30), CFrame.new(x, groundY + 1, z), Enum.Material.Cobblestone, stone)
    addBuildingPart(smithy, "SmithyInteriorFloor", Vector3.new(34, 0.4, 28), CFrame.new(x, groundY + 2.2, z), Enum.Material.Cobblestone, Color3.fromRGB(112, 106, 92))
    addBuildingPart(smithy, "SmithyRearWall", Vector3.new(36, 18, 1), CFrame.new(x, groundY + 11, z + 14.5), Enum.Material.WoodPlanks, timber)
    addBuildingPart(smithy, "SmithyWestWall", Vector3.new(1, 18, 30), CFrame.new(x - 17.5, groundY + 11, z), Enum.Material.WoodPlanks, timber)
    addBuildingPart(smithy, "SmithyEastWall", Vector3.new(1, 18, 30), CFrame.new(x + 17.5, groundY + 11, z), Enum.Material.WoodPlanks, timber)
    addBuildingPart(smithy, "SmithyFrontLeftWall", Vector3.new(12, 18, 1), CFrame.new(x - 12, groundY + 11, z - 14.5), Enum.Material.WoodPlanks, timber)
    addBuildingPart(smithy, "SmithyFrontRightWall", Vector3.new(12, 18, 1), CFrame.new(x + 12, groundY + 11, z - 14.5), Enum.Material.WoodPlanks, timber)
    addBuildingPart(smithy, "SmithyDoorHeader", Vector3.new(12, 5, 1), CFrame.new(x, groundY + 17.5, z - 14.5), Enum.Material.Wood, timber)
    addBuildingPart(smithy, "Door", Vector3.new(10, 13, 0.7), CFrame.new(x, groundY + 8.5, z - 14.1), Enum.Material.Wood, Color3.fromRGB(64, 42, 29))
    addBuildingPart(smithy, "DoorHandle", Vector3.new(0.35, 0.7, 0.25), CFrame.new(x + 3.6, groundY + 8.5, z - 14.55), Enum.Material.Metal, Color3.fromRGB(170, 151, 115), false)
    addBuildingPart(smithy, "SmithyRoofWest", Vector3.new(21, 1.4, 34), CFrame.new(x - 7.5, groundY + 21, z) * CFrame.Angles(0, 0, math.rad(-34)), Enum.Material.Slate, Color3.fromRGB(59, 53, 47))
    addBuildingPart(smithy, "SmithyRoofEast", Vector3.new(21, 1.4, 34), CFrame.new(x + 7.5, groundY + 21, z) * CFrame.Angles(0, 0, math.rad(34)), Enum.Material.Slate, Color3.fromRGB(59, 53, 47))
    addBuildingPart(smithy, "SmithyWorkBench", Vector3.new(10, 0.8, 3), CFrame.new(x - 7, groundY + 3.5, z + 3), Enum.Material.WoodPlanks, Color3.fromRGB(108, 76, 50))
    addBuildingPart(smithy, "SmithyStorageShelf", Vector3.new(8, 5, 1), CFrame.new(x + 10, groundY + 4.5, z + 8), Enum.Material.Wood, timber)
    addBuildingPart(smithy, "SmithyFurnaceBase", Vector3.new(6, 4, 5), CFrame.new(x + 10, groundY + 4, z - 5), Enum.Material.Basalt, stone)
    local furnaceGlow = addBuildingPart(smithy, "SmithyFurnaceGlow", Vector3.new(2.5, 2.2, 0.2), CFrame.new(x + 10, groundY + 4.3, z - 7.6), Enum.Material.Neon, Color3.fromRGB(255, 117, 54), false)
    furnaceGlow.Transparency = 0.22
    local glow = Instance.new("PointLight")
    glow.Name = "SmithyFurnaceLight"
    glow.Color = Color3.fromRGB(255, 135, 72)
    glow.Brightness = 1.1
    glow.Range = 16
    glow.Parent = furnaceGlow
    addBuildingPart(smithy, "SmithySupplyCrate", Vector3.new(3, 2.5, 3), CFrame.new(x - 12, groundY + 3.25, z + 9), Enum.Material.Wood, Color3.fromRGB(116, 83, 55))
    return smithy
end

local function generateVillage()
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local buildings = world and world:FindFirstChild("Buildings")
    if not buildings then
        return
    end

    local size = MapConfig.WorldSize
    local chunkSize = MapConfig.Build.TerrainChunkSize
    local selectedX, selectedZ
    local bestDistance = math.huge
    for cellX = 0, math.ceil(size.X / chunkSize) - 1 do
        for cellZ = 0, math.ceil(size.Y / chunkSize) - 1 do
            if chooseRegion(cellX, cellZ) == "VillageHeartland" then
                local centerX = -size.X / 2 + cellX * chunkSize + chunkSize / 2
                local centerZ = -size.Y / 2 + cellZ * chunkSize + chunkSize / 2
                local distance = Vector2.new(centerX, centerZ).Magnitude
                if distance > 350 and distance < bestDistance then
                    selectedX, selectedZ = centerX, centerZ
                    bestDistance = distance
                end
            end
        end
    end

    if not selectedX or not selectedZ then
        selectedX, selectedZ = 640, 128
    end
    local cellX = math.floor((selectedX + size.X / 2) / chunkSize)
    local cellZ = math.floor((selectedZ + size.Y / 2) / chunkSize)
    local surfaceY = terrainHeight(selectedX, selectedZ, chooseRegion(cellX, cellZ))
    villageCenter = Vector3.new(selectedX, surfaceY, selectedZ)
    Workspace:SetAttribute("SwordmastersVillageCenter", villageCenter)
    Workspace.Terrain:FillBlock(
        CFrame.new(selectedX, surfaceY - 4, selectedZ),
        Vector3.new(220, 8, 220),
        Enum.Material.Grass
    )

    local village = Instance.new("Model")
    village.Name = "HeartlandVillage"
    village.Parent = buildings
    village:SetAttribute("Region", "VillageHeartland")

    addBuildingPart(
        village,
        "VillageSquare",
        Vector3.new(28, 0.5, 28),
        CFrame.new(selectedX, surfaceY + 0.3, selectedZ),
        Enum.Material.Cobblestone,
        Color3.fromRGB(120, 113, 98)
    )

    local offsets = {
        Vector2.new(-42, -42),
        Vector2.new(42, -42),
        Vector2.new(-42, 42),
        Vector2.new(42, 42),
    }
    for index, offset in ipairs(offsets) do
        createCottage(
            village,
            selectedX + offset.X,
            surfaceY,
            selectedZ + offset.Y,
            ((index - 1) % 3) + 1
        )
    end

    createVillageInn(village, selectedX, surfaceY, selectedZ + 88)
    createMarketStall(village, "VillageMarketStall_West", selectedX - 27, surfaceY, selectedZ, Color3.fromRGB(137, 78, 65))
    createMarketStall(village, "VillageMarketStall_East", selectedX + 27, surfaceY, selectedZ, Color3.fromRGB(85, 111, 73))
    createVillageSmithy(village, selectedX - 88, surfaceY, selectedZ)
    addInteriorSeat(village, "VillageSquareBenchNorth", Vector3.new(7, 0.5, 1.4),
        CFrame.new(selectedX, surfaceY + 3.3, selectedZ + 22), Color3.fromRGB(83, 57, 38))
    addBuildingPart(village, "VillageSquareBenchNorthBack", Vector3.new(7, 2.2, 0.45),
        CFrame.new(selectedX, surfaceY + 4.5, selectedZ + 23), Enum.Material.Wood, Color3.fromRGB(75, 49, 34))
    addInteriorSeat(village, "VillageSquareBenchSouth", Vector3.new(7, 0.5, 1.4),
        CFrame.new(selectedX, surfaceY + 3.3, selectedZ - 22), Color3.fromRGB(83, 57, 38))
    addBuildingPart(village, "VillageSquareBenchSouthBack", Vector3.new(7, 2.2, 0.45),
        CFrame.new(selectedX, surfaceY + 4.5, selectedZ - 23), Enum.Material.Wood, Color3.fromRGB(75, 49, 34))

    Workspace:SetAttribute("SwordmastersVillageCount", 1)
    Workspace:SetAttribute("SwordmastersVillageBuildingCount", #offsets + 2)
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
    local spawnCellX = math.floor((0 - startX) / chunkSize)
    local spawnCellZ = math.floor((chunkSize - startZ) / chunkSize)
    local spawnCenter = Vector2.new(
        startX + spawnCellX * chunkSize + chunkSize / 2,
        startZ + spawnCellZ * chunkSize + chunkSize / 2
    )
    local roadCellZ = math.floor((0 - startZ) / chunkSize)
    local roadCenterZ = startZ + roadCellZ * chunkSize + chunkSize / 2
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
                treeAmount = random:NextInteger(2, 4)
            elseif regionName == "VillageHeartland" then
                treeAmount = random:NextInteger(0, 1)
            end

            for _ = 1, treeAmount do
                local x = centerX + random:NextNumber(-chunkSize * 0.42, chunkSize * 0.42)
                local z = centerZ + random:NextNumber(-chunkSize * 0.42, chunkSize * 0.42)
                if (math.abs(x) > 150 or math.abs(z) > 150)
                    and (Vector2.new(x, z) - spawnCenter).Magnitude > 58
                    and math.abs(z - roadCenterZ) > 18
                    and (not villageCenter or (Vector2.new(x, z) - Vector2.new(villageCenter.X, villageCenter.Z)).Magnitude > 150)
                    and (not fortressCenter or (Vector2.new(x, z) - Vector2.new(fortressCenter.X, fortressCenter.Z)).Magnitude > 115)
                    and (not farmsteadCenter or (Vector2.new(x, z) - Vector2.new(farmsteadCenter.X, farmsteadCenter.Z)).Magnitude > 150)
                    and (not hamletCenter or (Vector2.new(x, z) - Vector2.new(hamletCenter.X, hamletCenter.Z)).Magnitude > 120)
                    and (not castleCenter or (Vector2.new(x, z) - Vector2.new(castleCenter.X, castleCenter.Z)).Magnitude > 180)
                    and (Vector2.new(x, z) - Vector2.new(-900, -650)).Magnitude > 85
                    and (Vector2.new(x, z) - Vector2.new(1050, 850)).Magnitude > 85
                    and (Vector2.new(x, z) - Vector2.new(-1250, 1150)).Magnitude > 85 then
                    createTree(environment, x, surfaceY, z, random)
                    treeCount += 1
                end
            end

            if regionName == "HighlandMarches" or regionName == "RuinedFrontier" then
                local rockAmount = random:NextInteger(1, 2)
                for _ = 1, rockAmount do
                    local rockX = centerX + random:NextNumber(-chunkSize * 0.4, chunkSize * 0.4)
                    local rockZ = centerZ + random:NextNumber(-chunkSize * 0.4, chunkSize * 0.4)
                    local rockPosition = Vector2.new(rockX, rockZ)
                    local clearOfLandmarks = (not villageCenter or (rockPosition - Vector2.new(villageCenter.X, villageCenter.Z)).Magnitude > 160)
                        and (not fortressCenter or (rockPosition - Vector2.new(fortressCenter.X, fortressCenter.Z)).Magnitude > 135)
                        and (not farmsteadCenter or (rockPosition - Vector2.new(farmsteadCenter.X, farmsteadCenter.Z)).Magnitude > 155)
                        and (not hamletCenter or (rockPosition - Vector2.new(hamletCenter.X, hamletCenter.Z)).Magnitude > 125)
                        and (not castleCenter or (rockPosition - Vector2.new(castleCenter.X, castleCenter.Z)).Magnitude > 200)
                    local clearOfWater = (rockPosition - Vector2.new(-900, -650)).Magnitude > 85
                        and (rockPosition - Vector2.new(1050, 850)).Magnitude > 85
                        and (rockPosition - Vector2.new(-1250, 1150)).Magnitude > 85
                    if (rockPosition - spawnCenter).Magnitude > 72
                        and math.abs(rockZ - roadCenterZ) > 28
                        and clearOfLandmarks
                        and clearOfWater then
                        local rock = Instance.new("Part")
                        rock.Name = "WorldBoulder"
                        rock.Shape = Enum.PartType.Ball
                        local diameter = random:NextNumber(5, 12)
                        rock.Size = Vector3.new(diameter, diameter * 0.72, diameter)
                        rock.Position = Vector3.new(rockX, surfaceY + diameter * 0.3, rockZ)
                        rock.Material = Enum.Material.Slate
                        rock.Color = Color3.fromRGB(91, 91, 86)
                        rock.Anchored = true
                        rock.Parent = environment
                        rockCount += 1
                    end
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

local function generateRiverBridge()
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local buildings = world and world:FindFirstChild("Buildings")
    if not buildings then return end

    -- The river crosses the map near x=0 at this deterministic centerline point.
    local bridgeX = 0
    local bridgeZ = -1050
    local cellX = math.floor((bridgeX + MapConfig.WorldSize.X / 2) / MapConfig.Build.TerrainChunkSize)
    local cellZ = math.floor((bridgeZ + MapConfig.WorldSize.Y / 2) / MapConfig.Build.TerrainChunkSize)
    local surfaceY = terrainHeight(bridgeX, bridgeZ, chooseRegion(cellX, cellZ))
    -- Keep the deck close to the bank surface so characters can walk onto it without a tall step.
    local deckY = surfaceY + 1.0

    local bridge = Instance.new("Model")
    bridge.Name = "RiverStoneBridge"
    bridge.Parent = buildings
    bridge:SetAttribute("LandmarkType", "Bridge")

    addBuildingPart(bridge, "BridgeDeck", Vector3.new(20, 1.5, 112),
        CFrame.new(bridgeX, deckY, bridgeZ), Enum.Material.WoodPlanks, Color3.fromRGB(112, 83, 55))
    addBuildingPart(bridge, "BridgeRailLeft", Vector3.new(1.2, 5, 112),
        CFrame.new(bridgeX - 9.4, deckY + 3, bridgeZ), Enum.Material.Wood, Color3.fromRGB(77, 54, 37))
    addBuildingPart(bridge, "BridgeRailRight", Vector3.new(1.2, 5, 112),
        CFrame.new(bridgeX + 9.4, deckY + 3, bridgeZ), Enum.Material.Wood, Color3.fromRGB(77, 54, 37))

    for _, offsetZ in ipairs({-52, -26, 0, 26, 52}) do
        for _, side in ipairs({-1, 1}) do
            addBuildingPart(bridge, "BridgeRailPost", Vector3.new(1.5, 6, 1.5),
                CFrame.new(bridgeX + side * 9.4, deckY + 3, bridgeZ + offsetZ),
                Enum.Material.Wood, Color3.fromRGB(91, 65, 43))
        end
    end

    for _, offsetZ in ipairs({-42, 42}) do
        addBuildingPart(bridge, "BridgeStoneAbutment", Vector3.new(26, 5, 12),
            CFrame.new(bridgeX, deckY - 3, bridgeZ + offsetZ),
            Enum.Material.Cobblestone, Color3.fromRGB(91, 91, 86))
    end

    Workspace:SetAttribute("SwordmastersBridgeCount", 1)
end

local function generateFarmstead()
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local buildings = world and world:FindFirstChild("Buildings")
    if not buildings then return end

    local size = MapConfig.WorldSize
    local chunkSize = MapConfig.Build.TerrainChunkSize
    local target = Vector2.new(850, -300)
    local selectedX, selectedZ
    local bestDistance = math.huge
    for cellX = 0, math.ceil(size.X / chunkSize) - 1 do
        for cellZ = 0, math.ceil(size.Y / chunkSize) - 1 do
            local regionName = chooseRegion(cellX, cellZ)
            local x = -size.X / 2 + cellX * chunkSize + chunkSize / 2
            local z = -size.Y / 2 + cellZ * chunkSize + chunkSize / 2
            local point = Vector2.new(x, z)
            local riverZ = -1050 + math.sin(x / 650) * 160
            local clearOfVillage = not villageCenter or (point - Vector2.new(villageCenter.X, villageCenter.Z)).Magnitude > 500
            local clearOfFortress = not fortressCenter or (point - Vector2.new(fortressCenter.X, fortressCenter.Z)).Magnitude > 240
            local clearOfRiver = math.abs(z - riverZ) > 170
            local clearOfRoad = math.abs(z) > 85
            local clearOfLakes = (point - Vector2.new(-900, -650)).Magnitude > 150
                and (point - Vector2.new(1050, 850)).Magnitude > 150
                and (point - Vector2.new(-1250, 1150)).Magnitude > 150
            if regionName == "VillageHeartland" and clearOfVillage and clearOfFortress
                and clearOfRiver and clearOfRoad and clearOfLakes then
                local distance = (point - target).Magnitude
                if distance < bestDistance then
                    selectedX, selectedZ = x, z
                    bestDistance = distance
                end
            end
        end
    end
    if not selectedX then selectedX, selectedZ = 850, -300 end

    local cellX = math.floor((selectedX + size.X / 2) / chunkSize)
    local cellZ = math.floor((selectedZ + size.Y / 2) / chunkSize)
    local surfaceY = terrainHeight(selectedX, selectedZ, chooseRegion(cellX, cellZ))
    farmsteadCenter = Vector3.new(selectedX, surfaceY, selectedZ)
    Workspace.Terrain:FillBlock(CFrame.new(selectedX, surfaceY - 3, selectedZ), Vector3.new(210, 6, 170), Enum.Material.Grass)

    local farm = Instance.new("Model")
    farm.Name = "HeartlandFarmstead"
    farm.Parent = buildings
    farm:SetAttribute("LandmarkType", "Farmstead")

    local barn = Instance.new("Model")
    barn.Name = "FarmsteadBarn"
    barn.Parent = farm
    local barnX, barnZ = selectedX, selectedZ + 25
    local wood = Color3.fromRGB(111, 69, 47)
    local darkWood = Color3.fromRGB(75, 48, 34)
    addBuildingPart(barn, "BarnFoundation", Vector3.new(40, 2, 32), CFrame.new(barnX, surfaceY + 1, barnZ), Enum.Material.Cobblestone, Color3.fromRGB(99, 95, 84))
    addBuildingPart(barn, "BarnRearWall", Vector3.new(40, 17, 1), CFrame.new(barnX, surfaceY + 10.5, barnZ + 15.5), Enum.Material.WoodPlanks, wood)
    addBuildingPart(barn, "BarnWestWall", Vector3.new(1, 17, 32), CFrame.new(barnX - 19.5, surfaceY + 10.5, barnZ), Enum.Material.WoodPlanks, wood)
    addBuildingPart(barn, "BarnEastWall", Vector3.new(1, 17, 32), CFrame.new(barnX + 19.5, surfaceY + 10.5, barnZ), Enum.Material.WoodPlanks, wood)
    addBuildingPart(barn, "BarnFrontLeftWall", Vector3.new(13, 17, 1), CFrame.new(barnX - 13.5, surfaceY + 10.5, barnZ - 15.5), Enum.Material.WoodPlanks, wood)
    addBuildingPart(barn, "BarnFrontRightWall", Vector3.new(13, 17, 1), CFrame.new(barnX + 13.5, surfaceY + 10.5, barnZ - 15.5), Enum.Material.WoodPlanks, wood)
    addBuildingPart(barn, "BarnDoorHeader", Vector3.new(14, 3, 1), CFrame.new(barnX, surfaceY + 19.5, barnZ - 15.5), Enum.Material.Wood, darkWood)
    addBuildingPart(barn, "Door", Vector3.new(12, 14, 0.7), CFrame.new(barnX, surfaceY + 9, barnZ - 15.2), Enum.Material.Wood, darkWood)
    addBuildingPart(barn, "DoorHandle", Vector3.new(0.4, 0.8, 0.25), CFrame.new(barnX + 4.5, surfaceY + 9, barnZ - 15.65), Enum.Material.Metal, Color3.fromRGB(175, 151, 105), false)
    addBuildingPart(barn, "BarnRoofWest", Vector3.new(23, 1.5, 36), CFrame.new(barnX - 8, surfaceY + 20, barnZ) * CFrame.Angles(0, 0, math.rad(-32)), Enum.Material.Slate, Color3.fromRGB(62, 55, 48))
    addBuildingPart(barn, "BarnRoofEast", Vector3.new(23, 1.5, 36), CFrame.new(barnX + 8, surfaceY + 20, barnZ) * CFrame.Angles(0, 0, math.rad(32)), Enum.Material.Slate, Color3.fromRGB(62, 55, 48))
    for index = 1, 4 do
        addBuildingPart(barn, "HayBale", Vector3.new(4, 3, 3), CFrame.new(barnX - 10 + (index % 2) * 8, surfaceY + 3.5, barnZ + 5 + math.floor((index - 1) / 2) * 6), Enum.Material.Fabric, Color3.fromRGB(173, 148, 91))
    end

    local field = Instance.new("Model")
    field.Name = "WheatField"
    field.Parent = farm
    local fieldX, fieldZ = selectedX + 64, selectedZ - 4
    addBuildingPart(field, "CropSoil", Vector3.new(62, 0.5, 72), CFrame.new(fieldX, surfaceY + 0.25, fieldZ), Enum.Material.Ground, Color3.fromRGB(91, 69, 48))
    local cropCount = 0
    for row = 1, 6 do
        for column = 1, 6 do
            local x = fieldX - 25 + (row - 1) * 10
            local z = fieldZ - 28 + (column - 1) * 11
            local stalk = Instance.new("Part")
            stalk.Name = "WheatCropStalk"
            stalk.Shape = Enum.PartType.Cylinder
            stalk.Size = Vector3.new(2.4, 0.55, 0.55)
            stalk.CFrame = CFrame.new(x, surfaceY + 1.65, z) * CFrame.Angles(0, 0, math.rad(90))
            stalk.Material = Enum.Material.Grass
            stalk.Color = Color3.fromRGB(102, 132, 57)
            stalk.Anchored = true
            stalk.CanCollide = false
            stalk.CanTouch = false
            stalk.CanQuery = false
            stalk.Parent = field
            local head = Instance.new("Part")
            head.Name = "WheatSeedHead"
            head.Shape = Enum.PartType.Ball
            head.Size = Vector3.new(0.8, 1.1, 0.8)
            head.Position = Vector3.new(x, surfaceY + 2.75, z)
            head.Material = Enum.Material.Grass
            head.Color = Color3.fromRGB(193, 164, 81)
            head.Anchored = true
            head.CanCollide = false
            head.CanTouch = false
            head.CanQuery = false
            head.Parent = field
            cropCount += 1
        end
    end

    local fenceColor = Color3.fromRGB(91, 65, 43)
    for _, side in ipairs({-1, 1}) do
        local fenceX = fieldX + side * 33
        addBuildingPart(field, "CropFenceRail", Vector3.new(1, 1, 76), CFrame.new(fenceX, surfaceY + 2.5, fieldZ), Enum.Material.Wood, fenceColor)
        addBuildingPart(field, "CropFenceRail", Vector3.new(1, 1, 76), CFrame.new(fenceX, surfaceY + 4.3, fieldZ), Enum.Material.Wood, fenceColor)
        for post = -3, 3 do
            addBuildingPart(field, "CropFencePost", Vector3.new(1.2, 5.2, 1.2), CFrame.new(fenceX, surfaceY + 2.6, fieldZ + post * 12), Enum.Material.Wood, darkWood)
        end
    end
    for _, side in ipairs({-1, 1}) do
        local fenceZ = fieldZ + side * 38
        addBuildingPart(field, "CropFenceRail", Vector3.new(66, 1, 1), CFrame.new(fieldX, surfaceY + 2.5, fenceZ), Enum.Material.Wood, fenceColor)
        addBuildingPart(field, "CropFenceRail", Vector3.new(66, 1, 1), CFrame.new(fieldX, surfaceY + 4.3, fenceZ), Enum.Material.Wood, fenceColor)
        for post = -3, 3 do
            addBuildingPart(field, "CropFencePost", Vector3.new(1.2, 5.2, 1.2), CFrame.new(fieldX + post * 11, surfaceY + 2.6, fenceZ), Enum.Material.Wood, darkWood)
        end
    end

    local windmill = Instance.new("Model")
    windmill.Name = "FarmsteadWindmill"
    windmill.Parent = farm
    local windmillX, windmillZ = selectedX - 45, selectedZ + 25
    local millWood = Color3.fromRGB(93, 61, 40)
    for _, xSide in ipairs({-1, 1}) do
        for _, zSide in ipairs({-1, 1}) do
            addBuildingPart(windmill, "WindmillSupportPost", Vector3.new(1.6, 19, 1.6),
                CFrame.new(windmillX + xSide * 3.6, surfaceY + 9.5, windmillZ + zSide * 3.6),
                Enum.Material.Wood, millWood)
        end
    end
    addBuildingPart(windmill, "WindmillCrossBeam", Vector3.new(8, 1.2, 1.2),
        CFrame.new(windmillX, surfaceY + 7, windmillZ), Enum.Material.Wood, darkWood)
    addBuildingPart(windmill, "WindmillCrossBeam", Vector3.new(1.2, 1.2, 8),
        CFrame.new(windmillX, surfaceY + 14, windmillZ), Enum.Material.Wood, darkWood)
    local nacelle = addBuildingPart(windmill, "WindmillNacelle", Vector3.new(9, 6, 9),
        CFrame.new(windmillX, surfaceY + 18, windmillZ), Enum.Material.WoodPlanks, wood)
    addBuildingPart(windmill, "WindmillRoof", Vector3.new(12, 2, 12),
        CFrame.new(windmillX, surfaceY + 22, windmillZ), Enum.Material.Slate, Color3.fromRGB(62, 55, 48))

    local hub = Instance.new("Part")
    hub.Name = "WindmillRotorHub"
    hub.Shape = Enum.PartType.Ball
    hub.Size = Vector3.new(3, 3, 3)
    hub.CFrame = CFrame.new(windmillX, surfaceY + 18, windmillZ - 4.5)
    hub.Material = Enum.Material.Metal
    hub.Color = Color3.fromRGB(92, 88, 78)
    hub.Anchored = false
    hub.Massless = true
    hub.CanCollide = false
    hub.CanTouch = false
    hub.CanQuery = false
    hub.Parent = windmill

    local anchorAttachment = Instance.new("Attachment")
    anchorAttachment.Name = "WindmillMotorAnchor"
    anchorAttachment.Position = Vector3.new(0, 0, -4.5)
    anchorAttachment.Axis = Vector3.new(0, 0, 1)
    anchorAttachment.SecondaryAxis = Vector3.new(0, 1, 0)
    anchorAttachment.Parent = nacelle

    local hubAttachment = Instance.new("Attachment")
    hubAttachment.Name = "WindmillRotorAttachment"
    hubAttachment.Axis = Vector3.new(0, 0, 1)
    hubAttachment.SecondaryAxis = Vector3.new(0, 1, 0)
    hubAttachment.Parent = hub

    local rotor = Instance.new("HingeConstraint")
    rotor.Name = "WindmillMotor"
    rotor.Attachment0 = anchorAttachment
    rotor.Attachment1 = hubAttachment
    rotor.ActuatorType = Enum.ActuatorType.Motor
    rotor.AngularVelocity = 0.35
    rotor.MotorMaxTorque = 25000
    rotor.Parent = hub

    for bladeIndex = 0, 3 do
        local angle = math.rad(bladeIndex * 90)
        local blade = Instance.new("Part")
        blade.Name = "WindmillBlade"
        blade.Size = Vector3.new(1.4, 14, 0.8)
        blade.CFrame = hub.CFrame * CFrame.new(0, 7.2, 0) * CFrame.Angles(0, 0, angle)
        blade.Material = Enum.Material.WoodPlanks
        blade.Color = Color3.fromRGB(118, 85, 55)
        blade.Anchored = false
        blade.Massless = true
        blade.CanCollide = false
        blade.CanTouch = false
        blade.CanQuery = false
        blade.Parent = windmill
        local weld = Instance.new("WeldConstraint")
        weld.Name = "WindmillBladeWeld"
        weld.Part0 = hub
        weld.Part1 = blade
        weld.Parent = blade
    end
    if hub:CanSetNetworkOwnership() then
        hub:SetNetworkOwner(nil)
    end

    Workspace:SetAttribute("SwordmastersWindmillCount", 1)
    Workspace:SetAttribute("SwordmastersFarmsteadCount", 1)
    Workspace:SetAttribute("SwordmastersFarmCropCount", cropCount)
end

local function generateHamlet()
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local buildings = world and world:FindFirstChild("Buildings")
    if not buildings then return end

    local size = MapConfig.WorldSize
    local chunkSize = MapConfig.Build.TerrainChunkSize
    local target = Vector2.new(-1100, 550)
    local selectedX, selectedZ
    local bestDistance = math.huge
    for cellX = 0, math.ceil(size.X / chunkSize) - 1 do
        for cellZ = 0, math.ceil(size.Y / chunkSize) - 1 do
            local regionName = chooseRegion(cellX, cellZ)
            local x = -size.X / 2 + cellX * chunkSize + chunkSize / 2
            local z = -size.Y / 2 + cellZ * chunkSize + chunkSize / 2
            local point = Vector2.new(x, z)
            local riverZ = -1050 + math.sin(x / 650) * 160
            local clearOfVillage = not villageCenter or (point - Vector2.new(villageCenter.X, villageCenter.Z)).Magnitude > 900
            local clearOfFortress = not fortressCenter or (point - Vector2.new(fortressCenter.X, fortressCenter.Z)).Magnitude > 500
            local clearOfFarm = not farmsteadCenter or (point - Vector2.new(farmsteadCenter.X, farmsteadCenter.Z)).Magnitude > 450
            local clearOfRiver = math.abs(z - riverZ) > 180
            local clearOfRoad = math.abs(z) > 100
            local clearOfLakes = (point - Vector2.new(-900, -650)).Magnitude > 180
                and (point - Vector2.new(1050, 850)).Magnitude > 180
                and (point - Vector2.new(-1250, 1150)).Magnitude > 180
            if regionName == "VillageHeartland" and clearOfVillage and clearOfFortress and clearOfFarm
                and clearOfRiver and clearOfRoad and clearOfLakes then
                local distance = (point - target).Magnitude
                if distance < bestDistance then
                    selectedX, selectedZ = x, z
                    bestDistance = distance
                end
            end
        end
    end
    if not selectedX then selectedX, selectedZ = -1100, 550 end

    local cellX = math.floor((selectedX + size.X / 2) / chunkSize)
    local cellZ = math.floor((selectedZ + size.Y / 2) / chunkSize)
    local surfaceY = terrainHeight(selectedX, selectedZ, chooseRegion(cellX, cellZ))
    hamletCenter = Vector3.new(selectedX, surfaceY, selectedZ)
    Workspace.Terrain:FillBlock(CFrame.new(selectedX, surfaceY - 3, selectedZ), Vector3.new(150, 6, 140), Enum.Material.Grass)

    local hamlet = Instance.new("Model")
    hamlet.Name = "NorthfieldHamlet"
    hamlet.Parent = buildings
    hamlet:SetAttribute("LandmarkType", "Hamlet")
    local offsets = {
        Vector2.new(-42, 0),
        Vector2.new(42, 0),
        Vector2.new(0, 42),
    }
    for index, offset in ipairs(offsets) do
        createCottage(hamlet, selectedX + offset.X, surfaceY, selectedZ + offset.Y, index)
    end
    createMarketStall(hamlet, "HamletMarketStall", selectedX, surfaceY, selectedZ - 42, Color3.fromRGB(118, 91, 65))
    Workspace:SetAttribute("SwordmastersHamletCount", 1)
    Workspace:SetAttribute("SwordmastersHamletBuildingCount", #offsets)
end

local function generateCastle()
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local buildings = world and world:FindFirstChild("Buildings")
    if not buildings then return end
    local size = MapConfig.WorldSize
    local chunkSize = MapConfig.Build.TerrainChunkSize
    local target = Vector2.new(1200, -350)
    local selectedX, selectedZ
    local bestDistance = math.huge
    for cellX = 0, math.ceil(size.X / chunkSize) - 1 do
        for cellZ = 0, math.ceil(size.Y / chunkSize) - 1 do
            local regionName = chooseRegion(cellX, cellZ)
            local x = -size.X / 2 + cellX * chunkSize + chunkSize / 2
            local z = -size.Y / 2 + cellZ * chunkSize + chunkSize / 2
            local point = Vector2.new(x, z)
            local riverZ = -1050 + math.sin(x / 650) * 160
            local clearOfVillage = not villageCenter or (point - Vector2.new(villageCenter.X, villageCenter.Z)).Magnitude > 1100
            local clearOfFortress = not fortressCenter or (point - Vector2.new(fortressCenter.X, fortressCenter.Z)).Magnitude > 650
            local clearOfFarm = not farmsteadCenter or (point - Vector2.new(farmsteadCenter.X, farmsteadCenter.Z)).Magnitude > 600
            local clearOfHamlet = not hamletCenter or (point - Vector2.new(hamletCenter.X, hamletCenter.Z)).Magnitude > 600
            local clearOfRiver = math.abs(z - riverZ) > 220
            local clearOfRoad = math.abs(z) > 130
            local clearOfLakes = (point - Vector2.new(-900, -650)).Magnitude > 250
                and (point - Vector2.new(1050, 850)).Magnitude > 250
                and (point - Vector2.new(-1250, 1150)).Magnitude > 250
            if regionName == "HighlandMarches" and clearOfVillage and clearOfFortress and clearOfFarm and clearOfHamlet
                and clearOfRiver and clearOfRoad and clearOfLakes then
                local distance = (point - target).Magnitude
                if distance < bestDistance then
                    selectedX, selectedZ = x, z
                    bestDistance = distance
                end
            end
        end
    end
    if not selectedX then selectedX, selectedZ = -1500, -300 end

    local cellX = math.floor((selectedX + size.X / 2) / chunkSize)
    local cellZ = math.floor((selectedZ + size.Y / 2) / chunkSize)
    local surfaceY = terrainHeight(selectedX, selectedZ, chooseRegion(cellX, cellZ))
    castleCenter = Vector3.new(selectedX, surfaceY, selectedZ)
    Workspace.Terrain:FillBlock(CFrame.new(selectedX, surfaceY - 3, selectedZ), Vector3.new(190, 6, 160), Enum.Material.Grass)

    local castle = Instance.new("Model")
    castle.Name = "StonehillCastle"
    castle.Parent = buildings
    castle:SetAttribute("LandmarkType", "Castle")
    addBuildingPart(castle, "CastleCourtyard", Vector3.new(150, 1.5, 112), CFrame.new(selectedX, surfaceY + 0.75, selectedZ), Enum.Material.Cobblestone, Color3.fromRGB(102, 99, 91))
    local wall = Color3.fromRGB(113, 109, 98)
    local darkStone = Color3.fromRGB(78, 76, 72)
    addBuildingPart(castle, "CastleWestWall", Vector3.new(6, 22, 112), CFrame.new(selectedX - 72, surfaceY + 12, selectedZ), Enum.Material.Cobblestone, wall)
    addBuildingPart(castle, "CastleEastWall", Vector3.new(6, 22, 112), CFrame.new(selectedX + 72, surfaceY + 12, selectedZ), Enum.Material.Cobblestone, wall)
    addBuildingPart(castle, "CastleRearWall", Vector3.new(150, 22, 6), CFrame.new(selectedX, surfaceY + 12, selectedZ + 53), Enum.Material.Cobblestone, wall)
    addBuildingPart(castle, "CastleFrontLeftWall", Vector3.new(63, 22, 6), CFrame.new(selectedX - 43.5, surfaceY + 12, selectedZ - 53), Enum.Material.Cobblestone, wall)
    addBuildingPart(castle, "CastleFrontRightWall", Vector3.new(63, 22, 6), CFrame.new(selectedX + 43.5, surfaceY + 12, selectedZ - 53), Enum.Material.Cobblestone, wall)
    addBuildingPart(castle, "CastleGateHeader", Vector3.new(24, 8, 6), CFrame.new(selectedX, surfaceY + 19, selectedZ - 53), Enum.Material.Cobblestone, darkStone)
    addBuildingPart(castle, "Door", Vector3.new(22, 14, 0.8), CFrame.new(selectedX, surfaceY + 8, selectedZ - 53), Enum.Material.Wood, Color3.fromRGB(61, 42, 31))
    addBuildingPart(castle, "DoorHandle", Vector3.new(0.4, 0.8, 0.25), CFrame.new(selectedX + 8, surfaceY + 8, selectedZ - 53.5), Enum.Material.Metal, Color3.fromRGB(180, 155, 106), false)

    for _, xSide in ipairs({-1, 1}) do
        for _, zSide in ipairs({-1, 1}) do
            local tower = Instance.new("Model")
            tower.Name = "CastleCornerTower"
            tower.Parent = castle
            local towerX = selectedX + xSide * 72
            local towerZ = selectedZ + zSide * 53
            local shaft = Instance.new("Part")
            shaft.Name = "CastleTowerShaft"
            shaft.Shape = Enum.PartType.Cylinder
            shaft.Size = Vector3.new(38, 18, 18)
            shaft.CFrame = CFrame.new(towerX, surfaceY + 20, towerZ) * CFrame.Angles(0, 0, math.rad(90))
            shaft.Material = Enum.Material.Cobblestone
            shaft.Color = darkStone
            shaft.Anchored = true
            shaft.Parent = tower
            addBuildingPart(tower, "CastleTowerRoof", Vector3.new(21, 2, 21), CFrame.new(towerX, surfaceY + 40, towerZ), Enum.Material.Slate, Color3.fromRGB(55, 51, 47))
            for _, crenel in ipairs({Vector2.new(-7, 0), Vector2.new(7, 0), Vector2.new(0, -7), Vector2.new(0, 7)}) do
                addBuildingPart(tower, "CastleTowerCrenellation", Vector3.new(4, 3, 4), CFrame.new(towerX + crenel.X, surfaceY + 42.5, towerZ + crenel.Y), Enum.Material.Cobblestone, wall)
            end
        end
    end

    local keepZ = selectedZ + 10
    addBuildingPart(castle, "CastleKeepFoundation", Vector3.new(48, 3, 48), CFrame.new(selectedX, surfaceY + 1.5, keepZ), Enum.Material.Cobblestone, darkStone)
    addBuildingPart(castle, "CastleKeepInteriorFloor", Vector3.new(42, 0.4, 42), CFrame.new(selectedX, surfaceY + 3.2, keepZ), Enum.Material.Cobblestone, Color3.fromRGB(102, 99, 91))
    addBuildingPart(castle, "CastleKeepWestWall", Vector3.new(2, 26, 46), CFrame.new(selectedX - 22, surfaceY + 16, keepZ), Enum.Material.Slate, wall)
    addBuildingPart(castle, "CastleKeepEastWall", Vector3.new(2, 26, 46), CFrame.new(selectedX + 22, surfaceY + 16, keepZ), Enum.Material.Slate, wall)
    addBuildingPart(castle, "CastleKeepRearWall", Vector3.new(46, 26, 2), CFrame.new(selectedX, surfaceY + 16, keepZ + 22), Enum.Material.Slate, wall)
    addBuildingPart(castle, "CastleKeepFrontLeftWall", Vector3.new(17, 26, 2), CFrame.new(selectedX - 14.5, surfaceY + 16, keepZ - 22), Enum.Material.Slate, wall)
    addBuildingPart(castle, "CastleKeepFrontRightWall", Vector3.new(17, 26, 2), CFrame.new(selectedX + 14.5, surfaceY + 16, keepZ - 22), Enum.Material.Slate, wall)
    addBuildingPart(castle, "CastleKeepFrontLintel", Vector3.new(12, 12, 2), CFrame.new(selectedX, surfaceY + 23, keepZ - 22), Enum.Material.Slate, darkStone)
    addBuildingPart(castle, "CastleKeepRoof", Vector3.new(54, 3, 54), CFrame.new(selectedX, surfaceY + 30.5, keepZ), Enum.Material.Slate, darkStone)
    addInteriorSeat(castle, "CastleKeepThroneSeat", Vector3.new(4, 0.5, 4), CFrame.new(selectedX, surfaceY + 3.8, keepZ + 12), Color3.fromRGB(93, 58, 39))
    addBuildingPart(castle, "CastleKeepThroneBack", Vector3.new(4, 5, 0.7), CFrame.new(selectedX, surfaceY + 6.3, keepZ + 14), Enum.Material.Wood, Color3.fromRGB(75, 47, 31))
    addBuildingPart(castle, "CastleKeepCouncilTable", Vector3.new(10, 0.6, 4), CFrame.new(selectedX, surfaceY + 5, keepZ - 8), Enum.Material.WoodPlanks, Color3.fromRGB(117, 84, 55))
    Workspace:SetAttribute("SwordmastersCastleCount", 1)
end

local function generateSettlementRoads()
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local environment = world and world:FindFirstChild("Environment")
    if not environment then return end

    local roads = Instance.new("Model")
    roads.Name = "RoadConnections"
    roads.Parent = environment
    -- Match the exact grid-aligned centerline used by generateMainRoad().
    local roadCellZ = math.floor((0 + MapConfig.WorldSize.Y / 2) / MapConfig.Build.TerrainChunkSize)
    local roadZ = -MapConfig.WorldSize.Y / 2 + roadCellZ * MapConfig.Build.TerrainChunkSize + MapConfig.Build.TerrainChunkSize / 2
    local connections = {
        {Name = "RoadToVillage", Center = villageCenter},
        {Name = "RoadToFarmstead", Center = farmsteadCenter},
        {Name = "RoadToHamlet", Center = hamletCenter},
        {Name = "RoadToCastle", Center = castleCenter},
    }
    local connectionCount = 0
    for _, connection in ipairs(connections) do
        local center = connection.Center
        if center then
            local branch = Instance.new("Model")
            branch.Name = connection.Name
            branch.Parent = roads
            local startX, startZ = center.X + 130, center.Z
            local endX, endZ = center.X, roadZ
            local horizontalLength = math.abs(endZ - startZ)
            local segments = math.max(1, math.ceil(horizontalLength / 48))
            for segmentIndex = 1, segments do
                local t0 = (segmentIndex - 1) / segments
                local t1 = segmentIndex / segments
                local ax = startX + (endX - startX) * t0
                local az = startZ + (endZ - startZ) * t0
                local bx = startX + (endX - startX) * t1
                local bz = startZ + (endZ - startZ) * t1
                local cellAX = math.floor((ax + MapConfig.WorldSize.X / 2) / MapConfig.Build.TerrainChunkSize)
                local cellAZ = math.floor((az + MapConfig.WorldSize.Y / 2) / MapConfig.Build.TerrainChunkSize)
                local cellBX = math.floor((bx + MapConfig.WorldSize.X / 2) / MapConfig.Build.TerrainChunkSize)
                local cellBZ = math.floor((bz + MapConfig.WorldSize.Y / 2) / MapConfig.Build.TerrainChunkSize)
                local pointA = Vector3.new(ax, terrainHeight(ax, az, chooseRegion(cellAX, cellAZ)), az)
                local pointB = Vector3.new(bx, terrainHeight(bx, bz, chooseRegion(cellBX, cellBZ)), bz)
                local midpoint = (pointA + pointB) / 2
                local roadLength = (pointB - pointA).Magnitude
                if roadLength > 1 then
                    addBuildingPart(branch, "RoadSegment", Vector3.new(12, 0.6, roadLength + 0.5),
                        CFrame.lookAt(midpoint + Vector3.new(0, 0.3, 0), pointB + Vector3.new(0, 0.3, 0)),
                        Enum.Material.Cobblestone, Color3.fromRGB(105, 99, 87))
                end
            end
            connectionCount += 1
        end
    end
    Workspace:SetAttribute("SwordmastersRoadConnectionCount", connectionCount)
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
    local generationStartedAt = os.clock()
    Workspace:SetAttribute("SwordmastersWorldGenerated", false)
    removeTemplateBaseplate()
    generateTerrain()
    generateWaterFeatures()
    generateRiver()
    generateRiverBridge()
    generateMainRoad()
    generateVillage()
    generateRuinedFortress()
    generateFarmstead()
    generateHamlet()
    generateCastle()
    generateSettlementRoads()
    generateVegetation()

    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local spawn = world and world:FindFirstChild("SwordmastersSpawn")
    if spawn and spawn:IsA("SpawnLocation") then
        local size = MapConfig.WorldSize
        local chunkSize = MapConfig.Build.TerrainChunkSize
        local startX = -size.X / 2
        local startZ = -size.Y / 2
        local spawnTargetX = 0
        local spawnTargetZ = chunkSize
        local cellX = math.floor((spawnTargetX - startX) / chunkSize)
        local cellZ = math.floor((spawnTargetZ - startZ) / chunkSize)
        local spawnX = startX + cellX * chunkSize + chunkSize / 2
        local spawnZ = startZ + cellZ * chunkSize + chunkSize / 2
        local spawnY = terrainHeight(spawnX, spawnZ, chooseRegion(cellX, cellZ))
        local environment = world:FindFirstChild("Environment")
        if environment then
            local oldPad = environment:FindFirstChild("SwordmastersSpawnPlatform")
            if oldPad then
                oldPad:Destroy()
            end
            local platform = Instance.new("Part")
            platform.Name = "SwordmastersSpawnPlatform"
            platform.Size = Vector3.new(64, 2, 64)
            platform.CFrame = CFrame.new(spawnX, spawnY + 1, spawnZ)
            platform.Material = Enum.Material.Cobblestone
            platform.Color = Color3.fromRGB(105, 101, 91)
            platform.Anchored = true
            platform.CanCollide = true
            platform.CanTouch = true
            platform.Parent = environment
        end
        spawn.Size = Vector3.new(12, 1, 12)
        spawn.Anchored = true
        spawn.CanCollide = true
        spawn.Neutral = true
        spawn.Duration = 0
        spawn.Enabled = true
        spawn.CFrame = CFrame.new(spawnX, spawnY + MapConfig.Build.SpawnHeight, spawnZ)
    end

    local generatedParts = 0
    if world then
        for _, descendant in ipairs(world:GetDescendants()) do
            if descendant:IsA("BasePart") then
                generatedParts += 1
            end
        end
    end
    local generationSeconds = math.floor((os.clock() - generationStartedAt) * 100) / 100
    Workspace:SetAttribute("SwordmastersWorldGenerationSeconds", generationSeconds)
    Workspace:SetAttribute("SwordmastersWorldBasePartCount", generatedParts)
    if generationSeconds > 120 then
        warn(string.format("[SWORDMASTERS] World generation took %.2f seconds.", generationSeconds))
    end
    if generatedParts > 12000 then
        warn(string.format("[SWORDMASTERS] Generated world has %d BaseParts; review streaming and part budgets.", generatedParts))
    end
    print(string.format("[SWORDMASTERS] World generated in %.2f seconds with %d BaseParts.", generationSeconds, generatedParts))

    Workspace:SetAttribute("SwordmastersWorldSeed", MapConfig.Seed)
    Workspace:SetAttribute("SwordmastersWorldGenerated", true)
    generated = true
end

return WorldGenerationService
