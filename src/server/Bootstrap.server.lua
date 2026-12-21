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
local SandboxService = require(script.Parent.Services.SandboxService)
local BuildingInteractionService = require(script.Parent.Services.BuildingInteractionService)
local NPCService = require(script.Parent.Services.NPCService)

Players.CharacterAutoLoads = false

RemoteService.Initialize()
PlayerLifecycleService.Initialize()
WorldFoundationService.Initialize()
WorldGenerationService.Initialize()
WorldQualityService.Initialize()
BuildingInteractionService.Initialize()
NPCService.Initialize()
WorldQualityService.Validate()
CharacterVisualService.Initialize()
RagdollService.Initialize()
CharacterQualityService.Initialize()
SandboxService.Initialize()
PlayerLifecycleService.EnableSpawning()


Logger.Info("SWORDMASTERS server foundation initialized.")
