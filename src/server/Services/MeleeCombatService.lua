--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Debris = game:GetService("Debris")
local Config = require(ReplicatedStorage.Shared.Config.MeleeWeaponConfig)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local MeleeCombatService = {}
local states: {[Player]: {lastAttack:number, blocking:boolean, blockStarted:number, weaponId:string}} = {}
local toolFolder: Folder

local function makePart(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?)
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

local function createTool(id: string, def)
    local tool = Instance.new("Tool")
    tool.Name = def.Name
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool:SetAttribute("MeleeWeaponId", id)
    local handle = makePart(tool, "Handle", Vector3.new(0.22, 1.1, 0.22), CFrame.new(), Color3.fromRGB(91,61,39), Enum.Material.Wood, Enum.PartType.Cylinder)
    local function welded(name, size, offset, color, material, shape)
        local part = makePart(tool, name, size, handle.CFrame * offset, color, material, shape)
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = handle
        weld.Part1 = part
        weld.Parent = part
        return part
    end
    if def.Shape == "Shield" then
        handle.Size = Vector3.new(0.28, 2.5, 1.7)
        handle.Color = def.Color
        handle.Material = def.Material
        welded("ShieldBoss", Vector3.new(0.42,0.42,0.2), CFrame.new(0,0,-0.9), Color3.fromRGB(170,145,91), Enum.Material.Metal, Enum.PartType.Ball)
        welded("ShieldRimTop", Vector3.new(0.12,2.6,1.82), CFrame.new(0,0,0), Color3.fromRGB(73,55,38), Enum.Material.Metal, nil)
    elseif def.Shape == "Bow" or def.Shape == "Crossbow" then
        welded("BowBody", Vector3.new(0.14,3.6,0.14), CFrame.new(0,0.1,0), def.Color, def.Material, nil)
        welded("BowGrip", Vector3.new(0.28,0.55,0.28), CFrame.new(0,-0.2,0), Color3.fromRGB(74,48,28), Enum.Material.Wood, nil)
        if def.Shape == "Crossbow" then welded("Crossbar", Vector3.new(2.4,0.18,0.2), CFrame.new(0,0.55,0), def.Color, def.Material, nil) end
    else
        local bladeLength = def.Reach * 0.55
        local bladeWidth = def.Shape == "Greatsword" and 0.42 or (def.Family == "Polearm" and 0.24 or 0.3)
        welded("WeaponBlade", Vector3.new(bladeWidth, bladeLength, 0.12), CFrame.new(0, bladeLength * 0.5 + 0.45, 0), def.Color, def.Material, nil)
        if def.Shape == "Axe" or def.Shape == "Halberd" then
            welded("AxeHead", Vector3.new(1.15,0.78,0.22), CFrame.new(0,bladeLength+0.35,0), def.Color, Enum.Material.Metal, nil)
        elseif def.Shape == "Hammer" then
            welded("HammerHead", Vector3.new(0.9,0.55,0.55), CFrame.new(0,bladeLength+0.3,0), def.Color, Enum.Material.Metal, nil)
        elseif def.Shape == "Mace" then
            welded("MaceHead", Vector3.new(0.6,0.6,0.6), CFrame.new(0,bladeLength+0.3,0), def.Color, Enum.Material.Metal, Enum.PartType.Ball)
        end
    end
    tool.Grip = def.Grip or CFrame.new()
    return tool
end

local function getEquipped(player: Player)
    local character = player.Character
    if not character then return nil end
    for _, child in ipairs(character:GetChildren()) do
        if child:IsA("Tool") and child:GetAttribute("MeleeWeaponId") then
            return child, child:GetAttribute("MeleeWeaponId")
        end
    end
    return nil
end

local function isFrontBlocked(victimRoot: BasePart, attackerPosition: Vector3)
    local offset = attackerPosition - victimRoot.Position
    if offset.Magnitude < 0.01 then return true end
    return victimRoot.CFrame.LookVector:Dot(offset.Unit) > 0.15
end

local function attack(player: Player)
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
        if target and target.Health > 0 and target ~= humanoid and targetRoot and not hitHumanoids[target] then
            hitHumanoids[target] = true
            local victimPlayer = Players:GetPlayerFromCharacter(model)
            local victimState = victimPlayer and states[victimPlayer]
            local blocked = victimState and victimState.blocking and isFrontBlocked(targetRoot, root.Position)
            if blocked then
                local parry = os.clock() - victimState.blockStarted <= Config.ParryWindow
                if parry then
                    state.lastAttack = now + 0.35
                    MeleeCombatService.StateRemote:FireClient(victimPlayer, "Parry")
                else
                    local armor = math.clamp(tonumber(model:GetAttribute("ArmorRating")) or 0, 0, 70) / 100\n                    target:TakeDamage(def.Damage * (1 - (shieldDef.BlockReduction or 0.68)) * (1 - armor))
                end
            else
                target:TakeDamage(def.Damage)
            end
        end
    end
    MeleeCombatService.StateRemote:FireClient(player, "Attack", id)
end

function MeleeCombatService.Equip(player: Player, id: string)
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
    states[player] = states[player] or {lastAttack=0, blocking=false, blockStarted=0, weaponId=id}
    states[player].weaponId = id
    return true
end

function MeleeCombatService.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local request = remotes:WaitForChild(RemoteNames.MeleeRequest) :: RemoteEvent
    MeleeCombatService.StateRemote = remotes:WaitForChild(RemoteNames.MeleeState) :: RemoteEvent
    toolFolder = ServerStorage:FindFirstChild("SWORDMASTERS_MeleeTemplates") :: Folder\n    if not toolFolder then toolFolder = Instance.new("Folder") end
    toolFolder.Name = "SWORDMASTERS_MeleeTemplates"
    toolFolder.Parent = ServerStorage
    request.OnServerEvent:Connect(function(player, action, payload)
        if typeof(action) ~= "string" then return end
        local state = states[player]
        if not state then return end
        if action == "Equip" and typeof(payload) == "string" then
            MeleeCombatService.Equip(player, payload)
        elseif action == "Attack" then
            attack(player)
        elseif action == "BlockStart" then
            state.blocking = true
            state.blockStarted = os.clock()
        elseif action == "BlockEnd" then
            state.blocking = false
        end
    end)
    local function bind(player: Player)
        states[player] = {lastAttack=0, blocking=false, blockStarted=0, weaponId=Config.StartingWeapon}
        player.CharacterAdded:Connect(function()
            task.defer(function()
                if player.Parent == Players then MeleeCombatService.Equip(player, Config.StartingWeapon) end
            end)
        end)
        if player.Character then MeleeCombatService.Equip(player, Config.StartingWeapon) end
    end
    Players.PlayerAdded:Connect(bind)
    Players.PlayerRemoving:Connect(function(player) states[player] = nil end)
    for _, player in ipairs(Players:GetPlayers()) do bind(player) end
end

return MeleeCombatService
