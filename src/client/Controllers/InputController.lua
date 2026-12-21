local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local InputController = {}
local player = Players.LocalPlayer

local function inVehicle()
    return player:GetAttribute("InVehicle") == true
end
local PlayerController = require(script.Parent.PlayerController)
local WeaponController = require(script.Parent.WeaponController)

local ACTION_SPRINT = "OMW_HoldSprint"
local ACTION_CROUCH = "OMW_HoldCrouch"
local ACTION_FIRE = "OMW_FireWeapon"
local ACTION_RELOAD = "OMW_ReloadWeapon"
local ACTION_AIM = "OMW_AimWeapon"

local function sprintAction(_, state)
    if inVehicle() then return Enum.ContextActionResult.Pass end
    if state == Enum.UserInputState.Begin then PlayerController.SetSprinting(true)
    elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then PlayerController.SetSprinting(false) end
    return Enum.ContextActionResult.Sink
end

local function crouchAction(_, state)
    if inVehicle() then return Enum.ContextActionResult.Pass end
    if state == Enum.UserInputState.Begin then PlayerController.SetCrouching(true)
    elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then PlayerController.SetCrouching(false) end
    return Enum.ContextActionResult.Sink
end

local function fireAction(_, state)
    if inVehicle() then return Enum.ContextActionResult.Pass end
    if state == Enum.UserInputState.Begin then WeaponController.SetFiring(true)
    elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then WeaponController.SetFiring(false) end
    return Enum.ContextActionResult.Sink
end

local function reloadAction(_, state)
    if inVehicle() then return Enum.ContextActionResult.Pass end
    if state == Enum.UserInputState.Begin then WeaponController.Reload() end
    return Enum.ContextActionResult.Sink
end

local function aimAction(_, state)
    if inVehicle() then
        WeaponController.SetAiming(false)
        return Enum.ContextActionResult.Pass
    end
    WeaponController.SetAiming(state == Enum.UserInputState.Begin)
    return Enum.ContextActionResult.Sink
end

function InputController.Initialize()
    ContextActionService:BindAction(ACTION_SPRINT, sprintAction, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
    ContextActionService:SetTitle(ACTION_SPRINT, "SPRINT")
    ContextActionService:SetPosition(ACTION_SPRINT, UDim2.new(1, -190, 1, -185))
    ContextActionService:BindAction(ACTION_CROUCH, crouchAction, true, Enum.KeyCode.C, Enum.KeyCode.ButtonB)
    ContextActionService:SetTitle(ACTION_CROUCH, "CROUCH")
    ContextActionService:SetPosition(ACTION_CROUCH, UDim2.new(1, -105, 1, -185))
    ContextActionService:BindAction(ACTION_FIRE, fireAction, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
    ContextActionService:SetTitle(ACTION_FIRE, "FIRE")
    ContextActionService:BindAction(ACTION_RELOAD, reloadAction, true, Enum.KeyCode.R, Enum.KeyCode.ButtonX)
    ContextActionService:SetTitle(ACTION_RELOAD, "RELOAD")
    ContextActionService:SetPosition(ACTION_FIRE, UDim2.new(1, -100, 1, -285))
    ContextActionService:SetPosition(ACTION_RELOAD, UDim2.new(1, -205, 1, -310))
    ContextActionService:BindAction(ACTION_AIM, aimAction, true, Enum.UserInputType.MouseButton2, Enum.KeyCode.ButtonL2)
    ContextActionService:SetTitle(ACTION_AIM, "AIM")
    ContextActionService:SetPosition(ACTION_AIM, UDim2.new(1, -205, 1, -260))
end

function InputController.Destroy()
    ContextActionService:UnbindAction(ACTION_SPRINT)
    ContextActionService:UnbindAction(ACTION_CROUCH)
    ContextActionService:UnbindAction(ACTION_FIRE)
    ContextActionService:UnbindAction(ACTION_RELOAD)
    ContextActionService:UnbindAction(ACTION_AIM)
    WeaponController.SetAiming(false)
end

return InputController
