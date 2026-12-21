local ContextActionService = game:GetService("ContextActionService")
local InputController = {}
local PlayerController = require(script.Parent.PlayerController)
local WeaponController = require(script.Parent.WeaponController)

local ACTION_SPRINT = "OMW_HoldSprint"
local ACTION_CROUCH = "OMW_HoldCrouch"
local ACTION_FIRE = "OMW_FireWeapon"
local ACTION_RELOAD = "OMW_ReloadWeapon"

local function sprintAction(_, state)
    if state == Enum.UserInputState.Begin then PlayerController.SetSprinting(true)
    elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then PlayerController.SetSprinting(false) end
    return Enum.ContextActionResult.Sink
end

local function crouchAction(_, state)
    if state == Enum.UserInputState.Begin then PlayerController.SetCrouching(true)
    elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then PlayerController.SetCrouching(false) end
    return Enum.ContextActionResult.Sink
end

local function fireAction(_, state)
    if state == Enum.UserInputState.Begin then WeaponController.SetFiring(true)
    elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then WeaponController.SetFiring(false) end
    return Enum.ContextActionResult.Sink
end

local function reloadAction(_, state)
    if state == Enum.UserInputState.Begin then WeaponController.Reload() end
    return Enum.ContextActionResult.Sink
end

function InputController.Initialize()
    ContextActionService:BindAction(ACTION_SPRINT, sprintAction, false, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
    ContextActionService:BindAction(ACTION_CROUCH, crouchAction, false, Enum.KeyCode.C, Enum.KeyCode.ButtonB)
    ContextActionService:BindAction(ACTION_FIRE, fireAction, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
    ContextActionService:SetTitle(ACTION_FIRE, "FIRE")
    ContextActionService:BindAction(ACTION_RELOAD, reloadAction, true, Enum.KeyCode.R, Enum.KeyCode.ButtonX)
    ContextActionService:SetTitle(ACTION_RELOAD, "RELOAD")
end

function InputController.Destroy()
    ContextActionService:UnbindAction(ACTION_SPRINT)
    ContextActionService:UnbindAction(ACTION_CROUCH)
    ContextActionService:UnbindAction(ACTION_FIRE)
    ContextActionService:UnbindAction(ACTION_RELOAD)
end

return InputController
