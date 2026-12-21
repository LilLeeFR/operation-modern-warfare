--!strict
-- MapService
-- Builds a procedural blockout battlefield (ground, roads, 16 buildings,
-- cover props, two military bases, spawn locations) inside Workspace.OMW_ActiveMap.
-- Every step logs to Output so failures are easy to find.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Util.Logger)

local MapService = {}

local MAP_FOLDER_NAME = "OMW_ActiveMap"
local MAP_SIZE = 1024
local GROUND_TOP = 1 -- Y height of the top of the ground (above the old baseplate at 0)

local ASPHALT = Color3.fromRGB(45, 45, 48)
local GROUND_COLOR = Color3.fromRGB(88, 100, 70)
local CONCRETE = Color3.fromRGB(150, 150, 150)

local function makePart(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Anchored = true
	part.Color = color
	part.Material = material or Enum.Material.Concrete
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function buildGround(map: Folder)
	makePart(
		map,
		"Ground",
		Vector3.new(MAP_SIZE, 2, MAP_SIZE),
		Vector3.new(0, GROUND_TOP - 1, 0),
		GROUND_COLOR,
		Enum.Material.Grass
	)
end

local function buildRoads(map: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "Roads"
	folder.Parent = map
	local y = GROUND_TOP + 0.1
	-- Main road (north-south) and cross road (east-west)
	makePart(folder, "MainRoad", Vector3.new(24, 0.2, 900), Vector3.new(0, y, 0), ASPHALT, Enum.Material.Asphalt)
	makePart(folder, "CrossRoad", Vector3.new(900, 0.2, 24), Vector3.new(0, y, 0), ASPHALT, Enum.Material.Asphalt)
	-- Two side streets
	makePart(folder, "SideRoadWest", Vector3.new(12, 0.2, 300), Vector3.new(-90, y, 0), ASPHALT, Enum.Material.Asphalt)
	makePart(folder, "SideRoadEast", Vector3.new(12, 0.2, 300), Vector3.new(90, y, 0), ASPHALT, Enum.Material.Asphalt)
end

local function buildBuilding(parent: Instance, name: string, center: Vector3, width: number, depth: number, height: number, color: Color3)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent

	local t = 1 -- wall thickness
	local baseY = GROUND_TOP
	local wallY = baseY + height / 2

	makePart(model, "Floor", Vector3.new(width, 0.5, depth), Vector3.new(center.X, baseY + 0.25, center.Z), CONCRETE)
	makePart(model, "Roof", Vector3.new(width, t, depth), Vector3.new(center.X, baseY + height - t / 2, center.Z), Color3.fromRGB(70, 70, 75))
	makePart(model, "WallBack", Vector3.new(width, height, t), Vector3.new(center.X, wallY, center.Z + depth / 2 - t / 2), color)
	makePart(model, "WallLeft", Vector3.new(t, height, depth), Vector3.new(center.X - width / 2 + t / 2, wallY, center.Z), color)
	makePart(model, "WallRight", Vector3.new(t, height, depth), Vector3.new(center.X + width / 2 - t / 2, wallY, center.Z), color)

	-- Front wall (facing -Z) with a doorway
	local doorW, doorH = 8, 8
	local sideW = (width - doorW) / 2
	local frontZ = center.Z - depth / 2 + t / 2
	makePart(model, "WallFrontL", Vector3.new(sideW, height, t), Vector3.new(center.X - doorW / 2 - sideW / 2, wallY, frontZ), color)
	makePart(model, "WallFrontR", Vector3.new(sideW, height, t), Vector3.new(center.X + doorW / 2 + sideW / 2, wallY, frontZ), color)
	makePart(model, "Lintel", Vector3.new(doorW, height - doorH, t), Vector3.new(center.X, baseY + doorH + (height - doorH) / 2, frontZ), color)
end

local function buildBuildings(map: Folder, rng: Random)
	local folder = Instance.new("Folder")
	folder.Name = "Buildings"
	folder.Parent = map

	local coords = { -135, -45, 45, 135 }
	local palette = {
		Color3.fromRGB(165, 150, 130),
		Color3.fromRGB(140, 140, 145),
		Color3.fromRGB(120, 105, 95),
		Color3.fromRGB(150, 135, 110),
	}
	local index = 0
	for _, x in ipairs(coords) do
		for _, z in ipairs(coords) do
			index += 1
			local width = rng:NextInteger(26, 38)
			local depth = rng:NextInteger(26, 38)
			local height = rng:NextInteger(14, 34)
			local color = palette[rng:NextInteger(1, #palette)]
			buildBuilding(folder, string.format("Building_%02d", index), Vector3.new(x, 0, z), width, depth, height, color)
		end
	end
end

local function buildProps(map: Folder, rng: Random)
	local folder = Instance.new("Folder")
	folder.Name = "Props"
	folder.Parent = map

	local count = 0
	while count < 70 do
		local x = rng:NextInteger(-350, 350)
		local z = rng:NextInteger(-300, 300)
		-- Keep props off the main roads
		if math.abs(x) > 16 and math.abs(z) > 16 then
			count += 1
			local kind = count % 3
			if kind == 0 then
				makePart(folder, "Crate", Vector3.new(4, 4, 4), Vector3.new(x, GROUND_TOP + 2, z), Color3.fromRGB(120, 90, 50), Enum.Material.WoodPlanks)
			elseif kind == 1 then
				makePart(folder, "ConcreteBarrier", Vector3.new(10, 4, 2), Vector3.new(x, GROUND_TOP + 2, z), CONCRETE)
			else
				makePart(folder, "SandbagWall", Vector3.new(8, 3, 2.5), Vector3.new(x, GROUND_TOP + 1.5, z), Color3.fromRGB(176, 158, 118), Enum.Material.Sand)
			end
		end
	end
end

local function buildBase(map: Folder, name: string, center: Vector3, accent: Color3, facing: number)
	local base = Instance.new("Model")
	base.Name = name
	base.Parent = map

	local top = GROUND_TOP
	makePart(base, "Pad", Vector3.new(140, 1, 90), Vector3.new(center.X, top + 0.5, center.Z), Color3.fromRGB(95, 95, 100))

	-- Perimeter walls
	local wallH = 8
	local wallY = top + 1 + wallH / 2
	makePart(base, "WallBack", Vector3.new(140, wallH, 2), Vector3.new(center.X, wallY, center.Z + facing * 44), CONCRETE)
	makePart(base, "WallSideA", Vector3.new(2, wallH, 90), Vector3.new(center.X - 69, wallY, center.Z), CONCRETE)
	makePart(base, "WallSideB", Vector3.new(2, wallH, 90), Vector3.new(center.X + 69, wallY, center.Z), CONCRETE)
	-- Front wall with a wide gate gap
	makePart(base, "WallFrontA", Vector3.new(50, wallH, 2), Vector3.new(center.X - 45, wallY, center.Z - facing * 44), CONCRETE)
	makePart(base, "WallFrontB", Vector3.new(50, wallH, 2), Vector3.new(center.X + 45, wallY, center.Z - facing * 44), CONCRETE)

	-- Watch tower
	makePart(base, "Tower", Vector3.new(10, 30, 10), Vector3.new(center.X + 55, top + 1 + 15, center.Z + facing * 30), Color3.fromRGB(110, 110, 115))
	makePart(base, "TowerTop", Vector3.new(14, 2, 14), Vector3.new(center.X + 55, top + 1 + 31, center.Z + facing * 30), Color3.fromRGB(80, 80, 85))

	-- Barracks block
	buildBuilding(base, "Barracks", Vector3.new(center.X - 35, 0, center.Z + facing * 15), 40, 24, 14, Color3.fromRGB(100, 110, 90))

	-- Flag pole and flag
	makePart(base, "FlagPole", Vector3.new(0.6, 22, 0.6), Vector3.new(center.X, top + 1 + 11, center.Z), Color3.fromRGB(200, 200, 200), Enum.Material.Metal)
	makePart(base, "Flag", Vector3.new(7, 4, 0.3), Vector3.new(center.X + 4, top + 1 + 19.5, center.Z), accent, Enum.Material.Fabric)
end

local function buildSpawns(map: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "Spawns"
	folder.Parent = map

	-- Friendly (human player) spawn locations at the south base
	for i = 1, 6 do
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "FriendlySpawn_" .. i
		spawn.Size = Vector3.new(6, 1, 6)
		spawn.Position = Vector3.new(-25 + (i - 1) * 10, GROUND_TOP + 1.5, -380)
		spawn.Anchored = true
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Color = Color3.fromRGB(60, 120, 200)
		spawn.Parent = folder
	end

	-- Enemy spawn markers at the north base (for later AI stages)
	for i = 1, 6 do
		local marker = makePart(
			folder,
			"EnemySpawn_" .. i,
			Vector3.new(6, 1, 6),
			Vector3.new(-25 + (i - 1) * 10, GROUND_TOP + 1.5, 380),
			Color3.fromRGB(200, 60, 60)
		)
		marker.CanCollide = false
		marker.Transparency = 0.5
	end
end

local function buildMap(): Folder
	local existing = Workspace:FindFirstChild(MAP_FOLDER_NAME)
	if existing then
		existing:Destroy()
		Logger.Info("Removed previous map folder before rebuilding.")
	end

	local map = Instance.new("Folder")
	map.Name = MAP_FOLDER_NAME

	local rng = Random.new(1337) -- fixed seed so the map is the same every time

	buildGround(map)
	Logger.Info("Map step complete: ground")
	buildRoads(map)
	Logger.Info("Map step complete: roads")
	buildBuildings(map, rng)
	Logger.Info("Map step complete: buildings")
	buildProps(map, rng)
	Logger.Info("Map step complete: props")
	buildBase(map, "FriendlyBase", Vector3.new(0, 0, -380), Color3.fromRGB(50, 110, 200), 1)
	buildBase(map, "EnemyBase", Vector3.new(0, 0, 380), Color3.fromRGB(200, 50, 50), -1)
	Logger.Info("Map step complete: military bases")
	buildSpawns(map)
	Logger.Info("Map step complete: spawns")

	map.Parent = Workspace
	return map
end

function MapService.Initialize(): boolean
	Logger.Info("MapService starting map generation...")

	local ok, result = pcall(buildMap)
	if not ok then
		Logger.Error("Map generation failed: " .. tostring(result))
		return false
	end

	-- Disable the template's default spawn so players start at the friendly base
	local defaultSpawn = Workspace:FindFirstChild("SpawnLocation")
	if defaultSpawn and defaultSpawn:IsA("SpawnLocation") then
		defaultSpawn.Enabled = false
		Logger.Info("Disabled the default template SpawnLocation.")
	end

	local map = result :: Folder
	Logger.Info(string.format("Map generated: %s with %d objects.", MAP_FOLDER_NAME, #map:GetDescendants()))
	return true
end

return MapService
