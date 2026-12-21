local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")

local AIConfig = require(ReplicatedStorage.Shared.Config.AIConfig)
local CountryConfig = require(ReplicatedStorage.Shared.Config.CountryConfig)
local MatchService = require(script.Parent.MatchService)
local RadioService = require(script.Parent.RadioService)
local VehicleService = require(script.Parent.VehicleService)
local WeaponService = require(script.Parent.WeaponService)

local AIService = {}
local active = false
local npcFolder
local agents = {}
local squads = {}
local random = Random.new()
local lastCommanderUpdate = 0
local navigationRefreshCount = 0
local matchGeneration = 0

local TEAM_COLORS = {
    Friendly = Color3.fromRGB(55, 145, 235),
    Enemy = Color3.fromRGB(190, 65, 55),
}

local function makePart(model, name, size, color, offset, root)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Color = color
    part.Material = Enum.Material.SmoothPlastic
    part.CanCollide = root == true
    part.CanTouch = false
    part.CanQuery = true
    part.Massless = root ~= true
    part.CFrame = model.HumanoidRootPart.CFrame * CFrame.new(offset)
    part.Parent = model
    if not root then
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = model.HumanoidRootPart
        weld.Part1 = part
        weld.Parent = part
    end
    return part
end

local ROLES = {"Assault", "Medic", "Engineer", "Support", "Recon", "Assault", "Support"}
local PERSONALITIES = {
    {Name = "Aggressive", DetectionMultiplier = 1.08, AttackRangeMultiplier = 1.08, AttackIntervalMultiplier = 0.94, CoverPreference = 0.2, RetreatHealth = 0.12},
    {Name = "Defensive", DetectionMultiplier = 0.96, AttackRangeMultiplier = 0.95, AttackIntervalMultiplier = 1.08, CoverPreference = 0.9, RetreatHealth = 0.42},
    {Name = "Cautious", DetectionMultiplier = 1, AttackRangeMultiplier = 0.92, AttackIntervalMultiplier = 1.12, CoverPreference = 1, RetreatHealth = 0.55},
    {Name = "Supportive", DetectionMultiplier = 1, AttackRangeMultiplier = 0.95, AttackIntervalMultiplier = 1.04, CoverPreference = 0.82, RetreatHealth = 0.34},
    {Name = "ObjectiveFocused", DetectionMultiplier = 1.04, AttackRangeMultiplier = 1, AttackIntervalMultiplier = 1, CoverPreference = 0.62, RetreatHealth = 0.18},
    {Name = "Recon", DetectionMultiplier = 1.2, AttackRangeMultiplier = 1.05, AttackIntervalMultiplier = 1.08, CoverPreference = 0.96, RetreatHealth = 0.38},
}

local function addGear(model, hostName, name, size, color, offset, shape)
    local host = model:FindFirstChild(hostName)
    if not host or not host:IsA("BasePart") then return nil end
    local gear = Instance.new("Part")
    gear.Name = name
    gear.Size = size
    gear.Color = color
    gear.Material = Enum.Material.SmoothPlastic
    gear.Shape = shape or Enum.PartType.Block
    gear.Anchored = false
    gear.CanCollide = false
    gear.CanTouch = false
    gear.CanQuery = false
    gear.CastShadow = false
    gear.Massless = true
    gear.CFrame = host.CFrame * CFrame.new(offset)
    gear.Parent = model
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = host
    weld.Part1 = gear
    weld.Parent = gear
    return gear
end

local function createR15Rig(team, index, spawnPosition)
    local description = Instance.new("HumanoidDescription")
    description.BodyTypeScale = 0.55
    description.ProportionScale = 0.5
    description.HeightScale = 1.02
    description.WidthScale = 0.92
    description.DepthScale = 0.94
    description.HeadScale = 0.95
    description.HeadColor = Color3.fromRGB(190, 153, 125)
    local friendlyUniforms = {
        {Torso=Color3.fromRGB(69, 82, 64), Arms=Color3.fromRGB(82, 94, 72), Legs=Color3.fromRGB(45, 54, 43)},
        {Torso=Color3.fromRGB(77, 87, 68), Arms=Color3.fromRGB(91, 99, 76), Legs=Color3.fromRGB(51, 59, 47)},
        {Torso=Color3.fromRGB(61, 75, 61), Arms=Color3.fromRGB(76, 88, 72), Legs=Color3.fromRGB(40, 49, 43)},
        {Torso=Color3.fromRGB(86, 91, 70), Arms=Color3.fromRGB(101, 102, 78), Legs=Color3.fromRGB(56, 60, 49)},
    }
    local enemyUniforms = {
        {Torso=Color3.fromRGB(111, 99, 75), Arms=Color3.fromRGB(123, 109, 81), Legs=Color3.fromRGB(75, 70, 57)},
        {Torso=Color3.fromRGB(91, 91, 83), Arms=Color3.fromRGB(105, 103, 91), Legs=Color3.fromRGB(57, 60, 56)},
        {Torso=Color3.fromRGB(103, 91, 70), Arms=Color3.fromRGB(116, 101, 76), Legs=Color3.fromRGB(68, 62, 50)},
        {Torso=Color3.fromRGB(78, 86, 78), Arms=Color3.fromRGB(93, 100, 88), Legs=Color3.fromRGB(49, 55, 49)},
    }
    local uniformSet = team == "Friendly" and friendlyUniforms or enemyUniforms
    local uniform = uniformSet[((index - 1) % #uniformSet) + 1]
    description.TorsoColor = uniform.Torso
    description.LeftArmColor = uniform.Arms
    description.RightArmColor = uniform.Arms
    description.LeftLegColor = uniform.Legs
    description.RightLegColor = uniform.Legs
    local ok, model = pcall(function()
        return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
    end)
    description:Destroy()
    if not ok or not model then return nil end
    model.Name = string.format("%s_Soldier_%02d", team, index)
    model:PivotTo(CFrame.new(spawnPosition + Vector3.new(0, 4, 0)))
    local color = TEAM_COLORS[team]
    local helmetColor = team == "Friendly" and Color3.fromRGB(62, 77, 59) or Color3.fromRGB(105, 91, 69)
    addGear(model, "Head", "CombatHelmet", Vector3.new(2, 0.65, 2), helmetColor, Vector3.new(0, 0.45, 0), Enum.PartType.Ball)
    addGear(model, "Head", "HelmetVisor", Vector3.new(1.45, 0.12, 1.25), Color3.fromRGB(38, 45, 48), Vector3.new(0, 0.08, -0.72))
    addGear(model, "UpperTorso", "PlateCarrier", Vector3.new(2.15, 1.35, 1.12), Color3.fromRGB(57, 67, 56), Vector3.new(0, 0, -0.04))
    addGear(model, "UpperTorso", "RadioPack", Vector3.new(1.25, 1.55, 0.55), Color3.fromRGB(44, 52, 45), Vector3.new(0, 0.08, 0.62))
    addGear(model, "LowerTorso", "UtilityBelt", Vector3.new(1.9, 0.3, 1.05), Color3.fromRGB(43, 48, 42), Vector3.new(0, -0.35, 0))
    addGear(model, "LeftUpperArm", "ShoulderArmorL", Vector3.new(0.85, 0.55, 0.9), Color3.fromRGB(61, 71, 58), Vector3.new(0, 0.32, 0))
    addGear(model, "RightUpperArm", "ShoulderArmorR", Vector3.new(0.85, 0.55, 0.9), Color3.fromRGB(61, 71, 58), Vector3.new(0, 0.32, 0))
    addGear(model, "LeftUpperArm", "TeamPatch", Vector3.new(0.12, 0.38, 0.42), color, Vector3.new(-0.42, 0.05, 0))
    addGear(model, "RightHand", "ServiceRifle", Vector3.new(0.34, 0.34, 2.1), Color3.fromRGB(32, 38, 42), Vector3.new(0, -0.08, -0.65))
    addGear(model, "RightHand", "RifleBarrel", Vector3.new(0.16, 0.16, 1.1), Color3.fromRGB(22, 26, 29), Vector3.new(0, -0.08, -1.85))
    addGear(model, "RightHand", "RifleStock", Vector3.new(0.3, 0.3, 0.7), Color3.fromRGB(47, 53, 54), Vector3.new(0, -0.08, 0.68))
    addGear(model, "RightHand", "RifleMagazine", Vector3.new(0.25, 0.62, 0.42), Color3.fromRGB(35, 41, 43), Vector3.new(0, -0.46, -0.55))
    addGear(model, "RightHand", "RifleOptic", Vector3.new(0.3, 0.2, 0.42), Color3.fromRGB(18, 22, 24), Vector3.new(0, 0.22, -0.75))
    local lens = addGear(model, "Head", "HelmetGoggles", Vector3.new(1.15, 0.24, 0.18), Color3.fromRGB(27, 37, 39), Vector3.new(0, 0.02, -0.67))
    if lens then lens.Material = Enum.Material.Glass lens.Transparency = 0.12 end
    addGear(model, "Head", "HelmetNVGMount", Vector3.new(0.28, 0.2, 0.28), Color3.fromRGB(31, 36, 35), Vector3.new(0, 0.24, -0.72), Enum.PartType.Cylinder)
    addGear(model, "Head", "CommsEarCup", Vector3.new(0.22, 0.48, 0.42), Color3.fromRGB(35, 43, 38), Vector3.new(0.82, -0.08, 0))
    addGear(model, "Head", "CommsMicrophone", Vector3.new(0.08, 0.08, 0.48), Color3.fromRGB(28, 33, 31), Vector3.new(0.36, -0.38, -0.25))
    addGear(model, "UpperTorso", "FrontPlate", Vector3.new(1.55, 0.88, 0.16), Color3.fromRGB(46, 56, 47), Vector3.new(0, -0.02, -0.62))
    addGear(model, "UpperTorso", "LeftShoulderStrap", Vector3.new(0.22, 1.12, 0.9), Color3.fromRGB(40, 49, 41), Vector3.new(-0.7, 0.18, -0.12))
    addGear(model, "UpperTorso", "RightShoulderStrap", Vector3.new(0.22, 1.12, 0.9), Color3.fromRGB(40, 49, 41), Vector3.new(0.7, 0.18, -0.12))
    for pouchIndex = 1, 3 do
        addGear(model, "UpperTorso", "MagazinePouch_" .. pouchIndex, Vector3.new(0.42, 0.48, 0.28), Color3.fromRGB(77, 83, 65), Vector3.new(-0.5 + (pouchIndex - 1) * 0.5, -0.48, -0.65))
    end
    addGear(model, "LowerTorso", "UtilityPouchL", Vector3.new(0.42, 0.38, 0.38), Color3.fromRGB(70, 78, 61), Vector3.new(-0.72, -0.18, -0.52))
    addGear(model, "LowerTorso", "UtilityPouchR", Vector3.new(0.42, 0.38, 0.38), Color3.fromRGB(70, 78, 61), Vector3.new(0.72, -0.18, -0.52))
    addGear(model, "LeftLowerLeg", "KneePadL", Vector3.new(0.48, 0.5, 0.2), Color3.fromRGB(43, 50, 43), Vector3.new(0, 0.15, -0.35))
    addGear(model, "RightLowerLeg", "KneePadR", Vector3.new(0.48, 0.5, 0.2), Color3.fromRGB(43, 50, 43), Vector3.new(0, 0.15, -0.35))
    addGear(model, "LeftFoot", "CombatBootL", Vector3.new(0.48, 0.28, 0.68), Color3.fromRGB(37, 43, 37), Vector3.new(0, -0.08, -0.12))
    addGear(model, "RightFoot", "CombatBootR", Vector3.new(0.48, 0.28, 0.68), Color3.fromRGB(37, 43, 37), Vector3.new(0, -0.08, -0.12))
    addGear(model, "LeftHand", "TacticalGloveL", Vector3.new(0.24, 0.16, 0.28), Color3.fromRGB(40, 47, 40), Vector3.new(0, 0, -0.04))
    addGear(model, "RightHand", "TacticalGloveR", Vector3.new(0.24, 0.16, 0.28), Color3.fromRGB(40, 47, 40), Vector3.new(0, 0, -0.04))
    return model
end

local function createBlockoutRig(team, index, spawnPosition)
    local model = Instance.new("Model")
    model.Name = string.format("%s_Soldier_%02d", team, index)
    local root = Instance.new("Part")
    root.Name = "HumanoidRootPart"
    root.Size = Vector3.new(2, 2, 1)
    root.Transparency = 1
    root.CanCollide = true
    root.Anchored = false
    root.CFrame = CFrame.new(spawnPosition + Vector3.new(0, 4, 0))
    root.Parent = model
    local color = TEAM_COLORS[team]
    makePart(model, "Torso", Vector3.new(2, 2.4, 1), Color3.fromRGB(75, 83, 73), Vector3.new(0, 0, 0))
    makePart(model, "Head", Vector3.new(1.25, 1.25, 1.25), Color3.fromRGB(202, 169, 139), Vector3.new(0, 1.9, 0))
    makePart(model, "Helmet", Vector3.new(1.45, 0.55, 1.4), color, Vector3.new(0, 2.55, 0))
    makePart(model, "LeftArm", Vector3.new(0.75, 2.1, 0.8), Color3.fromRGB(91, 101, 83), Vector3.new(-1.35, 0, 0))
    makePart(model, "RightArm", Vector3.new(0.75, 2.1, 0.8), Color3.fromRGB(91, 101, 83), Vector3.new(1.35, 0, 0))
    makePart(model, "LeftLeg", Vector3.new(0.85, 2, 0.9), Color3.fromRGB(55, 61, 55), Vector3.new(-0.52, -2, 0))
    makePart(model, "RightLeg", Vector3.new(0.85, 2, 0.9), Color3.fromRGB(55, 61, 55), Vector3.new(0.52, -2, 0))
    local humanoid = Instance.new("Humanoid")
    humanoid.Parent = model
    model.PrimaryPart = root
    return model, humanoid, root
end

local function createSoldier(team, index, spawnPosition)
    local model = createR15Rig(team, index, spawnPosition)
    local humanoid
    local root
    if model then
        humanoid = model:FindFirstChildOfClass("Humanoid")
        root = model:FindFirstChild("HumanoidRootPart")
        if not humanoid or not root then
            model:Destroy()
            model, humanoid, root = createBlockoutRig(team, index, spawnPosition)
        end
    else
        model, humanoid, root = createBlockoutRig(team, index, spawnPosition)
    end
    model:SetAttribute("Team", team)
    model:SetAttribute("IsAI", true)
    local countryId = workspace:GetAttribute(team == "Friendly" and "OMW_FriendlyCountry" or "OMW_EnemyCountry")
    local faction = CountryConfig.Countries[countryId]
    model:SetAttribute("FactionCountry", countryId or "")
    model:SetAttribute("FactionName", faction and faction.FactionName or (team .. " Forces"))
    local patchHost = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
    if patchHost then
        addGear(model, patchHost.Name, "NationalInsignia", Vector3.new(0.42, 0.34, 0.12), faction and faction.Color or TEAM_COLORS[team], Vector3.new(-0.78, 0.18, -0.54))
    end
    humanoid.MaxHealth = AIConfig.Health
    humanoid.Health = AIConfig.Health
    humanoid.WalkSpeed = AIConfig.WalkSpeed
    humanoid.DisplayName = team .. " " .. index
    model.PrimaryPart = root
    model.Parent = npcFolder
    pcall(function() root:SetNetworkOwner(nil) end)

    local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
    animator.Parent = humanoid
    local function loadTrack(assetId, priority)
        local animation = Instance.new("Animation")
        animation.AnimationId = "rbxassetid://" .. assetId
        local ok, track = pcall(function() return animator:LoadAnimation(animation) end)
        animation:Destroy()
        if ok and track then
            track.Priority = priority
            track.Looped = true
            return track
        end
        return nil
    end
    local idleTrack = loadTrack("507766388", Enum.AnimationPriority.Idle)
    local walkTrack = loadTrack("507777826", Enum.AnimationPriority.Movement)
    local runTrack = loadTrack("507767714", Enum.AnimationPriority.Movement)
    local jumpTrack = loadTrack("507765000", Enum.AnimationPriority.Movement)
    if jumpTrack then jumpTrack.Looped = false end
    local fallTrack = loadTrack("507767968", Enum.AnimationPriority.Movement)
    local weaponReadyTrack = loadTrack("507768375", Enum.AnimationPriority.Action)
    local airborne = false
    local function setLocomotion(speed)
        if airborne then return end
        local desired = speed > 8 and runTrack or (speed > 0.5 and walkTrack or idleTrack)
        for _, track in {idleTrack, walkTrack, runTrack} do
            if track and track ~= desired and track.IsPlaying then track:Stop(0.22) end
        end
        if desired and not desired.IsPlaying then desired:Play(0.22) end
        if desired then desired:AdjustSpeed(math.clamp(speed / (desired == runTrack and 13 or 8), 0.75, 1.35)) end
    end
    if idleTrack then idleTrack:Play(0.2) end
    humanoid.Running:Connect(setLocomotion)
    humanoid.StateChanged:Connect(function(_, newState)
        if newState == Enum.HumanoidStateType.Jumping then
            airborne = true
            if idleTrack then idleTrack:Stop(0.12) end
            if walkTrack then walkTrack:Stop(0.12) end
            if runTrack then runTrack:Stop(0.12) end
            if jumpTrack then jumpTrack:Play(0.08) end
        elseif newState == Enum.HumanoidStateType.Freefall then
            airborne = true
            if jumpTrack and jumpTrack.IsPlaying then jumpTrack:Stop(0.12) end
            if fallTrack then fallTrack:Play(0.12) end
        elseif newState == Enum.HumanoidStateType.Landed or newState == Enum.HumanoidStateType.Running then
            airborne = false
            if jumpTrack and jumpTrack.IsPlaying then jumpTrack:Stop(0.12) end
            if fallTrack and fallTrack.IsPlaying then fallTrack:Stop(0.12) end
            setLocomotion(humanoid.MoveDirection.Magnitude * humanoid.WalkSpeed)
        end
    end)
    local function setWeaponReady(ready)
        if not weaponReadyTrack then return end
        if ready and not weaponReadyTrack.IsPlaying then
            weaponReadyTrack:Play(0.18, 0.65, 1)
        elseif not ready and weaponReadyTrack.IsPlaying then
            weaponReadyTrack:Stop(0.2)
        end
    end

    local color = TEAM_COLORS[team]
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "TeamMarker"
    local isPlayerFriendly = team == workspace:GetAttribute("OMW_PlayerTeam")
    billboard.Size = isPlayerFriendly and UDim2.fromOffset(26, 26) or UDim2.fromOffset(100, 22)
    billboard.StudsOffset = Vector3.new(0, 4.2, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 220
    billboard.Parent = root
    local text = Instance.new("TextLabel")
    text.Size = UDim2.fromScale(1, 1)
    text.BackgroundTransparency = 1
    text.Text = isPlayerFriendly and "●" or "HOSTILE"
    text.TextColor3 = isPlayerFriendly and Color3.fromRGB(45, 145, 255) or Color3.fromRGB(205, 65, 55)
    text.TextStrokeTransparency = 0.25
    text.Font = Enum.Font.GothamBlack
    text.TextSize = isPlayerFriendly and 20 or 12
    text.Parent = billboard

    CollectionService:AddTag(model, "OMW_AI")
    local squadId = team .. "_Squad_" .. math.ceil(index / AIConfig.SquadSize)
    local role = ROLES[((index - 1) % #ROLES) + 1]
    local roleColor = Color3.fromRGB(187, 194, 174)
    if role == "Medic" then
        addGear(model, "LeftUpperArm", "MedicPatch", Vector3.new(0.14, 0.36, 0.38), Color3.fromRGB(160, 47, 42), Vector3.new(-0.44, -0.04, -0.02))
        addGear(model, "LeftUpperArm", "MedicCrossVertical", Vector3.new(0.06, 0.24, 0.045), roleColor, Vector3.new(-0.52, -0.04, -0.045))
        addGear(model, "LeftUpperArm", "MedicCrossHorizontal", Vector3.new(0.06, 0.06, 0.18), roleColor, Vector3.new(-0.52, -0.04, -0.045))
    elseif role == "Engineer" then
        addGear(model, "LowerTorso", "EngineerToolRoll", Vector3.new(0.58, 0.28, 0.38), Color3.fromRGB(119, 91, 55), Vector3.new(-0.82, -0.26, 0.05))
        addGear(model, "UpperTorso", "EngineerUtilityTool", Vector3.new(0.12, 0.5, 0.12), Color3.fromRGB(35, 40, 37), Vector3.new(0.83, -0.35, -0.4))
    elseif role == "Support" then
        addGear(model, "UpperTorso", "SupportAmmoPouch", Vector3.new(0.55, 0.52, 0.4), Color3.fromRGB(79, 85, 66), Vector3.new(0.82, -0.28, -0.48))
        addGear(model, "UpperTorso", "RadioAntenna", Vector3.new(0.055, 1.25, 0.055), Color3.fromRGB(27, 33, 30), Vector3.new(0.66, 0.68, 0.35))
    elseif role == "Recon" then
        addGear(model, "Head", "ReconWrap", Vector3.new(1.8, 0.18, 1.8), Color3.fromRGB(75, 88, 67), Vector3.new(0, 0.4, 0), Enum.PartType.Ball)
        addGear(model, "UpperTorso", "ReconOpticsPouch", Vector3.new(0.48, 0.42, 0.32), Color3.fromRGB(58, 68, 54), Vector3.new(0.78, 0.12, -0.45))
    end
    local personality = PERSONALITIES[((index - 1) % #PERSONALITIES) + 1]
    model:SetAttribute("SquadId", squadId)
    model:SetAttribute("Role", role)
    model:SetAttribute("AIPersonality", personality.Name)
    model:SetAttribute("SquadLeader", index % AIConfig.SquadSize == 1)
    local agent = {Model = model, Humanoid = humanoid, Team = team, Role = role, Personality = personality, SquadId = squadId, Index = index, LastAttack = 0, LastGoal = nil, Command = "Default", CommandPosition = nil, SetWeaponReady = setWeaponReady}
    squads[squadId] = squads[squadId] or {Team = team, Members = {}, Target = nil, TargetExpires = 0}
    table.insert(squads[squadId].Members, agent)
    table.insert(agents, agent)
    humanoid.Died:Connect(function()
        if agent.PathConnection then agent.PathConnection:Disconnect() end
        if agent.PathBlockedConnection then agent.PathBlockedConnection:Disconnect() end
        if idleTrack then idleTrack:Stop(0.1) end
        if walkTrack then walkTrack:Stop(0.1) end
        if runTrack then runTrack:Stop(0.1) end
        if jumpTrack then jumpTrack:Stop(0.1) end
        if fallTrack then fallTrack:Stop(0.1) end
        if weaponReadyTrack then weaponReadyTrack:Stop(0.1) end
        local squad = squads[squadId]
        if squad then
            local memberIndex = table.find(squad.Members, agent)
            if memberIndex then table.remove(squad.Members, memberIndex) end
            if squad.Target == humanoid then squad.Target = nil squad.TargetExpires = 0 end
        end
        for agentIndex, entry in agents do
            if entry == agent then
                table.remove(agents, agentIndex)
                break
            end
        end
        task.delay(8, function()
            if active and model.Parent then
                local position = spawnPosition
                model:Destroy()
                createSoldier(team, index, position)
            end
        end)
    end)
    return model
end

local function getSpawn(team)
    local baseFolder = workspace:FindFirstChild("OMW_ActiveMap")
    local bases = baseFolder and baseFolder:FindFirstChild("MilitaryBases")
    local base = bases and bases:FindFirstChild(team .. "MilitaryBase")
    local apron = base and base:FindFirstChild("BaseApron")
    local origin = apron and apron.Position or (team == "Friendly" and Vector3.new(-210, 0, -210) or Vector3.new(210, 0, 210))
    local angle = random:NextNumber(0, math.pi * 2)
    local radius = random:NextNumber(AIConfig.SpawnRadiusMin, AIConfig.SpawnRadiusMax)
    return origin + Vector3.new(math.cos(angle) * radius, 3, math.sin(angle) * radius)
end

local function canPerceiveTarget(agent, targetModel, targetRoot)
    local root = agent.Model.PrimaryPart
    if not root or not targetModel or not targetRoot then return false end
    local origin = root.Position + Vector3.new(0, 1.4, 0)
    local destination = targetRoot.Position + Vector3.new(0, 1.1, 0)
    local offset = destination - origin
    if offset.Magnitude <= 0.1 then return true end

    local direction = offset.Unit
    local facing = root.CFrame.LookVector
    local minimumDot = math.cos(math.rad(150))
    if facing:Dot(direction) < minimumDot then return false end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {agent.Model}
    local hit = workspace:Raycast(origin, offset, params)
    return hit ~= nil and hit.Instance:IsDescendantOf(targetModel)
end

local function findTarget(agent)
    local best, bestDistance
    local origin = agent.Model.PrimaryPart.Position
    local roleRange = agent.Role == "Recon" and AIConfig.ReconDetectionMultiplier or 1
    local personalityRange = agent.Personality and agent.Personality.DetectionMultiplier or 1
    local detectionRange = AIConfig.DetectionRange * roleRange * personalityRange * (workspace:GetAttribute("OMW_AIDetectionScale") or 1)
    for _, other in agents do
        if other.Team ~= agent.Team and other.Humanoid.Health > 0 and other.Model.Parent and other.Model.PrimaryPart then
            local distance = (other.Model.PrimaryPart.Position - origin).Magnitude
            if distance <= detectionRange and (not bestDistance or distance < bestDistance)
                and canPerceiveTarget(agent, other.Model, other.Model.PrimaryPart) then
                best, bestDistance = other.Humanoid, distance
            end
        end
    end
    for _, player in Players:GetPlayers() do
        if player:GetAttribute("InMatch") == true and player:GetAttribute("Team") ~= agent.Team then
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if humanoid and humanoid.Health > 0 and root then
                local distance = (root.Position - origin).Magnitude
                if distance <= detectionRange and (not bestDistance or distance < bestDistance)
                    and canPerceiveTarget(agent, character, root) then
                    best, bestDistance = humanoid, distance
                end
            end
        end
    end
    return best, bestDistance
end

local function moveToward(agent, destination)
    local root = agent.Model.PrimaryPart
    local humanoid = agent.Humanoid
    if not root or not humanoid or humanoid.Health <= 0 then return end
    local navigationRevision = workspace:GetAttribute("OMW_NavigationRevision") or 0
    local destinationChanged = not agent.LastGoal or (agent.LastGoal - destination).Magnitude >= AIConfig.RepathDistance
    local navigationChanged = agent.LastNavigationRevision ~= navigationRevision
    if agent.LastNavigationRevision ~= nil and navigationChanged then
        navigationRefreshCount += 1
        workspace:SetAttribute("OMW_AINavigationRefreshCount", navigationRefreshCount)
        workspace:SetAttribute("OMW_AILastNavigationRevision", navigationRevision)
    end
    if not destinationChanged and not navigationChanged and agent.PathWaypoints then
        local waypoint = agent.PathWaypoints[agent.PathIndex]
        if waypoint and (root.Position - waypoint.Position).Magnitude <= 5 then
            agent.PathIndex += 1
            waypoint = agent.PathWaypoints[agent.PathIndex]
            if waypoint then
                if waypoint.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
                humanoid:MoveTo(waypoint.Position)
            end
        end
        return
    end

    agent.LastGoal = destination
    agent.LastNavigationRevision = navigationRevision
    agent.PathWaypoints = nil
    agent.PathIndex = nil
    if agent.PathConnection then
        agent.PathConnection:Disconnect()
        agent.PathConnection = nil
    end
    if agent.PathBlockedConnection then
        agent.PathBlockedConnection:Disconnect()
        agent.PathBlockedConnection = nil
    end
    agent.PathToken = (agent.PathToken or 0) + 1
    local token = agent.PathToken

    local path = PathfindingService:CreatePath({
        AgentRadius = 2,
        AgentHeight = 5,
        AgentCanJump = true,
        WaypointSpacing = 10,
    })
    local ok = pcall(function() path:ComputeAsync(root.Position, destination) end)
    if ok and path.Status == Enum.PathStatus.Success then
        local waypoints = path:GetWaypoints()
        if #waypoints >= 2 then
            agent.PathWaypoints = waypoints
            agent.PathIndex = 2
            local function moveToCurrentWaypoint()
                if agent.PathToken ~= token or not agent.Model.Parent or humanoid.Health <= 0 then return end
                local waypoint = agent.PathWaypoints and agent.PathWaypoints[agent.PathIndex]
                if not waypoint then
                    agent.PathWaypoints = nil
                    agent.PathIndex = nil
                    return
                end
                if waypoint.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
                humanoid:MoveTo(waypoint.Position)
            end
            agent.PathConnection = humanoid.MoveToFinished:Connect(function(reached)
                if agent.PathToken ~= token or not reached then
                    if agent.PathToken == token then agent.LastGoal = nil end
                    return
                end
                agent.PathIndex += 1
                moveToCurrentWaypoint()
            end)
            agent.PathBlockedConnection = path.Blocked:Connect(function(blockedIndex)
                if agent.PathToken == token and agent.PathIndex and blockedIndex >= agent.PathIndex then
                    agent.LastGoal = nil
                    if agent.PathBlockedConnection then
                        agent.PathBlockedConnection:Disconnect()
                        agent.PathBlockedConnection = nil
                    end
                end
            end)
            moveToCurrentWaypoint()
            return
        end
    end
    humanoid:MoveTo(destination)
end

local function supportNearby(agent, player)
    local root = agent.Model.PrimaryPart
    if not root then return false end
    if agent.Role == "Medic" then
        local best, bestDistance
        for _, ally in agents do
            if ally.Team == agent.Team and ally ~= agent and ally.Humanoid.Health > 0 and ally.Model.Parent and ally.Model.PrimaryPart then
                local distance = (ally.Model.PrimaryPart.Position - root.Position).Magnitude
                if distance <= AIConfig.MedicRange and ally.Humanoid.Health < ally.Humanoid.MaxHealth and (not bestDistance or distance < bestDistance) then
                    best, bestDistance = ally, distance
                end
            end
        end
        if best then
            if bestDistance > 6 then
                moveToward(agent, best.Model.PrimaryPart.Position)
            else
                best.Humanoid.Health = math.min(best.Humanoid.MaxHealth, best.Humanoid.Health + AIConfig.MedicHealAmount)
            end
            return true
        end
    elseif agent.Role == "Engineer" then
        local vehiclePosition, distance = VehicleService.FindDamagedVehicle(agent.Team, root.Position, AIConfig.EngineerRange)
        if vehiclePosition then
            if distance > 7 then
                moveToward(agent, vehiclePosition)
            else
                VehicleService.RepairNearby(agent.Team, root.Position, 12, AIConfig.EngineerRepairAmount)
            end
            return true
        end
    elseif agent.Role == "Support" and player:GetAttribute("Team") == agent.Team and player.Character then
        local playerRoot = player.Character:FindFirstChild("HumanoidRootPart")
        if playerRoot then
            local distance = (playerRoot.Position - root.Position).Magnitude
            local state = WeaponService.GetState(player)
            local weaponConfig = WeaponService.GetEffectiveStats(player)
            if state and weaponConfig and state.reserve < weaponConfig.Reserve * AIConfig.SupportResupplyFraction
                and os.clock() - (agent.LastResupplyAt or 0) >= AIConfig.SupportResupplyCooldown then
                if distance > 8 then
                    moveToward(agent, playerRoot.Position)
                else
                    agent.LastResupplyAt = os.clock()
                    WeaponService.AddReserveAmmo(player, math.max(10, math.floor(weaponConfig.Reserve * 0.5)))
                    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                    local weaponStateRemote = remotes and remotes:FindFirstChild("WeaponState")
                    if weaponStateRemote then weaponStateRemote:FireClient(player, "State", WeaponService.GetState(player)) end
                    RadioService.Send(player, "SUPPORT", "Support soldier delivered ammunition.")
                end
                return true
            end
        end
    end
    return false
end

local function findCoverPosition(agent, targetRoot)
    local root = agent.Model.PrimaryPart
    if not root then return nil end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {agent.Model, targetRoot.Parent}
    local bestPosition, bestDistance
    for sample = 1, 8 do
        local angle = (sample / 8) * math.pi * 2
        local candidate = root.Position + Vector3.new(math.cos(angle) * 9, 0, math.sin(angle) * 9)
        local origin = candidate + Vector3.new(0, 1.5, 0)
        local direction = targetRoot.Position + Vector3.new(0, 1.2, 0) - origin
        local hit = workspace:Raycast(origin, direction, params)
        if hit and hit.Instance.CanCollide then
            local distance = (candidate - root.Position).Magnitude
            if not bestDistance or distance < bestDistance then
                bestPosition, bestDistance = candidate, distance
            end
        end
    end
    return bestPosition
end

local function updateCommanderOrders()
    local objectiveFolder = workspace:FindFirstChild("OMW_MatchObjectives")
    if not objectiveFolder then return end

    local objectives = {}
    for _, zone in objectiveFolder:GetChildren() do
        if zone:IsA("BasePart") and zone:GetAttribute("Active") == true then
            table.insert(objectives, {
                Part = zone,
                Position = zone.Position,
                Owner = zone:GetAttribute("Owner") or "Neutral",
                Name = zone.Name,
            })
        end
    end
    if #objectives == 0 then return end

    for _, team in {"Friendly", "Enemy"} do
        local assignedCounts = {}
        local teamSquads = {}
        for squadId, squad in squads do
            if squad.Team == team then
                table.insert(teamSquads, {Id = squadId, Squad = squad})
            end
        end
        table.sort(teamSquads, function(a, b) return a.Id < b.Id end)

        for _, entry in teamSquads do
            local squad = entry.Squad
            local center = Vector3.zero
            local aliveCount = 0
            for _, member in squad.Members do
                if member.Humanoid.Health > 0 and member.Model.Parent and member.Model.PrimaryPart then
                    center += member.Model.PrimaryPart.Position
                    aliveCount += 1
                end
            end
            if aliveCount > 0 then
                center /= aliveCount
                local chosen, chosenScore
                for _, objective in objectives do
                    local assigned = assignedCounts[objective.Name] or 0
                    local ownershipPenalty = objective.Owner == team and 115 or 0
                    local score = (objective.Position - center).Magnitude + assigned * 95 + ownershipPenalty
                    if not chosenScore or score < chosenScore then
                        chosen, chosenScore = objective, score
                    end
                end
                if chosen then
                    local previousObjective = squad.StrategicObjective
                    squad.StrategicObjective = chosen.Name
                    squad.StrategicPosition = chosen.Position
                    squad.StrategicOrder = chosen.Owner == team and "Defend" or "Attack"
                    assignedCounts[chosen.Name] = (assignedCounts[chosen.Name] or 0) + 1

                    if team == "Friendly" and previousObjective ~= chosen.Name then
                        local player = Players:GetPlayers()[1]
                        if player and player:GetAttribute("InMatch") == true then
                            RadioService.Send(player, "COMMAND",
                                "Squad " .. tostring(entry.Id) .. " ordered to " ..
                                string.lower(squad.StrategicOrder) .. " " .. string.gsub(chosen.Name, "^Objective_", "") .. ".")
                        end
                    end
                end
            end
        end
    end
end

local function spawnAIFireEffects(agent, targetPosition)
    local model = agent.Model
    local hand = model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm")
    local root = model.PrimaryPart
    local muzzle = hand and hand:IsA("BasePart") and (hand.Position + hand.CFrame.LookVector * 1.1)
        or (root and root.Position + Vector3.new(0, 1.5, 0))
    if not muzzle then return end

    local destination = targetPosition + Vector3.new(0, 1.1, 0)
    local distance = (destination - muzzle).Magnitude
    if distance < 1 then return end

    local tracer = Instance.new("Part")
    tracer.Name = "OMW_AITracer"
    tracer.Anchored = true
    tracer.CanCollide = false
    tracer.CanTouch = false
    tracer.CanQuery = false
    tracer.CastShadow = false
    tracer.Material = Enum.Material.Neon
    tracer.Color = TEAM_COLORS[agent.Team] or Color3.fromRGB(255, 190, 95)
    tracer.Transparency = 0.16
    tracer.Size = Vector3.new(0.045, 0.045, distance)
    tracer.CFrame = CFrame.lookAt((muzzle + destination) * 0.5, destination)
    tracer.Parent = workspace
    Debris:AddItem(tracer, 0.075)

    local flash = Instance.new("Part")
    flash.Name = "OMW_AIMuzzleFlash"
    flash.Shape = Enum.PartType.Ball
    flash.Size = Vector3.new(0.22, 0.22, 0.22)
    flash.Anchored = true
    flash.CanCollide = false
    flash.CanTouch = false
    flash.CanQuery = false
    flash.CastShadow = false
    flash.Material = Enum.Material.Neon
    flash.Color = Color3.fromRGB(255, 205, 112)
    flash.CFrame = CFrame.new(muzzle)
    flash.Parent = workspace
    Debris:AddItem(flash, 0.045)
end

local function think(agent, player)
    local model, humanoid = agent.Model, agent.Humanoid
    if not model.Parent or humanoid.Health <= 0 or not model.PrimaryPart then return end
    local squad = squads[agent.SquadId]
    local target, distance = findTarget(agent)
    if target and squad then
        if agent.Team == player:GetAttribute("Team") and os.clock() - (squad.LastRadioAt or 0) > 25 then
            squad.LastRadioAt = os.clock()
            RadioService.Send(player, "SQUAD", "Enemy contact reported by " .. tostring(agent.Model.Name) .. ".")
        end
        squad.Target = target
        squad.TargetExpires = os.clock() + AIConfig.SharedTargetDuration
    elseif squad and squad.TargetExpires > os.clock() and squad.Target and squad.Target.Health > 0 then
        target = squad.Target
        local targetRoot = target.Parent and target.Parent:FindFirstChild("HumanoidRootPart")
        distance = targetRoot and (targetRoot.Position - model.PrimaryPart.Position).Magnitude or nil
    end
    if not target and agent.SetWeaponReady then agent.SetWeaponReady(false) end
    local roleSupporting = supportNearby(agent, player)
    if roleSupporting then
        if agent.SetWeaponReady then agent.SetWeaponReady(false) end
        return
    end
    local personality = agent.Personality or PERSONALITIES[1]
    local healthRatio = humanoid.MaxHealth > 0 and humanoid.Health / humanoid.MaxHealth or 1
    if agent.Command == "Default" and healthRatio <= personality.RetreatHealth then
        local objectiveFolder = workspace:FindFirstChild("OMW_MatchObjectives")
        local fallbackPosition, fallbackDistance
        if objectiveFolder then
            for _, zone in objectiveFolder:GetChildren() do
                if zone:IsA("BasePart") and zone:GetAttribute("Active") == true and zone:GetAttribute("Owner") == agent.Team then
                    local candidateDistance = (zone.Position - model.PrimaryPart.Position).Magnitude
                    if not fallbackDistance or candidateDistance < fallbackDistance then
                        fallbackPosition, fallbackDistance = zone.Position, candidateDistance
                    end
                end
            end
        end
        fallbackPosition = fallbackPosition or getSpawn(agent.Team)
        moveToward(agent, fallbackPosition)
        if not target or not distance or distance > AIConfig.AttackRange * 0.65 then return end
    end
    if agent.Command == "Hold" and agent.CommandPosition then
        if (model.PrimaryPart.Position - agent.CommandPosition).Magnitude > 7 then moveToward(agent, agent.CommandPosition) end
        if not target then return end
    elseif agent.Command == "Defend" and agent.CommandPosition and (model.PrimaryPart.Position - agent.CommandPosition).Magnitude > 14 then
        moveToward(agent, agent.CommandPosition)
        if not target then return end
    elseif agent.Command == "Move" and agent.CommandPosition then
        if (model.PrimaryPart.Position - agent.CommandPosition).Magnitude > 8 then
            moveToward(agent, agent.CommandPosition)
        else
            agent.Command = "Hold"
        end
        if not target then return end
    elseif agent.Command == "Attack" then
        if not target then
            local objectiveFolder = workspace:FindFirstChild("OMW_MatchObjectives")
            local nearestPosition, nearestDistance
            if objectiveFolder then
                for _, zone in objectiveFolder:GetChildren() do
                    if zone:IsA("BasePart") and zone:GetAttribute("Active") == true and zone:GetAttribute("Owner") ~= agent.Team then
                        local objectiveDistance = (zone.Position - model.PrimaryPart.Position).Magnitude
                        if not nearestDistance or objectiveDistance < nearestDistance then
                            nearestPosition, nearestDistance = zone.Position, objectiveDistance
                        end
                    end
                end
            end
            if nearestPosition then moveToward(agent, nearestPosition) end
            return
        end
    elseif agent.Command == "Follow" or agent.Command == "Regroup" or agent.Command == "Support" or agent.Command == "Protect" then
        local playerRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if playerRoot then
            local angle = (agent.Index or 1) * 2.399963
            local radius = agent.Command == "Regroup" and 5 or (agent.Command == "Protect" and 9 or 13)
            local slot = playerRoot.Position + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
            if (model.PrimaryPart.Position - slot).Magnitude > 7 then
                moveToward(agent, slot)
            end
        end
        if not target then return end
    end
    if target and distance then
        local targetModel = target.Parent
        local targetRoot = targetModel and targetModel:FindFirstChild("HumanoidRootPart")
        if targetRoot then
            local attackRange = AIConfig.AttackRange * (personality.AttackRangeMultiplier or 1)
            if distance > attackRange then
                if agent.SetWeaponReady then agent.SetWeaponReady(false) end
                moveToward(agent, targetRoot.Position)
            else
                local origin = model.PrimaryPart.Position + Vector3.new(0, 1.4, 0)
                local destination = targetRoot.Position + Vector3.new(0, 1, 0)
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances = {model}
                local hit = workspace:Raycast(origin, destination - origin, params)
                local hasLineOfSight = hit ~= nil and hit.Instance:IsDescendantOf(targetModel)
                local currentPivot = model:GetPivot()
                local desiredFacing = CFrame.lookAt(currentPivot.Position, Vector3.new(targetRoot.Position.X, currentPivot.Position.Y, targetRoot.Position.Z))
                model:PivotTo(currentPivot:Lerp(desiredFacing, 0.42))
                local now = os.clock()
                local damageScale = workspace:GetAttribute("OMW_AIDamageScale") or 1
                local attackInterval = AIConfig.AttackInterval * (personality.AttackIntervalMultiplier or 1)
                if agent.SetWeaponReady then agent.SetWeaponReady(hasLineOfSight) end
                if hasLineOfSight and now - (agent.LastManeuverAt or 0) >= random:NextNumber(2.8, 4.8) then
                    agent.LastManeuverAt = now
                    local toTarget = (targetRoot.Position - model.PrimaryPart.Position).Unit
                    local lateral = Vector3.new(-toTarget.Z, 0, toTarget.X)
                    local maneuverChance = personality.Name == "Aggressive" and 0.48 or (personality.CoverPreference or 0.6) * 0.22
                    if random:NextNumber() < maneuverChance then
                        local directionSign = random:NextNumber() < 0.5 and -1 or 1
                        moveToward(agent, model.PrimaryPart.Position + lateral * directionSign * random:NextNumber(5, 9))
                    end
                end
                if hasLineOfSight and now - agent.LastAttack >= attackInterval then
                    agent.LastAttack = now
                    spawnAIFireEffects(agent, targetRoot.Position)
                    local healthBefore = target.Health
                    target:TakeDamage(AIConfig.AttackDamage * damageScale * (agent.Role == "Support" and AIConfig.SupportDamageMultiplier or 1))
                    if healthBefore > 0 and target.Health <= 0 then
                        MatchService.RecordKill(agent.Team)
                    end
                elseif not hasLineOfSight then
                    local coverPosition = findCoverPosition(agent, targetRoot)
                    if coverPosition and random:NextNumber() <= (personality.CoverPreference or 0.7) then
                        moveToward(agent, coverPosition)
                    elseif personality.Name == "Aggressive" then
                        local direction = (targetRoot.Position - model.PrimaryPart.Position).Unit
                        local flankOffset = Vector3.new(-direction.Z, 0, direction.X) * 14
                        moveToward(agent, targetRoot.Position + flankOffset)
                    end
                end
            end
        end
    elseif workspace:GetAttribute("OMW_MatchActive") == true then
        if not target and agent.SetWeaponReady then agent.SetWeaponReady(false) end
        local objectivePosition = squad and squad.StrategicPosition
        if typeof(objectivePosition) ~= "Vector3" then
            local objectiveFolder = workspace:FindFirstChild("OMW_MatchObjectives")
            local nearestDistance
            if objectiveFolder then
                for _, zone in objectiveFolder:GetChildren() do
                    if zone:IsA("BasePart") and zone:GetAttribute("Active") == true and zone:GetAttribute("Owner") ~= agent.Team then
                        local distanceToZone = (zone.Position - model.PrimaryPart.Position).Magnitude
                        if not nearestDistance or distanceToZone < nearestDistance then
                            objectivePosition = zone.Position
                            nearestDistance = distanceToZone
                        end
                    end
                end
            end
        end
        objectivePosition = objectivePosition or workspace:GetAttribute("OMW_ObjectivePosition")
        if typeof(objectivePosition) == "Vector3" then
            moveToward(agent, objectivePosition)
        end
    elseif agent.Team == "Friendly" and player.Character and (agent.Command == "Default" or agent.Command == "Follow" or agent.Command == "Regroup" or agent.Command == "Support" or agent.Command == "Protect" or agent.Command == "Attack") then
        local root = player.Character:FindFirstChild("HumanoidRootPart")
        if root then
            local offset = Vector3.new(random:NextNumber(-AIConfig.FollowDistance, AIConfig.FollowDistance), 0, random:NextNumber(-AIConfig.FollowDistance, AIConfig.FollowDistance))
            if (root.Position - model.PrimaryPart.Position).Magnitude > AIConfig.FollowDistance * 1.8 then
                moveToward(agent, root.Position + offset)
            end
        end
    else
        local spawn = getSpawn(agent.Team)
        if (spawn - model.PrimaryPart.Position).Magnitude > 90 then moveToward(agent, spawn) end
    end
end

local function runDiagnostics()
    local friendly, enemy, invalid, leaderCount = 0, 0, 0, 0
    local validRoles = {Assault = true, Medic = true, Engineer = true, Support = true, Recon = true}
    local validPersonalities = {
        Aggressive = true,
        Defensive = true,
        Cautious = true,
        Supportive = true,
        ObjectiveFocused = true,
        Recon = true,
    }
    local squadLeaders = {}

    for _, agent in agents do
        if agent.Team == "Friendly" then
            friendly += 1
        elseif agent.Team == "Enemy" then
            enemy += 1
        else
            invalid += 1
        end

        if not agent.Model.Parent or agent.Model.Parent ~= npcFolder
            or not agent.Model.PrimaryPart or agent.Humanoid.Parent ~= agent.Model
            or agent.Humanoid.Health <= 0 then
            invalid += 1
        end
        if not validRoles[agent.Role] or not validPersonalities[agent.Personality and agent.Personality.Name]
            or agent.Model:GetAttribute("Role") ~= agent.Role
            or agent.Model:GetAttribute("AIPersonality") ~= (agent.Personality and agent.Personality.Name) then
            invalid += 1
        end

        local squad = squads[agent.SquadId]
        if not squad or not table.find(squad.Members, agent) or squad.Team ~= agent.Team then
            invalid += 1
        end
        if agent.Model:GetAttribute("SquadLeader") == true then
            leaderCount += 1
            squadLeaders[agent.SquadId] = (squadLeaders[agent.SquadId] or 0) + 1
        end
    end

    local squadCount = 0
    for squadId, squad in squads do
        squadCount += 1
        if #squad.Members == 0 or squadLeaders[squadId] ~= 1 then
            invalid += 1
        end
    end

    local total = friendly + enemy
    local passed = friendly == AIConfig.FriendlyCount
        and enemy == AIConfig.EnemyCount
        and total == AIConfig.FriendlyCount + AIConfig.EnemyCount
        and leaderCount == squadCount
        and invalid == 0

    workspace:SetAttribute("OMW_AIDiagnosticPassed", passed)
    workspace:SetAttribute("OMW_AIFriendlyCount", friendly)
    workspace:SetAttribute("OMW_AIEnemyCount", enemy)
    workspace:SetAttribute("OMW_AITotalCount", total)
    workspace:SetAttribute("OMW_AISquadCount", squadCount)
    workspace:SetAttribute("OMW_AILeaderCount", leaderCount)
    workspace:SetAttribute("OMW_AIInvalidCount", invalid)
    print(string.format(
        "[OMW AI QA] %s | friendly=%d enemy=%d total=%d squads=%d leaders=%d invalid=%d",
        passed and "PASS" or "FAIL", friendly, enemy, total, squadCount, leaderCount, invalid
    ))
    return passed
end

function AIService.StartMatch(player)
    if not AIConfig.Enabled or active then return end
    active = true
    matchGeneration += 1
    local thisGeneration = matchGeneration
    local old = workspace:FindFirstChild("OMW_AI")
    if old then old:Destroy() end
    npcFolder = Instance.new("Folder")
    npcFolder.Name = "OMW_AI"
    npcFolder.Parent = workspace
    table.clear(agents)
    table.clear(squads)

    local playerTeam = player:GetAttribute("Team")
    workspace:SetAttribute("OMW_PlayerTeam", playerTeam)
    local friendlyCount = AIConfig.FriendlyCount
    workspace:SetAttribute("OMW_AIDifficulty", "Normal")
    workspace:SetAttribute("OMW_AISpawning", true)
    workspace:SetAttribute("OMW_AISpawnedCount", 0)
    workspace:SetAttribute("OMW_AITargetCount", friendlyCount + AIConfig.EnemyCount)
    navigationRefreshCount = 0
    workspace:SetAttribute("OMW_AINavigationRefreshCount", 0)
    workspace:SetAttribute("OMW_AILastNavigationRevision", workspace:GetAttribute("OMW_NavigationRevision") or 0)
    workspace:SetAttribute("OMW_AIDamageScale", 1)
    workspace:SetAttribute("OMW_AIDetectionScale", 1)
    local enemyCount = AIConfig.EnemyCount

    -- Build the squad in small batches so deploying the player and rendering the
    -- battlefield are not blocked by 99 NPC rigs being created in one server frame.
    task.spawn(function()
        local created = 0
        for index = 1, friendlyCount do
            if not active or matchGeneration ~= thisGeneration or player.Parent ~= Players then return end
            if createSoldier("Friendly", index, getSpawn("Friendly")) then created += 1 end
            if index % 3 == 0 then
                workspace:SetAttribute("OMW_AISpawnedCount", created)
                task.wait()
            end
        end
        for index = 1, enemyCount do
            if not active or matchGeneration ~= thisGeneration or player.Parent ~= Players then return end
            if createSoldier("Enemy", index, getSpawn("Enemy")) then created += 1 end
            if index % 3 == 0 then
                workspace:SetAttribute("OMW_AISpawnedCount", created)
                task.wait()
            end
        end
        if not active or matchGeneration ~= thisGeneration then return end
        workspace:SetAttribute("OMW_AISpawnedCount", created)
        workspace:SetAttribute("OMW_AISpawning", false)
        runDiagnostics()
    end)

    local lastAdaptiveUpdate = 0
    lastCommanderUpdate = 0
    task.spawn(function()
        while active and matchGeneration == thisGeneration and player.Parent == Players and player:GetAttribute("InMatch") == true do
            if os.clock() - lastCommanderUpdate >= 12 then
                updateCommanderOrders()
                lastCommanderUpdate = os.clock()
            end
            local cycleStarted = os.clock()
            for index, agent in agents do
                think(agent, player)
                if index % 10 == 0 then task.wait(0.01) end
            end
            workspace:SetAttribute("OMW_AIThinkCycleSeconds", os.clock() - cycleStarted)
            if workspace:GetAttribute("OMW_AIDifficulty") == "Adaptive" and os.clock() - lastAdaptiveUpdate >= 20 then
                lastAdaptiveUpdate = os.clock()
                local character = player.Character
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                local healthRatio = humanoid and humanoid.MaxHealth > 0 and humanoid.Health / humanoid.MaxHealth or 1
                local snapshot = MatchService.GetSnapshot()
                local ownScore, opposingScore = 0, 0
                if snapshot then
                    if playerTeam == "Friendly" then
                        ownScore, opposingScore = snapshot.FriendlyScore, snapshot.EnemyScore
                    else
                        ownScore, opposingScore = snapshot.EnemyScore, snapshot.FriendlyScore
                    end
                end
                local scorePressure = math.clamp((ownScore - opposingScore) / 100, -1, 1)
                local healthPressure = math.clamp((healthRatio - 0.55) / 0.45, -1, 1)
                local performancePressure = math.clamp(healthPressure * 0.65 + scorePressure * 0.35, -1, 1)
                local targetDamageScale = math.clamp(1 + performancePressure * 0.16, 0.84, 1.16)
                local targetDetectionScale = math.clamp(1 + performancePressure * 0.1, 0.9, 1.1)
                local currentDamageScale = workspace:GetAttribute("OMW_AIDamageScale") or 1
                local currentDetectionScale = workspace:GetAttribute("OMW_AIDetectionScale") or 1
                workspace:SetAttribute("OMW_AIDamageScale", currentDamageScale + (targetDamageScale - currentDamageScale) * 0.35)
                workspace:SetAttribute("OMW_AIDetectionScale", currentDetectionScale + (targetDetectionScale - currentDetectionScale) * 0.35)
            end
            task.wait(AIConfig.ThinkInterval)
        end
        if player.Parent ~= Players then
            AIService.Stop()
        end
    end)
end

function AIService.IssueCommand(player, command)
    if not active or player:GetAttribute("InMatch") ~= true then return false end
    local valid = {Follow = true, Hold = true, Defend = true, Attack = true, Regroup = true, Move = true, Support = true, Protect = true, EnterVehicle = true, ExitVehicle = true}
    if not valid[command] then return false end
    if command == "EnterVehicle" then
        VehicleService.AssignAIDrivers(player:GetAttribute("Team"))
        RadioService.Send(player, "COMMAND", "Squad vehicle boarding order issued.")
        return true
    elseif command == "ExitVehicle" then
        VehicleService.ExitAIDrivers(player:GetAttribute("Team"))
        RadioService.Send(player, "COMMAND", "Squad vehicle dismount order issued.")
        return true
    end
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    local position = root.Position
    if command == "Defend" then position = position + root.CFrame.LookVector * 35
    elseif command == "Move" then position = position + root.CFrame.LookVector * 65 end
    for _, agent in agents do
        if agent.Team == player:GetAttribute("Team") and agent.Humanoid.Health > 0 then
            agent.Command = command
            agent.CommandPosition = position
            agent.LastGoal = nil
        end
    end
    local callouts = {
        Follow = "Squad, form up and follow my position.",
        Hold = "Squad, hold your current position.",
        Defend = "Squad, defend the marked forward position.",
        Attack = "Squad, attack the nearest hostile objective.",
        Regroup = "Squad, regroup around my position.",
        Move = "Squad, advance to the designated movement point.",
        Support = "Squad, stay close and provide support.",
        Protect = "Squad, protect my position.",
    }
    RadioService.Send(player, "COMMAND", callouts[command] or "Squad order acknowledged.")
    return true
end

function AIService.SpawnReinforcements(team, requestedCount)
    if not active or (team ~= "Friendly" and team ~= "Enemy") then return 0 end
    local count = math.clamp(math.floor(tonumber(requestedCount) or 0), 0, AIConfig.MaxReinforcements)
    local existing = 0
    for _, agent in agents do
        if agent.Team == team and agent.Humanoid.Health > 0 then existing += 1 end
    end
    local teamLimit = (team == "Friendly" and AIConfig.FriendlyCount or AIConfig.EnemyCount) + AIConfig.MaxReinforcements
    count = math.min(count, math.max(0, teamLimit - existing))
    local spawn = getSpawn(team)
    local created = 0
    for index = 1, count do
        local offset = Vector3.new(random:NextNumber(-24, 24), 0, random:NextNumber(-24, 24))
        if createSoldier(team, #agents + index, spawn + offset) then created += 1 end
    end
    return created
end

function AIService.SetDifficulty(player, difficulty)
    if player:GetAttribute("InMatch") ~= true then return false end
    local allowed = AIConfig.DifficultyProfiles[difficulty]
    if not allowed then return false end
    workspace:SetAttribute("OMW_AIDifficulty", difficulty)
    workspace:SetAttribute("OMW_AIDamageScale", allowed.DamageScale)
    workspace:SetAttribute("OMW_AIDetectionScale", allowed.DetectionScale)
    return true
end

function AIService.Stop()
    active = false
    matchGeneration += 1
    workspace:SetAttribute("OMW_AISpawning", false)
    workspace:SetAttribute("OMW_AISpawnedCount", 0)
    workspace:SetAttribute("OMW_AITargetCount", 0)
    workspace:SetAttribute("OMW_PlayerTeam", nil)
    table.clear(agents)
    table.clear(squads)
    if npcFolder then npcFolder:Destroy() npcFolder = nil end
end

return AIService
