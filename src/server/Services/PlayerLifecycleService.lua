local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local PlayerLifecycleService = {}

local random = Random.new()
local loadingPlayers = {}

local SKIN_TONES = {
    Color3.fromRGB(245, 214, 181),
    Color3.fromRGB(224, 184, 143),
    Color3.fromRGB(194, 145, 105),
    Color3.fromRGB(153, 105, 76),
    Color3.fromRGB(105, 72, 55),
}

local function createRandomHumanDescription(): HumanoidDescription
    local description = Instance.new("HumanoidDescription")
    local skin = SKIN_TONES[random:NextInteger(1, #SKIN_TONES)]
    local bodyType = random:NextNumber(0.72, 1)
    description.UseAvatarSettings = false
    description.BodyTypeScale = bodyType
    description.ProportionScale = random:NextNumber(0.78, 1)
    description.HeightScale = random:NextNumber(0.96, 1.04)
    description.WidthScale = random:NextNumber(0.88, 1.04)
    description.DepthScale = random:NextNumber(0.90, 1.04)
    description.HeadScale = random:NextNumber(0.94, 1.0)
    description.HeadColor = skin
    description.TorsoColor = skin
    description.LeftArmColor = skin
    description.RightArmColor = skin
    description.LeftLegColor = Color3.fromRGB(54, 54, 59)
    description.RightLegColor = Color3.fromRGB(54, 54, 59)
    description.Shirt = 0
    description.Pants = 0
    description.GraphicTShirt = 0
    description.HatAccessory = ""
    description.HairAccessory = ""
    description.FaceAccessory = ""
    description.NeckAccessory = ""
    description.ShouldersAccessory = ""
    description.FrontAccessory = ""
    description.BackAccessory = ""
    description.WaistAccessory = ""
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
        local description = createRandomHumanDescription()
        local success, message = pcall(function()
            player:LoadCharacterWithHumanoidDescriptionAsync(description)
        end)
        description:Destroy()
        loadingPlayers[player] = nil
        if not success then
            warn("[SWORDMASTERS] Random human character load failed: " .. tostring(message))
            if player.Parent == Players and not player.Character then
                local fallbackSuccess, fallbackMessage = pcall(function()
                    player:LoadCharacterAsync()
                end)
                if not fallbackSuccess then
                    warn("[SWORDMASTERS] Character fallback load failed: " .. tostring(fallbackMessage))
                end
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
    else
        PlayerLifecycleService.LoadRandomCharacter(player)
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
