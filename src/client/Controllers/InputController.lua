local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local InputController = {}

local function sprintAction(_actionName: string, inputState: Enum.UserInputState)
    local character = Players.LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return Enum.ContextActionResult.Pass
    end
    if inputState == Enum.UserInputState.Begin then
        humanoid.WalkSpeed = GameConfig.Character.SprintSpeed
    elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
        humanoid.WalkSpeed = GameConfig.Character.WalkSpeed
    end
    return Enum.ContextActionResult.Sink
end

function InputController.Initialize()
    ContextActionService:BindAction("SwordmastersSprint", sprintAction, false, GameConfig.Input.Sprint)
end

return InputController
