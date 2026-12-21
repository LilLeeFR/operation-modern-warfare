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
    piece.Reflectance = piece.Material == Enum.Material.Metal and 0.08 or 0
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
    local palette = Config.ArmorMaterials[armorName]
    if not palette then
        return
    end

    -- Muted, neutral medieval steel; avoid the cold blue-white plastic look.
    local steel = Color3.fromRGB(91, 91, 87)
    local darkSteel = Color3.fromRGB(43, 44, 43)
    local brightSteel = Color3.fromRGB(139, 137, 126)
    local leather = Color3.fromRGB(62, 38, 26)
    local gold = Color3.fromRGB(151, 112, 55)

    local function bodySize(partName: string): Vector3?
        local part = character:FindFirstChild(partName)
        if part and part:IsA("BasePart") then
            return part.Size
        end
        return nil
    end

    local function fittedShell(partName: string, pieceName: string, scale: Vector3, offset: CFrame?)
        local size = bodySize(partName)
        if not size then
            return nil
        end
        return weldArmorPiece(
            character,
            partName,
            pieceName,
            Vector3.new(size.X * scale.X, size.Y * scale.Y, size.Z * scale.Z),
            offset or CFrame.new(),
            steel,
            Enum.Material.Metal,
            Enum.PartType.Ball
        )
    end

    local function fittedCylinderShell(partName: string, pieceName: string, scale: number)
        local size = bodySize(partName)
        if not size then
            return nil
        end
        local cylinderSize = Vector3.new(size.Y * scale, size.X * scale, size.Z * scale)
        return weldArmorPiece(
            character,
            partName,
            pieceName,
            cylinderSize,
            CFrame.Angles(0, 0, math.rad(90)),
            steel,
            Enum.Material.Metal,
            Enum.PartType.Cylinder
        )
    end

    local function fittedPlate(partName: string, pieceName: string, sizeScale: Vector3, offset: CFrame, color: Color3, material: Enum.Material?)
        local size = bodySize(partName)
        if not size then
            return nil
        end
        return weldArmorPiece(
            character,
            partName,
            pieceName,
            Vector3.new(size.X * sizeScale.X, size.Y * sizeScale.Y, math.max(0.07, size.Z * sizeScale.Z)),
            offset,
            color,
            material or Enum.Material.Metal
        )
    end

    local function fittedCurvedPlate(partName: string, pieceName: string, sizeScale: Vector3, offset: CFrame, color: Color3, material: Enum.Material?)
        local size = bodySize(partName)
        if not size then
            return nil
        end
        -- Rounded, body-scaled shell: the underlying R15 segment controls its dimensions,
        -- so the plate follows the Robloxian 2.0 body proportions rather than fixed avatar sizes.
        return weldArmorPiece(
            character,
            partName,
            pieceName,
            Vector3.new(size.X * sizeScale.X, size.Y * sizeScale.Y, size.Z * sizeScale.Z),
            offset,
            color,
            material or Enum.Material.Metal,
            Enum.PartType.Ball
        )
    end

    -- Padded medieval underclothing covers the body beneath the metal plates.
    -- The cloth shells are deliberately slightly larger than the body segments so skin
    -- does not show through the seams when the character bends or moves.
    local cloth = Color3.fromRGB(43, 29, 25)
    local trousers = Color3.fromRGB(31, 30, 29)
    local gloveLeather = Color3.fromRGB(55, 37, 28)

    local function fabricBall(partName: string, pieceName: string, scale: number, color: Color3)
        local size = bodySize(partName)
        if not size then
            return nil
        end
        return weldArmorPiece(character, partName, "Underlayer_" .. pieceName,
            size * scale, CFrame.new(), color, Enum.Material.Fabric, Enum.PartType.Ball)
    end

    local function fabricCylinder(partName: string, pieceName: string, scale: number, color: Color3)
        local size = bodySize(partName)
        if not size then
            return nil
        end
        return weldArmorPiece(character, partName, "Underlayer_" .. pieceName,
            Vector3.new(size.Y * scale, size.X * scale, size.Z * scale),
            CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.Fabric, Enum.PartType.Cylinder)
    end

    fabricBall("UpperTorso", "GambesonTorso", 1.075, cloth)
    fabricBall("LowerTorso", "GambesonWaist", 1.085, cloth)
    fabricCylinder("LeftUpperArm", "LeftGambesonSleeve", 1.09, cloth)
    fabricCylinder("RightUpperArm", "RightGambesonSleeve", 1.09, cloth)
    fabricCylinder("LeftLowerArm", "LeftSleeveCuff", 1.09, cloth)
    fabricCylinder("RightLowerArm", "RightSleeveCuff", 1.09, cloth)
    fabricCylinder("LeftUpperLeg", "LeftTrousersUpper", 1.085, trousers)
    fabricCylinder("RightUpperLeg", "RightTrousersUpper", 1.085, trousers)
    fabricCylinder("LeftLowerLeg", "LeftTrousersLower", 1.09, trousers)
    fabricCylinder("RightLowerLeg", "RightTrousersLower", 1.09, trousers)
    fabricBall("LeftHand", "LeftLeatherGlove", 1.14, gloveLeather)
    fabricBall("RightHand", "RightLeatherGlove", 1.14, gloveLeather)
    fabricBall("LeftFoot", "LeftLeatherBoot", 1.12, gloveLeather)
    fabricBall("RightFoot", "RightLeatherBoot", 1.12, gloveLeather)

    -- Torso cuirass: front, back, wrapped side lames, raised edges and rivets.
    local upper = bodySize("UpperTorso")
    if upper then
        local frontZ = -(upper.Z * 0.5 + 0.075)
        local backZ = upper.Z * 0.5 + 0.075
        -- One fitted cuirass face with restrained central ridge; no bulbous chest domes.
        fittedPlate("UpperTorso", "Breastplate", Vector3.new(0.96, 0.90, 0.28), CFrame.new(0, 0, frontZ - 0.035), steel)
        fittedPlate("UpperTorso", "SternumRidge", Vector3.new(0.045, 0.72, 0.22), CFrame.new(0, 0, frontZ - 0.085), brightSteel)
        fittedPlate("UpperTorso", "BreastplateUpperContour", Vector3.new(0.78, 0.12, 0.18), CFrame.new(0, upper.Y * 0.36, frontZ - 0.025), brightSteel)
        fittedPlate("UpperTorso", "BreastplateLowerContour", Vector3.new(0.88, 0.10, 0.18), CFrame.new(0, -upper.Y * 0.36, frontZ - 0.025), darkSteel)
        fittedPlate("UpperTorso", "BreastplateLeftTrim", Vector3.new(0.055, 0.82, 0.25), CFrame.new(-upper.X * 0.47, 0, frontZ - 0.04), brightSteel)
        fittedPlate("UpperTorso", "BreastplateRightTrim", Vector3.new(0.055, 0.82, 0.25), CFrame.new(upper.X * 0.47, 0, frontZ - 0.04), brightSteel)
        fittedPlate("UpperTorso", "Backplate", Vector3.new(1.06, 0.94, 0.18), CFrame.new(0, 0, backZ), darkSteel)
        fittedPlate("UpperTorso", "GorgetFront", Vector3.new(0.72, 0.20, 0.30), CFrame.new(0, upper.Y * 0.43, frontZ - 0.02), brightSteel)
        fittedPlate("UpperTorso", "GorgetBack", Vector3.new(0.72, 0.18, 0.28), CFrame.new(0, upper.Y * 0.43, backZ - 0.02), steel)
        for _, side in ipairs({{key = "L", sign = -1}, {key = "R", sign = 1}}) do
            fittedPlate("UpperTorso", side.key .. "CuirassSide", Vector3.new(0.16, 0.84, 0.92), CFrame.new(side.sign * (upper.X * 0.51), 0, 0), darkSteel)
        end
        for row = 1, 3 do
            for column = 1, 4 do
                local x = -upper.X * 0.31 + (column - 1) * upper.X * 0.205
                local y = upper.Y * 0.27 - (row - 1) * upper.Y * 0.25
                weldArmorPiece(character, "UpperTorso", "BreastplateRivet_" .. row .. "_" .. column,
                    Vector3.new(0.052, 0.052, 0.035), CFrame.new(x, y, frontZ - 0.09), gold, Enum.Material.Metal, Enum.PartType.Ball)
            end
        end
    end

    -- Waist protection and overlapping articulated faulds.
    local lower = bodySize("LowerTorso")
    if lower then
        for i = 1, 3 do
            local y = -lower.Y * 0.18 - (i - 1) * lower.Y * 0.22
            fittedCurvedPlate("LowerTorso", "FauldFront" .. i, Vector3.new(1.02 - (i - 1) * 0.08, 0.24, 0.34),
                CFrame.new(0, y, -(lower.Z * 0.5 + 0.075 + (i - 1) * 0.025)), steel)
            fittedPlate("LowerTorso", "FauldBack" .. i, Vector3.new(0.98 - (i - 1) * 0.08, 0.20, 0.18),
                CFrame.new(0, y, lower.Z * 0.5 + 0.065 + (i - 1) * 0.018), darkSteel)
        end
        fittedPlate("LowerTorso", "WaistBelt", Vector3.new(1.04, 0.14, 1.08), CFrame.new(0, -lower.Y * 0.34, 0), leather, Enum.Material.Fabric)
        fittedPlate("LowerTorso", "BeltBuckle", Vector3.new(0.16, 0.18, 0.20),
            CFrame.new(0, -lower.Y * 0.34, -(lower.Z * 0.5 + 0.14)), gold)
    end

    -- Rounded, dimension-matched shoulder and limb shells keep skin from showing through plates.
    for _, side in ipairs({{key = "L", sign = -1}, {key = "R", sign = 1}}) do
        local key = side.key
        local upperArm = key == "L" and "LeftUpperArm" or "RightUpperArm"
        local lowerArm = key == "L" and "LeftLowerArm" or "RightLowerArm"
        local hand = key == "L" and "LeftHand" or "RightHand"
        local upperLeg = key == "L" and "LeftUpperLeg" or "RightUpperLeg"
        local lowerLeg = key == "L" and "LeftLowerLeg" or "RightLowerLeg"
        local foot = key == "L" and "LeftFoot" or "RightFoot"

        -- Keep limb armor as separate fitted plates over cloth, not full metal tubes.

        local armUpperSize = bodySize(upperArm)
        if armUpperSize then
            weldArmorPiece(character, upperArm, key .. "PauldronTop",
                Vector3.new(armUpperSize.X * 1.12, armUpperSize.Y * 0.48, armUpperSize.Z * 1.12),
                CFrame.new(0, armUpperSize.Y * 0.34, 0), steel, Enum.Material.Metal, Enum.PartType.Ball)
            fittedPlate(upperArm, key .. "PauldronRim", Vector3.new(1.28, 0.13, 1.28),
                CFrame.new(0, armUpperSize.Y * 0.18, 0), darkSteel)
            fittedPlate(upperArm, key .. "UpperArmStrap", Vector3.new(1.08, 0.11, 1.10),
                CFrame.new(0, -armUpperSize.Y * 0.30, 0), leather, Enum.Material.Fabric)
        end

        local armLowerSize = bodySize(lowerArm)
        if armLowerSize then
            fittedPlate(lowerArm, key .. "VambraceFront", Vector3.new(0.84, 0.84, 0.30),
                CFrame.new(0, 0, -(armLowerSize.Z * 0.5 + 0.055)), steel)
            fittedCurvedPlate(lowerArm, key .. "ElbowCop", Vector3.new(1.18, 0.42, 1.18),
                CFrame.new(0, armLowerSize.Y * 0.40, 0), steel)
            fittedPlate(lowerArm, key .. "VambraceRidge", Vector3.new(0.10, 0.78, 0.28),
                CFrame.new(0, 0, -(armLowerSize.Z * 0.5 + 0.10)), gold)
            fittedPlate(lowerArm, key .. "WristRim", Vector3.new(1.18, 0.12, 1.18),
                CFrame.new(0, -armLowerSize.Y * 0.42, 0), darkSteel)
        end

        local thighSize = bodySize(upperLeg)
        if thighSize then
            fittedPlate(upperLeg, key .. "CuissFront", Vector3.new(0.84, 0.84, 0.28),
                CFrame.new(0, 0, -(thighSize.Z * 0.5 + 0.055)), steel)
            fittedPlate(upperLeg, key .. "CuissRidge", Vector3.new(0.10, 0.78, 0.28),
                CFrame.new(0, 0, -(thighSize.Z * 0.5 + 0.10)), brightSteel)
        end

        local shinSize = bodySize(lowerLeg)
        if shinSize then
            fittedPlate(lowerLeg, key .. "GreaveFront", Vector3.new(0.84, 0.88, 0.28),
                CFrame.new(0, 0, -(shinSize.Z * 0.5 + 0.055)), steel)
            fittedPlate(lowerLeg, key .. "GreaveRidge", Vector3.new(0.10, 0.82, 0.28),
                CFrame.new(0, 0, -(shinSize.Z * 0.5 + 0.10)), brightSteel)
            weldArmorPiece(character, lowerLeg, key .. "KneeCop",
                Vector3.new(shinSize.X * 1.08, shinSize.Y * 0.28, shinSize.Z * 1.12),
                CFrame.new(0, shinSize.Y * 0.43, -(shinSize.Z * 0.5 + 0.08)),
                brightSteel, Enum.Material.Metal, Enum.PartType.Ball)
            fittedPlate(lowerLeg, key .. "GreaveStrap", Vector3.new(1.10, 0.10, 1.12),
                CFrame.new(0, -shinSize.Y * 0.30, 0), leather, Enum.Material.Fabric)
        end
    end


    -- Long dark split tabard panels with restrained gold edging, matching the
    -- reference silhouette and hanging from the waist rather than ballooning out.
    local tabardColor = Color3.fromRGB(25, 22, 21)
    local trimColor = Color3.fromRGB(139, 103, 48)
    local waistSize = bodySize("LowerTorso")
    if waistSize then
        local panelWidth = waistSize.X * 0.43
        local panelHeight = waistSize.Y * 1.05
        local panelDepth = math.max(0.07, waistSize.Z * 0.12)
        for _, panel in ipairs({
            {name = "TabardFront", z = -(waistSize.Z * 0.5 + 0.10)},
            {name = "TabardBack", z = waistSize.Z * 0.5 + 0.10},
        }) do
            local base = weldArmorPiece(character, "LowerTorso", panel.name,
                Vector3.new(panelWidth, panelHeight, panelDepth),
                CFrame.new(0, -waistSize.Y * 0.64, panel.z),
                tabardColor, Enum.Material.Fabric)
            if base then
                weldArmorPiece(character, "LowerTorso", panel.name .. "GoldEdge",
                    Vector3.new(0.035, panelHeight * 0.98, panelDepth * 0.55),
                    CFrame.new(-panelWidth * 0.48, -waistSize.Y * 0.64, panel.z - panelDepth * 0.55),
                    trimColor, Enum.Material.Metal)
                weldArmorPiece(character, "LowerTorso", panel.name .. "GoldEdgeRight",
                    Vector3.new(0.035, panelHeight * 0.98, panelDepth * 0.55),
                    CFrame.new(panelWidth * 0.48, -waistSize.Y * 0.64, panel.z - panelDepth * 0.55),
                    trimColor, Enum.Material.Metal)
            end
        end
        for index = 1, 2 do
            local pouch = weldArmorPiece(character, "LowerTorso", "LeatherPouch" .. index,
                Vector3.new(0.20, 0.18, 0.12),
                CFrame.new((index == 1 and -1 or 1) * waistSize.X * 0.36, -waistSize.Y * 0.10, -(waistSize.Z * 0.5 + 0.12)),
                leather, Enum.Material.Fabric, Enum.PartType.Ball)
        end
    end

    -- Full-size helmet shell is measured from the generated head, not a hard-coded small sphere.
    if helmetEnabled then
        local head = bodySize("Head")
        if head then
            fittedShell("Head", "HelmetCrownShell", Vector3.new(1.06, 1.10, 1.10), CFrame.new(0, 0.025, 0))
            fittedPlate("Head", "HelmetBrow", Vector3.new(0.94, 0.16, 0.20),
                CFrame.new(0, head.Y * 0.19, -(head.Z * 0.5 + 0.11)), brightSteel)
            fittedPlate("Head", "HelmetVisor", Vector3.new(0.90, 0.30, 0.20),
                CFrame.new(0, -head.Y * 0.015, -(head.Z * 0.5 + 0.095)), darkSteel)
            fittedPlate("Head", "HelmetEyeSlit", Vector3.new(0.62, 0.035, 0.22),
                CFrame.new(0, head.Y * 0.035, -(head.Z * 0.5 + 0.145)), Color3.fromRGB(9, 10, 10), Enum.Material.SmoothPlastic)
            fittedPlate("Head", "HelmetChin", Vector3.new(0.76, 0.20, 0.22),
                CFrame.new(0, -head.Y * 0.27, -(head.Z * 0.5 + 0.10)), steel)
            -- Small dark ventilation perforations beneath the eye slit give the
            -- great helm a real faceplate pattern instead of a blank motorcycle visor.
            for row = 1, 2 do
                for column = 1, 7 do
                    local x = -head.X * 0.27 + (column - 1) * head.X * 0.09
                    local y = -head.Y * (row == 1 and 0.10 or 0.17)
                    weldArmorPiece(character, "Head", "HelmetVent_" .. row .. "_" .. column,
                        Vector3.new(0.025, 0.025, 0.018),
                        CFrame.new(x, y, -(head.Z * 0.5 + 0.155)),
                        Color3.fromRGB(12, 12, 11), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
                end
            end
            fittedPlate("Head", "HelmetLeftCheek", Vector3.new(0.22, 0.66, 0.92),
                CFrame.new(-head.X * 0.40, -head.Y * 0.12, 0), steel)
            fittedPlate("Head", "HelmetRightCheek", Vector3.new(0.22, 0.66, 0.92),
                CFrame.new(head.X * 0.40, -head.Y * 0.12, 0), steel)
            fittedPlate("Head", "HelmetNeckLame", Vector3.new(0.88, 0.22, 0.90),
                CFrame.new(0, -head.Y * 0.48, 0.08), darkSteel)
            for i = 1, 5 do
                local x = -head.X * 0.30 + (i - 1) * head.X * 0.15
                weldArmorPiece(character, "Head", "HelmetRivet_" .. i, Vector3.new(0.045, 0.045, 0.03),
                    CFrame.new(x, head.Y * 0.19, -(head.Z * 0.5 + 0.19)), gold, Enum.Material.Metal, Enum.PartType.Ball)
            end
        end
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
