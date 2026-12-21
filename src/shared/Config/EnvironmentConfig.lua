local EnvironmentConfig = {
    StartingClockTime = 8.25,
    DayLengthSeconds = 1800,
    Atmosphere = {
        Density = 0.28,
        Haze = 1.1,
        Glare = 0.08,
        Color = Color3.fromRGB(205, 218, 224),
        Decay = Color3.fromRGB(105, 122, 138),
    },
    Lighting = {
        Brightness = 2.2,
        Ambient = Color3.fromRGB(105, 110, 120),
        OutdoorAmbient = Color3.fromRGB(145, 150, 160),
        Technology = Enum.Technology.Future,
    },
}

return table.freeze(EnvironmentConfig)
