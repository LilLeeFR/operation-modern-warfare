local PlayerSystemsConfig = {
    DataStoreName = "OMW_PlayerProfile_v1",
    MaxLoadoutSlots = 3,
    MaxArmor = 100,
    StartingInventory = {
        Medkit = 2,
        ArmorPlate = 2,
        AmmoCrate = 1,
        SmokeGrenade = 2,
    },
    Classes = {
        Assault = {Description="Flexible frontline rifleman.", AllowedCategories={"Assault Rifle","SMG","Shotgun","Pistol","Launcher","Explosive"}, DamageMultiplier=1.05, Armor=25},
        Medic = {Description="Combat support with extra medical supplies.", AllowedCategories={"Assault Rifle","SMG","Shotgun","Pistol"}, DamageMultiplier=0.95, Armor=35},
        Engineer = {Description="Heavy equipment and anti-vehicle specialist.", AllowedCategories={"Assault Rifle","SMG","Machine Gun","Pistol","Launcher","Explosive"}, DamageMultiplier=1, Armor=40},
        Recon = {Description="Precision-focused scout.", AllowedCategories={"Assault Rifle","SMG","Sniper Rifle","DMR","Pistol"}, DamageMultiplier=1.08, Armor=15},
        Support = {Description="Sustained fire and team supply specialist.", AllowedCategories={"Assault Rifle","SMG","Machine Gun","Shotgun","Pistol","Explosive"}, DamageMultiplier=1, Armor=45},
    },
    WeaponUnlockLevels = {
        M4A1=1, M9=1, Frag=2, MP5=2, AK12=3, M870=4, M24=5,
        M249=6, SCARH=7, Vector=8, MK14=9, M240B=10, M1911=11, RPG7=12,
    },
    Achievements = {
        FirstBlood={Name="First Blood", Description="Earn your first elimination.", Kills=1, XP=100},
        Sharpshooter={Name="Sharpshooter", Description="Earn 10 eliminations.", Kills=10, XP=250},
        Veteran={Name="Veteran", Description="Earn 50 eliminations.", Kills=50, XP=500},
        Centurion={Name="Centurion", Description="Earn 100 eliminations.", Kills=100, XP=1000},
    },
    XPPerKill = 100,
    XPPerLevel = 500,
}
return table.freeze(PlayerSystemsConfig)
