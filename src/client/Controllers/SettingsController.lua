local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local SettingsConfig = require(ReplicatedStorage.Shared.Config.SettingsConfig)
local CursorController = require(script.Parent.CursorController)
local PlayerController = require(script.Parent.PlayerController)

local Controller = {}
local player = Players.LocalPlayer
local initialized = false
local request
local stateRemote
local gui
local panel
local volumeLabel
local radioVolumeLabel
local sensitivityLabel
local crosshairButton
local subtitlesButton
local settings = table.clone(SettingsConfig.Defaults)
local masterSoundGroup
local radioSoundGroup
local panelScale
local viewportConnection

local function initializeMasterSoundGroup()
    masterSoundGroup = SoundService:FindFirstChild("OMW_MasterVolume")
    if not masterSoundGroup or not masterSoundGroup:IsA("SoundGroup") then
        if masterSoundGroup then masterSoundGroup:Destroy() end
        masterSoundGroup = Instance.new("SoundGroup")
        masterSoundGroup.Name = "OMW_MasterVolume"
        masterSoundGroup.Parent = SoundService
    end
    radioSoundGroup = SoundService:FindFirstChild("OMW_RadioVolume")
    if not radioSoundGroup or not radioSoundGroup:IsA("SoundGroup") then
        if radioSoundGroup then radioSoundGroup:Destroy() end
        radioSoundGroup = Instance.new("SoundGroup")
        radioSoundGroup.Name = "OMW_RadioVolume"
        radioSoundGroup.Parent = SoundService
    end
    local function routeSound(descendant)
        if not descendant:IsA("Sound") then return end
        local function applyBus()
            descendant.SoundGroup = descendant:GetAttribute("OMW_AudioBus") == "Radio" and radioSoundGroup or masterSoundGroup
        end
        applyBus()
        descendant:GetAttributeChangedSignal("OMW_AudioBus"):Connect(applyBus)
    end
    for _, descendant in game:GetDescendants() do routeSound(descendant) end
    game.DescendantAdded:Connect(routeSound)
end

local function apply()
    if masterSoundGroup then masterSoundGroup.Volume = settings.MasterVolume end
    if radioSoundGroup then radioSoundGroup.Volume = settings.MasterVolume * (settings.RadioVolume or 1) end
    UserInputService.MouseDeltaSensitivity = settings.MouseSensitivity
    player:SetAttribute("ShowCrosshair", settings.Crosshair)
    player:SetAttribute("ShowSubtitles", settings.Subtitles)
    if volumeLabel then volumeLabel.Text = string.format("MASTER VOLUME  %d%%", math.floor(settings.MasterVolume * 100 + 0.5)) end
    if sensitivityLabel then sensitivityLabel.Text = string.format("MOUSE SENSITIVITY  %.1fx", settings.MouseSensitivity) end
    if radioVolumeLabel then radioVolumeLabel.Text = string.format("RADIO VOLUME  %d%%", math.floor((settings.RadioVolume or 0.85) * 100 + 0.5)) end
    if crosshairButton then crosshairButton.Text = "CROSSHAIR  " .. (settings.Crosshair and "ON" or "OFF") end
    if subtitlesButton then subtitlesButton.Text = "RADIO SUBTITLES  " .. (settings.Subtitles and "ON" or "OFF") end
end

local function updateSetting(key, value)
    settings[key] = value
    apply()
    request:FireServer("UpdateSettings", {Key = key, Value = value})
end

local function makeButton(text, position, size, callback)
    local button = Instance.new("TextButton")
    button.Position = position
    button.Size = size
    button.BackgroundColor3 = Color3.fromRGB(35, 48, 58)
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(240, 244, 247)
    button.TextSize = 14
    button.Font = Enum.Font.GothamBold
    button.Parent = panel
    button.AutoButtonColor = false
    button.Selectable = true
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(123, 151, 130)
    stroke.Transparency = 0.62
    stroke.Thickness = 1
    stroke.Parent = button
    local function highlight(enabled)
        TweenService:Create(button, TweenInfo.new(0.12), {
            BackgroundColor3 = enabled and Color3.fromRGB(59, 83, 69) or Color3.fromRGB(35, 48, 58),
        }):Play()
        TweenService:Create(stroke, TweenInfo.new(0.12), {Transparency = enabled and 0.12 or 0.62}):Play()
    end
    button.MouseEnter:Connect(function() highlight(true) end)
    button.MouseLeave:Connect(function() highlight(false) end)
    button.SelectionGained:Connect(function() highlight(true) end)
    button.SelectionLost:Connect(function() highlight(false) end)
    button.Activated:Connect(callback)
    return button
end

local function setOpen(open)
    panel.Visible = open
    if open then
        task.defer(function()
            local playerGui = player:FindFirstChildOfClass("PlayerGui")
            if not panel or not panel.Visible or not playerGui or not panel:IsDescendantOf(playerGui) then return end
            for _, descendant in panel:GetDescendants() do
                if descendant:IsA("GuiButton") and descendant.Selectable and descendant.Visible
                    and descendant:IsDescendantOf(playerGui) then
                    GuiService.SelectedObject = descendant
                    break
                end
            end
        end)
    end
    CursorController.SetMenuOpen("Settings", open)
    PlayerController.SetMenuLocked(open or player:GetAttribute("InMatch") ~= true)
end

local function render()
    apply()
end

function Controller.Initialize()
    if initialized then return end
    initialized = true
    initializeMasterSoundGroup()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    request = remotes:WaitForChild(RemoteNames.PlayerSystemsRequest)
    stateRemote = remotes:WaitForChild(RemoteNames.PlayerSystemsState)

    gui = Instance.new("ScreenGui")
    gui.Name = "OMW_Settings"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 110
    local openButton = Instance.new("TextButton")
    openButton.Name = "OpenSettings"
    openButton.AnchorPoint = Vector2.new(1, 0)
    openButton.Position = UDim2.new(1, -18, 0, 18)
    openButton.Size = UDim2.fromOffset(118, 36)
    openButton.BackgroundColor3 = Color3.fromRGB(19, 29, 38)
    openButton.BorderSizePixel = 0
    openButton.Text = "SETTINGS"
    openButton.TextColor3 = Color3.fromRGB(240, 244, 247)
    openButton.TextSize = 13
    openButton.Font = Enum.Font.GothamBold
    openButton.Parent = gui
    openButton.Selectable = true
    openButton.AutoButtonColor = false
    Instance.new("UICorner", openButton).CornerRadius = UDim.new(0, 6)
    local openStroke = Instance.new("UIStroke")
    openStroke.Color = Color3.fromRGB(126, 151, 132)
    openStroke.Transparency = 0.35
    openStroke.Parent = openButton

    panel = Instance.new("Frame")
    panel.Name = "SettingsPanel"
    panel.AnchorPoint = Vector2.new(0.5, 0.5)
    panel.Position = UDim2.fromScale(0.5, 0.5)
    panel.Size = UDim2.fromOffset(430, 390)
    panel.BackgroundColor3 = Color3.fromRGB(13, 20, 27)
    panel.BorderSizePixel = 0
    panel.Visible = false
    panel.Parent = gui
    panelScale = Instance.new("UIScale")
    panelScale.Name = "ResponsiveScale"
    panelScale.Parent = panel
    local function bindViewport()
        if viewportConnection then viewportConnection:Disconnect() viewportConnection = nil end
        local camera = workspace.CurrentCamera
        if not camera then return end
        local function updateScale()
            local viewport = camera.ViewportSize
            local scale = math.min((viewport.X * 0.9) / 430, (viewport.Y * 0.85) / 390)
            panelScale.Scale = math.clamp(scale, 0.55, 1)
        end
        updateScale()
        viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
    end
    bindViewport()
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindViewport)
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)
    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Position = UDim2.fromOffset(20, 12)
    title.Size = UDim2.new(1, -40, 0, 34)
    title.Text = "GAME SETTINGS"
    title.TextColor3 = Color3.fromRGB(245, 248, 250)
    title.TextSize = 19
    title.Font = Enum.Font.GothamBlack
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = panel

    volumeLabel = Instance.new("TextLabel")
    volumeLabel.BackgroundTransparency = 1
    volumeLabel.Position = UDim2.fromOffset(22, 62)
    volumeLabel.Size = UDim2.fromOffset(220, 34)
    volumeLabel.TextColor3 = Color3.fromRGB(225, 232, 236)
    volumeLabel.TextSize = 14
    volumeLabel.Font = Enum.Font.GothamBold
    volumeLabel.TextXAlignment = Enum.TextXAlignment.Left
    volumeLabel.Parent = panel
    makeButton("-", UDim2.fromOffset(270, 60), UDim2.fromOffset(48, 38), function()
        updateSetting("MasterVolume", math.max(0, math.floor((settings.MasterVolume - 0.1) * 10 + 0.5) / 10))
    end)
    makeButton("+", UDim2.fromOffset(326, 60), UDim2.fromOffset(48, 38), function()
        updateSetting("MasterVolume", math.min(1, math.floor((settings.MasterVolume + 0.1) * 10 + 0.5) / 10))
    end)

    sensitivityLabel = Instance.new("TextLabel")
    sensitivityLabel.BackgroundTransparency = 1
    sensitivityLabel.Position = UDim2.fromOffset(22, 112)
    sensitivityLabel.Size = UDim2.fromOffset(220, 34)
    sensitivityLabel.TextColor3 = Color3.fromRGB(225, 232, 236)
    sensitivityLabel.TextSize = 14
    sensitivityLabel.Font = Enum.Font.GothamBold
    sensitivityLabel.TextXAlignment = Enum.TextXAlignment.Left
    sensitivityLabel.Parent = panel
    makeButton("-", UDim2.fromOffset(270, 110), UDim2.fromOffset(48, 38), function()
        updateSetting("MouseSensitivity", math.max(SettingsConfig.MinimumSensitivity, settings.MouseSensitivity - 0.1))
    end)
    makeButton("+", UDim2.fromOffset(326, 110), UDim2.fromOffset(48, 38), function()
        updateSetting("MouseSensitivity", math.min(SettingsConfig.MaximumSensitivity, settings.MouseSensitivity + 0.1))
    end)

    radioVolumeLabel = Instance.new("TextLabel")
    radioVolumeLabel.BackgroundTransparency = 1
    radioVolumeLabel.Position = UDim2.fromOffset(22, 164)
    radioVolumeLabel.Size = UDim2.fromOffset(220, 34)
    radioVolumeLabel.TextColor3 = Color3.fromRGB(225, 232, 236)
    radioVolumeLabel.TextSize = 14
    radioVolumeLabel.Font = Enum.Font.GothamBold
    radioVolumeLabel.TextXAlignment = Enum.TextXAlignment.Left
    radioVolumeLabel.Parent = panel
    makeButton("-", UDim2.fromOffset(270, 162), UDim2.fromOffset(48, 38), function()
        updateSetting("RadioVolume", math.max(0, math.floor(((settings.RadioVolume or 0.85) - 0.1) * 10 + 0.5) / 10))
    end)
    makeButton("+", UDim2.fromOffset(326, 162), UDim2.fromOffset(48, 38), function()
        updateSetting("RadioVolume", math.min(1, math.floor(((settings.RadioVolume or 0.85) + 0.1) * 10 + 0.5) / 10))
    end)
    crosshairButton = makeButton("CROSSHAIR  ON", UDim2.fromOffset(22, 216), UDim2.new(1, -44, 0, 42), function()
        updateSetting("Crosshair", not settings.Crosshair)
    end)
    subtitlesButton = makeButton("RADIO SUBTITLES  ON", UDim2.fromOffset(22, 268), UDim2.new(1, -44, 0, 42), function()
        updateSetting("Subtitles", not settings.Subtitles)
    end)
    makeButton("CLOSE", UDim2.new(1, -102, 1, -54), UDim2.fromOffset(80, 36), function()
        setOpen(false)
    end)
    openButton.Activated:Connect(function() setOpen(not panel.Visible) end)

    stateRemote.OnClientEvent:Connect(function(kind, data)
        if kind == "Profile" and typeof(data) == "table" and typeof(data.Settings) == "table" then
            settings = table.clone(SettingsConfig.Defaults)
            for key, value in data.Settings do settings[key] = value end
            render()
        end
    end)
    UserInputService.InputBegan:Connect(function(input, processed)
        if input.KeyCode == Enum.KeyCode.Escape and panel.Visible then
            setOpen(false)
        elseif input.KeyCode == Enum.KeyCode.P then
            setOpen(not panel.Visible)
        end
    end)
    ContextActionService:BindActionAtPriority("OMW_SettingsToggle", function(_, state)
        if state == Enum.UserInputState.Begin then
            if panel.Visible then setOpen(false) else setOpen(true) end
            return Enum.ContextActionResult.Sink
        end
        return Enum.ContextActionResult.Pass
    end, false, 3200, Enum.KeyCode.ButtonStart)
    ContextActionService:BindActionAtPriority("OMW_SettingsBack", function(_, state)
        if state == Enum.UserInputState.Begin and panel.Visible then
            setOpen(false)
            return Enum.ContextActionResult.Sink
        end
        return Enum.ContextActionResult.Pass
    end, false, 3400, Enum.KeyCode.ButtonB)
    gui.Parent = player:WaitForChild("PlayerGui")
    apply()
end

return Controller
