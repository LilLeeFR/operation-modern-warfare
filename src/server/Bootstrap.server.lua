local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local RemoteService = require(script.Parent.Services.RemoteService)
local PlayerService = require(script.Parent.Services.PlayerService)

RemoteService.Initialize()
PlayerService.Initialize()

Logger.Info("Server foundation initialized.")
