local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local CountryConfig = require(ReplicatedStorage.Shared.Config.CountryConfig)

local CampaignService = {}
local store = DataStoreService:GetDataStore("OMW_Campaign_v1")
local profiles = {}
local stateRemote
local loaded = {}
local loadSucceeded = {}

local function newProfile()
    return {
        Version = 2,
        CompletedOperations = 0,
        Wins = 0,
        Losses = 0,
        CampaignPoints = 0,
        ConqueredCountries = {},
        LastCountry = "",
        LastMode = "",
        LastResult = "",
        UpdatedAt = 0,
    }
end

local function sanitize(data)
    local profile = newProfile()
    if typeof(data) ~= "table" then return profile end
    profile.Version = 2
    profile.CompletedOperations = math.max(0, math.floor(tonumber(data.CompletedOperations) or 0))
    profile.Wins = math.max(0, math.floor(tonumber(data.Wins) or 0))
    profile.Losses = math.max(0, math.floor(tonumber(data.Losses) or 0))
    profile.CampaignPoints = math.max(0, math.floor(tonumber(data.CampaignPoints) or 0))
    profile.LastCountry = typeof(data.LastCountry) == "string" and data.LastCountry or ""
    profile.LastMode = typeof(data.LastMode) == "string" and data.LastMode or ""
    profile.LastResult = typeof(data.LastResult) == "string" and data.LastResult or ""
    profile.UpdatedAt = math.max(0, math.floor(tonumber(data.UpdatedAt) or 0))
    if typeof(data.ConqueredCountries) == "table" then
        for _, country in data.ConqueredCountries do
            if typeof(country) == "string" and CountryConfig.Countries[country] and #profile.ConqueredCountries < 20 and not table.find(profile.ConqueredCountries, country) then
                table.insert(profile.ConqueredCountries, country)
            end
        end
    end
    return profile
end

local function snapshot(player)
    local profile = profiles[player] or newProfile()
    return {
        CompletedOperations = profile.CompletedOperations,
        Wins = profile.Wins,
        Losses = profile.Losses,
        CampaignPoints = profile.CampaignPoints,
        ConqueredCountries = table.clone(profile.ConqueredCountries),
        LastCountry = profile.LastCountry,
        LastMode = profile.LastMode,
        LastResult = profile.LastResult,
        NextOperation = profile.CompletedOperations + 1,
    }
end

function CampaignService.SendProgress(player)
    if stateRemote and player.Parent == Players then
        stateRemote:FireClient(player, "Campaign", snapshot(player))
        return true
    end
    return false
end

local function load(player)
    if loaded[player] then return end
    loaded[player] = true
    local key = "Player_" .. player.UserId
    local ok, data = pcall(function()
        return store:GetAsync(key)
    end)
    if player.Parent ~= Players then
        loaded[player] = nil
        return
    end
    loadSucceeded[player] = ok
    if ok then
        profiles[player] = sanitize(data)
    else
        profiles[player] = newProfile()
        Logger.Warn("Campaign load failed for " .. player.Name .. ": " .. tostring(data))
    end
    CampaignService.SendProgress(player)
end

local function save(player)
    local profile = profiles[player]
    if not profile then return false end
    if loadSucceeded[player] ~= true then
        Logger.Warn("Campaign save skipped for " .. player.Name .. " because the campaign profile did not load; protecting existing campaign data.")
        return false
    end
    local key = "Player_" .. player.UserId
    local snapshot = table.clone(profile)
    snapshot.Version = 2
    snapshot.ConqueredCountries = table.clone(profile.ConqueredCountries)
    local lastError
    for attempt = 1, 3 do
        local ok, result = pcall(function()
            return store:UpdateAsync(key, function()
                return snapshot
            end)
        end)
        if ok then return true end
        lastError = result
        if attempt < 3 then task.wait(0.5 * (2 ^ (attempt - 1))) end
    end
    Logger.Warn("Campaign save failed after retries for " .. player.Name .. ": " .. tostring(lastError))
    return false
end

function CampaignService.RecordResult(player, winner)
    local loadStarted = os.clock()
    while loaded[player] and not profiles[player] and os.clock() - loadStarted < 15 do
        task.wait(0.1)
    end
    if not profiles[player] then profiles[player] = newProfile() end
    local profile = profiles[player]
    local playerTeam = player:GetAttribute("Team")
    local won = winner == playerTeam
    profile.LastCountry = player:GetAttribute("Country") or ""
    profile.LastMode = player:GetAttribute("SelectedMode") or ""
    profile.LastResult = won and "Victory" or (winner == "Draw" and "Draw" or "Defeat")
    if won then
        profile.Wins += 1
        profile.CompletedOperations += 1
        profile.CampaignPoints += 100
        local enemyCountry = player:GetAttribute("EnemyCountry")
        if typeof(enemyCountry) == "string" and enemyCountry ~= "" and not table.find(profile.ConqueredCountries, enemyCountry) then
            table.insert(profile.ConqueredCountries, enemyCountry)
        end
    elseif winner ~= "Draw" then
        profile.Losses += 1
        profile.CampaignPoints += 20
    end
    profile.UpdatedAt = os.time()
    CampaignService.SendProgress(player)
    task.spawn(save, player)
    return snapshot(player)
end

function CampaignService.Initialize()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    stateRemote = remotes:WaitForChild(RemoteNames.PlayerSystemsState)
    Players.PlayerAdded:Connect(function(player)
        task.spawn(load, player)
    end)
    Players.PlayerRemoving:Connect(function(player)
        save(player)
        profiles[player] = nil
        loaded[player] = nil
        loadSucceeded[player] = nil
    end)
    for _, player in Players:GetPlayers() do
        task.spawn(load, player)
    end
    game:BindToClose(function()
        for _, player in Players:GetPlayers() do
            save(player)
        end
    end)
end

return CampaignService
