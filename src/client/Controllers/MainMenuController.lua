local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local MapConfig = require(ReplicatedStorage.Shared.Config.MapConfig)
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
local mapPanel
local teamPanel
local backButton
local selectedMap = MapConfig.DefaultMap
local deployPending = false
local deployAttempt = 0
local teamStatus

local function button(parent, text, position, size, callback, color)
    local item = Instance.new("TextButton")
    item.Position = position
    item.Size = size
    item.BackgroundColor3 = color or Color3.fromRGB(38, 58, 68)
    item.BorderSizePixel = 0
    item.Text = text
    item.TextColor3 = Color3.fromRGB(245, 248, 250)
    item.TextSize = 18
    item.Font = Enum.Font.GothamBold
    item.TextWrapped = true
    item.Parent = parent
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = item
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
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)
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

local function showMain()
    mainPanel.Visible = true
    mapPanel.Visible = false
    teamPanel.Visible = false
    backButton.Visible = false
    CursorController.SetMenuOpen("MainMenu", true)
    PlayerController.SetMenuLocked(true)
end

local function showMaps()
    mainPanel.Visible = false
    mapPanel.Visible = true
    teamPanel.Visible = false
    backButton.Visible = true
end

local function finishDeployment()
    if not deployPending then return end
    deployPending = false
    mainPanel.Visible = false
    mapPanel.Visible = false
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
    teamStatus.Text = "GENERATING BATTLEFIELD... PLEASE WAIT"
    request:FireServer("StartMatch", {MapId = selectedMap, Team = team})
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
    label(mainPanel, "OPERATION: MODERN WARFARE", UDim2.new(0.08, 0, 0.22, 0), UDim2.new(0.84, 0, 0, 68))
    button(mainPanel, "PLAY", UDim2.new(0.5, -155, 0.52, 0), UDim2.fromOffset(310, 58), showMaps)
    button(mainPanel, "LOADOUT", UDim2.new(0.5, -155, 0.52, 72), UDim2.fromOffset(310, 58), function()
        mainPanel.Visible = false
        backButton.Visible = true
        CursorController.SetMenuOpen("MainMenu", true)
        WeaponController.OpenMenu()
        PlayerSystemsController.OpenMenu()
    end)

    mapPanel = panel("MapSelection", UDim2.fromOffset(570, 430))
    label(mapPanel, "CHOOSE YOUR MAP", UDim2.fromOffset(22, 16), UDim2.new(1, -44, 0, 42))
    local mapList = Instance.new("Frame")
    mapList.BackgroundTransparency = 1
    mapList.Position = UDim2.fromOffset(22, 74)
    mapList.Size = UDim2.new(1, -44, 1, -96)
    mapList.Parent = mapPanel
    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.new(0.5, -8, 0, 88)
    grid.CellPadding = UDim2.fromOffset(12, 12)
    grid.Parent = mapList
    local ids = {}
    for id in MapConfig.Maps do table.insert(ids, id) end
    table.sort(ids)
    for _, id in ids do
        local definition = MapConfig.Maps[id]
        local mapButton = button(mapList, definition.DisplayName .. "\n" .. string.upper(definition.Theme), UDim2.new(), UDim2.new(1, 0, 1, 0), function()
            selectedMap = id
            mapPanel.Visible = false
            teamPanel.Visible = true
        end)
        mapButton.TextSize = 16
    end

    teamPanel = panel("TeamSelection", UDim2.fromOffset(480, 340))
    label(teamPanel, "CHOOSE YOUR TEAM", UDim2.fromOffset(22, 20), UDim2.new(1, -44, 0, 48))
    teamStatus = label(teamPanel, "SELECT A SIDE TO DEPLOY", UDim2.fromOffset(22, 66), UDim2.new(1, -44, 0, 30))
    teamStatus.TextSize = 13
    teamStatus.Font = Enum.Font.GothamMedium
    button(teamPanel, "FRIENDLY FORCES", UDim2.fromOffset(35, 100), UDim2.new(1, -70, 0, 62), function()
        deploy("Friendly")
    end, Color3.fromRGB(35, 91, 143))
    button(teamPanel, "ENEMY FORCES", UDim2.fromOffset(35, 178), UDim2.new(1, -70, 0, 62), function()
        deploy("Enemy")
    end, Color3.fromRGB(145, 55, 48))

    backButton = button(gui, "BACK", UDim2.fromOffset(22, 22), UDim2.fromOffset(150, 44), function()
        if teamPanel.Visible then
            teamPanel.Visible = false
            mapPanel.Visible = true
        elseif mapPanel.Visible then
            showMain()
        else
            WeaponController.CloseMenu()
            PlayerSystemsController.CloseMenu()
            showMain()
        end
    end)
    mapPanel.Visible = false
    teamPanel.Visible = false
    backButton.Visible = false
    gui.Parent = player:WaitForChild("PlayerGui")
    player:GetAttributeChangedSignal("InMatch"):Connect(function()
        if player:GetAttribute("InMatch") == true then
            finishDeployment()
        end
    end)
    showMain()
end

return Controller
