local Players = game:GetService("Players")
local AnimationController = {}

local function prepareAnimator(character: Model)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if not humanoid or not humanoid:IsA("Humanoid") then
        return
    end
    character:SetAttribute("SwordmastersRigType", humanoid.RigType.Name)
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = humanoid
    end
end

function AnimationController.Initialize()
    local player = Players.LocalPlayer
    player.CharacterAdded:Connect(prepareAnimator)
    if player.Character then
        task.spawn(prepareAnimator, player.Character)
    end
end

return AnimationController
