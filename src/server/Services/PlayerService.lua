local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local CharacterAppearanceService = require(script.Parent.CharacterAppearanceService)
local RagdollService = require(script.Parent.RagdollService)
local CharacterQualityService = require(script.Parent.CharacterQualityService)
local PlayerSystemsService = require(script.Parent.PlayerSystemsService)

local PlayerService = {}
local characterConnections: {[Player]: RBXScriptConnection} = {}

local function configureCharacter(player: Player, character: Model)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if not humanoid or not humanoid:IsA("Humanoid") then
        Logger.Warn(string.format("Character for %s has no Humanoid", player.Name))
        return
    end
    if humanoid.RigType ~= GameConfig.Character.ExpectedRigType then
        Logger.Warn(string.format("%s spawned with %s; experience is configured for R15", player.Name, humanoid.RigType.Name))
        return
    end

    character:SetAttribute("Team", player:GetAttribute("Team"))
    humanoid.WalkSpeed = GameConfig.Character.WalkSpeed
    humanoid.UseJumpPower = true
    humanoid.JumpPower = GameConfig.Character.JumpPower
    humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

    local applied, appearanceError = CharacterAppearanceService.Apply(character)
    if not applied then
        Logger.Warn("Character appearance failed for " .. player.Name .. ": " .. tostring(appearanceError))
    end
    RagdollService.Bind(character)

    PlayerSystemsService.ApplyCharacter(player)
    humanoid.Died:Connect(function()
        if player:GetAttribute("InMatch") == true or player:GetAttribute("InTraining") == true then
            task.delay(5, function()
                if player.Parent == Players and (player:GetAttribute("InMatch") == true or player:GetAttribute("InTraining") == true) then
                    player:LoadCharacter()
                end
            end)
        end
    end)

    local valid, issues = CharacterQualityService.Validate(character)
    if not valid then
        for _, issue in issues do
            Logger.Warn(string.format("Character QA [%s]: %s", player.Name, issue))
        end
    else
        Logger.Info("Character graphics and rig QA passed for " .. player.Name)
    end
    player:SetAttribute("IsSprinting", false)
    player:SetAttribute("IsCrouching", false)
end

local function onPlayerAdded(player: Player)
    if #Players:GetPlayers() > GameConfig.MaximumPlayers then
        player:Kick("This experience is configured for one human player per server.")
        return
    end
    if characterConnections[player] then
        characterConnections[player]:Disconnect()
    end
    characterConnections[player] = player.CharacterAdded:Connect(function(character)
        configureCharacter(player, character)
    end)
    if player.Character then
        task.spawn(configureCharacter, player, player.Character)
    end
    Logger.Info(string.format("Player initialized: %s", player.Name))
end

function PlayerService.Initialize()
    Players.PlayerAdded:Connect(onPlayerAdded)
    Players.PlayerRemoving:Connect(function(player)
        local connection = characterConnections[player]
        if connection then
            connection:Disconnect()
            characterConnections[player] = nil
        end
    end)
    for _, player in Players:GetPlayers() do
        task.spawn(onPlayerAdded, player)
    end
end
return PlayerService
