local GameConfig = {
    ProjectName = "OPERATION: MODERN WARFARE",
    ProjectVersion = "0.2.0-character-pipeline",
    MinimumPlayers = 1,
    MaximumPlayers = 1,
    MatchDurationSeconds = 60 * 60,

    Teams = {
        Friendly = {
            Name = "Friendly",
            MarkerColor = Color3.fromRGB(45, 145, 255),
        },
        Enemy = {
            Name = "Enemy",
        },
    },

    Character = {
        ExpectedRigType = Enum.HumanoidRigType.R15,
        WalkSpeed = 16,
        SprintSpeed = 22,
        CrouchSpeed = 8,
        JumpPower = 50,
    },

    Input = {
        SprintToggle = false,
        CrouchToggle = false,
    },
}

return table.freeze(GameConfig)
