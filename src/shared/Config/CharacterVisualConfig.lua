local CharacterVisualConfig = {
    DefaultProfile = "Wanderer",
    Profiles = {
        Wanderer = {
            Height = 1.02, Width = 1.0, Depth = 1.0, Head = 1.0,
            BodyColor = Color3.fromRGB(190, 154, 111),
            HeadColor = Color3.fromRGB(210, 174, 132),
            LeftArmColor = Color3.fromRGB(190, 154, 111),
            RightArmColor = Color3.fromRGB(190, 154, 111),
            LeftLegColor = Color3.fromRGB(75, 69, 60),
            RightLegColor = Color3.fromRGB(75, 69, 60),
            Armor = "Leather",
        },
        Guard = {
            Height = 1.0, Width = 1.04, Depth = 1.02, Head = 1.0,
            BodyColor = Color3.fromRGB(82, 91, 105),
            HeadColor = Color3.fromRGB(210, 174, 132),
            LeftArmColor = Color3.fromRGB(82, 91, 105),
            RightArmColor = Color3.fromRGB(82, 91, 105),
            LeftLegColor = Color3.fromRGB(55, 59, 66),
            RightLegColor = Color3.fromRGB(55, 59, 66),
            Armor = "Steel",
        },
        Knight = {
            Height = 1.03, Width = 1.08, Depth = 1.05, Head = 1.0,
            BodyColor = Color3.fromRGB(62, 72, 91),
            HeadColor = Color3.fromRGB(210, 174, 132),
            LeftArmColor = Color3.fromRGB(62, 72, 91),
            RightArmColor = Color3.fromRGB(62, 72, 91),
            LeftLegColor = Color3.fromRGB(52, 56, 65),
            RightLegColor = Color3.fromRGB(52, 56, 65),
            Armor = "Knight",
        },
        Legendary = {
            Height = 1.06, Width = 1.1, Depth = 1.08, Head = 1.02,
            BodyColor = Color3.fromRGB(74, 43, 35),
            HeadColor = Color3.fromRGB(210, 174, 132),
            LeftArmColor = Color3.fromRGB(74, 43, 35),
            RightArmColor = Color3.fromRGB(74, 43, 35),
            LeftLegColor = Color3.fromRGB(42, 43, 51),
            RightLegColor = Color3.fromRGB(42, 43, 51),
            Armor = "Legendary",
        },
    },
    WeaponAttachments = {
        RightHandGrip = { Part = "RightHand", Name = "SwordmastersWeaponGrip", Position = Vector3.new(0, -0.35, 0) },
        BackCarry = { Part = "UpperTorso", Name = "SwordmastersBackWeapon", Position = Vector3.new(0, 0.1, 0.55) },
        HipCarry = { Part = "LowerTorso", Name = "SwordmastersHipWeapon", Position = Vector3.new(0.65, -0.1, 0) },
    },
    ArmorMaterials = {
        Leather = { Material = Enum.Material.Fabric, Color = Color3.fromRGB(105, 67, 40) },
        Steel = { Material = Enum.Material.Metal, Color = Color3.fromRGB(125, 137, 151) },
        Knight = { Material = Enum.Material.Metal, Color = Color3.fromRGB(167, 176, 187) },
        Legendary = { Material = Enum.Material.Metal, Color = Color3.fromRGB(167, 111, 54) },
    },
}

return table.freeze(CharacterVisualConfig)
