local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)

local PlayerService = {}
local characterConnections: {[Player]: RBXScriptConnection} = {}

local function configureCharacter(player: Player, character: Model)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if not humanoid or not humanoid:IsA("Humanoid") then
        Logger.Warn(string.format("Character for %s has no Humanoid", player.Name))
        return
    end

    if humanoid.RigType ~= GameConfig.Character.ExpectedRigType then
        Logger.Warn(string.format(
            "%s spawned with %s; experience is configured for R15",
            player.Name,
            humanoid.RigType.Name
        ))
    end

    humanoid.WalkSpeed = GameConfig.Character.WalkSpeed
    humanoid.UseJumpPower = true
    humanoid.JumpPower = GameConfig.Character.JumpPower
    humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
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
