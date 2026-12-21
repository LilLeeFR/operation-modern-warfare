local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)

local WeaponViewmodel = {}
local camera
local model
local parts = {}
local currentId
local currentAttachmentKey
local renderBound = false
local recoil = 0
local sway = Vector2.zero
local reloadStartedAt = 0
local reloadDuration = 1.65
local bobClock = 0
local aiming = false
local aimAlpha = 0
local muzzleFlashUntil = 0
local muzzleFlashPart
local muzzleFlashLight
local equipStartedAt = 0
local player = Players.LocalPlayer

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
    muzzleFlashPart = addPart("MuzzleFlash", Vector3.new(0.24, 0.24, 0.34), CFrame.new(0, 0.015, -length * 1.2), Color3.fromRGB(255, 190, 86), Enum.Material.Neon, Enum.PartType.Ball)
    muzzleFlashPart.Transparency = 1
    muzzleFlashLight = Instance.new("PointLight")
    muzzleFlashLight.Name = "MuzzleFlashLight"
    muzzleFlashLight.Color = Color3.fromRGB(255, 190, 110)
    muzzleFlashLight.Range = 8
    muzzleFlashLight.Brightness = 0
    muzzleFlashLight.Parent = muzzleFlashPart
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
    addPart("EjectionPort", Vector3.new(0.035, 0.09, 0.19), CFrame.new(0.12, 0.035, -0.08), Color3.fromRGB(12, 15, 17), Enum.Material.Metal)
    addPart("ChargingHandle", Vector3.new(0.055, 0.075, 0.18), CFrame.new(-0.13, 0.1, 0.12), metal)
    addPart("BoltCatch", Vector3.new(0.055, 0.12, 0.1), CFrame.new(-0.13, -0.035, 0.18), metal)
    addPart("TriggerGuard", Vector3.new(0.13, 0.035, 0.18), CFrame.new(0, -0.22, length * 0.2), metal)
    addPart("Trigger", Vector3.new(0.035, 0.11, 0.035), CFrame.new(0, -0.18, length * 0.2), metal)
    addPart("LeftHandguardRail", Vector3.new(0.045, 0.055, length * 0.42), CFrame.new(-0.12, 0.08, -length * 0.55), metal)
    addPart("RightHandguardRail", Vector3.new(0.045, 0.055, length * 0.42), CFrame.new(0.12, 0.08, -length * 0.55), metal)
    addPart("StockButtpad", Vector3.new(0.22, 0.23, 0.07), CFrame.new(0, -0.015, length * 0.88), Color3.fromRGB(16, 19, 19), Enum.Material.Rubber)
    addPart("LeftSleeve", Vector3.new(0.24, 0.25, 0.72), CFrame.new(-0.34, -0.28, 0.32) * CFrame.Angles(math.rad(-16), math.rad(-12), math.rad(18)), Color3.fromRGB(78, 91, 69), Enum.Material.Fabric)
    addPart("LeftGlove", Vector3.new(0.22, 0.15, 0.24), CFrame.new(-0.29, -0.2, -0.12), Color3.fromRGB(35, 42, 36), Enum.Material.Fabric)
    addPart("RightSleeve", Vector3.new(0.24, 0.25, 0.66), CFrame.new(0.48, -0.3, 0.42) * CFrame.Angles(math.rad(-12), math.rad(8), math.rad(-18)), Color3.fromRGB(78, 91, 69), Enum.Material.Fabric)
    addPart("RightGlove", Vector3.new(0.22, 0.15, 0.24), CFrame.new(0.48, -0.22, 0.02), Color3.fromRGB(35, 42, 36), Enum.Material.Fabric)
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

local function render(deltaTime)
    camera = workspace.CurrentCamera
    if not camera or not model then return end
    if model.Parent ~= camera then model.Parent = camera end
    deltaTime = math.min(deltaTime or 1 / 60, 0.05)
    recoil = math.max(0, recoil - deltaTime * 2.8)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local moving = humanoid and humanoid.MoveDirection.Magnitude > 0.08
    local sprinting = player:GetAttribute("IsSprinting") == true and not aiming
    local crouching = player:GetAttribute("IsCrouching") == true
    local mouseDelta = UserInputService:GetMouseDelta()
    local targetSway = Vector2.new(-mouseDelta.X, -mouseDelta.Y) * 0.00115
    targetSway = Vector2.new(math.clamp(targetSway.X, -0.045, 0.045), math.clamp(targetSway.Y, -0.045, 0.045))
    sway = sway:Lerp(targetSway, math.clamp(deltaTime * 12, 0, 1))
    if moving then bobClock += deltaTime * (sprinting and 13 or 8) else bobClock += deltaTime * 2 end
    local bobX = moving and math.sin(bobClock) * (sprinting and 0.035 or 0.018) or 0
    local bobY = moving and math.abs(math.cos(bobClock)) * (sprinting and 0.045 or 0.024) or 0
    aimAlpha += ((aiming and 1 or 0) - aimAlpha) * math.clamp(deltaTime * 11, 0, 1)
    local sprintDrop = sprinting and 0.2 or 0
    local crouchRaise = crouching and 0.035 or 0
    local aimSwayScale = 1 - aimAlpha * 0.78
    local targetFov = aiming and 58 or (sprinting and 78 or 70)
    camera.FieldOfView += (targetFov - camera.FieldOfView) * math.clamp(deltaTime * 8, 0, 1)
    local equipAmount = equipStartedAt > 0 and (1 - math.clamp((os.clock() - equipStartedAt) / 0.34, 0, 1)) or 0
    if equipAmount <= 0 then equipStartedAt = 0 end
    if muzzleFlashPart then
        local flashActive = os.clock() < muzzleFlashUntil
        muzzleFlashPart.Transparency = flashActive and 0.08 or 1
        if muzzleFlashLight then muzzleFlashLight.Brightness = flashActive and 2.8 or 0 end
    end
    local reloadAmount = 0
    local reloadElapsed = os.clock() - reloadStartedAt
    if reloadStartedAt > 0 and reloadElapsed < reloadDuration then
        reloadAmount = math.sin(math.clamp(reloadElapsed / reloadDuration, 0, 1) * math.pi)
    elseif reloadStartedAt > 0 then
        reloadStartedAt = 0
    end
    local baseX = 0.68 + (0.1 - 0.68) * aimAlpha
    local baseY = -0.67 + ( -0.61 + 0.67) * aimAlpha
    local baseZ = -1.25 + (-1.08 + 1.25) * aimAlpha
    local base = CFrame.new(baseX + bobX + sway.X * 0.55 * aimSwayScale, baseY + recoil * 0.12 + bobY * (1 - aimAlpha) + crouchRaise - sprintDrop - reloadAmount * 0.12 - equipAmount * 0.22, baseZ + recoil * 0.16 + reloadAmount * 0.1)
        * CFrame.Angles(math.rad(-2 - recoil * 5 + (sprinting and 12 or 0) + reloadAmount * 12 + equipAmount * 22 + sway.Y * 18 * aimSwayScale), math.rad(2 + sway.X * 24 * aimSwayScale), math.rad(1 - sway.X * 22 * aimSwayScale + (sprinting and -7 or 0) - equipAmount * 18))
    for _, entry in parts do
        local offset = entry.offset
        if entry.instance.Name == "Magazine" and reloadStartedAt > 0 then
            local phase = math.clamp(reloadElapsed / reloadDuration, 0, 1)
            local magazineDrop = phase < 0.34 and phase / 0.34 or (phase < 0.62 and 1 - (phase - 0.34) / 0.28 or 0)
            offset = offset * CFrame.new(0, -magazineDrop * 0.32, 0)
        end
        entry.instance.CFrame = camera.CFrame * base * offset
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
    equipStartedAt = os.clock()
    currentAttachmentKey = attachmentKey
    if not renderBound then
        renderBound = true
        RunService:BindToRenderStep("OMW_WeaponViewmodel", Enum.RenderPriority.Camera.Value + 1, render)
    end
end

function WeaponViewmodel.Kick()
    recoil = math.min(1, recoil + 0.22)
end

function WeaponViewmodel.Flash()
    muzzleFlashUntil = os.clock() + 0.045
end

function WeaponViewmodel.Reload()
    reloadStartedAt = os.clock()
end

function WeaponViewmodel.SetAiming(enabled)
    aiming = enabled == true
end

function WeaponViewmodel.Destroy()
    aiming = false
    aimAlpha = 0
    if camera then camera.FieldOfView = 70 end
    if renderBound then
        RunService:UnbindFromRenderStep("OMW_WeaponViewmodel")
        renderBound = false
    end
    if model then model:Destroy(); model = nil end
    currentId = nil
    currentAttachmentKey = nil
    aiming = false
    aimAlpha = 0
    table.clear(parts)
end

return WeaponViewmodel
