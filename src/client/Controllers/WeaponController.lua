local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Debris = game:GetService("Debris")
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local WeaponViewmodel = require(script.Parent.WeaponViewmodel)
local CursorController = require(script.Parent.CursorController)

local WeaponController = {}
local player = Players.LocalPlayer
local request
local stateRemote
local currentState
local gui
local firing = false
local initialized = false
local menu

local function setMenuVisible(visible)
    if not menu then return end
    menu.Visible = visible
    if visible then
        task.defer(function()
            local playerGui = player:FindFirstChildOfClass("PlayerGui")
            if not menu or not menu.Visible or not playerGui or not menu:IsDescendantOf(playerGui) then return end
            for _, descendant in menu:GetDescendants() do
                if descendant:IsA("GuiButton") and descendant.Selectable and descendant.Visible
                    and descendant:IsDescendantOf(playerGui) then
                    GuiService.SelectedObject = descendant
                    break
                end
            end
        end)
    end
    CursorController.SetMenuOpen("Gunsmith", visible)
    if visible then
        WeaponController.SetFiring(false)
        WeaponController.SetAiming(false)
    end
end

local function makeButton(parent, text, position, size, callback)
    local button = Instance.new("TextButton")
    button.Size = size
    button.Position = position
    button.BackgroundColor3 = Color3.fromRGB(35, 45, 52)
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(240, 244, 246)
    button.TextSize = 13
    button.Font = Enum.Font.GothamMedium
    button.AutoButtonColor = true
    button.Parent = parent
    button.AutoButtonColor = false
    button.Selectable = true
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 5)
    corner.Parent = button
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(119, 145, 128)
    stroke.Transparency = 0.68
    stroke.Parent = button
    local function highlight(enabled)
        TweenService:Create(button, TweenInfo.new(0.12), {
            BackgroundColor3 = enabled and Color3.fromRGB(57, 79, 67) or Color3.fromRGB(35, 45, 52),
        }):Play()
        TweenService:Create(stroke, TweenInfo.new(0.12), {Transparency = enabled and 0.14 or 0.68}):Play()
    end
    button.MouseEnter:Connect(function() highlight(true) end)
    button.MouseLeave:Connect(function() highlight(false) end)
    button.SelectionGained:Connect(function() highlight(true) end)
    button.SelectionLost:Connect(function() highlight(false) end)
    button.Activated:Connect(callback)
    return button
end

local function updateHud()
    if not gui or not currentState then return end
    local panel = gui:FindFirstChild("Panel")
    if not panel then return end
    local crosshair = gui:FindFirstChild("Crosshair")
    if crosshair then crosshair.Visible = player:GetAttribute("ShowCrosshair") ~= false end
    panel.Weapon.Text = currentState.name .. "  |  " .. currentState.category
    panel.Ammo.Text = currentState.reloading and "RELOADING..." or string.format("%d  /  %d", currentState.ammo, currentState.reserve)
end

local function buildGunsmith()
    menu = Instance.new("Frame")
    menu.Name = "Gunsmith"
    menu.AnchorPoint = Vector2.new(0.5, 0.5)
    menu.Position = UDim2.fromScale(0.5, 0.5)
    menu.Size = UDim2.fromOffset(440, 390)
    menu.BackgroundColor3 = Color3.fromRGB(16, 22, 27)
    menu.BackgroundTransparency = 0.04
    menu.Visible = false
    menu.Parent = gui
    local menuScale = Instance.new("UIScale")
    menuScale.Name = "ResponsiveScale"
    menuScale.Parent = menu
    local camera = workspace.CurrentCamera
    if camera then
        local viewport = camera.ViewportSize
        menuScale.Scale = math.clamp(math.min((viewport.X * 0.92) / 440, (viewport.Y * 0.86) / 390), 0.55, 1)
    end
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = menu
    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Position = UDim2.fromOffset(14, 8)
    title.Size = UDim2.new(1, -28, 0, 30)
    title.Font = Enum.Font.GothamBold
    title.Text = "LOADOUT  /  GUNSMITH"
    title.TextSize = 17
    title.TextColor3 = Color3.fromRGB(235, 240, 242)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = menu

    local weapons = Instance.new("ScrollingFrame")
    weapons.Name = "Weapons"
    weapons.Position = UDim2.fromOffset(12, 46)
    weapons.Size = UDim2.new(0.53, -14, 1, -58)
    weapons.BackgroundColor3 = Color3.fromRGB(24, 31, 37)
    weapons.BorderSizePixel = 0
    weapons.ScrollBarThickness = 5
    weapons.CanvasSize = UDim2.fromOffset(0, 0)
    weapons.Parent = menu
    local weaponLayout = Instance.new("UIListLayout")
    weaponLayout.Padding = UDim.new(0, 5)
    weaponLayout.Parent = weapons
    local weaponIds = {"M4A1","AK12","SCARH","MP5","Vector","M870","M249","M240B","M24","MK14","M9","M1911","RPG7","Frag"}
    for _, id in weaponIds do
        local config = WeaponConfig.Weapons[id]
        makeButton(weapons, config.Name .. "  ·  " .. config.Category, UDim2.fromOffset(5, 0), UDim2.new(1, -10, 0, 31), function()
            request:FireServer("Equip", id)
            setMenuVisible(false)
        end)
    end
    task.defer(function()
        weapons.CanvasSize = UDim2.fromOffset(0, weaponLayout.AbsoluteContentSize.Y + 8)
    end)

    local attachments = Instance.new("Frame")
    attachments.Name = "Attachments"
    attachments.Position = UDim2.new(0.55, 0, 0, 46)
    attachments.Size = UDim2.new(0.43, -12, 1, -58)
    attachments.BackgroundTransparency = 1
    attachments.Parent = menu
    local attachmentTitle = Instance.new("TextLabel")
    attachmentTitle.BackgroundTransparency = 1
    attachmentTitle.Size = UDim2.new(1, 0, 0, 25)
    attachmentTitle.Font = Enum.Font.GothamBold
    attachmentTitle.Text = "ATTACHMENTS"
    attachmentTitle.TextColor3 = Color3.fromRGB(190, 205, 211)
    attachmentTitle.TextSize = 13
    attachmentTitle.Parent = attachments
    local attachmentIds = {"OpticRedDot","Optic4x","Suppressor","Compensator","VerticalGrip","ExtendedMagazine"}
    for index, id in attachmentIds do
        local label = id:gsub("(%l)(%u)", "%1 %2")
        makeButton(attachments, label, UDim2.fromOffset(0, 28 + (index - 1) * 43), UDim2.new(1, 0, 0, 36), function()
            request:FireServer("Attach", id)
        end)
    end
    makeButton(menu, "CLOSE", UDim2.new(1, -76, 0, 8), UDim2.fromOffset(62, 28), function()
        setMenuVisible(false)
    end)
end

local function createHud()
    local playerGui = player:WaitForChild("PlayerGui")
    gui = Instance.new("ScreenGui")
    gui.Name = "OMW_WeaponHUD"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    local panel = Instance.new("Frame")
    panel.Name = "Panel"
    panel.AnchorPoint = Vector2.new(1, 1)
    panel.Position = UDim2.new(1, -28, 1, -28)
    panel.Size = UDim2.fromOffset(250, 76)
    panel.BackgroundColor3 = Color3.fromRGB(13, 18, 22)
    panel.BackgroundTransparency = 0.18
    panel.BorderSizePixel = 0
    panel.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = panel
    local weapon = Instance.new("TextLabel")
    weapon.Name = "Weapon"
    weapon.BackgroundTransparency = 1
    weapon.Position = UDim2.fromOffset(12, 7)
    weapon.Size = UDim2.new(1, -24, 0, 25)
    weapon.Font = Enum.Font.GothamBold
    weapon.TextSize = 14
    weapon.TextXAlignment = Enum.TextXAlignment.Left
    weapon.TextColor3 = Color3.fromRGB(235, 240, 242)
    weapon.Parent = panel
    local ammo = Instance.new("TextLabel")
    ammo.Name = "Ammo"
    ammo.BackgroundTransparency = 1
    ammo.Position = UDim2.fromOffset(12, 34)
    ammo.Size = UDim2.new(1, -24, 0, 32)
    ammo.Font = Enum.Font.GothamMedium
    ammo.TextSize = 23
    ammo.TextXAlignment = Enum.TextXAlignment.Left
    ammo.TextColor3 = Color3.fromRGB(255, 255, 255)
    ammo.Parent = panel
    gui.Parent = playerGui
    local crosshair = Instance.new("TextLabel")
    crosshair.Name = "Crosshair"
    crosshair.BackgroundTransparency = 1
    crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
    crosshair.Position = UDim2.fromScale(0.5, 0.5)
    crosshair.Size = UDim2.fromOffset(24, 24)
    crosshair.Font = Enum.Font.Gotham
    crosshair.Text = "+"
    crosshair.TextSize = 20
    crosshair.TextColor3 = Color3.fromRGB(245, 245, 245)
    crosshair.Parent = gui
    buildGunsmith()
end

local function drawTracer(origin, direction, range)
    local character = player.Character
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = character and {character} or {}
    params.IgnoreWater = true
    local result = workspace:Raycast(origin, direction.Unit * range, params)
    local finish = result and result.Position or (origin + direction.Unit * range)
    local distance = (finish - origin).Magnitude
    if distance < 1 then return end
    local tracer = Instance.new("Part")
    tracer.Name = "OMW_LocalBulletTracer"
    tracer.Anchored = true
    tracer.CanCollide = false
    tracer.CanTouch = false
    tracer.CanQuery = false
    tracer.CastShadow = false
    tracer.Material = Enum.Material.Neon
    tracer.Color = Color3.fromRGB(255, 205, 105)
    tracer.Transparency = 0.12
    tracer.Size = Vector3.new(0.045, 0.045, distance)
    tracer.CFrame = CFrame.lookAt((origin + finish) * 0.5, finish)
    tracer.Parent = workspace
    Debris:AddItem(tracer, 0.055)
end

local function fireOnce()
    if not currentState or currentState.reloading or currentState.ammo <= 0 then return end
    local camera = workspace.CurrentCamera
    if camera then
        local config = WeaponConfig.Weapons[currentState.weaponId]
        currentState.ammo -= 1
        updateHud()
        WeaponViewmodel.Kick()
        WeaponViewmodel.Flash()
        drawTracer(camera.CFrame.Position, camera.CFrame.LookVector, config and config.Range or 700)
        request:FireServer("Fire", {origin=camera.CFrame.Position, direction=camera.CFrame.LookVector})
    end
end

local function fireLoop()
    if firing then return end
    firing = true
    while firing do
        fireOnce()
        local config = currentState and WeaponConfig.Weapons[currentState.weaponId]
        if not config or not config.Automatic then break end
        task.wait(config.FireRate)
    end
    firing = false
end

function WeaponController.SetFiring(enabled)
    if enabled then task.spawn(fireLoop) else firing = false end
end

function WeaponController.SetAiming(enabled)
    WeaponViewmodel.SetAiming(enabled)
end

function WeaponController.Reload()
    if request then
        WeaponViewmodel.Reload()
        request:FireServer("Reload")
    end
end

function WeaponController.OpenMenu()
    if menu then setMenuVisible(true) end
end

function WeaponController.CloseMenu()
    if menu then setMenuVisible(false) end
end

function WeaponController.Initialize()
    if initialized then return end
    initialized = true
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    request = remotes:WaitForChild(RemoteNames.WeaponRequest)
    stateRemote = remotes:WaitForChild(RemoteNames.WeaponState)
    createHud()
    player:GetAttributeChangedSignal("InVehicle"):Connect(function()
        if player:GetAttribute("InVehicle") == true then
            WeaponController.SetFiring(false)
            WeaponController.SetAiming(false)
        end
    end)
    player:GetAttributeChangedSignal("ShowCrosshair"):Connect(function()
        local crosshair = gui and gui:FindFirstChild("Crosshair")
        if crosshair then crosshair.Visible = player:GetAttribute("ShowCrosshair") ~= false end
    end)
    stateRemote.OnClientEvent:Connect(function(kind, state)
        if kind == "State" and typeof(state) == "table" then
            currentState = state
            WeaponViewmodel.SetWeapon(state.weaponId, state.attachments)
            updateHud()
        end
    end)
    request:FireServer("Sync")
    UserInputService.InputBegan:Connect(function(input, processed)
        if input.KeyCode == Enum.KeyCode.Escape and menu.Visible then
            setMenuVisible(false)
            return
        end
        if processed then return end
        if input.KeyCode == Enum.KeyCode.G then setMenuVisible(not menu.Visible) end
    end)
    ContextActionService:BindAction("OMW_GunsmithMenu", function(_, state)
        if player:GetAttribute("InVehicle") == true then return Enum.ContextActionResult.Pass end
        if state == Enum.UserInputState.Begin then setMenuVisible(not menu.Visible) end
        return Enum.ContextActionResult.Sink
    end, true, Enum.KeyCode.ButtonY)
    ContextActionService:SetTitle("OMW_GunsmithMenu", "LOADOUT")
    ContextActionService:BindActionAtPriority("OMW_GunsmithBack", function(_, state)
        if state == Enum.UserInputState.Begin and menu.Visible then
            setMenuVisible(false)
            return Enum.ContextActionResult.Sink
        end
        return Enum.ContextActionResult.Pass
    end, false, 3600, Enum.KeyCode.ButtonB)
end

return WeaponController
