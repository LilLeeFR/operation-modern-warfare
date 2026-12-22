--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage.Shared.Config.MeleeWeaponConfig)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local player = Players.LocalPlayer
local MeleeWeaponController = {}
local request: RemoteEvent
local stateRemote: RemoteEvent
local boundTools = setmetatable({}, {__mode="k"})
local blocking = false
local weaponIds = {}
local currentWeaponIndex = 1

for id in pairs(Config.Weapons) do table.insert(weaponIds, id) end
table.sort(weaponIds)
for index, id in ipairs(weaponIds) do
    if id == Config.StartingWeapon then currentWeaponIndex = index end
end

local function bindTool(tool: Tool)
    if boundTools[tool] or not tool:GetAttribute("MeleeWeaponId") then return end
    boundTools[tool] = true
    tool.Activated:Connect(function()
        if request then
            local camera = workspace.CurrentCamera
            local aim = camera and camera.CFrame.LookVector or Vector3.new(0, 0, -1)
            request:FireServer("Attack", aim)
        end
    end)
end

local function scan(container: Instance?)
    if not container then return end
    for _, item in ipairs(container:GetChildren()) do
        if item:IsA("Tool") then bindTool(item) end
    end
    container.ChildAdded:Connect(function(item)
        if item:IsA("Tool") then task.defer(bindTool, item) end
    end)
end

local function equip(id: string)
    if request then request:FireServer("Equip", id) end
    local index = table.find(weaponIds, id)
    if index then currentWeaponIndex = index end
end

function MeleeWeaponController.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    request = remotes:WaitForChild(RemoteNames.MeleeRequest) :: RemoteEvent
    stateRemote = remotes:WaitForChild(RemoteNames.MeleeState) :: RemoteEvent
    scan(player:WaitForChild("Backpack"))
    player.CharacterAdded:Connect(function(character)
        scan(character)
    end)
    if player.Character then scan(player.Character) end

    UserInputService.InputBegan:Connect(function(input, processed)
        if processed or UserInputService:GetFocusedTextBox() then return end
        if input.KeyCode == Config.BlockKey and not blocking then
            blocking = true
            request:FireServer("BlockStart")
        elseif input.KeyCode == Enum.KeyCode.One then
            equip("TrainingSword")
        elseif input.KeyCode == Enum.KeyCode.Two then
            equip("Longsword")
        elseif input.KeyCode == Enum.KeyCode.Three then
            equip("Greatsword")
        elseif input.KeyCode == Enum.KeyCode.Four then
            equip("BattleAxe")
        elseif input.KeyCode == Enum.KeyCode.Five then
            equip("Spear")
        elseif input.KeyCode == Enum.KeyCode.V then
            currentWeaponIndex = currentWeaponIndex % #weaponIds + 1
            equip(weaponIds[currentWeaponIndex])
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.KeyCode == Config.BlockKey and blocking then
            blocking = false
            request:FireServer("BlockEnd")
        end
    end)

    stateRemote.OnClientEvent:Connect(function(kind)
        if kind == "Parry" then
            player:SetAttribute("SwordmastersLastParry", os.clock())
        end
    end)
end

return MeleeWeaponController
