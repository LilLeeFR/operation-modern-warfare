local ContextActionService = game:GetService("ContextActionService")

local InputController = {}

local PlayerController = require(script.Parent.PlayerController)

local ACTION_SPRINT = "OMW_HoldSprint"
local ACTION_CROUCH = "OMW_HoldCrouch"

local function sprintAction(_actionName: string, inputState: Enum.UserInputState)
    if inputState == Enum.UserInputState.Begin then
        PlayerController.SetSprinting(true)
    elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
        PlayerController.SetSprinting(false)
    end
    return Enum.ContextActionResult.Sink
end

local function crouchAction(_actionName: string, inputState: Enum.UserInputState)
    if inputState == Enum.UserInputState.Begin then
        PlayerController.SetCrouching(true)
    elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
        PlayerController.SetCrouching(false)
    end
    return Enum.ContextActionResult.Sink
end

function InputController.Initialize()
    ContextActionService:BindAction(
        ACTION_SPRINT,
        sprintAction,
        false,
        Enum.KeyCode.LeftShift,
        Enum.KeyCode.ButtonL3
    )

    ContextActionService:BindAction(
        ACTION_CROUCH,
        crouchAction,
        false,
        Enum.KeyCode.C,
        Enum.KeyCode.ButtonB
    )
end

function InputController.Destroy()
    ContextActionService:UnbindAction(ACTION_SPRINT)
    ContextActionService:UnbindAction(ACTION_CROUCH)
end

return InputController
