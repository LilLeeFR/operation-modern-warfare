--!strict
-- Server-authoritative destruction for the medieval sandbox world.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local WorldDestructionService = {}
local debrisFolder: Folder?
local debrisParts = {}
local destroyedCount = 0
local MAX_DEBRIS = 140
local DEBRIS_LIFETIME = 28

local MATERIAL_HEALTH = {
    [Enum.Material.Glass] = 18,
    [Enum.Material.Wood] = 48,
    [Enum.Material.WoodPlanks] = 58,
    [Enum.Material.Fabric] = 22,
    [Enum.Material.Brick] = 125,
    [Enum.Material.Cobblestone] = 135,
    [Enum.Material.Slate] = 150,
    [Enum.Material.Concrete] = 165,
    [Enum.Material.Rock] = 175,
    [Enum.Material.Granite] = 190,
    [Enum.Material.Marble] = 160,
}

local function materialIsDestructible(material: Enum.Material): boolean
    return MATERIAL_HEALTH[material] ~= nil
end

local function structuralRole(name: string): string?
    local lower = string.lower(name)
    if string.find(lower, "roof", 1, true) then return "Roof" end
    for _, token in ipairs({"wall", "foundation", "pier", "pillar", "column", "support", "header", "beam", "post"}) do
        if string.find(lower, token, 1, true) then return "Support" end
    end
    return nil
end

local function getBuildingPart(part: BasePart): boolean
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local buildings = world and world:FindFirstChild("Buildings")
    return buildings ~= nil and part:IsDescendantOf(buildings)
end

local function getStructure(part: BasePart): Model?
    local buildings = Workspace:FindFirstChild("SWORDMASTERS_World")
    buildings = buildings and buildings:FindFirstChild("Buildings")
    local current = part.Parent
    while current and current ~= buildings do
        if current:IsA("Model") and current:GetAttribute("SwordmastersStructure") == true then
            return current
        end
        current = current.Parent
    end
    return nil
end

local function ensureDebrisFolder(): Folder
    if debrisFolder and debrisFolder.Parent then return debrisFolder end
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local folder = world and world:FindFirstChild("DestructionDebris")
    if not folder or not folder:IsA("Folder") then
        folder = Instance.new("Folder")
        folder.Name = "DestructionDebris"
        folder.Parent = world or Workspace
    end
    debrisFolder = folder
    return folder
end

local function spawnDebris(source: BasePart, direction: Vector3)
    local folder = ensureDebrisFolder()
    local glass = source.Material == Enum.Material.Glass
    local wood = source.Material == Enum.Material.Wood or source.Material == Enum.Material.WoodPlanks
    local count = glass and 5 or (wood and 4 or 3)
    for index = 1, count do
        local chunk = glass and Instance.new("WedgePart") or Instance.new("Part")
        chunk.Name = glass and "GlassShard" or (wood and "WoodSplinter" or "StoneFragment")
        chunk.Material = source.Material
        chunk.Color = source.Color
        chunk.Transparency = glass and math.max(0.12, source.Transparency) or 0
        local base = source.Size
        if glass then
            chunk.Size = Vector3.new(math.max(0.12, base.X * 0.16), math.max(0.12, base.Y * 0.18), math.max(0.25, base.Z * 0.28))
        elseif wood then
            chunk.Size = Vector3.new(math.max(0.14, base.X * 0.12), math.max(0.16, base.Y * 0.18), math.max(0.35, base.Z * 0.42))
        else
            chunk.Size = Vector3.new(math.max(0.22, base.X * 0.2), math.max(0.2, base.Y * 0.2), math.max(0.22, base.Z * 0.2))
        end
        chunk.CFrame = source.CFrame * CFrame.new(
            (math.random() - 0.5) * base.X * 0.55,
            (math.random() - 0.5) * base.Y * 0.55,
            (math.random() - 0.5) * base.Z * 0.55
        ) * CFrame.Angles(math.random(), math.random(), math.random())
        chunk.Anchored = false
        chunk.CanCollide = not glass
        chunk.CanTouch = false
        chunk.CanQuery = false
        chunk.Parent = folder
        for index = #debrisParts, 1, -1 do
            if not debrisParts[index] or not debrisParts[index].Parent then
                table.remove(debrisParts, index)
            end
        end
        table.insert(debrisParts, chunk)
        if #debrisParts > MAX_DEBRIS then
            local oldest = table.remove(debrisParts, 1)
            if oldest and oldest.Parent then oldest:Destroy() end
        end
        local mass = math.max(0.1, chunk.AssemblyMass)
        local impulseDirection = direction.Magnitude > 0.01 and direction.Unit or Vector3.new(0, 1, 0)
        chunk:ApplyImpulse((impulseDirection * 9 + Vector3.new(0, 8, 0)) * mass)
        chunk:ApplyAngularImpulse(Vector3.new(math.random(-7, 7), math.random(-7, 7), math.random(-7, 7)) * mass)
        if chunk:CanSetNetworkOwnership() then chunk:SetNetworkOwner(nil) end
        Debris:AddItem(chunk, DEBRIS_LIFETIME)
    end
    Workspace:SetAttribute("SwordmastersDestructionDebrisCount", #folder:GetChildren())
end

local function collapseStructure(structure: Model, direction: Vector3)
    if structure:GetAttribute("SwordmastersCollapsed") == true then return end
    structure:SetAttribute("SwordmastersCollapsed", true)
    for _, part in ipairs(structure:GetDescendants()) do
        if part:IsA("BasePart") and part:GetAttribute("SwordmastersStructuralRole") == "Roof" then
            part.Anchored = false
            part.CanCollide = true
            if part:CanSetNetworkOwnership() then part:SetNetworkOwner(nil) end
            local mass = math.max(1, part.AssemblyMass)
            local push = direction.Magnitude > 0.01 and direction.Unit or Vector3.new(0, 0, 1)
            part:ApplyImpulse((push * 8 + Vector3.new(0, -10, 0)) * mass)
        end
    end
    Workspace:SetAttribute("SwordmastersStructureCollapseCount", (Workspace:GetAttribute("SwordmastersStructureCollapseCount") or 0) + 1)
end

local function checkStructure(structure: Model?, direction: Vector3)
    if not structure or not structure.Parent or structure:GetAttribute("SwordmastersCollapsed") == true then return end
    local remaining = 0
    for _, descendant in ipairs(structure:GetDescendants()) do
        if descendant:IsA("BasePart") and descendant:GetAttribute("SwordmastersStructuralRole") == "Support" then
            remaining += 1
        end
    end
    local original = structure:GetAttribute("SwordmastersOriginalSupportCount") or 0
    local threshold = math.max(1, math.floor(original * 0.35))
    structure:SetAttribute("SwordmastersRemainingSupportCount", remaining)
    if original > 0 and remaining <= threshold then collapseStructure(structure, direction) end
end

function WorldDestructionService.DamagePart(player: Player, part: BasePart, damage: number, direction: Vector3): boolean
    if not player or player.Parent ~= Players or not part or not part.Parent then return false end
    if not part:IsA("BasePart") or part:GetAttribute("SwordmastersDestructible") ~= true then return false end
    if not getBuildingPart(part) then return false end
    local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return false end
    if type(damage) ~= "number" or damage <= 0 or damage > 60 then return false end

    local now = os.clock()
    local lastHit = part:GetAttribute("SwordmastersLastDamageAt")
    if type(lastHit) == "number" and now - lastHit < 0.18 then return false end
    part:SetAttribute("SwordmastersLastDamageAt", now)

    local maximum = part:GetAttribute("SwordmastersMaxDurability")
    if type(maximum) ~= "number" then
        maximum = MATERIAL_HEALTH[part.Material] or 80
        part:SetAttribute("SwordmastersMaxDurability", maximum)
    end
    local health = part:GetAttribute("SwordmastersDurability")
    if type(health) ~= "number" then health = maximum end
    health = math.max(0, health - damage)
    part:SetAttribute("SwordmastersDurability", health)
    part:SetAttribute("SwordmastersLastDamagedBy", player.UserId)

    if health > 0 then return true end

    local structure = getStructure(part)
    local role = part:GetAttribute("SwordmastersStructuralRole")
    spawnDebris(part, direction)
    part:Destroy()
    destroyedCount += 1
    Workspace:SetAttribute("SwordmastersDestroyedPartCount", destroyedCount)
    if structure and role == "Support" then
        checkStructure(structure, direction)
    elseif structure and role == "Roof" then
        collapseStructure(structure, direction)
    end
    return true
end

function WorldDestructionService.Initialize()
    local world = Workspace:WaitForChild("SWORDMASTERS_World")
    local buildings = world:WaitForChild("Buildings")
    local structureSupportCounts = {}

    for _, part in ipairs(buildings:GetDescendants()) do
        if part:IsA("BasePart") and materialIsDestructible(part.Material) then
            part:SetAttribute("SwordmastersDestructible", true)
            part:SetAttribute("SwordmastersMaxDurability", MATERIAL_HEALTH[part.Material])
            part:SetAttribute("SwordmastersDurability", MATERIAL_HEALTH[part.Material])
            local role = structuralRole(part.Name)
            if role then
                part:SetAttribute("SwordmastersStructuralRole", role)
                local structure = part:FindFirstAncestorOfClass("Model")
                if structure then
                    structure:SetAttribute("SwordmastersStructure", true)
                    if role == "Support" then
                        structureSupportCounts[structure] = (structureSupportCounts[structure] or 0) + 1
                    end
                end
            end
        end
    end

    for structure, count in pairs(structureSupportCounts) do
        structure:SetAttribute("SwordmastersOriginalSupportCount", count)
        structure:SetAttribute("SwordmastersRemainingSupportCount", count)
    end

    buildings.DescendantAdded:Connect(function(part)
        if part:IsA("BasePart") and materialIsDestructible(part.Material) then
            part:SetAttribute("SwordmastersDestructible", true)
            part:SetAttribute("SwordmastersMaxDurability", MATERIAL_HEALTH[part.Material])
            part:SetAttribute("SwordmastersDurability", MATERIAL_HEALTH[part.Material])
        end
    end)

    Workspace:SetAttribute("SwordmastersDestructiblePartCount", 0)
    for _, part in ipairs(buildings:GetDescendants()) do
        if part:IsA("BasePart") and part:GetAttribute("SwordmastersDestructible") == true then
            Workspace:SetAttribute("SwordmastersDestructiblePartCount", (Workspace:GetAttribute("SwordmastersDestructiblePartCount") or 0) + 1)
        end
    end
    print("[SWORDMASTERS] World destruction initialized with " .. tostring(Workspace:GetAttribute("SwordmastersDestructiblePartCount")) .. " destructible building parts.")
end

return WorldDestructionService
