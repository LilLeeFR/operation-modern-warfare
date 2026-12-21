local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)

local WeaponController = {}
local player = Players.LocalPlayer
local request
local stateRemote
local currentState
local gui
local firing = false
local initialized = false

local function updateHud()
    if not gui or not currentState then return end
    local panel = gui:FindFirstChild("Panel")
    if not panel then return end
    panel.Weapon.Text = currentState.name .. "  |  " .. currentState.category
    panel.Ammo.Text = currentState.reloading and "RELOADING..." or string.format("%d  /  %d", currentState.ammo, currentState.reserve)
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
    panel.Size = UDim2.fromOffset(230, 70)
    panel.BackgroundColor3 = Color3.fromRGB(13, 18, 22)
    panel.BackgroundTransparency = 0.2
    panel.BorderSizePixel = 0
    panel.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = panel
    local weapon = Instance.new("TextLabel")
    weapon.Name = "Weapon"
    weapon.BackgroundTransparency = 1
    weapon.Position = UDim2.fromOffset(12, 7)
    weapon.Size = UDim2.new(1, -24, 0, 24)
    weapon.Font = Enum.Font.GothamBold
    weapon.TextSize = 14
    weapon.TextXAlignment = Enum.TextXAlignment.Left
    weapon.TextColor3 = Color3.fromRGB(235, 240, 242)
    weapon.Parent = panel
    local ammo = Instance.new("TextLabel")
    ammo.Name = "Ammo"
    ammo.BackgroundTransparency = 1
    ammo.Position = UDim2.fromOffset(12, 32)
    ammo.Size = UDim2.new(1, -24, 0, 30)
    ammo.Font = Enum.Font.GothamMedium
    ammo.TextSize = 22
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
end

local function fireOnce()
    if not currentState or currentState.reloading or currentState.ammo <= 0 then return end
    local camera = workspace.CurrentCamera
    if not camera then return end
    request:FireServer("Fire", {origin=camera.CFrame.Position, direction=camera.CFrame.LookVector})
end

local function fireLoop()
    if firing then return end
    firing = true
    while firing do
        fireOnce()
        local config = currentState and WeaponConfig.Weapons[currentState.weaponId]
        task.wait(config and config.FireRate or 0.12)
        if not config or not config.Automatic then break end
    end
    firing = false
end

function WeaponController.SetFiring(enabled)
    if enabled then task.spawn(fireLoop) else firing = false end
end

function WeaponController.Reload()
    if request then request:FireServer("Reload") end
end

function WeaponController.Equip(weaponId)
    if request and WeaponConfig.Weapons[weaponId] then request:FireServer("Equip", weaponId) end
end

function WeaponController.Attach(attachmentId)
    if request and WeaponConfig.Attachments[attachmentId] then request:FireServer("Attach", attachmentId) end
end

function WeaponController.Initialize()
    if initialized then return end
    initialized = true
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    request = remotes:WaitForChild(RemoteNames.WeaponRequest)
    stateRemote = remotes:WaitForChild(RemoteNames.WeaponState)
    createHud()
    stateRemote.OnClientEvent:Connect(function(kind, state)
        if kind == "State" and typeof(state) == "table" then
            currentState = state
            updateHud()
        end
    end)
    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == Enum.KeyCode.R then WeaponController.Reload()
        elseif input.KeyCode == Enum.KeyCode.One then WeaponController.Equip("M4A1")
        elseif input.KeyCode == Enum.KeyCode.Two then WeaponController.Equip("MP5")
        elseif input.KeyCode == Enum.KeyCode.Three then WeaponController.Equip("M249")
        elseif input.KeyCode == Enum.KeyCode.Four then WeaponController.Equip("M24")
        elseif input.KeyCode == Enum.KeyCode.Five then WeaponController.Equip("M9") end
    end)
end

return WeaponController
