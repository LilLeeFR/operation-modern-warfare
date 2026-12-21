local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)

local WeaponService = {}
local states = {}

local function definition(weaponId)
    return WeaponConfig.Weapons[weaponId]
end

function WeaponService.InitializePlayer(player)
    local config = definition(WeaponConfig.StartingWeapon)
    states[player] = {
        weaponId=WeaponConfig.StartingWeapon,
        ammo=config.Magazine,
        reserve=config.Reserve,
        lastShot=0,
        reloading=false,
        attachments={},
    }
    return WeaponService.GetState(player)
end

function WeaponService.ResetForRespawn(player)
    local state = states[player]
    if not state then
        return WeaponService.InitializePlayer(player)
    end
    local config = definition(state.weaponId)
    if not config then
        return WeaponService.InitializePlayer(player)
    end
    state.ammo = config.Magazine
    state.reserve = config.Reserve
    state.lastShot = 0
    state.reloading = false
    return WeaponService.GetState(player)
end

function WeaponService.RemovePlayer(player)
    states[player]=nil
end

function WeaponService.GetEffectiveStats(player)
    local state=states[player]
    local config=state and definition(state.weaponId)
    if not config then return nil end
    local stats=table.clone(config)
    for _,attachmentId in state.attachments do
        local attachment=WeaponConfig.Attachments[attachmentId]
        if attachment then
            stats.Damage*=attachment.Damage or 1
            stats.Range*=attachment.Range or 1
            stats.Spread*=attachment.Spread or 1
            if attachment.Magazine then stats.Magazine=math.floor(stats.Magazine*attachment.Magazine) end
        end
    end
    return stats
end

function WeaponService.GetState(player)
    local state=states[player]
    if not state then WeaponService.InitializePlayer(player) state=states[player] end
    local config=WeaponService.GetEffectiveStats(player)
    return {
        weaponId=state.weaponId,name=config.Name,category=config.Category,
        ammo=state.ammo,reserve=state.reserve,magazine=config.Magazine,
        reloading=state.reloading,attachments=table.clone(state.attachments),
    }
end

function WeaponService.Equip(player,weaponId)
    local config=definition(weaponId)
    if not config then return false end
    local state=states[player]
    if state and state.weaponId==weaponId then return true end
    states[player]={weaponId=weaponId,ammo=config.Magazine,reserve=config.Reserve,lastShot=0,reloading=false,attachments={}}
    return true
end

function WeaponService.CanFire(player,now)
    local state=states[player]
    if not state or state.reloading or state.ammo<=0 then return false end
    local config=WeaponService.GetEffectiveStats(player)
    if not config or now-state.lastShot<config.FireRate then return false end
    state.lastShot=now
    state.ammo-=1
    return true
end

function WeaponService.Resupply(player)
    local state = states[player]
    if not state then
        WeaponService.InitializePlayer(player)
        state = states[player]
    end
    local config = WeaponService.GetEffectiveStats(player)
    if not config then return false end
    state.ammo = config.Magazine
    state.reserve = config.Reserve
    state.reloading = false
    return WeaponService.GetState(player)
end

function WeaponService.AddReserveAmmo(player,amount)
    local state=states[player]
    if not state or typeof(amount)~="number" then return false end
    state.reserve=math.min(999,state.reserve+math.max(0,math.floor(amount)))
    return true
end

function WeaponService.BeginReload(player)
    local state=states[player]
    if not state or state.reloading then return false end
    local config=WeaponService.GetEffectiveStats(player)
    if not config or state.ammo>=config.Magazine or state.reserve<=0 then return false end
    state.reloading=true
    local weaponId=state.weaponId
    task.delay(config.Reload,function()
        if states[player]~=state or state.weaponId~=weaponId then return end
        local currentConfig=WeaponService.GetEffectiveStats(player)
        local capacity=currentConfig and currentConfig.Magazine or config.Magazine
        local amount=math.min(capacity-state.ammo,state.reserve)
        state.ammo+=amount
        state.reserve-=amount
        state.reloading=false
    end)
    return true,config.Reload
end

function WeaponService.SetAttachment(player,attachmentId)
    local attachment=WeaponConfig.Attachments[attachmentId]
    local state=states[player]
    if not attachment or not state then return false end
    for slot,existingId in state.attachments do
        local existing=WeaponConfig.Attachments[existingId]
        if existing and existing.Slot==attachment.Slot then state.attachments[slot]=nil end
    end
    state.attachments[attachment.Slot]=attachmentId
    local config=WeaponService.GetEffectiveStats(player)
    if config and attachment.Magazine then state.ammo=math.min(state.ammo,config.Magazine) end
    return true
end

return WeaponService
