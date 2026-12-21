local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local RadioService = {}
local stateRemote
local lastCallout = {}

local PLAYER_CALLOUTS = {
    EnemySpotted = "CONTACT! ENEMY SOLDIERS SPOTTED.",
    NeedMedic = "REQUESTING MEDIC SUPPORT.",
    NeedAmmo = "LOW AMMUNITION. REQUESTING RESUPPLY.",
    Regroup = "SQUAD, REGROUP ON MY POSITION.",
    Defend = "HOLD THIS POSITION. DEFEND THE SECTOR.",
}

function RadioService.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    stateRemote = remotes:WaitForChild(RemoteNames.MatchState)
    Players.PlayerRemoving:Connect(function(player)
        lastCallout[player] = nil
    end)
end

function RadioService.Send(player, channel, message)
    if not stateRemote or not player or player.Parent ~= Players or player:GetAttribute("InMatch") ~= true then return false end
    stateRemote:FireClient(player, "Radio", {
        Channel = string.sub(tostring(channel or "COMMAND"), 1, 16),
        Message = string.sub(tostring(message or ""), 1, 140),
    })
    return true
end

function RadioService.SendPlayerCallout(player, calloutId)
    local message = PLAYER_CALLOUTS[calloutId]
    if not message or player:GetAttribute("InMatch") ~= true then return false, "Callout unavailable." end
    local now = os.clock()
    if now - (lastCallout[player] or 0) < 5 then return false, "Radio is busy. Try again shortly." end
    lastCallout[player] = now
    RadioService.Send(player, "PLAYER", message)
    return true, message
end

return RadioService
