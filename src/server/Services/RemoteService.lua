local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local RemoteService = {}
local REMOTE_CLASSES = {
    ClientRequest = "RemoteEvent",
    ServerNotice = "RemoteEvent",
    GetBootstrap = "RemoteFunction",
    SandboxRequest = "RemoteEvent",
    SandboxState = "RemoteEvent",
    WorldState = "RemoteEvent",
    CombatRequest = "RemoteEvent",
    CombatState = "RemoteEvent",
    MagicRequest = "RemoteEvent",
    MagicState = "RemoteEvent",
    ObjectRequest = "RemoteEvent",
    ObjectState = "RemoteEvent",
    MeleeRequest = "RemoteEvent",
    MeleeState = "RemoteEvent",
    PhysicsRequest = "RemoteEvent",
    PhysicsState = "RemoteEvent",
}

function RemoteService.Initialize()
    local folder = ReplicatedStorage:WaitForChild("Remotes")
    local remotes = {}

    for key, className in pairs(REMOTE_CLASSES) do
        local name = RemoteNames[key]
        assert(type(name) == "string", "Missing remote name: " .. key)

        local remote = folder:FindFirstChild(name)
        if remote then
            assert(remote.ClassName == className, string.format("%s must be a %s", name, className))
        else
            remote = Instance.new(className)
            remote.Name = name
            remote.Parent = folder
        end
        remotes[key] = remote
    end

    remotes.GetBootstrap.OnServerInvoke = function(_player: Player)
        return {
            projectName = "SWORDMASTERS",
            projectVersion = "0.1.0-alpha",
            maximumPlayers = 4,
            platform = GameConfig.Platform,
        }
    end

    return remotes
end

return RemoteService
