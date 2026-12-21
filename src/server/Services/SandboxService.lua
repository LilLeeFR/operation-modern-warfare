local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local SandboxService = {}
local MAX_OBJECTS_PER_PLAYER = 20
local MAX_OBJECTS_TOTAL = 80
local REQUEST_INTERVAL = 0.45
local spawnedByPlayer: {[number]: {Model}} = {}
local lastRequestAt: {[number]: number} = {}

local OBJECTS = {
    WoodenCrate = {
        DisplayName = "Wooden crate",
        Size = Vector3.new(4, 4, 4),
        Material = Enum.Material.WoodPlanks,
        Color = Color3.fromRGB(126, 91, 58),
        Shape = Enum.PartType.Block,
    },
    StoneBlock = {
        DisplayName = "Stone block",
        Size = Vector3.new(4, 4, 4),
        Material = Enum.Material.Cobblestone,
        Color = Color3.fromRGB(116, 113, 105),
        Shape = Enum.PartType.Block,
    },
    Barrel = {
        DisplayName = "Barrel",
        Size = Vector3.new(3, 4, 3),
        Material = Enum.Material.Wood,
        Color = Color3.fromRGB(104, 69, 42),
        Shape = Enum.PartType.Cylinder,
    },
}

local function getSpawnedFolder(): Folder?
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local folder = world and world:FindFirstChild("SpawnedObjects")
    return folder and folder:IsA("Folder") and folder or nil
end

local function countAllObjects(): number
    local folder = getSpawnedFolder()
    return folder and #folder:GetChildren() or 0
end

local function getOwnedObjects(player: Player): {Model}
    local owned = spawnedByPlayer[player.UserId]
    if not owned then
        owned = {}
        spawnedByPlayer[player.UserId] = owned
    end
    for index = #owned, 1, -1 do
        if not owned[index] or not owned[index].Parent then
            table.remove(owned, index)
        end
    end
    return owned
end

local function notify(player: Player, success: boolean, message: string, count: number)
    local folder = ReplicatedStorage:FindFirstChild("Remotes")
    local remote = folder and folder:FindFirstChild(RemoteNames.SandboxState)
    if remote and remote:IsA("RemoteEvent") then
        remote:FireClient(player, {
            Success = success,
            Message = message,
            OwnedCount = count,
            Maximum = MAX_OBJECTS_PER_PLAYER,
        })
    end
end

local function findGroundPosition(origin: Vector3): Vector3
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {Workspace:FindFirstChild("SWORDMASTERS_World")}
    local result = Workspace:Raycast(origin + Vector3.new(0, 12, 0), Vector3.new(0, -80, 0), params)
    return result and result.Position or origin
end

local function findDropPosition(player: Player, model: Model, root: BasePart, part: BasePart): Vector3
    local character = player.Character
    local target = root.Position + root.CFrame.LookVector * 6
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character, model}
    local result = Workspace:Raycast(target + Vector3.new(0, 12, 0), Vector3.new(0, -70, 0), params)
    if result then
        return result.Position + Vector3.new(0, part.Size.Y / 2 + 0.12, 0)
    end
    return target
end

local function releaseHeldObjects(player: Player)
    for _, model in ipairs(getOwnedObjects(player)) do
        if model:GetAttribute("HeldByUserId") == player.UserId then
            local part = model.PrimaryPart
            if part and part:IsA("BasePart") then
                local weld = part:FindFirstChild("SandboxCarryWeld")
                if weld then weld:Destroy() end
                part.CanCollide = true
                part.Massless = false
                local prompt = part:FindFirstChild("SandboxCarryPrompt")
                if prompt and prompt:IsA("ProximityPrompt") then
                    prompt.ActionText = "Pick up"
                end
                local canSetOwner = part:CanSetNetworkOwnership()
                if canSetOwner then part:SetNetworkOwner(nil) end
            end
            model:SetAttribute("HeldByUserId", nil)
        end
    end
end

local function attachCarryPrompt(model: Model, part: BasePart, owner: Player, displayName: string)
    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "SandboxCarryPrompt"
    prompt.ActionText = "Pick up"
    prompt.ObjectText = displayName
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 10
    prompt.RequiresLineOfSight = true
    prompt.Parent = part

    prompt.Triggered:Connect(function(actor: Player)
        if actor.UserId ~= owner.UserId then
            notify(actor, false, "Only the player who spawned this prop can carry it.", #getOwnedObjects(actor))
            return
        end
        local character = actor.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then return end
        if (root.Position - part.Position).Magnitude > 12 then return end

        local heldBy = model:GetAttribute("HeldByUserId")
        if heldBy == actor.UserId then
            local weld = part:FindFirstChild("SandboxCarryWeld")
            if weld then weld:Destroy() end
            part.CFrame = CFrame.new(findDropPosition(actor, model, root, part))
            if model:GetAttribute("ObjectKind") == "Barrel" then
                part.CFrame *= CFrame.Angles(0, 0, math.rad(90))
            end
            part.CanCollide = true
            part.Massless = false
            model:SetAttribute("HeldByUserId", nil)
            prompt.ActionText = "Pick up"
            local canSetOwner = part:CanSetNetworkOwnership()
            if canSetOwner then part:SetNetworkOwner(nil) end
            notify(actor, true, displayName .. " placed.", #getOwnedObjects(actor))
        elseif heldBy == nil then
            part.CanCollide = false
            part.Massless = true
            part.CFrame = root.CFrame * CFrame.new(0, 0, -4)
            if model:GetAttribute("ObjectKind") == "Barrel" then
                part.CFrame *= CFrame.Angles(0, 0, math.rad(90))
            end
            local weld = Instance.new("WeldConstraint")
            weld.Name = "SandboxCarryWeld"
            weld.Part0 = root
            weld.Part1 = part
            weld.Parent = part
            model:SetAttribute("HeldByUserId", actor.UserId)
            prompt.ActionText = "Put down"
            notify(actor, true, displayName .. " picked up.", #getOwnedObjects(actor))
        else
            notify(actor, false, "That prop is already being carried.", #getOwnedObjects(actor))
        end
    end)
end

local function spawnObject(player: Player, kind: string)
    if not GameConfig.Sandbox.AllowObjectManipulation then
        notify(player, false, "Object spawning is disabled.", #getOwnedObjects(player))
        return
    end
    local definition = OBJECTS[kind]
    if not definition then
        notify(player, false, "That object is not available.", #getOwnedObjects(player))
        return
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
        notify(player, false, "Your character is not ready yet.", #getOwnedObjects(player))
        return
    end

    local owned = getOwnedObjects(player)
    if #owned >= MAX_OBJECTS_PER_PLAYER or countAllObjects() >= MAX_OBJECTS_TOTAL then
        notify(player, false, "The sandbox object limit has been reached.", #owned)
        return
    end

    local forward = root.CFrame.LookVector
    local target = root.Position + forward * 12
    local ground = findGroundPosition(target)
    local spawnPosition = ground + Vector3.new(0, definition.Size.Y / 2 + 0.15, 0)

    local spawnedFolder = getSpawnedFolder()
    if not spawnedFolder then
        notify(player, false, "The world object folder is not ready.", #owned)
        return
    end

    local model = Instance.new("Model")
    model.Name = "PlayerSandboxObject"
    model:SetAttribute("OwnerUserId", player.UserId)
    model:SetAttribute("ObjectKind", kind)

    local part = Instance.new("Part")
    part.Name = definition.DisplayName
    part.Size = definition.Size
    part.Shape = definition.Shape
    part.Material = definition.Material
    part.Color = definition.Color
    part.Anchored = false
    part.CanCollide = true
    part.CanTouch = false
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.CFrame = CFrame.new(spawnPosition)
    if kind == "Barrel" then
        part.CFrame *= CFrame.Angles(0, 0, math.rad(90))
    end
    part.Parent = model
    model.PrimaryPart = part
    model.Parent = spawnedFolder

    local canSetOwner = part:CanSetNetworkOwnership()
    if canSetOwner then
        part:SetNetworkOwner(nil)
    end
    table.insert(owned, model)
    attachCarryPrompt(model, part, player, definition.DisplayName)
    notify(player, true, definition.DisplayName .. " spawned.", #owned)
end

local function clearOwnedObjects(player: Player)
    local owned = getOwnedObjects(player)
    for _, model in ipairs(owned) do
        if model and model.Parent then
            model:Destroy()
        end
    end
    table.clear(owned)
    notify(player, true, "Your spawned objects were cleared.", 0)
end

function SandboxService.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local request = remotes:WaitForChild(RemoteNames.SandboxRequest)
    assert(request:IsA("RemoteEvent"), "SandboxRequest must be a RemoteEvent")

    request.OnServerEvent:Connect(function(player: Player, action: any, payload: any)
        if type(action) ~= "string" or (payload ~= nil and type(payload) ~= "table") then
            return
        end
        local now = os.clock()
        local previous = lastRequestAt[player.UserId] or 0
        if now - previous < REQUEST_INTERVAL then
            return
        end
        lastRequestAt[player.UserId] = now

        if action == "Spawn" then
            local kind = payload and payload.Kind
            if type(kind) ~= "string" then
                notify(player, false, "Invalid object request.", #getOwnedObjects(player))
                return
            end
            spawnObject(player, kind)
        elseif action == "ClearOwned" then
            if GameConfig.Sandbox.RequireResetConfirmation and (not payload or payload.Confirmed ~= true) then
                notify(player, false, "Confirm the clear action in the sandbox menu.", #getOwnedObjects(player))
                return
            end
            clearOwnedObjects(player)
        else
            notify(player, false, "Unknown sandbox action.", #getOwnedObjects(player))
        end
    end)

    local function bindPlayer(player: Player)
        player.CharacterRemoving:Connect(function()
            releaseHeldObjects(player)
        end)
    end
    Players.PlayerAdded:Connect(bindPlayer)
    for _, player in ipairs(Players:GetPlayers()) do bindPlayer(player) end

    Players.PlayerRemoving:Connect(function(player)
        releaseHeldObjects(player)
        local owned = getOwnedObjects(player)
        for _, model in ipairs(owned) do
            if model and model.Parent then model:Destroy() end
        end
        spawnedByPlayer[player.UserId] = nil
        lastRequestAt[player.UserId] = nil
    end)
end

return SandboxService
