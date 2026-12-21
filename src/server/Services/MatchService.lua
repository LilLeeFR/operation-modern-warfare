local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameModeConfig = require(ReplicatedStorage.Shared.Config.GameModeConfig)
local CountryConfig = require(ReplicatedStorage.Shared.Config.CountryConfig)
local MapConfig = require(ReplicatedStorage.Shared.Config.MapConfig)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local CampaignService = require(script.Parent.CampaignService)

local MatchService = {}
local stateRemote
local current
local objectiveFolder

local endMatch

local POSITIONS = {
    Vector3.new(-105, 1.5, 0),
    Vector3.new(0, 1.5, 0),
    Vector3.new(105, 1.5, 0),
}

local function colorFor(team)
    if team == "Friendly" then return Color3.fromRGB(45, 145, 255) end
    if team == "Enemy" then return Color3.fromRGB(205, 65, 55) end
    return Color3.fromRGB(160, 165, 165)
end

local function factionColorFor(team)
    local countryId = workspace:GetAttribute(team == "Friendly" and "OMW_FriendlyCountry" or "OMW_EnemyCountry")
    local faction = CountryConfig.Countries[countryId]
    return faction and faction.Color or colorFor(team)
end

local function send(kind, data)
    if stateRemote and current and current.Player.Parent == Players then
        stateRemote:FireClient(current.Player, kind, data)
    end
end

local function buildPayload()
    local objectives = {}
    for _, zone in current.Objectives do
        table.insert(objectives, {
            Id = zone.Id,
            Owner = zone.Owner,
            Progress = math.floor(zone.Progress),
            Active = zone.Active,
            Position = zone.Position,
        })
    end
    return {
        Mode = current.ModeId,
        ModeName = GameModeConfig.Modes[current.ModeId].DisplayName,
        Team = current.PlayerTeam,
        FriendlyFactionName = workspace:GetAttribute("OMW_FriendlyFactionName") or "Friendly Forces",
        EnemyFactionName = workspace:GetAttribute("OMW_EnemyFactionName") or "Enemy Forces",
        FriendlyCountry = workspace:GetAttribute("OMW_FriendlyCountry"),
        EnemyCountry = workspace:GetAttribute("OMW_EnemyCountry"),
        MapId = workspace:GetAttribute("OMW_SelectedMap"),
        BasePositions = current.BasePositions,
        FriendlyScore = current.Scores.Friendly,
        EnemyScore = current.Scores.Enemy,
        TimeRemaining = current.TimeRemaining,
        Objectives = objectives,
        Flags = current.Flags and {
            Friendly = current.Flags.Friendly and current.Flags.Friendly.Carrier ~= nil or false,
            Enemy = current.Flags.Enemy and current.Flags.Enemy.Carrier ~= nil or false,
        } or nil,
        BombPlanted = current.BombPlanted,
        BombTimer = current.BombTimer,
        Round = current.Round,
        RoundTime = current.RoundTime,
        BombRole = current.AttackerTeam and (current.PlayerTeam == current.AttackerTeam and "ATTACKER" or "DEFENDER") or nil,
    }
end

local function objectiveColorFor(team)
    if team == "Neutral" then return Color3.fromRGB(160, 165, 165) end
    if current and team == current.PlayerTeam then return Color3.fromRGB(45, 145, 255) end
    return Color3.fromRGB(205, 65, 55)
end

local function updateZoneVisual(zone)
    zone.Part:SetAttribute("Owner", zone.Owner)
    zone.Part:SetAttribute("Active", zone.Active)
    zone.Part:SetAttribute("Progress", zone.Progress)
    zone.Part.Color = objectiveColorFor(zone.Owner)
    zone.Label.Text = zone.Id .. "  |  " .. string.upper(zone.Owner == current.PlayerTeam and "OURS" or (zone.Owner == "Neutral" and "NEUTRAL" or "ENEMY"))
    zone.Label.TextColor3 = objectiveColorFor(zone.Owner)
    zone.Part.Transparency = zone.Active and 0.18 or 0.62
end

local function createObjective(id, position, active)
    local part = Instance.new("Part")
    part.Name = "Objective_" .. id
    part.Size = Vector3.new(22, 0.6, 22)
    part.CFrame = CFrame.new(position)
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.Material = Enum.Material.Neon
    part.Transparency = 0.18
    part.Parent = objectiveFolder

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "ObjectiveMarker"
    billboard.Size = UDim2.fromOffset(150, 34)
    billboard.StudsOffset = Vector3.new(0, 4, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 400
    billboard.Parent = part
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.GothamBlack
    label.TextSize = 15
    label.TextStrokeTransparency = 0.25
    label.Parent = billboard

    local zone = {Id = id, Position = position, Part = part, Label = label, Owner = "Neutral", Progress = 0, Active = active}
    updateZoneVisual(zone)
    return zone
end

local function countNearby(zone)
    local counts = {Friendly = 0, Enemy = 0}
    for _, player in Players:GetPlayers() do
        if player:GetAttribute("InMatch") == true then
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local team = player:GetAttribute("Team")
            if root and humanoid and humanoid.Health > 0 and counts[team] and (root.Position - zone.Position).Magnitude <= 42 then
                counts[team] += 1
            end
        end
    end
    local npcFolder = workspace:FindFirstChild("OMW_AI")
    if npcFolder then
        for _, model in npcFolder:GetChildren() do
            local root = model:FindFirstChild("HumanoidRootPart")
            local humanoid = model:FindFirstChildOfClass("Humanoid")
            local team = model:GetAttribute("Team")
            if root and humanoid and humanoid.Health > 0 and counts[team] and (root.Position - zone.Position).Magnitude <= 42 then
                counts[team] += 1
            end
        end
    end
    return counts.Friendly, counts.Enemy
end

local function updateObjective(zone)
    if not zone.Active then return end
    local friendly, enemy = countNearby(zone)
    local difference = friendly - enemy
    if difference ~= 0 then
        zone.Progress = math.clamp(zone.Progress + difference * 3.5, -100, 100)
        if zone.Progress >= 100 then
            zone.Owner = "Friendly"
        elseif zone.Progress <= -100 then
            zone.Owner = "Enemy"
        elseif zone.Owner == "Friendly" and zone.Progress < 0 then
            zone.Owner = "Neutral"
        elseif zone.Owner == "Enemy" and zone.Progress > 0 then
            zone.Owner = "Neutral"
        end
        updateZoneVisual(zone)
    end
end

local function getBasePositions()
    local positions = {
        Friendly = Vector3.new(-220, 1, -220),
        Enemy = Vector3.new(220, 1, 220),
    }
    local map = workspace:FindFirstChild("OMW_ActiveMap")
    local bases = map and map:FindFirstChild("MilitaryBases")
    if bases then
        for _, team in {"Friendly", "Enemy"} do
            local base = bases:FindFirstChild(team .. "MilitaryBase")
            local apron = base and base:FindFirstChild("BaseApron")
            if apron then positions[team] = apron.Position end
        end
    end
    return positions
end

local function getObjectivePositions(basePositions, count)
    local friendly = basePositions.Friendly
    local enemy = basePositions.Enemy
    local direction = Vector3.new(enemy.X - friendly.X, 0, enemy.Z - friendly.Z)
    if direction.Magnitude < 1 then direction = Vector3.new(1, 0, 0) end
    local perpendicular = Vector3.new(-direction.Unit.Z, 0, direction.Unit.X)
    local positions = {}
    for index = 1, count do
        local fraction = count == 1 and 0.5 or (0.22 + ((index - 1) / (count - 1)) * 0.56)
        local center = friendly:Lerp(enemy, fraction)
        local lateral = count == 3 and (index == 2 and 0 or (index == 1 and -18 or 18)) or 0
        table.insert(positions, Vector3.new(center.X, 1.5, center.Z) + perpendicular * lateral)
    end
    return positions
end

local function resetFlag(flagTeam, carrier)
    if not current or not current.Flags or not current.Flags[flagTeam] then return end
    local flag = current.Flags[flagTeam]
    flag.Carrier = nil
    flag.Prompt.Enabled = true
    for _, part in flag.Model:GetDescendants() do
        if part:IsA("BasePart") then part.Transparency = 0 end
    end
    if carrier then
        current.FlagCarriers[carrier] = nil
        local visual = current.CarrierVisuals[carrier]
        if visual then visual:Destroy() end
        current.CarrierVisuals[carrier] = nil
        carrier:SetAttribute("CarryingFlag", nil)
    end
end

local function createFlag(team, position)
    local model = Instance.new("Model")
    model.Name = team .. "Flag"
    model:SetAttribute("FlagTeam", team)
    local pole = Instance.new("Part")
    pole.Name = "FlagPole"
    pole.Size = Vector3.new(0.35, 7, 0.35)
    pole.CFrame = CFrame.new(position + Vector3.new(0, 3.5, 0))
    pole.Anchored = true
    pole.CanCollide = false
    pole.Material = Enum.Material.Metal
    pole.Color = Color3.fromRGB(165, 170, 175)
    pole.Parent = model
    local banner = Instance.new("Part")
    banner.Name = "FlagBanner"
    banner.Size = Vector3.new(2.6, 1.6, 0.2)
    banner.CFrame = pole.CFrame * CFrame.new(1.35, 2.1, 0)
    banner.Anchored = true
    banner.CanCollide = false
    banner.Material = Enum.Material.Fabric
    banner.Color = factionColorFor(team)
    banner.Parent = model
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Take Enemy Flag"
    prompt.ObjectText = team .. " Flag"
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0.8
    prompt.MaxActivationDistance = 11
    prompt.Parent = banner
    model.PrimaryPart = pole
    model.Parent = objectiveFolder
    local flag = {Team = team, Model = model, Prompt = prompt, Carrier = nil, Position = position}
    prompt.Triggered:Connect(function(player)
        if not current or not current.Active or current.ModeId ~= "CaptureTheFlag" or player:GetAttribute("InMatch") ~= true then return end
        if player:GetAttribute("Team") == team or current.FlagCarriers[player] or flag.Carrier then return end
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        flag.Carrier = player
        current.FlagCarriers[player] = team
        player:SetAttribute("CarryingFlag", team)
        prompt.Enabled = false
        pole.Transparency = 1
        banner.Transparency = 1
        local carried = Instance.new("Part")
        carried.Name = "FlagCarryVisual"
        carried.Size = Vector3.new(1.8, 1.1, 0.18)
        carried.Color = factionColorFor(team)
        carried.Material = Enum.Material.Fabric
        carried.CanCollide = false
        carried.CanTouch = false
        carried.CanQuery = false
        carried.Massless = true
        carried.CFrame = root.CFrame * CFrame.new(0.8, 1.8, 0.5)
        carried.Parent = player.Character
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = root
        weld.Part1 = carried
        weld.Parent = carried
        current.CarrierVisuals[player] = carried
        send("Update", buildPayload())
    end)
    banner.Touched:Connect(function(hit)
        if not current or not current.Active or not flag.Carrier then return end
        local character = hit:FindFirstAncestorOfClass("Model")
        local player = character and Players:GetPlayerFromCharacter(character)
        if player and player:GetAttribute("InMatch") == true and player:GetAttribute("Team") == team then
            resetFlag(team, flag.Carrier)
            send("Update", buildPayload())
        end
    end)
    return flag
end

local function tickFlags()
    for player, flagTeam in current.FlagCarriers do
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local playerTeam = player:GetAttribute("Team")
        if not root or not humanoid or humanoid.Health <= 0 or player:GetAttribute("InMatch") ~= true then
            resetFlag(flagTeam, player)
        else
            local ownBase = current.BasePositions[playerTeam]
            local ownFlag = current.Flags[playerTeam]
            local ownFlagIsHome = ownFlag ~= nil and ownFlag.Carrier == nil
            if ownBase and ownFlagIsHome and (root.Position - ownBase).Magnitude <= 28 then
                current.Scores[playerTeam] += 1
                resetFlag(flagTeam, player)
                send("Update", buildPayload())
            end
        end
    end
end

local function plantBomb()
    if not current or current.BombPlanted then return end
    current.BombPlanted = true
    current.BombTimer = 60
    current.BombSite.Prompt.ActionText = "Defuse Bomb"
    current.BombSite.Prompt.ObjectText = "Armed Device"
    current.BombSite.Prompt.Enabled = current.PlayerTeam == current.DefenderTeam
    current.BombSite.Prompt.HoldDuration = 5
    current.BombSite.Part.Color = Color3.fromRGB(220, 55, 45)
    send("Update", buildPayload())
end

local function finishBombRound(winnerTeam)
    if not current or not current.Active then return end
    current.Scores[winnerTeam] += 1
    if current.Scores[winnerTeam] >= current.ScoreLimit then
        endMatch(winnerTeam, "Search & Destroy rounds won")
        return
    end
    current.Round += 1
    current.AttackerTeam = current.Round % 2 == 1 and current.PlayerTeam
        or (current.PlayerTeam == "Friendly" and "Enemy" or "Friendly")
    current.DefenderTeam = current.AttackerTeam == "Friendly" and "Enemy" or "Friendly"
    current.BombPlanted = false
    current.BombTimer = 0
    current.RoundTime = 90
    current.BombSite.Prompt.ActionText = current.PlayerTeam == current.AttackerTeam and "Plant Bomb" or "Defend Site"
    current.BombSite.Prompt.ObjectText = "Bomb Site"
    current.BombSite.Prompt.Enabled = current.PlayerTeam == current.AttackerTeam
    current.BombSite.Prompt.HoldDuration = 2
    current.BombSite.Part.Color = Color3.fromRGB(60, 65, 70)
    current.BombSite.Part.Position = current.BasePositions[current.DefenderTeam] + Vector3.new(0, 1, 0)
    send("Update", buildPayload())
end

local function createBombSite()
    local part = Instance.new("Part")
    part.Name = "BombSite"
    part.Size = Vector3.new(6, 1.5, 6)
    part.CFrame = CFrame.new(current.BasePositions[current.DefenderTeam] + Vector3.new(0, 1, 0))
    part.Anchored = true
    part.CanCollide = true
    part.Material = Enum.Material.Metal
    part.Color = Color3.fromRGB(60, 65, 70)
    part.Parent = objectiveFolder
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Plant Bomb"
    prompt.ObjectText = "Bomb Site"
    prompt.Enabled = current.PlayerTeam == current.AttackerTeam
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 2
    prompt.MaxActivationDistance = 12
    prompt.Parent = part
    prompt.Triggered:Connect(function(player)
        if not current or not current.Active or player:GetAttribute("InMatch") ~= true then return end
        local team = player:GetAttribute("Team")
        if team == current.AttackerTeam and not current.BombPlanted then
            plantBomb()
        elseif team == current.DefenderTeam and current.BombPlanted then
            finishBombRound(current.DefenderTeam)
        end
    end)
    current.BombSite = {Part = part, Prompt = prompt}
end

local function tickBomb()
    if not current.BombPlanted then
        current.RoundTime -= 1
        if current.PlayerTeam ~= current.AttackerTeam and current.RoundTime <= 70 then
            plantBomb()
        elseif current.RoundTime <= 0 then
            finishBombRound(current.DefenderTeam)
        end
    else
        current.BombTimer -= 1
        if current.BombTimer <= 0 then
            finishBombRound(current.AttackerTeam)
        end
    end
end

endMatch = function(winner, reason)
    if not current or not current.Active then return end
    current.Active = false
    workspace:SetAttribute("OMW_MatchActive", false)
    workspace:SetAttribute("OMW_MatchWinner", winner)
    local player = current.Player
    player:SetAttribute("MatchEnded", true)
    player:SetAttribute("MatchWinner", winner)
    task.spawn(CampaignService.RecordResult, player, winner)
    player:SetAttribute("InMatch", false)
    send("Ended", {
        Winner = winner,
        Reason = reason,
        FriendlyScore = current.Scores.Friendly,
        EnemyScore = current.Scores.Enemy,
        ModeName = GameModeConfig.Modes[current.ModeId].DisplayName,
        FriendlyFactionName = workspace:GetAttribute("OMW_FriendlyFactionName") or "Friendly Forces",
        EnemyFactionName = workspace:GetAttribute("OMW_EnemyFactionName") or "Enemy Forces",
        MapId = workspace:GetAttribute("OMW_SelectedMap"),
    })
    Logger.Info(string.format("Match ended: %s won (%s).", winner, reason))
end

local function checkScoreLimit()
    local limit = current.ScoreLimit
    if current.Scores.Friendly >= limit then
        endMatch("Friendly", "Score limit reached")
        return true
    elseif current.Scores.Enemy >= limit then
        endMatch("Enemy", "Score limit reached")
        return true
    end
    return false
end

local function tickMatch()
    if not current or not current.Active then return end
    local mode = current.ModeId
    if mode == "CaptureTheFlag" then
        tickFlags()
    elseif mode == "SearchAndDestroy" then
        tickBomb()
    elseif mode ~= "TeamDeathmatch" then
        if mode == "Hardpoint" and os.clock() - current.LastRotation >= 45 and #current.Objectives > 0 then
            current.ActiveObjectiveIndex = current.ActiveObjectiveIndex % #current.Objectives + 1
            current.LastRotation = os.clock()
            for index, zone in current.Objectives do
                zone.Active = index == current.ActiveObjectiveIndex
                updateZoneVisual(zone)
            end
        end
        if mode == "Frontline" then
            for index, zone in current.Objectives do
                zone.Active = index == current.ActiveObjectiveIndex
                updateZoneVisual(zone)
            end
        end
        local frontlineCapture = nil
        local dominationOwned = {Friendly = 0, Enemy = 0}
        for index, zone in current.Objectives do
            updateObjective(zone)
            if mode == "Conquest" and zone.Owner ~= "Neutral" then
                current.Scores[zone.Owner] += 1
            elseif mode == "Domination" then
                if zone.Owner == "Friendly" or zone.Owner == "Enemy" then
                    dominationOwned[zone.Owner] += 1
                end
            elseif (mode == "Headquarters" or mode == "Hardpoint") and zone.Active and zone.Owner ~= "Neutral" then
                current.Scores[zone.Owner] += 1
            elseif mode == "Frontline" and zone.Active and zone.Owner ~= "Neutral" then
                frontlineCapture = {Index = index, Owner = zone.Owner}
            end
            if mode == "Headquarters" and zone.Active and zone.Owner ~= "Neutral" and os.clock() - current.LastRotation >= 45 then
                current.ActiveObjectiveIndex = current.ActiveObjectiveIndex % #current.Objectives + 1
                current.LastRotation = os.clock()
                for nextIndex, nextZone in current.Objectives do
                    nextZone.Active = nextIndex == current.ActiveObjectiveIndex
                    updateZoneVisual(nextZone)
                end
            end
        end
        if mode == "Domination" then
            local majority = math.floor(#current.Objectives / 2) + 1
            if dominationOwned.Friendly >= majority then current.Scores.Friendly += 1 end
            if dominationOwned.Enemy >= majority then current.Scores.Enemy += 1 end
        elseif mode == "Frontline" and frontlineCapture then
            local index = frontlineCapture.Index
            if frontlineCapture.Owner == current.PlayerTeam and index < #current.Objectives then
                current.ActiveObjectiveIndex = index + 1
            elseif frontlineCapture.Owner ~= current.PlayerTeam and index > 1 then
                current.ActiveObjectiveIndex = index - 1
            else
                current.Scores[frontlineCapture.Owner] += 1
                current.ActiveObjectiveIndex = math.ceil(#current.Objectives / 2)
                for _, zone in current.Objectives do
                    zone.Owner = "Neutral"
                    zone.Progress = 0
                    zone.Advanced = nil
                    updateZoneVisual(zone)
                end
            end
            for nextIndex, nextZone in current.Objectives do
                nextZone.Active = nextIndex == current.ActiveObjectiveIndex
                updateZoneVisual(nextZone)
            end
        end
    end
    if not current or not current.Active then return end
    current.TimeRemaining -= 1
    if checkScoreLimit() then return end
    if current.TimeRemaining <= 0 then
        local winner = current.Scores.Friendly == current.Scores.Enemy and "Draw"
            or (current.Scores.Friendly > current.Scores.Enemy and "Friendly" or "Enemy")
        endMatch(winner, "Time expired")
        return
    end
    send("Update", buildPayload())
end

function MatchService.ValidateConfiguration()
    local valid = true
    local enabledCount = 0
    local requiredModes = {"Conquest", "TeamDeathmatch", "CaptureTheFlag", "Domination", "SearchAndDestroy", "Headquarters", "Frontline", "Hardpoint"}
    for _, modeId in requiredModes do
        local definition = GameModeConfig.Modes[modeId]
        if not definition or definition.Enabled ~= true then
            Logger.Warn("Required game mode is missing or disabled: " .. modeId)
            valid = false
        end
    end
    for modeId, definition in GameModeConfig.Modes do
        if definition.Enabled == true then
            enabledCount += 1
            if typeof(definition.Duration) ~= "number" or definition.Duration <= 0
                or typeof(definition.ScoreLimit) ~= "number" or definition.ScoreLimit <= 0 then
                Logger.Warn("Invalid duration or score limit in game mode " .. modeId)
                valid = false
            end
            if definition.ObjectiveCount and (definition.ObjectiveCount < 1 or definition.ObjectiveCount > #POSITIONS) then
                Logger.Warn("Invalid objective count in game mode " .. modeId)
                valid = false
            end
        end
    end
    local countryCount = 0
    for countryId in CountryConfig.Countries do
        countryCount += 1
        if not table.find(CountryConfig.CampaignOrder, countryId) then
            Logger.Warn("Country missing from campaign order: " .. countryId)
            valid = false
        end
    end
    if countryCount ~= 20 or #CountryConfig.CampaignOrder ~= 20 then
        Logger.Warn("Country configuration must contain exactly twenty campaign factions.")
        valid = false
    end
    local mapCount = 0
    for _, mapDefinition in MapConfig.Maps do
        mapCount += 1
        if typeof(mapDefinition.Description) ~= "string" or mapDefinition.Description == "" then
            valid = false
        end
    end
    if mapCount < 6 or enabledCount ~= #requiredModes then valid = false end
    if enabledCount == 0 then valid = false end
    workspace:SetAttribute("OMW_MatchConfigValid", valid)
    workspace:SetAttribute("OMW_EnabledModeCount", enabledCount)
    workspace:SetAttribute("OMW_CountryCount", countryCount)
    workspace:SetAttribute("OMW_MapCount", mapCount)
    return valid
end

function MatchService.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    stateRemote = remotes:WaitForChild(RemoteNames.MatchState)
    workspace:SetAttribute("OMW_MatchActive", false)
    MatchService.ValidateConfiguration()
end

function MatchService.StartMatch(player, modeId, teamName)
    local definition = GameModeConfig.Modes[modeId]
    if not definition or definition.Enabled ~= true or workspace:GetAttribute("OMW_MatchConfigValid") ~= true then return false end
    if objectiveFolder then objectiveFolder:Destroy() end
    objectiveFolder = Instance.new("Folder")
    objectiveFolder.Name = "OMW_MatchObjectives"
    objectiveFolder.Parent = workspace

    current = {
        Player = player,
        ModeId = modeId,
        PlayerTeam = teamName,
        Scores = {Friendly = 0, Enemy = 0},
        TimeRemaining = definition.Duration,
        ScoreLimit = definition.ScoreLimit,
        Objectives = {},
        Active = true,
        ActiveObjectiveIndex = 1,
        LastRotation = os.clock(),
        BasePositions = getBasePositions(),
        Flags = {},
        FlagCarriers = {},
        CarrierVisuals = {},
        Round = 1,
        RoundTime = 90,
        BombPlanted = false,
        BombTimer = 0,
    }
    if modeId == "CaptureTheFlag" then
        current.Flags.Friendly = createFlag("Friendly", current.BasePositions.Friendly)
        current.Flags.Enemy = createFlag("Enemy", current.BasePositions.Enemy)
    elseif modeId == "SearchAndDestroy" then
        current.AttackerTeam = teamName
        current.DefenderTeam = teamName == "Friendly" and "Enemy" or "Friendly"
        createBombSite()
    end
    local objectiveCount = definition.ObjectiveCount or 0
    local objectivePositions = getObjectivePositions(current.BasePositions, objectiveCount)
    if modeId == "Frontline" and teamName == "Enemy" then
        local reversed = {}
        for index = #objectivePositions, 1, -1 do table.insert(reversed, objectivePositions[index]) end
        objectivePositions = reversed
    end
    for index = 1, objectiveCount do
        local position = objectivePositions[index] or POSITIONS[index] or POSITIONS[1]
        local allZonesActive = modeId == "Conquest" or modeId == "Domination"
        local zone = createObjective(string.char(64 + index), position, allZonesActive or index == 1)
        table.insert(current.Objectives, zone)
    end
    workspace:SetAttribute("OMW_MatchActive", true)
    workspace:SetAttribute("OMW_MatchMode", modeId)
    workspace:SetAttribute("OMW_ObjectivePosition", current.Objectives[1] and current.Objectives[1].Position or nil)
    send("Started", buildPayload())

    local thisMatch = current
    task.spawn(function()
        while current == thisMatch and thisMatch.Active and player.Parent == Players and player:GetAttribute("InMatch") == true do
            task.wait(1)
            if current == thisMatch and thisMatch.Active then
                if thisMatch.Objectives[thisMatch.ActiveObjectiveIndex] then
                    workspace:SetAttribute("OMW_ObjectivePosition", thisMatch.Objectives[thisMatch.ActiveObjectiveIndex].Position)
                end
                tickMatch()
            end
        end
    end)
    Logger.Info("Started " .. definition.DisplayName .. " match for " .. player.Name .. ".")
    return true
end

function MatchService.ReturnToMenu()
    if current then
        current.Active = false
        for player, flagTeam in current.FlagCarriers or {} do
            resetFlag(flagTeam, player)
        end
    end
    current = nil
    if objectiveFolder then objectiveFolder:Destroy() objectiveFolder = nil end
    workspace:SetAttribute("OMW_MatchActive", false)
    workspace:SetAttribute("OMW_MatchMode", nil)
    workspace:SetAttribute("OMW_ObjectivePosition", nil)
end

function MatchService.AdvanceObjective()
    if not current or not current.Active or #current.Objectives == 0 then return false end
    current.ActiveObjectiveIndex = current.ActiveObjectiveIndex % #current.Objectives + 1
    current.LastRotation = os.clock()
    for index, zone in current.Objectives do
        zone.Active = index == current.ActiveObjectiveIndex
        updateZoneVisual(zone)
    end
    workspace:SetAttribute("OMW_ObjectivePosition", current.Objectives[current.ActiveObjectiveIndex].Position)
    send("Update", buildPayload())
    return true
end

function MatchService.GetSnapshot()
    if not current then return nil end
    return {
        Mode = current.ModeId,
        Active = current.Active,
        TimeRemaining = current.TimeRemaining,
        FriendlyScore = current.Scores.Friendly,
        EnemyScore = current.Scores.Enemy,
        ObjectiveCount = #current.Objectives,
    }
end

function MatchService.RecordKill(team)
    if not current or not current.Active or current.ModeId ~= "TeamDeathmatch" then return end
    if current.Scores[team] then
        current.Scores[team] += 1
        send("Update", buildPayload())
        checkScoreLimit()
    end
end

return MatchService
