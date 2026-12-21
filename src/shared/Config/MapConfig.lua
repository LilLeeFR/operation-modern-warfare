local MapConfig = {
    DefaultMap = "UrbanFront",
    MapSize = 512,
    GroundY = 0,
    Maps = {
        UrbanFront = {DisplayName = "Urban Front", Theme = "Urban", Seed = 1101},
        RedDunes = {DisplayName = "Red Dunes", Theme = "Desert", Seed = 2202},
        PineRidge = {DisplayName = "Pine Ridge", Theme = "Forest", Seed = 3303},
        Frostline = {DisplayName = "Frostline", Theme = "Mountain", Seed = 4404},
        Breakwater = {DisplayName = "Breakwater", Theme = "Coastal", Seed = 5505},
        Ironworks = {DisplayName = "Ironworks", Theme = "Industrial", Seed = 6606},
    },
    Build = {
        GroundThickness = 12,
        RoadWidth = 34,
        BuildingMinHeight = 22,
        BuildingMaxHeight = 54,
        PropCount = 42,
        TreeCount = 56,
        MaxMapParts = 900,
        SpawnOffset = 210,
    },
}
return table.freeze(MapConfig)
