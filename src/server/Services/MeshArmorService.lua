--!strict
-- Loads and safely adapts the free European Warrior mesh model to the R15 rig.
-- The source model is treated as untrusted geometry: scripts and non-geometry
-- instances are never copied into a live character.
local AssetService = game:GetService("AssetService")
local ServerStorage = game:GetService("ServerStorage")

local MeshArmorService = {}
local ASSET_ID = 440469579
local TEMPLATE_NAME = "SWORDMASTERS_EuropeanWarriorMeshTemplate"
local template: Model? = nil
local loadAttempted = false

local EXCLUDED_NAME_FRAGMENTS = {
    "shield", "axe", "sword", "weapon", "tool", "thumbnail", "camera",
    "handle", "arrow", "bow", "quiver"
}

local SAFE_VISUAL_CHILD_CLASSES = { SpecialMesh = true, SurfaceAppearance = true, Decal = true, Texture = true }

local BODY_PART_NAMES = {
    "Head", "UpperTorso", "LowerTorso",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
}

local function isExcluded(part: BasePart): boolean
    local name = string.lower(part.Name)
    for _, fragment in ipairs(EXCLUDED_NAME_FRAGMENTS) do
        if string.find(name, fragment, 1, true) then
            return true
        end
    end
    local ancestor = part.Parent
    while ancestor do
        if ancestor:IsA("Tool") then
            return true
        end
        local ancestorName = string.lower(ancestor.Name)
        for _, fragment in ipairs(EXCLUDED_NAME_FRAGMENTS) do
            if string.find(ancestorName, fragment, 1, true) then
                return true
            end
        end
        ancestor = ancestor.Parent
    end
    return false
end

local function loadTemplate(): (boolean, string?)
    local existing = ServerStorage:FindFirstChild(TEMPLATE_NAME)
    if existing and existing:IsA("Model") then
        template = existing
        return true, nil
    end

    local ok, loadedOrError = pcall(function()
        return AssetService:LoadAssetAsync(ASSET_ID)
    end)
    if not ok or not loadedOrError or not loadedOrError:IsA("Model") then
        return false, "AssetService could not load Creator Store asset " .. tostring(ASSET_ID) .. ": " .. tostring(loadedOrError)
    end

    local loaded = loadedOrError :: Model
    local safeTemplate = Instance.new("Model")
    safeTemplate.Name = TEMPLATE_NAME

    local copied = 0
    for _, descendant in ipairs(loaded:GetDescendants()) do
        if descendant:IsA("BasePart") and not isExcluded(descendant) then
            local clone = descendant:Clone()
            for _, nested in ipairs(clone:GetDescendants()) do
                if not SAFE_VISUAL_CHILD_CLASSES[nested.ClassName] then
                    nested:Destroy()
                end
            end
            clone.Anchored = true
            clone.CanCollide = false
            clone.CanTouch = false
            clone.CanQuery = false
            clone.Massless = true
            clone.Parent = safeTemplate
            copied += 1
        end
    end
    loaded:Destroy()

    if copied < 3 then
        safeTemplate:Destroy()
        return false, "The Creator Store model exposed only " .. tostring(copied) .. " usable non-weapon geometry pieces; keeping the safe procedural armor."
    end

    local boundsOk, bounds = pcall(function()
        local boxCFrame, boxSize = safeTemplate:GetBoundingBox()
        return { CFrame = boxCFrame, Size = boxSize }
    end)
    if not boundsOk or not bounds or bounds.Size.Y < 2 then
        safeTemplate:Destroy()
        return false, "The imported armor geometry has invalid dimensions; keeping the safe procedural armor."
    end

    safeTemplate.Parent = ServerStorage
    template = safeTemplate
    return true, nil
end

function MeshArmorService.Initialize()
    if loadAttempted then
        return template ~= nil
    end
    loadAttempted = true
    local ok, message = loadTemplate()
    if not ok then
        warn("[SWORDMASTERS] Mesh armor unavailable: " .. tostring(message))
    else
        local count = 0
        for _, child in ipairs((template :: Model):GetChildren()) do
            if child:IsA("BasePart") then
                count += 1
            end
        end
        print("[SWORDMASTERS] Sanitized medieval mesh armor loaded (" .. tostring(count) .. " geometry pieces).")
    end
    return ok
end

local function nearestBodyPart(character: Model, worldPosition: Vector3): BasePart?
    local nearest: BasePart? = nil
    local nearestDistance = math.huge
    for _, name in ipairs(BODY_PART_NAMES) do
        local candidate = character:FindFirstChild(name)
        if candidate and candidate:IsA("BasePart") then
            local distance = (candidate.Position - worldPosition).Magnitude
            if distance < nearestDistance then
                nearestDistance = distance
                nearest = candidate
            end
        end
    end
    return nearest
end

function MeshArmorService.Apply(character: Model): (boolean, string?)
    if not template then
        return false, "Mesh template is not loaded."
    end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 or not root or not root:IsA("BasePart") then
        return false, "A complete R15 character is required for mesh armor fitting."
    end

    local sourceCFrame, sourceSize = template:GetBoundingBox()
    local targetCFrame, targetSize = character:GetBoundingBox()
    if sourceSize.X <= 0 or sourceSize.Y <= 0 or sourceSize.Z <= 0
        or targetSize.X <= 0 or targetSize.Y <= 0 or targetSize.Z <= 0 then
        return false, "Source or character bounds are invalid."
    end

    -- Fit the source model's overall silhouette to the actual Robloxian 2.0
    -- character bounds. Individual pieces are then welded to the nearest R15
    -- body segment so shoulders, elbows, hips, and knees still articulate.
    local scale = Vector3.new(
        math.clamp(targetSize.X / sourceSize.X, 0.35, 2.5),
        math.clamp(targetSize.Y / sourceSize.Y, 0.35, 2.5),
        math.clamp(targetSize.Z / sourceSize.Z, 0.35, 2.5)
    )
    local added = 0
    local mappedBodyParts = {}

    for _, sourcePart in ipairs(template:GetChildren()) do
        if sourcePart:IsA("BasePart") then
            local relative = sourceCFrame:ToObjectSpace(sourcePart.CFrame)
            local scaledPosition = Vector3.new(
                relative.Position.X * scale.X,
                relative.Position.Y * scale.Y,
                relative.Position.Z * scale.Z
            )
            local fittedCFrame = targetCFrame * CFrame.new(scaledPosition) * relative.Rotation
            local bodyPart = nearestBodyPart(character, fittedCFrame.Position)
            if bodyPart then
                local piece = sourcePart:Clone()
                piece.Name = "SWORDMASTERS_Gear_Mesh_" .. tostring(added + 1)
                piece.Size = Vector3.new(
                    math.max(0.04, sourcePart.Size.X * scale.X),
                    math.max(0.04, sourcePart.Size.Y * scale.Y),
                    math.max(0.04, sourcePart.Size.Z * scale.Z)
                )
                piece.Anchored = false
                piece.CanCollide = false
                piece.CanTouch = false
                piece.CanQuery = false
                piece.Massless = true
                piece.CFrame = fittedCFrame
                piece.Parent = character

                local weld = Instance.new("WeldConstraint")
                weld.Part0 = bodyPart
                weld.Part1 = piece
                weld.Parent = piece
                mappedBodyParts[bodyPart.Name] = true
                added += 1
            end
        end
    end

    local mappedCount = 0
    for _ in pairs(mappedBodyParts) do
        mappedCount += 1
    end
    if added < 3 or mappedCount < 2 then
        for _, child in ipairs(character:GetChildren()) do
            if string.sub(child.Name, 1, 23) == "SWORDMASTERS_Gear_Mesh_" then
                child:Destroy()
            end
        end
        return false, "Imported geometry did not map across enough R15 body segments; keeping procedural armor."
    end

    character:SetAttribute("SwordmastersMeshArmorApplied", true)
    character:SetAttribute("SwordmastersMeshArmorPieceCount", added)
    return true, nil
end

return MeshArmorService
