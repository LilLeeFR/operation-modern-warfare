--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config.PhysicsConfig)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local PhysicsService = {}
local heldByPlayer = {}
local lastRequestAt = {}
local stateRemote: RemoteEvent

local function notify(player: Player, message: string, success: boolean)
    if stateRemote then stateRemote:FireClient(player, {Message = message, Success = success}) end
end

local function validDirection(value: any): Vector3?
    if typeof(value) ~= "Vector3" then return nil end
    if value.X ~= value.X or value.Y ~= value.Y or value.Z ~= value.Z then return nil end
    if value.Magnitude < 0.5 or value.Magnitude > 1.5 then return nil end
    return value.Unit
end

local function getPhysicsPart(hit: Instance?): BasePart?
    if not hit or not hit:IsA("BasePart") then return nil end
    if hit:GetAttribute("SwordmastersPhysicsObject") ~= true then return nil end
    if hit.Anchored or hit.AssemblyMass > Config.MaximumObjectMass then return nil end
    local model = hit:FindFirstAncestorOfClass("Model")
    if not model or model:GetAttribute("SwordmastersPhysicsObject") ~= true then return nil end
    return hit
end

local function getAimHit(player: Player, direction: Vector3): BasePart?
    local character = player.Character
    local head = character and character:FindFirstChild("Head")
    if not head or not head:IsA("BasePart") then return nil end
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then return nil end
    if root.CFrame.LookVector:Dot(direction) < Config.AimDotMinimum then return nil end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character}
    local result = Workspace:Raycast(head.Position, direction * Config.MaximumGrabDistance, params)
    return result and getPhysicsPart(result.Instance) or nil
end

local function release(player: Player, throwDirection: Vector3?)
    local held = heldByPlayer[player]
    if not held then return false end
    heldByPlayer[player] = nil

    if held.alignPosition then held.alignPosition:Destroy() end
    if held.alignOrientation then held.alignOrientation:Destroy() end
    if held.objectAttachment then held.objectAttachment:Destroy() end
    if held.targetAttachment then held.targetAttachment:Destroy() end

    local part = held.part
    local model = part and part:FindFirstAncestorOfClass("Model")
    if model then model:SetAttribute("SwordmastersHeldByUserId", nil) end
    if part and part.Parent then
        part.CanCollide = held.originalCanCollide
        part.Massless = held.originalMassless
        if part:CanSetNetworkOwnership() then part:SetNetworkOwner(nil) end
        if throwDirection then
            local mass = math.clamp(part.AssemblyMass, 1, Config.MaximumObjectMass)
            part:ApplyImpulse(throwDirection * mass * Config.ThrowSpeed + Vector3.new(0, mass * 12, 0))
            part:ApplyAngularImpulse(Vector3.new(0, mass * 5, 0))
        end
    end
    return true
end

local function grab(player: Player, direction: Vector3)
    if heldByPlayer[player] then
        notify(player, "You are already holding an object.", false)
        return
    end
    local part = getAimHit(player, direction)
    if not part then
        notify(player, "Aim at a movable sandbox prop within reach.", false)
        return
    end
    local model = part:FindFirstAncestorOfClass("Model")
    if not model or model:GetAttribute("OwnerUserId") ~= player.UserId then
        notify(player, "You can only manipulate props you spawned.", false)
        return
    end
    if model:GetAttribute("HeldByUserId") ~= nil then
        notify(player, "Put down this prop before using physics grab.", false)
        return
    end
    if model:GetAttribute("SwordmastersHeldByUserId") ~= nil then
        notify(player, "That prop is already being held.", false)
        return
    end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then return end
    if (part.Position - root.Position).Magnitude > Config.MaximumGrabDistance then return end

    local objectAttachment = Instance.new("Attachment")
    objectAttachment.Name = "SwordmastersPhysicsGrabPoint"
    objectAttachment.Parent = part
    local targetAttachment = Instance.new("Attachment")
    targetAttachment.Name = "SwordmastersPhysicsTarget"
    targetAttachment.Parent = root

    local alignPosition = Instance.new("AlignPosition")
    alignPosition.Name = "SwordmastersPhysicsPosition"
    alignPosition.Attachment0 = objectAttachment
    alignPosition.Attachment1 = targetAttachment
    alignPosition.ApplyAtCenterOfMass = true
    alignPosition.MaxForce = Config.MaximumForce
    alignPosition.MaxVelocity = Config.MaximumVelocity
    alignPosition.Responsiveness = Config.Responsiveness
    alignPosition.RigidityEnabled = false
    alignPosition.ReactionForceEnabled = false
    alignPosition.Parent = part

    local alignOrientation = Instance.new("AlignOrientation")
    alignOrientation.Name = "SwordmastersPhysicsOrientation"
    alignOrientation.Attachment0 = objectAttachment
    alignOrientation.Attachment1 = targetAttachment
    alignOrientation.MaxTorque = Config.MaximumForce
    alignOrientation.Responsiveness = Config.Responsiveness
    alignOrientation.RigidityEnabled = false
    alignOrientation.ReactionTorqueEnabled = false
    alignOrientation.Parent = part

    local localTarget = root.CFrame:PointToObjectSpace(root.Position + direction * Config.HoldDistance + Vector3.new(0, Config.HoldHeight, 0))
    targetAttachment.Position = localTarget
    targetAttachment.CFrame = CFrame.new(localTarget) * root.CFrame:ToObjectSpace(part.CFrame).Rotation

    local originalCanCollide = part.CanCollide
    local originalMassless = part.Massless
    part.CanCollide = false
    part.Massless = true
    if part:CanSetNetworkOwnership() then part:SetNetworkOwner(nil) end

    heldByPlayer[player] = {
        part = part,
        alignPosition = alignPosition,
        alignOrientation = alignOrientation,
        objectAttachment = objectAttachment,
        targetAttachment = targetAttachment,
        originalCanCollide = originalCanCollide,
        originalMassless = originalMassless,
    }
    model:SetAttribute("SwordmastersHeldByUserId", player.UserId)
    notify(player, "Object grabbed. G to release, H to throw.", true)
end

local function moveHeld(player: Player, direction: Vector3)
    local held = heldByPlayer[player]
    if not held or not held.part.Parent then
        release(player)
        notify(player, "The held object is no longer available.", false)
        return
    end
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then
        release(player)
        notify(player, "Object released because the character is unavailable.", false)
        return
    end
    local worldTarget = root.Position + direction * Config.HoldDistance + Vector3.new(0, Config.HoldHeight, 0)
    local localTarget = root.CFrame:PointToObjectSpace(worldTarget)
    held.targetAttachment.Position = localTarget
    held.targetAttachment.CFrame = CFrame.new(localTarget) * root.CFrame:ToObjectSpace(held.part.CFrame).Rotation
end

local function applyImpulse(player: Player, direction: Vector3, pulling: boolean)
    local part = getAimHit(player, direction)
    if not part then
        notify(player, "Aim at one of your movable props.", false)
        return
    end
    local model = part:FindFirstAncestorOfClass("Model")
    if not model or model:GetAttribute("OwnerUserId") ~= player.UserId then
        notify(player, "You can only move props you spawned.", false)
        return
    end
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then return end
    local towardPlayer = root.Position - part.Position
    local vector = pulling and (towardPlayer.Magnitude > 0.01 and towardPlayer.Unit or Vector3.new(0, 1, 0)) or direction
    local mass = math.clamp(part.AssemblyMass, 1, Config.MaximumObjectMass)
    local magnitude = pulling and Config.PullImpulse or Config.PushImpulse
    if part:CanSetNetworkOwnership() then part:SetNetworkOwner(nil) end
    part:ApplyImpulse(vector * mass * magnitude)
    notify(player, pulling and "Object pulled." or "Object pushed.", true)
end

function PhysicsService.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local request = remotes:WaitForChild(RemoteNames.PhysicsRequest) :: RemoteEvent
    stateRemote = remotes:WaitForChild(RemoteNames.PhysicsState) :: RemoteEvent

    request.OnServerEvent:Connect(function(player: Player, action: any, payload: any)
        if type(action) ~= "string" then return end
        local now = os.clock()
        if action ~= "Release" and action ~= "Throw" and now - (lastRequestAt[player] or 0) < Config.RequestInterval then return end
        lastRequestAt[player] = now

        if action == "Release" then
            release(player)
        elseif action == "Grab" then
            local direction = validDirection(payload)
            if direction then grab(player, direction) end
        elseif action == "Move" then
            local direction = validDirection(payload)
            if direction then moveHeld(player, direction) end
        elseif action == "Throw" then
            local direction = validDirection(payload)
            if direction and release(player, direction) then notify(player, "Object thrown.", true) end
        elseif action == "Push" or action == "Pull" then
            local direction = validDirection(payload)
            if direction then applyImpulse(player, direction, action == "Pull") end
        end
    end)

    Players.PlayerRemoving:Connect(function(player)
        release(player)
        lastRequestAt[player] = nil
    end)
    Players.PlayerAdded:Connect(function(player)
        player.CharacterRemoving:Connect(function() release(player) end)
    end)
    for _, player in ipairs(Players:GetPlayers()) do
        player.CharacterRemoving:Connect(function() release(player) end)
    end
end

return PhysicsService
