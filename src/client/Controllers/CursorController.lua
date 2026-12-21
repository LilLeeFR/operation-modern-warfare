local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local CursorController = {}
local player = Players.LocalPlayer
local openMenus = {}
local manuallyUnlocked = false
local initialized = false

local function isUnlocked()
    return manuallyUnlocked or next(openMenus) ~= nil
end

local function apply()
    if isUnlocked() then
        -- Move out of first-person while unlocked; Roblox's camera module
        -- otherwise keeps the pointer centered in first-person mode.
        player.CameraMode = Enum.CameraMode.Classic
        player.CameraMinZoomDistance = 6
        player.CameraMaxZoomDistance = 12
        UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        UserInputService.MouseIconEnabled = true
    else
        player.CameraMode = Enum.CameraMode.LockFirstPerson
        player.CameraMinZoomDistance = 0.5
        player.CameraMaxZoomDistance = 0.5
        UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
        UserInputService.MouseIconEnabled = false
    end
end

function CursorController.Initialize()
    if initialized then return end
    initialized = true

    -- Do not ignore processed input: Roblox's default controls may mark Ctrl
    -- as processed before this controller receives the input event.
    UserInputService.InputBegan:Connect(function(input)
        if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
            manuallyUnlocked = not manuallyUnlocked
            apply()
        end
    end)

    apply()
end

function CursorController.SetMenuOpen(menuName: string, isOpen: boolean)
    if isOpen then
        openMenus[menuName] = true
    else
        openMenus[menuName] = nil
    end
    apply()
end

function CursorController.CloseAll()
    table.clear(openMenus)
    manuallyUnlocked = false
    apply()
end

function CursorController.IsUnlocked()
    return isUnlocked()
end

return CursorController
