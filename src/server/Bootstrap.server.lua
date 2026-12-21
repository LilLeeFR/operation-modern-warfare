local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local RemoteService = require(script.Parent.Services.RemoteService)
local MapService = require(script.Parent.Services.MapService)
local PlayerService = require(script.Parent.Services.PlayerService)
local PlayerSystemsService = require(script.Parent.Services.PlayerSystemsService)
local CombatService = require(script.Parent.Services.CombatService)
local DestructionService = require(script.Parent.Services.DestructionService)
local VehicleService = require(script.Parent.Services.VehicleService)
local MatchService = require(script.Parent.Services.MatchService)
local EnvironmentService = require(script.Parent.Services.EnvironmentService)
local SupportService = require(script.Parent.Services.SupportService)
local DynamicEventService = require(script.Parent.Services.DynamicEventService)
local RadioService = require(script.Parent.Services.RadioService)
local CampaignService = require(script.Parent.Services.CampaignService)
local PerformanceService = require(script.Parent.Services.PerformanceService)

-- The player must remain in the deployment menu until a validated StartMatch request.
Players.CharacterAutoLoads = false

RemoteService.Initialize()

local mapReady = MapService.Initialize()
if not mapReady then
    Logger.Warn("Map generation did not complete; check the messages above for the cause.")
end

CampaignService.Initialize()
PlayerSystemsService.Initialize()
PlayerService.Initialize()
DestructionService.Initialize()
VehicleService.Initialize()
MatchService.Initialize()
EnvironmentService.Initialize()
SupportService.Initialize()
DynamicEventService.Initialize()
RadioService.Initialize()
PerformanceService.Initialize()
CombatService.Initialize()

Logger.Info("Server foundation, player systems, and combat systems initialized.")
