local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local PlayerController = require(script.Parent.PlayerController)

local InputController = {}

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
    ContextActionService:BindAction("SwordmastersSprint", sprintAction, false, GameConfig.Input.Sprint)
    ContextActionService:BindAction("SwordmastersCrouch", crouchAction, false, GameConfig.Input.Crouch)
end

return InputController
