local Players = game:GetService("Players")

local AnimationController = {}
local player = Players.LocalPlayer
local loadedTracks: {AnimationTrack} = {}

function AnimationController.Load(character: Model, animationIds: {string}): {AnimationTrack}
    AnimationController.Clear()

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return loadedTracks
    end

    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = humanoid
    end

    for _, assetId in animationIds do
        if typeof(assetId) == "string" and assetId:match("^rbxassetid://%d+$") then
            local animation = Instance.new("Animation")
            animation.AnimationId = assetId
            local ok, trackOrError = pcall(function()
                return animator:LoadAnimation(animation)
            end)
            animation:Destroy()

            if ok and trackOrError then
                table.insert(loadedTracks, trackOrError)
            else
                warn("[OperationModernWarfare] Animation failed to load:", trackOrError)
            end
        end
    end

    return loadedTracks
end

function AnimationController.Clear()
    for _, track in loadedTracks do
        pcall(function()
            track:Stop(0.1)
            track:Destroy()
        end)
    end
    table.clear(loadedTracks)
end

function AnimationController.Initialize()
    player.CharacterRemoving:Connect(AnimationController.Clear)
end

return AnimationController
