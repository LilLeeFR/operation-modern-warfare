--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Config = require(ReplicatedStorage.Shared.Config.PhysicsConfig)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local PhysicsController = {}
local player = Players.LocalPlayer
local request: RemoteEvent
local stateRemote: RemoteEvent
local holding = false
local lastMoveAt = 0

local function aimDirection(): Vector3
    local camera = workspace.CurrentCamera
    return camera and camera.CFrame.LookVector or Vector3.new(0, 0, -1)
end

function PhysicsController.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    request = remotes:WaitForChild(RemoteNames.PhysicsRequest) :: RemoteEvent
    stateRemote = remotes:WaitForChild(RemoteNames.PhysicsState) :: RemoteEvent

    UserInputService.InputBegan:Connect(function(input, processed)
        if processed or UserInputService:GetFocusedTextBox() then return end
        if input.KeyCode == Config.GrabKey then
            if holding then
                holding = false
                request:FireServer("Release")
            else
                request:FireServer("Grab", aimDirection())
                holding = true
            end
        elseif input.KeyCode == Config.ThrowKey and holding then
            holding = false
            request:FireServer("Throw", aimDirection())
        elseif input.KeyCode == Config.PushKey then
            request:FireServer("Push", aimDirection())
        elseif input.KeyCode == Config.PullKey then
            request:FireServer("Pull", aimDirection())
        end
    end)

    stateRemote.OnClientEvent:Connect(function(state)
        if type(state) ~= "table" then return end
        if state.Success == false then holding = false end
        if type(state.Message) == "string" then
            pcall(function()
                StarterGui:SetCore("SendNotification", {
                    Title = "SWORDMASTERS PHYSICS",
                    Text = state.Message,
                    Duration = 2,
                })
            end)
        end
    end)

    RunService.Heartbeat:Connect(function()
        if not holding then return end
        local now = os.clock()
        if now - lastMoveAt >= 0.1 then
            lastMoveAt = now
            request:FireServer("Move", aimDirection())
        end
    end)

    player.CharacterAdded:Connect(function()
        holding = false
    end)
end

return PhysicsController
