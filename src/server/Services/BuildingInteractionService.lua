local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local BuildingInteractionService = {}
local configuredDoors = setmetatable({}, {__mode = "k"})
local configuredChests = setmetatable({}, {__mode = "k"})
local lastUseAt = setmetatable({}, {__mode = "k"})

local function configureDoor(door: BasePart)
    if configuredDoors[door] or not door:IsDescendantOf(Workspace) then return end
    local building = door:FindFirstAncestorOfClass("Model")
    if not building then return end
    configuredDoors[door] = true

    local hingeAnchor = Instance.new("Part")
    hingeAnchor.Name = "DoorHingeAnchor"
    hingeAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
    hingeAnchor.Transparency = 1
    hingeAnchor.Anchored = true
    hingeAnchor.CanCollide = false
    hingeAnchor.CanTouch = false
    hingeAnchor.CanQuery = false
    hingeAnchor.CFrame = door.CFrame * CFrame.new(-door.Size.X / 2, 0, 0)
    hingeAnchor.Parent = building

    local doorAttachment = Instance.new("Attachment")
    doorAttachment.Name = "DoorHinge"
    doorAttachment.Position = Vector3.new(-door.Size.X / 2, 0, 0)
    doorAttachment.Axis = Vector3.new(0, 1, 0)
    doorAttachment.SecondaryAxis = Vector3.new(0, 0, -1)
    doorAttachment.Parent = door

    local anchorAttachment = Instance.new("Attachment")
    anchorAttachment.Name = "DoorHingeAnchorAttachment"
    anchorAttachment.Axis = Vector3.new(0, 1, 0)
    anchorAttachment.SecondaryAxis = Vector3.new(0, 0, -1)
    anchorAttachment.Parent = hingeAnchor

    local hinge = Instance.new("HingeConstraint")
    hinge.Name = "InteractiveDoorHinge"
    hinge.Attachment0 = doorAttachment
    hinge.Attachment1 = anchorAttachment
    hinge.ActuatorType = Enum.ActuatorType.Servo
    hinge.AngularSpeed = 2
    hinge.ServoMaxTorque = 100000
    hinge.LimitsEnabled = true
    hinge.LowerAngle = 0
    hinge.UpperAngle = 105
    hinge.TargetAngle = 0
    hinge.Parent = door

    local handle = building:FindFirstChild("DoorHandle", true)
    if handle and handle:IsA("BasePart") then
        handle.Anchored = false
        handle.CanCollide = false
        handle.CanTouch = false
        handle.CanQuery = false
        local handleWeld = Instance.new("WeldConstraint")
        handleWeld.Name = "DoorHandleWeld"
        handleWeld.Part0 = door
        handleWeld.Part1 = handle
        handleWeld.Parent = handle
    end

    door.Anchored = false
    door:SetAttribute("SwordmastersInteractiveDoor", true)
    door:SetAttribute("SwordmastersDoorOpen", false)

    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "OpenCloseDoor"
    prompt.ActionText = "Open"
    prompt.ObjectText = "Door"
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 10
    prompt.RequiresLineOfSight = true
    prompt.Parent = door

    prompt.Triggered:Connect(function(player: Player)
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then return end
        if (root.Position - door.Position).Magnitude > 12 then return end
        local now = os.clock()
        if now - (lastUseAt[player] or 0) < 0.35 then return end
        lastUseAt[player] = now

        local open = door:GetAttribute("SwordmastersDoorOpen") == true
        door:SetAttribute("SwordmastersDoorOpen", not open)
        hinge.TargetAngle = open and 0 or 105
        prompt.ActionText = open and "Open" or "Close"
    end)
end

local function configureChest(base: BasePart)
    if configuredChests[base] or not base:IsDescendantOf(Workspace) then return end
    local building = base:FindFirstAncestorOfClass("Model")
    local lid = building and building:FindFirstChild("StorageChestLid", true)
    if not building or not lid or not lid:IsA("BasePart") then return end
    configuredChests[base] = true

    local hingeAnchor = Instance.new("Part")
    hingeAnchor.Name = "ChestHingeAnchor"
    hingeAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
    hingeAnchor.Transparency = 1
    hingeAnchor.Anchored = true
    hingeAnchor.CanCollide = false
    hingeAnchor.CanTouch = false
    hingeAnchor.CanQuery = false
    hingeAnchor.CFrame = lid.CFrame * CFrame.new(0, 0, lid.Size.Z / 2)
    hingeAnchor.Parent = building

    local lidAttachment = Instance.new("Attachment")
    lidAttachment.Name = "ChestLidHinge"
    lidAttachment.Position = Vector3.new(0, 0, lid.Size.Z / 2)
    lidAttachment.Axis = Vector3.new(1, 0, 0)
    lidAttachment.SecondaryAxis = Vector3.new(0, 0, 1)
    lidAttachment.Parent = lid

    local anchorAttachment = Instance.new("Attachment")
    anchorAttachment.Name = "ChestHingeAnchorAttachment"
    anchorAttachment.Axis = Vector3.new(1, 0, 0)
    anchorAttachment.SecondaryAxis = Vector3.new(0, 0, 1)
    anchorAttachment.Parent = hingeAnchor

    local hinge = Instance.new("HingeConstraint")
    hinge.Name = "InteractiveChestHinge"
    hinge.Attachment0 = lidAttachment
    hinge.Attachment1 = anchorAttachment
    hinge.ActuatorType = Enum.ActuatorType.Servo
    hinge.AngularSpeed = 2
    hinge.ServoMaxTorque = 25000
    hinge.LimitsEnabled = true
    hinge.LowerAngle = 0
    hinge.UpperAngle = 105
    hinge.TargetAngle = 0
    hinge.Parent = lid
    lid.Anchored = false

    base:SetAttribute("SwordmastersInteractiveChest", true)
    base:SetAttribute("SwordmastersChestOpen", false)

    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "OpenCloseChest"
    prompt.ActionText = "Open"
    prompt.ObjectText = "Storage chest"
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 9
    prompt.RequiresLineOfSight = true
    prompt.Parent = base

    prompt.Triggered:Connect(function(player: Player)
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then return end
        if (root.Position - base.Position).Magnitude > 11 then return end
        local now = os.clock()
        if now - (lastUseAt[player] or 0) < 0.35 then return end
        lastUseAt[player] = now

        local open = base:GetAttribute("SwordmastersChestOpen") == true
        base:SetAttribute("SwordmastersChestOpen", not open)
        hinge.TargetAngle = open and 0 or 105
        prompt.ActionText = open and "Open" or "Close"
    end)
end

local function configureSeat(seat: Seat)
    if not seat:IsDescendantOf(Workspace) or seat:GetAttribute("SwordmastersUsableSeat") ~= true then return end
    if seat:FindFirstChild("UseInteriorSeat") then return end

    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "UseInteriorSeat"
    prompt.ActionText = "Sit"
    prompt.ObjectText = string.find(seat.Name, "Throne") and "Throne" or "Bench"
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 8
    prompt.RequiresLineOfSight = false
    prompt.Parent = seat

    local function refreshPrompt()
        local occupied = seat.Occupant ~= nil
        prompt.Enabled = not occupied
        prompt.ActionText = occupied and "Occupied" or "Sit"
    end

    seat:GetPropertyChangedSignal("Occupant"):Connect(refreshPrompt)
    prompt.Triggered:Connect(function(player: Player)
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then return end
        if (root.Position - seat.Position).Magnitude > 10 then return end
        if seat.Occupant ~= nil then
            refreshPrompt()
            return
        end
        seat:Sit(humanoid)
        task.defer(refreshPrompt)
    end)
    refreshPrompt()
end

function BuildingInteractionService.Initialize()
    local world = Workspace:WaitForChild("SWORDMASTERS_World")
    local buildings = world:WaitForChild("Buildings")
    for _, descendant in ipairs(buildings:GetDescendants()) do
        if descendant:IsA("BasePart") and descendant.Name == "Door" then
            configureDoor(descendant)
        elseif descendant:IsA("BasePart") and descendant.Name == "StorageChestBase" then
            configureChest(descendant)
        elseif descendant:IsA("Seat") and descendant:GetAttribute("SwordmastersUsableSeat") == true then
            configureSeat(descendant)
        end
    end
    buildings.DescendantAdded:Connect(function(descendant)
        if descendant:IsA("BasePart") and descendant.Name == "Door" then
            task.defer(configureDoor, descendant)
        elseif descendant:IsA("BasePart") and descendant.Name == "StorageChestBase" then
            task.defer(configureChest, descendant)
        elseif descendant:IsA("Seat") and descendant:GetAttribute("SwordmastersUsableSeat") == true then
            task.defer(configureSeat, descendant)
        end
    end)
    Players.PlayerRemoving:Connect(function(player)
        lastUseAt[player] = nil
    end)
end

return BuildingInteractionService
