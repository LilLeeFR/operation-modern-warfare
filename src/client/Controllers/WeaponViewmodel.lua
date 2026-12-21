local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)

local WeaponViewmodel = {}
local camera
local model
local parts = {}
local currentId
local currentAttachmentKey
local renderBound = false
local recoil = 0

local function addPart(name, size, offset, color, material, shape)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.CastShadow = false
    part.Color = color
    part.Material = material or Enum.Material.Metal
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    if shape then part.Shape = shape end
    if shape == Enum.PartType.Cylinder then offset = offset * CFrame.Angles(0, math.pi / 2, 0) end
    part.Parent = model
    table.insert(parts, {instance=part, offset=offset})
    return part
end

local function build(weaponId, attachments)
    if model then model:Destroy() end
    parts = {}
    model = Instance.new("Model")
    model.Name = "OMW_FirstPersonWeapon"
    local config = WeaponConfig.Weapons[weaponId]
    local category = config.Category
    local dark = Color3.fromRGB(31, 36, 39)
    local metal = Color3.fromRGB(65, 72, 75)
    local grip = Color3.fromRGB(24, 27, 28)
    local base = CFrame.new(0.68, -0.67, -1.25) * CFrame.Angles(math.rad(-2), math.rad(2), math.rad(1))
    local long = category == "Sniper Rifle" or category == "DMR" or category == "Machine Gun" or category == "Launcher"
    local length = category == "Pistol" and 0.48 or (category == "Shotgun" or category == "Sniper Rifle" or category == "Launcher") and 1.35 or 1
    addPart("Receiver", Vector3.new(0.22, 0.24, length), CFrame.new(0, 0, 0), dark, Enum.Material.Metal)
    addPart("UpperRail", Vector3.new(0.13, 0.045, length * 0.9), CFrame.new(0, 0.145, -0.02), metal)
    addPart("Barrel", Vector3.new(0.085, 0.085, length * 0.68), CFrame.new(0, 0.015, -length * 0.79), metal, Enum.Material.Metal, Enum.PartType.Cylinder)
    addPart("MuzzleRing", Vector3.new(0.13, 0.13, 0.07), CFrame.new(0, 0.015, -length * 1.13), dark, Enum.Material.Metal, Enum.PartType.Cylinder)
    addPart("Magazine", Vector3.new(0.15, category == "Machine Gun" and 0.38 or 0.28, 0.22), CFrame.new(0, -0.24, 0.04), grip, Enum.Material.Metal)
    addPart("PistolGrip", Vector3.new(0.14, 0.3, 0.17), CFrame.new(0, -0.25, length * 0.28) * CFrame.Angles(math.rad(-12), 0, 0), grip, Enum.Material.SmoothPlastic)
    if category ~= "Pistol" and category ~= "Launcher" then
        addPart("Handguard", Vector3.new(0.2, 0.19, length * 0.48), CFrame.new(0, -0.015, -length * 0.58), dark)
        addPart("Stock", Vector3.new(0.2, 0.2, 0.42), CFrame.new(0, -0.015, length * 0.68), grip, Enum.Material.SmoothPlastic)
        addPart("FrontSight", Vector3.new(0.055, 0.13, 0.055), CFrame.new(0, 0.22, -length * 0.85), metal)
        addPart("RearSight", Vector3.new(0.12, 0.08, 0.08), CFrame.new(0, 0.2, -0.08), metal)
    elseif category == "Launcher" then
        addPart("LauncherTube", Vector3.new(0.3, 0.3, 1.45), CFrame.new(0, 0.05, -0.5), metal, Enum.Material.Metal, Enum.PartType.Cylinder)
        addPart("LauncherGrip", Vector3.new(0.15, 0.25, 0.16), CFrame.new(0, -0.25, 0.15), grip)
    end
    if attachments then
        if attachments.Optic then
            local opticHeight = attachments.Optic == "Optic4x" and 0.28 or 0.22
            addPart("OpticBody", Vector3.new(0.16, opticHeight, 0.24), CFrame.new(0, 0.28, -0.05), dark)
            addPart("OpticLens", Vector3.new(0.12, opticHeight * 0.55, 0.025), CFrame.new(0, 0.29, -0.18), Color3.fromRGB(55, 155, 180), Enum.Material.Glass)
        end
        if attachments.Muzzle == "Suppressor" then
            addPart("Suppressor", Vector3.new(0.12, 0.12, 0.38), CFrame.new(0, 0.015, -length * 1.32), dark, Enum.Material.Metal, Enum.PartType.Cylinder)
        elseif attachments.Muzzle == "Compensator" then
            addPart("Compensator", Vector3.new(0.14, 0.14, 0.16), CFrame.new(0, 0.015, -length * 1.2), metal, Enum.Material.Metal, Enum.PartType.Cylinder)
        end
        if attachments.Underbarrel == "VerticalGrip" then
            addPart("VerticalGrip", Vector3.new(0.13, 0.24, 0.14), CFrame.new(0, -0.22, -length * 0.48), grip, Enum.Material.SmoothPlastic)
        end
    end
    model.Parent = camera
    currentId = weaponId
end

local function render()
    camera = workspace.CurrentCamera
    if not camera or not model then return end
    if model.Parent ~= camera then model.Parent = camera end
    recoil = math.max(0, recoil - 0.045)
    local base = CFrame.new(0.68, -0.67 + recoil * 0.12, -1.25 + recoil * 0.16) * CFrame.Angles(math.rad(-2 - recoil * 5), math.rad(2), math.rad(1))
    for _, entry in parts do
        entry.instance.CFrame = camera.CFrame * base * entry.offset
    end
end

function WeaponViewmodel.SetWeapon(weaponId, attachments)
    if not WeaponConfig.Weapons[weaponId] then return end
    camera = workspace.CurrentCamera
    if not camera then return end
    attachments = attachments or {}
    local attachmentKey = tostring(attachments.Optic) .. "|" .. tostring(attachments.Muzzle) .. "|" .. tostring(attachments.Underbarrel) .. "|" .. tostring(attachments.Magazine)
    if currentId == weaponId and currentAttachmentKey == attachmentKey and model then return end
    build(weaponId, attachments)
    currentAttachmentKey = attachmentKey
    if not renderBound then
        renderBound = true
        RunService:BindToRenderStep("OMW_WeaponViewmodel", Enum.RenderPriority.Camera.Value + 1, render)
    end
end

function WeaponViewmodel.Kick()
    recoil = math.min(1, recoil + 0.22)
end

function WeaponViewmodel.Destroy()
    if renderBound then
        RunService:UnbindFromRenderStep("OMW_WeaponViewmodel")
        renderBound = false
    end
    if model then model:Destroy(); model = nil end
    currentId = nil
    currentAttachmentKey = nil
    table.clear(parts)
end

return WeaponViewmodel
