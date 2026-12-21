local Players = game:GetService("Players")
local CharacterQualityService = {}

local REQUIRED_R15_PARTS = {
    "Head", "UpperTorso", "LowerTorso",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
}

local REQUIRED_ARMOR_PARTS = {
    "SWORDMASTERS_Gear_Breastplate",
    "SWORDMASTERS_Gear_BreastplateRidge",
    "SWORDMASTERS_Gear_Gorget",
    "SWORDMASTERS_Gear_Backplate",
    "SWORDMASTERS_Gear_LPauldronBase",
    "SWORDMASTERS_Gear_RPauldronBase",
    "SWORDMASTERS_Gear_LVambrace",
    "SWORDMASTERS_Gear_RVambrace",
    "SWORDMASTERS_Gear_LCuissFront",
    "SWORDMASTERS_Gear_RCuissFront",
    "SWORDMASTERS_Gear_LGreave",
    "SWORDMASTERS_Gear_RGreave",
    "SWORDMASTERS_Gear_HelmetCrown",
    "SWORDMASTERS_Gear_HelmetVisor",
    "SWORDMASTERS_Gear_HelmetEyeSlit",
}

function CharacterQualityService.Validate(character: Model)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local missing = {}
    if not humanoid then
        table.insert(missing, "Humanoid")
    elseif humanoid.RigType ~= Enum.HumanoidRigType.R15 then
        table.insert(missing, "R15 rig")
    end

    for _, partName in ipairs(REQUIRED_R15_PARTS) do
        if not character:FindFirstChild(partName) then
            table.insert(missing, partName)
        end
    end
    for _, armorPartName in ipairs(REQUIRED_ARMOR_PARTS) do
        local armorPart = character:FindFirstChild(armorPartName)
        if not armorPart or not armorPart:IsA("BasePart") then
            table.insert(missing, armorPartName)
        elseif armorPart.CanCollide or not armorPart.Massless then
            table.insert(missing, armorPartName .. " physics flags")
        end
    end

    if not character:FindFirstChildOfClass("BodyColors") then
        table.insert(missing, "BodyColors")
    end
    if humanoid and not humanoid:FindFirstChildOfClass("Animator") then
        table.insert(missing, "Animator")
    end

    local rightHand = character:FindFirstChild("RightHand")
    local upperTorso = character:FindFirstChild("UpperTorso")
    local lowerTorso = character:FindFirstChild("LowerTorso")
    if rightHand and not rightHand:FindFirstChild("SwordmastersWeaponGrip") then
        table.insert(missing, "weapon grip attachment")
    end
    if upperTorso and not upperTorso:FindFirstChild("SwordmastersBackWeapon") then
        table.insert(missing, "back weapon attachment")
    end
    if lowerTorso and not lowerTorso:FindFirstChild("SwordmastersHipWeapon") then
        table.insert(missing, "hip weapon attachment")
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
