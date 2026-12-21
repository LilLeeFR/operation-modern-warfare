local MapBuilder = {}
local ROOT_NAME = "OMW_ActiveMap"

local PALETTES = {
    Urban = {Ground = Color3.fromRGB(91, 96, 91), Road = Color3.fromRGB(42, 45, 47), Wall = Color3.fromRGB(126, 127, 119), Roof = Color3.fromRGB(62, 66, 68), Accent = Color3.fromRGB(164, 145, 112)},
    Desert = {Ground = Color3.fromRGB(190, 151, 91), Road = Color3.fromRGB(120, 94, 62), Wall = Color3.fromRGB(194, 169, 126), Roof = Color3.fromRGB(111, 91, 68), Accent = Color3.fromRGB(91, 105, 75)},
    Forest = {Ground = Color3.fromRGB(67, 91, 62), Road = Color3.fromRGB(75, 78, 65), Wall = Color3.fromRGB(105, 111, 92), Roof = Color3.fromRGB(55, 65, 54), Accent = Color3.fromRGB(78, 104, 67)},
    Mountain = {Ground = Color3.fromRGB(119, 126, 128), Road = Color3.fromRGB(72, 77, 81), Wall = Color3.fromRGB(139, 143, 143), Roof = Color3.fromRGB(70, 77, 82), Accent = Color3.fromRGB(208, 216, 220)},
    Coastal = {Ground = Color3.fromRGB(194, 181, 145), Road = Color3.fromRGB(83, 85, 82), Wall = Color3.fromRGB(205, 196, 173), Roof = Color3.fromRGB(68, 81, 87), Accent = Color3.fromRGB(55, 111, 139)},
    Industrial = {Ground = Color3.fromRGB(83, 87, 85), Road = Color3.fromRGB(42, 46, 47), Wall = Color3.fromRGB(102, 109, 110), Roof = Color3.fromRGB(55, 60, 62), Accent = Color3.fromRGB(181, 129, 64)},
}

local function part(parent, name, size, cf, color, material, anchored)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = cf
    p.Color = color
    p.Material = material or Enum.Material.Concrete
    p.Anchored = anchored ~= false
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent
    return p
end

local function building(parent, palette, rng, x, z, width, depth, height, index)
    local model = Instance.new("Model")
    model.Name = string.format("Building_%02d", index)
    model.Parent = parent
    part(model, "Structure", Vector3.new(width, height, depth), CFrame.new(x, height / 2 + 6, z), palette.Wall, Enum.Material.Concrete)
    part(model, "Roof", Vector3.new(width + 2, 2, depth + 2), CFrame.new(x, height + 7, z), palette.Roof, Enum.Material.Metal)
    local floors = math.max(1, math.floor(height / 12))
    for floor = 1, floors do
        local y = 7 + floor * (height / (floors + 1))
        for side = -1, 1, 2 do
            local window = part(model, "WindowPanel", Vector3.new(5, 4, 0.35), CFrame.new(x + side * width * 0.28, y, z - depth / 2 - 0.2), Color3.fromRGB(74, 105, 119), Enum.Material.Glass)
            window.Transparency = 0.28
            window.CanCollide = false
        end
    end
    part(model, "Doorway", Vector3.new(5, 9, 0.5), CFrame.new(x, 10.5, z - depth / 2 - 0.3), Color3.fromRGB(45, 48, 45), Enum.Material.Metal)
    model:SetAttribute("OMW_Destructible", true)
    model:SetAttribute("OMW_InteriorReady", true)
    return model
end

local function tree(parent, palette, x, z, scale)
    local model = Instance.new("Model")
    model.Name = "PineTree"
    model.Parent = parent
    part(model, "Trunk", Vector3.new(3 * scale, 13 * scale, 3 * scale), CFrame.new(x, 12 * scale, z), Color3.fromRGB(83, 62, 43), Enum.Material.Wood)
    local crown = part(model, "Canopy", Vector3.new(13 * scale, 20 * scale, 13 * scale), CFrame.new(x, 25 * scale, z), palette.Accent, Enum.Material.Grass)
    crown.Shape = Enum.PartType.Ball
end

function MapBuilder.Build(mapId, mapDefinition, config)
    local old = workspace:FindFirstChild(ROOT_NAME)
    if old then old:Destroy() end
    local root = Instance.new("Folder")
    root.Name = ROOT_NAME
    root:SetAttribute("MapId", mapId)
    root:SetAttribute("MapTheme", mapDefinition.Theme)
    root.Parent = workspace

    local palette = PALETTES[mapDefinition.Theme] or PALETTES.Urban
    local rng = Random.new(mapDefinition.Seed)
    local half = config.MapSize / 2
    part(root, "BattlefieldGround", Vector3.new(config.MapSize, config.Build.GroundThickness, config.MapSize), CFrame.new(0, -config.Build.GroundThickness / 2, 0), palette.Ground, mapDefinition.Theme == "Desert" and Enum.Material.Sand or Enum.Material.Ground)
    part(root, "MainRoad", Vector3.new(config.MapSize, 0.5, config.Build.RoadWidth), CFrame.new(0, 0.25, 0), palette.Road, Enum.Material.Asphalt)
    part(root, "CrossRoad", Vector3.new(config.Build.RoadWidth, 0.55, config.MapSize), CFrame.new(0, 0.28, 0), palette.Road, Enum.Material.Asphalt)

    local buildingCount = 0
    for _, x in {-176, -112, 112, 176} do
        for _, z in {-176, -112, 112, 176} do
            buildingCount += 1
            local height = rng:NextInteger(config.Build.BuildingMinHeight, config.Build.BuildingMaxHeight)
            building(root, palette, rng, x, z, rng:NextInteger(34, 48), rng:NextInteger(34, 48), height, buildingCount)
        end
    end

    local coverFolder = Instance.new("Folder")
    coverFolder.Name = "CoverAndProps"
    coverFolder.Parent = root
    for index = 1, config.Build.PropCount do
        local x = rng:NextNumber(-half + 28, half - 28)
        local z = rng:NextNumber(-half + 28, half - 28)
        if math.abs(x) > 38 and math.abs(z) > 38 then
            local size = rng:NextInteger(5, 12)
            local prop = part(coverFolder, "ConcreteCover", Vector3.new(size, size * 0.8, size * 1.8), CFrame.new(x, size * 0.4, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), palette.Wall, Enum.Material.Concrete)
            prop:SetAttribute("OMW_Destructible", true)
        end
    end

    if mapDefinition.Theme == "Forest" or mapDefinition.Theme == "Mountain" then
        local trees = Instance.new("Folder")
        trees.Name = "TreeLine"
        trees.Parent = root
        for index = 1, config.Build.TreeCount do
            local x = rng:NextNumber(-half + 18, half - 18)
            local z = rng:NextNumber(-half + 18, half - 18)
            if math.abs(x) > 42 or math.abs(z) > 42 then tree(trees, palette, x, z, rng:NextNumber(0.8, 1.35)) end
        end
    end

    if mapDefinition.Theme == "Coastal" then
        part(root, "Ocean", Vector3.new(config.MapSize, 2, 100), CFrame.new(0, -1, half + 48), Color3.fromRGB(35, 100, 137), Enum.Material.Water)
    elseif mapDefinition.Theme == "Desert" then
        for index = 1, 8 do
            local dune = part(root, "SandDune", Vector3.new(rng:NextInteger(45, 90), rng:NextInteger(8, 18), 55), CFrame.new(rng:NextNumber(-half + 35, half - 35), 4, rng:NextNumber(-half + 35, half - 35)), palette.Accent, Enum.Material.Sand)
            dune.Shape = Enum.PartType.Ball
        end
    elseif mapDefinition.Theme == "Industrial" then
        for index = 1, 5 do
            local tank = part(root, "StorageTank", Vector3.new(24, 34, 24), CFrame.new(-205 + index * 22, 23, 205), palette.Roof, Enum.Material.Metal)
            tank.Shape = Enum.PartType.Cylinder
        end
    end

    local spawnFolder = Instance.new("Folder")
    spawnFolder.Name = "SpawnLocations"
    spawnFolder.Parent = root
    for index, position in {{-210, 2, -210}, {210, 2, 210}, {-210, 2, 210}, {210, 2, -210}} do
        local spawn = Instance.new("SpawnLocation")
        spawn.Name = "BattleSpawn_" .. index
        spawn.Size = Vector3.new(12, 1, 12)
        spawn.Position = Vector3.new(position[1], position[2], position[3])
        spawn.Anchored = true
        spawn.Neutral = true
        spawn.Transparency = 0.35
        spawn.Color = index % 2 == 0 and Color3.fromRGB(45, 145, 255) or Color3.fromRGB(190, 65, 55)
        spawn.Parent = spawnFolder
    end

    return root
end

return MapBuilder
