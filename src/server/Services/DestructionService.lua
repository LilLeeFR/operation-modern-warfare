local Debris = game:GetService("Debris")
local Terrain = workspace.Terrain

local DestructionService = {}
local debrisFolder
local MAX_DEBRIS_PER_BLAST = 12
local destroyedPartCount = 0
local impactCount = 0
local explosionCount = 0

local MATERIAL_HEALTH = {
    [Enum.Material.Glass] = 18,
    [Enum.Material.Wood] = 55,
    [Enum.Material.WoodPlanks] = 65,
    [Enum.Material.Metal] = 145,
    [Enum.Material.CorrodedMetal] = 105,
    [Enum.Material.Concrete] = 190,
    [Enum.Material.Brick] = 155,
    [Enum.Material.Rock] = 220,
    [Enum.Material.Slate] = 210,
}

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
    mark.Shape = Enum.PartType.Ball
    mark.Size = Vector3.new(0.13, 0.13, 0.13)
    mark.Material = Enum.Material.SmoothPlastic
    mark.Color = material == Enum.Material.Metal and Color3.fromRGB(25, 25, 25) or Color3.fromRGB(35, 32, 29)
    mark.Anchored = true
    mark.CanCollide = false
    mark.CanTouch = false
    mark.CanQuery = false
    mark.CFrame = CFrame.new(position + normal * 0.035)
    mark.Parent = workspace
    Debris:AddItem(mark, 24)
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
    local spawned = math.min(count, MAX_DEBRIS_PER_BLAST)
    for index = 1, spawned do
        local chunk = Instance.new("Part")
        chunk.Name = "DestructionDebris"
        chunk.Size = Vector3.new(
            math.max(0.45, source.Size.X * 0.22),
            math.max(0.4, source.Size.Y * 0.24),
            math.max(0.4, source.Size.Z * 0.24)
        )
        chunk.Material = source.Material
        chunk.Color = source.Color
        chunk.CFrame = source.CFrame * CFrame.new(
            (math.random() - 0.5) * source.Size.X * 0.55,
            (math.random() - 0.5) * source.Size.Y * 0.55,
            (math.random() - 0.5) * source.Size.Z * 0.55
        )
        chunk.Anchored = false
        chunk.CanCollide = true
        chunk.CanTouch = false
        chunk.CanQuery = false
        chunk.Parent = debrisFolder
        local impulse = direction.Magnitude > 0 and direction.Unit or Vector3.new(0, 1, 0)
        chunk.AssemblyLinearVelocity = impulse * math.random(8, 19) + Vector3.new(0, math.random(5, 14), 0)
        chunk.AssemblyAngularVelocity = Vector3.new(math.random(-5, 5), math.random(-5, 5), math.random(-5, 5))
        Debris:AddItem(chunk, 10)
    end
end

local function ignite(part)
    if part:GetAttribute("OMW_OnFire") or (part.Material ~= Enum.Material.Wood and part.Material ~= Enum.Material.WoodPlanks) then return end
    part:SetAttribute("OMW_OnFire", true)
    local fire = Instance.new("Fire")
    fire.Name = "OMW_EnvironmentalFire"
    fire.Heat = 7
    fire.Size = math.clamp(math.max(part.Size.X, part.Size.Y, part.Size.Z) * 0.35, 3, 12)
    fire.Parent = part
    task.delay(8, function()
        if fire.Parent then fire:Destroy() end
        if part.Parent then part:SetAttribute("OMW_OnFire", nil) end
    end)
end

function DestructionService.ApplyImpact(result, damage, direction)
    local part = result and result.Instance
    if not part or not part:IsA("BasePart") then return false end
    impactCount += 1
    workspace:SetAttribute("OMW_DestructionImpactCount", impactCount)
    createImpactMark(result.Position, result.Normal, part.Material)
    if not getDestructibleRoot(part) then return false end

    local maximum = part:GetAttribute("OMW_MaxHealth") or MATERIAL_HEALTH[part.Material]
    if not maximum then return false end
    local health = part:GetAttribute("OMW_Health")
    if health == nil then
        health = maximum
        part:SetAttribute("OMW_MaxHealth", maximum)
    end
    health -= math.max(1, damage)
    part:SetAttribute("OMW_Health", math.max(0, health))
    part:SetAttribute("OMW_Damaged", true)
    if health > 0 then return false end

    local wasGlass = part.Material == Enum.Material.Glass
    spawnDebris(part, direction, wasGlass and 3 or 5)
    part:Destroy()
    destroyedPartCount += 1
    workspace:SetAttribute("OMW_DestroyedPartCount", destroyedPartCount)
    workspace:SetAttribute("OMW_NavigationRevision", (workspace:GetAttribute("OMW_NavigationRevision") or 0) + 1)
    return true
end

function DestructionService.ApplyExplosion(position, radius, damage)
    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Exclude
    local map = workspace:FindFirstChild("OMW_ActiveMap")
    overlap.FilterDescendantsInstances = {}
    local hitParts = workspace:GetPartBoundsInRadius(position, radius, overlap)
    explosionCount += 1
    workspace:SetAttribute("OMW_DestructionExplosionCount", explosionCount)
    local damaged = {}
    local ignited = 0
    local destroyedThisBlast = 0
    for _, part in hitParts do
        if part:IsA("BasePart") and getDestructibleRoot(part) and not damaged[part] then
            damaged[part] = true
            local distance = (part.Position - position).Magnitude
            local scale = math.clamp(1 - distance / radius, 0, 1)
            local maximum = part:GetAttribute("OMW_MaxHealth") or MATERIAL_HEALTH[part.Material]
            if maximum then
                local health = part:GetAttribute("OMW_Health") or maximum
                health -= damage * scale
                part:SetAttribute("OMW_MaxHealth", maximum)
                part:SetAttribute("OMW_Health", math.max(0, health))
                part:SetAttribute("OMW_Damaged", true)
                if health <= 0 then
                    if destroyedThisBlast < 6 then spawnDebris(part, part.Position - position, 4) end
                    destroyedThisBlast += 1
                    part:Destroy()
                    destroyedPartCount += 1
                    workspace:SetAttribute("OMW_DestroyedPartCount", destroyedPartCount)
                    workspace:SetAttribute("OMW_NavigationRevision", (workspace:GetAttribute("OMW_NavigationRevision") or 0) + 1)
                elseif ignited < 8 then
                    ignite(part)
                    ignited += 1
                end
            end
        end
    end
    local craterRadius = math.clamp(radius * 0.28, 3, 9)
    pcall(function()
        Terrain:FillBall(position - Vector3.new(0, 2, 0), craterRadius, Enum.Material.Air)
    end)
end

function DestructionService.Initialize()
    destroyedPartCount = 0
    impactCount = 0
    explosionCount = 0
    workspace:SetAttribute("OMW_DestroyedPartCount", 0)
    workspace:SetAttribute("OMW_DestructionImpactCount", 0)
    workspace:SetAttribute("OMW_DestructionExplosionCount", 0)
    workspace:SetAttribute("OMW_NavigationRevision", 0)
    debrisFolder = workspace:FindFirstChild("OMW_DestructionDebris")
    if not debrisFolder then
        debrisFolder = Instance.new("Folder")
        debrisFolder.Name = "OMW_DestructionDebris"
        debrisFolder.Parent = workspace
    end
end

return DestructionService
