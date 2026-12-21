--!strict
-- Sanitized mesh-based knight armor. The Creator Store source is treated as
-- untrusted: only visual BaseParts and approved visual descendants are copied.
local AssetService = game:GetService("AssetService")
local ServerStorage = game:GetService("ServerStorage")

local MeshArmorService = {}
local ASSET_ID = 125699725030648
local TEMPLATE_NAME = "SWORDMASTERS_RoyalGuardArmorTemplate"
local template: Model? = nil
local loadAttempted = false

local EXCLUDED = {"sword", "shield", "weapon", "tool", "camera", "thumbnail", "dummy", "rig"}
local SAFE_CHILDREN = { SurfaceAppearance = true, SpecialMesh = true, Decal = true, Texture = true }

local BODY_PARTS = {
    "Head", "UpperTorso", "LowerTorso",
    "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
}

local function excluded(part: BasePart): boolean
    local current: Instance? = part
    while current do
        local name = string.lower(current.Name)
        for _, token in ipairs(EXCLUDED) do
            if string.find(name, token, 1, true) then return true end
        end
        if current:IsA("Tool") then return true end
        current = current.Parent
    end
    return false
end

local function loadTemplate(): (boolean, string?)
    local cached = ServerStorage:FindFirstChild(TEMPLATE_NAME)
    if cached and cached:IsA("Model") then
        template = cached
        return true, nil
    end

    local ok, result = pcall(function()
        return AssetService:LoadAssetAsync(ASSET_ID)
    end)
    if not ok or not result or not result:IsA("Model") then
        return false, "Roblox could not load free armor asset " .. tostring(ASSET_ID) .. ": " .. tostring(result)
    end

    local source = result :: Model
    local safe = Instance.new("Model")
    safe.Name = TEMPLATE_NAME
    local count = 0

    for _, item in ipairs(source:GetDescendants()) do
        if item:IsA("BasePart") and not excluded(item) then
            local copy = item:Clone()
            for _, child in ipairs(copy:GetDescendants()) do
                if not SAFE_CHILDREN[child.ClassName] then child:Destroy() end
            end
            copy.Anchored = true
            copy.CanCollide = false
            copy.CanTouch = false
            copy.CanQuery = false
            copy.Massless = true
            copy.Parent = safe
            count += 1
        end
    end
    source:Destroy()

    if count < 5 then
        safe:Destroy()
        return false, "The selected armor asset contained only " .. tostring(count) .. " usable geometry pieces."
    end

    local _, size = safe:GetBoundingBox()
    if size.X < 0.1 or size.Y < 0.1 or size.Z < 0.1 then
        safe:Destroy()
        return false, "The selected armor model has invalid bounds."
    end

    safe.Parent = ServerStorage
    template = safe
    print("[SWORDMASTERS] Sanitized mesh knight armor loaded: " .. tostring(count) .. " pieces.")
    return true, nil
end

function MeshArmorService.Initialize(): boolean
    if loadAttempted then return template ~= nil end
    loadAttempted = true
    local ok, message = loadTemplate()
    if not ok then warn("[SWORDMASTERS] Mesh armor unavailable: " .. tostring(message)) end
    return ok
end

local function nearestBodyPart(character: Model, position: Vector3): BasePart?
    local best: BasePart? = nil
    local bestDistance = math.huge
    for _, name in ipairs(BODY_PARTS) do
        local part = character:FindFirstChild(name)
        if part and part:IsA("BasePart") then
            local distance = (part.Position - position).Magnitude
            if distance < bestDistance then bestDistance = distance; best = part end
        end
    end
    return best
end

function MeshArmorService.Apply(character: Model): (boolean, string?)
    if not template then return false, "Mesh armor template did not load." end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
        return false, "Mesh armor requires a complete R15 character."
    end

    local sourceFrame, sourceSize = template:GetBoundingBox()
    local targetFrame, targetSize = character:GetBoundingBox()
    if sourceSize.X <= 0 or sourceSize.Y <= 0 or sourceSize.Z <= 0 then
        return false, "Source armor bounds are invalid."
    end

    -- Fit by a single uniform factor to preserve the authored mesh proportions.
    -- The previous implementation stretched X/Y/Z independently, which distorted
    -- every imported plate and caused the oversized, mismatched silhouette.
    local uniformScale = math.clamp(math.min(
        targetSize.X / sourceSize.X,
        targetSize.Y / sourceSize.Y,
        targetSize.Z / sourceSize.Z
    ) * 0.94, 0.05, 3.0)

    local added = 0
    local mapped = {}
    for _, sourcePart in ipairs(template:GetChildren()) do
        if sourcePart:IsA("BasePart") then
            local relative = sourceFrame:ToObjectSpace(sourcePart.CFrame)
            local scaledPosition = relative.Position * uniformScale
            local fittedFrame = targetFrame * CFrame.new(scaledPosition) * relative.Rotation
            local body = nearestBodyPart(character, fittedFrame.Position)
            if body then
                local piece = sourcePart:Clone()
                piece.Name = "SWORDMASTERS_Gear_Mesh_" .. tostring(added + 1)
                piece.Size = sourcePart.Size * uniformScale
                piece.CFrame = fittedFrame
                piece.Anchored = false
                piece.CanCollide = false
                piece.CanTouch = false
                piece.CanQuery = false
                piece.Massless = true
                piece.Parent = character
                local weld = Instance.new("WeldConstraint")
                weld.Part0 = body
                weld.Part1 = piece
                weld.Parent = piece
                mapped[body.Name] = true
                added += 1
            end
        end
    end

    local mappedCount = 0
    for _ in pairs(mapped) do mappedCount += 1 end
    if added < 5 or mappedCount < 3 then
        for _, child in ipairs(character:GetChildren()) do
            if string.sub(child.Name, 1, 23) == "SWORDMASTERS_Gear_Mesh_" then child:Destroy() end
        end
        return false, "Mesh armor did not map across enough body segments (" .. tostring(added) .. " pieces, " .. tostring(mappedCount) .. " segments)."
    end

    character:SetAttribute("SwordmastersMeshArmorApplied", true)
    character:SetAttribute("SwordmastersMeshArmorPieceCount", added)
    return true, nil
end

return MeshArmorService
