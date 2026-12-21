local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config.CharacterVisualConfig)
local MeshArmorService = require(script.Parent.MeshArmorService)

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

local function ensureBodyColors(character: Model)
    local colors = character:FindFirstChildOfClass("BodyColors")
    if not colors then
        colors = Instance.new("BodyColors")
        colors.Name = "Body Colors"
        colors.Parent = character
    end

    -- Keep the randomized face/skin tone, but never leave bright skin exposed
    -- through armor joints: all covered body segments use the gambeson palette.
    local cloth = Color3.fromRGB(54, 38, 31)
    local trousers = Color3.fromRGB(35, 38, 45)
    colors.TorsoColor3 = cloth
    colors.LeftArmColor3 = cloth
    colors.RightArmColor3 = cloth
    colors.LeftLegColor3 = trousers
    colors.RightLegColor3 = trousers

    for _, partName in ipairs({"UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand"}) do
        local part = character:FindFirstChild(partName)
        if part and part:IsA("BasePart") then
            part.Color = cloth
        end
    end
    for _, partName in ipairs({"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"}) do
        local part = character:FindFirstChild(partName)
        if part and part:IsA("BasePart") then
            part.Color = trousers
        end
    end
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


local function weldArmorPiece(character: Model, bodyPartName: string, pieceName: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?)
    local bodyPart = character:FindFirstChild(bodyPartName)
    if not bodyPart or not bodyPart:IsA("BasePart") then
        return nil
    end

    local piece = Instance.new("Part")
    piece.Name = "SWORDMASTERS_Gear_" .. pieceName
    piece.Size = size
    piece.Material = material or Enum.Material.Metal
    piece.Color = color
    piece.TopSurface = Enum.SurfaceType.Smooth
    piece.BottomSurface = Enum.SurfaceType.Smooth
    piece.Reflectance = piece.Material == Enum.Material.Metal and 0.015 or 0
    piece.CastShadow = true
    piece.CanCollide = false
    piece.CanTouch = false
    piece.CanQuery = false
    piece.Massless = true
    piece.Anchored = false
    if shape then
        piece.Shape = shape
    end
    piece.CFrame = bodyPart.CFrame * offset
    piece.Parent = character

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = bodyPart
    weld.Part1 = piece
    weld.Parent = piece
    return piece
end

local function addLayeredArmor(character: Model, armorName: string, helmetEnabled: boolean)
    -- The body remains dark and covered beneath the imported, sculpted mesh armor.
    local cloth = Color3.fromRGB(38, 31, 29)
    local trousers = Color3.fromRGB(30, 32, 38)
    local leather = Color3.fromRGB(55, 35, 25)

    local function cover(partName: string, suffix: string, color: Color3, material: Enum.Material, shape: Enum.PartType)
        local body = character:FindFirstChild(partName)
        if not body or not body:IsA("BasePart") then return end
        local size = body.Size
        local shellSize
        if shape == Enum.PartType.Cylinder then
            shellSize = Vector3.new(size.Y * 1.025, size.X * 1.025, size.Z * 1.025)
        else
            shellSize = size * 1.025
        end
        local shell = Instance.new("Part")
        shell.Name = "SWORDMASTERS_Gear_Underlayer_" .. suffix
        shell.Shape = shape
        shell.Size = shellSize
        shell.Material = material
        shell.Color = color
        shell.TopSurface = Enum.SurfaceType.Smooth
        shell.BottomSurface = Enum.SurfaceType.Smooth
        shell.CanCollide = false
        shell.CanTouch = false
        shell.CanQuery = false
        shell.Massless = true
        shell.Anchored = false
        shell.CFrame = body.CFrame * (shape == Enum.PartType.Cylinder and CFrame.Angles(0, 0, math.rad(90)) or CFrame.new())
        shell.Parent = character
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = body
        weld.Part1 = shell
        weld.Parent = shell
    end

    cover("UpperTorso", "GambesonTorso", cloth, Enum.Material.Fabric, Enum.PartType.Ball)
    cover("LowerTorso", "GambesonWaist", cloth, Enum.Material.Fabric, Enum.PartType.Ball)
    for _, side in ipairs({"Left", "Right"}) do
        cover(side .. "UpperArm", side .. "GambesonSleeve", cloth, Enum.Material.Fabric, Enum.PartType.Cylinder)
        cover(side .. "LowerArm", side .. "SleeveCuff", cloth, Enum.Material.Fabric, Enum.PartType.Cylinder)
        cover(side .. "UpperLeg", side .. "TrousersUpper", trousers, Enum.Material.Fabric, Enum.PartType.Cylinder)
        cover(side .. "LowerLeg", side .. "TrousersLower", trousers, Enum.Material.Fabric, Enum.PartType.Cylinder)
        cover(side .. "Hand", side .. "LeatherGlove", leather, Enum.Material.Leather, Enum.PartType.Ball)
        cover(side .. "Foot", side .. "LeatherBoot", leather, Enum.Material.Leather, Enum.PartType.Ball)
    end

    local applied, message = MeshArmorService.Apply(character)
    if not applied then
        warn("[SWORDMASTERS] Sculpted knight armor could not be fitted: " .. tostring(message))
    end
end

local function addArmor(character: Model, armorName: string)
    local armor = Config.ArmorMaterials[armorName]
    if not armor then
        return
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local upperTorso = character:FindFirstChild("UpperTorso")
    local lowerTorso = character:FindFirstChild("LowerTorso")
    local leftLowerArm = character:FindFirstChild("LeftLowerArm")
    local rightLowerArm = character:FindFirstChild("RightLowerArm")
    if not humanoid or not upperTorso or not lowerTorso then
        return
    end

    ensureAttachment(upperTorso, "BodyFrontAttachment", Vector3.new(0, 0, -0.5))
    ensureAttachment(upperTorso, "LeftShoulderAttachment", Vector3.new(-1, 0.45, 0))
    ensureAttachment(upperTorso, "RightShoulderAttachment", Vector3.new(1, 0.45, 0))
    ensureAttachment(lowerTorso, "SwordmastersWaistAttachment", Vector3.new(0, 0.2, 0))
    if leftLowerArm then
        ensureAttachment(leftLowerArm, "SwordmastersLeftBracerAttachment", Vector3.new(0, -0.2, 0))
    end
    if rightLowerArm then
        ensureAttachment(rightLowerArm, "SwordmastersRightBracerAttachment", Vector3.new(0, -0.2, 0))
    end

    local isLeather = armorName == "Leather"
    local chest = createArmorAccessory(
        "SWORDMASTERS_" .. armorName .. "_Chest",
        "BodyFrontAttachment",
        isLeather and Vector3.new(1.85, 1.8, 0.34) or Vector3.new(2.05, 2.0, 0.42),
        armor.Material,
        armor.Color,
        Vector3.zero
    )
    humanoid:AddAccessory(chest)

    local shoulderSize = isLeather and Vector3.new(0.78, 0.38, 0.82) or Vector3.new(0.95, 0.5, 1.0)
    for _, side in ipairs({
        { Name = "LeftPauldron", Attachment = "LeftShoulderAttachment" },
        { Name = "RightPauldron", Attachment = "RightShoulderAttachment" },
    }) do
        humanoid:AddAccessory(createArmorAccessory(
            "SWORDMASTERS_" .. armorName .. "_" .. side.Name,
            side.Attachment,
            shoulderSize,
            armor.Material,
            armor.Color,
            Vector3.new(0, -0.05, 0)
        ))
    end

    humanoid:AddAccessory(createArmorAccessory(
        "SWORDMASTERS_" .. armorName .. "_WaistBelt",
        "SwordmastersWaistAttachment",
        Vector3.new(1.9, 0.24, 0.62),
        isLeather and Enum.Material.Fabric or Enum.Material.Metal,
        isLeather and Color3.fromRGB(64, 39, 24) or Color3.fromRGB(74, 76, 82),
        Vector3.zero
    ))

    if leftLowerArm then
        humanoid:AddAccessory(createArmorAccessory(
            "SWORDMASTERS_" .. armorName .. "_LeftBracer",
            "SwordmastersLeftBracerAttachment",
            Vector3.new(0.58, 0.52, 0.58),
            armor.Material,
            armor.Color,
            Vector3.zero
        ))
    end
    if rightLowerArm then
        humanoid:AddAccessory(createArmorAccessory(
            "SWORDMASTERS_" .. armorName .. "_RightBracer",
            "SwordmastersRightBracerAttachment",
            Vector3.new(0.58, 0.52, 0.58),
            armor.Material,
            armor.Color,
            Vector3.zero
        ))
    end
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
        if (child:IsA("Accessory") and string.sub(child.Name, 1, 13) == "SWORDMASTERS_")
            or string.sub(child.Name, 1, 18) == "SWORDMASTERS_Gear_" then
            child:Destroy()
        end
    end

    setScale(humanoid, "BodyHeightScale", profile.Height)
    setScale(humanoid, "BodyWidthScale", profile.Width)
    setScale(humanoid, "BodyDepthScale", profile.Depth)
    setScale(humanoid, "HeadScale", profile.Head)
    task.wait()
    ensureBodyColors(character)
    ensureWeaponAttachmentPoints(character)
    humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = humanoid
    end

    addLayeredArmor(character, profile.Armor, profile.Helmet == true)
    character:SetAttribute("SwordmastersMeshArmorApplied", false)
    character:SetAttribute("SwordmastersArmorProfile", profile.Armor)
    character:SetAttribute("SwordmastersHelmetEnabled", profile.Helmet == true)
    character:SetAttribute("SwordmastersVisualProfile", selectedProfileName)
    appliedCharacters[character] = true
    return true
end

function CharacterVisualService.EnsureWeaponAttachmentPoints(character: Model)
    ensureWeaponAttachmentPoints(character)
end

function CharacterVisualService.Initialize()
    MeshArmorService.Initialize()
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
