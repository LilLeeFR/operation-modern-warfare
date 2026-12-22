local Players = game:GetService("Players")
local CharacterQualityService = {}

local REQUIRED_R6_PARTS = {
    "Head", "Torso", "HumanoidRootPart",
    "Left Arm", "Right Arm", "Left Leg", "Right Leg",
}

local REQUIRED_R15_PARTS = {
    "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
}

local REQUIRED_R6_ARMOR_PARTS = {
    "SWORDMASTERS_Gear_Breastplate",
    "SWORDMASTERS_Gear_BreastplateRidge",
    "SWORDMASTERS_Gear_GorgetFront",
    "SWORDMASTERS_Gear_GorgetBack",
    "SWORDMASTERS_Gear_Backplate",
    "SWORDMASTERS_Gear_LPauldronTop",
    "SWORDMASTERS_Gear_RPauldronTop",
    "SWORDMASTERS_Gear_LVambraceFront",
    "SWORDMASTERS_Gear_RVambraceFront",
    "SWORDMASTERS_Gear_LCuissFront",
    "SWORDMASTERS_Gear_RCuissFront",
    "SWORDMASTERS_Gear_LGreaveFront",
    "SWORDMASTERS_Gear_RGreaveFront",
    "SWORDMASTERS_Gear_HelmetCrownShell",
    "SWORDMASTERS_Gear_HelmetVisor",
    "SWORDMASTERS_Gear_HelmetEyeSlit",
    "SWORDMASTERS_Gear_Underlayer_GambesonTorso",
    "SWORDMASTERS_Gear_Underlayer_GambesonWaist",
    "SWORDMASTERS_Gear_Underlayer_LeftGambesonSleeve",
    "SWORDMASTERS_Gear_Underlayer_RightGambesonSleeve",
    "SWORDMASTERS_Gear_Underlayer_LeftTrousersUpper",
    "SWORDMASTERS_Gear_Underlayer_RightTrousersUpper",
    "SWORDMASTERS_Gear_Underlayer_LeftLeatherGlove",
    "SWORDMASTERS_Gear_Underlayer_RightLeatherGlove",
    "SWORDMASTERS_Gear_Underlayer_LeftSleeveCuff",
    "SWORDMASTERS_Gear_Underlayer_RightSleeveCuff",
    "SWORDMASTERS_Gear_Underlayer_LeftTrousersLower",
    "SWORDMASTERS_Gear_Underlayer_RightTrousersLower",
    "SWORDMASTERS_Gear_Underlayer_LeftLeatherBoot",
    "SWORDMASTERS_Gear_Underlayer_RightLeatherBoot",
    "SWORDMASTERS_Gear_TabardFront",
    "SWORDMASTERS_Gear_TabardBack",
    "SWORDMASTERS_Gear_TabardFrontGoldEdge",
    "SWORDMASTERS_Gear_TabardBackGoldEdge",
}

local REQUIRED_R15_ARMOR_PARTS = {
    "SWORDMASTERS_Gear_Breastplate",
    "SWORDMASTERS_Gear_BreastplateRidge",
    "SWORDMASTERS_Gear_GorgetFront",
    "SWORDMASTERS_Gear_GorgetBack",
    "SWORDMASTERS_Gear_Backplate",
    "SWORDMASTERS_Gear_LPauldronTop",
    "SWORDMASTERS_Gear_RPauldronTop",
    "SWORDMASTERS_Gear_LVambraceFront",
    "SWORDMASTERS_Gear_RVambraceFront",
    "SWORDMASTERS_Gear_LCuissFront",
    "SWORDMASTERS_Gear_RCuissFront",
    "SWORDMASTERS_Gear_LGreaveFront",
    "SWORDMASTERS_Gear_RGreaveFront",
    "SWORDMASTERS_Gear_HelmetCrownShell",
    "SWORDMASTERS_Gear_HelmetVisor",
    "SWORDMASTERS_Gear_HelmetEyeSlit",
    "SWORDMASTERS_Gear_Underlayer_GambesonTorso",
    "SWORDMASTERS_Gear_Underlayer_GambesonWaist",
    "SWORDMASTERS_Gear_Underlayer_LeftGambesonSleeve",
    "SWORDMASTERS_Gear_Underlayer_RightGambesonSleeve",
    "SWORDMASTERS_Gear_Underlayer_LeftTrousersUpper",
    "SWORDMASTERS_Gear_Underlayer_RightTrousersUpper",
    "SWORDMASTERS_Gear_Underlayer_LeftLeatherGlove",
    "SWORDMASTERS_Gear_Underlayer_RightLeatherGlove",
    "SWORDMASTERS_Gear_Underlayer_LeftSleeveCuff",
    "SWORDMASTERS_Gear_Underlayer_RightSleeveCuff",
    "SWORDMASTERS_Gear_Underlayer_LeftTrousersLower",
    "SWORDMASTERS_Gear_Underlayer_RightTrousersLower",
    "SWORDMASTERS_Gear_Underlayer_LeftLeatherBoot",
    "SWORDMASTERS_Gear_Underlayer_RightLeatherBoot",
    "SWORDMASTERS_Gear_TabardFront",
    "SWORDMASTERS_Gear_TabardBack",
    "SWORDMASTERS_Gear_TabardFrontGoldEdge",
    "SWORDMASTERS_Gear_TabardBackGoldEdge",
}

function CharacterQualityService.Validate(character: Model)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local missing = {}
    local isR6 = humanoid and humanoid.RigType == Enum.HumanoidRigType.R6
    local requiredBodyParts = isR6 and REQUIRED_R6_PARTS or REQUIRED_R15_PARTS
    local requiredArmorParts = isR6 and REQUIRED_R6_ARMOR_PARTS or REQUIRED_R15_ARMOR_PARTS

    if not humanoid then
        table.insert(missing, "Humanoid")
    end

    for _, partName in ipairs(requiredBodyParts) do
        local bodyPart = character:FindFirstChild(partName)
        if not bodyPart or not bodyPart:IsA("BasePart") then
            table.insert(missing, partName)
        end
    end

    local helmetRequired = character:GetAttribute("SwordmastersHelmetEnabled") ~= false
    for _, armorPartName in ipairs(requiredArmorParts) do
        local isHelmetPart = string.find(armorPartName, "_Helmet", 1, true) ~= nil
        if not isHelmetPart or helmetRequired then
            local armorPart = character:FindFirstChild(armorPartName)
            if not armorPart or not armorPart:IsA("BasePart") then
                table.insert(missing, armorPartName)
            elseif armorPart.CanCollide or armorPart.CanTouch or armorPart.CanQuery
                or not armorPart.Massless or armorPart.Anchored then
                table.insert(missing, armorPartName .. " physics flags")
            else
                local weld = armorPart:FindFirstChildOfClass("WeldConstraint")
                if not weld or weld.Part1 ~= armorPart or not weld.Part0 or not weld.Part0:IsA("BasePart") then
                    table.insert(missing, armorPartName .. " body weld")
                end
            end
        end
    end

    -- Check every generated armor/underlayer piece, not only the named essentials.
    -- This catches an accidentally collidable or unwelded decorative detail too.
    for _, child in ipairs(character:GetChildren()) do
        if string.sub(child.Name, 1, 18) == "SWORDMASTERS_Gear_" and child:IsA("BasePart") then
            local weld = child:FindFirstChildOfClass("WeldConstraint")
            if child.CanCollide or child.CanTouch or child.CanQuery or not child.Massless or child.Anchored then
                table.insert(missing, child.Name .. " unsafe physics")
            end
            if not weld or weld.Part1 ~= child or not weld.Part0 or not weld.Part0:IsA("BasePart") then
                table.insert(missing, child.Name .. " missing body weld")
            end
        end
    end

    local head = character:FindFirstChild("Head")
    local helmetShell = character:FindFirstChild("SWORDMASTERS_Gear_HelmetCrownShell")
    if head and head:IsA("BasePart") and helmetShell and helmetShell:IsA("BasePart") then
        if helmetShell.Size.X < head.Size.X or helmetShell.Size.Y < head.Size.Y or helmetShell.Size.Z < head.Size.Z then
            table.insert(missing, "helmet shell does not cover the generated head dimensions")
        end
    end

    if not character:FindFirstChildOfClass("BodyColors") then
        table.insert(missing, "BodyColors")
    end
    if humanoid and not humanoid:FindFirstChildOfClass("Animator") then
        table.insert(missing, "Animator")
    end

    local rightArm = character:FindFirstChild("Right Arm")
    local torso = character:FindFirstChild("Torso")
    if rightArm and not rightArm:FindFirstChild("SwordmastersWeaponGrip") then
        table.insert(missing, "R6 weapon grip attachment")
    end
    if torso and not torso:FindFirstChild("SwordmastersBackWeapon") then
        table.insert(missing, "R6 back weapon attachment")
    end
    if torso and not torso:FindFirstChild("SwordmastersHipWeapon") then
        table.insert(missing, "R6 hip weapon attachment")
    end

    if #missing > 0 then
        character:SetAttribute("SwordmastersCharacterQuality", "NeedsReview")
        warn("[SWORDMASTERS] Character validation failed: " .. table.concat(missing, ", "))
        return false, missing
    end

    character:SetAttribute("SwordmastersCharacterQuality", "Passed")
    return true, {}
end

function CharacterQualityService.Initialize()
    local function bindPlayer(player: Player)
        local function validateWhenVisualsReady(character: Model)
            task.spawn(function()
                local deadline = os.clock() + 12
                while character.Parent
                    and character:GetAttribute("SwordmastersVisualProfile") == nil
                    and os.clock() < deadline do
                    task.wait(0.1)
                end
                if character.Parent then
                    CharacterQualityService.Validate(character)
                end
            end)
        end

        player.CharacterAdded:Connect(validateWhenVisualsReady)
        if player.Character then
            validateWhenVisualsReady(player.Character)
        end
    end

    Players.PlayerAdded:Connect(bindPlayer)
    for _, player in Players:GetPlayers() do
        bindPlayer(player)
    end
end

return CharacterQualityService
