local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local PlayerController = {}
local player = Players.LocalPlayer
local currentHumanoid: Humanoid? = nil
local sprinting = false
local crouching = false
local menuLocked = false
local baseHipHeight = 2
local baseCameraOffset = Vector3.zero
local poseJoints = {}
local crouchBlend = 0
local sprintBlend = 0

local function applyMovement()
    player:SetAttribute("IsSprinting", sprinting and not crouching and not menuLocked)
    player:SetAttribute("IsCrouching", crouching and not menuLocked)
    if not currentHumanoid or currentHumanoid.Health <= 0 then
        return
    end

    if menuLocked then
        currentHumanoid.WalkSpeed = 0
        currentHumanoid.JumpPower = 0
        currentHumanoid.HipHeight = baseHipHeight
        currentHumanoid.CameraOffset = baseCameraOffset
        return
    end

    if currentHumanoid.RigType == Enum.HumanoidRigType.R6 then
        currentHumanoid.HipHeight = baseHipHeight
    else
        currentHumanoid.HipHeight = math.max(0.5, baseHipHeight - (crouching and 0.65 or 0))
    end
    currentHumanoid.CameraOffset = baseCameraOffset + Vector3.new(0, crouching and -0.5 or 0, 0)
    currentHumanoid.JumpPower = crouching and 0 or GameConfig.Character.JumpPower
    if crouching then
        currentHumanoid.WalkSpeed = GameConfig.Character.CrouchSpeed
    elseif sprinting then
        currentHumanoid.WalkSpeed = GameConfig.Character.SprintSpeed
    else
        currentHumanoid.WalkSpeed = GameConfig.Character.WalkSpeed
    end

end

function PlayerController.SetMenuLocked(locked: boolean)
    menuLocked = locked
    if locked then
        sprinting = false
        crouching = false
    end
    applyMovement()
end

function PlayerController.SetSprinting(enabled: boolean)
    sprinting = enabled and not menuLocked
    if sprinting then
        crouching = false
    end
    applyMovement()
end

function PlayerController.SetCrouching(enabled: boolean)
    crouching = enabled and not menuLocked
    if crouching then
        sprinting = false
    end
    applyMovement()
end

function PlayerController.BindCharacter(character: Model)
    table.clear(poseJoints)
    for _, descendant in character:GetDescendants() do
        if descendant:IsA("Motor6D") then
            poseJoints[descendant.Name] = descendant
        end
    end
    currentHumanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
    if currentHumanoid then
        baseHipHeight = currentHumanoid.HipHeight
        baseCameraOffset = currentHumanoid.CameraOffset
    end
    sprinting = false
    crouching = false
    applyMovement()
end

local function updateMovementPose(deltaTime)
    deltaTime = math.min(deltaTime or 1 / 60, 0.05)
    local inVehicle = player:GetAttribute("InVehicle") == true
    local crouchTarget = crouching and not menuLocked and not inVehicle and 1 or 0
    local sprintTarget = sprinting and not crouching and not menuLocked and not inVehicle and 1 or 0
    crouchBlend += (crouchTarget - crouchBlend) * math.clamp(deltaTime * 10, 0, 1)
    sprintBlend += (sprintTarget - sprintBlend) * math.clamp(deltaTime * 9, 0, 1)
    if crouchBlend < 0.001 and sprintBlend < 0.001 then return end
    local function pose(name, crouchX, sprintX, crouchZ)
        local joint = poseJoints[name]
        if not joint or not joint.Parent then return end
        joint.Transform = joint.Transform * CFrame.Angles(math.rad(crouchX * crouchBlend + sprintX * sprintBlend), 0, math.rad(crouchZ * crouchBlend))
    end
    if currentHumanoid and currentHumanoid.RigType == Enum.HumanoidRigType.R6 then
        pose("RootJoint", 12, -4, 0)
        pose("Left Hip", -9, 0, -2)
        pose("Right Hip", -9, 0, 2)
        pose("Left Shoulder", -10, -6, -4)
        pose("Right Shoulder", -10, -6, 4)
    else
        pose("Waist", 13, -5, 0)
        pose("LeftHip", -24, 0, -3)
        pose("RightHip", -24, 0, 3)
        pose("LeftKnee", 48, 0, 0)
        pose("RightKnee", 48, 0, 0)
        pose("LeftAnkle", -22, 0, 0)
        pose("RightAnkle", -22, 0, 0)
        pose("LeftShoulder", -12, -7, -4)
        pose("RightShoulder", -12, -7, 4)
    end
end

function PlayerController.Initialize()
    RunService:BindToRenderStep("OMW_PlayerMovementPose", Enum.RenderPriority.Last.Value, updateMovementPose)
    player.CharacterAdded:Connect(PlayerController.BindCharacter)
    player:GetAttributeChangedSignal("InVehicle"):Connect(function()
        if player:GetAttribute("InVehicle") == true then
            sprinting = false
            crouching = false
            applyMovement()
        end
    end)
    if player.Character then
        task.spawn(PlayerController.BindCharacter, player.Character)
    end
end

return PlayerController
