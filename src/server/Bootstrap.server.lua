local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local RemoteService = require(script.Parent.Services.RemoteService)
local PlayerLifecycleService = require(script.Parent.Services.PlayerLifecycleService)
local WorldFoundationService = require(script.Parent.Services.WorldFoundationService)
local WorldGenerationService = require(script.Parent.Services.WorldGenerationService)
local WorldQualityService = require(script.Parent.Services.WorldQualityService)
local CharacterVisualService = require(script.Parent.Services.CharacterVisualService)
local RagdollService = require(script.Parent.Services.RagdollService)
local CharacterQualityService = require(script.Parent.Services.CharacterQualityService)

Players.CharacterAutoLoads = false

RemoteService.Initialize()
PlayerLifecycleService.Initialize()
WorldFoundationService.Initialize()
WorldGenerationService.Initialize()
WorldQualityService.Initialize()
CharacterVisualService.Initialize()
RagdollService.Initialize()
CharacterQualityService.Initialize()

Players.CharacterAutoLoads = true
for _, player in Players:GetPlayers() do
    if not player.Character then
        task.spawn(function()
            player:LoadCharacter()
        end)
    end
end

Logger.Info("SWORDMASTERS server foundation initialized.")
