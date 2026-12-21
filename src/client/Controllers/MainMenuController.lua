local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local PlayerController = require(script.Parent.PlayerController)
local CursorController = require(script.Parent.CursorController)
local WeaponController = require(script.Parent.WeaponController)
local PlayerSystemsController = require(script.Parent.PlayerSystemsController)

local MainMenuController = {}
local player = Players.LocalPlayer
local initialized = false
local gui
local menu
local backButton
local request

local function makeButton(parent, text, position, size, callback)
    local button = Instance.new("TextButton")
    button.Position = position
    button.Size = size
    button.BackgroundColor3 = Color3.fromRGB(38, 58, 68)
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(245, 248, 250)
    button.TextSize = 21
    button.Font = Enum.Font.GothamBold
    button.AutoButtonColor = true
    button.Parent = parent
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = button
    return button
end

function MainMenuController.Initialize()
    if initialized then return end
    initialized = true
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    request = remotes:WaitForChild(RemoteNames.PlayerSystemsRequest)

    gui = Instance.new("ScreenGui")
    gui.Name = "OMW_MainMenu"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 20

    menu = Instance.new("Frame")
    menu.Name = "MainMenu"
    menu.Size = UDim2.fromScale(1, 1)
    menu.BackgroundColor3 = Color3.fromRGB(8, 14, 19)
    menu.BackgroundTransparency = 0.12
    menu.Parent = gui

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.AnchorPoint = Vector2.new(0.5, 0)
    title.Position = UDim2.new(0.5, 0, 0.22, 0)
    title.Size = UDim2.new(0.9, 0, 0, 72)
    title.Font = Enum.Font.GothamBlack
    title.Text = "OPERATION: MODERN WARFARE"
    title.TextColor3 = Color3.fromRGB(239, 244, 246)
    title.TextScaled = true
    title.Parent = menu

    local subtitle = Instance.new("TextLabel")
    subtitle.BackgroundTransparency = 1
    subtitle.AnchorPoint = Vector2.new(0.5, 0)
    subtitle.Position = UDim2.new(0.5, 0, 0.22, 78)
    subtitle.Size = UDim2.new(0.8, 0, 0, 28)
    subtitle.Font = Enum.Font.GothamMedium
    subtitle.Text = "DEPLOYMENT READY"
    subtitle.TextColor3 = Color3.fromRGB(155, 177, 188)
    subtitle.TextSize = 15
    subtitle.Parent = menu

    local buttons = Instance.new("Frame")
    buttons.AnchorPoint = Vector2.new(0.5, 0.5)
    buttons.Position = UDim2.fromScale(0.5, 0.58)
    buttons.Size = UDim2.fromOffset(310, 132)
    buttons.BackgroundTransparency = 1
    buttons.Parent = menu

    makeButton(buttons, "PLAY", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 56), function()
        CursorController.SetMenuOpen("MainMenu", false)
        CursorController.CloseAll()
        request:FireServer("StartMatch")
        PlayerController.SetMenuLocked(false)
        menu.Visible = false
    end)

    makeButton(buttons, "LOADOUT", UDim2.fromOffset(0, 70), UDim2.new(1, 0, 0, 56), function()
        menu.Visible = false
        backButton.Visible = true
        CursorController.SetMenuOpen("MainMenu", true)
        WeaponController.OpenMenu()
        PlayerSystemsController.OpenMenu()
    end)

    backButton = makeButton(gui, "BACK TO MAIN MENU", UDim2.new(0, 18, 0, 18), UDim2.fromOffset(220, 44), function()
        WeaponController.CloseMenu()
        PlayerSystemsController.CloseMenu()
        backButton.Visible = false
        menu.Visible = true
    end)
    backButton.Visible = false

    gui.Parent = player:WaitForChild("PlayerGui")
    CursorController.SetMenuOpen("MainMenu", true)
    PlayerController.SetMenuLocked(true)
end

return MainMenuController
