local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local WeaponService = require(script.Parent.WeaponService)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)

local CombatService = {}
local lastRequest = {}

local function sendState(player, stateRemote)
    stateRemote:FireClient(player, "State", WeaponService.GetState(player))
end

local function validVector(value)
    return typeof(value) == "Vector3"
        and value.X == value.X and value.Y == value.Y and value.Z == value.Z
        and math.abs(value.X) < 100000 and math.abs(value.Y) < 100000 and math.abs(value.Z) < 100000
end

local function applyShot(player, origin, direction, stats)
    local character = player.Character
    local head = character and character:FindFirstChild("Head")
    if not head or not validVector(origin) or not validVector(direction) then return end
    if direction.Magnitude < 0.8 or direction.Magnitude > 1.2 or (origin - head.Position).Magnitude > 12 then return end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character}
    params.IgnoreWater = true

    local pelletCount = math.clamp(stats.Pellets or 1, 1, 12)
    local hitDamage = {}
    local hitHumanoids = {}
    local impactPosition
    for _ = 1, pelletCount do
        local yaw = math.rad((math.random() - 0.5) * stats.Spread)
        local pitch = math.rad((math.random() - 0.5) * stats.Spread)
        local shotDirection = (CFrame.lookAt(Vector3.zero, direction.Unit) * CFrame.Angles(pitch, yaw, 0)).LookVector
        local result = workspace:Raycast(origin, shotDirection * stats.Range, params)
        if result then
            impactPosition = impactPosition or result.Position
            local model = result.Instance:FindFirstAncestorOfClass("Model")
            local humanoid = model and model:FindFirstChildOfClass("Humanoid")
            if humanoid and humanoid.Health > 0 and model ~= character then
                hitHumanoids[humanoid] = true
                local damage = stats.Damage
                if result.Instance.Name == "Head" then damage *= stats.HeadshotMultiplier end
                hitDamage[humanoid] = (hitDamage[humanoid] or 0) + damage
            end
        end
    end

    for humanoid, damage in hitDamage do
        if humanoid.Health > 0 then humanoid:TakeDamage(damage) end
    end

    if stats.ExplosiveRadius > 0 and impactPosition then
        local visual = Instance.new("Explosion")
        visual.Position = impactPosition
        visual.BlastRadius = stats.ExplosiveRadius
        visual.BlastPressure = 0
        visual.DestroyJointRadiusPercent = 0
        visual.Parent = workspace
        local overlap = OverlapParams.new()
        overlap.FilterType = Enum.RaycastFilterType.Exclude
        overlap.FilterDescendantsInstances = {character}
        local hitParts = workspace:GetPartBoundsInRadius(impactPosition, stats.ExplosiveRadius, overlap)
        local damaged = {}
        for _, part in hitParts do
            local model = part:FindFirstAncestorOfClass("Model")
            local humanoid = model and model:FindFirstChildOfClass("Humanoid")
            if humanoid and humanoid.Health > 0 and model ~= character and not damaged[humanoid] then
                damaged[humanoid] = true
                local distance = (model:GetPivot().Position - impactPosition).Magnitude
                local scale = math.clamp(1 - distance / stats.ExplosiveRadius, 0, 1)
                humanoid:TakeDamage(stats.Damage * scale)
            end
        end
    end
end

function CombatService.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local request = remotes:WaitForChild(RemoteNames.WeaponRequest)
    local stateRemote = remotes:WaitForChild(RemoteNames.WeaponState)

    Players.PlayerAdded:Connect(function(player)
        WeaponService.InitializePlayer(player)
        sendState(player, stateRemote)
    end)
    Players.PlayerRemoving:Connect(function(player)
        WeaponService.RemovePlayer(player)
        lastRequest[player] = nil
    end)
    for _, player in Players:GetPlayers() do
        WeaponService.InitializePlayer(player)
        sendState(player, stateRemote)
    end

    request.OnServerEvent:Connect(function(player, action, payload)
        if typeof(action) ~= "string" then return end
        local now = os.clock()
        if now - (lastRequest[player] or 0) < 0.015 then return end
        lastRequest[player] = now

        if action == "Sync" then
            sendState(player, stateRemote)
        elseif action == "Equip" and typeof(payload) == "string" then
            if WeaponService.Equip(player, payload) then sendState(player, stateRemote) end
        elseif action == "Reload" then
            local started, duration = WeaponService.BeginReload(player)
            if started then
                sendState(player, stateRemote)
                task.delay(duration, function()
                    if player.Parent == Players then sendState(player, stateRemote) end
                end)
            end
        elseif action == "Attach" and typeof(payload) == "string" then
            if WeaponService.SetAttachment(player, payload) then sendState(player, stateRemote) end
        elseif action == "Fire" and typeof(payload) == "table" then
            local origin, direction = payload.origin, payload.direction
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local head = character and character:FindFirstChild("Head")
            local stats = WeaponService.GetEffectiveStats(player)
            if humanoid and humanoid.Health > 0 and head and validVector(origin) and validVector(direction)
                and (origin - head.Position).Magnitude <= 12 and WeaponService.CanFire(player, now) then
                applyShot(player, origin, direction, stats)
                sendState(player, stateRemote)
            end
        end
    end)
    Logger.Info("Weapon and server-authoritative combat services initialized.")
end

return CombatService
