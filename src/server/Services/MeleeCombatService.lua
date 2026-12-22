--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config.MeleeWeaponConfig)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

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

local function getShield(player)\n    local state = states[player]\n    local character = player.Character\n    if not state or not state.shieldId or not character then return nil end\n    local shield = character:FindFirstChild("SWORDMASTERS_EquippedShield")\n    if not shield then return nil end\n    return Config.Weapons[state.shieldId]\nend\n\nlocal function createShield(player, id, def)\n    local character = player.Character\n    local leftArm = character and character:FindFirstChild("Left Arm")\n    if not character or not leftArm or not leftArm:IsA("BasePart") then return false end\n    local old = character:FindFirstChild("SWORDMASTERS_EquippedShield")\n    if old then old:Destroy() end\n    local model = Instance.new("Model")\n    model.Name = "SWORDMASTERS_EquippedShield"\n    model:SetAttribute("MeleeShieldId", id)\n    local shield = makePart(model, "ShieldBody", Vector3.new(0.28, 2.5, 1.7), leftArm.CFrame * CFrame.new(0, -0.05, -0.58), def.Color, def.Material)\n    local boss = makePart(model, "ShieldBoss", Vector3.new(0.42, 0.42, 0.2), shield.CFrame * CFrame.new(0, 0, -0.92), Color3.fromRGB(170,145,91), Enum.Material.Metal, Enum.PartType.Ball)\n    local weldBody = Instance.new("WeldConstraint")\n    weldBody.Part0 = leftArm\n    weldBody.Part1 = shield\n    weldBody.Parent = shield\n    local weldBoss = Instance.new("WeldConstraint")\n    weldBoss.Part0 = shield\n    weldBoss.Part1 = boss\n    weldBoss.Parent = boss\n    model.Parent = character\n    return true\nend\n\nlocal function armorMultiplier(model)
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
    local _, shieldId
    if victimPlayer then _, shieldId = getEquipped(victimPlayer) end
    local shieldDef = shieldId and Config.Weapons[shieldId]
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
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {character}
        local origin = head.Position
        local direction = root.CFrame.LookVector
        local result = workspace:Raycast(origin, direction * 350, params)
        local finish = result and result.Position or (origin + direction * 350)
        local distance = (finish - origin).Magnitude
        local tracer = Instance.new("Part")
        tracer.Name = "SWORDMASTERS_ArrowTrace"
        tracer.Anchored = true
        tracer.CanCollide = false
        tracer.CanTouch = false
        tracer.CanQuery = false
        tracer.Material = Enum.Material.Wood
        tracer.Color = Color3.fromRGB(139,105,64)
        tracer.Size = Vector3.new(0.08,0.08,math.max(0.2,distance))
        tracer.CFrame = CFrame.lookAt((origin + finish) * 0.5, finish)
        tracer.Parent = workspace
        Debris:AddItem(tracer, 0.12)
        local model = result and result.Instance:FindFirstAncestorOfClass("Model")
        local target = model and model:FindFirstChildOfClass("Humanoid")
        if model and target and target ~= humanoid then applyDamage(player, model, target, def.Damage, root) end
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
    for _, part in ipairs(hitParts) do
        local model = part:FindFirstAncestorOfClass("Model")
        local target = model and model:FindFirstChildOfClass("Humanoid")
        local targetRoot = model and model:FindFirstChild("HumanoidRootPart")
        if model and target and targetRoot and target.Health > 0 and target ~= humanoid and not hitHumanoids[target] then
            hitHumanoids[target] = true
            applyDamage(player, model, target, def.Damage, root)
        end
    end
    if MeleeCombatService.StateRemote then MeleeCombatService.StateRemote:FireClient(player, "Attack", id) end
end

function MeleeCombatService.Equip(player, id)
    local def = Config.Weapons[id]
    if not def or not player.Character then return false end
    local backpack = player:FindFirstChildOfClass("Backpack")
    if not backpack then return false end
    for _, container in ipairs({backpack, player.Character}) do
        for _, item in ipairs(container:GetChildren()) do
            if item:IsA("Tool") and item:GetAttribute("MeleeWeaponId") then item:Destroy() end
        end
    end
    local tool = createTool(id, def)
    tool.Parent = backpack
    states[player] = states[player] or {lastAttack=0, blocking=false, blockStarted=0}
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
            attack(player)
        elseif action == "BlockStart" then
            local _, shieldId = getEquipped(player)
            local shield = shieldId and Config.Weapons[shieldId]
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
