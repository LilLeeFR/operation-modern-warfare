local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local CursorController = {}
local player = Players.LocalPlayer
local openMenus = {}

local function apply()
    local hasOpenMenu = next(openMenus) ~= nil
    if hasOpenMenu then
        player.CameraMode = Enum.CameraMode.Classic
        UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        UserInputService.MouseIconEnabled = true
    else
        player.CameraMode = Enum.CameraMode.LockFirstPerson
        UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
        UserInputService.MouseIconEnabled = false
    end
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
    apply()
end

return CursorController
