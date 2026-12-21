local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local MapConfig = require(ReplicatedStorage.Shared.Config.MapConfig)
local CountryConfig = require(ReplicatedStorage.Shared.Config.CountryConfig)
local GameModeConfig = require(ReplicatedStorage.Shared.Config.GameModeConfig)
local PlayerController = require(script.Parent.PlayerController)
local CursorController = require(script.Parent.CursorController)
local WeaponController = require(script.Parent.WeaponController)
local PlayerSystemsController = require(script.Parent.PlayerSystemsController)

local Controller = {}
local player = Players.LocalPlayer
local initialized = false
local request
local gui
local mainPanel
local aboutPanel
local modePanel
local mapPanel
local countryPanel
local teamPanel
local backButton
local selectedMap = MapConfig.DefaultMap
local selectedMode = GameModeConfig.DefaultMode
local selectedCountry = CountryConfig.DefaultCountry
local deployPending = false
local deployAttempt = 0
local teamStatus
local factionLabel
local campaignLabel
local mapSelectionLabel
local deploymentSummary
local stateRemote
local playMenuButton

local function button(parent, text, position, size, callback, color)
    local baseColor = color or Color3.fromRGB(38, 58, 68)
    local item = Instance.new("TextButton")
    item.Name = text
    item.Position = position
    item.Size = size
    item.BackgroundColor3 = baseColor
    item.BorderSizePixel = 0
    item.Text = text
    item.TextColor3 = Color3.fromRGB(245, 248, 250)
    item.TextSize = 17
    item.Font = Enum.Font.GothamBold
    item.TextWrapped = true
    item.AutoButtonColor = false
    item.Selectable = true
    item.SelectionOrder = 1
    item.Parent = parent
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = item
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(143, 164, 151)
    stroke.Thickness = 1
    stroke.Transparency = 0.58
    stroke.Parent = item
    local gradient = Instance.new("UIGradient")
    gradient.Rotation = 90
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, baseColor:Lerp(Color3.fromRGB(255, 255, 255), 0.13)),
        ColorSequenceKeypoint.new(1, baseColor:Lerp(Color3.fromRGB(0, 0, 0), 0.18)),
    })
    gradient.Parent = item
    local function highlight(enabled)
        TweenService:Create(item, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = enabled and baseColor:Lerp(Color3.fromRGB(220, 230, 215), 0.2) or baseColor,
        }):Play()
        TweenService:Create(stroke, TweenInfo.new(0.12), {Transparency = enabled and 0.12 or 0.58, Thickness = enabled and 1.6 or 1}):Play()
    end
    item.MouseEnter:Connect(function() highlight(true) end)
    item.MouseLeave:Connect(function() highlight(false) end)
    item.SelectionGained:Connect(function() highlight(true) end)
    item.SelectionLost:Connect(function() highlight(false) end)
    item.Activated:Connect(callback)
    return item
end

local function panel(name, size)
    local frame = Instance.new("Frame")
    frame.Name = name
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.Position = UDim2.fromScale(0.5, 0.5)
    frame.Size = size
    frame.BackgroundColor3 = Color3.fromRGB(11, 19, 26)
    frame.BorderSizePixel = 0
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(104, 133, 117)
    stroke.Transparency = 0.45
    stroke.Thickness = 1
    stroke.Parent = frame
    local gradient = Instance.new("UIGradient")
    gradient.Rotation = 90
    gradient.Color = ColorSequence.new(Color3.fromRGB(23, 35, 39), Color3.fromRGB(8, 14, 19))
    gradient.Parent = frame
    return frame
end

local function label(parent, text, position, size)
    local item = Instance.new("TextLabel")
    item.BackgroundTransparency = 1
    item.Position = position
    item.Size = size
    item.Font = Enum.Font.GothamBlack
    item.Text = text
    item.TextColor3 = Color3.fromRGB(240, 245, 247)
    item.TextSize = 24
    item.Parent = parent
    return item
end

local function selectGuiObject(target)
    task.defer(function()
        local playerGui = player:FindFirstChildOfClass("PlayerGui")
        if not target or not target:IsA("GuiObject") or not playerGui then return end
        if not target:IsDescendantOf(playerGui) or not target.Visible or not target.Selectable then return end
        GuiService.SelectedObject = target
    end)
end

local function focusFirstButton(container)
    task.defer(function()
        local playerGui = player:FindFirstChildOfClass("PlayerGui")
        if not container or not playerGui or not container:IsDescendantOf(playerGui) or not container.Visible then return end
        for _, descendant in container:GetDescendants() do
            if descendant:IsA("GuiButton") and descendant.Visible and descendant.Selectable
                and descendant:IsDescendantOf(playerGui) then
                GuiService.SelectedObject = descendant
                return
            end
        end
    end)
end

local function createBattlefieldBackdrop(parent)
    local viewport = Instance.new("ViewportFrame")
    viewport.Name = "BattlefieldCinematicBackdrop"
    viewport.Size = UDim2.fromScale(1, 1)
    viewport.Position = UDim2.fromScale(0, 0)
    viewport.BackgroundColor3 = Color3.fromRGB(20, 30, 34)
    viewport.BorderSizePixel = 0
    viewport.Ambient = Color3.fromRGB(150, 158, 151)
    viewport.LightColor = Color3.fromRGB(255, 229, 194)
    viewport.LightDirection = Vector3.new(-0.35, -1, -0.4)
    viewport.ZIndex = 0
    viewport.Parent = parent

    local world = Instance.new("WorldModel")
    world.Parent = viewport
    local camera = Instance.new("Camera")
    camera.FieldOfView = 54
    camera.CFrame = CFrame.lookAt(Vector3.new(0, 17, 72), Vector3.new(0, 9, -12))
    camera.Parent = viewport
    viewport.CurrentCamera = camera

    local function makePart(name, size, cf, color, material, parentModel, shape)
        local object = Instance.new("Part")
        object.Name = name
        object.Size = size
        object.CFrame = cf
        object.Anchored = true
        object.CanCollide = false
        object.CanTouch = false
        object.CanQuery = false
        object.CastShadow = true
        object.Color = color
        object.Material = material or Enum.Material.Concrete
        if shape then object.Shape = shape end
        object.Parent = parentModel or world
        return object
    end

    makePart("DustyBattlefield", Vector3.new(280, 2, 260), CFrame.new(0, -1.5, -22), Color3.fromRGB(91, 91, 76), Enum.Material.Ground)
    makePart("FarHillLeft", Vector3.new(110, 36, 70), CFrame.new(-100, 8, -105), Color3.fromRGB(66, 78, 67), Enum.Material.Grass, world, Enum.PartType.Ball)
    makePart("FarHillRight", Vector3.new(130, 42, 75), CFrame.new(112, 10, -112), Color3.fromRGB(70, 79, 67), Enum.Material.Grass, world, Enum.PartType.Ball)

    for index = 1, 7 do
        local x = (index - 4) * 23
        local height = 18 + (index % 3) * 8
        makePart("DistantUrbanBlock_" .. index, Vector3.new(17, height, 13),
            CFrame.new(x, height / 2 - 0.5, -88 - (index % 2) * 8),
            Color3.fromRGB(65 + index * 2, 70 + index, 68 + index), Enum.Material.Concrete)
        makePart("DistantWindowBand_" .. index, Vector3.new(17.2, 1.1, 0.2),
            CFrame.new(x, height * 0.62, -80 - (index % 2) * 8),
            Color3.fromRGB(91, 112, 112), Enum.Material.Glass)
    end

    makePart("CommandBuilding", Vector3.new(48, 25, 22), CFrame.new(5, 11, -45), Color3.fromRGB(83, 88, 79), Enum.Material.Concrete)
    makePart("BuildingRoof", Vector3.new(51, 2, 25), CFrame.new(5, 24.5, -45), Color3.fromRGB(43, 51, 47), Enum.Material.Metal)
    for index = 1, 4 do
        makePart("FacadeWindow_" .. index, Vector3.new(5, 5, 0.25), CFrame.new(-12 + index * 11, 13, -33.8),
            Color3.fromRGB(38, 54, 59), Enum.Material.Glass)
    end
    makePart("BuildingSign", Vector3.new(19, 2.2, 0.3), CFrame.new(5, 20, -33.6), Color3.fromRGB(48, 75, 59), Enum.Material.Metal)

    for index = 1, 5 do
        makePart("SandbagLine_" .. index, Vector3.new(7, 2.3, 3.2),
            CFrame.new(-34 + index * 7, 0.5, 17), Color3.fromRGB(119, 111, 82), Enum.Material.Fabric)
    end
    makePart("ConcreteBarrierLeft", Vector3.new(13, 3, 2), CFrame.new(-35, 1, -5), Color3.fromRGB(103, 105, 98), Enum.Material.Concrete)
    makePart("ConcreteBarrierRight", Vector3.new(13, 3, 2), CFrame.new(35, 1, 5), Color3.fromRGB(103, 105, 98), Enum.Material.Concrete)

    local vehicle = Instance.new("Model")
    vehicle.Name = "BackgroundMilitaryTransport"
    vehicle.Parent = world
    makePart("VehicleChassis", Vector3.new(13, 2.3, 6), CFrame.new(-22, 3.1, 10), Color3.fromRGB(48, 64, 49), Enum.Material.Metal, vehicle)
    makePart("VehicleCab", Vector3.new(5.8, 3.5, 5.5), CFrame.new(-22, 5.5, 8.4), Color3.fromRGB(54, 70, 54), Enum.Material.Metal, vehicle)
    makePart("VehicleWindshield", Vector3.new(4.8, 2, 0.18), CFrame.new(-22, 6, 5.58), Color3.fromRGB(41, 60, 65), Enum.Material.Glass, vehicle)
    for _, x in {-26.5, -17.5} do
        for _, z in {7, 13} do
            makePart("VehicleWheel", Vector3.new(1.1, 2.6, 2.6), CFrame.new(x, 2.2, z) * CFrame.Angles(0, 0, math.rad(90)),
                Color3.fromRGB(25, 28, 27), Enum.Material.Rubber, vehicle, Enum.PartType.Cylinder)
        end
    end
    makePart("VehicleRoofLight", Vector3.new(1.2, 0.4, 0.4), CFrame.new(-22, 7.5, 8), Color3.fromRGB(173, 153, 91), Enum.Material.Metal, vehicle)

    local function makeSoldier(name, position, uniformColor, facing)
        local soldier = Instance.new("Model")
        soldier.Name = name
        soldier.Parent = world
        local base = CFrame.new(position) * CFrame.Angles(0, facing or 0, 0)
        makePart("Torso", Vector3.new(2.1, 2.8, 1.15), base * CFrame.new(0, 3.8, 0), uniformColor, Enum.Material.Fabric, soldier)
        makePart("PlateCarrier", Vector3.new(2.2, 1.65, 1.25), base * CFrame.new(0, 4.05, -0.08), Color3.fromRGB(42, 52, 43), Enum.Material.Metal, soldier)
        makePart("Head", Vector3.new(1.25, 1.35, 1.15), base * CFrame.new(0, 5.9, 0), Color3.fromRGB(155, 125, 99), Enum.Material.SmoothPlastic, soldier)
        makePart("CombatHelmet", Vector3.new(1.5, 0.65, 1.35), base * CFrame.new(0, 6.55, 0), Color3.fromRGB(47, 61, 47), Enum.Material.Metal, soldier)
        makePart("LeftArm", Vector3.new(0.75, 2.5, 0.8), base * CFrame.new(-1.35, 3.85, -0.05) * CFrame.Angles(0, 0, math.rad(-12)), uniformColor, Enum.Material.Fabric, soldier)
        makePart("RightArm", Vector3.new(0.75, 2.5, 0.8), base * CFrame.new(1.35, 3.85, -0.05) * CFrame.Angles(0, 0, math.rad(12)), uniformColor, Enum.Material.Fabric, soldier)
        makePart("LeftLeg", Vector3.new(0.85, 2.6, 0.9), base * CFrame.new(-0.55, 1.3, 0), Color3.fromRGB(57, 66, 51), Enum.Material.Fabric, soldier)
        makePart("RightLeg", Vector3.new(0.85, 2.6, 0.9), base * CFrame.new(0.55, 1.3, 0), Color3.fromRGB(57, 66, 51), Enum.Material.Fabric, soldier)
        makePart("ServiceRifle", Vector3.new(0.35, 0.45, 4.1), base * CFrame.new(0.35, 3.6, -1.2) * CFrame.Angles(math.rad(8), 0, math.rad(8)),
            Color3.fromRGB(27, 31, 29), Enum.Material.Metal, soldier)
    end
    makeSoldier("FriendlyRifleman", Vector3.new(9, 0, 9), Color3.fromRGB(74, 87, 64), math.rad(-8))
    makeSoldier("Squadmate", Vector3.new(17, 0, 21), Color3.fromRGB(82, 91, 68), math.rad(-18))
    makeSoldier("Overwatch", Vector3.new(-4, 0, 25), Color3.fromRGB(68, 77, 65), math.rad(12))

    task.spawn(function()
        while viewport.Parent do
            local first = TweenService:Create(camera, TweenInfo.new(12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                {CFrame = CFrame.lookAt(Vector3.new(5, 18, 70), Vector3.new(0, 9, -14))})
            first:Play()
            first.Completed:Wait()
            if not viewport.Parent then break end
            local second = TweenService:Create(camera, TweenInfo.new(12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                {CFrame = CFrame.lookAt(Vector3.new(-5, 16, 68), Vector3.new(0, 9, -12))})
            second:Play()
            second.Completed:Wait()
        end
    end)
    return viewport
end

local function createLoadingScreen(parent)
    local overlay = Instance.new("Frame")
    overlay.Name = "FirstJoinLoadingScreen"
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.BackgroundColor3 = Color3.fromRGB(5, 10, 13)
    overlay.BackgroundTransparency = 0.12
    overlay.BorderSizePixel = 0
    overlay.ZIndex = 30
    overlay.Parent = parent

    local shade = Instance.new("Frame")
    shade.Size = UDim2.fromScale(1, 1)
    shade.BackgroundColor3 = Color3.fromRGB(3, 7, 9)
    shade.BackgroundTransparency = 0.35
    shade.BorderSizePixel = 0
    shade.ZIndex = 31
    shade.Parent = overlay

    local heading = Instance.new("TextLabel")
    heading.BackgroundTransparency = 1
    heading.Position = UDim2.new(0.08, 0, 0.29, 0)
    heading.Size = UDim2.new(0.84, 0, 0, 58)
    heading.Font = Enum.Font.GothamBlack
    heading.Text = "OPERATION: MODERN WARFARE"
    heading.TextColor3 = Color3.fromRGB(244, 247, 240)
    heading.TextScaled = true
    heading.ZIndex = 32
    heading.Parent = overlay

    local subtitle = Instance.new("TextLabel")
    subtitle.BackgroundTransparency = 1
    subtitle.Position = UDim2.new(0.1, 0, 0.39, 0)
    subtitle.Size = UDim2.new(0.8, 0, 0, 28)
    subtitle.Font = Enum.Font.GothamBold
    subtitle.Text = "PREPARING THE BATTLEFIELD"
    subtitle.TextColor3 = Color3.fromRGB(171, 194, 171)
    subtitle.TextSize = 14
    subtitle.ZIndex = 32
    subtitle.Parent = overlay

    local status = Instance.new("TextLabel")
    status.BackgroundTransparency = 1
    status.Position = UDim2.new(0.2, 0, 0.68, 0)
    status.Size = UDim2.new(0.6, 0, 0, 24)
    status.Font = Enum.Font.GothamMedium
    status.Text = "INITIALIZING TACTICAL DISPLAY..."
    status.TextColor3 = Color3.fromRGB(218, 225, 216)
    status.TextSize = 12
    status.ZIndex = 32
    status.Parent = overlay

    local barBack = Instance.new("Frame")
    barBack.ClipsDescendants = true
    barBack.Position = UDim2.new(0.2, 0, 0.73, 0)
    barBack.Size = UDim2.new(0.6, 0, 0, 7)
    barBack.BackgroundColor3 = Color3.fromRGB(42, 53, 48)
    barBack.BorderSizePixel = 0
    barBack.ZIndex = 32
    barBack.Parent = overlay
    local barFill = Instance.new("Frame")
    barFill.Size = UDim2.fromScale(1, 1)
    barFill.BackgroundColor3 = Color3.fromRGB(75, 101, 78)
    barFill.BackgroundTransparency = 0.42
    barFill.BorderSizePixel = 0
    barFill.ZIndex = 33
    barFill.Parent = barBack

    local barSweep = Instance.new("Frame")
    barSweep.Name = "LoadingSweep"
    barSweep.Size = UDim2.new(0.18, 0, 1, 0)
    barSweep.Position = UDim2.new(-0.2, 0, 0, 0)
    barSweep.BackgroundColor3 = Color3.fromRGB(173, 220, 164)
    barSweep.BorderSizePixel = 0
    barSweep.ZIndex = 34
    barSweep.Parent = barBack
    local sweepTween = TweenService:Create(barSweep,
        TweenInfo.new(1.05, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false),
        {Position = UDim2.new(1, 0, 0, 0)})
    sweepTween:Play()

    local skip = Instance.new("TextButton")
    skip.Name = "SkipLoading"
    skip.AnchorPoint = Vector2.new(0.5, 0)
    skip.Position = UDim2.new(0.5, 0, 0.81, 0)
    skip.Size = UDim2.fromOffset(190, 42)
    skip.BackgroundColor3 = Color3.fromRGB(42, 63, 51)
    skip.BorderSizePixel = 0
    skip.Text = "SKIP INTRO"
    skip.TextColor3 = Color3.fromRGB(245, 248, 242)
    skip.TextSize = 14
    skip.Font = Enum.Font.GothamBold
    skip.Selectable = true
    skip.AutoButtonColor = true
    skip.ZIndex = 34
    skip.Parent = overlay
    Instance.new("UICorner", skip).CornerRadius = UDim.new(0, 7)
    local skipStroke = Instance.new("UIStroke")
    skipStroke.Color = Color3.fromRGB(155, 188, 151)
    skipStroke.Transparency = 0.35
    skipStroke.Parent = skip

    local finished = false
    local function close()
        if finished then return end
        finished = true
        sweepTween:Cancel()
        TweenService:Create(overlay, TweenInfo.new(0.35), {BackgroundTransparency = 1}):Play()
        for _, item in overlay:GetDescendants() do
            if item:IsA("TextLabel") or item:IsA("TextButton") then
                TweenService:Create(item, TweenInfo.new(0.25), {TextTransparency = 1, BackgroundTransparency = 1}):Play()
            elseif item:IsA("Frame") then
                TweenService:Create(item, TweenInfo.new(0.25), {BackgroundTransparency = 1}):Play()
            end
        end
        task.delay(0.4, function()
            if overlay.Parent then overlay:Destroy() end
        end)
    end
    skip.Activated:Connect(close)
    selectGuiObject(skip)
    task.spawn(function()
        local stages = {
            {"LOADING DEPLOYMENT INTERFACE...", 0.24},
            {"CALIBRATING TACTICAL DISPLAY...", 0.48},
            {"ESTABLISHING FIELD COMMUNICATIONS...", 0.73},
            {"BATTLEFIELD READY — STAND BY...", 1},
        }
        for _, stage in stages do
            if finished then return end
            status.Text = stage[1]
            task.wait(0.38)
        end
        task.wait(0.18)
        close()
    end)
end

local function showMain()
    mainPanel.Visible = true
    aboutPanel.Visible = false
    modePanel.Visible = false
    mapPanel.Visible = false
    countryPanel.Visible = false
    teamPanel.Visible = false
    backButton.Visible = false
    CursorController.SetMenuOpen("MainMenu", true)
    PlayerController.SetMenuLocked(true)
    if playMenuButton then selectGuiObject(playMenuButton) end
    focusFirstButton(mainPanel)
end

local function showModes()
    mainPanel.Visible = false
    aboutPanel.Visible = false
    modePanel.Visible = true
    mapPanel.Visible = false
    countryPanel.Visible = false
    teamPanel.Visible = false
    backButton.Visible = true
    focusFirstButton(modePanel)
end

local function showMaps()
    mainPanel.Visible = false
    modePanel.Visible = false
    mapPanel.Visible = true
    countryPanel.Visible = false
    teamPanel.Visible = false
    backButton.Visible = true
    focusFirstButton(mapPanel)
end

local function finishDeployment()
    if not deployPending then return end
    deployPending = false
    -- The full-screen cinematic is a ViewportFrame inside this ScreenGui.
    -- Hide/destroy it before handing the camera to the live character, or it
    -- will continue covering the real 3D battlefield after deployment.
    local cinematicBackdrop = gui and gui:FindFirstChild("BattlefieldCinematicBackdrop")
    if cinematicBackdrop then cinematicBackdrop:Destroy() end
    mainPanel.Visible = false
    aboutPanel.Visible = false
    modePanel.Visible = false
    mapPanel.Visible = false
    countryPanel.Visible = false
    teamPanel.Visible = false
    backButton.Visible = false
    CursorController.SetMenuOpen("MainMenu", false)
    CursorController.CloseAll()
    PlayerController.SetMenuLocked(false)
end

local function deploy(team)
    if deployPending then return end
    deployPending = true
    deployAttempt += 1
    local thisAttempt = deployAttempt
    local faction = CountryConfig.Countries[selectedCountry]
    teamStatus.Text = "DEPLOYING " .. faction.Callsign .. " AS " .. string.upper(team) .. " FORCES... PLEASE WAIT"
    request:FireServer("StartMatch", {MapId = selectedMap, Team = team, Mode = selectedMode, Country = selectedCountry})
    task.delay(15, function()
        if deployPending and deployAttempt == thisAttempt and player:GetAttribute("InMatch") ~= true then
            deployPending = false
            teamStatus.Text = "DEPLOYMENT FAILED. CHECK SERVER OUTPUT AND TRY AGAIN."
        end
    end)
end

function Controller.Initialize()
    if initialized then return end
    initialized = true
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    request = remotes:WaitForChild(RemoteNames.PlayerSystemsRequest)

    gui = Instance.new("ScreenGui")
    gui.Name = "OMW_MainMenu"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 100

    createBattlefieldBackdrop(gui)
    mainPanel = panel("MainMenu", UDim2.fromScale(1, 1))
    mainPanel.BackgroundColor3 = Color3.fromRGB(7, 13, 18)
    mainPanel.BackgroundTransparency = 1
    local mainStroke = mainPanel:FindFirstChildOfClass("UIStroke")
    if mainStroke then mainStroke.Transparency = 1 end
    local mainGradient = mainPanel:FindFirstChildOfClass("UIGradient")
    if mainGradient then mainGradient.Transparency = NumberSequence.new(1) end
    local topLine = Instance.new("Frame")
    topLine.Name = "TacticalHeaderLine"
    topLine.Position = UDim2.new(0.06, 0, 0.1, 0)
    topLine.Size = UDim2.new(0.88, 0, 0, 2)
    topLine.BackgroundColor3 = Color3.fromRGB(132, 159, 128)
    topLine.BorderSizePixel = 0
    topLine.Parent = mainPanel
    local eyebrow = label(mainPanel, "SINGLE PLAYER  /  TACTICAL OPERATIONS  /  100 COMBATANTS", UDim2.new(0.08, 0, 0.145, 0), UDim2.new(0.84, 0, 0, 24))
    eyebrow.TextSize = 12
    eyebrow.TextColor3 = Color3.fromRGB(145, 171, 148)
    eyebrow.TextXAlignment = Enum.TextXAlignment.Center
    local titleLabel = label(mainPanel, "OPERATION: MODERN WARFARE", UDim2.new(0.06, 0, 0.21, 0), UDim2.new(0.88, 0, 0, 64))
    titleLabel.TextSize = 31
    titleLabel.TextXAlignment = Enum.TextXAlignment.Center
    local subtitle = label(mainPanel, "DEPLOY  •  COMMAND  •  SURVIVE", UDim2.new(0.08, 0, 0.32, 0), UDim2.new(0.84, 0, 0, 24))
    subtitle.TextSize = 13
    subtitle.TextColor3 = Color3.fromRGB(172, 184, 174)
    subtitle.TextXAlignment = Enum.TextXAlignment.Center
    playMenuButton = button(mainPanel, "PLAY     /     DEPLOY TO BATTLE", UDim2.new(0.5, 0, 0.46, 0), UDim2.new(0.72, 0, 0, 58), showModes)
    playMenuButton.AnchorPoint = Vector2.new(0.5, 0)
    local playConstraint = Instance.new("UISizeConstraint")
    playConstraint.MaxSize = Vector2.new(460, 64)
    playConstraint.MinSize = Vector2.new(260, 54)
    playConstraint.Parent = playMenuButton
    button(mainPanel, "LOADOUT     /     WEAPONS & SOLDIER", UDim2.new(0.5, 0, 0.46, 72), UDim2.new(0.72, 0, 0, 58), function()
        mainPanel.Visible = false
        backButton.Visible = true
        CursorController.SetMenuOpen("MainMenu", true)
        WeaponController.OpenMenu()
        PlayerSystemsController.OpenMenu()
    end).AnchorPoint = Vector2.new(0.5, 0)
    local loadoutButton = mainPanel:FindFirstChild("LOADOUT     /     WEAPONS & SOLDIER")
    if loadoutButton then
        local constraint = Instance.new("UISizeConstraint")
        constraint.MaxSize = Vector2.new(460, 64)
        constraint.MinSize = Vector2.new(260, 54)
        constraint.Parent = loadoutButton
    end
    button(mainPanel, "ABOUT     /     OPERATION BRIEF", UDim2.new(0.5, 0, 0.46, 144), UDim2.new(0.72, 0, 0, 58), function()
        mainPanel.Visible = false
        aboutPanel.Visible = true
        backButton.Visible = true
        selectGuiObject(backButton)
        CursorController.SetMenuOpen("MainMenu", true)
        PlayerController.SetMenuLocked(true)
    end).AnchorPoint = Vector2.new(0.5, 0)
    local aboutMenuButton = mainPanel:FindFirstChild("ABOUT     /     OPERATION BRIEF")
    if aboutMenuButton then
        local constraint = Instance.new("UISizeConstraint")
        constraint.MaxSize = Vector2.new(460, 64)
        constraint.MinSize = Vector2.new(260, 54)
        constraint.Parent = aboutMenuButton
    end
    local versionLabel = label(mainPanel, "ALPHA 0.7.0   •   DEVELOPMENT BUILD", UDim2.new(0.08, 0, 0.91, 0), UDim2.new(0.84, 0, 0, 22))
    versionLabel.TextSize = 11
    versionLabel.TextColor3 = Color3.fromRGB(120, 139, 128)
    versionLabel.TextXAlignment = Enum.TextXAlignment.Center

    aboutPanel = panel("About", UDim2.fromScale(0.82, 0.72))
    local aboutConstraint = Instance.new("UISizeConstraint")
    aboutConstraint.MinSize = Vector2.new(300, 280)
    aboutConstraint.MaxSize = Vector2.new(560, 420)
    aboutConstraint.Parent = aboutPanel
    label(aboutPanel, "ABOUT OPERATION: MODERN WARFARE", UDim2.fromOffset(22, 18), UDim2.new(1, -44, 0, 42))
    local aboutText = label(aboutPanel, "A single-player Roblox military sandbox: deploy as one of twenty national factions, command friendly AI, fight opposing forces, capture objectives, use vehicles, and progress through a persistent campaign.\n\nEight enabled match modes • Six selectable battlefields • Infantry classes and loadouts • Ground and air vehicles • Destruction and tactical support.\n\nThis is an actively developed alpha. Some systems still need in-Studio testing and polish.", UDim2.fromOffset(26, 82), UDim2.new(1, -52, 1, -108))
    aboutText.Font = Enum.Font.GothamMedium
    aboutText.TextSize = 15
    aboutText.TextWrapped = true
    aboutText.TextYAlignment = Enum.TextYAlignment.Top
    aboutText.TextXAlignment = Enum.TextXAlignment.Left
    aboutPanel.Visible = false

    modePanel = panel("ModeSelection", UDim2.fromScale(0.86, 0.82))
    local modeConstraint = Instance.new("UISizeConstraint")
    modeConstraint.MinSize = Vector2.new(300, 300)
    modeConstraint.MaxSize = Vector2.new(570, 430)
    modeConstraint.Parent = modePanel
    label(modePanel, "CHOOSE GAME MODE", UDim2.fromOffset(22, 16), UDim2.new(1, -44, 0, 42))
    local modeList = Instance.new("ScrollingFrame")
    modeList.Name = "ModeList"
    modeList.BackgroundTransparency = 1
    modeList.BorderSizePixel = 0
    modeList.Position = UDim2.fromOffset(22, 74)
    modeList.Size = UDim2.new(1, -44, 1, -96)
    modeList.CanvasSize = UDim2.new()
    modeList.ScrollBarThickness = 6
    modeList.ScrollingDirection = Enum.ScrollingDirection.Y
    modeList.Parent = modePanel
    local modeGrid = Instance.new("UIGridLayout")
    modeGrid.CellSize = UDim2.new(0.5, -8, 0, 88)
    modeGrid.CellPadding = UDim2.fromOffset(12, 12)
    modeGrid.Parent = modeList
    modeGrid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        modeList.CanvasSize = UDim2.fromOffset(0, modeGrid.AbsoluteContentSize.Y + 8)
    end)
    local modeIds = {}
    for id in GameModeConfig.Modes do table.insert(modeIds, id) end
    table.sort(modeIds)
    for _, id in modeIds do
        local definition = GameModeConfig.Modes[id]
        local modeButton = button(modeList, definition.DisplayName .. "\n" .. definition.Description .. (definition.Enabled and "" or "\nCOMING SOON"), UDim2.new(), UDim2.new(1, 0, 1, 0), function()
            if not definition.Enabled then return end
            selectedMode = id
            showMaps()
        end)
        modeButton.TextSize = 14
        modeButton.BackgroundColor3 = definition.Enabled and Color3.fromRGB(38, 58, 68) or Color3.fromRGB(45, 48, 51)
        modeButton.AutoButtonColor = definition.Enabled
    end
    modeList.CanvasSize = UDim2.fromOffset(0, modeGrid.AbsoluteContentSize.Y + 8)
    modePanel.Visible = false

    mapPanel = panel("MapSelection", UDim2.fromScale(0.86, 0.82))
    local mapConstraint = Instance.new("UISizeConstraint")
    mapConstraint.MinSize = Vector2.new(300, 300)
    mapConstraint.MaxSize = Vector2.new(570, 430)
    mapConstraint.Parent = mapPanel
    label(mapPanel, "MAP BALLOT  /  SELECT DEPLOYMENT MAP", UDim2.fromOffset(22, 12), UDim2.new(1, -44, 0, 42))
    mapSelectionLabel = label(mapPanel, "CURRENT SELECTION: " .. MapConfig.Maps[selectedMap].DisplayName, UDim2.fromOffset(22, 48), UDim2.new(1, -44, 0, 22))
    mapSelectionLabel.TextSize = 13
    mapSelectionLabel.TextXAlignment = Enum.TextXAlignment.Left
    local mapList = Instance.new("ScrollingFrame")
    mapList.Name = "MapList"
    mapList.BackgroundTransparency = 1
    mapList.BorderSizePixel = 0
    mapList.CanvasSize = UDim2.new()
    mapList.ScrollBarThickness = 6
    mapList.ScrollingDirection = Enum.ScrollingDirection.Y
    mapList.Position = UDim2.fromOffset(22, 76)
    mapList.Size = UDim2.new(1, -44, 1, -98)
    mapList.Parent = mapPanel
    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.new(0.5, -8, 0, 104)
    grid.CellPadding = UDim2.fromOffset(12, 12)
    grid.Parent = mapList
    grid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        mapList.CanvasSize = UDim2.fromOffset(0, grid.AbsoluteContentSize.Y + 8)
    end)
    local ids = {}
    for id in MapConfig.Maps do table.insert(ids, id) end
    table.sort(ids)
    for _, id in ids do
        local definition = MapConfig.Maps[id]
        local mapButton = button(mapList, definition.DisplayName .. "\n" .. string.upper(definition.Theme) .. "\n" .. (definition.Description or ""), UDim2.new(), UDim2.new(1, 0, 1, 0), function()
            selectedMap = id
            mapSelectionLabel.Text = "CURRENT SELECTION: " .. definition.DisplayName
            mapPanel.Visible = false
            countryPanel.Visible = true
            focusFirstButton(countryPanel)
        end)
        mapButton.TextSize = 13
        mapButton.BackgroundColor3 = id == selectedMap and Color3.fromRGB(35, 91, 143) or Color3.fromRGB(38, 58, 68)
    end

    countryPanel = panel("CountrySelection", UDim2.fromScale(0.86, 0.82))
    local countryConstraint = Instance.new("UISizeConstraint")
    countryConstraint.MinSize = Vector2.new(300, 300)
    countryConstraint.MaxSize = Vector2.new(570, 430)
    countryConstraint.Parent = countryPanel
    label(countryPanel, "CHOOSE YOUR FACTION", UDim2.fromOffset(22, 16), UDim2.new(1, -44, 0, 42))
    local countryList = Instance.new("ScrollingFrame")
    countryList.Name = "CountryList"
    countryList.BackgroundTransparency = 1
    countryList.BorderSizePixel = 0
    countryList.CanvasSize = UDim2.new()
    countryList.ScrollBarThickness = 6
    countryList.ScrollingDirection = Enum.ScrollingDirection.Y
    countryList.Position = UDim2.fromOffset(22, 74)
    countryList.Size = UDim2.new(1, -44, 1, -96)
    countryList.Parent = countryPanel
    local countryGrid = Instance.new("UIGridLayout")
    countryGrid.CellSize = UDim2.new(0.333, -8, 0, 72)
    countryGrid.CellPadding = UDim2.fromOffset(10, 10)
    countryGrid.Parent = countryList
    countryGrid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        countryList.CanvasSize = UDim2.fromOffset(0, countryGrid.AbsoluteContentSize.Y + 8)
    end)
    local countryIds = {}
    for id in CountryConfig.Countries do table.insert(countryIds, id) end
    table.sort(countryIds)
    for _, id in countryIds do
        local definition = CountryConfig.Countries[id]
        local countryButton = button(countryList, definition.DisplayName .. "\n" .. definition.Callsign, UDim2.new(), UDim2.new(1, 0, 1, 0), function()
            selectedCountry = id
            factionLabel.Text = "FACTION: " .. definition.DisplayName
            local opponentId = CountryConfig.CampaignOrder[1]
            for orderIndex, countryId in CountryConfig.CampaignOrder do
                if countryId == id then opponentId = CountryConfig.CampaignOrder[orderIndex % #CountryConfig.CampaignOrder + 1] break end
            end
            local opponent = CountryConfig.Countries[opponentId]
            deploymentSummary.Text = "OPERATION: " .. MapConfig.Maps[selectedMap].DisplayName .. "  /  " .. GameModeConfig.Modes[selectedMode].DisplayName .. "\nYOUR FACTION: " .. definition.FactionName .. "  vs  " .. opponent.FactionName
            countryPanel.Visible = false
            teamPanel.Visible = true
            focusFirstButton(teamPanel)
        end)
        countryButton.TextSize = 14
        countryButton.BackgroundColor3 = definition.Color
    end
    mapList.CanvasSize = UDim2.fromOffset(0, grid.AbsoluteContentSize.Y + 8)
    countryList.CanvasSize = UDim2.fromOffset(0, countryGrid.AbsoluteContentSize.Y + 8)
    countryPanel.Visible = false

    teamPanel = panel("TeamSelection", UDim2.fromScale(0.82, 0.72))
    local teamConstraint = Instance.new("UISizeConstraint")
    teamConstraint.MinSize = Vector2.new(300, 260)
    teamConstraint.MaxSize = Vector2.new(480, 390)
    teamConstraint.Parent = teamPanel
    label(teamPanel, "CHOOSE YOUR TEAM", UDim2.fromOffset(22, 16), UDim2.new(1, -44, 0, 48))
    factionLabel = label(teamPanel, "FACTION: " .. CountryConfig.Countries[selectedCountry].DisplayName, UDim2.fromOffset(22, 62), UDim2.new(1, -44, 0, 26))
    factionLabel.TextSize = 14
    deploymentSummary = label(teamPanel, "", UDim2.fromOffset(22, 100), UDim2.new(1, -44, 0, 54))
    deploymentSummary.TextSize = 12
    deploymentSummary.Font = Enum.Font.GothamMedium
    deploymentSummary.TextWrapped = true
    deploymentSummary.TextXAlignment = Enum.TextXAlignment.Left
    teamStatus = label(teamPanel, "SELECT A SIDE TO DEPLOY", UDim2.fromOffset(22, 158), UDim2.new(1, -44, 0, 30))
    teamStatus.TextSize = 13
    teamStatus.Font = Enum.Font.GothamMedium
    button(teamPanel, "FRIENDLY FORCES", UDim2.fromOffset(35, 198), UDim2.new(1, -70, 0, 56), function()
        deploy("Friendly")
    end, Color3.fromRGB(35, 91, 143))
    button(teamPanel, "ENEMY FORCES", UDim2.fromOffset(35, 266), UDim2.new(1, -70, 0, 56), function()
        deploy("Enemy")
    end, Color3.fromRGB(145, 55, 48))

    backButton = button(gui, "BACK", UDim2.fromOffset(22, 22), UDim2.fromOffset(150, 44), function()
        if aboutPanel.Visible then
            aboutPanel.Visible = false
            showMain()
        elseif teamPanel.Visible then
            teamPanel.Visible = false
            countryPanel.Visible = true
            focusFirstButton(countryPanel)
        elseif countryPanel.Visible then
            countryPanel.Visible = false
            mapPanel.Visible = true
            focusFirstButton(mapPanel)
        elseif mapPanel.Visible then
            mapPanel.Visible = false
            modePanel.Visible = true
            focusFirstButton(modePanel)
        elseif modePanel.Visible then
            showMain()
        else
            WeaponController.CloseMenu()
            PlayerSystemsController.CloseMenu()
            showMain()
        end
    end)
    modePanel.Visible = false
    mapPanel.Visible = false
    countryPanel.Visible = false
    teamPanel.Visible = false
    backButton.Visible = false
    gui.Parent = player:WaitForChild("PlayerGui")
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    stateRemote = remotes:WaitForChild(RemoteNames.PlayerSystemsState)
    stateRemote.OnClientEvent:Connect(function(kind, data)
        if kind == "Campaign" and typeof(data) == "table" and campaignLabel then
            campaignLabel.Text = string.format("CAMPAIGN OPERATION %d  •  WINS %d  •  COUNTRIES %d",
                data.NextOperation or 1, data.Wins or 0, #(data.ConqueredCountries or {}))
        end
    end)
    request:FireServer("CampaignSync")
    ContextActionService:BindActionAtPriority("OMW_MenuBack", function(_, inputState)
        if inputState == Enum.UserInputState.Begin and backButton.Visible then
            backButton:Activate()
            return Enum.ContextActionResult.Sink
        end
        return Enum.ContextActionResult.Pass
    end, false, 4000, Enum.KeyCode.ButtonB, Enum.KeyCode.Escape, Enum.KeyCode.Backspace)
    player:GetAttributeChangedSignal("InMatch"):Connect(function()
        if player:GetAttribute("InMatch") == true then
            finishDeployment()
        end
    end)
    showMain()
    createLoadingScreen(gui)
end

function Controller.ShowMenu()
    if not initialized then return end
    showMain()
end

return Controller
