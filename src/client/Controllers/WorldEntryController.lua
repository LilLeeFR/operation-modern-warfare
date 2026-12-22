local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local PlayerController = require(script.Parent.PlayerController)
local CursorController = require(script.Parent.CursorController)

local Controller = {}
local player = Players.LocalPlayer
local initialized = false
local gui: ScreenGui?
local panel: Frame?
local controlsPanel: Frame?
local scale: UIScale?
local controlsScale: UIScale?
local viewportConnection: RBXScriptConnection?
local menuOpen = true

local COLORS = {
    Ink = Color3.fromRGB(34, 28, 21),
    Parchment = Color3.fromRGB(224, 210, 177),
    ParchmentLight = Color3.fromRGB(241, 231, 205),
    Wood = Color3.fromRGB(68, 47, 31),
    WoodLight = Color3.fromRGB(105, 75, 46),
    Gold = Color3.fromRGB(190, 151, 83),
    Muted = Color3.fromRGB(104, 91, 70),
}

local function makeLabel(parent: Instance, text: string, position: UDim2, size: UDim2, font: EnumItem, textSize: number, color: Color3): TextLabel
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = position
    label.Size = size
    label.Font = font
    label.Text = text
    label.TextColor3 = color
    label.TextSize = textSize
    label.TextWrapped = true
    label.Parent = parent
    return label
end

local function makeButton(parent: Instance, name: string, text: string, position: UDim2, size: UDim2): TextButton
    local button = Instance.new("TextButton")
    button.Name = name
    button.Position = position
    button.Size = size
    button.BackgroundColor3 = COLORS.Wood
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = COLORS.ParchmentLight
    button.TextSize = 16
    button.Font = Enum.Font.GothamBold
    button.AutoButtonColor = false
    button.Selectable = true
    button.Parent = parent
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke")
    stroke.Color = COLORS.Gold
    stroke.Thickness = 1.3
    stroke.Transparency = 0.28
    stroke.Parent = button
    button.MouseEnter:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.12), {BackgroundColor3 = COLORS.WoodLight}):Play()
    end)
    button.MouseLeave:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.12), {BackgroundColor3 = COLORS.Wood}):Play()
    end)
    return button
end

local function updateScale()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local value = math.clamp(math.min((viewport.X * 0.92) / 520, (viewport.Y * 0.9) / 470), 0.58, 1)
    if scale then scale.Scale = value end
    if controlsScale then controlsScale.Scale = value end
end

local function setMenuOpen(open: boolean)
    menuOpen = open
    if panel then panel.Visible = open end
    if open then
        PlayerController.SetMenuLocked(true)
        CursorController.SetMenuOpen("WorldEntry", true)
        task.defer(function()
            if menuOpen and panel and panel.Visible then
                local enter = panel:FindFirstChild("EnterWorld")
                if enter and enter:IsA("GuiButton") then GuiService.SelectedObject = enter end
            end
        end)
    else
        if controlsPanel then controlsPanel.Visible = false end
        PlayerController.SetMenuLocked(false)
        CursorController.SetMenuOpen("WorldEntry", false)
        GuiService.SelectedObject = nil
    end
end

local function buildGui()
    gui = Instance.new("ScreenGui")
    gui.Name = "SWORDMASTERS_WorldEntry"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 200

    local shade = Instance.new("Frame")
    shade.Name = "WorldShade"
    shade.Size = UDim2.fromScale(1, 1)
    shade.BackgroundColor3 = Color3.fromRGB(8, 10, 9)
    shade.BackgroundTransparency = 0.28
    shade.BorderSizePixel = 0
    shade.Parent = gui

    panel = Instance.new("Frame")
    panel.Name = "WorldEntryPanel"
    panel.AnchorPoint = Vector2.new(0.5, 0.5)
    panel.Position = UDim2.fromScale(0.5, 0.5)
    panel.Size = UDim2.fromOffset(520, 470)
    panel.BackgroundColor3 = COLORS.Parchment
    panel.BorderSizePixel = 0
    panel.Parent = shade
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
    local panelStroke = Instance.new("UIStroke")
    panelStroke.Color = COLORS.Gold
    panelStroke.Thickness = 3
    panelStroke.Transparency = 0.08
    panelStroke.Parent = panel
    local panelGradient = Instance.new("UIGradient")
    panelGradient.Rotation = 90
    panelGradient.Color = ColorSequence.new(COLORS.ParchmentLight, COLORS.Parchment)
    panelGradient.Parent = panel

    scale = Instance.new("UIScale")
    scale.Name = "ResponsiveScale"
    scale.Parent = panel
    updateScale()
    local function bindViewport()
        if viewportConnection then viewportConnection:Disconnect() viewportConnection = nil end
        local camera = workspace.CurrentCamera
        if not camera then return end
        updateScale()
        viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
    end
    bindViewport()
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindViewport)

    makeLabel(panel, "SWORDMASTERS", UDim2.fromOffset(24, 28), UDim2.new(1, -48, 0, 56),
        Enum.Font.GothamBlack, 34, COLORS.Ink)
    makeLabel(panel, "THE SHATTERED KINGDOM", UDim2.fromOffset(24, 82), UDim2.new(1, -48, 0, 30),
        Enum.Font.GothamBold, 18, COLORS.WoodLight)
    local divider = Instance.new("Frame")
    divider.Position = UDim2.fromOffset(56, 125)
    divider.Size = UDim2.new(1, -112, 0, 2)
    divider.BackgroundColor3 = COLORS.Gold
    divider.BorderSizePixel = 0
    divider.Parent = panel

    makeLabel(panel, "A peaceful medieval sandbox world. Explore the heartland, visit the village, discover old ruins, and build your own corner of the kingdom.",
        UDim2.fromOffset(42, 150), UDim2.new(1, -84, 0, 74), Enum.Font.Gotham, 15, COLORS.Muted)

    local enter = makeButton(panel, "EnterWorld", "ENTER THE KINGDOM", UDim2.fromOffset(82, 250), UDim2.new(1, -164, 0, 54))
    enter.Activated:Connect(function() setMenuOpen(false) end)

    local controls = makeButton(panel, "ShowControls", "CONTROLS & HELP", UDim2.fromOffset(82, 318), UDim2.new(1, -164, 0, 44))
    controls.Activated:Connect(function()
        if controlsPanel then
            controlsPanel.Visible = not controlsPanel.Visible
            controls.Text = controlsPanel.Visible and "HIDE CONTROLS" or "CONTROLS & HELP"
            if controlsPanel.Visible then
                local closeButton = controlsPanel:FindFirstChild("CloseHelp")
                if closeButton and closeButton:IsA("GuiButton") then
                    GuiService.SelectedObject = closeButton
                end
            else
                GuiService.SelectedObject = controls
            end
        end
    end)

    makeLabel(panel, "R6 CHARACTER  •  KEYBOARD, TOUCH & GAMEPAD INPUTS",
        UDim2.fromOffset(22, 414), UDim2.new(1, -44, 0, 30), Enum.Font.GothamBold, 10, COLORS.Muted)

    controlsPanel = Instance.new("Frame")
    controlsPanel.Name = "ControlsPanel"
    controlsPanel.AnchorPoint = Vector2.new(0.5, 0.5)
    controlsPanel.Position = UDim2.fromScale(0.5, 0.5)
    controlsPanel.Size = UDim2.fromOffset(500, 420)
    controlsPanel.BackgroundColor3 = COLORS.ParchmentLight
    controlsPanel.BorderSizePixel = 0
    controlsPanel.Visible = false
    controlsPanel.Parent = shade
    Instance.new("UICorner", controlsPanel).CornerRadius = UDim.new(0, 12)
    local controlsStroke = Instance.new("UIStroke")
    controlsStroke.Color = COLORS.Gold
    controlsStroke.Thickness = 2
    controlsStroke.Parent = controlsPanel
    controlsScale = Instance.new("UIScale")
    controlsScale.Name = "ResponsiveScale"
    controlsScale.Parent = controlsPanel
    makeLabel(controlsPanel, "HOW TO EXPLORE", UDim2.fromOffset(24, 22), UDim2.new(1, -48, 0, 38),
        Enum.Font.GothamBlack, 23, COLORS.Ink)
    local help = table.concat({
        "MOVE     WASD / left stick / touch joystick",
        "LOOK       Mouse / right stick / touch drag",
        "JUMP       Space / controller A / jump button",
        "SPRINT    Left Shift / left-stick click / SPRINT touch button",
        "CROUCH  C / right-stick click / CROUCH touch button",
        "INTERACT  E / on-screen prompt",
        "BUILD      M / controller Y / BUILD touch button",
        "CURSOR   Left Ctrl unlocks or relocks the mouse",
        "",
        "Use on-screen prompts on touch devices. Controller prompts use Roblox's built-in gamepad support.",
    }, "\n")
    local helpLabel = makeLabel(controlsPanel, help, UDim2.fromOffset(28, 74), UDim2.new(1, -56, 0, 270),
        Enum.Font.GothamMedium, 14, COLORS.Muted)
    helpLabel.TextXAlignment = Enum.TextXAlignment.Left
    helpLabel.TextYAlignment = Enum.TextYAlignment.Top

    local closeHelp = makeButton(controlsPanel, "CloseHelp", "BACK", UDim2.new(0.5, -70, 1, -58), UDim2.fromOffset(140, 38))
    closeHelp.Activated:Connect(function()
        controlsPanel.Visible = false
        local button = panel and panel:FindFirstChild("ShowControls")
        if button and button:IsA("TextButton") then
            button.Text = "CONTROLS & HELP"
            GuiService.SelectedObject = button
        end
    end)

    gui.Parent = player:WaitForChild("PlayerGui")
end

function Controller.Initialize()
    if initialized then return end
    initialized = true
    buildGui()
    setMenuOpen(true)
    player.CharacterAdded:Connect(function()
        if menuOpen then task.defer(function() PlayerController.SetMenuLocked(true) end) end
    end)
end

return Controller
