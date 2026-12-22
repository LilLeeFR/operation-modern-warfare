local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local NPCService = require(script.Parent.NPCService)

local SandboxService = {}
local MAX_OBJECTS_PER_PLAYER = 20
local MAX_OBJECTS_TOTAL = 80
local REQUEST_INTERVAL = 0.45
local SAVE_INTERVAL = 60
local SAVE_RETRIES = 3
local MAX_SAVED_COORDINATE = 2200
local sandboxStore = DataStoreService:GetDataStore("SWORDMASTERS_SANDBOX_PROPS_V1")
local spawnedByPlayer: {[number]: {Model}} = {}
local lastRequestAt: {[number]: number} = {}
local saving: {[number]: boolean} = {}
local loading: {[number]: boolean} = {}
local leaving: {[number]: boolean} = {}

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
        local npcOwned, npcTotal, npcMaximum, npcWorldMaximum = NPCService.GetSandboxCount(player)
        remote:FireClient(player, {
            Success = success,
            Message = message,
            OwnedCount = count,
            Maximum = MAX_OBJECTS_PER_PLAYER,
            NpcOwnedCount = npcOwned,
            NpcMaximum = npcMaximum,
            NpcTotalCount = npcTotal,
            NpcWorldMaximum = npcWorldMaximum,
        })
    end
end

local function findGroundPosition(origin: Vector3, player: Player): Vector3
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local excluded = {}
    for _, otherPlayer in ipairs(Players:GetPlayers()) do
        if otherPlayer.Character then table.insert(excluded, otherPlayer.Character) end
    end
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    if world then
        local spawned = world:FindFirstChild("SpawnedObjects")
        local npcs = world:FindFirstChild("NPCs")
        if spawned then table.insert(excluded, spawned) end
        if npcs then table.insert(excluded, npcs) end
    end
    params.FilterDescendantsInstances = excluded
    local result = Workspace:Raycast(origin + Vector3.new(0, 12, 0), Vector3.new(0, -80, 0), params)
    return result and result.Position or origin
end

local function findDropPosition(player: Player, model: Model, root: BasePart, part: BasePart): Vector3
    local character = player.Character
    local target = root.Position + root.CFrame.LookVector * 6
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local excluded = {model}
    for _, otherPlayer in ipairs(Players:GetPlayers()) do
        if otherPlayer.Character then table.insert(excluded, otherPlayer.Character) end
    end
    params.FilterDescendantsInstances = excluded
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
        if model:GetAttribute("SwordmastersHeldByUserId") ~= nil then
            notify(actor, false, "Release the physics-held prop first.", #getOwnedObjects(actor))
            return
        end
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

local function createObjectAtPosition(player: Player, kind: string, position: Vector3, silent: boolean?): boolean
    if not GameConfig.Sandbox.AllowObjectManipulation then return false end
    local definition = OBJECTS[kind]
    if not definition then
        if not silent then notify(player, false, "That object is not available.", #getOwnedObjects(player)) end
        return false
    end
    local owned = getOwnedObjects(player)
    if #owned >= MAX_OBJECTS_PER_PLAYER or countAllObjects() >= MAX_OBJECTS_TOTAL then
        if not silent then notify(player, false, "The sandbox object limit has been reached.", #owned) end
        return false
    end
    local spawnedFolder = getSpawnedFolder()
    if not spawnedFolder then
        if not silent then notify(player, false, "The world object folder is not ready.", #owned) end
        return false
    end

    local model = Instance.new("Model")
    model.Name = "PlayerSandboxObject"
    model:SetAttribute("OwnerUserId", player.UserId)
    model:SetAttribute("ObjectKind", kind)
    model:SetAttribute("SwordmastersPhysicsObject", true)

    local part = Instance.new("Part")
    part.Name = definition.DisplayName
    part:SetAttribute("SwordmastersPhysicsObject", true)
    part.Size = definition.Size
    part.Shape = definition.Shape
    part.Material = definition.Material
    part.Color = definition.Color
    part.Anchored = false
    part.CanCollide = true
    part.CanTouch = false
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.CFrame = CFrame.new(position)
    if kind == "Barrel" then
        part.CFrame *= CFrame.Angles(0, 0, math.rad(90))
    end
    part.Parent = model
    model.PrimaryPart = part
    model.Parent = spawnedFolder

    local canSetOwner = part:CanSetNetworkOwnership()
    if canSetOwner then part:SetNetworkOwner(nil) end
    table.insert(owned, model)
    attachCarryPrompt(model, part, player, definition.DisplayName)
    if not silent then notify(player, true, definition.DisplayName .. " spawned.", #owned) end
    return true
end

local function spawnObject(player: Player, kind: string)
    if not GameConfig.Sandbox.AllowObjectManipulation then
        notify(player, false, "Object spawning is disabled.", #getOwnedObjects(player))
        return
    end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
        notify(player, false, "Your character is not ready yet.", #getOwnedObjects(player))
        return
    end

    local target = root.Position + root.CFrame.LookVector * 12
    local ground = findGroundPosition(target, player)
    local spawnPosition = ground + Vector3.new(0, (OBJECTS[kind] and OBJECTS[kind].Size.Y or 4) / 2 + 0.15, 0)
    createObjectAtPosition(player, kind, spawnPosition, false)
end

local function clearOwnedObjects(player: Player)
    local owned = getOwnedObjects(player)
    for _, model in ipairs(owned) do
        if model and model.Parent then model:Destroy() end
    end
    table.clear(owned)
    notify(player, true, "Your spawned objects were cleared.", 0)
end

local function isFinite(value: any): boolean
    return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function savePlayer(player: Player): boolean
    local userId = player.UserId
    while loading[userId] or saving[userId] do task.wait(0.1) end
    saving[userId] = true
    releaseHeldObjects(player)

    local props = {}
    for _, model in ipairs(getOwnedObjects(player)) do
        local part = model.PrimaryPart
        local kind = model:GetAttribute("ObjectKind")
        local definition = type(kind) == "string" and OBJECTS[kind] or nil
        if model.Parent and part and part:IsA("BasePart") and definition then
            local position = part.Position
            if isFinite(position.X) and isFinite(position.Y) and isFinite(position.Z)
                and math.abs(position.X) <= MAX_SAVED_COORDINATE
                and math.abs(position.Z) <= MAX_SAVED_COORDINATE
                and position.Y >= -100 and position.Y <= 700 then
                table.insert(props, {
                    Kind = kind,
                    X = math.floor(position.X * 10 + 0.5) / 10,
                    Y = math.floor(position.Y * 10 + 0.5) / 10,
                    Z = math.floor(position.Z * 10 + 0.5) / 10,
                })
            end
        end
    end

    local payload = {
        Version = 1,
        Props = props,
        SavedAt = os.time(),
    }
    local success = false
    local lastError = nil
    for attempt = 1, SAVE_RETRIES do
        local ok, result = pcall(function()
            return sandboxStore:UpdateAsync("player_" .. tostring(userId), function()
                return payload
            end)
        end)
        if ok then
            success = true
            break
        end
        lastError = result
        task.wait(attempt * 1.5)
    end
    saving[userId] = nil
    if not success then
        warn("[SWORDMASTERS] Sandbox prop save failed for user " .. tostring(userId) .. ": " .. tostring(lastError))
    end
    return success
end

local function loadPlayerObjects(player: Player)
    local userId = player.UserId
    if loading[userId] then return end
    loading[userId] = true
    local success, data = pcall(function()
        return sandboxStore:GetAsync("player_" .. tostring(userId))
    end)
    if not success then
        warn("[SWORDMASTERS] Sandbox prop load failed for user " .. tostring(userId) .. ": " .. tostring(data))
        loading[userId] = nil
        return
    end

    if type(data) == "table" and data.Version == 1 and type(data.Props) == "table" then
        local restored = 0
        for index = 1, math.min(#data.Props, MAX_OBJECTS_PER_PLAYER) do
            if leaving[userId] or player.Parent ~= Players then break end
            local entry = data.Props[index]
            if type(entry) == "table" and type(entry.Kind) == "string"
                and OBJECTS[entry.Kind] and isFinite(entry.X) and isFinite(entry.Y) and isFinite(entry.Z)
                and math.abs(entry.X) <= MAX_SAVED_COORDINATE
                and math.abs(entry.Z) <= MAX_SAVED_COORDINATE
                and entry.Y >= -100 and entry.Y <= 700 then
                if createObjectAtPosition(player, entry.Kind, Vector3.new(entry.X, entry.Y, entry.Z), true) then
                    restored += 1
                end
            end
        end
        if restored > 0 then
            notify(player, true, tostring(restored) .. " saved sandbox props restored.", restored)
        end
    end
    loading[userId] = nil
end

function SandboxService.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local request = remotes:WaitForChild(RemoteNames.SandboxRequest)
    assert(request:IsA("RemoteEvent"), "SandboxRequest must be a RemoteEvent")

    request.OnServerEvent:Connect(function(player: Player, action: any, payload: any)
        if type(action) ~= "string" or (payload ~= nil and type(payload) ~= "table") then return end
        local now = os.clock()
        local previous = lastRequestAt[player.UserId] or 0
        if now - previous < REQUEST_INTERVAL then return end
        lastRequestAt[player.UserId] = now

        if action == "Spawn" then
            local kind = payload and payload.Kind
            if type(kind) ~= "string" then
                notify(player, false, "Invalid object request.", #getOwnedObjects(player))
                return
            end
            spawnObject(player, kind)
        elseif action == "SpawnVillager" then
            local kind = payload and payload.Kind
            if type(kind) ~= "string" then
                notify(player, false, "Invalid peaceful NPC request.", #getOwnedObjects(player))
                return
            end
            local success, message = NPCService.SpawnSandboxCivilian(player, kind)
            notify(player, success, message, #getOwnedObjects(player))
        elseif action == "GetStatus" then
            notify(player, true, "Sandbox ready.", #getOwnedObjects(player))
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
        leaving[player.UserId] = nil
        player.CharacterRemoving:Connect(function()
            releaseHeldObjects(player)
        end)
        task.spawn(loadPlayerObjects, player)
    end
    Players.PlayerAdded:Connect(bindPlayer)
    for _, player in ipairs(Players:GetPlayers()) do bindPlayer(player) end

    Players.PlayerRemoving:Connect(function(player)
        leaving[player.UserId] = true
        releaseHeldObjects(player)
        savePlayer(player)
        local owned = getOwnedObjects(player)
        for _, model in ipairs(owned) do
            if model and model.Parent then model:Destroy() end
        end
        spawnedByPlayer[player.UserId] = nil
        lastRequestAt[player.UserId] = nil
        loading[player.UserId] = nil
    end)

    task.spawn(function()
        while true do
            task.wait(SAVE_INTERVAL)
            for _, player in ipairs(Players:GetPlayers()) do
                task.spawn(savePlayer, player)
            end
        end
    end)

    game:BindToClose(function()
        local activePlayers = Players:GetPlayers()
        local finished = 0
        for _, player in ipairs(activePlayers) do
            task.spawn(function()
                savePlayer(player)
                finished += 1
            end)
        end
        local deadline = os.clock() + 25
        while finished < #activePlayers and os.clock() < deadline do
            task.wait(0.1)
        end
    end)
end

return SandboxService
