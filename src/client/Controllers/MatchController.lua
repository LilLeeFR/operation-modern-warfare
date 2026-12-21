local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local MainMenuController = require(script.Parent.MainMenuController)

local Controller = {}
local initialized = false
local player = Players.LocalPlayer
local gui
local hud
local hudText
local resultPanel
local resultText
local returnButton
local radioText
local radioToken = 0
local mapPanel
local mapPlot
local mapPlayerMarker
local mapMarkers = {}
local mapVisible = false
local mapRenderConnection
local mapToggleButton
local requestRemote

local function formatTime(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function clearMapMarkers()
    for _, marker in mapMarkers do marker:Destroy() end
    table.clear(mapMarkers)
end

local function mapPoint(position)
    return UDim2.fromScale(math.clamp((position.X + 256) / 512, 0.04, 0.96), math.clamp((position.Z + 256) / 512, 0.04, 0.96))
end

local function addMapMarker(position, text, color, size)
    if typeof(position) ~= "Vector3" then return end
    local marker = Instance.new("TextLabel")
    marker.AnchorPoint = Vector2.new(0.5, 0.5)
    marker.Position = mapPoint(position)
    marker.Size = UDim2.fromOffset(size or 22, size or 22)
    marker.BackgroundColor3 = color
    marker.BorderSizePixel = 0
    marker.Text = text
    marker.TextColor3 = Color3.new(1, 1, 1)
    marker.TextSize = 12
    marker.Font = Enum.Font.GothamBlack
    marker.Parent = mapPlot
    Instance.new("UICorner", marker).CornerRadius = UDim.new(1, 0)
    table.insert(mapMarkers, marker)
end

local function renderTacticalMap(payload)
    clearMapMarkers()
    local playerTeam = payload.Team or "Friendly"
    local blue = Color3.fromRGB(35, 125, 220)
    local red = Color3.fromRGB(190, 55, 48)
    local ownColor = playerTeam == "Friendly" and blue or red
    local enemyColor = playerTeam == "Friendly" and red or blue
    if typeof(payload.BasePositions) == "table" then
        addMapMarker(payload.BasePositions.Friendly, "B", playerTeam == "Friendly" and ownColor or enemyColor, 25)
        addMapMarker(payload.BasePositions.Enemy, "B", playerTeam == "Enemy" and ownColor or enemyColor, 25)
    end
    for _, objective in payload.Objectives or {} do
        local color = objective.Owner == playerTeam and ownColor
            or (objective.Owner == "Neutral" and Color3.fromRGB(125, 130, 135) or enemyColor)
        addMapMarker(objective.Position, objective.Id, color, objective.Active and 26 or 20)
    end
end

local function setMapVisible(visible)
    mapVisible = visible
    if mapPanel then mapPanel.Visible = visible end
end

local function render(payload)
    local objectiveText = ""
    for _, objective in payload.Objectives or {} do
        local ownerLabel = objective.Owner == payload.Team and "OURS" or (objective.Owner == "Neutral" and "NEUTRAL" or "ENEMY")
        objectiveText ..= objective.Id .. ":" .. ownerLabel .. " " .. tostring(objective.Progress) .. "%   "
    end
    if payload.Mode == "CaptureTheFlag" and payload.Flags then
        local ownFlagTeam = payload.Team or "Friendly"
        local enemyFlagTeam = ownFlagTeam == "Friendly" and "Enemy" or "Friendly"
        objectiveText = "YOUR FLAG: " .. (payload.Flags[ownFlagTeam] and "CARRIED" or "HOME")
            .. "   ENEMY FLAG: " .. (payload.Flags[enemyFlagTeam] and "CARRIED" or "HOME")
    elseif payload.Mode == "SearchAndDestroy" then
        objectiveText = "ROUND " .. tostring(payload.Round or 1) .. "  •  " .. tostring(payload.BombRole or "OPERATIVE") .. "   "
            .. (payload.BombPlanted and ("BOMB ARMED: " .. tostring(payload.BombTimer) .. "s") or ("ROUND TIME: " .. tostring(payload.RoundTime) .. "s"))
    end
    local factionLine = tostring(payload.FriendlyFactionName or "FRIENDLY") .. "  " .. tostring(payload.FriendlyScore or 0)
        .. "  -  " .. tostring(payload.EnemyScore or 0) .. "  " .. tostring(payload.EnemyFactionName or "ENEMY")
    hudText.Text = string.format("%s  |  %s\n%s\n%s",
        string.upper(payload.ModeName or payload.Mode or "MATCH"),
        formatTime(payload.TimeRemaining),
        factionLine,
        objectiveText)
    if mapPanel and mapPanel.Visible then renderTacticalMap(payload) end
    hud.Visible = true
end

function Controller.Initialize()
    if initialized then return end
    initialized = true
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local stateRemote = remotes:WaitForChild(RemoteNames.MatchState)
    requestRemote = remotes:WaitForChild(RemoteNames.PlayerSystemsRequest)

    gui = Instance.new("ScreenGui")
    gui.Name = "OMW_MatchHUD"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 40

    hud = Instance.new("Frame")
    hud.Name = "MatchStatus"
    hud.AnchorPoint = Vector2.new(0.5, 0)
    hud.Position = UDim2.new(0.5, 0, 0, 16)
    hud.Size = UDim2.fromOffset(540, 94)
    hud.BackgroundColor3 = Color3.fromRGB(9, 16, 22)
    hud.BackgroundTransparency = 0.15
    hud.BorderSizePixel = 0
    hud.Visible = false
    hud.Parent = gui
    Instance.new("UICorner", hud).CornerRadius = UDim.new(0, 8)
    mapToggleButton = Instance.new("TextButton")
    mapToggleButton.Name = "TacticalMapToggle"
    mapToggleButton.AnchorPoint = Vector2.new(1, 0)
    mapToggleButton.Position = UDim2.new(1, -8, 0, 7)
    mapToggleButton.Size = UDim2.fromOffset(92, 25)
    mapToggleButton.BackgroundColor3 = Color3.fromRGB(35, 91, 143)
    mapToggleButton.BorderSizePixel = 0
    mapToggleButton.Text = "MAP  [M]"
    mapToggleButton.TextColor3 = Color3.new(1, 1, 1)
    mapToggleButton.TextSize = 12
    mapToggleButton.Font = Enum.Font.GothamBold
    mapToggleButton.Parent = hud
    mapToggleButton.Selectable = true
    mapToggleButton.AutoButtonColor = false
    Instance.new("UICorner", mapToggleButton).CornerRadius = UDim.new(0, 5)
    local mapStroke = Instance.new("UIStroke")
    mapStroke.Color = Color3.fromRGB(136, 166, 143)
    mapStroke.Transparency = 0.35
    mapStroke.Parent = mapToggleButton
    mapToggleButton.MouseEnter:Connect(function()
        TweenService:Create(mapToggleButton, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(52, 119, 91)}):Play()
    end)
    mapToggleButton.MouseLeave:Connect(function()
        TweenService:Create(mapToggleButton, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(35, 91, 143)}):Play()
    end)
    mapToggleButton.Activated:Connect(function() setMapVisible(not mapVisible) end)
    hudText = Instance.new("TextLabel")
    hudText.BackgroundTransparency = 1
    hudText.Size = UDim2.new(1, -122, 1, -10)
    hudText.Position = UDim2.fromOffset(10, 5)
    hudText.Font = Enum.Font.GothamBold
    hudText.TextColor3 = Color3.fromRGB(240, 245, 247)
    hudText.TextSize = 14
    hudText.TextWrapped = true
    hudText.Parent = hud

    mapPanel = Instance.new("Frame")
    mapPanel.Name = "TacticalMap"
    mapPanel.AnchorPoint = Vector2.new(1, 0)
    mapPanel.Position = UDim2.new(1, -20, 0, 122)
    mapPanel.Size = UDim2.fromOffset(310, 310)
    mapPanel.BackgroundColor3 = Color3.fromRGB(8, 16, 22)
    mapPanel.BackgroundTransparency = 0.08
    mapPanel.BorderSizePixel = 0
    mapPanel.Visible = false
    mapPanel.Parent = gui
    Instance.new("UICorner", mapPanel).CornerRadius = UDim.new(0, 10)
    local mapTitle = Instance.new("TextLabel")
    mapTitle.BackgroundTransparency = 1
    mapTitle.Position = UDim2.fromOffset(12, 8)
    mapTitle.Size = UDim2.new(1, -24, 0, 25)
    mapTitle.Font = Enum.Font.GothamBlack
    mapTitle.Text = "TACTICAL MAP  •  M / VIEW"
    mapTitle.TextColor3 = Color3.fromRGB(230, 238, 245)
    mapTitle.TextSize = 14
    mapTitle.Parent = mapPanel
    mapPlot = Instance.new("Frame")
    mapPlot.Name = "MapPlot"
    mapPlot.Position = UDim2.fromOffset(18, 40)
    mapPlot.Size = UDim2.fromOffset(274, 250)
    mapPlot.BackgroundColor3 = Color3.fromRGB(43, 53, 49)
    mapPlot.BorderSizePixel = 0
    mapPlot.ClipsDescendants = true
    mapPlot.Parent = mapPanel
    Instance.new("UICorner", mapPlot).CornerRadius = UDim.new(0, 6)
    for index = 1, 3 do
        local line = Instance.new("Frame")
        line.BorderSizePixel = 0
        line.BackgroundColor3 = Color3.fromRGB(100, 112, 104)
        line.BackgroundTransparency = 0.55
        if index == 1 then
            line.Size = UDim2.new(1, 0, 0, 1)
            line.Position = UDim2.fromScale(0, 0.5)
        elseif index == 2 then
            line.Size = UDim2.new(0, 1, 1, 0)
            line.Position = UDim2.fromScale(0.5, 0)
        else
            line.Size = UDim2.new(1, 0, 0, 1)
            line.Position = UDim2.fromScale(0, 0.25)
        end
        line.Parent = mapPlot
    end
    mapPlayerMarker = Instance.new("Frame")
    mapPlayerMarker.Name = "PlayerPosition"
    mapPlayerMarker.AnchorPoint = Vector2.new(0.5, 0.5)
    mapPlayerMarker.Size = UDim2.fromOffset(11, 11)
    mapPlayerMarker.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    mapPlayerMarker.BorderSizePixel = 0
    mapPlayerMarker.ZIndex = 5
    mapPlayerMarker.Parent = mapPlot
    Instance.new("UICorner", mapPlayerMarker).CornerRadius = UDim.new(1, 0)
    local mapLegend = Instance.new("TextLabel")
    mapLegend.BackgroundTransparency = 1
    mapLegend.Position = UDim2.fromOffset(12, 290)
    mapLegend.Size = UDim2.new(1, -24, 0, 15)
    mapLegend.Font = Enum.Font.GothamMedium
    mapLegend.Text = "B BASE   A/B/C OBJECTIVE   WHITE YOU"
    mapLegend.TextColor3 = Color3.fromRGB(205, 215, 220)
    mapLegend.TextSize = 10
    mapLegend.Parent = mapPanel

    resultPanel = Instance.new("Frame")
    resultPanel.Name = "MatchResult"
    resultPanel.AnchorPoint = Vector2.new(0.5, 0.5)
    resultPanel.Position = UDim2.fromScale(0.5, 0.5)
    resultPanel.Size = UDim2.fromOffset(480, 250)
    resultPanel.BackgroundColor3 = Color3.fromRGB(10, 18, 25)
    resultPanel.BorderSizePixel = 0
    resultPanel.Visible = false
    resultPanel.Parent = gui
    Instance.new("UICorner", resultPanel).CornerRadius = UDim.new(0, 12)
    resultText = Instance.new("TextLabel")
    resultText.BackgroundTransparency = 1
    resultText.Position = UDim2.fromOffset(20, 24)
    resultText.Size = UDim2.new(1, -40, 0, 125)
    resultText.Font = Enum.Font.GothamBlack
    resultText.TextColor3 = Color3.fromRGB(245, 248, 250)
    resultText.TextSize = 25
    resultText.TextWrapped = true
    resultText.Parent = resultPanel
    radioText = Instance.new("TextLabel")
    radioText.AnchorPoint = Vector2.new(0, 1)
    radioText.Position = UDim2.new(0, 20, 1, -28)
    radioText.Size = UDim2.fromOffset(420, 42)
    radioText.BackgroundColor3 = Color3.fromRGB(8, 17, 25)
    radioText.BackgroundTransparency = 0.2
    radioText.BorderSizePixel = 0
    radioText.Font = Enum.Font.GothamBold
    radioText.TextColor3 = Color3.fromRGB(190, 220, 245)
    radioText.TextSize = 14
    radioText.TextXAlignment = Enum.TextXAlignment.Left
    radioText.Visible = false
    radioText.Parent = gui
    Instance.new("UICorner", radioText).CornerRadius = UDim.new(0, 6)
    returnButton = Instance.new("TextButton")
    returnButton.Position = UDim2.new(0.5, -145, 1, -72)
    returnButton.Size = UDim2.fromOffset(290, 48)
    returnButton.BackgroundColor3 = Color3.fromRGB(35, 91, 143)
    returnButton.BorderSizePixel = 0
    returnButton.Text = "RETURN TO MAIN MENU"
    returnButton.TextColor3 = Color3.new(1, 1, 1)
    returnButton.TextSize = 16
    returnButton.Font = Enum.Font.GothamBold
    returnButton.Parent = resultPanel
    returnButton.Selectable = true
    returnButton.AutoButtonColor = false
    Instance.new("UICorner", returnButton).CornerRadius = UDim.new(0, 7)
    local resultStroke = Instance.new("UIStroke")
    resultStroke.Color = Color3.fromRGB(145, 174, 153)
    resultStroke.Transparency = 0.3
    resultStroke.Parent = returnButton
    returnButton.MouseEnter:Connect(function()
        TweenService:Create(returnButton, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(48, 119, 91)}):Play()
    end)
    returnButton.MouseLeave:Connect(function()
        TweenService:Create(returnButton, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(35, 91, 143)}):Play()
    end)
    returnButton.Activated:Connect(function()
        requestRemote:FireServer("ReturnToMenu")
        resultPanel.Visible = false
        hud.Visible = false
        MainMenuController.ShowMenu()
    end)

    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == Enum.KeyCode.M or input.KeyCode == Enum.KeyCode.ButtonSelect then
            if hud.Visible then setMapVisible(not mapVisible) end
        end
    end)
    mapRenderConnection = RunService.RenderStepped:Connect(function()
        if not mapVisible or not mapPlayerMarker then return end
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if root then mapPlayerMarker.Position = mapPoint(root.Position) end
    end)

    stateRemote.OnClientEvent:Connect(function(kind, payload)
        if typeof(payload) ~= "table" then return end
        if kind == "Started" or kind == "Update" then
            render(payload)
        elseif kind == "Radio" then
            if player:GetAttribute("ShowSubtitles") == false then return end
            radioToken += 1
            local token = radioToken
            radioText.Text = "  [" .. string.upper(tostring(payload.Channel or "RADIO")) .. "]  " .. tostring(payload.Message or "")
            radioText.Visible = true
            task.delay(6, function()
                if token == radioToken and radioText then radioText.Visible = false end
            end)
        elseif kind == "Ended" then
            hud.Visible = false
            task.defer(function() if resultPanel.Visible then GuiService.SelectedObject = returnButton end end)
            setMapVisible(false)
            local winningFaction = payload.Winner == "Friendly" and payload.FriendlyFactionName
                or (payload.Winner == "Enemy" and payload.EnemyFactionName or "NO WINNER")
            resultText.Text = (payload.Winner == "Draw" and "MATCH DRAW" or string.upper(tostring(winningFaction or payload.Winner or "TEAM")) .. " VICTORY")
                .. "\n" .. tostring(payload.ModeName or "MATCH") .. "  •  " .. tostring(payload.MapId or "BATTLEFIELD")
                .. "\n" .. tostring(payload.FriendlyFactionName or "FRIENDLY") .. " " .. tostring(payload.FriendlyScore or 0)
                .. "  -  " .. tostring(payload.EnemyScore or 0) .. " " .. tostring(payload.EnemyFactionName or "ENEMY")
                .. "\n" .. tostring(payload.Reason or "")
            resultPanel.Visible = true
        end
    end)
    gui.Parent = player:WaitForChild("PlayerGui")
end

return Controller
