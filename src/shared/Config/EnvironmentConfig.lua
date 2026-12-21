local EnvironmentConfig = {
    DayLengthSeconds = 1800,
    StartingClockTime = 9.5,
    WeatherChangeInterval = 300,
    Weather = {
        Clear = {DisplayName = "Clear", Density = 0.18, Haze = 0.35, Cover = 0.2, CloudDensity = 0.15, Color = Color3.fromRGB(210, 220, 230)},
        Rain = {DisplayName = "Rain", Density = 0.32, Haze = 1.1, Cover = 0.88, CloudDensity = 0.82, Color = Color3.fromRGB(145, 160, 175)},
        Fog = {DisplayName = "Fog", Density = 0.52, Haze = 2.4, Cover = 0.75, CloudDensity = 0.7, Color = Color3.fromRGB(185, 195, 205)},
        Sandstorm = {DisplayName = "Sandstorm", Density = 0.4, Haze = 2.1, Cover = 0.95, CloudDensity = 0.9, Color = Color3.fromRGB(185, 145, 95)},
        Storm = {DisplayName = "Thunderstorm", Density = 0.38, Haze = 1.6, Cover = 1, CloudDensity = 1, Color = Color3.fromRGB(105, 120, 140)},
    },
}
return table.freeze(EnvironmentConfig)
