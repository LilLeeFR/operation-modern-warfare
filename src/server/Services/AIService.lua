local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local AIConfig = require(ReplicatedStorage.Shared.Config.AIConfig)
local MatchService = require(script.Parent.MatchService)
local RadioService = require(script.Parent.RadioService)

local AIService = {}
local active = false
local npcFolder
local agents = {}
local squads = {}
local random = Random.new()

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

local function createSoldier(team, index, spawnPosition)
    local model = Instance.new("Model")
    model.Name = string.format("%s_Soldier_%02d", team, index)
    model:SetAttribute("Team", team)
    model:SetAttribute("IsAI", true)

    local root = Instance.new("Part")
    root.Name = "HumanoidRootPart"
    root.Size = Vector3.new(2, 2, 1)
    root.Transparency = 1
    root.CanCollide = true
    root.Anchored = false
    root.CFrame = CFrame.new(spawnPosition + Vector3.new(0, 4, 0))
    root.Parent = model

    local color = TEAM_COLORS[team]
    local torso = makePart(model, "Torso", Vector3.new(2, 2.4, 1), Color3.fromRGB(75, 83, 73), Vector3.new(0, 0, 0))
    makePart(model, "Head", Vector3.new(1.25, 1.25, 1.25), Color3.fromRGB(202, 169, 139), Vector3.new(0, 1.9, 0))
    makePart(model, "Helmet", Vector3.new(1.45, 0.55, 1.4), color, Vector3.new(0, 2.55, 0))
    makePart(model, "LeftArm", Vector3.new(0.75, 2.1, 0.8), Color3.fromRGB(91, 101, 83), Vector3.new(-1.35, 0, 0))
    makePart(model, "RightArm", Vector3.new(0.75, 2.1, 0.8), Color3.fromRGB(91, 101, 83), Vector3.new(1.35, 0, 0))
    makePart(model, "LeftLeg", Vector3.new(0.85, 2, 0.9), Color3.fromRGB(55, 61, 55), Vector3.new(-0.52, -2, 0))
    makePart(model, "RightLeg", Vector3.new(0.85, 2, 0.9), Color3.fromRGB(55, 61, 55), Vector3.new(0.52, -2, 0))

    local humanoid = Instance.new("Humanoid")
    humanoid.MaxHealth = AIConfig.Health
    humanoid.Health = AIConfig.Health
    humanoid.WalkSpeed = AIConfig.WalkSpeed
    humanoid.DisplayName = team .. " " .. index
    humanoid.Parent = model
    model.PrimaryPart = root
    model.Parent = npcFolder
    pcall(function() root:SetNetworkOwner(nil) end)

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "TeamMarker"
    billboard.Size = UDim2.fromOffset(100, 22)
    billboard.StudsOffset = Vector3.new(0, 3.5, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 120
    billboard.Parent = root
    local text = Instance.new("TextLabel")
    text.Size = UDim2.fromScale(1, 1)
    text.BackgroundTransparency = 1
    text.Text = team == "Friendly" and "FRIENDLY" or "HOSTILE"
    text.TextColor3 = color
    text.TextStrokeTransparency = 0.35
    text.Font = Enum.Font.GothamBold
    text.TextSize = 12
    text.Parent = billboard

    CollectionService:AddTag(model, "OMW_AI")
    local squadId = team .. "_Squad_" .. math.ceil(index / AIConfig.SquadSize)
    local role = ROLES[((index - 1) % #ROLES) + 1]
    model:SetAttribute("SquadId", squadId)
    model:SetAttribute("Role", role)
    model:SetAttribute("SquadLeader", index % AIConfig.SquadSize == 1)
    local agent = {Model = model, Humanoid = humanoid, Team = team, Role = role, SquadId = squadId, LastAttack = 0, LastGoal = nil, Command = "Default", CommandPosition = nil}
    squads[squadId] = squads[squadId] or {Team = team, Members = {}, Target = nil, TargetExpires = 0}
    table.insert(squads[squadId].Members, agent)
    table.insert(agents, agent)
    humanoid.Died:Connect(function()
        local squad = squads[squadId]
        if squad then
            local memberIndex = table.find(squad.Members, agent)
            if memberIndex then table.remove(squad.Members, memberIndex) end
            if squad.Target == humanoid then squad.Target = nil squad.TargetExpires = 0 end
        end
        for index, entry in agents do
            if entry == agent then
                table.remove(agents, index)
                break
            end
        end
        task.delay(8, function()
            if active and model.Parent then
                local position = spawnPosition
                model:Destroy()
                local replacement = createSoldier(team, index, position)
                if replacement then return end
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

local function findTarget(agent)
    local best, bestDistance
    local origin = agent.Model.PrimaryPart.Position
    for _, other in agents do
        if other.Team ~= agent.Team and other.Humanoid.Health > 0 and other.Model.Parent and other.Model.PrimaryPart then
            local distance = (other.Model.PrimaryPart.Position - origin).Magnitude
            if distance <= AIConfig.DetectionRange * (workspace:GetAttribute("OMW_AIDetectionScale") or 1) and (not bestDistance or distance < bestDistance) then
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
                if distance <= AIConfig.DetectionRange * (workspace:GetAttribute("OMW_AIDetectionScale") or 1) and (not bestDistance or distance < bestDistance) then
                    best, bestDistance = humanoid, distance
                end
            end
        end
    end
    return best, bestDistance
end

local function moveToward(agent, destination)
    local root = agent.Model.PrimaryPart
    if not root then return end
    local navigationRevision = workspace:GetAttribute("OMW_NavigationRevision") or 0
    if agent.LastNavigationRevision ~= navigationRevision then
        agent.LastGoal = nil
        agent.LastNavigationRevision = navigationRevision
    end
    if agent.LastGoal and (agent.LastGoal - destination).Magnitude < AIConfig.RepathDistance then return end
    agent.LastGoal = destination
    local path = PathfindingService:CreatePath({
        AgentRadius = 2,
        AgentHeight = 5,
        AgentCanJump = true,
        WaypointSpacing = 10,
    })
    local ok = pcall(function() path:ComputeAsync(root.Position, destination) end)
    if ok and path.Status == Enum.PathStatus.Success then
        local waypoints = path:GetWaypoints()
        local waypoint = waypoints[math.min(2, #waypoints)]
        if waypoint then
            if waypoint.Action == Enum.PathWaypointAction.Jump then agent.Humanoid.Jump = true end
            agent.Humanoid:MoveTo(waypoint.Position)
            return
        end
    end
    agent.Humanoid:MoveTo(destination)
end

local function supportNearby(agent)
    if agent.Role ~= "Medic" then return end
    local root = agent.Model.PrimaryPart
    if not root then return end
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
    local medicSupporting = supportNearby(agent)
    if agent.Role == "Medic" and medicSupporting then return end
    if agent.Command == "Hold" and agent.CommandPosition then
        if (model.PrimaryPart.Position - agent.CommandPosition).Magnitude > 7 then moveToward(agent, agent.CommandPosition) end
        if not target then return end
    elseif agent.Command == "Defend" and agent.CommandPosition and (model.PrimaryPart.Position - agent.CommandPosition).Magnitude > 14 then
        moveToward(agent, agent.CommandPosition)
        if not target then return end
    end
    if target and distance then
        local targetModel = target.Parent
        local targetRoot = targetModel and targetModel:FindFirstChild("HumanoidRootPart")
        if targetRoot then
            if distance > AIConfig.AttackRange then
                moveToward(agent, targetRoot.Position)
            else
                local origin = model.PrimaryPart.Position + Vector3.new(0, 1.4, 0)
                local destination = targetRoot.Position + Vector3.new(0, 1, 0)
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                params.FilterDescendantsInstances = {model}
                local hit = workspace:Raycast(origin, destination - origin, params)
                local hasLineOfSight = hit ~= nil and hit.Instance:IsDescendantOf(targetModel)
                model:PivotTo(CFrame.lookAt(model:GetPivot().Position, Vector3.new(targetRoot.Position.X, model:GetPivot().Position.Y, targetRoot.Position.Z)))
                local now = os.clock()
                local damageScale = workspace:GetAttribute("OMW_AIDamageScale") or 1
                if hasLineOfSight and now - agent.LastAttack >= AIConfig.AttackInterval then
                    agent.LastAttack = now
                    local healthBefore = target.Health
                    target:TakeDamage(AIConfig.AttackDamage * damageScale)
                    if healthBefore > 0 and target.Health <= 0 then
                        MatchService.RecordKill(agent.Team)
                    end
                elseif not hasLineOfSight then
                    local coverPosition = findCoverPosition(agent, targetRoot)
                    if coverPosition then moveToward(agent, coverPosition) end
                end
            end
        end
    elseif workspace:GetAttribute("OMW_MatchActive") == true then
        local objectiveFolder = workspace:FindFirstChild("OMW_MatchObjectives")
        local objectivePosition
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
        objectivePosition = objectivePosition or workspace:GetAttribute("OMW_ObjectivePosition")
        if typeof(objectivePosition) == "Vector3" then
            moveToward(agent, objectivePosition)
        end
    elseif agent.Team == "Friendly" and player.Character and (agent.Command == "Default" or agent.Command == "Follow" or agent.Command == "Regroup") then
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
    local friendly, enemy, invalid = 0, 0, 0
    for _, agent in agents do
        if agent.Team == "Friendly" then
            friendly += 1
        elseif agent.Team == "Enemy" then
            enemy += 1
        else
            invalid += 1
        end
        if not agent.Model.Parent or not agent.Model.PrimaryPart or agent.Humanoid.Parent ~= agent.Model then
            invalid += 1
        end
        local squad = squads[agent.SquadId]
        if not squad or not table.find(squad.Members, agent) then
            invalid += 1
        end
    end
    local passed = friendly == AIConfig.FriendlyCount and enemy == AIConfig.EnemyCount and invalid == 0
    workspace:SetAttribute("OMW_AIDiagnosticPassed", passed)
    workspace:SetAttribute("OMW_AIFriendlyCount", friendly)
    workspace:SetAttribute("OMW_AIEnemyCount", enemy)
    print(string.format("[OMW AI QA] %s | friendly=%d enemy=%d invalid=%d squads=%d", passed and "PASS" or "FAIL", friendly, enemy, invalid, #agents > 0 and (function() local count=0 for _ in squads do count+=1 end return count end)() or 0))
    return passed
end

function AIService.StartMatch(player)
    if not AIConfig.Enabled or active then return end
    active = true
    local old = workspace:FindFirstChild("OMW_AI")
    if old then old:Destroy() end
    npcFolder = Instance.new("Folder")
    npcFolder.Name = "OMW_AI"
    npcFolder.Parent = workspace
    table.clear(agents)
    table.clear(squads)

    local playerTeam = player:GetAttribute("Team")
    local friendlyCount = AIConfig.FriendlyCount
    workspace:SetAttribute("OMW_AIDifficulty", "Normal")
    local enemyCount = AIConfig.EnemyCount
    for index = 1, friendlyCount do createSoldier("Friendly", index, getSpawn("Friendly")) end
    for index = 1, enemyCount do createSoldier("Enemy", index, getSpawn("Enemy")) end
    runDiagnostics()

    task.spawn(function()
        while active and player.Parent == Players and player:GetAttribute("InMatch") == true do
            local cycleStarted = os.clock()
            for index, agent in agents do
                think(agent, player)
                if index % 10 == 0 then task.wait(0.01) end
            end
            workspace:SetAttribute("OMW_AIThinkCycleSeconds", os.clock() - cycleStarted)
            task.wait(AIConfig.ThinkInterval)
        end
        if player.Parent ~= Players then
            AIService.Stop()
        end
    end)
end

function AIService.IssueCommand(player, command)
    if not active or player:GetAttribute("InMatch") ~= true then return false end
    local valid = {Follow = true, Hold = true, Defend = true, Attack = true, Regroup = true}
    if not valid[command] then return false end
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    local position = root.Position
    if command == "Defend" then position = position + root.CFrame.LookVector * 35 end
    for _, agent in agents do
        if agent.Team == player:GetAttribute("Team") and agent.Humanoid.Health > 0 then
            agent.Command = command
            agent.CommandPosition = position
            agent.LastGoal = nil
        end
    end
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
    table.clear(agents)
    table.clear(squads)
    if npcFolder then npcFolder:Destroy() npcFolder = nil end
end

return AIService
