local Players = game:GetService("Players")
local AnimationController = {}
local player = Players.LocalPlayer
local loadedTracks: {AnimationTrack} = {}
local tracksByName: {[string]: AnimationTrack} = {}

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

function AnimationController.Register(name: string, track: AnimationTrack)
    if tracksByName[name] then
        tracksByName[name]:Stop(0.1)
        tracksByName[name]:Destroy()
    end
    tracksByName[name] = track
    table.insert(loadedTracks, track)
end

function AnimationController.Play(name: string, fadeTime: number?, weight: number?, speed: number?)
    local track = tracksByName[name]
    if not track then
        return false
    end
    track:Play(fadeTime or 0.12, weight or 1, speed or 1)
    return true
end

function AnimationController.Stop(name: string, fadeTime: number?)
    local track = tracksByName[name]
    if track and track.IsPlaying then
        track:Stop(fadeTime or 0.12)
    end
end

function AnimationController.Clear()
    for _, track in loadedTracks do
        pcall(function()
            track:Stop(0.1)
            track:Destroy()
        end)
    end
    table.clear(loadedTracks)
    table.clear(tracksByName)
end

function AnimationController.Initialize()
    player.CharacterRemoving:Connect(AnimationController.Clear)
end
return AnimationController
