local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CharacterConfig = require(ReplicatedStorage.Shared.Config.CharacterConfig)

local CharacterAppearanceService = {}
local APPEARANCE_FOLDER = "OMW_CharacterGear"

local function findPart(character: Model, names: {string}): BasePart?
    for _, name in names do
        local part = character:FindFirstChild(name)
        if part and part:IsA("BasePart") then return part end
    end
    return nil
end

local function applyProportions(humanoid: Humanoid)
    local proportions = CharacterConfig.Proportions
    local ok, err = pcall(function()
        local description = humanoid:GetAppliedDescription()
        description.HeightScale = proportions.HeightScale
        description.WidthScale = proportions.WidthScale
        description.DepthScale = proportions.DepthScale
        description.HeadScale = proportions.HeadScale
        description.BodyTypeScale = proportions.BodyTypeScale
        description.ProportionScale = proportions.ProportionScale
        humanoid:ApplyDescriptionReset(description)
        description:Destroy()
    end)
    if not ok then
        warn("[OperationModernWarfare] R15 proportion profile could not be applied:", err)
    end
end

local function makeGear(folder: Folder, name: string, size: Vector3, offset: CFrame, color: Color3, bodyPart: BasePart, shape: Enum.PartType?)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Shape = shape or Enum.PartType.Block
    part.Color = color
    part.Material = Enum.Material.Fabric
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.CanCollide = CharacterConfig.Appearance.GearCanCollide
    part.CanTouch = false
    part.CanQuery = false
    part.Massless = CharacterConfig.Appearance.GearMassless
    part.CastShadow = CharacterConfig.Appearance.UseShadows
    part.CFrame = bodyPart.CFrame * offset
    part:SetAttribute("OMWCharacterCosmetic", true)
    part.Parent = folder
    local weld = Instance.new("WeldConstraint")
    weld.Name = "GearWeld"
    weld.Part0 = bodyPart
    weld.Part1 = part
    weld.Parent = part
    return part
end

local function setUniformColors(character: Model)
    local bodyColors = character:FindFirstChildOfClass("BodyColors")
    if not bodyColors then
        bodyColors = Instance.new("BodyColors")
        bodyColors.Parent = character
    end
    local color = CharacterConfig.Appearance.BodyColor
    bodyColors.HeadColor3 = CharacterConfig.Appearance.HeadColor
    bodyColors.TorsoColor3 = color
    bodyColors.LeftArmColor3 = color
    bodyColors.RightArmColor3 = color
    bodyColors.LeftLegColor3 = color
    bodyColors.RightLegColor3 = color
end

local function addWeaponAttachments(character: Model)
    local upperTorso = findPart(character, {"UpperTorso", "Torso"})
    local rightHand = findPart(character, {"RightHand", "Right Arm"})
    local leftHand = findPart(character, {"LeftHand", "Left Arm"})
    if not upperTorso then return end
    local definitions = {
        {name = "WeaponBack", parent = upperTorso, position = Vector3.new(0, 0.15, 0.48), orientation = Vector3.new(0, 180, 0)},
        {name = "RadioMount", parent = upperTorso, position = Vector3.new(0.48, 0.2, 0), orientation = Vector3.zero},
        {name = "LeftShoulderGear", parent = upperTorso, position = Vector3.new(-0.58, 0.42, 0), orientation = Vector3.zero},
        {name = "RightShoulderGear", parent = upperTorso, position = Vector3.new(0.58, 0.42, 0), orientation = Vector3.zero},
    }
    if rightHand then
        table.insert(definitions, {name = "WeaponGrip", parent = rightHand, position = Vector3.new(0, -0.12, -0.12), orientation = Vector3.zero})
    elseif leftHand then
        table.insert(definitions, {name = "WeaponGrip", parent = leftHand, position = Vector3.new(0, -0.12, -0.12), orientation = Vector3.zero})
    end
    for _, definition in definitions do
        if not definition.parent:FindFirstChild(definition.name) then
            local attachment = Instance.new("Attachment")
            attachment.Name = definition.name
            attachment.Position = definition.position
            attachment.Orientation = definition.orientation
            attachment.Parent = definition.parent
        end
    end
end

function CharacterAppearanceService.Apply(character: Model)
    local previous = character:FindFirstChild(APPEARANCE_FOLDER)
    if previous then previous:Destroy() end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15 then
        applyProportions(humanoid)
    end
    local head = findPart(character, {"Head"})
    local torso = findPart(character, {"UpperTorso", "Torso"})
    if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 or not head or not torso then
        return false, "Expected a complete R15 character."
    end
    local folder = Instance.new("Folder")
    folder.Name = APPEARANCE_FOLDER
    folder.Parent = character
    setUniformColors(character)

    if CharacterConfig.Appearance.AddHelmet then
        makeGear(folder, "CombatHelmetShell", Vector3.new(1.12, 0.42, 1.12), CFrame.new(0, 0.27, 0), CharacterConfig.Appearance.GearColor, head, Enum.PartType.Ball)
        makeGear(folder, "HelmetFrontMount", Vector3.new(0.24, 0.12, 0.1), CFrame.new(0, 0.08, -0.52), CharacterConfig.Appearance.GearDarkColor, head)
    end
    if CharacterConfig.Appearance.AddVest then
        makeGear(folder, "TacticalVestFront", Vector3.new(1.42, 0.82, 0.18), CFrame.new(0, -0.02, -0.34), CharacterConfig.Appearance.GearColor, torso)
        makeGear(folder, "TacticalVestBack", Vector3.new(1.35, 0.72, 0.16), CFrame.new(0, 0, 0.32), CharacterConfig.Appearance.GearColor, torso)
        makeGear(folder, "VestShoulderLeft", Vector3.new(0.3, 0.12, 0.42), CFrame.new(-0.48, 0.43, 0), CharacterConfig.Appearance.GearDarkColor, torso)
        makeGear(folder, "VestShoulderRight", Vector3.new(0.3, 0.12, 0.42), CFrame.new(0.48, 0.43, 0), CharacterConfig.Appearance.GearDarkColor, torso)
    end
    if CharacterConfig.Appearance.AddPouches then
        for index = 1, 3 do
            local x = -0.43 + ((index - 1) * 0.43)
            makeGear(folder, "MagazinePouch" .. index, Vector3.new(0.28, 0.3, 0.2), CFrame.new(x, -0.28, -0.47), CharacterConfig.Appearance.GearDarkColor, torso)
        end
    end
    if CharacterConfig.Appearance.AddBackpack then
        makeGear(folder, "TacticalPack", Vector3.new(0.72, 0.82, 0.28), CFrame.new(0, 0.02, 0.48), CharacterConfig.Appearance.GearColor, torso)
    end
    addWeaponAttachments(character)
    character:SetAttribute("OMWAppearanceApplied", true)
    return true
end
return CharacterAppearanceService
