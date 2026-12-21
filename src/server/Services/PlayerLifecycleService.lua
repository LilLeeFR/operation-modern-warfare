local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local PlayerLifecycleService = {}

local function placeCharacterAtWorldSpawn(character: Model)
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local spawn = world and world:FindFirstChild("SwordmastersSpawn")
    local root = character:WaitForChild("HumanoidRootPart", 10)
    if not root or not root:IsA("BasePart") then
        warn("[SWORDMASTERS] Character is missing HumanoidRootPart; safe spawn placement was skipped.")
        return
    end
    if spawn and spawn:IsA("SpawnLocation") then
        character:PivotTo(spawn.CFrame * CFrame.new(0, 5, 0))
    else
        warn("[SWORDMASTERS] Dedicated world spawn was not found; Roblox spawn placement was retained.")
    end
end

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
    placeCharacterAtWorldSpawn(character)
end

local function onPlayerAdded(player: Player)
    player.CharacterAdded:Connect(function(character)
        task.spawn(configureCharacter, character)
    end)
    if player.Character then
        task.spawn(configureCharacter, player.Character)
    end
end

function PlayerLifecycleService.Initialize()
    Players.PlayerAdded:Connect(onPlayerAdded)
    for _, player in Players:GetPlayers() do
        onPlayerAdded(player)
    end
end

return PlayerLifecycleService
