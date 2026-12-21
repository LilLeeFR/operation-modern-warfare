local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AIService = require(script.Parent.AIService)
local MatchService = require(script.Parent.MatchService)
local WeaponService = require(script.Parent.WeaponService)
local EnvironmentService = require(script.Parent.EnvironmentService)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)

local DynamicEventService = {}
local playerSystemsRemote
local weaponStateRemote
local runTokens = {}
local random = Random.new()
local activeSupplyDrop

local function notify(player, message)
    if playerSystemsRemote and player.Parent == Players then
        playerSystemsRemote:FireClient(player, "Notification", {Message = message})
    end
end

local function spawnSupplyDrop(player)
    if activeSupplyDrop and activeSupplyDrop.Parent then
        notify(player, "SUPPLY DROP INTEL — A CRATE IS ALREADY ACTIVE")
        return false
    end
    local objective = workspace:GetAttribute("OMW_ObjectivePosition")
    local center = typeof(objective) == "Vector3" and objective or Vector3.new(0, 0, 0)
    local desired = center + Vector3.new(random:NextNumber(-55, 55), 0, random:NextNumber(-55, 55))
    local result = workspace:Raycast(desired + Vector3.new(0, 140, 0), Vector3.new(0, -280, 0))
    local position = result and result.Position or desired

    local crate = Instance.new("Part")
    crate.Name = "OMW_SupplyDrop"
    crate.Size = Vector3.new(4, 4, 4)
    crate.CFrame = CFrame.new(position + Vector3.new(0, 2.5, 0))
    crate.Anchored = true
    crate.CanCollide = true
    crate.Material = Enum.Material.Metal
    crate.Color = Color3.fromRGB(68, 108, 68)
    crate:SetAttribute("SupplyDrop", true)
    crate.Parent = workspace
    activeSupplyDrop = crate
    crate.Destroying:Connect(function()
        if activeSupplyDrop == crate then activeSupplyDrop = nil end
    end)

    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Collect Supplies"
    prompt.ObjectText = "Battlefield Supply Drop"
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0.7
    prompt.MaxActivationDistance = 12
    prompt.Parent = crate
    prompt.Triggered:Connect(function(collector)
        if collector:GetAttribute("InMatch") ~= true or collector:GetAttribute("Team") == nil then return end
        local character = collector.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.Health > 0 then
            humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 45)
            local weaponState = WeaponService.Resupply(collector)
            if weaponState and weaponStateRemote then
                weaponStateRemote:FireClient(collector, "State", weaponState)
            end
            notify(collector, "SUPPLY DROP COLLECTED — HEALTH AND AMMUNITION RESTORED")
            crate:Destroy()
        end
    end)
    Debris:AddItem(crate, 120)
    notify(player, "SUPPLY DROP INBOUND — CHECK THE OBJECTIVE AREA")
    return true
end

local function runEvents(player, token)
    local eventCount = 0
    while player.Parent == Players and player:GetAttribute("InMatch") == true and runTokens[player] == token do
        task.wait(210)
        if player.Parent ~= Players or player:GetAttribute("InMatch") ~= true or runTokens[player] ~= token then return end
        eventCount += 1
        local eventId = (eventCount - 1) % 4 + 1
        if eventId == 1 then
            spawnSupplyDrop(player)
            Logger.Info("Dynamic event: supply drop.")
        elseif eventId == 2 then
            local playerTeam = player:GetAttribute("Team")
            local opposingTeam = playerTeam == "Friendly" and "Enemy" or "Friendly"
            local created = AIService.SpawnReinforcements(opposingTeam, 5)
            notify(player, string.format("ENEMY REINFORCEMENTS DETECTED — %d NEW HOSTILES", created))
            Logger.Info("Dynamic event: enemy reinforcement wave.")
        elseif eventId == 3 then
            local advanced = MatchService.AdvanceObjective()
            if advanced then
                notify(player, "FRONTLINE SHIFT — OBJECTIVE LOCATION UPDATED")
            else
                notify(player, "BATTLEFIELD INTEL — NO ACTIVE OBJECTIVE TO SHIFT")
            end
            Logger.Info("Dynamic event: frontline shift.")
        elseif eventId == 4 then
            local weatherIds = {"Clear", "Rain", "Fog", "Sandstorm", "Storm"}
            local currentWeather = workspace:GetAttribute("OMW_Weather") or "Clear"
            local choices = {}
            for _, weatherId in weatherIds do
                if weatherId ~= currentWeather then table.insert(choices, weatherId) end
            end
            local nextWeather = choices[random:NextInteger(1, #choices)]
            if EnvironmentService.SetWeather(nextWeather) then
                notify(player, "WEATHER FRONT MOVING IN — " .. string.upper(nextWeather))
                Logger.Info("Dynamic event: weather front " .. nextWeather .. ".")
            end
        end
    end
end

function DynamicEventService.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    playerSystemsRemote = remotes:WaitForChild(RemoteNames.PlayerSystemsState)
    weaponStateRemote = remotes:WaitForChild(RemoteNames.WeaponState)
    Players.PlayerRemoving:Connect(function(player)
        runTokens[player] = nil
    end)
end

function DynamicEventService.StartMatch(player)
    local token = (runTokens[player] or 0) + 1
    runTokens[player] = token
    task.spawn(runEvents, player, token)
end

function DynamicEventService.StopMatch(player)
    runTokens[player] = (runTokens[player] or 0) + 1
end

return DynamicEventService
