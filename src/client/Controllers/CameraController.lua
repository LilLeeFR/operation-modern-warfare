local Players = game:GetService("Players")

local CameraController = {}
local player = Players.LocalPlayer

function CameraController.Initialize()
    -- LockFirstPerson delegates camera collision, character transparency, and
    -- device-specific look input to Roblox's supported camera controller.
    player.CameraMode = Enum.CameraMode.LockFirstPerson
    player.CameraMinZoomDistance = 0.5
    player.CameraMaxZoomDistance = 0.5
end

return CameraController
