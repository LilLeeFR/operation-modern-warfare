local TerrainService = {}
local Terrain = workspace.Terrain

function TerrainService.Prepare(mapSize: number, theme: string)
    Terrain:Clear()
    local material = Enum.Material.Grass
    if theme == "Desert" then material = Enum.Material.Sand
    elseif theme == "Mountain" then material = Enum.Material.Rock
    elseif theme == "Coastal" then material = Enum.Material.Sand
    elseif theme == "Industrial" or theme == "Urban" then material = Enum.Material.Ground end
    Terrain:FillBlock(CFrame.new(0, -8, 0), Vector3.new(mapSize, 16, mapSize), material)
    Terrain:FillBlock(CFrame.new(0, -18, 0), Vector3.new(mapSize, 8, mapSize), Enum.Material.Rock)
end

return TerrainService
