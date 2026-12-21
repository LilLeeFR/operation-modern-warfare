local CharacterConfig = {
    Appearance = {
        BodyColor = Color3.fromRGB(91, 105, 77),
        HeadColor = Color3.fromRGB(190, 155, 125),
        GearColor = Color3.fromRGB(48, 58, 52),
        GearDarkColor = Color3.fromRGB(25, 31, 29),
        UseShadows = false,
        GearCanCollide = false,
        GearMassless = true,
        AddHelmet = true,
        AddVest = true,
        AddBackpack = true,
        AddPouches = true,
    },
    Proportions = {
        HeightScale = 1.02,
        WidthScale = 1.0,
        DepthScale = 1.0,
        HeadScale = 0.98,
        BodyTypeScale = 0.15,
        ProportionScale = 0.25,
    },
    Ragdoll = {
        Enabled = true,
        LimitsEnabled = true,
        UpperAngle = 45,
        TwistLowerAngle = -35,
        TwistUpperAngle = 35,
        FrictionTorque = 250,
    },
}
return table.freeze(CharacterConfig)
