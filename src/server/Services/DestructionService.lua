local Terrain = workspace.Terrain

local DestructionService = {}
local debrisFolder
local impactMarkFolder
local debrisObjects = {}
local impactMarks = {}
local MAX_DEBRIS_PER_BLAST = 12
local MAX_PERSISTENT_DEBRIS = 180
local MAX_PERSISTENT_IMPACT_MARKS = 240
local MAX_ACTIVE_FIRES = 12
local MAX_FIRE_SPREAD_PARTS = 8
local activeFireCount = 0
local destroyedPartCount = 0
local impactCount = 0
local explosionCount = 0

-- Material profiles keep durability and damage response in one server-owned table.
-- Health values are gameplay durability points, not physical material measurements.
local MATERIAL_PROFILES = {
    [Enum.Material.Glass] = {Health = 18, BulletMultiplier = 1.8, ExplosionMultiplier = 1.35, PenetrationResistance = 1.2, Class = "Glass"},
    [Enum.Material.Wood] = {Health = 55, BulletMultiplier = 1.15, ExplosionMultiplier = 1.2, PenetrationResistance = 3.5, Class = "Wood"},
    [Enum.Material.WoodPlanks] = {Health = 65, BulletMultiplier = 1.1, ExplosionMultiplier = 1.15, PenetrationResistance = 3.2, Class = "Wood"},
    [Enum.Material.Fabric] = {Health = 24, BulletMultiplier = 1.35, ExplosionMultiplier = 1.4, PenetrationResistance = 0.45, Class = "Soft"},
    [Enum.Material.Plastic] = {Health = 48, BulletMultiplier = 1.1, ExplosionMultiplier = 1.1, PenetrationResistance = 2.2, Class = "Synthetic"},
    [Enum.Material.SmoothPlastic] = {Health = 48, BulletMultiplier = 1.1, ExplosionMultiplier = 1.1, PenetrationResistance = 2.2, Class = "Synthetic"},
    [Enum.Material.Metal] = {Health = 145, BulletMultiplier = 0.62, ExplosionMultiplier = 0.82, PenetrationResistance = 14, Class = "Metal"},
    [Enum.Material.CorrodedMetal] = {Health = 105, BulletMultiplier = 0.78, ExplosionMultiplier = 0.95, PenetrationResistance = 10, Class = "Metal"},
    [Enum.Material.DiamondPlate] = {Health = 175, BulletMultiplier = 0.52, ExplosionMultiplier = 0.72, PenetrationResistance = 18, Class = "Metal"},
    [Enum.Material.Foil] = {Health = 36, BulletMultiplier = 1.25, ExplosionMultiplier = 1.3, PenetrationResistance = 1.5, Class = "Metal"},
    [Enum.Material.Concrete] = {Health = 190, BulletMultiplier = 0.58, ExplosionMultiplier = 0.78, PenetrationResistance = 19, Class = "Masonry"},
    [Enum.Material.Brick] = {Health = 155, BulletMultiplier = 0.68, ExplosionMultiplier = 0.9, PenetrationResistance = 16, Class = "Masonry"},
    [Enum.Material.Rock] = {Health = 220, BulletMultiplier = 0.48, ExplosionMultiplier = 0.7, PenetrationResistance = 24, Class = "Stone"},
    [Enum.Material.Slate] = {Health = 210, BulletMultiplier = 0.5, ExplosionMultiplier = 0.72, PenetrationResistance = 22, Class = "Stone"},
    [Enum.Material.Granite] = {Health = 235, BulletMultiplier = 0.44, ExplosionMultiplier = 0.66, PenetrationResistance = 26, Class = "Stone"},
    [Enum.Material.Marble] = {Health = 205, BulletMultiplier = 0.5, ExplosionMultiplier = 0.72, PenetrationResistance = 22, Class = "Stone"},
    [Enum.Material.Asphalt] = {Health = 165, BulletMultiplier = 0.55, ExplosionMultiplier = 0.76, PenetrationResistance = 17, Class = "Masonry"},
    [Enum.Material.Cobblestone] = {Health = 175, BulletMultiplier = 0.56, ExplosionMultiplier = 0.8, PenetrationResistance = 17, Class = "Masonry"},
    [Enum.Material.Pavement] = {Health = 160, BulletMultiplier = 0.58, ExplosionMultiplier = 0.78, PenetrationResistance = 19, Class = "Masonry"},
    [Enum.Material.Sandstone] = {Health = 125, BulletMultiplier = 0.72, ExplosionMultiplier = 0.96, PenetrationResistance = 12, Class = "Stone"},
    [Enum.Material.Sand] = {Health = 42, BulletMultiplier = 1.2, ExplosionMultiplier = 1.25, PenetrationResistance = 2.8, Class = "Earth"},
    [Enum.Material.Ground] = {Health = 58, BulletMultiplier = 1.05, ExplosionMultiplier = 1.15, PenetrationResistance = 4, Class = "Earth"},
    [Enum.Material.Grass] = {Health = 35, BulletMultiplier = 1.25, ExplosionMultiplier = 1.3, PenetrationResistance = 2, Class = "Earth"},
    [Enum.Material.Ice] = {Health = 72, BulletMultiplier = 0.9, ExplosionMultiplier = 1.05, PenetrationResistance = 5, Class = "Ice"},
}

local function getMaterialProfile(material)
    return MATERIAL_PROFILES[material]
end

local function getOrInitializeHealth(part, profile)
    local maximum = part:GetAttribute("OMW_MaxHealth")
    if typeof(maximum) ~= "number" or maximum <= 0 then
        maximum = profile.Health
        part:SetAttribute("OMW_MaxHealth", maximum)
    end
    local health = part:GetAttribute("OMW_Health")
    if typeof(health) ~= "number" then
        health = maximum
        part:SetAttribute("OMW_Health", health)
    end
    if part:GetAttribute("OMW_MaterialClass") ~= profile.Class then
        part:SetAttribute("OMW_MaterialClass", profile.Class)
    end
    return maximum, math.clamp(health, 0, maximum)
end

local function getDestructibleRoot(part)
    if part:GetAttribute("OMW_Destructible") == true then return part end
    local ancestor = part.Parent
    while ancestor and ancestor ~= workspace do
        if ancestor:GetAttribute("OMW_Destructible") == true then return part end
        ancestor = ancestor.Parent
    end
    return nil
end

local function createImpactMark(position, normal, material)
    local mark = Instance.new("Part")
    mark.Name = "BulletImpact"
    mark.Shape = Enum.PartType.Cylinder
    mark.Size = Vector3.new(0.035, 0.15, 0.15)
    mark.Material = Enum.Material.SmoothPlastic
    if material == Enum.Material.Metal or material == Enum.Material.DiamondPlate then
        mark.Color = Color3.fromRGB(24, 24, 24)
    elseif material == Enum.Material.Glass then
        mark.Color = Color3.fromRGB(190, 218, 225)
        mark.Transparency = 0.2
    elseif material == Enum.Material.Wood or material == Enum.Material.WoodPlanks then
        mark.Color = Color3.fromRGB(65, 43, 27)
    else
        mark.Color = Color3.fromRGB(45, 43, 39)
    end
    mark.Anchored = true
    mark.CanCollide = false
    mark.CanTouch = false
    mark.CanQuery = false
    mark.CFrame = CFrame.lookAt(position + normal * 0.025, position + normal) * CFrame.Angles(0, math.pi / 2, 0)
    mark.Parent = impactMarkFolder or workspace
    table.insert(impactMarks, mark)
    if #impactMarks > MAX_PERSISTENT_IMPACT_MARKS then
        local oldest = table.remove(impactMarks, 1)
        if oldest and oldest.Parent then oldest:Destroy() end
    end
    workspace:SetAttribute("OMW_ImpactMarkCount", #impactMarks)
end

local function getPenetrationThickness(part, direction)
    local localDirection = part.CFrame:VectorToObjectSpace(direction.Unit)
    local half = part.Size * 0.5
    local projectedHalfDepth = math.abs(localDirection.X) * half.X
        + math.abs(localDirection.Y) * half.Y
        + math.abs(localDirection.Z) * half.Z
    return math.max(0.1, projectedHalfDepth * 2)
end

local function spawnDebris(source, direction, count)
    if not debrisFolder or not debrisFolder.Parent then
        debrisFolder = workspace:FindFirstChild("OMW_DestructionDebris")
        if not debrisFolder then
            debrisFolder = Instance.new("Folder")
            debrisFolder.Name = "OMW_DestructionDebris"
            debrisFolder.Parent = workspace
        end
    end

    local isGlass = source.Material == Enum.Material.Glass
    local isWood = source.Material == Enum.Material.Wood or source.Material == Enum.Material.WoodPlanks
    local spawned = math.min(count, MAX_DEBRIS_PER_BLAST)
    for index = 1, spawned do
        local chunk = isGlass and Instance.new("WedgePart") or Instance.new("Part")
        chunk.Name = isGlass and "GlassShard" or (isWood and "WoodSplinter" or "DestructionDebris")
        if isGlass then
            chunk.Size = Vector3.new(
                math.random(10, 22) / 100,
                math.random(12, 28) / 100,
                math.random(18, 42) / 100
            )
        elseif isWood then
            chunk.Size = Vector3.new(
                math.random(12, 22) / 100,
                math.random(16, 30) / 100,
                math.random(45, 105) / 100
            )
        else
            chunk.Size = Vector3.new(
                math.max(0.45, source.Size.X * 0.22),
                math.max(0.4, source.Size.Y * 0.24),
                math.max(0.4, source.Size.Z * 0.24)
            )
        end
        chunk.Material = source.Material
        chunk.Color = source.Color
        chunk.Transparency = isGlass and math.max(0.18, source.Transparency) or 0
        chunk.CFrame = source.CFrame * CFrame.new(
            (math.random() - 0.5) * source.Size.X * 0.55,
            (math.random() - 0.5) * source.Size.Y * 0.55,
            (math.random() - 0.5) * source.Size.Z * 0.55
        ) * CFrame.Angles(
            math.random() * math.pi,
            math.random() * math.pi,
            math.random() * math.pi
        )
        chunk.Anchored = false
        chunk.CanCollide = not isGlass
        chunk.CanTouch = false
        chunk.CanQuery = false
        chunk.Parent = debrisFolder
        table.insert(debrisObjects, chunk)
        if #debrisObjects > MAX_PERSISTENT_DEBRIS then
            local oldest = table.remove(debrisObjects, 1)
            if oldest and oldest.Parent then oldest:Destroy() end
        end

        local impulse = direction.Magnitude > 0 and direction.Unit or Vector3.new(0, 1, 0)
        local speed = isGlass and math.random(12, 24) or (isWood and math.random(9, 18) or math.random(8, 19))
        chunk.AssemblyLinearVelocity = impulse * speed + Vector3.new(0, math.random(5, 14), 0)
        chunk.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8))
        task.delay(2, function()
            if chunk.Parent then
                chunk.AssemblyLinearVelocity = Vector3.zero
                chunk.AssemblyAngularVelocity = Vector3.zero
                chunk.Anchored = true
                chunk.CanCollide = false
            end
        end)
        workspace:SetAttribute("OMW_DestructionDebrisCount", #debrisObjects)
    end
end


local function findStructure(part)
    local ancestor = part.Parent
    while ancestor and ancestor ~= workspace do
        if ancestor:GetAttribute("OMW_Structure") == true then return ancestor end
        ancestor = ancestor.Parent
    end
    return nil
end

local function updateStructureAfterPartDestroyed(structure, destroyedRole, direction)
    if not structure or not structure.Parent then return end
    if destroyedRole == "Roof" then
        structure:SetAttribute("OMW_StructureCollapsed", true)
        return
    end
    if destroyedRole ~= "Support" or structure:GetAttribute("OMW_StructureCollapsed") == true then return end

    local remainingSupports = 0
    for _, descendant in structure:GetDescendants() do
        if descendant:IsA("BasePart") and descendant:GetAttribute("OMW_StructuralRole") == "Support" then
            remainingSupports += 1
        end
    end
    local originalSupports = structure:GetAttribute("OMW_SupportCount") or 0
    local collapseThreshold = math.max(1, math.floor(originalSupports * 0.3))
    if originalSupports <= 0 or remainingSupports > collapseThreshold then return end

    structure:SetAttribute("OMW_StructureCollapsed", true)
    for _, descendant in structure:GetDescendants() do
        if descendant:IsA("BasePart") and descendant:GetAttribute("OMW_StructuralRole") == "Roof" then
            spawnDebris(descendant, direction, 8)
            descendant:Destroy()
            destroyedPartCount += 1
        end
    end
    workspace:SetAttribute("OMW_DestroyedPartCount", destroyedPartCount)
    workspace:SetAttribute("OMW_NavigationRevision", (workspace:GetAttribute("OMW_NavigationRevision") or 0) + 1)
    structure:SetAttribute("OMW_RemainingSupports", remainingSupports)
end

local function ignite(part)
    if not part.Parent or part:GetAttribute("OMW_OnFire")
        or (part.Material ~= Enum.Material.Wood and part.Material ~= Enum.Material.WoodPlanks)
        or getDestructibleRoot(part) == nil or activeFireCount >= MAX_ACTIVE_FIRES then
        return false
    end

    local profile = getMaterialProfile(part.Material)
    if not profile then return false end
    activeFireCount += 1
    part:SetAttribute("OMW_OnFire", true)
    workspace:SetAttribute("OMW_DestructionActiveFires", activeFireCount)

    local fire = Instance.new("Fire")
    fire.Name = "OMW_EnvironmentalFire"
    fire.Heat = 9
    fire.Size = math.clamp(math.max(part.Size.X, part.Size.Y, part.Size.Z) * 0.35, 3, 12)
    fire.Parent = part
    local smoke = Instance.new("Smoke")
    smoke.Name = "OMW_EnvironmentalSmoke"
    smoke.Color = Color3.fromRGB(92, 88, 80)
    smoke.Opacity = 0.32
    smoke.RiseVelocity = 7
    smoke.Size = math.clamp(math.max(part.Size.X, part.Size.Y, part.Size.Z) * 0.45, 4, 14)
    smoke.Parent = part

    task.spawn(function()
        local elapsed = 0
        while elapsed < 10 and part.Parent do
            task.wait(1)
            elapsed += 1
            if not part.Parent then break end

            local maximum, health = getOrInitializeHealth(part, profile)
            local fireDamage = 8
            health -= fireDamage
            part:SetAttribute("OMW_Health", math.max(0, health))
            part:SetAttribute("OMW_LastDamage", fireDamage)
            part:SetAttribute("OMW_Damaged", true)

            if health <= 0 then
                local structure = findStructure(part)
                local structuralRole = part:GetAttribute("OMW_StructuralRole")
                spawnDebris(part, Vector3.new(0, 1, 0), 5)
                part:Destroy()
                destroyedPartCount += 1
                workspace:SetAttribute("OMW_DestroyedPartCount", destroyedPartCount)
                workspace:SetAttribute("OMW_NavigationRevision", (workspace:GetAttribute("OMW_NavigationRevision") or 0) + 1)
                updateStructureAfterPartDestroyed(structure, structuralRole, Vector3.new(0, 1, 0))
                break
            end

            if elapsed % 2 == 0 and activeFireCount < MAX_ACTIVE_FIRES then
                local overlap = OverlapParams.new()
                overlap.FilterType = Enum.RaycastFilterType.Exclude
                overlap.MaxParts = MAX_FIRE_SPREAD_PARTS
                overlap.FilterDescendantsInstances = {part}
                local nearby = workspace:GetPartBoundsInRadius(part.Position, 7, overlap)
                local spreadParams = RaycastParams.new()
                spreadParams.FilterType = Enum.RaycastFilterType.Exclude
                spreadParams.FilterDescendantsInstances = {part}
                local spreadCount = 0
                for _, candidate in nearby do
                    if candidate.Parent and candidate:IsA("BasePart")
                        and (candidate.Material == Enum.Material.Wood or candidate.Material == Enum.Material.WoodPlanks)
                        and getDestructibleRoot(candidate) ~= nil
                        and not candidate:GetAttribute("OMW_OnFire") then
                        local offset = candidate.Position - part.Position
                        local spreadResult = workspace:Raycast(part.Position, offset, spreadParams)
                        local visible = not spreadResult or spreadResult.Instance == candidate
                        if visible then
                            if ignite(candidate) then spreadCount += 1 end
                            if spreadCount >= 2 or activeFireCount >= MAX_ACTIVE_FIRES then break end
                        end
                    end
                end
            end
        end

        if fire.Parent then fire:Destroy() end
        if smoke.Parent then smoke:Destroy() end
        if part.Parent then part:SetAttribute("OMW_OnFire", nil) end
        activeFireCount = math.max(0, activeFireCount - 1)
        workspace:SetAttribute("OMW_DestructionActiveFires", activeFireCount)
    end)
    return true
end

function DestructionService.ApplyImpact(result, damage, direction, penetrationEnergy)
    local part = result and result.Instance
    if not part or not part:IsA("BasePart") then return false end
    impactCount += 1
    workspace:SetAttribute("OMW_DestructionImpactCount", impactCount)
    createImpactMark(result.Position, result.Normal, part.Material)
    local profile = getMaterialProfile(part.Material)
    if not profile then return false, 0, 0 end

    local thickness = getPenetrationThickness(part, direction)
    local resistance = profile.PenetrationResistance or math.huge
    local penetrationCost = resistance * thickness
    local isDestructible = getDestructibleRoot(part) ~= nil
    local health = nil
    if isDestructible then
        local maximum
        maximum, health = getOrInitializeHealth(part, profile)
        local appliedDamage = math.max(1, damage * profile.BulletMultiplier)
        health -= appliedDamage
        part:SetAttribute("OMW_Health", math.max(0, health))
        part:SetAttribute("OMW_LastDamage", appliedDamage)
        part:SetAttribute("OMW_Damaged", true)
    end

    if isDestructible and health <= 0 then
        local wasGlass = part.Material == Enum.Material.Glass
        local structure = findStructure(part)
        local structuralRole = part:GetAttribute("OMW_StructuralRole")
        spawnDebris(part, direction, wasGlass and 3 or 5)
        part:Destroy()
        destroyedPartCount += 1
        workspace:SetAttribute("OMW_DestroyedPartCount", destroyedPartCount)
        workspace:SetAttribute("OMW_NavigationRevision", (workspace:GetAttribute("OMW_NavigationRevision") or 0) + 1)
        updateStructureAfterPartDestroyed(structure, structuralRole, direction)
        return true, 0, thickness
    end

    local energy = typeof(penetrationEnergy) == "number" and math.max(0, penetrationEnergy) or 0
    if energy >= penetrationCost then
        return true, penetrationCost, thickness
    end
    return false, 0, thickness
end

function DestructionService.ApplyExplosion(position, radius, damage)
    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Exclude
    overlap.MaxParts = 200
    overlap.FilterDescendantsInstances = debrisFolder and {debrisFolder} or {}
    local hitParts = workspace:GetPartBoundsInRadius(position, radius, overlap)
    explosionCount += 1
    workspace:SetAttribute("OMW_DestructionExplosionCount", explosionCount)
    workspace:SetAttribute("OMW_DestructionExplosionCandidateCount", #hitParts)

    local visibilityParams = RaycastParams.new()
    visibilityParams.FilterType = Enum.RaycastFilterType.Exclude
    visibilityParams.FilterDescendantsInstances = debrisFolder and {debrisFolder} or {}
    local damaged = {}
    local ignited = 0
    local destroyedThisBlast = 0
    local occludedParts = 0
    for _, part in hitParts do
        if part.Parent and part:IsA("BasePart") and getDestructibleRoot(part) and not damaged[part] then
            damaged[part] = true
            local offset = part.Position - position
            local distance = offset.Magnitude
            local obstruction = distance > 0.1 and workspace:Raycast(position, offset, visibilityParams) or nil
            local visible = not obstruction or obstruction.Instance == part
            if not visible then
                occludedParts += 1
                continue
            end

            local scale = math.clamp(1 - distance / radius, 0, 1)
            local profile = getMaterialProfile(part.Material)
            if profile then
                local maximum, health = getOrInitializeHealth(part, profile)
                local appliedDamage = damage * profile.ExplosionMultiplier * scale
                health -= appliedDamage
                part:SetAttribute("OMW_Health", math.max(0, health))
                part:SetAttribute("OMW_LastDamage", appliedDamage)
                part:SetAttribute("OMW_Damaged", true)
                if health <= 0 then
                    local structure = findStructure(part)
                    local structuralRole = part:GetAttribute("OMW_StructuralRole")
                    local debrisDirection = part.Position - position
                    if destroyedThisBlast < 6 then spawnDebris(part, debrisDirection, 4) end
                    destroyedThisBlast += 1
                    part:Destroy()
                    destroyedPartCount += 1
                    workspace:SetAttribute("OMW_DestroyedPartCount", destroyedPartCount)
                    workspace:SetAttribute("OMW_NavigationRevision", (workspace:GetAttribute("OMW_NavigationRevision") or 0) + 1)
                    updateStructureAfterPartDestroyed(structure, structuralRole, debrisDirection)
                elseif ignited < 8 then
                    ignite(part)
                    ignited += 1
                end
            end
        end
    end
    workspace:SetAttribute("OMW_ExplosionOccludedPartCount", occludedParts)
    local craterRadius = math.clamp(radius * 0.28, 3, 9)
    pcall(function()
        Terrain:FillBall(position - Vector3.new(0, 2, 0), craterRadius, Enum.Material.Air)
    end)
end

function DestructionService.Initialize()
    destroyedPartCount = 0
    impactCount = 0
    explosionCount = 0
    table.clear(debrisObjects)
    table.clear(impactMarks)
    activeFireCount = 0
    for _, folderName in {"OMW_DestructionDebris", "OMW_ImpactMarks"} do
        local oldFolder = workspace:FindFirstChild(folderName)
        if oldFolder then oldFolder:Destroy() end
    end

    debrisFolder = Instance.new("Folder")
    debrisFolder.Name = "OMW_DestructionDebris"
    debrisFolder.Parent = workspace
    impactMarkFolder = Instance.new("Folder")
    impactMarkFolder.Name = "OMW_ImpactMarks"
    impactMarkFolder.Parent = workspace

    workspace:SetAttribute("OMW_DestroyedPartCount", 0)
    workspace:SetAttribute("OMW_DestructionImpactCount", 0)
    workspace:SetAttribute("OMW_DestructionExplosionCount", 0)
    workspace:SetAttribute("OMW_DestructionDebrisCount", 0)
    workspace:SetAttribute("OMW_ImpactMarkCount", 0)
    workspace:SetAttribute("OMW_ExplosionOccludedPartCount", 0)
    workspace:SetAttribute("OMW_DestructionActiveFires", 0)
    workspace:SetAttribute("OMW_DestructionExplosionCandidateCount", 0)
    workspace:SetAttribute("OMW_NavigationRevision", 0)
end

return DestructionService
