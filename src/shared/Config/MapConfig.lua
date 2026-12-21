local MapConfig = {
    WorldName = "The Shattered Kingdom",
    Seed = 18473,
    WorldSize = Vector2.new(4096, 4096),
    GroundY = 0,

    Regions = {
        VillageHeartland = {
            DisplayName = "Village Heartland",
            Theme = "Temperate",
            Weight = 45,
        },
        AncientForest = {
            DisplayName = "Ancient Forest",
            Theme = "Forest",
            Weight = 25,
        },
        HighlandMarches = {
            DisplayName = "Highland Marches",
            Theme = "Highland",
            Weight = 20,
        },
        RuinedFrontier = {
            DisplayName = "Ruined Frontier",
            Theme = "Ruins",
            Weight = 10,
        },
    },

    Build = {
        TerrainChunkSize = 128,
        VillageSpacing = 700,
        MaxActiveNPCsPerPlayer = 24,
        MaxActiveDebris = 180,
        SpawnHeight = 2.5,
    },
}

return table.freeze(MapConfig)
