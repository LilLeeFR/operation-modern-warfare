local TerrainService = {}
local Terrain = workspace.Terrain

local MATERIALS = {
    Urban = Enum.Material.Ground,
    Desert = Enum.Material.Sand,
    Forest = Enum.Material.Grass,
    Mountain = Enum.Material.Rock,
    Coastal = Enum.Material.Sand,
    Industrial = Enum.Material.Ground,
}

function TerrainService.Prepare(mapSize: number, theme: string)
    Terrain:Clear()
    local material = MATERIALS[theme] or Enum.Material.Grass
    Terrain:FillBlock(CFrame.new(0, -9, 0), Vector3.new(mapSize, 18, mapSize), material)
    Terrain:FillBlock(CFrame.new(0, -20, 0), Vector3.new(mapSize, 8, mapSize), Enum.Material.Rock)

    if theme == "Mountain" then
        for index = 1, 10 do
            local angle = (index / 10) * math.pi * 2
            local radius = 185 + (index % 3) * 22
            local x, z = math.cos(angle) * radius, math.sin(angle) * radius
            Terrain:FillBall(Vector3.new(x, 18 + (index % 4) * 7, z), 42 + (index % 3) * 9, Enum.Material.Rock)
            Terrain:FillBall(Vector3.new(x, 39 + (index % 4) * 7, z), 30, Enum.Material.Snow)
        end
    elseif theme == "Desert" then
        for index = 1, 12 do
            local x = -210 + (index * 37 % 420)
            local z = -190 + (index * 61 % 380)
            Terrain:FillBall(Vector3.new(x, 3, z), 26 + (index % 4) * 8, Enum.Material.Sand)
        end
    elseif theme == "Coastal" then
        Terrain:FillBlock(CFrame.new(0, -4, 244), Vector3.new(mapSize, 10, 92), Enum.Material.Water)
    end
end

return TerrainService
