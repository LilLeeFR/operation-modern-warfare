local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config.CharacterVisualConfig)

local CharacterVisualService = {}
local appliedCharacters = setmetatable({}, { __mode = "k" })

local function setBodyColors(character: Model, profile)
    local colors = character:FindFirstChildOfClass("BodyColors")
    if not colors then
        colors = Instance.new("BodyColors")
        colors.Parent = character
    end
    colors.HeadColor3 = profile.HeadColor
    colors.TorsoColor3 = profile.BodyColor
    colors.LeftArmColor3 = profile.LeftArmColor
    colors.RightArmColor3 = profile.RightArmColor
    colors.LeftLegColor3 = profile.LeftLegColor
    colors.RightLegColor3 = profile.RightLegColor
end

local function setScale(humanoid: Humanoid, name: string, value: number)
    local scale = humanoid:FindFirstChild(name)
    if scale and scale:IsA("NumberValue") then
        scale.Value = value
    end
end

local function createArmorAccessory(name: string, attachmentName: string, size: Vector3, material: Enum.Material, color: Color3, offset: Vector3)
    local accessory = Instance.new("Accessory")
    accessory.Name = name

    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = size
    handle.Material = material
    handle.Color = color
    handle.CanCollide = false
    handle.CanTouch = false
    handle.CanQuery = false
    handle.Massless = true
    handle.Anchored = false
    handle.Parent = accessory

    local attachment = Instance.new("Attachment")
    attachment.Name = attachmentName
    attachment.Position = offset
    attachment.Parent = handle
    return accessory
end

local function ensureAttachment(parent: Instance, name: string, position: Vector3)
    local attachment = parent:FindFirstChild(name)
    if attachment and attachment:IsA("Attachment") then
        return attachment
    end
    attachment = Instance.new("Attachment")
    attachment.Name = name
    attachment.Position = position
    attachment.Parent = parent
    return attachment
end

local function ensureWeaponAttachmentPoints(character: Model)
    local config = Config.WeaponAttachments
    for _, definition in pairs(config) do
        local part = character:FindFirstChild(definition.Part)
        if part and part:IsA("BasePart") then
            ensureAttachment(part, definition.Name, definition.Position)
        end
    end
end

local function addHelmet(character: Model, humanoid: Humanoid, armorName: string)
    local head = character:FindFirstChild("Head")
    local armor = Config.ArmorMaterials[armorName]
    if not head or not head:IsA("BasePart") or not armor then
        return
    end

    local helmet = Instance.new("Accessory")
    helmet.Name = "SWORDMASTERS_" .. armorName .. "_Helmet"

    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = Vector3.new(1.35, 0.72, 1.35)
    handle.Shape = Enum.PartType.Ball
    handle.Material = armor.Material
    handle.Color = armor.Color
    handle.CanCollide = false
    handle.CanTouch = false
    handle.CanQuery = false
    handle.Massless = true
    handle.Anchored = false
    handle.Parent = helmet

    local mesh = Instance.new("SpecialMesh")
    mesh.MeshType = Enum.MeshType.Sphere
    mesh.Scale = Vector3.new(1, 0.72, 1)
    mesh.Parent = handle

    local attachment = Instance.new("Attachment")
    attachment.Name = "HatAttachment"
    attachment.Position = Vector3.new(0, 0.22, 0)
    attachment.Parent = handle

    humanoid:AddAccessory(helmet)
end

local function addArmor(character: Model, armorName: string)
    local armor = Config.ArmorMaterials[armorName]
    if not armor then
        return
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local upperTorso = character:FindFirstChild("UpperTorso")
    if not humanoid or not upperTorso then
        return
    end

    ensureAttachment(upperTorso, "BodyFrontAttachment", Vector3.new(0, 0, -0.5))
    ensureAttachment(upperTorso, "LeftShoulderAttachment", Vector3.new(-1, 0.45, 0))
    ensureAttachment(upperTorso, "RightShoulderAttachment", Vector3.new(1, 0.45, 0))

    local chest = createArmorAccessory(
        "SWORDMASTERS_" .. armorName .. "_Chest",
        "BodyFrontAttachment",
        Vector3.new(2.05, 2.15, 0.42),
        armor.Material,
        armor.Color,
        Vector3.zero
    )
    humanoid:AddAccessory(chest)

    local shoulderSize = armorName == "Leather" and Vector3.new(0.85, 0.42, 0.9) or Vector3.new(1.0, 0.55, 1.05)
    local shoulderOffset = Vector3.new(0, -0.05, 0)
    local left = createArmorAccessory(
        "SWORDMASTERS_" .. armorName .. "_LeftPauldron",
        "LeftShoulderAttachment",
        shoulderSize,
        armor.Material,
        armor.Color,
        shoulderOffset
    )
    humanoid:AddAccessory(left)

    local right = createArmorAccessory(
        "SWORDMASTERS_" .. armorName .. "_RightPauldron",
        "RightShoulderAttachment",
        shoulderSize,
        armor.Material,
        armor.Color,
        shoulderOffset
    )
    humanoid:AddAccessory(right)
end

function CharacterVisualService.ApplyProfile(character: Model, profileName: string?)
    local selectedProfileName = profileName or Config.DefaultProfile
    if appliedCharacters[character]
        and character:GetAttribute("SwordmastersVisualProfile") == selectedProfileName then
        return true
    end

    local profile = Config.Profiles[selectedProfileName]
    if not profile then
        return false, "Unknown character visual profile."
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
    if not humanoid or not humanoid:IsA("Humanoid") then
        return false, "Character has no Humanoid."
    end
    local upperTorso = character:FindFirstChild("UpperTorso") or character:WaitForChild("UpperTorso", 10)
    if not upperTorso then
        return false, "R15 UpperTorso did not load."
    end
    if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
        return false, "SWORDMASTERS visual profiles require an R15 character."
    end

    for _, child in ipairs(character:GetChildren()) do
        if child:IsA("Accessory") and string.sub(child.Name, 1, 13) == "SWORDMASTERS_" then
            child:Destroy()
        end
    end

    setScale(humanoid, "BodyHeightScale", profile.Height)
    setScale(humanoid, "BodyWidthScale", profile.Width)
    setScale(humanoid, "BodyDepthScale", profile.Depth)
    setScale(humanoid, "HeadScale", profile.Head)
    setBodyColors(character, profile)
    ensureWeaponAttachmentPoints(character)
    humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
    character:SetAttribute("SwordmastersVisualProfile", selectedProfileName)
    character:SetAttribute("SwordmastersArmorProfile", profile.Armor)
    character:SetAttribute("SwordmastersHelmetEnabled", profile.Helmet == true)
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = humanoid
    end

    addArmor(character, profile.Armor)
    if profile.Helmet then
        addHelmet(character, humanoid, profile.Armor)
    end
    appliedCharacters[character] = true
    return true
end

function CharacterVisualService.EnsureWeaponAttachmentPoints(character: Model)
    ensureWeaponAttachmentPoints(character)
end

function CharacterVisualService.Initialize()
    local function bindPlayer(player: Player)
        player.CharacterAdded:Connect(function(character)
            task.spawn(function()
                CharacterVisualService.ApplyProfile(character, Config.DefaultProfile)
            end)
        end)
        if player.Character then
            task.spawn(CharacterVisualService.ApplyProfile, player.Character, Config.DefaultProfile)
        end
    end

    Players.PlayerAdded:Connect(bindPlayer)
    for _, player in Players:GetPlayers() do
        bindPlayer(player)
    end
end

return CharacterVisualService
