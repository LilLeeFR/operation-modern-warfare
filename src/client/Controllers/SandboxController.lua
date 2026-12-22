local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local CursorController = require(script.Parent.CursorController)
local PlayerController = require(script.Parent.PlayerController)

local Controller = {}
local player = Players.LocalPlayer
local initialized = false
local gui: ScreenGui?
local panel: Frame?
local statusLabel: TextLabel?
local countLabel: TextLabel?
local npcCountLabel: TextLabel?
local resetButton: TextButton?
local requestRemote: RemoteEvent?
local stateRemote: RemoteEvent?
local resetArmed = false

local COLORS = {
    Panel = Color3.fromRGB(25, 31, 28),
    Button = Color3.fromRGB(52, 63, 51),
    ButtonHover = Color3.fromRGB(72, 87, 67),
    Text = Color3.fromRGB(238, 232, 216),
    Muted = Color3.fromRGB(173, 177, 158),
    Accent = Color3.fromRGB(185, 151, 88),
}

local function makeButton(parent: Instance, name: string, text: string, height: number): TextButton
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.new(1, 0, 0, height)
    button.BackgroundColor3 = COLORS.Button
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = COLORS.Text
    button.TextSize = 15
    button.Font = Enum.Font.GothamSemibold
    button.AutoButtonColor = false
    button.Selectable = true
    button.Parent = parent
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 7)
    local stroke = Instance.new("UIStroke")
    stroke.Color = COLORS.Accent
    stroke.Transparency = 0.72
    stroke.Parent = button
    button.MouseEnter:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.1), {BackgroundColor3 = COLORS.ButtonHover}):Play()
    end)
    button.MouseLeave:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.1), {BackgroundColor3 = COLORS.Button}):Play()
    end)
    return button
end

local function setOpen(open: boolean)
    if not panel then return end
    panel.Visible = open
    PlayerController.SetMenuLocked(open)
    CursorController.SetMenuOpen("Sandbox", open)
    if open then
        if requestRemote then requestRemote:FireServer("GetStatus", {}) end
        resetArmed = false
        if resetButton then resetButton.Text = "CLEAR MY SPAWNED OBJECTS" end
        if statusLabel then statusLabel.Text = "Choose a prop or peaceful NPC to place in front of you." end
        task.defer(function()
            if not panel or not panel.Visible then return end
            for _, descendant in ipairs(panel:GetDescendants()) do
                if descendant:IsA("GuiButton") and descendant.Selectable and descendant.Visible then
                    GuiService.SelectedObject = descendant
                    break
                end
            end
        end)
    else
        GuiService.SelectedObject = nil
    end
end

local function sendSpawn(kind: string)
    if requestRemote then
        requestRemote:FireServer("Spawn", {Kind = kind})
    end
end

local function buildGui()
    gui = Instance.new("ScreenGui")
    gui.Name = "SWORDMASTERS_Sandbox"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 70

    panel = Instance.new("Frame")
    panel.Name = "SandboxPanel"
    panel.AnchorPoint = Vector2.new(0.5, 0.5)
    panel.Position = UDim2.fromScale(0.5, 0.5)
    panel.Size = UDim2.fromOffset(380, 548)
    panel.BackgroundColor3 = COLORS.Panel
    panel.BorderSizePixel = 0
    panel.Visible = false
    panel.Parent = gui
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
    local outline = Instance.new("UIStroke")
    outline.Color = COLORS.Accent
    outline.Transparency = 0.28
    outline.Thickness = 1.5
    outline.Parent = panel

    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 18)
    padding.PaddingBottom = UDim.new(0, 16)
    padding.PaddingLeft = UDim.new(0, 18)
    padding.PaddingRight = UDim.new(0, 18)
    padding.Parent = panel

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 9)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = panel

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.Size = UDim2.new(1, 0, 0, 32)
    title.BackgroundTransparency = 1
    title.Text = "THE SHATTERED KINGDOM"
    title.TextColor3 = COLORS.Text
    title.TextSize = 19
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.LayoutOrder = 1
    title.Parent = panel

    local subtitle = Instance.new("TextLabel")
    subtitle.Size = UDim2.new(1, 0, 0, 20)
    subtitle.BackgroundTransparency = 1
    subtitle.Text = "SANDBOX BUILD MENU  •  M TO CLOSE"
    subtitle.TextColor3 = COLORS.Muted
    subtitle.TextSize = 11
    subtitle.Font = Enum.Font.GothamMedium
    subtitle.TextXAlignment = Enum.TextXAlignment.Left
    subtitle.LayoutOrder = 2
    subtitle.Parent = panel

    local crate = makeButton(panel, "SpawnCrate", "PLACE WOODEN CRATE", 42)
    crate.LayoutOrder = 3
    crate.Activated:Connect(function() sendSpawn("WoodenCrate") end)

    local stone = makeButton(panel, "SpawnStone", "PLACE STONE BLOCK", 42)
    stone.LayoutOrder = 4
    stone.Activated:Connect(function() sendSpawn("StoneBlock") end)

    local barrel = makeButton(panel, "SpawnBarrel", "PLACE BARREL", 42)
    barrel.LayoutOrder = 5
    barrel.Activated:Connect(function() sendSpawn("Barrel") end)

    local villager = makeButton(panel, "SpawnVillager", "SPAWN PEACEFUL VILLAGER", 42)
    villager.LayoutOrder = 6
    villager.Activated:Connect(function()
        if requestRemote then requestRemote:FireServer("SpawnVillager", {Kind = "Villager"}) end
    end)

    local traveler = makeButton(panel, "SpawnTraveler", "SPAWN SKITTISH TRAVELER", 42)
    traveler.LayoutOrder = 7
    traveler.Activated:Connect(function()
        if requestRemote then requestRemote:FireServer("SpawnVillager", {Kind = "Traveler"}) end
    end)

    countLabel = Instance.new("TextLabel")
    countLabel.Name = "ObjectCount"
    countLabel.Size = UDim2.new(1, 0, 0, 20)
    countLabel.BackgroundTransparency = 1
    countLabel.Text = "YOUR OBJECTS: 0 / 20"
    countLabel.TextColor3 = COLORS.Muted
    countLabel.TextSize = 12
    countLabel.Font = Enum.Font.GothamMedium
    countLabel.TextXAlignment = Enum.TextXAlignment.Left
    countLabel.LayoutOrder = 8
    countLabel.Parent = panel

    npcCountLabel = Instance.new("TextLabel")
    npcCountLabel.Name = "PeacefulNPCCount"
    npcCountLabel.Size = UDim2.new(1, 0, 0, 20)
    npcCountLabel.BackgroundTransparency = 1
    npcCountLabel.Text = "YOUR PEACEFUL NPCS: 0 / 4  •  WORLD: 0 / 12"
    npcCountLabel.TextColor3 = COLORS.Muted
    npcCountLabel.TextSize = 11
    npcCountLabel.Font = Enum.Font.GothamMedium
    npcCountLabel.TextXAlignment = Enum.TextXAlignment.Left
    npcCountLabel.LayoutOrder = 9
    npcCountLabel.Parent = panel

    resetButton = makeButton(panel, "ClearObjects", "CLEAR MY SPAWNED OBJECTS", 38)
    resetButton.LayoutOrder = 10
    resetButton.BackgroundColor3 = Color3.fromRGB(76, 54, 43)
    resetButton.Activated:Connect(function()
        if not resetArmed then
            resetArmed = true
            resetButton.Text = "CONFIRM CLEAR — CLICK AGAIN"
            if statusLabel then statusLabel.Text = "This only removes objects you spawned." end
            return
        end
        resetArmed = false
        resetButton.Text = "CLEAR MY SPAWNED OBJECTS"
        if requestRemote then
            requestRemote:FireServer("ClearOwned", {Confirmed = true})
        end
    end)

    statusLabel = Instance.new("TextLabel")
    statusLabel.Name = "Status"
    statusLabel.Size = UDim2.new(1, 0, 0, 36)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Text = "Choose a prop or peaceful NPC to place in front of you."
    statusLabel.TextColor3 = COLORS.Text
    statusLabel.TextSize = 12
    statusLabel.TextWrapped = true
    statusLabel.Font = Enum.Font.Gotham
    statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    statusLabel.LayoutOrder = 11
    statusLabel.Parent = panel

    local close = makeButton(panel, "Close", "CLOSE MENU", 32)
    close.LayoutOrder = 12
    close.Activated:Connect(function() setOpen(false) end)

    local scale = Instance.new("UIScale")
    scale.Scale = 1
    scale.Parent = panel
    local function updateScale()
        local camera = workspace.CurrentCamera
        local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
        scale.Scale = math.clamp(math.min(viewport.X / 760, viewport.Y / 760), 0.72, 1)
    end
    updateScale()
    if workspace.CurrentCamera then
        workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
    end

    gui.Parent = player:WaitForChild("PlayerGui")
end

local function menuAction(_name: string, inputState: Enum.UserInputState)
    if inputState ~= Enum.UserInputState.Begin then
        return Enum.ContextActionResult.Pass
    end
    if UserInputService:GetFocusedTextBox() then
        return Enum.ContextActionResult.Pass
    end
    setOpen(not (panel and panel.Visible))
    return Enum.ContextActionResult.Sink
end

function Controller.Initialize()
    if initialized then return end
    initialized = true
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    requestRemote = remotes:WaitForChild(RemoteNames.SandboxRequest) :: RemoteEvent
    stateRemote = remotes:WaitForChild(RemoteNames.SandboxState) :: RemoteEvent
    buildGui()

    stateRemote.OnClientEvent:Connect(function(state)
        if type(state) ~= "table" then return end
        if statusLabel and type(state.Message) == "string" then
            statusLabel.Text = state.Message
        end
        if countLabel and type(state.OwnedCount) == "number" and type(state.Maximum) == "number" then
            countLabel.Text = string.format("YOUR OBJECTS: %d / %d", state.OwnedCount, state.Maximum)
        end
        if npcCountLabel and type(state.NpcOwnedCount) == "number" and type(state.NpcMaximum) == "number"
            and type(state.NpcTotalCount) == "number" and type(state.NpcWorldMaximum) == "number" then
            npcCountLabel.Text = string.format("YOUR PEACEFUL NPCS: %d / %d  •  WORLD: %d / %d",
                state.NpcOwnedCount, state.NpcMaximum, state.NpcTotalCount, state.NpcWorldMaximum)
        end
    end)

    ContextActionService:BindActionAtPriority(
        "SwordmastersSandboxMenu",
        menuAction,
        true,
        3000,
        GameConfig.Input.Menu,
        Enum.KeyCode.ButtonY
    )
    ContextActionService:SetTitle("SwordmastersSandboxMenu", "BUILD")
    ContextActionService:SetPosition("SwordmastersSandboxMenu", UDim2.new(1, -105, 1, -420))
end

return Controller
