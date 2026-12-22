--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Config.MeleeWeaponConfig)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local WorldDestructionService = require(script.Parent.WorldDestructionService)

local MeleeCombatService = {}
local states = {}
local lastRemoteAt = {}
MeleeCombatService.StateRemote = nil

local function makePart(parent, name, size, cf, color, material, shape)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.CFrame = cf
    part.Color = color
    part.Material = material
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.Massless = true
    if shape then part.Shape = shape end
    part.Parent = parent
    return part
end

local function createTool(id, def)
    local tool = Instance.new("Tool")
    tool.Name = def.Name
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool:SetAttribute("MeleeWeaponId", id)
    local handleSize = def.Family == "Shield" and Vector3.new(0.28, 2.5, 1.7) or Vector3.new(0.22, 1.1, 0.22)
    local handle = makePart(tool, "Handle", handleSize, CFrame.new(), def.Family == "Shield" and def.Color or Color3.fromRGB(91,61,39), def.Family == "Shield" and def.Material or Enum.Material.Wood, def.Family == "Shield" and nil or Enum.PartType.Cylinder)
    local function welded(name, size, offset, color, material, shape)
        local part = makePart(tool, name, size, handle.CFrame * offset, color, material, shape)
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = handle
        weld.Part1 = part
        weld.Parent = part
    end
    if def.Shape == "Shield" then
        welded("ShieldBoss", Vector3.new(0.42,0.42,0.2), CFrame.new(0,0,-0.9), Color3.fromRGB(170,145,91), Enum.Material.Metal, Enum.PartType.Ball)
        welded("ShieldRim", Vector3.new(0.12,2.6,1.82), CFrame.new(), Color3.fromRGB(73,55,38), Enum.Material.Metal)
    elseif def.Family == "Ranged" then
        welded("BowBody", Vector3.new(0.14,3.6,0.14), CFrame.new(0,0.1,0), def.Color, def.Material)
        welded("BowGrip", Vector3.new(0.28,0.55,0.28), CFrame.new(0,-0.2,0), Color3.fromRGB(74,48,28), Enum.Material.Wood)
        if def.Shape == "Crossbow" then
            welded("Crossbar", Vector3.new(2.4,0.18,0.2), CFrame.new(0,0.55,0), def.Color, def.Material)
            welded("CrossbowStock", Vector3.new(0.28,1.2,0.28), CFrame.new(0,-0.75,0), Color3.fromRGB(76,50,29), Enum.Material.Wood)
        end
    else
        local bladeLength = math.max(2.2, def.Reach * 0.55)
        local bladeWidth = def.Shape == "Greatsword" and 0.42 or (def.Family == "Polearm" and 0.24 or 0.3)
        welded("WeaponBlade", Vector3.new(bladeWidth, bladeLength, 0.12), CFrame.new(0, bladeLength * 0.5 + 0.45, 0), def.Color, def.Material)
        if def.Shape == "Axe" or def.Shape == "Halberd" then
            welded("AxeHead", Vector3.new(1.15,0.78,0.22), CFrame.new(0,bladeLength+0.35,0), def.Color, Enum.Material.Metal)
        elseif def.Shape == "Hammer" then
            welded("HammerHead", Vector3.new(0.9,0.55,0.55), CFrame.new(0,bladeLength+0.3,0), def.Color, Enum.Material.Metal)
        elseif def.Shape == "Mace" then
            welded("MaceHead", Vector3.new(0.6,0.6,0.6), CFrame.new(0,bladeLength+0.3,0), def.Color, Enum.Material.Metal, Enum.PartType.Ball)
        end
    end
    tool.Grip = def.Grip or CFrame.new()
    return tool
end

local function getEquipped(player)
    local character = player.Character
    if not character then return nil, nil end
    for _, child in ipairs(character:GetChildren()) do
        if child:IsA("Tool") then
            local id = child:GetAttribute("MeleeWeaponId")
            if typeof(id) == "string" then return child, id end
        end
    end
    return nil, nil
end

local function getShield(player)
    local state = states[player]
    local character = player.Character
    if not state or not state.shieldId or not character then return nil end
    local shield = character:FindFirstChild("SWORDMASTERS_EquippedShield")
    if not shield then return nil end
    return Config.Weapons[state.shieldId]
end

local function createShield(player, id, def)
    local character = player.Character
    local leftArm = character and character:FindFirstChild("Left Arm")
    if not character or not leftArm or not leftArm:IsA("BasePart") then return false end
    local old = character:FindFirstChild("SWORDMASTERS_EquippedShield")
    if old then old:Destroy() end
    local model = Instance.new("Model")
    model.Name = "SWORDMASTERS_EquippedShield"
    model:SetAttribute("MeleeShieldId", id)
    local shield = makePart(model, "ShieldBody", Vector3.new(0.28, 2.5, 1.7), leftArm.CFrame * CFrame.new(0, -0.05, -0.58), def.Color, def.Material)
    local boss = makePart(model, "ShieldBoss", Vector3.new(0.42, 0.42, 0.2), shield.CFrame * CFrame.new(0, 0, -0.92), Color3.fromRGB(170,145,91), Enum.Material.Metal, Enum.PartType.Ball)
    local weldBody = Instance.new("WeldConstraint")
    weldBody.Part0 = leftArm
    weldBody.Part1 = shield
    weldBody.Parent = shield
    local weldBoss = Instance.new("WeldConstraint")
    weldBoss.Part0 = shield
    weldBoss.Part1 = boss
    weldBoss.Parent = boss
    model.Parent = character
    return true
end

local function armorMultiplier(model)
    local rating = math.clamp(tonumber(model:GetAttribute("ArmorRating")) or 0, 0, 70)
    return 1 - rating / 100
end

local function isFrontBlocked(victimRoot, attackerPosition)
    local offset = attackerPosition - victimRoot.Position
    if offset.Magnitude < 0.01 then return true end
    return victimRoot.CFrame.LookVector:Dot(offset.Unit) > 0.15
end

local function applyDamage(attacker, victimModel, victimHumanoid, amount, attackerRoot)
    if victimHumanoid.Health <= 0 then return end
    local victimPlayer = Players:GetPlayerFromCharacter(victimModel)
    local victimState = victimPlayer and states[victimPlayer]
    local victimRoot = victimModel:FindFirstChild("HumanoidRootPart")
    local shieldDef = victimPlayer and getShield(victimPlayer)
    local blocked = victimState and victimState.blocking and shieldDef and shieldDef.Family == "Shield"
        and victimRoot and victimRoot:IsA("BasePart") and isFrontBlocked(victimRoot, attackerRoot.Position)
    if blocked then
        if os.clock() - victimState.blockStarted <= Config.ParryWindow then
            local attackerState = states[attacker]
            if attackerState then attackerState.lastAttack = os.clock() + 0.3 end
            if victimPlayer and MeleeCombatService.StateRemote then
                MeleeCombatService.StateRemote:FireClient(victimPlayer, "Parry")
            end
            return
        end
        amount *= 1 - (shieldDef.BlockReduction or 0.68)
    end
    victimHumanoid:TakeDamage(amount * armorMultiplier(victimModel))
end

local function fireArrow(player, character, humanoid, head, direction, def)
    local origin = head.Position + direction * 1.4
    local velocity = direction * (def.ProjectileSpeed or 180)
    local gravity = Vector3.new(0, -workspace.Gravity * (def.ProjectileGravityScale or 0.22), 0)
    local arrow = Instance.new("Part")
    arrow.Name = "SWORDMASTERS_Arrow"
    arrow.Size = Vector3.new(0.09, 0.09, 2.1)
    arrow.Material = Enum.Material.Wood
    arrow.Color = Color3.fromRGB(139, 105, 64)
    arrow.Anchored = true
    arrow.CanCollide = false
    arrow.CanTouch = false
    arrow.CanQuery = false
    arrow.CastShadow = false
    arrow.CFrame = CFrame.lookAt(origin, origin + velocity.Unit)
    arrow.Parent = workspace
    Debris:AddItem(arrow, 8)

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character, arrow}
    local position = origin
    local elapsed = 0
    while elapsed < 6 and arrow.Parent do
        local dt = RunService.Heartbeat:Wait()
        elapsed += dt
        local nextPosition = position + velocity * dt + gravity * (0.5 * dt * dt)
        local result = workspace:Raycast(position, nextPosition - position, params)
        if result then
            arrow.CFrame = CFrame.lookAt(result.Position, result.Position + velocity.Unit)
            local model = result.Instance:FindFirstAncestorOfClass("Model")
            local target = model and model:FindFirstChildOfClass("Humanoid")
            if model and target and target ~= humanoid then
                applyDamage(player, model, target, def.Damage, character:FindFirstChild("HumanoidRootPart"))
            end
            break
        end
        position = nextPosition
        velocity += gravity * dt
        arrow.CFrame = CFrame.lookAt(position, position + velocity.Unit)
        if (position - origin).Magnitude > 420 then break end
    end
end

local function attack(player)
    local state = states[player]
    local tool, id = getEquipped(player)
    local def = id and Config.Weapons[id]
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not state or not tool or not def or def.Family == "Shield" then return end
    if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 or state.blocking then return end
    local now = os.clock()
    if now - state.lastAttack < def.Cooldown then return end
    state.lastAttack = now

    if def.Family == "Ranged" then
        local head = character:FindFirstChild("Head")
        if not head or not head:IsA("BasePart") then return end
        local direction = typeof(state.aimDirection) == "Vector3" and state.aimDirection or root.CFrame.LookVector
        if direction.X ~= direction.X or direction.Y ~= direction.Y or direction.Z ~= direction.Z
            or direction.Magnitude < 0.5 or direction.Magnitude > 1.5 then
            direction = root.CFrame.LookVector
        end
        direction = direction.Unit
        if root.CFrame.LookVector:Dot(direction) < -0.25 then
            direction = root.CFrame.LookVector
        end
        task.spawn(fireArrow, player, character, humanoid, head, direction, def)
        if MeleeCombatService.StateRemote then MeleeCombatService.StateRemote:FireClient(player, "Attack", id) end
        return
    end

    local center = root.Position + root.CFrame.LookVector * (def.Reach * 0.48)
    local box = CFrame.lookAt(center, center + root.CFrame.LookVector)
    local params = OverlapParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character}
    params.MaxParts = 80
    local hitParts = workspace:GetPartBoundsInBox(box, Vector3.new(def.Width, def.Height, def.Reach), params)
    local hitHumanoids = {}
    local damagedWorldParts = {}
    local worldDamageCount = 0
    local sightParams = RaycastParams.new()
    sightParams.FilterType = Enum.RaycastFilterType.Exclude
    sightParams.FilterDescendantsInstances = {character}
    for _, part in ipairs(hitParts) do
        if part:GetAttribute("SwordmastersDestructible") == true and not damagedWorldParts[part] and worldDamageCount < 3 then
            damagedWorldParts[part] = true
            if WorldDestructionService.DamagePart(player, part, def.Damage, root.CFrame.LookVector) then
                worldDamageCount += 1
            end
        end
        local model = part:FindFirstAncestorOfClass("Model")
        local target = model and model:FindFirstChildOfClass("Humanoid")
        local targetRoot = model and model:FindFirstChild("HumanoidRootPart")
        if model and target and targetRoot and targetRoot:IsA("BasePart")
            and target.Health > 0 and target ~= humanoid and not hitHumanoids[target] then
            local sight = workspace:Raycast(root.Position, targetRoot.Position - root.Position, sightParams)
            if not sight or sight.Instance:IsDescendantOf(model) then
                hitHumanoids[target] = true
                applyDamage(player, model, target, def.Damage, root)
            end
        end
    end
    if MeleeCombatService.StateRemote then MeleeCombatService.StateRemote:FireClient(player, "Attack", id) end
end

function MeleeCombatService.Equip(player, id)
    local def = Config.Weapons[id]
    if not def or not player.Character then return false end
    states[player] = states[player] or {lastAttack=0, blocking=false, blockStarted=0}
    if def.Family == "Shield" then
        local applied = createShield(player, id, def)
        if applied then states[player].shieldId = id end
        return applied
    end
    local backpack = player:FindFirstChildOfClass("Backpack")
    if not backpack then return false end
    for _, container in ipairs({backpack, player.Character}) do
        for _, item in ipairs(container:GetChildren()) do
            if item:IsA("Tool") and item:GetAttribute("MeleeWeaponId") then item:Destroy() end
        end
    end
    local tool = createTool(id, def)
    tool.Parent = backpack
    states[player].weaponId = id
    states[player].blocking = false
    return true
end

function MeleeCombatService.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local request = remotes:WaitForChild(RemoteNames.MeleeRequest)
    MeleeCombatService.StateRemote = remotes:WaitForChild(RemoteNames.MeleeState)
    request.OnServerEvent:Connect(function(player, action, payload)
        if typeof(action) ~= "string" then return end
        local now = os.clock()
        if action ~= "BlockEnd" and now - (lastRemoteAt[player] or 0) < 0.025 then return end
        lastRemoteAt[player] = now
        local state = states[player]
        if not state then return end
        if action == "Equip" and typeof(payload) == "string" then
            MeleeCombatService.Equip(player, payload)
        elseif action == "Attack" then
            if typeof(payload) == "Vector3" then
                state.aimDirection = payload
            else
                state.aimDirection = nil
            end
            attack(player)
        elseif action == "BlockStart" then
            local shield = getShield(player)
            if shield and shield.Family == "Shield" then
                state.blocking = true
                state.blockStarted = now
            end
        elseif action == "BlockEnd" then
            state.blocking = false
        end
    end)
    local function bind(player)
        states[player] = {lastAttack=0, blocking=false, blockStarted=0}
        player.CharacterAdded:Connect(function()
            task.defer(function()
                if player.Parent == Players then MeleeCombatService.Equip(player, Config.StartingWeapon) end
            end)
        end)
        if player.Character then MeleeCombatService.Equip(player, Config.StartingWeapon) end
    end
    Players.PlayerAdded:Connect(bind)
    Players.PlayerRemoving:Connect(function(player)
        states[player] = nil
        lastRemoteAt[player] = nil
    end)
    for _, player in ipairs(Players:GetPlayers()) do bind(player) end
end

return MeleeCombatService
