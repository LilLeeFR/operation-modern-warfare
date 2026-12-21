local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local WeaponService = require(script.Parent.WeaponService)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)

local CombatService = {}
local lastRequest = {}

local function sendState(player, remotes)
    remotes.WeaponState:FireClient(player, "State", WeaponService.GetState(player))
end

local function validVector(value)
    return typeof(value) == "Vector3" and value.X == value.X and value.Y == value.Y and value.Z == value.Z
end

local function applyShot(player, origin, direction, stats)
    local character = player.Character
    local head = character and character:FindFirstChild("Head")
    if not head or not validVector(origin) or not validVector(direction) or direction.Magnitude < 0.8 or direction.Magnitude > 1.2 then return end
    if (origin - head.Position).Magnitude > 12 then return end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character}
    params.IgnoreWater = true
    local shotDirection = direction.Unit * stats.Range
    local result = workspace:Raycast(origin, shotDirection, params)
    if not result then return end
    local hit = result.Instance
    local model = hit:FindFirstAncestorOfClass("Model")
    local humanoid = model and model:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0 and model ~= character then
        local damage = stats.Damage
        if hit.Name == "Head" then damage *= stats.HeadshotMultiplier end
        humanoid:TakeDamage(damage)
    end
    if stats.ExplosiveRadius > 0 then
        local explosion = Instance.new("Explosion")
        explosion.Position = result.Position
        explosion.BlastRadius = stats.ExplosiveRadius
        explosion.BlastPressure = 0
        explosion.DestroyJointRadiusPercent = 0
        explosion.Parent = workspace
        explosion.Hit:Connect(function(part, distance)
            local target = part:FindFirstAncestorOfClass("Model")
            local targetHumanoid = target and target:FindFirstChildOfClass("Humanoid")
            if targetHumanoid and target ~= character and distance <= stats.ExplosiveRadius then
                targetHumanoid:TakeDamage(stats.Damage * (1 - distance / stats.ExplosiveRadius))
            end
        end)
    end
end

function CombatService.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local request = remotes:WaitForChild(RemoteNames.WeaponRequest)
    local stateRemote = remotes:WaitForChild(RemoteNames.WeaponState)
    local remoteSet = {WeaponState=stateRemote}
    Players.PlayerAdded:Connect(function(player)
        WeaponService.InitializePlayer(player)
        sendState(player, remoteSet)
    end)
    Players.PlayerRemoving:Connect(function(player)
        WeaponService.RemovePlayer(player)
        lastRequest[player] = nil
    end)
    for _, player in Players:GetPlayers() do
        WeaponService.InitializePlayer(player)
        sendState(player, remoteSet)
    end
    request.OnServerEvent:Connect(function(player, action, payload)
        if typeof(action) ~= "string" then return end
        local now = os.clock()
        if now - (lastRequest[player] or 0) < 0.015 then return end
        lastRequest[player] = now
        if action == "Equip" and typeof(payload) == "string" then
            if WeaponService.Equip(player, payload) then sendState(player, remoteSet) end
        elseif action == "Reload" then
            if WeaponService.BeginReload(player) then sendState(player, remoteSet) end
        elseif action == "Attach" and typeof(payload) == "string" then
            if WeaponService.SetAttachment(player, payload) then sendState(player, remoteSet) end
        elseif action == "Fire" and typeof(payload) == "table" then
            local origin, direction = payload.origin, payload.direction
            local stats = WeaponService.GetEffectiveStats(player)
            if stats and validVector(origin) and validVector(direction) and WeaponService.CanFire(player, now) then
                applyShot(player, origin, direction, stats)
                sendState(player, remoteSet)
            end
        end
    end)
    Logger.Info("Weapon and combat services initialized.")
end

return CombatService
