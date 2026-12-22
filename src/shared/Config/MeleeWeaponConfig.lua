--!strict
-- SWORDMASTERS medieval weapon definitions. Values are game-balance units.
local definitions = {
    TrainingSword = {Name="Training Sword", Family="Sword", Damage=18, Cooldown=0.62, Reach=5.2, Width=4.2, Height=4.2, Weight=1.0, Grip= CFrame.new(0,-0.9,0) * CFrame.Angles(math.rad(90),0,0), Color=Color3.fromRGB(115,119,125), Material=Enum.Material.Metal, Shape="Sword"},
    Shortsword = {Name="Shortsword", Family="Sword", Damage=24, Cooldown=0.58, Reach=5.5, Width=4.2, Height=4.4, Weight=1.0, Grip=CFrame.new(0,-0.9,0)*CFrame.Angles(math.rad(90),0,0), Color=Color3.fromRGB(150,154,160), Material=Enum.Material.Metal, Shape="Sword"},
    Longsword = {Name="Longsword", Family="Sword", Damage=31, Cooldown=0.78, Reach=6.8, Width=4.5, Height=4.8, Weight=1.25, Grip=CFrame.new(0,-1.1,0)*CFrame.Angles(math.rad(90),0,0), Color=Color3.fromRGB(160,164,170), Material=Enum.Material.Metal, Shape="Sword"},
    Greatsword = {Name="Greatsword", Family="Sword", Damage=43, Cooldown=1.12, Reach=8.0, Width=5.2, Height=5.2, Weight=2.0, Grip=CFrame.new(0,-1.45,0)*CFrame.Angles(math.rad(90),0,0), Color=Color3.fromRGB(145,149,155), Material=Enum.Material.Metal, Shape="Greatsword"},
    BattleAxe = {Name="Battle Axe", Family="Heavy", Damage=38, Cooldown=1.0, Reach=6.2, Width=5.0, Height=5.0, Weight=1.8, Grip=CFrame.new(0,-1.2,0)*CFrame.Angles(math.rad(90),0,0), Color=Color3.fromRGB(130,133,139), Material=Enum.Material.Metal, Shape="Axe"},
    Warhammer = {Name="Warhammer", Family="Heavy", Damage=42, Cooldown=1.15, Reach=6.0, Width=5.0, Height=5.0, Weight=2.0, Grip=CFrame.new(0,-1.25,0)*CFrame.Angles(math.rad(90),0,0), Color=Color3.fromRGB(110,114,120), Material=Enum.Material.Metal, Shape="Hammer"},
    Mace = {Name="Mace", Family="Heavy", Damage=34, Cooldown=0.92, Reach=5.8, Width=4.8, Height=4.8, Weight=1.5, Grip=CFrame.new(0,-1.05,0)*CFrame.Angles(math.rad(90),0,0), Color=Color3.fromRGB(125,129,135), Material=Enum.Material.Metal, Shape="Mace"},
    Spear = {Name="Spear", Family="Polearm", Damage=27, Cooldown=0.82, Reach=9.0, Width=3.6, Height=4.0, Weight=1.25, Grip=CFrame.new(0,-1.4,0)*CFrame.Angles(math.rad(90),0,0), Color=Color3.fromRGB(130,135,141), Material=Enum.Material.Metal, Shape="Spear"},
    Halberd = {Name="Halberd", Family="Polearm", Damage=39, Cooldown=1.08, Reach=9.2, Width=4.4, Height=4.4, Weight=2.0, Grip=CFrame.new(0,-1.5,0)*CFrame.Angles(math.rad(90),0,0), Color=Color3.fromRGB(132,136,142), Material=Enum.Material.Metal, Shape="Halberd"},
    Lance = {Name="Lance", Family="Polearm", Damage=32, Cooldown=0.95, Reach=10.5, Width=3.0, Height=3.5, Weight=1.6, Grip=CFrame.new(0,-1.6,0)*CFrame.Angles(math.rad(90),0,0), Color=Color3.fromRGB(125,105,78), Material=Enum.Material.Wood, Shape="Lance"},
    OakShield = {Name="Oak Shield", Family="Shield", Damage=8, Cooldown=0.9, Reach=3.5, Width=3.5, Height=3.5, Weight=1.4, Grip=CFrame.new(0,-0.4,-0.4), Color=Color3.fromRGB(104,68,39), Material=Enum.Material.Wood, Shape="Shield", BlockReduction=0.72},
    KiteShield = {Name="Kite Shield", Family="Shield", Damage=10, Cooldown=0.95, Reach=3.5, Width=3.8, Height=4.0, Weight=1.8, Grip=CFrame.new(0,-0.45,-0.45), Color=Color3.fromRGB(112,116,124), Material=Enum.Material.Metal, Shape="Shield", BlockReduction=0.82},
    Longbow = {Name="Longbow", Family="Ranged", Damage=26, Cooldown=1.0, Reach=0, Width=0, Height=0, Weight=1.0, Color=Color3.fromRGB(110,76,42), Material=Enum.Material.Wood, Shape="Bow"},
    Crossbow = {Name="Crossbow", Family="Ranged", Damage=34, Cooldown=1.35, Reach=0, Width=0, Height=0, Weight=1.5, Color=Color3.fromRGB(110,76,42), Material=Enum.Material.Wood, Shape="Crossbow"},
}
return table.freeze({StartingWeapon="TrainingSword", Weapons=table.freeze(definitions), BlockKey=Enum.KeyCode.F, ParryWindow=0.28})
