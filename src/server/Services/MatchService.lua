local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameModeConfig = require(ReplicatedStorage.Shared.Config.GameModeConfig)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local CampaignService = require(script.Parent.CampaignService)

local MatchService = {}
local stateRemote
local current
local objectiveFolder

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
        })
    end
    return {
        Mode = current.ModeId,
        ModeName = GameModeConfig.Modes[current.ModeId].DisplayName,
        Team = current.PlayerTeam,
        FriendlyScore = current.Scores.Friendly,
        EnemyScore = current.Scores.Enemy,
        TimeRemaining = current.TimeRemaining,
        Objectives = objectives,
    }
end

local function updateZoneVisual(zone)
    zone.Part.Color = colorFor(zone.Owner)
    zone.Label.Text = zone.Id .. "  |  " .. string.upper(zone.Owner)
    zone.Label.TextColor3 = colorFor(zone.Owner)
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

local function endMatch(winner, reason)
    if not current or not current.Active then return end
    current.Active = false
    workspace:SetAttribute("OMW_MatchActive", false)
    workspace:SetAttribute("OMW_MatchWinner", winner)
    local player = current.Player
    player:SetAttribute("MatchEnded", true)
    player:SetAttribute("MatchWinner", winner)
    local campaignProgress = CampaignService.RecordResult(player, winner)
    player:SetAttribute("InMatch", false)
    send("Ended", {
        Winner = winner,
        Reason = reason,
        FriendlyScore = current.Scores.Friendly,
        EnemyScore = current.Scores.Enemy,
        ModeName = GameModeConfig.Modes[current.ModeId].DisplayName,
        CampaignProgress = campaignProgress,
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
    local mode = current.ModeId
    if mode ~= "TeamDeathmatch" then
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
        for index, zone in current.Objectives do
            updateObjective(zone)
            local scoresThisZone = mode == "Conquest" or mode == "Domination"
                or ((mode == "Headquarters" or mode == "Hardpoint" or mode == "Frontline") and zone.Active)
            if scoresThisZone and zone.Owner ~= "Neutral" then
                current.Scores[zone.Owner] += 1
            end
            if mode == "Frontline" and zone.Active and zone.Owner == current.PlayerTeam then
                current.ActiveObjectiveIndex = math.min(#current.Objectives, current.ActiveObjectiveIndex + 1)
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
    end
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
    if enabledCount == 0 then valid = false end
    workspace:SetAttribute("OMW_MatchConfigValid", valid)
    workspace:SetAttribute("OMW_EnabledModeCount", enabledCount)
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
    }
    local objectiveCount = definition.ObjectiveCount or 0
    for index = 1, objectiveCount do
        local position = POSITIONS[index] or POSITIONS[1]
        local zone = createObjective(string.char(64 + index), position, index == 1)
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
    if current then current.Active = false end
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
