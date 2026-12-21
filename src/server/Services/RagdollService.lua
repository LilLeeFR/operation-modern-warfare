local RagdollService = {}
local active = setmetatable({}, { __mode = "k" })

local function makeJointConstraint(motor: Motor6D, folder: Folder, attachments: { Attachment })
    local part0 = motor.Part0
    local part1 = motor.Part1
    if not part0 or not part1 then
        return
    end

    local attachment0 = Instance.new("Attachment")
    attachment0.Name = "SwordmastersRagdoll_" .. motor.Name .. "_A0"
    attachment0.CFrame = motor.C0
    attachment0.Parent = part0
    table.insert(attachments, attachment0)

    local attachment1 = Instance.new("Attachment")
    attachment1.Name = "SwordmastersRagdoll_" .. motor.Name .. "_A1"
    attachment1.CFrame = motor.C1
    attachment1.Parent = part1
    table.insert(attachments, attachment1)

    local socket = Instance.new("BallSocketConstraint")
    socket.Name = "SwordmastersRagdoll_" .. motor.Name
    socket.Attachment0 = attachment0
    socket.Attachment1 = attachment1
    socket.LimitsEnabled = true
    socket.UpperAngle = 55
    socket.TwistLimitsEnabled = true
    socket.TwistLowerAngle = -35
    socket.TwistUpperAngle = 35
    socket.Parent = folder
end

local function setRagdollCollision(character: Model, enabled: boolean, saved: { [BasePart]: boolean }?)
    local collisions = saved or {}
    for _, child in ipairs(character:GetChildren()) do
        if child:IsA("BasePart") and child.Name ~= "HumanoidRootPart" then
            if enabled then
                collisions[child] = child.CanCollide
                child.CanCollide = true
            elseif saved and saved[child] ~= nil then
                child.CanCollide = saved[child]
            end
        end
    end
    return collisions
end

function RagdollService.SetRagdoll(character: Model, enabled: boolean)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return false, "Character has no Humanoid."
    end

    if enabled then
        if active[character] then
            return true
        end

        local folder = Instance.new("Folder")
        folder.Name = "SWORDMASTERS_RagdollConstraints"
        folder.Parent = character
        local motors = {}
        local attachments = {}

        for _, descendant in ipairs(character:GetDescendants()) do
            if descendant:IsA("Motor6D")
                and descendant.Name ~= "Root"
                and descendant.Name ~= "RootJoint"
                and descendant.Part0
                and descendant.Part1 then
                motors[descendant] = descendant.Enabled
                makeJointConstraint(descendant, folder, attachments)
                descendant.Enabled = false
            end
        end

        local state = {
            Folder = folder,
            Motors = motors,
            Attachments = attachments,
            AutoRotate = humanoid.AutoRotate,
            PlatformStand = humanoid.PlatformStand,
            Collisions = {},
        }
        state.Collisions = setRagdollCollision(character, true, state.Collisions)
        active[character] = state

        humanoid.AutoRotate = false
        humanoid.PlatformStand = true
        humanoid:ChangeState(Enum.HumanoidStateType.Physics)
        character:SetAttribute("SwordmastersRagdolled", true)
        return true
    end

    local state = active[character]
    if not state then
        return true
    end

    for motor, wasEnabled in pairs(state.Motors) do
        if motor.Parent then
            motor.Enabled = wasEnabled
        end
    end
    for part, wasCollidable in pairs(state.Collisions) do
        if part.Parent then
            part.CanCollide = wasCollidable
        end
    end
    for _, attachment in ipairs(state.Attachments) do
        if attachment.Parent then
            attachment:Destroy()
        end
    end
    if state.Folder.Parent then
        state.Folder:Destroy()
    end

    humanoid.AutoRotate = state.AutoRotate
    humanoid.PlatformStand = state.PlatformStand
    if humanoid.Health > 0 then
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
    character:SetAttribute("SwordmastersRagdolled", false)
    active[character] = nil
    return true
end

function RagdollService.Initialize()
    -- Combat and NPC systems call SetRagdoll when their reaction/death logic is added.
end

return RagdollService
