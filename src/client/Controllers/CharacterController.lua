local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)

local CharacterController = {}
local player = Players.LocalPlayer

local function onCharacterAdded(character: Model)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if not humanoid or not humanoid:IsA("Humanoid") then
        Logger.Warn("Local character did not provide a Humanoid.")
        return
    end

    if humanoid.RigType ~= GameConfig.Character.ExpectedRigType then
        Logger.Warn("Set the experience avatar type to R15 in Roblox Studio Game Settings.")
    end
end

function CharacterController.Initialize()
    player.CharacterAdded:Connect(onCharacterAdded)
    if player.Character then
        task.spawn(onCharacterAdded, player.Character)
    end
end

return CharacterController
