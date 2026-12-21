local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local RemoteService = require(script.Parent.Services.RemoteService)
local PlayerLifecycleService = require(script.Parent.Services.PlayerLifecycleService)
local WorldFoundationService = require(script.Parent.Services.WorldFoundationService)
local CharacterVisualService = require(script.Parent.Services.CharacterVisualService)
local RagdollService = require(script.Parent.Services.RagdollService)
local CharacterQualityService = require(script.Parent.Services.CharacterQualityService)

Players.CharacterAutoLoads = true

RemoteService.Initialize()
PlayerLifecycleService.Initialize()
WorldFoundationService.Initialize()
CharacterVisualService.Initialize()
RagdollService.Initialize()
CharacterQualityService.Initialize()

Logger.Info("SWORDMASTERS server foundation initialized.")
