local MapBuilder = {}
local ROOT_NAME = "OMW_ActiveMap"

local PALETTES = {
    Urban = {Ground = Color3.fromRGB(91, 96, 91), Road = Color3.fromRGB(42, 45, 47), Wall = Color3.fromRGB(126, 127, 119), Roof = Color3.fromRGB(62, 66, 68), Accent = Color3.fromRGB(164, 145, 112), WallMaterial = Enum.Material.Brick, RoofMaterial = Enum.Material.Metal, DetailMaterial = Enum.Material.Metal},
    Desert = {Ground = Color3.fromRGB(190, 151, 91), Road = Color3.fromRGB(120, 94, 62), Wall = Color3.fromRGB(194, 169, 126), Roof = Color3.fromRGB(111, 91, 68), Accent = Color3.fromRGB(91, 105, 75), WallMaterial = Enum.Material.Concrete, RoofMaterial = Enum.Material.Metal, DetailMaterial = Enum.Material.Slate},
    Forest = {Ground = Color3.fromRGB(67, 91, 62), Road = Color3.fromRGB(75, 78, 65), Wall = Color3.fromRGB(105, 111, 92), Roof = Color3.fromRGB(55, 65, 54), Accent = Color3.fromRGB(78, 104, 67), WallMaterial = Enum.Material.WoodPlanks, RoofMaterial = Enum.Material.Metal, DetailMaterial = Enum.Material.Wood},
    Mountain = {Ground = Color3.fromRGB(119, 126, 128), Road = Color3.fromRGB(72, 77, 81), Wall = Color3.fromRGB(139, 143, 143), Roof = Color3.fromRGB(70, 77, 82), Accent = Color3.fromRGB(208, 216, 220), WallMaterial = Enum.Material.Slate, RoofMaterial = Enum.Material.Metal, DetailMaterial = Enum.Material.Metal},
    Coastal = {Ground = Color3.fromRGB(194, 181, 145), Road = Color3.fromRGB(83, 85, 82), Wall = Color3.fromRGB(205, 196, 173), Roof = Color3.fromRGB(68, 81, 87), Accent = Color3.fromRGB(55, 111, 139), WallMaterial = Enum.Material.Brick, RoofMaterial = Enum.Material.Metal, DetailMaterial = Enum.Material.Metal},
    Industrial = {Ground = Color3.fromRGB(83, 87, 85), Road = Color3.fromRGB(42, 46, 47), Wall = Color3.fromRGB(102, 109, 110), Roof = Color3.fromRGB(55, 60, 62), Accent = Color3.fromRGB(181, 129, 64), WallMaterial = Enum.Material.Metal, RoofMaterial = Enum.Material.Metal, DetailMaterial = Enum.Material.Metal},
}

local function makePart(parent, name, size, cf, color, material, options)
    options = options or {}
    local p = Instance.new("Part")
    p.Name, p.Size, p.CFrame = name, size, cf
    p.Color, p.Material = color, material or Enum.Material.Concrete
    p.Anchored = true
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    p.CanCollide = options.CanCollide ~= false
    p.CanQuery = options.CanQuery ~= false
    p.Transparency = options.Transparency or 0
    p.CastShadow = options.CastShadow ~= false
    if options.Shape then p.Shape = options.Shape end
    p.Parent = parent
    return p
end

local function building(parent, palette, x, z, width, depth, height, index, rng)
    local model = Instance.new("Model")
    model.Name = string.format("Building_%02d", index)
    model:SetAttribute("OMW_Destructible", true)
    model:SetAttribute("OMW_Structure", true)
    model:SetAttribute("OMW_SupportCount", 7)
    model:SetAttribute("OMW_InteriorReady", true)
    model.Parent = parent
    local y = height / 2
    local wall = palette.Wall
    local wallMaterial = palette.WallMaterial or Enum.Material.Concrete
    local roofMaterial = palette.RoofMaterial or Enum.Material.Metal
    local detailMaterial = palette.DetailMaterial or Enum.Material.Metal
    local thickness = 2
    local doorWidth, doorHeight = 7, 10

    makePart(model, "InteriorFloor", Vector3.new(width, 1, depth), CFrame.new(x, 0.5, z), palette.Roof, Enum.Material.Concrete)
    local northWall = makePart(model, "NorthWall", Vector3.new(width, height, thickness), CFrame.new(x, y, z - depth / 2), wall, wallMaterial)
    northWall:SetAttribute("OMW_Destructible", true)
    northWall:SetAttribute("OMW_StructuralRole", "Support")
    local southWall = makePart(model, "SouthWall", Vector3.new(width, height, thickness), CFrame.new(x, y, z + depth / 2), wall, wallMaterial)
    southWall:SetAttribute("OMW_Destructible", true)
    southWall:SetAttribute("OMW_StructuralRole", "Support")
    local westWall = makePart(model, "WestWall", Vector3.new(thickness, height, depth), CFrame.new(x - width / 2, y, z), wall, wallMaterial)
    westWall:SetAttribute("OMW_Destructible", true)
    westWall:SetAttribute("OMW_StructuralRole", "Support")
    local eastWall = makePart(model, "EastWall", Vector3.new(thickness, height, depth), CFrame.new(x + width / 2, y, z), wall, wallMaterial)
    eastWall:SetAttribute("OMW_Destructible", true)
    eastWall:SetAttribute("OMW_StructuralRole", "Support")

    local sideWidth = (width - doorWidth) / 2
    local leftPier = makePart(model, "FrontLeftPier", Vector3.new(sideWidth, height, thickness), CFrame.new(x - (doorWidth + sideWidth) / 2, y, z - depth / 2), wall, wallMaterial)
    leftPier:SetAttribute("OMW_Destructible", true)
    leftPier:SetAttribute("OMW_StructuralRole", "Support")
    local rightPier = makePart(model, "FrontRightPier", Vector3.new(sideWidth, height, thickness), CFrame.new(x + (doorWidth + sideWidth) / 2, y, z - depth / 2), wall, wallMaterial)
    rightPier:SetAttribute("OMW_Destructible", true)
    rightPier:SetAttribute("OMW_StructuralRole", "Support")
    local doorHeader = makePart(model, "DoorHeader", Vector3.new(doorWidth, height - doorHeight, thickness), CFrame.new(x, doorHeight + (height - doorHeight) / 2, z - depth / 2), wall, wallMaterial)
    doorHeader:SetAttribute("OMW_Destructible", true)
    doorHeader:SetAttribute("OMW_StructuralRole", "Support")
    local roof = makePart(model, "Roof", Vector3.new(width + 2, 2, depth + 2), CFrame.new(x, height + 1, z), palette.Roof, roofMaterial)
    roof:SetAttribute("OMW_StructuralRole", "Roof")

    local floorCount = math.max(1, math.floor(height / 16))
    for floor = 1, floorCount do
        local wy = 1 + floor * (height / (floorCount + 1))
        for side = -1, 1, 2 do
            local window = makePart(model, "WindowGlass", Vector3.new(5, 4, 0.35), CFrame.new(x + side * width * 0.28, wy, z - depth / 2 - 0.2), Color3.fromRGB(74, 105, 119), Enum.Material.Glass, {CanCollide = false, Transparency = 0.32})
            window:SetAttribute("OMW_Destructible", true)
        end
    end
    local divider = makePart(model, "InteriorDivider", Vector3.new(1.5, 10, depth * 0.48), CFrame.new(x - width * 0.12, 6, z), palette.Roof, Enum.Material.Concrete)
    divider:SetAttribute("OMW_Destructible", true)
    local door = makePart(model, "Door", Vector3.new(doorWidth - 0.5, doorHeight, 0.8), CFrame.new(x, doorHeight / 2, z - depth / 2 - 0.5), Color3.fromRGB(53, 57, 55), Enum.Material.Metal)
    door:SetAttribute("OMW_Destructible", true)
    door:SetAttribute("OMW_Door", true)

    local trimColor = palette.Accent:Lerp(Color3.fromRGB(28, 34, 32), 0.38)
    for sideX = -1, 1, 2 do
        for sideZ = -1, 1, 2 do
            makePart(model, "FacadeCornerTrim", Vector3.new(1.1, height, 1.1),
                CFrame.new(x + sideX * (width / 2 - 0.8), y, z + sideZ * (depth / 2 - 0.8)),
                trimColor, Enum.Material.Metal, {CanCollide = false, CanQuery = false})
        end
    end
    makePart(model, "FrontRoofEdge", Vector3.new(width + 1, 1.2, 0.8),
        CFrame.new(x, height - 0.2, z - depth / 2 - 0.35), palette.Roof, Enum.Material.Metal, {CanCollide = false, CanQuery = false})
    makePart(model, "RearRoofEdge", Vector3.new(width + 1, 1.2, 0.8),
        CFrame.new(x, height - 0.2, z + depth / 2 + 0.35), palette.Roof, Enum.Material.Metal, {CanCollide = false, CanQuery = false})
    makePart(model, "FrontFacadeBand", Vector3.new(width + 0.8, 0.7, 0.55),
        CFrame.new(x, height * 0.72, z - depth / 2 - 1.05), trimColor, detailMaterial, {CanCollide = false, CanQuery = false})
    makePart(model, "FoundationSkirt", Vector3.new(width + 1.2, 1.1, depth + 1.2),
        CFrame.new(x, 0.55, z), trimColor, Enum.Material.Slate, {CanCollide = false, CanQuery = false})
    for side = -1, 1, 2 do
        makePart(model, "FacadeSupport", Vector3.new(1.25, height - 1, 0.7),
            CFrame.new(x + side * (width * 0.38), height / 2, z - depth / 2 - 1.08),
            trimColor, detailMaterial, {CanCollide = false, CanQuery = false})
    end
    local sign = makePart(model, "BuildingSectorSign", Vector3.new(10, 2.8, 0.35),
        CFrame.new(x, height - 3.2, z - depth / 2 - 1.05), trimColor, Enum.Material.Metal, {CanCollide = false, CanQuery = false})
    local signGui = Instance.new("SurfaceGui")
    signGui.Name = "SectorSignSurface"
    signGui.Face = Enum.NormalId.Front
    signGui.LightInfluence = 0
    signGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    signGui.PixelsPerStud = 36
    signGui.Parent = sign
    local signText = Instance.new("TextLabel")
    signText.Size = UDim2.fromScale(1, 1)
    signText.BackgroundTransparency = 1
    signText.Text = string.format("SECTOR %02d", index)
    signText.TextColor3 = Color3.fromRGB(226, 231, 216)
    signText.TextStrokeTransparency = 0.7
    signText.Font = Enum.Font.GothamBold
    signText.TextScaled = true
    signText.Parent = signGui
    local hvac = makePart(model, "RooftopHVAC", Vector3.new(8, 3.5, 6),
        CFrame.new(x + width * 0.28, height + 3.7, z + depth * 0.2), Color3.fromRGB(74, 81, 81), Enum.Material.Metal)
    hvac:SetAttribute("OMW_Destructible", true)
    for ventIndex = 1, 3 do
        makePart(model, "HVACVent", Vector3.new(0.22, 2.2, 4.6),
            hvac.CFrame * CFrame.new(-2.3 + (ventIndex - 1) * 2.3, 0, 0), Color3.fromRGB(37, 43, 44), Enum.Material.Metal, {CanCollide = false, CanQuery = false})
    end
    for lightSide = -1, 1, 2 do
        local lamp = makePart(model, "ExteriorSecurityLight", Vector3.new(1.2, 0.45, 0.45),
            CFrame.new(x + lightSide * (width * 0.36), height * 0.62, z - depth / 2 - 0.6), Color3.fromRGB(190, 181, 128), Enum.Material.Neon, {CanCollide = false, CanQuery = false})
        lamp:SetAttribute("OMW_LightFixture", true)
        local glow = Instance.new("PointLight")
        glow.Name = "SecurityLampGlow"
        glow.Color = Color3.fromRGB(238, 214, 154)
        glow.Range = 13
        glow.Brightness = 0.55
        glow.Shadows = false
        glow.Parent = lamp
    end
    return model
end

local function tree(parent, palette, x, z, scale)
    local model = Instance.new("Model")
    model.Name = "PineTree"
    model.Parent = parent
    local trunk = makePart(model, "Trunk", Vector3.new(2.6 * scale, 13 * scale, 2.6 * scale), CFrame.new(x, 6.5 * scale, z), Color3.fromRGB(83, 62, 43), Enum.Material.Wood)
    trunk:SetAttribute("OMW_Destructible", true)
    for tier = 1, 3 do
        local crown = makePart(model, "Canopy", Vector3.new((14 - tier * 2) * scale, 9 * scale, (14 - tier * 2) * scale), CFrame.new(x, (12 + tier * 5) * scale, z), palette.Accent, Enum.Material.Grass, {CanCollide = false})
        crown.Shape = Enum.PartType.Ball
    end
end

local function buildBase(parent, palette, teamName, origin, color)
    local base = Instance.new("Model")
    base.Name = teamName .. "MilitaryBase"
    base:SetAttribute("OMW_Base", true)
    base.Parent = parent
    local x, z = origin.X, origin.Z
    local apron = makePart(base, "BaseApron", Vector3.new(116, 1, 92), CFrame.new(x, 0.55, z), palette.Road, Enum.Material.Asphalt)
    apron:SetAttribute("OMW_VehicleSpawnSurface", true)
    local spawnPads = Instance.new("Folder")
    spawnPads.Name = "VehicleSpawnPads"
    spawnPads.Parent = base
    local vehicleSpawns = {
        {Type = "Jeep", Offset = Vector3.new(-38, 3, 0)},
        {Type = "Jeep", Offset = Vector3.new(0, 3, 0)},
        {Type = "Truck", Offset = Vector3.new(40, 3, 0)},
        {Type = "APC", Offset = Vector3.new(-40, 3, 36)},
        {Type = "Tank", Offset = Vector3.new(40, 3, 36)},
        {Type = "Helicopter", Offset = Vector3.new(0, 8, 30)},
    }
    for index, spawn in vehicleSpawns do
        local pad = makePart(spawnPads, "VehicleSpawn_" .. spawn.Type .. "_" .. index, Vector3.new(14, 0.2, 18), apron.CFrame * CFrame.new(spawn.Offset), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, {CanCollide = false, CanQuery = false, Transparency = 1, CastShadow = false})
        pad:SetAttribute("VehicleType", spawn.Type)
        pad:SetAttribute("SpawnTeam", teamName)
    end
    local hq = Instance.new("Model")
    hq.Name = "CommandBuilding"
    hq.Parent = base
    building(hq, palette, x - 28, z - 15, 42, 34, 22, 1, Random.new(7))
    local hangar = makePart(base, "Hangar", Vector3.new(48, 20, 34), CFrame.new(x + 30, 11, z - 15), palette.Wall, Enum.Material.Metal)
    hangar:SetAttribute("OMW_VehicleFacility", "AirService")
    local garageDoor = makePart(base, "GarageDoor", Vector3.new(30, 14, 1), CFrame.new(x + 30, 8, z - 32.6), color, Enum.Material.Metal)
    garageDoor:SetAttribute("OMW_VehicleFacility", "GroundVehicleMaintenance")
    local pad = makePart(base, "Helipad", Vector3.new(48, 0.6, 48), CFrame.new(x, 1.35, z + 28), Color3.fromRGB(54, 60, 59), Enum.Material.Asphalt)
    pad:SetAttribute("OMW_Helipad", true)
    makePart(base, "TeamFlag", Vector3.new(1, 22, 1), CFrame.new(x - 48, 11, z + 24), color, Enum.Material.Metal)
    local flag = makePart(base, "Flag", Vector3.new(12, 7, 0.4), CFrame.new(x - 42, 18, z + 24), color, Enum.Material.Fabric, {CanCollide = false})
    flag:SetAttribute("Team", teamName)
    for barricadeIndex = 1, 3 do
        local bag = makePart(base, "SandbagCover", Vector3.new(15, 2.4, 3),
            CFrame.new(x - 38 + (barricadeIndex - 1) * 38, 2.2, z - 42), Color3.fromRGB(128, 119, 91), Enum.Material.Fabric)
        bag:SetAttribute("OMW_Destructible", true)
    end
    for crateIndex = 1, 4 do
        local crate = makePart(base, "SupplyCrate", Vector3.new(4, 4, 4),
            CFrame.new(x - 52, 3, z + 10 + (crateIndex - 1) * 5), Color3.fromRGB(89, 78, 57), Enum.Material.WoodPlanks)
        crate:SetAttribute("OMW_Destructible", true)
    end
    for drumIndex = 1, 2 do
        local drum = makePart(base, "FuelDrum", Vector3.new(3.2, 5, 3.2),
            CFrame.new(x - 52, 3.5, z - 28 + (drumIndex - 1) * 8) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(78, 87, 76), Enum.Material.Metal, {Shape = Enum.PartType.Cylinder})
        drum:SetAttribute("OMW_Destructible", true)
    end
    local mast = makePart(base, "RadioMast", Vector3.new(0.55, 24, 0.55),
        CFrame.new(x + 52, 13, z - 38), Color3.fromRGB(55, 62, 61), Enum.Material.Metal, {CanCollide = false, CanQuery = false})
    makePart(base, "RadioMastCrossbar", Vector3.new(8, 0.35, 0.35),
        mast.CFrame * CFrame.new(0, 7, 0), Color3.fromRGB(55, 62, 61), Enum.Material.Metal, {CanCollide = false, CanQuery = false})
    return base
end

local function addThemedLandmarks(parent, theme, palette, rng)
    if theme == "Industrial" then
        for i = 1, 5 do
            local tank = makePart(parent, "StorageTank", Vector3.new(24, 34, 24), CFrame.new(-205 + i * 22, 23, 205), palette.Roof, Enum.Material.Metal, {Shape = Enum.PartType.Cylinder})
            tank:SetAttribute("OMW_Destructible", true)
        end
        makePart(parent, "PipeRun", Vector3.new(190, 3, 3), CFrame.new(120, 22, 170), palette.Accent, Enum.Material.Metal)
        makePart(parent, "FactoryStack", Vector3.new(15, 48, 15), CFrame.new(180, 24, 180), palette.Roof, Enum.Material.Metal, {Shape = Enum.PartType.Cylinder})
    elseif theme == "Coastal" then
        makePart(parent, "Ocean", Vector3.new(512, 2, 112), CFrame.new(0, -1, 252), Color3.fromRGB(35, 100, 137), Enum.Material.Water, {CanCollide = false})
        local pier = makePart(parent, "Pier", Vector3.new(28, 2, 112), CFrame.new(90, 1, 200), Color3.fromRGB(112, 88, 61), Enum.Material.WoodPlanks)
        pier:SetAttribute("OMW_Destructible", true)
        for i = 1, 6 do
            local support = makePart(parent, "PierSupport", Vector3.new(3, 14, 3), CFrame.new(78 + (i % 2) * 24, -5, 160 + i * 14), Color3.fromRGB(80, 66, 49), Enum.Material.Wood)
            support:SetAttribute("OMW_Destructible", true)
        end
    elseif theme == "Desert" then
        for i = 1, 7 do
            local dune = makePart(parent, "SandDune", Vector3.new(58, 12 + (i % 3) * 4, 48), CFrame.new(rng:NextNumber(-220, 220), 5, rng:NextNumber(-220, 220)), palette.Accent, Enum.Material.Sand, {Shape = Enum.PartType.Ball, CanCollide = false})
        end
        local watchtower = makePart(parent, "Watchtower", Vector3.new(8, 30, 8), CFrame.new(-185, 15, 180), palette.Roof, Enum.Material.Wood)
        watchtower:SetAttribute("OMW_Destructible", true)
    elseif theme == "Mountain" then
        makePart(parent, "MountainOutpost", Vector3.new(42, 12, 32), CFrame.new(180, 6, -185), palette.Wall, Enum.Material.Slate)
        makePart(parent, "RockCover", Vector3.new(28, 14, 24), CFrame.new(-180, 7, 185), palette.Accent, Enum.Material.Rock, {Shape = Enum.PartType.Ball})
    elseif theme == "Forest" then
        for i = 1, 4 do
            local bunker = makePart(parent, "FieldBunker", Vector3.new(22, 9, 16), CFrame.new(-175 + i * 88, 4.5, 175), palette.Wall, Enum.Material.WoodPlanks)
            bunker:SetAttribute("OMW_Destructible", true)
        end
    end
end

function MapBuilder.Build(mapId, mapDefinition, config)
    local old = workspace:FindFirstChild(ROOT_NAME)
    if old then old:Destroy() end
    local root = Instance.new("Folder")
    root.Name = ROOT_NAME
    root:SetAttribute("MapId", mapId)
    root:SetAttribute("MapTheme", mapDefinition.Theme)
    root:SetAttribute("WorldBoundaryVersion", 1)
    root.Parent = workspace

    local palette = PALETTES[mapDefinition.Theme] or PALETTES.Urban
    local rng = Random.new(mapDefinition.Seed)
    local half = config.MapSize / 2

    -- A tall invisible collision perimeter keeps players and vehicles inside the
    -- battlefield. The mountain ridge sits just beyond it as a natural-looking
    -- horizon so the playable map never opens into the empty void.
    local boundary = Instance.new("Folder")
    boundary.Name = "WorldBoundary"
    boundary.Parent = root
    local wallHeight = 260
    local wallCenterY = 112
    local wallThickness = 8
    local wallOffset = half + 4
    local wallLength = config.MapSize + 40
    for _, side in ipairs({
        {Name = "North", Size = Vector3.new(wallLength, wallHeight, wallThickness), Position = Vector3.new(0, wallCenterY, -wallOffset)},
        {Name = "South", Size = Vector3.new(wallLength, wallHeight, wallThickness), Position = Vector3.new(0, wallCenterY, wallOffset)},
        {Name = "East", Size = Vector3.new(wallThickness, wallHeight, wallLength), Position = Vector3.new(wallOffset, wallCenterY, 0)},
        {Name = "West", Size = Vector3.new(wallThickness, wallHeight, wallLength), Position = Vector3.new(-wallOffset, wallCenterY, 0)},
    }) do
        makePart(boundary, "Invisible_" .. side.Name .. "_CollisionWall", side.Size,
            CFrame.new(side.Position), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic,
            {CanCollide = true, CanQuery = false, Transparency = 1, CastShadow = false})
    end

    local mountainRidge = Instance.new("Folder")
    mountainRidge.Name = "DistantMountainRidge"
    mountainRidge.Parent = root
    local rockColor = mapDefinition.Theme == "Desert" and Color3.fromRGB(111, 91, 69)
        or (mapDefinition.Theme == "Mountain" and Color3.fromRGB(100, 109, 115) or Color3.fromRGB(67, 79, 70))
    local ridgeRadius = half + 102
    for index = 1, 18 do
        local angle = (index - 1) * (math.pi * 2 / 18)
        local x = math.cos(angle) * ridgeRadius
        local z = math.sin(angle) * ridgeRadius
        local height = rng:NextInteger(105, 165)
        local width = rng:NextInteger(105, 155)
        local peak = makePart(mountainRidge, "MountainPeak_" .. index,
            Vector3.new(width, height, rng:NextInteger(100, 145)),
            CFrame.new(x, height * 0.38 - 8, z) * CFrame.Angles(0, -angle, math.rad(rng:NextNumber(-5, 5))),
            rockColor:Lerp(Color3.fromRGB(35, 42, 40), rng:NextNumber(0, 0.22)),
            Enum.Material.Rock, {CanCollide = false, CanQuery = false, CastShadow = true, Shape = Enum.PartType.Ball})
        peak:SetAttribute("OMW_BackdropOnly", true)
    end

    -- TerrainService.Prepare already creates the continuous ground surface. Do not cover it with a slab:
    -- Terrain craters must remain visible and physically open during the match.
    makePart(root, "MainRoad", Vector3.new(config.MapSize, 0.5, config.Build.RoadWidth), CFrame.new(0, 0.25, 0), palette.Road, Enum.Material.Asphalt)
    makePart(root, "CrossRoad", Vector3.new(config.Build.RoadWidth, 0.55, config.MapSize), CFrame.new(0, 0.28, 0), palette.Road, Enum.Material.Asphalt)

    local roadShoulders = Instance.new("Folder")
    roadShoulders.Name = "RoadShouldersAndLighting"
    roadShoulders.Parent = root
    local shoulderColor = palette.Road:Lerp(Color3.fromRGB(145, 140, 122), 0.28)
    for _, offset in ipairs({-1, 1}) do
        makePart(roadShoulders, "MainRoadShoulder", Vector3.new(config.MapSize, 0.28, 2.2),
            CFrame.new(0, 0.18, offset * (config.Build.RoadWidth / 2 + 1.1)),
            shoulderColor, Enum.Material.Concrete, {CanCollide = false, CanQuery = false})
        makePart(roadShoulders, "CrossRoadShoulder", Vector3.new(2.2, 0.28, config.MapSize),
            CFrame.new(offset * (config.Build.RoadWidth / 2 + 1.1), 0.18, 0),
            shoulderColor, Enum.Material.Concrete, {CanCollide = false, CanQuery = false})
    end
    for index = -5, 5 do
        local x = index * 42
        if math.abs(x) > 55 then
            local lampBase = makePart(roadShoulders, "RoadLightPole", Vector3.new(0.55, 13, 0.55),
                CFrame.new(x, 6.5, config.Build.RoadWidth / 2 + 8),
                Color3.fromRGB(48, 54, 54), Enum.Material.Metal, {CanCollide = false, CanQuery = false})
            makePart(roadShoulders, "RoadLightArm", Vector3.new(3.2, 0.35, 0.35),
                lampBase.CFrame * CFrame.new(1.35, 5.8, 0),
                Color3.fromRGB(48, 54, 54), Enum.Material.Metal, {CanCollide = false, CanQuery = false})
            local fixture = makePart(roadShoulders, "RoadLightFixture", Vector3.new(1.15, 0.28, 0.72),
                lampBase.CFrame * CFrame.new(2.55, 5.55, 0),
                Color3.fromRGB(190, 177, 137), Enum.Material.Metal, {CanCollide = false, CanQuery = false})
            local glow = Instance.new("PointLight")
            glow.Name = "RoadLightGlow"
            glow.Color = Color3.fromRGB(255, 224, 174)
            glow.Range = 17
            glow.Brightness = 0.45
            glow.Shadows = false
            glow.Parent = fixture
        end
    end

    local roadMarkings = Instance.new("Folder")
    roadMarkings.Name = "RoadMarkings"
    roadMarkings.Parent = root
    for dash = -6, 6 do
        makePart(roadMarkings, "MainRoadCenterDash", Vector3.new(9, 0.08, 0.42),
            CFrame.new(dash * 19, 0.56, 0), Color3.fromRGB(214, 190, 126), Enum.Material.SmoothPlastic,
            {CanCollide = false, CanQuery = false, CastShadow = false})
        makePart(roadMarkings, "CrossRoadCenterDash", Vector3.new(0.42, 0.08, 9),
            CFrame.new(0, 0.57, dash * 19), Color3.fromRGB(214, 190, 126), Enum.Material.SmoothPlastic,
            {CanCollide = false, CanQuery = false, CastShadow = false})
    end

    local buildings = Instance.new("Folder")
    buildings.Name = "Buildings"
    buildings.Parent = root
    local positions = {{-176,-176},{-112,-176},{112,-176},{176,-176},{-176,-112},{-112,-112},{112,-112},{176,-112},{-176,112},{-112,112},{112,112},{176,112},{-176,176},{-112,176},{112,176},{176,176}}
    for index, position in ipairs(positions) do
        local height = rng:NextInteger(config.Build.BuildingMinHeight, config.Build.BuildingMaxHeight)
        building(buildings, palette, position[1], position[2], rng:NextInteger(34, 48), rng:NextInteger(34, 48), height, index, rng)
    end

    local props = Instance.new("Folder")
    props.Name = "CoverAndProps"
    props.Parent = root
    for index = 1, config.Build.PropCount do
        local x, z = rng:NextNumber(-half + 28, half - 28), rng:NextNumber(-half + 28, half - 28)
        if math.abs(x) > 38 and math.abs(z) > 38 then
            local size = rng:NextInteger(5, 12)
            local prop = makePart(props, "ConcreteCover", Vector3.new(size, size * 0.8, size * 1.8), CFrame.new(x, size * 0.4, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), palette.Wall, Enum.Material.Concrete)
            prop:SetAttribute("OMW_Destructible", true)
        end
    end

    if mapDefinition.Theme == "Forest" or mapDefinition.Theme == "Mountain" then
        local trees = Instance.new("Folder")
        trees.Name = "TreeLine"
        trees.Parent = root
        for index = 1, config.Build.TreeCount do
            local x, z = rng:NextNumber(-half + 18, half - 18), rng:NextNumber(-half + 18, half - 18)
            if math.abs(x) > 42 or math.abs(z) > 42 then tree(trees, palette, x, z, rng:NextNumber(0.8, 1.35)) end
        end
    end

    addThemedLandmarks(root, mapDefinition.Theme, palette, rng)
    local bases = Instance.new("Folder")
    bases.Name = "MilitaryBases"
    bases.Parent = root
    buildBase(bases, palette, "Friendly", Vector3.new(-210, 0, -210), Color3.fromRGB(45, 145, 255))
    buildBase(bases, palette, "Enemy", Vector3.new(210, 0, 210), Color3.fromRGB(190, 65, 55))

    local spawns = Instance.new("Folder")
    spawns.Name = "SpawnLocations"
    spawns.Parent = root
    for index, position in ipairs({Vector3.new(-210, 2, -182), Vector3.new(210, 2, 238)}) do
        local spawn = Instance.new("SpawnLocation")
        spawn.Name = "BattleSpawn_" .. index
        spawn.Size = Vector3.new(12, 1, 12)
        spawn.Position = position
        spawn.Anchored = true
        spawn.Neutral = true
        spawn.Transparency = 0.35
        spawn.Color = index % 2 == 0 and Color3.fromRGB(45, 145, 255) or Color3.fromRGB(190, 65, 55)
        spawn.Parent = spawns
    end

    root:SetAttribute("GeneratedPartBudget", #root:GetDescendants())
    return root
end

return MapBuilder
