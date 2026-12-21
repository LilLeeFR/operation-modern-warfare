local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local PlayerLifecycleService = {}

local random = Random.new()
local loadingPlayers = {}
local spawningEnabled = false

local SKIN_TONES = {
    Color3.fromRGB(245, 214, 181),
    Color3.fromRGB(224, 184, 143),
    Color3.fromRGB(194, 145, 105),
    Color3.fromRGB(153, 105, 76),
    Color3.fromRGB(105, 72, 55),
}

local function createRandomHumanDescription(): HumanoidDescription
    -- The experience's StarterPlayer.CharacterRigType is configured as R6.
    -- A plain HumanoidDescription lets Roblox build its native classic R6 body;
    -- no R15-only body bundle or scale values are applied here.
    local description = Instance.new("HumanoidDescription")
    local skin = SKIN_TONES[random:NextInteger(1, #SKIN_TONES)]
    local cloth = Color3.fromRGB(77, 49, 34)
    local trousers = Color3.fromRGB(43, 45, 52)

    description.UseAvatarSettings = false
    description.HeadColor = skin
    description.TorsoColor = cloth
    description.LeftArmColor = cloth
    description.RightArmColor = cloth
    description.LeftLegColor = trousers
    description.RightLegColor = trousers
    description.Shirt = 0
    description.Pants = 0
    description.GraphicTShirt = 0
    return description
end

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
        warn("[SWORDMASTERS] Dedicated world spawn was not found; character placement was skipped.")
    end
end

local function configureCharacter(player: Player, character: Model)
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

    humanoid.Died:Connect(function()
        task.delay(Players.RespawnTime, function()
            if player.Parent == Players and not loadingPlayers[player] then
                PlayerLifecycleService.LoadRandomCharacter(player)
            end
        end)
    end)
end

function PlayerLifecycleService.LoadRandomCharacter(player: Player)
    if player.Parent ~= Players or loadingPlayers[player] then
        return
    end
    loadingPlayers[player] = true
    task.spawn(function()
        local description = nil
        local success, message = pcall(function()
            description = createRandomHumanDescription()
            player:LoadCharacterWithHumanoidDescriptionAsync(description)
        end)
        if description then
            description:Destroy()
        end
        loadingPlayers[player] = nil
        if not success then
            warn("[SWORDMASTERS] Robloxian 2.0 character load failed: " .. tostring(message))
            if player.Parent == Players and spawningEnabled then
                task.delay(2, function()
                    if player.Parent == Players and not player.Character and not loadingPlayers[player] then
                        PlayerLifecycleService.LoadRandomCharacter(player)
                    end
                end)
            end
        end
    end)
end

local function onPlayerAdded(player: Player)
    player.CharacterAdded:Connect(function(character)
        task.spawn(configureCharacter, player, character)
    end)
    if player.Character then
        task.spawn(configureCharacter, player, player.Character)
    elseif spawningEnabled then
        PlayerLifecycleService.LoadRandomCharacter(player)
    end
end

function PlayerLifecycleService.EnableSpawning()
    spawningEnabled = true
    for _, player in Players:GetPlayers() do
        if not player.Character then
            PlayerLifecycleService.LoadRandomCharacter(player)
        end
    end
end

function PlayerLifecycleService.Initialize()
    Players.PlayerAdded:Connect(onPlayerAdded)
    Players.PlayerRemoving:Connect(function(player)
        loadingPlayers[player] = nil
    end)
    for _, player in Players:GetPlayers() do
        onPlayerAdded(player)
    end
end

return PlayerLifecycleService
