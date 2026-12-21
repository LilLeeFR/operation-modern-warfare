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

local function focusFirstButton(container)
    task.defer(function()
        if not container or not container.Visible then return end
        for _, descendant in container:GetDescendants() do
            if descendant:IsA("GuiButton") and descendant.Visible and descendant.Selectable then
                GuiService.SelectedObject = descendant
                return
            end
        end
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
    if playMenuButton then GuiService.SelectedObject = playMenuButton end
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

    mainPanel = panel("MainMenu", UDim2.fromScale(1, 1))
    mainPanel.BackgroundColor3 = Color3.fromRGB(7, 13, 18)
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
        backButton.Visible = true
        CursorController.SetMenuOpen("MainMenu", true)
        WeaponController.OpenMenu()
        PlayerSystemsController.OpenMenu()
    end)
    button(mainPanel, "ABOUT", UDim2.new(0.1, 0, 0.52, 144), UDim2.new(0.8, 0, 0, 58), function()
        mainPanel.Visible = false
        aboutPanel.Visible = true
        backButton.Visible = true
    end).AnchorPoint = Vector2.new(0.5, 0)
    local aboutMenuButton = mainPanel:FindFirstChild("ABOUT     /     OPERATION BRIEF")
    if aboutMenuButton then
        local constraint = Instance.new("UISizeConstraint")
        constraint.MaxSize = Vector2.new(460, 64)
        constraint.MinSize = Vector2.new(260, 54)
        constraint.Parent = aboutMenuButton
    end
    local versionLabel = label(mainPanel, "ALPHA 0.6.0   •   DEVELOPMENT BUILD", UDim2.new(0.08, 0, 0.91, 0), UDim2.new(0.84, 0, 0, 22))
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
end

function Controller.ShowMenu()
    if not initialized then return end
    showMain()
end

return Controller
