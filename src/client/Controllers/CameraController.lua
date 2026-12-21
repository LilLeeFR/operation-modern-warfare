local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local CameraController = {}

local function bindCharacter(character: Model)
    local camera = Workspace.CurrentCamera
    if not camera then
        return
    end
    local humanoid = character:WaitForChild("Humanoid", 10)
    if humanoid and humanoid:IsA("Humanoid") then
        camera.CameraType = Enum.CameraType.Custom
        camera.CameraSubject = humanoid
    end
end

function CameraController.Initialize()
    local player = Players.LocalPlayer
    player.CharacterAdded:Connect(bindCharacter)
    if player.Character then
        task.spawn(bindCharacter, player.Character)
    end
end

return CameraController
