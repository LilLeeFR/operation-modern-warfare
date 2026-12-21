local Players = game:GetService("Players")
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

local function applyMovement()
    if not currentHumanoid or currentHumanoid.Health <= 0 then
        return
    end

    if menuLocked then
        currentHumanoid.WalkSpeed = 0
        currentHumanoid.JumpPower = 0
        return
    end

    currentHumanoid.HipHeight = math.max(0.5, baseHipHeight - (crouching and 0.65 or 0))
    currentHumanoid.CameraOffset = baseCameraOffset + Vector3.new(0, crouching and -0.5 or 0, 0)
    currentHumanoid.JumpPower = crouching and 0 or GameConfig.Character.JumpPower
    if crouching then
        currentHumanoid.WalkSpeed = GameConfig.Character.CrouchSpeed
    elseif sprinting then
        currentHumanoid.WalkSpeed = GameConfig.Character.SprintSpeed
    else
        currentHumanoid.WalkSpeed = GameConfig.Character.WalkSpeed
    end

    player:SetAttribute("IsSprinting", sprinting and not crouching)
    player:SetAttribute("IsCrouching", crouching)
end

function PlayerController.SetMenuLocked(locked: boolean)
    menuLocked = locked
    applyMovement()
end

function PlayerController.SetSprinting(enabled: boolean)
    sprinting = enabled
    if enabled then
        crouching = false
    end
    applyMovement()
end

function PlayerController.SetCrouching(enabled: boolean)
    crouching = enabled
    if enabled then
        sprinting = false
    end
    applyMovement()
end

function PlayerController.BindCharacter(character: Model)
    currentHumanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
    if currentHumanoid then
        baseHipHeight = currentHumanoid.HipHeight
        baseCameraOffset = currentHumanoid.CameraOffset
    end
    sprinting = false
    crouching = false
    applyMovement()
end

function PlayerController.Initialize()
    player.CharacterAdded:Connect(PlayerController.BindCharacter)
    if player.Character then
        task.spawn(PlayerController.BindCharacter, player.Character)
    end
end

return PlayerController
