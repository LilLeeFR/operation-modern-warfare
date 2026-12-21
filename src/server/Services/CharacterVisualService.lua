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

local function addLayeredArmor(character: Model, armorName: string)
    local palette = Config.ArmorMaterials[armorName]
    if not palette then
        return
    end
    local steel = palette.Color
    local darkSteel = steel:Lerp(Color3.fromRGB(35, 40, 48), 0.38)
    local brightSteel = steel:Lerp(Color3.fromRGB(245, 245, 238), 0.42)
    local leather = Color3.fromRGB(74, 43, 27)
    local gold = armorName == "Legendary" and Color3.fromRGB(224, 170,  70) or Color3.fromRGB(164, 126, 68)
    if armorName == "Legendary" then
        gold = Color3.fromRGB(224, 170,  70)
    end

    -- Breastplate, raised central ridge, collar and overlapping faulds.
    weldArmorPiece(character, "UpperTorso", "Breastplate", Vector3.new(1.55, 1.48, 0.20), CFrame.new(0, 0.02, -0.49), steel)
    weldArmorPiece(character, "UpperTorso", "BreastplateRidge", Vector3.new(0.12, 1.30, 0.055), CFrame.new(0, 0.02, -0.605), brightSteel)
    weldArmorPiece(character, "UpperTorso", "Gorget", Vector3.new(0.88, 0.24, 0.72), CFrame.new(0, 0.64, 0), brightSteel)
    weldArmorPiece(character, "UpperTorso", "Backplate", Vector3.new(1.48, 1.42, 0.16), CFrame.new(0, 0.02, 0.43), darkSteel)
    weldArmorPiece(character, "UpperTorso", "BreastplateLeftTrim", Vector3.new(0.07, 1.30, 0.09), CFrame.new(-0.73, 0.02, -0.60), brightSteel)
    weldArmorPiece(character, "UpperTorso", "BreastplateRightTrim", Vector3.new(0.07, 1.30, 0.09), CFrame.new(0.73, 0.02, -0.60), brightSteel)
    for row = 1, 3 do
        for column = 1, 4 do
            local x = -0.48 + (column - 1) * 0.32
            local y = 0.43 - (row - 1) * 0.38
            weldArmorPiece(character, "UpperTorso", "BreastplateRivet_" .. row .. "_" .. column, Vector3.new(0.055, 0.055, 0.035), CFrame.new(x, y, -0.615), gold, Enum.Material.Metal, Enum.PartType.Ball)
        end
    end
    -- Fine mail links at the exposed neck and elbow gaps.
    for i = 1, 5 do
        local x = -0.30 + (i - 1) * 0.15
        weldArmorPiece(character, "UpperTorso", "NeckMail_" .. i, Vector3.new(0.10, 0.10, 0.10), CFrame.new(x, 0.72, -0.36), darkSteel, Enum.Material.Metal, Enum.PartType.Ball)
    end
    for i = 1, 3 do
        local y = -0.56 - (i - 1) * 0.20
        weldArmorPiece(character, "LowerTorso", "FauldFront" .. i, Vector3.new(1.42 - (i - 1) * 0.10, 0.20, 0.15), CFrame.new(0, y + 0.50, -0.39), steel)
        weldArmorPiece(character, "LowerTorso", "FauldBack" .. i, Vector3.new(1.36 - (i - 1) * 0.10, 0.18, 0.13), CFrame.new(0, y + 0.50, 0.34), darkSteel)
    end
    weldArmorPiece(character, "LowerTorso", "WaistBelt", Vector3.new(1.46, 0.16, 0.56), CFrame.new(0, -0.42, 0), leather, Enum.Material.Fabric)
    weldArmorPiece(character, "LowerTorso", "BeltBuckle", Vector3.new(0.22, 0.22, 0.08), CFrame.new(0, -0.42, -0.30), gold)

    -- Layered pauldrons, upper-arm rerebraces, forearm vambraces and gauntlets.
    for _, side in ipairs({{key="L", sign=-1}, {key="R", sign=1}}) do
        local s = side.sign
        weldArmorPiece(character, side.key == "L" and "LeftUpperArm" or "RightUpperArm", side.key .. "PauldronBase", Vector3.new(0.76, 0.40, 0.82), CFrame.new(0, 0.34, 0), steel)
        weldArmorPiece(character, side.key == "L" and "LeftUpperArm" or "RightUpperArm", side.key .. "PauldronTop", Vector3.new(0.66, 0.16, 0.72), CFrame.new(0, 0.53, -0.02), brightSteel)
        weldArmorPiece(character, side.key == "L" and "LeftUpperArm" or "RightUpperArm", side.key .. "PauldronRim", Vector3.new(0.80, 0.10, 0.84), CFrame.new(0, 0.20, 0), darkSteel)
        weldArmorPiece(character, side.key == "L" and "LeftLowerArm" or "RightLowerArm", side.key .. "Vambrace", Vector3.new(0.48, 0.68, 0.54), CFrame.new(0, 0, -0.02), steel)
        weldArmorPiece(character, side.key == "L" and "LeftLowerArm" or "RightLowerArm", side.key .. "VambraceRidge", Vector3.new(0.10, 0.62, 0.055), CFrame.new(0, 0, -0.31), brightSteel)
        weldArmorPiece(character, side.key == "L" and "LeftHand" or "RightHand", side.key .. "Gauntlet", Vector3.new(0.42, 0.22, 0.42), CFrame.new(0, 0.02, -0.04), darkSteel)
        weldArmorPiece(character, side.key == "L" and "LeftHand" or "RightHand", side.key .. "HandPlate", Vector3.new(0.32, 0.08, 0.34), CFrame.new(0, 0.13, -0.10), brightSteel)
        weldArmorPiece(character, side.key == "L" and "LeftUpperArm" or "RightUpperArm", side.key .. "UpperArmStrap", Vector3.new(0.43, 0.10, 0.46), CFrame.new(0, -0.20, 0), leather, Enum.Material.Fabric)
        weldArmorPiece(character, side.key == "L" and "LeftLowerArm" or "RightLowerArm", side.key .. "WristRim", Vector3.new(0.50, 0.12, 0.56), CFrame.new(0, -0.31, 0), gold)
    end

    -- Articulated cuisses, knee cops, greaves and sabatons.
    for _, side in ipairs({{key="L", sign=-1}, {key="R", sign=1}}) do
        local upper = side.key == "L" and "LeftUpperLeg" or "RightUpperLeg"
        local lower = side.key == "L" and "LeftLowerLeg" or "RightLowerLeg"
        local foot = side.key == "L" and "LeftFoot" or "RightFoot"
        weldArmorPiece(character, upper, side.key .. "CuissFront", Vector3.new(0.62, 0.72, 0.18), CFrame.new(0, 0, -0.25), steel)
        weldArmorPiece(character, upper, side.key .. "CuissRidge", Vector3.new(0.08, 0.64, 0.05), CFrame.new(0, 0, -0.36), brightSteel)
        weldArmorPiece(character, lower, side.key .. "Greave", Vector3.new(0.58, 0.78, 0.18), CFrame.new(0, 0, -0.25), steel)
        weldArmorPiece(character, lower, side.key .. "GreaveRidge", Vector3.new(0.08, 0.70, 0.05), CFrame.new(0, 0, -0.36), brightSteel)
        weldArmorPiece(character, lower, side.key .. "KneeCop", Vector3.new(0.58, 0.28, 0.20), CFrame.new(0, 0.36, -0.28), brightSteel)
        weldArmorPiece(character, foot, side.key .. "Sabatons", Vector3.new(0.48, 0.18, 0.72), CFrame.new(0, 0.03, -0.10), darkSteel)
        weldArmorPiece(character, lower, side.key .. "GreaveStrap", Vector3.new(0.60, 0.10, 0.48), CFrame.new(0, -0.22, 0), leather, Enum.Material.Fabric)
    end

    -- Helmet shell, brow, face visor, eye slit, cheek guards and rear neck lames.
    weldArmorPiece(character, "Head", "HelmetCrown", Vector3.new(1.08, 0.72, 1.08), CFrame.new(0, 0.30, 0), steel, Enum.Material.Metal, Enum.PartType.Ball)
    weldArmorPiece(character, "Head", "HelmetBrow", Vector3.new(1.00, 0.13, 0.16), CFrame.new(0, 0.12, -0.49), brightSteel)
    weldArmorPiece(character, "Head", "HelmetVisor", Vector3.new(0.86, 0.30, 0.13), CFrame.new(0, -0.12, -0.49), darkSteel)
    weldArmorPiece(character, "Head", "HelmetEyeSlit", Vector3.new(0.58, 0.045, 0.025), CFrame.new(0, -0.06, -0.565), Color3.fromRGB(18, 22, 28), Enum.Material.SmoothPlastic)
    weldArmorPiece(character, "Head", "HelmetChin", Vector3.new(0.72, 0.18, 0.14), CFrame.new(0, -0.34, -0.43), steel)
    weldArmorPiece(character, "Head", "HelmetLeftCheek", Vector3.new(0.18, 0.48, 0.42), CFrame.new(-0.43, -0.20, -0.10), steel)
    weldArmorPiece(character, "Head", "HelmetRightCheek", Vector3.new(0.18, 0.48, 0.42), CFrame.new(0.43, -0.20, -0.10), steel)
    weldArmorPiece(character, "Head", "HelmetNeckGuard", Vector3.new(0.78, 0.22, 0.68), CFrame.new(0, -0.48, 0.12), darkSteel)
    weldArmorPiece(character, "Head", "HelmetCrest", Vector3.new(0.12, 0.34, 0.24), CFrame.new(0, 0.70, 0.04), gold)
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
        if child:IsA("Accessory") and string.sub(child.Name, 1, 13) == "SWORDMASTERS_" then
            child:Destroy()
        end
    end

    setScale(humanoid, "BodyHeightScale", profile.Height)
    setScale(humanoid, "BodyWidthScale", profile.Width)
    setScale(humanoid, "BodyDepthScale", profile.Depth)
    setScale(humanoid, "HeadScale", profile.Head)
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

    addLayeredArmor(character, profile.Armor)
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
