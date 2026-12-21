local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local RemoteService = require(script.Parent.Services.RemoteService)
local MapService = require(script.Parent.Services.MapService)
local PlayerService = require(script.Parent.Services.PlayerService)

RemoteService.Initialize()
local mapReady = MapService.Initialize()
if not mapReady then
    Logger.Warn("Map generation did not complete; check the map service diagnostics.")
end
PlayerService.Initialize()

Logger.Info("Server foundation initialized.")
