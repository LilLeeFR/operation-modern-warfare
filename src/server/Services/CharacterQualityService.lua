local CharacterQualityService = {}
local REQUIRED_R15_PARTS = {
    "Head", "UpperTorso", "LowerTorso",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
}

function CharacterQualityService.Validate(character: Model): (boolean, {string})
    local issues = {}
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        table.insert(issues, "Humanoid missing")
    elseif humanoid.RigType ~= Enum.HumanoidRigType.R15 then
        table.insert(issues, "Character is not R15")
    end
    for _, partName in REQUIRED_R15_PARTS do
        local part = character:FindFirstChild(partName)
        if not part or not part:IsA("BasePart") then
            table.insert(issues, "Missing R15 body part: " .. partName)
        end
    end
    if not character:FindFirstChild("OMW_CharacterGear") then
        table.insert(issues, "Character gear folder missing")
    end
    local upperTorso = character:FindFirstChild("UpperTorso")
    if upperTorso and not upperTorso:FindFirstChild("WeaponBack") then
        table.insert(issues, "WeaponBack attachment missing")
    end
    return #issues == 0, issues
end
return CharacterQualityService
