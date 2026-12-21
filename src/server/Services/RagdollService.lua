local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CharacterConfig = require(ReplicatedStorage.Shared.Config.CharacterConfig)

local RagdollService = {}
local BOUND_ATTRIBUTE = "OMWRagdollBound"
local RAGDOLLED_ATTRIBUTE = "OMWRagdolled"

local function makeSocket(character: Model, motor: Motor6D)
    local part0 = motor.Part0
    local part1 = motor.Part1
    if not part0 or not part1 then
        return
    end
    local attachment0 = Instance.new("Attachment")
    attachment0.Name = "OMW_RagdollA0_" .. motor.Name
    attachment0.CFrame = motor.C0
    attachment0.Parent = part0
    local attachment1 = Instance.new("Attachment")
    attachment1.Name = "OMW_RagdollA1_" .. motor.Name
    attachment1.CFrame = motor.C1
    attachment1.Parent = part1
    local socket = Instance.new("BallSocketConstraint")
    socket.Name = "OMW_Ragdoll_" .. motor.Name
    socket.Attachment0 = attachment0
    socket.Attachment1 = attachment1
    socket.LimitsEnabled = CharacterConfig.Ragdoll.LimitsEnabled
    socket.UpperAngle = CharacterConfig.Ragdoll.UpperAngle
    socket.TwistLimitsEnabled = CharacterConfig.Ragdoll.LimitsEnabled
    socket.TwistLowerAngle = CharacterConfig.Ragdoll.TwistLowerAngle
    socket.TwistUpperAngle = CharacterConfig.Ragdoll.TwistUpperAngle
    socket.MaxFrictionTorque = CharacterConfig.Ragdoll.FrictionTorque
    socket.Parent = character
    motor.Enabled = false
end

function RagdollService.Ragdoll(character: Model)
    if not CharacterConfig.Ragdoll.Enabled or character:GetAttribute(RAGDOLLED_ATTRIBUTE) then
        return
    end
    character:SetAttribute(RAGDOLLED_ATTRIBUTE, true)
    for _, descendant in character:GetDescendants() do
        if descendant:IsA("Motor6D") and descendant.Name ~= "Root" then
            makeSocket(character, descendant)
        end
    end
end

function RagdollService.Bind(character: Model)
    if character:GetAttribute(BOUND_ATTRIBUTE) then
        return
    end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return
    end
    character:SetAttribute(BOUND_ATTRIBUTE, true)
    humanoid.BreakJointsOnDeath = false
    humanoid.Died:Connect(function()
        RagdollService.Ragdoll(character)
    end)
end
return RagdollService
