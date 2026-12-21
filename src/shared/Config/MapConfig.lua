local MapConfig = {
    DefaultMap = "UrbanFront",
    MapSize = 512,
    GroundY = 0,
    Maps = {
        UrbanFront = {DisplayName = "Urban Front", Theme = "Urban", Seed = 1101, Description = "Dense streets, close-range lanes, and contested command blocks."},
        RedDunes = {DisplayName = "Red Dunes", Theme = "Desert", Seed = 2202, Description = "Open desert approaches, rocky cover, and long sightlines."},
        PineRidge = {DisplayName = "Pine Ridge", Theme = "Forest", Seed = 3303, Description = "Pine woodland, field bunkers, and broken forest trails."},
        Frostline = {DisplayName = "Frostline", Theme = "Mountain", Seed = 4404, Description = "Cold high ground, exposed ridges, and rocky outposts."},
        Breakwater = {DisplayName = "Breakwater", Theme = "Coastal", Seed = 5505, Description = "Coastal defenses, piers, and industrial shoreline routes."},
        Ironworks = {DisplayName = "Ironworks", Theme = "Industrial", Seed = 6606, Description = "Factories, storage tanks, metal cover, and tight service roads."},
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
