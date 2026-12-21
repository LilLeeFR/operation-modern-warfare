local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local PlayerLimitService = {}
local initialized = false

local function enforceLimit(player: Player)
    if #Players:GetPlayers() > GameConfig.MaximumPlayers then
        player:Kick("This SWORDMASTERS world supports up to four players.")
    end
end

function PlayerLimitService.Initialize()
    if initialized then return end
    initialized = true
    Players.PlayerAdded:Connect(enforceLimit)

    local currentPlayers = Players:GetPlayers()
    for index = GameConfig.MaximumPlayers + 1, #currentPlayers do
        currentPlayers[index]:Kick("This SWORDMASTERS world supports up to four players.")
    end
end

return PlayerLimitService
