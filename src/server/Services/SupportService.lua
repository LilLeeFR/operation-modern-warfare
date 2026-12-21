local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DestructionService = require(script.Parent.DestructionService)
local VehicleService = require(script.Parent.VehicleService)
local MatchService = require(script.Parent.MatchService)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)

local SupportService = {}
local cooldowns = {}
local airCooldowns = {}
local COOLDOWN = 180
local AIR_COOLDOWN = 300
local STRIKE_COUNT = 3
local STRIKE_RADIUS = 26
local STRIKE_DAMAGE = 125
local random = Random.new()

local function getTargetPosition(player)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local direction = root.CFrame.LookVector
    local desired = root.Position + direction * 210
    local origin = desired + Vector3.new(0, 160, 0)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character, workspace:FindFirstChild("OMW_AI")}
    local result = workspace:Raycast(origin, Vector3.new(0, -320, 0), params)
    return result and result.Position or desired
end

local function detonate(position, attacker)
    local marker = Instance.new("Part")
    marker.Name = "ArtilleryTargetMarker"
    marker.Shape = Enum.PartType.Cylinder
    marker.Size = Vector3.new(0.35, STRIKE_RADIUS * 2, STRIKE_RADIUS * 2)
    marker.CFrame = CFrame.new(position + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
    marker.Anchored = true
    marker.CanCollide = false
    marker.CanTouch = false
    marker.CanQuery = false
    marker.Material = Enum.Material.Neon
    marker.Color = Color3.fromRGB(230, 48, 38)
    marker.Transparency = 0.35
    marker.Parent = workspace

    local warning = Instance.new("BillboardGui")
    warning.Size = UDim2.fromOffset(190, 32)
    warning.StudsOffset = Vector3.new(0, 4, 0)
    warning.AlwaysOnTop = true
    warning.Parent = marker
    local warningText = Instance.new("TextLabel")
    warningText.BackgroundTransparency = 1
    warningText.Size = UDim2.fromScale(1, 1)
    warningText.Font = Enum.Font.GothamBlack
    warningText.Text = "INCOMING ARTILLERY"
    warningText.TextColor3 = Color3.fromRGB(255, 80, 65)
    warningText.TextStrokeTransparency = 0.2
    warningText.TextSize = 14
    warningText.Parent = warning

    task.wait(2.5)
    if not marker.Parent then return end
    if attacker.Parent ~= Players or attacker:GetAttribute("InMatch") ~= true then
        marker:Destroy()
        return
    end
    marker:Destroy()
    local explosion = Instance.new("Explosion")
    explosion.Position = position
    explosion.BlastRadius = STRIKE_RADIUS
    explosion.BlastPressure = 0
    explosion.DestroyJointRadiusPercent = 0
    explosion.Parent = workspace
    Debris:AddItem(explosion, 3)

    DestructionService.ApplyExplosion(position, STRIKE_RADIUS, STRIKE_DAMAGE)
    VehicleService.ApplyExplosion(position, STRIKE_RADIUS, STRIKE_DAMAGE, attacker)
    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Exclude
    overlap.FilterDescendantsInstances = {}
    overlap.MaxParts = 200
    local hit = workspace:GetPartBoundsInRadius(position, STRIKE_RADIUS, overlap)
    local damaged = {}
    for _, part in hit do
        local model = part:FindFirstAncestorOfClass("Model")
        local humanoid = model and model:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.Health > 0 and not damaged[humanoid] then
            damaged[humanoid] = true
            local targetRoot = model:FindFirstChild("HumanoidRootPart")
            local targetPosition = targetRoot and targetRoot.Position or part.Position
            local offset = targetPosition - (position + Vector3.new(0, 1, 0))
            local distance = offset.Magnitude
            local visible = distance <= 0.1
            if distance > 0.1 and distance <= STRIKE_RADIUS then
                local rayParams = RaycastParams.new()
                rayParams.FilterType = Enum.RaycastFilterType.Exclude
                rayParams.FilterDescendantsInstances = {attacker.Character, model}
                visible = workspace:Raycast(position + Vector3.new(0, 1, 0), offset, rayParams) == nil
            end
            if visible and distance <= STRIKE_RADIUS then
                local scale = math.clamp(1 - distance / STRIKE_RADIUS, 0.15, 1)
                local before = humanoid.Health
                humanoid:TakeDamage(STRIKE_DAMAGE * scale)
                if before > 0 and humanoid.Health <= 0 and model:GetAttribute("Team") ~= attacker:GetAttribute("Team") then
                    MatchService.RecordKill(attacker:GetAttribute("Team"))
                end
            end
        end
    end
end

local function createSupportJet(startPosition, endPosition, targetPosition, attacker)
    local model = Instance.new("Model")
    model.Name = "OMW_AirSupportJet"
    local function addPart(name, size, offset, color)
        local item = Instance.new("Part")
        item.Name = name
        item.Size = size
        item.CFrame = CFrame.new(startPosition + offset)
        item.Anchored = true
        item.CanCollide = false
        item.CanTouch = false
        item.CanQuery = false
        item.Material = Enum.Material.Metal
        item.Color = color
        item.Parent = model
        return item
    end
    local body = addPart("Fuselage", Vector3.new(3.2, 2.2, 15), Vector3.zero, Color3.fromRGB(75, 84, 92))
    addPart("LeftWing", Vector3.new(15, 0.45, 4.5), Vector3.new(-7, 0, 0), Color3.fromRGB(58, 68, 77))
    addPart("RightWing", Vector3.new(15, 0.45, 4.5), Vector3.new(7, 0, 0), Color3.fromRGB(58, 68, 77))
    addPart("Tail", Vector3.new(7, 0.4, 3), Vector3.new(0, 0.7, 5.8), Color3.fromRGB(58, 68, 77))
    addPart("Fin", Vector3.new(0.5, 3, 4), Vector3.new(0, 2.2, 5.3), Color3.fromRGB(58, 68, 77))
    model.PrimaryPart = body
    model.Parent = workspace
    local direction = (endPosition - startPosition).Unit
    task.spawn(function()
        for step = 1, 55 do
            if not model.Parent or attacker.Parent ~= Players or attacker:GetAttribute("InMatch") ~= true then
                model:Destroy()
                return
            end
            local position = startPosition:Lerp(endPosition, step / 55)
            model:PivotTo(CFrame.lookAt(position, position + direction))
            if step == 18 or step == 28 or step == 38 then
                local offset = Vector3.new(random:NextNumber(-18, 18), 0, random:NextNumber(-18, 18))
                task.spawn(detonate, targetPosition + offset, attacker)
            end
            task.wait(0.09)
        end
        model:Destroy()
    end)
    Debris:AddItem(model, 8)
end

function SupportService.RequestArtillery(player)
    if player:GetAttribute("InMatch") ~= true then return false, "You must be deployed to request support." end
    local now = os.clock()
    local readyAt = cooldowns[player] or 0
    if now < readyAt then
        return false, string.format("Artillery ready in %d seconds.", math.ceil(readyAt - now))
    end
    local target = getTargetPosition(player)
    if not target then return false, "Unable to determine artillery target." end
    cooldowns[player] = now + COOLDOWN
    task.spawn(function()
        for strike = 1, STRIKE_COUNT do
            if player.Parent ~= Players or player:GetAttribute("InMatch") ~= true then return end
            local offset = Vector3.new(random:NextNumber(-12, 12), 0, random:NextNumber(-12, 12))
            detonate(target + offset, player)
            if strike < STRIKE_COUNT then task.wait(0.8) end
        end
    end)
    Logger.Info(player.Name .. " requested an artillery strike.")
    return true, "Artillery inbound."
end

function SupportService.RequestAirSupport(player)
    if player:GetAttribute("InMatch") ~= true then return false, "You must be deployed to request air support." end
    local now = os.clock()
    local readyAt = airCooldowns[player] or 0
    if now < readyAt then
        return false, string.format("Air support ready in %d seconds.", math.ceil(readyAt - now))
    end
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local target = getTargetPosition(player)
    if not root or not target then return false, "Unable to determine air support target." end
    local direction = root.CFrame.LookVector
    local startPosition = target - direction * 330 + Vector3.new(0, 180, 0)
    local endPosition = target + direction * 330 + Vector3.new(0, 180, 0)
    airCooldowns[player] = now + AIR_COOLDOWN
    createSupportJet(startPosition, endPosition, target, player)
    Logger.Info(player.Name .. " requested an air support flyover.")
    return true, "Air support flyover inbound."
end

function SupportService.Initialize()
    Players.PlayerRemoving:Connect(function(player)
        cooldowns[player] = nil
        airCooldowns[player] = nil
    end)
end

return SupportService
