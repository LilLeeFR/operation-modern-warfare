local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local BuildingInteractionService = {}
local configuredDoors = setmetatable({}, {__mode = "k"})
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

function BuildingInteractionService.Initialize()
    local world = Workspace:WaitForChild("SWORDMASTERS_World")
    local buildings = world:WaitForChild("Buildings")
    for _, descendant in ipairs(buildings:GetDescendants()) do
        if descendant:IsA("BasePart") and descendant.Name == "Door" then
            configureDoor(descendant)
        end
    end
    buildings.DescendantAdded:Connect(function(descendant)
        if descendant:IsA("BasePart") and descendant.Name == "Door" then
            task.defer(configureDoor, descendant)
        end
    end)
    Players.PlayerRemoving:Connect(function(player)
        lastUseAt[player] = nil
    end)
end

return BuildingInteractionService
