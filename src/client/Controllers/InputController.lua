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
    ContextActionService:BindAction("SwordmastersSprint", sprintAction, true, GameConfig.Input.Sprint, Enum.KeyCode.ButtonL3)
    ContextActionService:SetTitle("SwordmastersSprint", "SPRINT")
    ContextActionService:SetPosition("SwordmastersSprint", UDim2.new(1, -180, 1, -245))

    ContextActionService:BindAction("SwordmastersCrouch", crouchAction, true, GameConfig.Input.Crouch, Enum.KeyCode.ButtonR3)
    ContextActionService:SetTitle("SwordmastersCrouch", "CROUCH")
    ContextActionService:SetPosition("SwordmastersCrouch", UDim2.new(1, -105, 1, -330))
end

return InputController
