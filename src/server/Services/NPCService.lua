local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local MapConfig = require(ReplicatedStorage.Shared.Config.MapConfig)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)

local NPCService = {}
local random = Random.new(MapConfig.Seed + 731)
local MAX_SANDBOX_CIVILIANS_TOTAL = 12
local MAX_SANDBOX_CIVILIANS_PER_PLAYER = 4
local NPC_DEFINITIONS = {
    {Name = "Alden", Role = "Miller", Skin = Color3.fromRGB(224, 184, 143), Cloth = Color3.fromRGB(108, 75, 49)},
    {Name = "Mira", Role = "Herbalist", Skin = Color3.fromRGB(194, 145, 105), Cloth = Color3.fromRGB(91, 105, 67)},
    {Name = "Tomas", Role = "Carpenter", Skin = Color3.fromRGB(245, 214, 181), Cloth = Color3.fromRGB(91, 64, 52)},
    {Name = "Elowen", Role = "Baker", Skin = Color3.fromRGB(153, 105, 76), Cloth = Color3.fromRGB(125, 83, 74)},
    {Name = "Tarin", Role = "Traveler", Behavior = "Skittish", Skin = Color3.fromRGB(105, 72, 55), Cloth = Color3.fromRGB(91, 91, 112)},
}
local GREETINGS = {
    "The road is quiet today.",
    "The village square is the heart of our home.",
    "Take care near the river path.",
    "A warm hearth makes a good evening.",
    "The old stones have stories to tell.",
}

local ROLE_DIALOGUE = {
    Miller = {
        "The mill runs best when the river is steady.",
        "Fresh flour will be ready after the next grain delivery.",
        "The village baker keeps me busy from dawn until dusk.",
    },
    Herbalist = {
        "The meadow herbs are strongest in the morning.",
        "Please tread gently around the small garden beds.",
        "A quiet walk by the river is good for gathering plants.",
    },
    Carpenter = {
        "The village always needs a sturdy table or a repaired door.",
        "Good timber takes patience and careful work.",
        "I have been planning a new bench for the square.",
    },
    Baker = {
        "The ovens are warm and today's bread is nearly ready.",
        "The miller keeps me supplied with flour.",
        "The village smells best just after sunrise.",
    },
    Traveler = {
        "I have walked many roads, but this village is peaceful.",
        "The old fortress is worth seeing from a safe distance.",
        "I prefer the open road when the square gets crowded.",
    },
}

local function createDescription(definition): HumanoidDescription
    local description = Instance.new("HumanoidDescription")
    description.UseAvatarSettings = false
    description.HeadColor = definition.Skin
    description.TorsoColor = definition.Cloth
    description.LeftArmColor = definition.Cloth
    description.RightArmColor = definition.Cloth
    description.LeftLegColor = Color3.fromRGB(58, 55, 49)
    description.RightLegColor = Color3.fromRGB(58, 55, 49)
    description.Shirt = 0
    description.Pants = 0
    description.GraphicTShirt = 0
    return description
end

local function addNameplate(npc: Model, definition)
    local head = npc:FindFirstChild("Head")
    if not head or not head:IsA("BasePart") then return nil end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "VillageNameplate"
    billboard.Adornee = head
    billboard.Size = UDim2.fromOffset(190, 42)
    billboard.StudsOffset = Vector3.new(0, 2.6, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 65
    billboard.Parent = head

    local label = Instance.new("TextLabel")
    label.Name = "NameAndRole"
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = definition.Name .. "  •  " .. definition.Role
    label.TextColor3 = Color3.fromRGB(245, 232, 205)
    label.TextStrokeColor3 = Color3.fromRGB(35, 29, 22)
    label.TextStrokeTransparency = 0.25
    label.TextSize = 14
    label.Font = Enum.Font.GothamSemibold
    label.Parent = billboard
    return label
end

local function addConversation(npc: Model, definition, nameplate: TextLabel?)
    local root = npc:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then return end

    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "TalkToVillager"
    prompt.ActionText = "Talk"
    prompt.ObjectText = definition.Name
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 9
    prompt.RequiresLineOfSight = true
    prompt.Parent = root

    local talking = false
    prompt.Triggered:Connect(function(player: Player)
        local character = player.Character
        local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
        if not playerRoot or not playerRoot:IsA("BasePart") then return end
        if (playerRoot.Position - root.Position).Magnitude > 11 then return end
        if talking or not nameplate or not nameplate.Parent then return end
        talking = true
        local roleLines = ROLE_DIALOGUE[definition.Role]
        local lines = roleLines or GREETINGS
        nameplate.Text = lines[random:NextInteger(1, #lines)]
        task.delay(3.5, function()
            if nameplate and nameplate.Parent then
                nameplate.Text = definition.Name .. "  •  " .. definition.Role
            end
            talking = false
        end)
    end)
end

local function findNearbyVillageSeat(root: BasePart): Seat?
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local buildings = world and world:FindFirstChild("Buildings")
    if not buildings then return nil end

    local nearest: Seat? = nil
    local nearestDistance = 52
    for _, descendant in ipairs(buildings:GetDescendants()) do
        if descendant:IsA("Seat")
            and descendant:GetAttribute("SwordmastersUsableSeat") == true
            and string.find(descendant.Name, "VillageSquareBench") == 1
            and descendant.Occupant == nil then
            local distance = (descendant.Position - root.Position).Magnitude
            if distance < nearestDistance then
                nearest = descendant
                nearestDistance = distance
            end
        end
    end
    return nearest
end

local function trySitAtVillageSeat(npc: Model, humanoid: Humanoid, root: BasePart, center: Vector3)
    local seat = findNearbyVillageSeat(root)
    if not seat or not seat.Parent then return end

    local path = PathfindingService:CreatePath({
        AgentRadius = 2,
        AgentHeight = 5,
        AgentCanJump = true,
        WaypointSpacing = 6,
    })
    local computed = pcall(function()
        path:ComputeAsync(root.Position, Vector3.new(seat.Position.X, center.Y + 2, seat.Position.Z))
    end)
    if not computed or path.Status ~= Enum.PathStatus.Success then return end

    for _, waypoint in ipairs(path:GetWaypoints()) do
        if not npc.Parent or humanoid.Health <= 0 or not seat.Parent or seat.Occupant ~= nil then return end
        if waypoint.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
        humanoid:MoveTo(waypoint.Position)
        local reached = humanoid.MoveToFinished:Wait()
        if not reached then return end
    end

    if npc.Parent and humanoid.Health > 0 and seat.Parent and seat.Occupant == nil
        and (root.Position - seat.Position).Magnitude <= 8 then
        seat:Sit(humanoid)
        task.wait(random:NextNumber(4, 8))
        if npc.Parent and humanoid.Health > 0 then
            humanoid.Sit = false
        end
    end
end

local function wander(npc: Model, center: Vector3, definition)
    local behavior = definition.Behavior
    local humanoid = npc:FindFirstChildOfClass("Humanoid")
    local root = npc:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root or not root:IsA("BasePart") then return end

    task.spawn(function()
        while npc.Parent and humanoid.Health > 0 do
            local fleeingFrom: BasePart? = nil
            local nearestDistance = 24
            if behavior == "Skittish" then
                for _, player in ipairs(Players:GetPlayers()) do
                    local character = player.Character
                    local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
                    if playerRoot and playerRoot:IsA("BasePart") then
                        local distance = (Vector3.new(playerRoot.Position.X, root.Position.Y, playerRoot.Position.Z) - root.Position).Magnitude
                        if distance < nearestDistance then
                            nearestDistance = distance
                            fleeingFrom = playerRoot
                        end
                    end
                end
            end

            local target: Vector3
            local daylight = Workspace:GetAttribute("SwordmastersDaylight")
            local isNight = type(daylight) == "number" and daylight < 0.18
            if behavior ~= "Skittish" and isNight and not fleeingFrom then
                -- Civilians gather around the village square after dark instead of working at their stalls.
                local side = random:NextInteger(0, 1) == 0 and -1 or 1
                target = Vector3.new(
                    center.X + random:NextNumber(-5, 5),
                    center.Y + 2,
                    center.Z + side * random:NextNumber(18, 25)
                )
                npc:SetAttribute("SwordmastersNPCSchedule", "RestingAtVillageSquare")
                humanoid.WalkSpeed = 6
            elseif behavior ~= "Skittish" and not fleeingFrom then
                local workSpots = {
                    Miller = Vector3.new(-27, 2, -8),
                    Herbalist = Vector3.new(27, 2, -8),
                    Carpenter = Vector3.new(-27, 2, 8),
                    Baker = Vector3.new(27, 2, 8),
                }
                local station = workSpots[definition.Role]
                if station then
                    target = center + station + Vector3.new(random:NextNumber(-3, 3), 0, random:NextNumber(-2, 2))
                    npc:SetAttribute("SwordmastersNPCSchedule", "WorkingAtMarket")
                else
                    local angle = random:NextNumber(0, math.pi * 2)
                    local radius = random:NextNumber(8, 28)
                    target = Vector3.new(
                        center.X + math.cos(angle) * radius,
                        center.Y + 2,
                        center.Z + math.sin(angle) * radius
                    )
                    npc:SetAttribute("SwordmastersNPCSchedule", "Wandering")
                end
                humanoid.WalkSpeed = 7
            elseif fleeingFrom then
                local away = Vector3.new(root.Position.X - fleeingFrom.Position.X, 0, root.Position.Z - fleeingFrom.Position.Z)
                if away.Magnitude < 0.1 then
                    local angle = random:NextNumber(0, math.pi * 2)
                    away = Vector3.new(math.cos(angle), 0, math.sin(angle))
                end
                local fleeTarget = root.Position + away.Unit * 24
                target = Vector3.new(
                    math.clamp(fleeTarget.X, center.X - 34, center.X + 34),
                    center.Y + 2,
                    math.clamp(fleeTarget.Z, center.Z - 34, center.Z + 34)
                )
                humanoid.WalkSpeed = 10
            else
                local angle = random:NextNumber(0, math.pi * 2)
                local radius = random:NextNumber(8, 28)
                target = Vector3.new(
                    center.X + math.cos(angle) * radius,
                    center.Y + 2,
                    center.Z + math.sin(angle) * radius
                )
                npc:SetAttribute("SwordmastersNPCSchedule", "SkittishWandering")
                humanoid.WalkSpeed = 7
            end

            local path = PathfindingService:CreatePath({
                AgentRadius = 2,
                AgentHeight = 5,
                AgentCanJump = true,
                WaypointSpacing = 7,
            })
            local computed = pcall(function()
                path:ComputeAsync(root.Position, target)
            end)

            if computed and path.Status == Enum.PathStatus.Success then
                for _, waypoint in ipairs(path:GetWaypoints()) do
                    if not npc.Parent or humanoid.Health <= 0 then break end
                    if waypoint.Action == Enum.PathWaypointAction.Jump then
                        humanoid.Jump = true
                    end
                    humanoid:MoveTo(waypoint.Position)
                    local reached = humanoid.MoveToFinished:Wait()
                    if not reached then break end
                end
            else
                humanoid:MoveTo(target)
                task.wait(2.5)
            end
            task.wait(isNight and 5 or random:NextNumber(2.5, 5))
            if behavior ~= "Skittish" and random:NextNumber() < (isNight and 0.65 or 0.12) then
                trySitAtVillageSeat(npc, humanoid, root, center)
            end
        end
    end)
end

local function addClothOverlay(npc: Model, bodyPartName: string, overlayName: string, size: Vector3, color: Color3, offset: CFrame?)
    local bodyPart = npc:FindFirstChild(bodyPartName)
    if not bodyPart or not bodyPart:IsA("BasePart") then return end

    local overlay = Instance.new("Part")
    overlay.Name = overlayName
    overlay.Size = size
    overlay.CFrame = bodyPart.CFrame * (offset or CFrame.new())
    overlay.Material = Enum.Material.Fabric
    overlay.Color = color
    overlay.Anchored = false
    overlay.Massless = true
    overlay.CanCollide = false
    overlay.CanTouch = false
    overlay.CanQuery = false
    overlay.CastShadow = false
    overlay.Parent = npc

    local weld = Instance.new("WeldConstraint")
    weld.Name = overlayName .. "Weld"
    weld.Part0 = bodyPart
    weld.Part1 = overlay
    weld.Parent = overlay
end

local function applyCivilianClothes(npc: Model, definition)
    local torso = npc:FindFirstChild("Torso")
    local leftArm = npc:FindFirstChild("Left Arm")
    local rightArm = npc:FindFirstChild("Right Arm")
    local leftLeg = npc:FindFirstChild("Left Leg")
    local rightLeg = npc:FindFirstChild("Right Leg")
    if not torso or not torso:IsA("BasePart") then return end

    addClothOverlay(npc, "Torso", "VillagerTunic",
        Vector3.new(torso.Size.X * 1.045, torso.Size.Y * 1.045, torso.Size.Z * 1.06), definition.Cloth)
    if leftArm and leftArm:IsA("BasePart") then
        addClothOverlay(npc, "Left Arm", "VillagerLeftSleeve", leftArm.Size * 1.05, definition.Cloth)
    end
    if rightArm and rightArm:IsA("BasePart") then
        addClothOverlay(npc, "Right Arm", "VillagerRightSleeve", rightArm.Size * 1.05, definition.Cloth)
    end
    if leftLeg and leftLeg:IsA("BasePart") then
        addClothOverlay(npc, "Left Leg", "VillagerLeftTrousers", leftLeg.Size * 1.04, Color3.fromRGB(58, 55, 49))
    end
    if rightLeg and rightLeg:IsA("BasePart") then
        addClothOverlay(npc, "Right Leg", "VillagerRightTrousers", rightLeg.Size * 1.04, Color3.fromRGB(58, 55, 49))
    end
    addClothOverlay(npc, "Torso", "VillagerApron",
        Vector3.new(0.9, 1.25, 0.06), Color3.fromRGB(177, 157, 121),
        CFrame.new(0, -0.12, -(torso.Size.Z * 0.5 + 0.035)))
end

local function applyCivilianAnimations(npc: Model, humanoid: Humanoid)
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = humanoid
    end

    local function loadTrack(name: string, assetId: string, priority: EnumItem, looped: boolean)
        local animation = Instance.new("Animation")
        animation.Name = "Civilian" .. name
        animation.AnimationId = assetId
        animation.Parent = animator
        local ok, track = pcall(function()
            return animator:LoadAnimation(animation)
        end)
        if not ok or not track then
            animation:Destroy()
            return nil
        end
        track.Priority = priority
        track.Looped = looped
        return track
    end

    local idleTrack = loadTrack("Idle", "rbxassetid://180435571", Enum.AnimationPriority.Idle, true)
    local walkTrack = loadTrack("Walk", "rbxassetid://180426354", Enum.AnimationPriority.Movement, true)
    local sitTrack = loadTrack("Sit", "rbxassetid://178130996", Enum.AnimationPriority.Action, true)
    local jumpTrack = loadTrack("Jump", "rbxassetid://125750702", Enum.AnimationPriority.Action, false)

    local function stopTrack(track: AnimationTrack?)
        if track and track.IsPlaying then
            track:Stop(0.18)
        end
    end

    local function playIdle()
        stopTrack(walkTrack)
        stopTrack(sitTrack)
        if idleTrack and not idleTrack.IsPlaying then
            idleTrack:Play(0.2)
        end
    end

    humanoid.Running:Connect(function(speed)
        if humanoid.Health <= 0 or humanoid.Sit then return end
        if speed > 0.65 then
            stopTrack(idleTrack)
            if walkTrack then
                if not walkTrack.IsPlaying then walkTrack:Play(0.18) end
                walkTrack:AdjustSpeed(math.clamp(speed / 7, 0.75, 1.4))
            end
        else
            playIdle()
        end
    end)

    humanoid.Seated:Connect(function(active)
        if active then
            stopTrack(idleTrack)
            stopTrack(walkTrack)
            if sitTrack and not sitTrack.IsPlaying then sitTrack:Play(0.2) end
        else
            playIdle()
        end
    end)

    humanoid.Jumping:Connect(function(active)
        if active and jumpTrack then
            jumpTrack:Play(0.08)
        end
    end)

    humanoid.Died:Connect(function()
        stopTrack(idleTrack)
        stopTrack(walkTrack)
        stopTrack(sitTrack)
        stopTrack(jumpTrack)
    end)

    npc:SetAttribute("SwordmastersAnimationsReady", idleTrack ~= nil and walkTrack ~= nil)
    playIdle()
end

local function spawnCivilian(folder: Folder, definition, center: Vector3, index: number, ownerUserId: number?, requestedPosition: Vector3?)
    local description = createDescription(definition)
    local success, npcOrError = pcall(function()
        return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R6)
    end)
    description:Destroy()
    if not success or not npcOrError or not npcOrError:IsA("Model") then
        warn("[SWORDMASTERS] Could not create R6 village civilian " .. definition.Name .. ": " .. tostring(npcOrError))
        return nil
    end

    local npc = npcOrError
    npc.Name = "VillageCivilian_" .. definition.Name
    npc:SetAttribute("SwordmastersNPCType", "Civilian")
    npc:SetAttribute("SwordmastersNPCJob", definition.Role)
    npc:SetAttribute("SwordmastersNPCBehavior", definition.Behavior or "Wander")
    npc:SetAttribute("SwordmastersRigType", "R6")
    npc:SetAttribute("SwordmastersNPCSource", ownerUserId and "Sandbox" or "World")
    npc:SetAttribute("SwordmastersNPCOwnerUserId", ownerUserId)

    local humanoid = npc:FindFirstChildOfClass("Humanoid")
    local root = npc:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root or not root:IsA("BasePart") then
        npc:Destroy()
        warn("[SWORDMASTERS] Generated civilian did not contain the required R6 rig.")
        return nil
    end

    humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    humanoid.WalkSpeed = 7
    humanoid.UseJumpPower = true
    humanoid.JumpPower = 32
    humanoid.AutoRotate = true
    humanoid.BreakJointsOnDeath = false

    local offsets = {
        Vector3.new(-12, 0, -10),
        Vector3.new(12, 0, -10),
        Vector3.new(-12, 0, 10),
        Vector3.new(12, 0, 10),
        Vector3.new(0, 0, 26),
    }
    local spawnPosition = requestedPosition or (center + offsets[index])
    npc:PivotTo(CFrame.new(spawnPosition.X, spawnPosition.Y + 3, spawnPosition.Z))
    npc.Parent = folder
    applyCivilianClothes(npc, definition)
    root:SetNetworkOwner(nil)
    applyCivilianAnimations(npc, humanoid)

    local nameplate = addNameplate(npc, definition)
    addConversation(npc, definition, nameplate)
    wander(npc, center, definition)

    humanoid.Died:Connect(function()
        task.delay(8, function()
            if npc.Parent then npc:Destroy() end
            local ownerStillPresent = ownerUserId == nil or Players:GetPlayerByUserId(ownerUserId) ~= nil
            if folder.Parent and ownerStillPresent then
                spawnCivilian(folder, definition, center, index, ownerUserId, requestedPosition)
                Workspace:SetAttribute("SwordmastersVillageCivilianCount", #folder:GetChildren())
            end
        end)
    end)
    return npc
end

function NPCService.SpawnSandboxCivilian(player: Player, kind: string): (boolean, string)
    if not GameConfig.Sandbox.AllowNPCSpawning then
        return false, "Civilian spawning is disabled."
    end
    if kind ~= "Villager" and kind ~= "Traveler" then
        return false, "That peaceful NPC type is not available."
    end

    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local folder = world and world:FindFirstChild("NPCs")
    local center = Workspace:GetAttribute("SwordmastersVillageCenter")
    if not folder or not folder:IsA("Folder") or typeof(center) ~= "Vector3" then
        return false, "The village NPC area is not ready."
    end

    local totalOwned = 0
    local playerOwned = 0
    for _, npc in ipairs(folder:GetChildren()) do
        if npc:IsA("Model") and npc:GetAttribute("SwordmastersNPCSource") == "Sandbox" then
            totalOwned += 1
            if npc:GetAttribute("SwordmastersNPCOwnerUserId") == player.UserId then
                playerOwned += 1
            end
        end
    end
    if playerOwned >= MAX_SANDBOX_CIVILIANS_PER_PLAYER then
        return false, "You have reached your peaceful NPC limit."
    end
    if totalOwned >= MAX_SANDBOX_CIVILIANS_TOTAL then
        return false, "The world's peaceful NPC limit has been reached."
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
        return false, "Your character is not ready to spawn a villager."
    end

    local target = root.Position + root.CFrame.LookVector * 12
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local spawnedObjects = world:FindFirstChild("SpawnedObjects")
    local excluded = {character, folder}
    if spawnedObjects then table.insert(excluded, spawnedObjects) end
    params.FilterDescendantsInstances = excluded
    local result = Workspace:Raycast(target + Vector3.new(0, 18, 0), Vector3.new(0, -70, 0), params)
    if not result or result.Material == Enum.Material.Water or result.Normal.Y < 0.65 then
        return false, "There is no safe, level ground in front of you."
    end

    local definition = kind == "Traveler" and NPC_DEFINITIONS[5]
        or NPC_DEFINITIONS[random:NextInteger(1, 4)]
    local spawned = spawnCivilian(folder, definition, center, 1, player.UserId, result.Position)
    if not spawned then
        return false, "The peaceful NPC could not be created."
    end
    Workspace:SetAttribute("SwordmastersVillageCivilianCount", #folder:GetChildren())
    return true, definition.Name .. " joined the world."
end

function NPCService.GetSandboxCount(player: Player): (number, number, number, number)
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    local folder = world and world:FindFirstChild("NPCs")
    local playerOwned = 0
    local totalOwned = 0
    if folder then
        for _, npc in ipairs(folder:GetChildren()) do
            if npc:IsA("Model") and npc:GetAttribute("SwordmastersNPCSource") == "Sandbox" then
                totalOwned += 1
                if npc:GetAttribute("SwordmastersNPCOwnerUserId") == player.UserId then
                    playerOwned += 1
                end
            end
        end
    end
    return playerOwned, totalOwned, MAX_SANDBOX_CIVILIANS_PER_PLAYER, MAX_SANDBOX_CIVILIANS_TOTAL
end

function NPCService.Initialize()
    if not GameConfig.Sandbox.AllowNPCSpawning then
        Workspace:SetAttribute("SwordmastersVillageCivilianCount", 0)
        return
    end
    local world = Workspace:WaitForChild("SWORDMASTERS_World")
    local folder = world:WaitForChild("NPCs")
    local center = Workspace:GetAttribute("SwordmastersVillageCenter")
    if typeof(center) ~= "Vector3" then
        warn("[SWORDMASTERS] Village center is unavailable; civilian NPCs were not spawned.")
        return
    end

    for index, definition in ipairs(NPC_DEFINITIONS) do
        spawnCivilian(folder, definition, center, index)
    end
    Players.PlayerRemoving:Connect(function(player)
        for _, npc in ipairs(folder:GetChildren()) do
            if npc:IsA("Model") and npc:GetAttribute("SwordmastersNPCOwnerUserId") == player.UserId then
                npc:Destroy()
            end
        end
        Workspace:SetAttribute("SwordmastersVillageCivilianCount", #folder:GetChildren())
    end)
    Workspace:SetAttribute("SwordmastersVillageCivilianCount", #folder:GetChildren())
end

return NPCService
