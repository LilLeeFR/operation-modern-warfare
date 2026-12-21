local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)

local WeaponService = {}
local states = {}

local function definition(weaponId)
    return WeaponConfig.Weapons[weaponId]
end

local function makeState(weaponId)
    local config = definition(weaponId)
    return {weaponId=weaponId, ammo=config.Magazine, reserve=config.Reserve, lastShot=0, reloading=false, attachments={}}
end

function WeaponService.InitializePlayer(player)
    states[player] = makeState(WeaponConfig.StartingWeapon)
    return WeaponService.GetState(player)
end

function WeaponService.RemovePlayer(player)
    states[player] = nil
end

function WeaponService.GetState(player)
    local state = states[player]
    if not state then state = makeState(WeaponConfig.StartingWeapon); states[player] = state end
    local config = definition(state.weaponId)
    return {weaponId=state.weaponId, name=config.Name, category=config.Category, ammo=state.ammo, reserve=state.reserve, magazine=config.Magazine, reloading=state.reloading, attachments=table.clone(state.attachments)}
end

function WeaponService.Equip(player, weaponId)
    if not definition(weaponId) then return false end
    local state = states[player]
    if state and state.weaponId == weaponId then return true end
    states[player] = makeState(weaponId)
    return true
end

function WeaponService.CanFire(player, now)
    local state = states[player]
    if not state or state.reloading or state.ammo <= 0 then return false end
    local config = definition(state.weaponId)
    if now - state.lastShot < config.FireRate then return false end
    state.lastShot = now
    state.ammo -= 1
    return true
end

function WeaponService.BeginReload(player)
    local state = states[player]
    if not state or state.reloading then return false end
    local config = definition(state.weaponId)
    if state.ammo >= config.Magazine or state.reserve <= 0 then return false end
    state.reloading = true
    local weaponId = state.weaponId
    task.delay(config.Reload, function()
        if states[player] ~= state or state.weaponId ~= weaponId then return end
        local amount = math.min(config.Magazine - state.ammo, state.reserve)
        state.ammo += amount
        state.reserve -= amount
        state.reloading = false
    end)
    return true
end

function WeaponService.GetEffectiveStats(player)
    local state = states[player]
    local config = state and definition(state.weaponId)
    if not config then return nil end
    local stats = table.clone(config)
    for _, attachmentId in state.attachments do
        local attachment = WeaponConfig.Attachments[attachmentId]
        if attachment then
            stats.Damage *= attachment.Damage or 1
            stats.Range *= attachment.Range or 1
            stats.Spread *= attachment.Spread or 1
            if attachment.Magazine then stats.Magazine = math.floor(stats.Magazine * attachment.Magazine) end
        end
    end
    return stats
end

function WeaponService.SetAttachment(player, attachmentId)
    local attachment = WeaponConfig.Attachments[attachmentId]
    local state = states[player]
    if not attachment or not state then return false end
    for slot, existingId in state.attachments do
        local existing = WeaponConfig.Attachments[existingId]
        if existing and existing.Slot == attachment.Slot then state.attachments[slot] = nil end
    end
    state.attachments[attachment.Slot] = attachmentId
    return true
end

function WeaponService.GetRawState(player)
    return states[player]
end

return WeaponService
