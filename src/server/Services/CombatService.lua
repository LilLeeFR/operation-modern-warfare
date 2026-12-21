local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local WeaponService = require(script.Parent.WeaponService)
local PlayerSystemsService = require(script.Parent.PlayerSystemsService)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local DestructionService = require(script.Parent.DestructionService)
local VehicleService = require(script.Parent.VehicleService)

local CombatService = {}
local lastRequest = {}

local function sendState(player,stateRemote)
    stateRemote:FireClient(player,"State",WeaponService.GetState(player))
end

local function validVector(value)
    return typeof(value)=="Vector3"
        and value.X==value.X and value.Y==value.Y and value.Z==value.Z
        and math.abs(value.X)<100000 and math.abs(value.Y)<100000 and math.abs(value.Z)<100000
end

local function damageHumanoid(attacker,humanoid,damage)
    if humanoid.Health<=0 then return end
    local model=humanoid.Parent
    local victimPlayer=model and Players:GetPlayerFromCharacter(model)
    local armor=victimPlayer and (victimPlayer:GetAttribute("ArmorRating") or 0) or 0
    local finalDamage=damage*(1-math.clamp(armor,0,100)*0.005)
    local wasAlive=humanoid.Health>0
    humanoid:TakeDamage(finalDamage)
    if wasAlive and humanoid.Health<=0 then
        PlayerSystemsService.AwardKill(attacker,model)
    end
end

local function applyShot(player,origin,direction,stats)
    local character=player.Character
    local head=character and character:FindFirstChild("Head")
    if not head or not validVector(origin) or not validVector(direction) then return end
    if direction.Magnitude<0.8 or direction.Magnitude>1.2 or (origin-head.Position).Magnitude>12 then return end

    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances={character}
    params.IgnoreWater=true

    local pelletCount=math.clamp(stats.Pellets or 1,1,12)
    local hitDamage={}
    local impactPosition
    local classMultiplier=PlayerSystemsService.GetDamageMultiplier(player)
    for _=1,pelletCount do
        local yaw=math.rad((math.random()-0.5)*stats.Spread)
        local pitch=math.rad((math.random()-0.5)*stats.Spread)
        local shotDirection=(CFrame.lookAt(Vector3.zero,direction.Unit)*CFrame.Angles(pitch,yaw,0)).LookVector
        local remaining = stats.Range
        local rayOrigin = origin
        local penetrationEnergy = stats.Penetration or 0
        for _ = 1, 4 do
            if remaining <= 0 then break end
            local result=workspace:Raycast(rayOrigin,shotDirection*remaining,params)
            if not result then break end
            impactPosition=impactPosition or result.Position
            local model=result.Instance:FindFirstAncestorOfClass("Model")
            local humanoid=model and model:FindFirstChildOfClass("Humanoid")
            if humanoid and humanoid.Health>0 and model~=character then
                local damage=stats.Damage*classMultiplier
                if result.Instance.Name=="Head" then damage*=stats.HeadshotMultiplier end
                hitDamage[humanoid]=(hitDamage[humanoid] or 0)+damage
                break
            end
            if VehicleService.ApplyDamage(result.Instance, stats.Damage * classMultiplier, player) then break end
            if result.Instance:FindFirstAncestorOfClass("Model") and result.Instance:FindFirstAncestorOfClass("Model"):GetAttribute("OMW_Vehicle") == true then break end
            local canPenetrate, energySpent, thickness = DestructionService.ApplyImpact(
                result,
                stats.Damage * classMultiplier,
                shotDirection,
                penetrationEnergy
            )
            if not canPenetrate then break end
            penetrationEnergy = math.max(0, penetrationEnergy - (energySpent or 0))
            local traveled = (result.Position - rayOrigin).Magnitude
            local passDistance = math.max(0.1, thickness or 0.1) + 0.12
            remaining -= traveled + passDistance
            rayOrigin = result.Position + shotDirection * passDistance
            table.insert(params.FilterDescendantsInstances, result.Instance)
        end
    end

    for humanoid,damage in hitDamage do damageHumanoid(player,humanoid,damage) end

    if stats.ExplosiveRadius>0 and impactPosition then
        local visual=Instance.new("Explosion")
        visual.Position=impactPosition
        visual.BlastRadius=stats.ExplosiveRadius
        visual.BlastPressure=0
        visual.DestroyJointRadiusPercent=0
        visual.Parent=workspace
        DestructionService.ApplyExplosion(impactPosition, stats.ExplosiveRadius, stats.Damage * classMultiplier)
        VehicleService.ApplyExplosion(impactPosition, stats.ExplosiveRadius, stats.Damage * classMultiplier, player)
        local overlap=OverlapParams.new()
        overlap.FilterType=Enum.RaycastFilterType.Exclude
        overlap.MaxParts=200
        overlap.FilterDescendantsInstances={character}
        local hitParts=workspace:GetPartBoundsInRadius(impactPosition,stats.ExplosiveRadius,overlap)
        local blastVisibility=RaycastParams.new()
        blastVisibility.FilterType=Enum.RaycastFilterType.Exclude
        local blastExclusions={character}
        local destructionDebris=workspace:FindFirstChild("OMW_DestructionDebris")
        if destructionDebris then table.insert(blastExclusions,destructionDebris) end
        blastVisibility.FilterDescendantsInstances=blastExclusions
        local damaged={}
        for _,part in hitParts do
            local model=part:FindFirstAncestorOfClass("Model")
            local humanoid=model and model:FindFirstChildOfClass("Humanoid")
            if humanoid and humanoid.Health>0 and model~=character and not damaged[humanoid] then
                local targetRoot=model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
                if targetRoot then
                    local offset=targetRoot.Position-impactPosition
                    local obstruction=offset.Magnitude>0.1 and workspace:Raycast(impactPosition,offset,blastVisibility) or nil
                    if not obstruction or obstruction.Instance:IsDescendantOf(model) then
                        damaged[humanoid]=true
                        local distance=offset.Magnitude
                        local scale=math.clamp(1-distance/stats.ExplosiveRadius,0,1)
                        damageHumanoid(player,humanoid,stats.Damage*classMultiplier*scale)
                    end
                end
            end
        end
    end
end

function CombatService.Initialize()
    DestructionService.Initialize()
    local remotes=ReplicatedStorage:WaitForChild("Remotes")
    local request=remotes:WaitForChild(RemoteNames.WeaponRequest)
    local stateRemote=remotes:WaitForChild(RemoteNames.WeaponState)

    Players.PlayerAdded:Connect(function(player)
        WeaponService.InitializePlayer(player)
        sendState(player,stateRemote)
    end)
    Players.PlayerRemoving:Connect(function(player)
        WeaponService.RemovePlayer(player)
        lastRequest[player]=nil
    end)
    for _,player in Players:GetPlayers() do
        if not WeaponService.GetState(player) then WeaponService.InitializePlayer(player) end
        sendState(player,stateRemote)
    end

    request.OnServerEvent:Connect(function(player,action,payload)
        if typeof(action)~="string" then return end
        local now=os.clock()
        if now-(lastRequest[player] or 0)<0.015 then return end
        lastRequest[player]=now

        if action=="Sync" then
            sendState(player,stateRemote)
        elseif action=="Equip" and typeof(payload)=="string" then
            if player:GetAttribute("InMatch") == true then return end
            if PlayerSystemsService.CanEquipWeapon(player,payload) and WeaponService.Equip(player,payload) then
                sendState(player,stateRemote)
            end
        elseif action=="Reload" then
            local started,duration=WeaponService.BeginReload(player)
            if started then
                sendState(player,stateRemote)
                task.delay(duration,function()
                    if player.Parent==Players then sendState(player,stateRemote) end
                end)
            end
        elseif action=="Attach" and typeof(payload)=="string" then
            if player:GetAttribute("InMatch") == true then return end
            if WeaponService.SetAttachment(player,payload) then sendState(player,stateRemote) end
        elseif action=="Fire" and typeof(payload)=="table" then
            local origin,direction=payload.origin,payload.direction
            local character=player.Character
            local humanoid=character and character:FindFirstChildOfClass("Humanoid")
            local head=character and character:FindFirstChild("Head")
            local stats=WeaponService.GetEffectiveStats(player)
            local weaponState=WeaponService.GetState(player)
            if humanoid and humanoid.Health>0 and head and stats and weaponState
                and PlayerSystemsService.CanEquipWeapon(player,weaponState.weaponId)
                and validVector(origin) and validVector(direction)
                and (origin-head.Position).Magnitude<=12 and WeaponService.CanFire(player,now) then
                PlayerSystemsService.RecordShot(player,weaponState.weaponId)
                applyShot(player,origin,direction,stats)
            end
            sendState(player,stateRemote)
        end
    end)
    Logger.Info("Weapon, player progression, and server-authoritative combat services initialized.")
end

return CombatService
