local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local RemoteService = {}

local function getOrCreate(className: string, name: string): Instance
    local folder = ReplicatedStorage:WaitForChild("Remotes")
    local existing = folder:FindFirstChild(name)

    if existing then
        assert(existing.ClassName == className, string.format(
            "Remote %s exists as %s, expected %s",
            name,
            existing.ClassName,
            className
        ))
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

    getBootstrap.OnServerInvoke = function(_player: Player)
        return {
            projectVersion = "0.1.0-foundation",
            protocolVersion = 1,
        }
    end

    -- No gameplay-changing client request handlers are registered yet.
    -- Future handlers must validate type, size, ownership, state, and rate limits.
    return {
        ClientRequest = clientRequest,
        ServerNotice = serverNotice,
        GetBootstrap = getBootstrap,
    }
end

return RemoteService
