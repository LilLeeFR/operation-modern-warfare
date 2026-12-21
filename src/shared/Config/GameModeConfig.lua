local GameModeConfig = {
    DefaultMode = "Conquest",
    Modes = {
        Conquest = {DisplayName = "Conquest", Description = "Capture and hold battlefield sectors.", Duration = 1800, ScoreLimit = 1000, ObjectiveCount = 3},
        TeamDeathmatch = {DisplayName = "Team Deathmatch", Description = "Eliminate the opposing force.", Duration = 1200, ScoreLimit = 100},
        CaptureTheFlag = {DisplayName = "Capture the Flag", Description = "Take the enemy flag and return it to base.", Duration = 1800, ScoreLimit = 5},
        Domination = {DisplayName = "Domination", Description = "Control three zones to earn points.", Duration = 1500, ScoreLimit = 500, ObjectiveCount = 3},
        SearchAndDestroy = {DisplayName = "Search & Destroy", Description = "Attack or defend the bomb site.", Duration = 900, ScoreLimit = 6, ObjectiveCount = 2},
        Headquarters = {DisplayName = "Headquarters", Description = "Capture and hold the active headquarters.", Duration = 1500, ScoreLimit = 500, ObjectiveCount = 1},
        Frontline = {DisplayName = "Frontline", Description = "Push the frontline through enemy territory.", Duration = 1800, ScoreLimit = 5, ObjectiveCount = 3},
        Hardpoint = {DisplayName = "Hardpoint", Description = "Control the rotating hardpoint.", Duration = 1200, ScoreLimit = 250, ObjectiveCount = 1},
    },
}
return table.freeze(GameModeConfig)
