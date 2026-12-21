local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
local requestRemote

local function formatTime(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function render(payload)
    local objectiveText = ""
    for _, objective in payload.Objectives or {} do
        objectiveText ..= objective.Id .. ":" .. string.upper(objective.Owner) .. " " .. tostring(objective.Progress) .. "%   "
    end
    if payload.Mode == "CaptureTheFlag" and payload.Flags then
        objectiveText = "FRIENDLY FLAG: " .. (payload.Flags.Friendly and "CARRIED" or "HOME")
            .. "   ENEMY FLAG: " .. (payload.Flags.Enemy and "CARRIED" or "HOME")
    elseif payload.Mode == "SearchAndDestroy" then
        objectiveText = "ROUND " .. tostring(payload.Round or 1) .. "   "
            .. (payload.BombPlanted and ("BOMB ARMED: " .. tostring(payload.BombTimer) .. "s") or ("ROUND TIME: " .. tostring(payload.RoundTime) .. "s"))
    end
    hudText.Text = string.format("%s  |  %s\nBLUE %d  -  %d RED\n%s",
        string.upper(payload.ModeName or payload.Mode or "MATCH"),
        formatTime(payload.TimeRemaining),
        payload.FriendlyScore or 0,
        payload.EnemyScore or 0,
        objectiveText)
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
    hudText = Instance.new("TextLabel")
    hudText.BackgroundTransparency = 1
    hudText.Size = UDim2.new(1, -20, 1, -10)
    hudText.Position = UDim2.fromOffset(10, 5)
    hudText.Font = Enum.Font.GothamBold
    hudText.TextColor3 = Color3.fromRGB(240, 245, 247)
    hudText.TextSize = 14
    hudText.TextWrapped = true
    hudText.Parent = hud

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
    Instance.new("UICorner", returnButton).CornerRadius = UDim.new(0, 7)
    returnButton.Activated:Connect(function()
        requestRemote:FireServer("ReturnToMenu")
        resultPanel.Visible = false
        hud.Visible = false
        MainMenuController.ShowMenu()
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
            resultText.Text = (payload.Winner == "Draw" and "MATCH DRAW" or string.upper(payload.Winner or "TEAM") .. " VICTORY") .. "\n" .. tostring(payload.ModeName or "MATCH") .. "\n" .. tostring(payload.FriendlyScore or 0) .. " - " .. tostring(payload.EnemyScore or 0) .. "\n" .. tostring(payload.Reason or "")
            resultPanel.Visible = true
        end
    end)
    gui.Parent = player:WaitForChild("PlayerGui")
end

return Controller
