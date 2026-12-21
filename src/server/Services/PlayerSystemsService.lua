local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.PlayerSystemsConfig)
local SettingsConfig = require(ReplicatedStorage.Shared.Config.SettingsConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local WeaponService = require(script.Parent.WeaponService)
local MapService = require(script.Parent.MapService)
local MapConfig = require(ReplicatedStorage.Shared.Config.MapConfig)
local CountryConfig = require(ReplicatedStorage.Shared.Config.CountryConfig)
local GameModeConfig = require(ReplicatedStorage.Shared.Config.GameModeConfig)
local MatchService = require(script.Parent.MatchService)
local SupportService = require(script.Parent.SupportService)
local DynamicEventService = require(script.Parent.DynamicEventService)
local RadioService = require(script.Parent.RadioService)
local CampaignService = require(script.Parent.CampaignService)
local AIService = require(script.Parent.AIService)
local VehicleService = require(script.Parent.VehicleService)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)

local PlayerSystemsService = {}
local profiles = {}
local profileLoadSucceeded = {}
local respawnTokens = {}
local returnPositions = {}
local store = DataStoreService:GetDataStore(Config.DataStoreName)
local stateRemote
local weaponStateRemote
local requestRemote
local aiCommandRemote

local function cloneProfileValue(value)
    if typeof(value) ~= "table" then return value end
    local copy = {}
    for key, child in value do
        copy[key] = cloneProfileValue(child)
    end
    return copy
end

local function defaultProfile()
    return {
        Version=2, XP=0, Level=1, Kills=0, Deaths=0, ShotsFired=0,
        Inventory=table.clone(Config.StartingInventory),
        Class="Assault",
        Equipment={Helmet="CombatHelmet",Vest="StandardVest",Backpack="FieldPack"},
        Uniform="Olive",
        UnlockedWeapons={M4A1=true,M9=true},
        WeaponMastery={}, Achievements={}, Loadouts={},
        Settings=table.clone(SettingsConfig.Defaults),
    }
end

local function sanitizeProfile(data)
    local profile = defaultProfile()
    if typeof(data) ~= "table" then return profile end
    profile.Version = 2
    for _, key in {"XP","Level","Kills","Deaths","ShotsFired"} do
        if typeof(data[key]) == "number" then profile[key] = math.max(0, math.floor(data[key])) end
    end
    if typeof(data.Settings) == "table" then
        local saved = data.Settings
        if typeof(saved.MasterVolume) == "number" then profile.Settings.MasterVolume = math.clamp(saved.MasterVolume, 0, 1) end
        if typeof(saved.RadioVolume) == "number" then profile.Settings.RadioVolume = math.clamp(saved.RadioVolume, 0, 1) end
        if typeof(saved.RadioVolume) == "number" then profile.Settings.RadioVolume = math.clamp(saved.RadioVolume, 0, 1) end
        if typeof(saved.MouseSensitivity) == "number" then profile.Settings.MouseSensitivity = math.clamp(saved.MouseSensitivity, SettingsConfig.MinimumSensitivity, SettingsConfig.MaximumSensitivity) end
        if typeof(saved.Crosshair) == "boolean" then profile.Settings.Crosshair = saved.Crosshair end
        if typeof(saved.Subtitles) == "boolean" then profile.Settings.Subtitles = saved.Subtitles end
    end
    if typeof(data.Inventory) == "table" then
        for item, count in data.Inventory do
            if profile.Inventory[item] ~= nil and typeof(count) == "number" then
                profile.Inventory[item] = math.clamp(math.floor(count), 0, 99)
            end
        end
    end
    if Config.Classes[data.Class] then profile.Class = data.Class end
    if typeof(data.Equipment) == "table" then
        local allowed={Helmet={CombatHelmet=true,LightHelmet=true},Vest={StandardVest=true,HeavyVest=true,ReconVest=true},Backpack={FieldPack=true,AssaultPack=true,MedicalPack=true}}
        for slot,item in data.Equipment do
            if allowed[slot] and allowed[slot][item] then profile.Equipment[slot]=item end
        end
    end
    if typeof(data.Uniform) == "string" and (data.Uniform == "Olive" or data.Uniform == "Desert" or data.Uniform == "Urban") then profile.Uniform = data.Uniform end
    if typeof(data.UnlockedWeapons) == "table" then
        for weaponId, unlocked in data.UnlockedWeapons do
            if WeaponConfig.Weapons[weaponId] and unlocked == true then profile.UnlockedWeapons[weaponId] = true end
        end
    end
    if typeof(data.WeaponMastery) == "table" then
        for weaponId, xp in data.WeaponMastery do
            if WeaponConfig.Weapons[weaponId] and typeof(xp) == "number" then profile.WeaponMastery[weaponId] = math.clamp(math.floor(xp), 0, 1000000) end
        end
    end
    if typeof(data.Achievements) == "table" then
        for id, unlocked in data.Achievements do
            if Config.Achievements[id] and unlocked == true then profile.Achievements[id] = true end
        end
    end
    if typeof(data.Loadouts) == "table" then
        for index = 1, Config.MaxLoadoutSlots do
            local slot = data.Loadouts[index]
            if typeof(slot) == "table" and typeof(slot.WeaponId) == "string" and WeaponConfig.Weapons[slot.WeaponId] and Config.Classes[slot.Class] then
                local attachments={}
                if typeof(slot.Attachments)=="table" then
                    for _,attachmentId in slot.Attachments do
                        if WeaponConfig.Attachments[attachmentId] then table.insert(attachments,attachmentId) end
                    end
                end
                local equipment=table.clone(profile.Equipment)
                if typeof(slot.Equipment)=="table" then
                    for slotName,item in slot.Equipment do
                        local allowed={Helmet={CombatHelmet=true,LightHelmet=true},Vest={StandardVest=true,HeavyVest=true,ReconVest=true},Backpack={FieldPack=true,AssaultPack=true,MedicalPack=true}}
                        if allowed[slotName] and allowed[slotName][item] then equipment[slotName]=item end
                    end
                end
                local uniform=(slot.Uniform=="Olive" or slot.Uniform=="Desert" or slot.Uniform=="Urban") and slot.Uniform or profile.Uniform
                profile.Loadouts[index]={WeaponId=slot.WeaponId,Class=slot.Class,Uniform=uniform,Attachments=attachments,Equipment=equipment}
            end
        end
    end
    profile.Level = math.max(1, math.floor(profile.XP / Config.XPPerLevel) + 1)
    for weaponId, level in Config.WeaponUnlockLevels do
        if profile.Level >= level then profile.UnlockedWeapons[weaponId] = true end
    end
    return profile
end

local function publicProfile(player)
    local p = profiles[player]
    if not p then return nil end
    local unlocked, achievements = {}, {}
    for id in p.UnlockedWeapons do table.insert(unlocked, id) end
    for id in p.Achievements do table.insert(achievements, id) end
    table.sort(unlocked)
    table.sort(achievements)
    return {
        Level=p.Level,XP=p.XP,XPToNextLevel=p.Level*Config.XPPerLevel,
        Kills=p.Kills,Deaths=p.Deaths,ShotsFired=p.ShotsFired,
        Inventory=table.clone(p.Inventory),Class=p.Class,Equipment=table.clone(p.Equipment),
        Uniform=p.Uniform,UnlockedWeapons=unlocked,WeaponMastery=table.clone(p.WeaponMastery),
        Achievements=achievements,Loadouts=table.clone(p.Loadouts),Settings=table.clone(p.Settings),
    }
end

local function sync(player)
    if stateRemote and profiles[player] then stateRemote:FireClient(player,"Profile",publicProfile(player)) end
end

local function save(player)
    local profile = profiles[player]
    if not profile then return false end
    if profileLoadSucceeded[player] ~= true then
        Logger.Warn("Profile save skipped for " .. player.Name .. " because the profile did not load successfully; protecting existing saved data.")
        return false
    end
    local snapshot = cloneProfileValue(profile)
    snapshot.Version = 2
    local lastError
    for attempt = 1, 3 do
        local ok, result = pcall(function()
            return store:UpdateAsync("Player_" .. player.UserId, function()
                return snapshot
            end)
        end)
        if ok then
            Logger.Info("Profile saved successfully for " .. player.Name .. ".")
            return true
        end
        lastError = result
        if attempt < 3 then task.wait(0.5 * (2 ^ (attempt - 1))) end
    end
    Logger.Warn("Profile save failed after retries for " .. player.Name .. ": " .. tostring(lastError))
    return false
end

local function applyCharacterProfile(player)
    local p, character = profiles[player], player.Character
    if not p or not character then return end
    local class = Config.Classes[p.Class]
    player:SetAttribute("PlayerClass",p.Class)
    player:SetAttribute("ArmorRating",class.Armor)
    character:SetAttribute("HelmetStyle",p.Equipment.Helmet)
    character:SetAttribute("VestStyle",p.Equipment.Vest)
    character:SetAttribute("BackpackStyle",p.Equipment.Backpack)
    character:SetAttribute("UniformStyle",p.Uniform)
    character:SetAttribute("ClassDamageMultiplier",class.DamageMultiplier)
    local gear=character:FindFirstChild("OMW_CharacterGear")
    if gear then
        local helmet=gear:FindFirstChild("CombatHelmetShell")
        if helmet then
            helmet.Size=p.Equipment.Helmet=="LightHelmet" and Vector3.new(1.02,0.32,1.02) or Vector3.new(1.12,0.42,1.12)
        end
        local vestColor=p.Equipment.Vest=="ReconVest" and Color3.fromRGB(70,78,82) or Color3.fromRGB(48,58,52)
        for _,name in {"TacticalVestFront","TacticalVestBack","VestShoulderLeft","VestShoulderRight"} do
            local part=gear:FindFirstChild(name)
            if part and part:IsA("BasePart") then
                part.Color=vestColor
                if p.Equipment.Vest=="HeavyVest" and name=="TacticalVestFront" then
                    part.Size=Vector3.new(1.5,0.9,0.22)
                elseif name=="TacticalVestFront" then
                    part.Size=Vector3.new(1.42,0.82,0.18)
                end
            end
        end
        local pack=gear:FindFirstChild("TacticalPack")
        if pack then
            pack.Size=p.Equipment.Backpack=="AssaultPack" and Vector3.new(0.82,0.9,0.34)
                or (p.Equipment.Backpack=="MedicalPack" and Vector3.new(0.78,0.9,0.32) or Vector3.new(0.72,0.82,0.28))
            pack.Color=p.Equipment.Backpack=="MedicalPack" and Color3.fromRGB(76,92,78) or Color3.fromRGB(48,58,52)
        end
    end
    local bodyColors = character:FindFirstChildOfClass("BodyColors")
    if bodyColors then
        local palette = {Olive=Color3.fromRGB(76,91,65),Desert=Color3.fromRGB(145,126,91),Urban=Color3.fromRGB(70,76,82)}
        local color = palette[p.Uniform]
        bodyColors.TorsoColor3=color
        bodyColors.LeftArmColor3=color
        bodyColors.RightArmColor3=color
        bodyColors.LeftLegColor3=color
        bodyColors.RightLegColor3=color
    end
end

local function load(player)
    local ok, data = pcall(function()
        return store:GetAsync("Player_" .. player.UserId)
    end)
    profileLoadSucceeded[player] = ok
    if not ok then
        Logger.Warn("Profile load failed for " .. player.Name .. ": " .. tostring(data) .. ". Using session defaults; saving is disabled for this session to protect existing saved data.")
    elseif data == nil then
        Logger.Info("No saved profile found for " .. player.Name .. "; creating a new profile.")
    else
        Logger.Info("Profile loaded successfully for " .. player.Name .. ".")
    end
    profiles[player] = sanitizeProfile(ok and data or nil)
    player:SetAttribute("PlayerLevel",profiles[player].Level)
    WeaponService.InitializePlayer(player)
    applyCharacterProfile(player)
    sync(player)
end

local function addXP(player, amount)
    local p = profiles[player]
    if not p then return end
    local oldLevel = p.Level
    p.XP += amount
    p.Level = math.floor(p.XP / Config.XPPerLevel) + 1
    for weaponId, level in Config.WeaponUnlockLevels do
        if p.Level >= level then p.UnlockedWeapons[weaponId] = true end
    end
    if p.Level > oldLevel then
        player:SetAttribute("PlayerLevel",p.Level)
        Logger.Info(string.format("%s reached player level %d",player.Name,p.Level))
    end
end

local function checkAchievements(player)
    local p = profiles[player]
    if not p then return end
    for id, achievement in Config.Achievements do
        if not p.Achievements[id] and p.Kills >= achievement.Kills then
            p.Achievements[id] = true
            addXP(player,achievement.XP)
        end
    end
end

local function allowedWeapon(profile, weaponId)
    local weapon = WeaponConfig.Weapons[weaponId]
    if not weapon or not profile.UnlockedWeapons[weaponId] then return false end
    return table.find(Config.Classes[profile.Class].AllowedCategories,weapon.Category) ~= nil
end

local function saveLoadout(player, index)
    local p = profiles[player]
    if not p or index < 1 or index > Config.MaxLoadoutSlots then return end
    local state = WeaponService.GetState(player)
    local attachments={}
    for _,attachmentId in state.attachments do table.insert(attachments,attachmentId) end
    p.Loadouts[index]={WeaponId=state.weaponId,Class=p.Class,Uniform=p.Uniform,Attachments=attachments,Equipment=table.clone(p.Equipment)}
    sync(player)
end

local function loadLoadout(player, index)
    local p = profiles[player]
    local slot = p and p.Loadouts[index]
    if not slot or not Config.Classes[slot.Class] then return false end
    local previousClass = p.Class
    p.Class = slot.Class
    if not allowedWeapon(p,slot.WeaponId) then p.Class=previousClass return false end
    WeaponService.Equip(player,slot.WeaponId)
    for _,attachmentId in slot.Attachments or {} do
        WeaponService.SetAttachment(player,attachmentId)
    end
    p.Equipment=table.clone(slot.Equipment or p.Equipment)
    p.Uniform=slot.Uniform or p.Uniform
    applyCharacterProfile(player)
    return true
end

local function ensureTrainingFacility()
    local existing = workspace:FindFirstChild("OMW_TrainingFacility")
    if existing then return existing end
    local folder = Instance.new("Folder")
    folder.Name = "OMW_TrainingFacility"
    folder.Parent = workspace
    local ground = Instance.new("Part")
    ground.Name = "TrainingGround"
    ground.Size = Vector3.new(180,2,150)
    ground.CFrame = CFrame.new(0,2,900)
    ground.Anchored = true
    ground.Color = Color3.fromRGB(72,76,72)
    ground.Material = Enum.Material.Asphalt
    ground.Parent = folder
    local backstop = Instance.new("Part")
    backstop.Name = "RangeBackstop"
    backstop.Size = Vector3.new(150,30,3)
    backstop.CFrame = CFrame.new(0,17,970)
    backstop.Anchored = true
    backstop.Color = Color3.fromRGB(53,59,57)
    backstop.Parent = folder
    for i = 1,6 do
        local x = (i-3.5)*18
        local model = Instance.new("Model")
        model.Name = "TrainingTarget_" .. i
        model:SetAttribute("TrainingTarget",true)
        local root = Instance.new("Part")
        root.Name = "HumanoidRootPart"
        root.Size = Vector3.new(3,5,1.5)
        root.CFrame = CFrame.new(x,5.5,955)
        root.Anchored = true
        root.Color = Color3.fromRGB(78,82,76)
        root.Parent = model
        local head = Instance.new("Part")
        head.Name = "Head"
        head.Size = Vector3.new(2,2,2)
        head.CFrame = CFrame.new(x,9,955)
        head.Anchored = true
        head.Color = Color3.fromRGB(190,155,125)
        head.Parent = model
        local humanoid = Instance.new("Humanoid")
        humanoid.MaxHealth=100
        humanoid.Health=100
        humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
        humanoid.Parent=model
        model.PrimaryPart=root
        model.Parent=folder
        humanoid.Died:Connect(function()
            task.delay(4,function()
                if model.Parent then humanoid.Health=humanoid.MaxHealth end
            end)
        end)
    end
    return folder
end

function PlayerSystemsService.ApplyCharacter(player)
    applyCharacterProfile(player)
end

function PlayerSystemsService.CanEquipWeapon(player,weaponId)
    local p=profiles[player]
    return p~=nil and allowedWeapon(p,weaponId)
end

function PlayerSystemsService.GetDamageMultiplier(player)
    local p=profiles[player]
    return p and Config.Classes[p.Class].DamageMultiplier or 1
end

function PlayerSystemsService.RecordShot(player,weaponId)
    local p=profiles[player]
    if not p then return end
    p.ShotsFired+=1
    p.WeaponMastery[weaponId]=(p.WeaponMastery[weaponId] or 0)+1
end

function PlayerSystemsService.AwardKill(player,target)
    local p=profiles[player]
    if not p then return end
    p.Kills+=1
    if target and target:GetAttribute("Team") and target:GetAttribute("Team") ~= player:GetAttribute("Team") then
        MatchService.RecordKill(player:GetAttribute("Team"))
    end
    addXP(player,Config.XPPerKill)
    checkAchievements(player)
    if target and target:GetAttribute("TrainingTarget") then
        p.Inventory.AmmoCrate=math.min(99,(p.Inventory.AmmoCrate or 0)+1)
    end
    sync(player)
end

function PlayerSystemsService.RecordDeath(player)
    local p=profiles[player]
    if p then p.Deaths+=1 sync(player) end
end

local function applyBaseFactionVisual(teamName, countryId)
    local faction = CountryConfig.Countries[countryId]
    if not faction then return end
    local map = workspace:FindFirstChild("OMW_ActiveMap")
    local bases = map and map:FindFirstChild("MilitaryBases")
    local base = bases and bases:FindFirstChild(teamName .. "MilitaryBase")
    if not base then return end
    base:SetAttribute("FactionCountry", countryId)
    base:SetAttribute("FactionName", faction.FactionName)
    for _, partName in {"TeamFlag", "Flag"} do
        local part = base:FindFirstChild(partName)
        if part and part:IsA("BasePart") then
            part.Color = faction.Color
            part:SetAttribute("FactionCountry", countryId)
        end
    end
end

local function handleAction(player,action,payload)
    local p=profiles[player]
    if not p or typeof(action)~="string" then return end
    if action=="Sync" then
        sync(player)
    elseif action=="StartMatch" and typeof(payload)=="table" then
        local mapId, teamName = payload.MapId, payload.Team
        local modeId = typeof(payload.Mode) == "string" and payload.Mode or GameModeConfig.DefaultMode
        local countryId = typeof(payload.Country) == "string" and payload.Country or CountryConfig.DefaultCountry
        if typeof(mapId) ~= "string" or not MapConfig.Maps[mapId] then return end
        if teamName ~= "Friendly" and teamName ~= "Enemy" then return end
        if not GameModeConfig.Modes[modeId] or GameModeConfig.Modes[modeId].Enabled ~= true or not CountryConfig.Countries[countryId] then return end
        if player:GetAttribute("InMatch") == true then return end
        workspace:SetAttribute("OMW_SelectedMap", mapId)
        if not MapService.Initialize() then
            Logger.Warn("Deployment cancelled: selected map failed to generate.")
            return
        end
        VehicleService.RemoveTrainingVehicle()
        player:SetAttribute("InTraining", false)
        VehicleService.SpawnForMatch()
        player:SetAttribute("SelectedMap", mapId)
        player:SetAttribute("SelectedMode", modeId)
        player:SetAttribute("Country", countryId)
        player:SetAttribute("FactionName", CountryConfig.Countries[countryId].FactionName)
        player:SetAttribute("FactionCallsign", CountryConfig.Countries[countryId].Callsign)
        local enemyCountryId = CountryConfig.CampaignOrder[1]
        for index, orderedCountry in CountryConfig.CampaignOrder do
            if orderedCountry == countryId then
                enemyCountryId = CountryConfig.CampaignOrder[index % #CountryConfig.CampaignOrder + 1]
                break
            end
        end
        player:SetAttribute("EnemyCountry", enemyCountryId)
        player:SetAttribute("EnemyFactionName", CountryConfig.Countries[enemyCountryId].FactionName)
        workspace:SetAttribute("OMW_FriendlyCountry", teamName == "Friendly" and countryId or enemyCountryId)
        workspace:SetAttribute("OMW_EnemyCountry", teamName == "Friendly" and enemyCountryId or countryId)
        workspace:SetAttribute("OMW_FriendlyFactionName", teamName == "Friendly" and CountryConfig.Countries[countryId].FactionName or CountryConfig.Countries[enemyCountryId].FactionName)
        workspace:SetAttribute("OMW_EnemyFactionName", teamName == "Friendly" and CountryConfig.Countries[enemyCountryId].FactionName or CountryConfig.Countries[countryId].FactionName)
        applyBaseFactionVisual("Friendly", teamName == "Friendly" and countryId or enemyCountryId)
        applyBaseFactionVisual("Enemy", teamName == "Friendly" and enemyCountryId or countryId)
        player:SetAttribute("Team", teamName)
        player:SetAttribute("MatchEnded", false)
        player:SetAttribute("InMatch", true)
        MatchService.StartMatch(player, modeId, teamName)
        player:LoadCharacter()
        AIService.StartMatch(player)
        VehicleService.AssignAIDrivers()
        DynamicEventService.StartMatch(player)
        task.defer(function()
            local character = player.Character or player.CharacterAdded:Wait()
            local root = character:WaitForChild("HumanoidRootPart", 10)
            if root then
                local spawnPosition = teamName == "Friendly"
                    and Vector3.new(-210, 5, -182)
                    or Vector3.new(210, 5, 238)
                character:PivotTo(CFrame.lookAt(spawnPosition, spawnPosition + Vector3.new(0, 0, 1)))
            end
        end)
        Logger.Info(player.Name.." deployed to "..mapId.." as "..teamName.." / "..CountryConfig.Countries[countryId].FactionName.." in "..GameModeConfig.Modes[modeId].DisplayName.."; loadout changes are now locked.")
    elseif player:GetAttribute("InMatch") == true and (
        action=="SelectClass" or action=="SelectUniform" or action=="Equip"
        or action=="SaveLoadout" or action=="LoadLoadout"
    ) then
        return
    elseif action=="SelectClass" and typeof(payload)=="string" and Config.Classes[payload] then
        p.Class=payload
        local currentWeapon=WeaponService.GetState(player)
        if currentWeapon and not allowedWeapon(p,currentWeapon.weaponId) then WeaponService.Equip(player,"M4A1") end
        applyCharacterProfile(player)
        if weaponStateRemote then weaponStateRemote:FireClient(player,"State",WeaponService.GetState(player)) end
        sync(player)
    elseif action=="SelectUniform" and typeof(payload)=="string" and (payload=="Olive" or payload=="Desert" or payload=="Urban") then
        p.Uniform=payload applyCharacterProfile(player) sync(player)
    elseif action=="Equip" and typeof(payload)=="table" and typeof(payload.Slot)=="string" and typeof(payload.Item)=="string" then
        local allowed={Helmet={CombatHelmet=true,LightHelmet=true},Vest={StandardVest=true,HeavyVest=true,ReconVest=true},Backpack={FieldPack=true,AssaultPack=true,MedicalPack=true}}
        if allowed[payload.Slot] and allowed[payload.Slot][payload.Item] then
            p.Equipment[payload.Slot]=payload.Item applyCharacterProfile(player) sync(player)
        end
    elseif action=="SaveLoadout" and typeof(payload)=="number" and payload==payload and payload>=1 and payload<=Config.MaxLoadoutSlots then
        saveLoadout(player,math.floor(payload))
    elseif action=="LoadLoadout" and typeof(payload)=="number" and payload==payload and payload>=1 and payload<=Config.MaxLoadoutSlots then
        if loadLoadout(player,math.floor(payload)) then
            if weaponStateRemote then weaponStateRemote:FireClient(player,"State",WeaponService.GetState(player)) end
            sync(player)
        end
    elseif action=="UseItem" and typeof(payload)=="string" then
        local count=p.Inventory[payload]
        local character=player.Character
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        if count and count>0 then
            if payload=="Medkit" and humanoid and humanoid.Health>0 then
                if humanoid.Health>=humanoid.MaxHealth then return end
                humanoid.Health=math.min(humanoid.MaxHealth,humanoid.Health+40)
            elseif payload=="ArmorPlate" then
                player:SetAttribute("ArmorRating",math.min(Config.MaxArmor,(player:GetAttribute("ArmorRating") or 0)+25))
            elseif payload=="AmmoCrate" then
                WeaponService.AddReserveAmmo(player,60)
                if weaponStateRemote then weaponStateRemote:FireClient(player,"State",WeaponService.GetState(player)) end
            elseif payload=="SmokeGrenade" then
                local root=character and character:FindFirstChild("HumanoidRootPart")
                if root then
                    local cloud=Instance.new("Part")
                    cloud.Name="SmokeGrenadeCloud"
                    cloud.Size=Vector3.new(1,1,1)
                    cloud.CFrame=root.CFrame*CFrame.new(0,0,-8)
                    cloud.Anchored=true
                    cloud.CanCollide=false
                    cloud.CanTouch=false
                    cloud.CanQuery=false
                    cloud.Transparency=1
                    cloud.Parent=workspace
                    local smoke=Instance.new("Smoke")
                    smoke.Opacity=0.45
                    smoke.RiseVelocity=5
                    smoke.Size=12
                    smoke.Parent=cloud
                    task.delay(12,function() if cloud.Parent then cloud:Destroy() end end)
                else return end
            else return end
            p.Inventory[payload]-=1
            sync(player)
        end
    elseif action=="Training" then
        if player:GetAttribute("InMatch") == true or player:GetAttribute("InTraining") == true then return end
        ensureTrainingFacility()
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        returnPositions[player]=root and root.CFrame or false
        player:SetAttribute("InTraining", true)
        if root then
            root.CFrame=CFrame.new(0,7,905)
            VehicleService.SpawnTrainingVehicle(player)
        else
            player:LoadCharacter()
            task.defer(function()
                local character=player.Character or player.CharacterAdded:Wait()
                local trainingRoot=character:WaitForChild("HumanoidRootPart",10)
                if trainingRoot and player:GetAttribute("InTraining") == true then
                    trainingRoot.CFrame=CFrame.new(0,7,905)
                    VehicleService.SpawnTrainingVehicle(player)
                end
            end)
        end
    elseif action=="UpdateSettings" and typeof(payload)=="table" and typeof(payload.Key)=="string" then
        local key, value = payload.Key, payload.Value
        if key == "MasterVolume" and typeof(value) == "number" then
            p.Settings.MasterVolume = math.clamp(value, 0, 1)
        elseif key == "RadioVolume" and typeof(value) == "number" then
            p.Settings.RadioVolume = math.clamp(value, 0, 1)
        elseif key == "MouseSensitivity" and typeof(value) == "number" then
            p.Settings.MouseSensitivity = math.clamp(value, SettingsConfig.MinimumSensitivity, SettingsConfig.MaximumSensitivity)
        elseif key == "Crosshair" and typeof(value) == "boolean" then
            p.Settings.Crosshair = value
        elseif key == "Subtitles" and typeof(value) == "boolean" then
            p.Settings.Subtitles = value
        else
            return
        end
        sync(player)
        task.spawn(save, player)
    elseif action=="CampaignSync" then
        CampaignService.SendProgress(player)
    elseif action=="RadioCallout" then
        local ok, message = RadioService.SendPlayerCallout(player, payload)
        if not ok and stateRemote then stateRemote:FireClient(player, "Notification", {Message = message}) end
    elseif action=="RequestArtillery" then
        local ok, message = SupportService.RequestArtillery(player)
        if stateRemote then stateRemote:FireClient(player, "Notification", {Message = message}) end
        if not ok then Logger.Warn(player.Name .. " artillery request denied: " .. tostring(message)) end
    elseif action=="RequestAirSupport" then
        local ok, message = SupportService.RequestAirSupport(player)
        if stateRemote then stateRemote:FireClient(player, "Notification", {Message = message}) end
        if not ok then Logger.Warn(player.Name .. " air support request denied: " .. tostring(message)) end
    elseif action=="ReturnToMenu" and player:GetAttribute("MatchEnded") == true then
        DynamicEventService.StopMatch(player)
        AIService.Stop()
        VehicleService.ClearMatchVehicles()
        MatchService.ReturnToMenu()
        player:SetAttribute("InMatch", false)
        player:SetAttribute("MatchEnded", false)
        player:SetAttribute("Team", nil)
        player:SetAttribute("SelectedMap", nil)
        player:SetAttribute("SelectedMode", nil)
        player:SetAttribute("Country", nil)
        player:SetAttribute("FactionName", nil)
        player:SetAttribute("FactionCallsign", nil)
        player:SetAttribute("EnemyCountry", nil)
        player:SetAttribute("EnemyFactionName", nil)
        workspace:SetAttribute("OMW_FriendlyCountry", nil)
        workspace:SetAttribute("OMW_EnemyCountry", nil)
        workspace:SetAttribute("OMW_FriendlyFactionName", nil)
        workspace:SetAttribute("OMW_EnemyFactionName", nil)
        if player.Character then player.Character:Destroy() end
    elseif action=="ReturnFromTraining" then
        if player:GetAttribute("InTraining") ~= true then return end
        VehicleService.RemoveTrainingVehicle()
        player:SetAttribute("InTraining", false)
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local previousPosition=returnPositions[player]
        if root and previousPosition then
            root.CFrame=previousPosition
        elseif player.Character then
            player.Character:Destroy()
        end
        returnPositions[player]=nil
    end
end

function PlayerSystemsService.Initialize()
    local remotes=ReplicatedStorage:WaitForChild("Remotes")
    requestRemote=remotes:WaitForChild(RemoteNames.PlayerSystemsRequest)
    stateRemote=remotes:WaitForChild(RemoteNames.PlayerSystemsState)
    weaponStateRemote=remotes:WaitForChild(RemoteNames.WeaponState)
    requestRemote.OnServerEvent:Connect(handleAction)
    aiCommandRemote=remotes:WaitForChild(RemoteNames.AICommandRequest)
    aiCommandRemote.OnServerEvent:Connect(function(player, command)
        if typeof(command) == "string" then
            if string.sub(command, 1, 11) == "Difficulty:" then
                AIService.SetDifficulty(player, string.sub(command, 12))
            else
                AIService.IssueCommand(player, command)
            end
        end
    end)
    local function bindCharacter(player,character)
        task.wait(0.25)
        character:SetAttribute("Team", player:GetAttribute("Team"))
        local weaponState=WeaponService.ResetForRespawn(player)
        local profile=profiles[player]
        if profile then
            profile.Inventory=table.clone(Config.StartingInventory)
            sync(player)
        end
        if weaponState and weaponStateRemote then
            weaponStateRemote:FireClient(player,"State",weaponState)
        end
        applyCharacterProfile(player)
        if player:GetAttribute("InTraining") == true then
            local trainingRoot = character:FindFirstChild("HumanoidRootPart")
            if trainingRoot then trainingRoot.CFrame = CFrame.new(0, 7, 905) end
            VehicleService.SpawnTrainingVehicle(player)
        end
        local humanoid=character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid",10)
        if humanoid and humanoid:IsA("Humanoid") then
            humanoid.Died:Connect(function()
                PlayerSystemsService.RecordDeath(player)
                if player:GetAttribute("InMatch") ~= true or player:GetAttribute("MatchEnded") == true then return end
                respawnTokens[player] = (respawnTokens[player] or 0) + 1
                local token = respawnTokens[player]
                task.delay(5, function()
                    if respawnTokens[player] ~= token or player.Parent ~= Players
                        or player:GetAttribute("InMatch") ~= true or player:GetAttribute("MatchEnded") == true then return end
                    local nextCharacter
                    local addedConnection = player.CharacterAdded:Connect(function(character)
                        nextCharacter = character
                    end)
                    local loaded, loadError = pcall(function() player:LoadCharacter() end)
                    if not loaded then
                        Logger.Warn("Respawn failed for " .. player.Name .. ": " .. tostring(loadError))
                        addedConnection:Disconnect()
                        return
                    end
                    nextCharacter = nextCharacter or player.Character
                    addedConnection:Disconnect()
                    if not nextCharacter then return end
                    local team = player:GetAttribute("Team")
                    local map = workspace:FindFirstChild("OMW_ActiveMap")
                    local bases = map and map:FindFirstChild("MilitaryBases")
                    local base = bases and bases:FindFirstChild(tostring(team) .. "MilitaryBase")
                    local apron = base and base:FindFirstChild("BaseApron")
                    local spawnPosition = apron and (apron.Position + Vector3.new(0, 5, 28))
                        or (team == "Friendly" and Vector3.new(-210, 5, -182) or Vector3.new(210, 5, 238))
                    nextCharacter:PivotTo(CFrame.lookAt(spawnPosition, spawnPosition + Vector3.new(0, 0, 1)))
                end)
            end)
        end
    end
    Players.PlayerAdded:Connect(function(player)
        load(player)
        player.CharacterAdded:Connect(function(character)
            task.spawn(bindCharacter,player,character)
        end)
        if player.Character then task.spawn(bindCharacter,player,player.Character) end
    end)
    Players.PlayerRemoving:Connect(function(player)
        save(player)
        VehicleService.RemoveTrainingVehicle()
        player:SetAttribute("InTraining", false)
        profiles[player]=nil
        respawnTokens[player]=nil
        returnPositions[player]=nil
    end)
    for _,player in Players:GetPlayers() do
        load(player)
        player.CharacterAdded:Connect(function(character)
            task.spawn(bindCharacter,player,character)
        end)
        if player.Character then task.spawn(bindCharacter,player,player.Character) end
    end
    ensureTrainingFacility()
    task.spawn(function()
        while true do
            task.wait(120)
            for _,player in Players:GetPlayers() do
                task.spawn(save,player)
            end
        end
    end)
    game:BindToClose(function()
        for _,player in Players:GetPlayers() do save(player) end
    end)
    Logger.Info("Player inventory, customization, progression, and training services initialized.")
end

return PlayerSystemsService
