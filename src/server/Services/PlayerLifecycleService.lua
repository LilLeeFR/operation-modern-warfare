local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local PlayerLifecycleService = {}

local function configureCharacter(character: Model)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if not humanoid or not humanoid:IsA("Humanoid") then
        warn("[SWORDMASTERS] Character spawned without a Humanoid.")
        return
    end
    humanoid.WalkSpeed = GameConfig.Character.WalkSpeed
    humanoid.UseJumpPower = GameConfig.Character.UseJumpPower
    humanoid.JumpPower = GameConfig.Character.JumpPower
    character:SetAttribute("SwordmastersCharacter", true)
end

local function onPlayerAdded(player: Player)
    player.CharacterAdded:Connect(configureCharacter)
    if player.Character then
        task.spawn(configureCharacter, player.Character)
    end
end

function PlayerLifecycleService.Initialize()
    Players.CharacterAutoLoads = true
    Players.PlayerAdded:Connect(onPlayerAdded)
    for _, player in Players:GetPlayers() do
        onPlayerAdded(player)
    end
end

return PlayerLifecycleService
