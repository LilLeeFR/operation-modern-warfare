local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local CharacterController = {}

local function setupCharacter(character: Model)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if not humanoid or not humanoid:IsA("Humanoid") then
        return
    end
    humanoid.WalkSpeed = GameConfig.Character.WalkSpeed
    humanoid.UseJumpPower = GameConfig.Character.UseJumpPower
    humanoid.JumpPower = GameConfig.Character.JumpPower
    humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
end

function CharacterController.Initialize()
    local player = Players.LocalPlayer
    player.CharacterAdded:Connect(setupCharacter)
    if player.Character then
        task.spawn(setupCharacter, player.Character)
    end
end

return CharacterController
