local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local RemoteService = {}

local function getOrCreate(className: string, name: string): Instance
    local folder = ReplicatedStorage:WaitForChild("Remotes")
    local existing = folder:FindFirstChild(name)
    if existing then
        assert(existing.ClassName == className, string.format("Remote %s exists as %s, expected %s", name, existing.ClassName, className))
        return existing
    end
    local remote = Instance.new(className)
    remote.Name = name
    remote.Parent = folder
    return remote
end

function RemoteService.Initialize()
    local clientRequest = getOrCreate("RemoteEvent", RemoteNames.ClientRequest)
    local serverNotice = getOrCreate("RemoteEvent", RemoteNames.ServerNotice)
    local getBootstrap = getOrCreate("RemoteFunction", RemoteNames.GetBootstrap)
    getOrCreate("RemoteEvent", RemoteNames.WeaponRequest)
    getOrCreate("RemoteEvent", RemoteNames.WeaponState)
    getOrCreate("RemoteEvent", RemoteNames.PlayerSystemsRequest)
    getOrCreate("RemoteEvent", RemoteNames.PlayerSystemsState)
    getOrCreate("RemoteEvent", RemoteNames.AICommandRequest)
    getOrCreate("RemoteEvent", RemoteNames.VehicleRequest)
    getOrCreate("RemoteEvent", RemoteNames.MatchState)
    getOrCreate("RemoteEvent", RemoteNames.EnvironmentState)
    getBootstrap.OnServerInvoke = function(_player: Player)
        return {projectVersion="0.4.0-player-systems", protocolVersion=3}
    end
    return {ClientRequest=clientRequest,ServerNotice=serverNotice,GetBootstrap=getBootstrap}
end

return RemoteService
