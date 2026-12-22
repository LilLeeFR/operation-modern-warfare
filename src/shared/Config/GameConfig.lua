local GameConfig = {
    ProjectName = "SWORDMASTERS",
    ProjectVersion = "0.1.0-alpha",
    ExperienceType = "MedievalFantasySandbox",
    Platform = "CrossPlatform",
    MaximumPlayers = 4,
    MinimumPlayers = 1,

    Character = {
        ExpectedRigType = Enum.HumanoidRigType.R6,
        WalkSpeed = 16,
        SprintSpeed = 23,
        CrouchSpeed = 8,
        JumpPower = 50,
        UseJumpPower = true,
    },

    Input = {
        Menu = Enum.KeyCode.M,
        Sprint = Enum.KeyCode.LeftShift,
        Crouch = Enum.KeyCode.C,
        Interact = Enum.KeyCode.E,
        Jump = Enum.KeyCode.Space,
    },

    World = {
        Name = "The Shattered Kingdom",
        Seed = 18473,
        StreamingEnabled = true,
    },

    Sandbox = {
        AllowNPCSpawning = true,
        AllowObjectManipulation = true,
        RequireResetConfirmation = true,
    },
}

return table.freeze(GameConfig)
