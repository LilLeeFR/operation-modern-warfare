local CountryConfig = {
    DefaultCountry = "UnitedStates",
    CampaignOrder = {"UnitedStates", "UnitedKingdom", "Canada", "Germany", "France", "Russia", "China", "Japan", "Australia", "Turkey", "India", "Brazil"},
    Countries = {
        UnitedStates = {DisplayName = "United States", FactionName = "US Armed Forces", Callsign = "USA", Uniform = "Olive", Color = Color3.fromRGB(55, 105, 160)},
        UnitedKingdom = {DisplayName = "United Kingdom", FactionName = "British Armed Forces", Callsign = "UK", Uniform = "Olive", Color = Color3.fromRGB(70, 83, 125)},
        Canada = {DisplayName = "Canada", FactionName = "Canadian Armed Forces", Callsign = "CAN", Uniform = "Olive", Color = Color3.fromRGB(170, 65, 65)},
        Germany = {DisplayName = "Germany", FactionName = "German Armed Forces", Callsign = "GER", Uniform = "Urban", Color = Color3.fromRGB(92, 95, 85)},
        France = {DisplayName = "France", FactionName = "French Armed Forces", Callsign = "FRA", Uniform = "Urban", Color = Color3.fromRGB(65, 91, 132)},
        Russia = {DisplayName = "Russia", FactionName = "Russian Armed Forces", Callsign = "RUS", Uniform = "Olive", Color = Color3.fromRGB(115, 94, 82)},
        China = {DisplayName = "China", FactionName = "Chinese Armed Forces", Callsign = "CHN", Uniform = "Olive", Color = Color3.fromRGB(155, 68, 57)},
        Japan = {DisplayName = "Japan", FactionName = "Japanese Self-Defense Forces", Callsign = "JPN", Uniform = "Urban", Color = Color3.fromRGB(120, 125, 117)},
        Australia = {DisplayName = "Australia", FactionName = "Australian Defence Force", Callsign = "AUS", Uniform = "Olive", Color = Color3.fromRGB(75, 100, 78)},
        Turkey = {DisplayName = "Türkiye", FactionName = "Turkish Armed Forces", Callsign = "TUR", Uniform = "Olive", Color = Color3.fromRGB(160, 65, 60)},
        India = {DisplayName = "India", FactionName = "Indian Armed Forces", Callsign = "IND", Uniform = "Olive", Color = Color3.fromRGB(90, 116, 78)},
        Brazil = {DisplayName = "Brazil", FactionName = "Brazilian Armed Forces", Callsign = "BRA", Uniform = "Olive", Color = Color3.fromRGB(80, 125, 78)},
    },
}
return table.freeze(CountryConfig)
