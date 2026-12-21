local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local RemoteService = require(script.Parent.Services.RemoteService)
local PlayerLifecycleService = require(script.Parent.Services.PlayerLifecycleService)
local WorldFoundationService = require(script.Parent.Services.WorldFoundationService)

Players.CharacterAutoLoads = true

RemoteService.Initialize()
PlayerLifecycleService.Initialize()
WorldFoundationService.Initialize()

Logger.Info("SWORDMASTERS server foundation initialized.")
