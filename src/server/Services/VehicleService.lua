local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PathfindingService = game:GetService("PathfindingService")

local VehicleConfig = require(ReplicatedStorage.Shared.Config.VehicleConfig)
local Logger = require(ReplicatedStorage.Shared.Util.Logger)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local VehicleService = {}
local vehicles = {}
local vehicleFolder
local heartbeatConnection
local nextVehicleId = 0

local function addWeld(root, part)
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = root
    weld.Part1 = part
    weld.Parent = root
end

local function addPart(model, root, name, size, offset, color, material, shape, orientation)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.CFrame = root.CFrame * CFrame.new(offset) * (orientation or CFrame.new())
    part.Color = color
    part.Material = material or Enum.Material.Metal
    part.Anchored = false
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = true
    part.Massless = true
    if shape then part.Shape = shape end
    local damageMultipliers = {Windshield = 1.6, EngineHood = 1.25, LowerHull = 0.85, Cabin = 0.95, Wheel = 1.2, TankTurret = 0.8, MainCannon = 0.7}
    part:SetAttribute("VehicleDamageMultiplier", damageMultipliers[name] or 1)
    part.Parent = model
    addWeld(root, part)
    return part
end

local function createVehicle(typeId, team, spawnCFrame)
    local definition = VehicleConfig.Types[typeId]
    if not definition then return nil end
    nextVehicleId += 1

    local model = Instance.new("Model")
    model.Name = string.format("%s_%s_%03d", team, typeId, nextVehicleId)
    model:SetAttribute("OMW_Vehicle", true)
    model:SetAttribute("VehicleId", "OMW_Vehicle_" .. nextVehicleId)
    model:SetAttribute("VehicleType", typeId)
    model:SetAttribute("Team", team)
    model:SetAttribute("VehicleHealth", definition.Health)
    model:SetAttribute("VehicleMaxHealth", definition.Health)
    model:SetAttribute("VehicleDestroyed", false)
    model:SetAttribute("VehicleOperational", true)
    model:SetAttribute("VehicleClass", definition.Kind)
    model:SetAttribute("VehicleSeatCapacity", definition.Seats)
    model:SetAttribute("OccupiedSeats", 0)
    model:SetAttribute("VehicleSpeed", 0)
    model:SetAttribute("VehicleSpawnTeam", team)

    local root = Instance.new("Part")
    root.Name = "VehicleRoot"
    root.Size = definition.BodySize
    root.CFrame = spawnCFrame
    root.Color = definition.Color
    root.Material = Enum.Material.Metal
    root.Anchored = false
    root.CanCollide = true
    root.CanTouch = true
    root.CanQuery = true
    root:SetAttribute("VehicleDamageMultiplier", 1)
    root.Parent = model
    model.PrimaryPart = root

    addPart(model, root, "LowerHull", Vector3.new(definition.BodySize.X * 0.96, definition.BodySize.Y * 0.48, definition.BodySize.Z * 0.92), Vector3.new(0, -0.42, 0), definition.Color, Enum.Material.Metal)
    addPart(model, root, "EngineHood", Vector3.new(definition.BodySize.X * 0.9, definition.BodySize.Y * 0.42, definition.BodySize.Z * 0.34), Vector3.new(0, 0.82, -definition.BodySize.Z * 0.29), definition.Color, Enum.Material.Metal)
    addPart(model, root, "Cabin", Vector3.new(definition.BodySize.X * 0.78, definition.BodySize.Y * 0.8, definition.BodySize.Z * 0.4), Vector3.new(0, 1.18, definition.BodySize.Z * 0.12), Color3.fromRGB(44, 54, 56), Enum.Material.Metal)
    local windshield = addPart(model, root, "Windshield", Vector3.new(definition.BodySize.X * 0.72, definition.BodySize.Y * 0.38, 0.18), Vector3.new(0, 1.42, -definition.BodySize.Z * 0.08), Color3.fromRGB(80, 117, 132), Enum.Material.Glass)
    windshield.Transparency = 0.28
    local function addVisual(name, size, offset, color, material, shape, orientation)
        local part = addPart(model, root, name, size, offset, color, material, shape, orientation)
        part.CanQuery = false
        part.CanTouch = false
        return part
    end
    local frontZ = -definition.BodySize.Z * 0.52
    local rearZ = definition.BodySize.Z * 0.52
    local grille = addVisual("FrontGrille", Vector3.new(definition.BodySize.X * 0.42, 0.62, 0.14),
        Vector3.new(0, 0.22, frontZ), Color3.fromRGB(24, 30, 29), Enum.Material.Metal)
    for grilleIndex = 1, 5 do
        addVisual("GrilleSlat", Vector3.new(0.07, 0.48, 0.08),
            Vector3.new((grilleIndex - 3) * 0.48, 0.22, frontZ - 0.08), Color3.fromRGB(91, 101, 93), Enum.Material.Metal)
    end
    for side = -1, 1, 2 do
        local headlamp = addVisual("Headlamp", Vector3.new(0.85, 0.62, 0.18),
            Vector3.new(side * definition.BodySize.X * 0.36, 0.58, frontZ - 0.08), Color3.fromRGB(236, 220, 166), Enum.Material.Neon)
        local headGlow = Instance.new("PointLight")
        headGlow.Name = "HeadlampGlow"
        headGlow.Color = Color3.fromRGB(255, 231, 180)
        headGlow.Range = 22
        headGlow.Brightness = 0.7
        headGlow.Shadows = false
        headGlow.Parent = headlamp
        local tailLamp = addVisual("TailLamp", Vector3.new(0.72, 0.5, 0.16),
            Vector3.new(side * definition.BodySize.X * 0.36, 0.42, rearZ + 0.08), Color3.fromRGB(148, 38, 31), Enum.Material.Neon)
        local sideWindow = addVisual("SideWindow", Vector3.new(0.12, 0.92, definition.BodySize.Z * 0.28),
            Vector3.new(side * definition.BodySize.X * 0.405, 1.35, 0), Color3.fromRGB(71, 106, 119), Enum.Material.Glass)
        sideWindow.Transparency = 0.38
        addVisual("DoorHandle", Vector3.new(0.12, 0.1, 0.62),
            Vector3.new(side * definition.BodySize.X * 0.43, 0.92, -0.15), Color3.fromRGB(25, 30, 29), Enum.Material.Metal)
        addVisual("FactionDoorMark", Vector3.new(0.1, 0.52, 0.72),
            Vector3.new(side * (definition.BodySize.X * 0.43 + 0.04), 0.22, 0.35), team == "Friendly" and Color3.fromRGB(66, 137, 194) or Color3.fromRGB(177, 74, 57), Enum.Material.SmoothPlastic)
    end
    addVisual("RoofAntenna", Vector3.new(0.07, 2.2, 0.07),
        Vector3.new(definition.BodySize.X * 0.34, definition.BodySize.Y + 1.1, definition.BodySize.Z * 0.22), Color3.fromRGB(25, 31, 29), Enum.Material.Metal, Enum.PartType.Cylinder)
    addVisual("WindshieldWiperL", Vector3.new(0.08, 0.08, definition.BodySize.X * 0.28),
        Vector3.new(-definition.BodySize.X * 0.16, 1.12, -definition.BodySize.Z * 0.32), Color3.fromRGB(24, 28, 28), Enum.Material.Metal)
    addVisual("WindshieldWiperR", Vector3.new(0.08, 0.08, definition.BodySize.X * 0.28),
        Vector3.new(definition.BodySize.X * 0.16, 1.12, -definition.BodySize.Z * 0.32), Color3.fromRGB(24, 28, 28), Enum.Material.Metal)
    local turretMotor
    local rotorMotor
    if typeId == "Tank" then
        local turret = addPart(model, root, "TankTurret", Vector3.new(7, 3, 8), Vector3.new(0, 2.9, 0.5), Color3.fromRGB(59, 70, 52), Enum.Material.Metal, Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.pi / 2))
        for _, joint in root:GetChildren() do
            if joint:IsA("WeldConstraint") and joint.Part1 == turret then joint:Destroy() end
        end
        turretMotor = Instance.new("Motor6D")
        turretMotor.Name = "TankTurretMotor"
        turretMotor.Part0 = root
        turretMotor.Part1 = turret
        turretMotor.C0 = CFrame.new(0, 2.9, 0.5) * CFrame.Angles(0, 0, math.pi / 2)
        turretMotor.Parent = root
        addPart(model, turret, "MainCannon", Vector3.new(1.2, 1.2, 9), Vector3.new(0, 0, -7.5), Color3.fromRGB(48, 55, 45), Enum.Material.Metal, Enum.PartType.Cylinder, CFrame.Angles(0, math.pi / 2, 0))
    elseif typeId == "APC" then
        addPart(model, root, "ArmoredRoof", Vector3.new(definition.BodySize.X * 0.9, 1.1, definition.BodySize.Z * 0.7), Vector3.new(0, 2.1, 0.6), Color3.fromRGB(57, 68, 55), Enum.Material.Metal)
        addPart(model, root, "RearRamp", Vector3.new(definition.BodySize.X * 0.72, 2.7, 0.3), Vector3.new(0, 0.1, definition.BodySize.Z * 0.48), Color3.fromRGB(48, 57, 48), Enum.Material.Metal)
    elseif typeId == "Truck" then
        addPart(model, root, "CargoBed", Vector3.new(definition.BodySize.X * 0.78, 0.45, definition.BodySize.Z * 0.48), Vector3.new(0, 0.95, definition.BodySize.Z * 0.25), Color3.fromRGB(49, 58, 48), Enum.Material.Metal)
        for _, side in {-1, 1} do
            addPart(model, root, "CargoRail", Vector3.new(0.35, 1.5, definition.BodySize.Z * 0.42), Vector3.new(side * definition.BodySize.X * 0.47, 1.8, definition.BodySize.Z * 0.25), Color3.fromRGB(54, 65, 52), Enum.Material.Metal)
            addPart(model, root, "SideMirror", Vector3.new(0.18, 0.8, 0.8), Vector3.new(side * definition.BodySize.X * 0.5, 1.8, -definition.BodySize.Z * 0.27), Color3.fromRGB(35, 39, 39), Enum.Material.Metal)
        end
        addPart(model, root, "FrontBumper", Vector3.new(definition.BodySize.X * 0.94, 0.55, 0.65), Vector3.new(0, -0.25, -definition.BodySize.Z * 0.52), Color3.fromRGB(38, 43, 40), Enum.Material.Metal)
    elseif typeId == "Helicopter" then
        addVisual("LandingSkidL", Vector3.new(0.28, 0.28, 16), Vector3.new(-4.1, -2.15, 0.1), Color3.fromRGB(39, 46, 42), Enum.Material.Metal, Enum.PartType.Cylinder, CFrame.Angles(0, math.pi / 2, 0))
        addVisual("LandingSkidR", Vector3.new(0.28, 0.28, 16), Vector3.new(4.1, -2.15, 0.1), Color3.fromRGB(39, 46, 42), Enum.Material.Metal, Enum.PartType.Cylinder, CFrame.Angles(0, math.pi / 2, 0))
        for _, side in {-1, 1} do
            addVisual("SkidSupport", Vector3.new(0.22, 2.2, 0.22), Vector3.new(side * 3.7, -1.15, -4), Color3.fromRGB(39, 46, 42), Enum.Material.Metal)
            addVisual("SkidSupport", Vector3.new(0.22, 2.2, 0.22), Vector3.new(side * 3.7, -1.15, 4), Color3.fromRGB(39, 46, 42), Enum.Material.Metal)
        end
        addPart(model, root, "TailBoom", Vector3.new(1.1, 1.1, 13), Vector3.new(0, 0.5, definition.BodySize.Z * 0.68), Color3.fromRGB(54, 65, 55), Enum.Material.Metal)
        addPart(model, root, "TailFin", Vector3.new(0.45, 4, 2), Vector3.new(0, 2, definition.BodySize.Z * 1.18), Color3.fromRGB(54, 65, 55), Enum.Material.Metal)
        addPart(model, root, "RotorMast", Vector3.new(0.8, 2.2, 0.8), Vector3.new(0, 3.1, 0), Color3.fromRGB(45, 50, 48), Enum.Material.Metal)
        local rotorHub = addPart(model, root, "MainRotorHub", Vector3.new(1.4, 0.6, 1.4), Vector3.new(0, 4.2, 0), Color3.fromRGB(35, 40, 38), Enum.Material.Metal, Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.pi / 2))
        addPart(model, rotorHub, "MainRotorBladeA", Vector3.new(1.2, 0.2, 25), Vector3.zero, Color3.fromRGB(35, 40, 38), Enum.Material.Metal)
        addPart(model, rotorHub, "MainRotorBladeB", Vector3.new(25, 0.2, 1.2), Vector3.zero, Color3.fromRGB(35, 40, 38), Enum.Material.Metal)
        for _, joint in root:GetChildren() do
            if joint:IsA("WeldConstraint") and joint.Part1 == rotorHub then joint:Destroy() end
        end
        rotorMotor = Instance.new("Motor6D")
        rotorMotor.Name = "MainRotorMotor"
        rotorMotor.Part0 = root
        rotorMotor.Part1 = rotorHub
        rotorMotor.C0 = CFrame.new(0, 4.2, 0)
        rotorMotor.Parent = root
    elseif typeId == "Jeep" then
        for _, side in {-1, 1} do
            addPart(model, root, "RollBar", Vector3.new(0.35, 2.5, 0.35), Vector3.new(side * definition.BodySize.X * 0.4, 2, definition.BodySize.Z * 0.12), Color3.fromRGB(48, 57, 48), Enum.Material.Metal)
            local headlight = addPart(model, root, "Headlight", Vector3.new(1.1, 0.7, 0.25), Vector3.new(side * definition.BodySize.X * 0.34, 0.55, -definition.BodySize.Z * 0.51), Color3.fromRGB(235, 218, 155), Enum.Material.Neon)
            headlight.Transparency = 0.12
            addPart(model, root, "SideMirror", Vector3.new(0.18, 0.8, 0.8), Vector3.new(side * definition.BodySize.X * 0.5, 1.8, -definition.BodySize.Z * 0.27), Color3.fromRGB(35, 39, 39), Enum.Material.Metal)
        end
        addPart(model, root, "RollBarCross", Vector3.new(definition.BodySize.X * 0.85, 0.35, 0.35), Vector3.new(0, 3.1, definition.BodySize.Z * 0.12), Color3.fromRGB(48, 57, 48), Enum.Material.Metal)
        addPart(model, root, "FrontBumper", Vector3.new(definition.BodySize.X * 0.94, 0.55, 0.65), Vector3.new(0, -0.25, -definition.BodySize.Z * 0.52), Color3.fromRGB(38, 43, 40), Enum.Material.Metal)
    end

    local wheelX = definition.BodySize.X * 0.54
    local wheelZ = definition.BodySize.Z * 0.32
    if typeId == "Tank" then
        for _, side in {-1, 1} do
            addPart(model, root, "TrackBelt", Vector3.new(1.35, 2.5, definition.BodySize.Z * 0.92), Vector3.new(side * wheelX, -0.55, 0), Color3.fromRGB(39, 43, 39), Enum.Material.Metal)
            for index = -2, 2 do
                addPart(model, root, "RoadWheel", Vector3.new(1.45, 1.45, 1.45), Vector3.new(side * (wheelX + 0.15), -0.8, index * 3.5), Color3.fromRGB(28, 32, 29), Enum.Material.Metal, Enum.PartType.Cylinder)
            end
        end
    else
        for _, x in {-wheelX, wheelX} do
            for _, z in {-wheelZ, wheelZ} do
                addPart(model, root, "Wheel", Vector3.new(2.2, 1.2, 2.2), Vector3.new(x, -0.72, z), Color3.fromRGB(27, 29, 28), Enum.Material.Rubber, Enum.PartType.Cylinder)
                local side = x < 0 and -1 or 1
                addVisual("WheelRim", Vector3.new(0.82, 0.22, 0.82), Vector3.new(x + side * 0.62, -0.72, z), Color3.fromRGB(88, 96, 91), Enum.Material.Metal, Enum.PartType.Cylinder)
                addVisual("WheelHub", Vector3.new(0.42, 0.25, 0.42), Vector3.new(x + side * 0.76, -0.72, z), Color3.fromRGB(35, 42, 39), Enum.Material.Metal, Enum.PartType.Cylinder)
            end
        end
    end

    local function createSeat(name, className, offset, actionText)
        local seat = Instance.new(className)
        seat.Name = name
        seat.Size = Vector3.new(2, 1, 2)
        seat.CFrame = root.CFrame * CFrame.new(offset)
        seat.Anchored = false
        seat.CanCollide = false
        seat.CanTouch = true
        seat.CanQuery = true
        seat.Massless = true
        if seat:IsA("VehicleSeat") then
            seat.MaxSpeed = definition.MaxSpeed
            seat.Torque = 0
            seat.TurnSpeed = 0
        end
        seat:SetAttribute("SeatRole", name == "DriverSeat" and "Driver" or "Passenger")
        seat.Parent = model
        addWeld(root, seat)
        local prompt = Instance.new("ProximityPrompt")
        prompt.Name = "EnterVehicle"
        prompt.ActionText = actionText
        prompt.ObjectText = definition.DisplayName
        prompt.KeyboardKeyCode = Enum.KeyCode.E
        prompt.HoldDuration = 0
        prompt.MaxActivationDistance = 12
        prompt.Parent = seat
        prompt.Triggered:Connect(function(player)
            if team == "Training" then
                if player:GetAttribute("InTraining") ~= true then return end
            elseif player:GetAttribute("InMatch") ~= true or player:GetAttribute("Team") ~= team then
                return
            end
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if humanoid and humanoid.Health > 0 and not seat.Occupant then
                seat:Sit(humanoid)
            end
        end)
        seat:GetPropertyChangedSignal("Occupant"):Connect(function()
            local occupied = 0
            for _, candidateSeat in model:GetDescendants() do
                if (candidateSeat:IsA("Seat") or candidateSeat:IsA("VehicleSeat")) and candidateSeat.Occupant then occupied += 1 end
            end
            model:SetAttribute("OccupiedSeats", occupied)
            local occupant = seat.Occupant
            local driver = occupant and Players:GetPlayerFromCharacter(occupant.Parent)
            if driver then
                driver:SetAttribute("InVehicle", true)
                driver:SetAttribute("VehicleId", model:GetAttribute("VehicleId"))
            elseif occupant == nil then
                for _, candidate in Players:GetPlayers() do
                    if candidate:GetAttribute("VehicleId") == model:GetAttribute("VehicleId") then
                        local stillSeated = false
                        for _, otherSeat in model:GetChildren() do
                            if otherSeat:IsA("Seat") or otherSeat:IsA("VehicleSeat") then
                                if otherSeat.Occupant and Players:GetPlayerFromCharacter(otherSeat.Occupant.Parent) == candidate then
                                    stillSeated = true
                                    break
                                end
                            end
                        end
                        if not stillSeated then
                            candidate:SetAttribute("InVehicle", false)
                            candidate:SetAttribute("VehicleId", nil)
                        end
                    end
                end
            end
        end)
        return seat
    end

    local seat = createSeat("DriverSeat", "VehicleSeat", Vector3.new(0, 1.25, definition.BodySize.Z * 0.08), "Drive")
    local passengerSeats = {}
    local passengerOffsets = {
        Vector3.new(-2, 1.25, 2.8), Vector3.new(2, 1.25, 2.8),
        Vector3.new(-2, 1.25, definition.BodySize.Z * 0.34), Vector3.new(2, 1.25, definition.BodySize.Z * 0.34),
        Vector3.new(0, 1.25, definition.BodySize.Z * 0.4),
        Vector3.new(-2, 1.25, -2.8), Vector3.new(2, 1.25, -2.8),
    }
    for seatIndex = 2, definition.Seats do
        local offset = passengerOffsets[seatIndex - 1]
        if offset then table.insert(passengerSeats, createSeat("PassengerSeat_" .. seatIndex, "Seat", offset, "Ride")) end
    end

    local state = {Model = model, Root = root, Seat = seat, PassengerSeats = passengerSeats, Config = definition, Team = team, VerticalInput = 0, TurretMotor = turretMotor, TurretYaw = 0, RotorMotor = rotorMotor, RotorAngle = 0, LastSpeed = 0, AIWaypointIndex = 1, AIStuckTime = 0}
    table.insert(vehicles, state)
    model.Parent = vehicleFolder
    if definition.Kind == "Air" then
        local attachment = Instance.new("Attachment")
        attachment.Name = "VehicleLiftAttachment"
        attachment.Parent = root
        local lift = Instance.new("VectorForce")
        lift.Name = "VehicleLift"
        lift.Attachment0 = attachment
        lift.RelativeTo = Enum.ActuatorRelativeTo.World
        lift.ApplyAtCenterOfMass = true
        lift.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity, 0)
        lift.Parent = root
        state.Lift = lift
    end
    pcall(function() root:SetNetworkOwner(nil) end)
    return state
end

local function updateVehicle(state, deltaTime)
    local model, root, seat, definition = state.Model, state.Root, state.Seat, state.Config
    if not model.Parent or model:GetAttribute("VehicleDestroyed") then return end
    if state.Lift and state.Lift.Parent then
        state.Lift.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity, 0)
    end
    if state.RotorMotor and state.RotorMotor.Parent then
        state.RotorAngle = (state.RotorAngle + deltaTime * (definition.RotorRPM or 0) * math.pi * 2) % (math.pi * 2)
        state.RotorMotor.C0 = CFrame.new(0, 4.2, 0) * CFrame.Angles(0, state.RotorAngle, 0)
    end
    local occupant = seat.Occupant
    if not occupant or occupant.Health <= 0 then
        local velocity = root.AssemblyLinearVelocity
        local damping = definition.Kind == "Air" and 0.985 or 0.96
        root.AssemblyLinearVelocity = Vector3.new(velocity.X * damping, definition.Kind == "Air" and velocity.Y * damping or velocity.Y, velocity.Z * damping)
        root.AssemblyAngularVelocity = Vector3.zero
        return
    end
    local throttle = seat.ThrottleFloat
    local steer = seat.SteerFloat
    local health = model:GetAttribute("VehicleHealth") or definition.Health
    local healthRatio = health / math.max(1, definition.Health)
    if definition.Kind ~= "Air" and throttle < 0 then throttle *= (definition.ReverseSpeed or definition.MaxSpeed * 0.35) / definition.MaxSpeed end
    local forward = root.CFrame.LookVector
    if state.AIDriver and occupant.Parent and occupant.Parent:GetAttribute("IsAI") == true then
        local target = state.AITarget
        if target then
            local offset = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
            if offset.Magnitude < 22 then
                state.AIDriver = false
                occupant.Sit = false
                return
            end
            if state.AIWaypoints and state.AIWaypoints[state.AIWaypointIndex] then
                local waypoint = state.AIWaypoints[state.AIWaypointIndex]
                if (Vector3.new(waypoint.Position.X, 0, waypoint.Position.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude < 18 then
                    state.AIWaypointIndex += 1
                    waypoint = state.AIWaypoints[state.AIWaypointIndex]
                end
                if waypoint then offset = Vector3.new(waypoint.Position.X - root.Position.X, 0, waypoint.Position.Z - root.Position.Z) end
            end
            local targetDirection = offset.Magnitude > 0.1 and offset.Unit or forward
            local turnError = targetDirection:Cross(forward).Y
            steer = math.clamp(turnError * 2.4, -1, 1)
            throttle = math.abs(turnError) > 0.75 and 0.35 or 0.85
            local obstacleParams = RaycastParams.new()
            obstacleParams.FilterType = Enum.RaycastFilterType.Exclude
            obstacleParams.FilterDescendantsInstances = {model, occupant.Parent}
            local obstacle = workspace:Raycast(root.Position + Vector3.new(0, 2, 0), forward * 16, obstacleParams)
            if obstacle then steer = obstacle.Normal:Dot(root.CFrame.RightVector) >= 0 and -0.9 or 0.9; throttle = 0.28 end
            if state.LastAIPosition and (root.Position - state.LastAIPosition).Magnitude < 0.08 then state.AIStuckTime += deltaTime else state.AIStuckTime = 0 end
            state.LastAIPosition = root.Position
            if state.AIStuckTime > 2.5 then throttle = -0.45; steer = (state.AIStuckTime % 2) > 1 and 0.8 or -0.8 end
            if state.AIStuckTime > 5 then
                local path = PathfindingService:CreatePath({AgentRadius = 5, AgentHeight = 7, AgentCanJump = false, WaypointSpacing = 24})
                local ok = pcall(function() path:ComputeAsync(root.Position, state.AITarget) end)
                state.AIWaypoints = ok and path.Status == Enum.PathStatus.Success and path:GetWaypoints() or nil
                state.AIWaypointIndex = 1
                state.AIStuckTime = 0
            end
        end
    end
    if healthRatio <= 0.2 then throttle *= 0.35 end
    local velocity = root.AssemblyLinearVelocity
    local alpha = math.clamp(definition.Acceleration * deltaTime, 0, 1)
    if math.abs(throttle) < 0.05 then
        local horizontalVelocity = Vector3.new(velocity.X, 0, velocity.Z)
        local braking = math.max(0, 1 - (definition.BrakeDeceleration or 45) * deltaTime / math.max(1, horizontalVelocity.Magnitude))
        velocity = Vector3.new(horizontalVelocity.X * braking, velocity.Y, horizontalVelocity.Z * braking)
    end
    local desired = Vector3.new(forward.X, 0, forward.Z) * throttle * definition.MaxSpeed
    local horizontal = Vector3.new(velocity.X, 0, velocity.Z):Lerp(desired, alpha)
    if definition.Kind == "Air" then
        local vertical = velocity.Y + (state.VerticalInput * definition.VerticalSpeed - velocity.Y) * alpha
        root.AssemblyLinearVelocity = Vector3.new(horizontal.X, vertical, horizontal.Z)
    else
        root.AssemblyLinearVelocity = Vector3.new(horizontal.X, velocity.Y, horizontal.Z)
    end
    local speedFactor = math.clamp(horizontal.Magnitude / math.max(1, definition.MaxSpeed), 0.15, 1)
    root.AssemblyAngularVelocity = Vector3.new(0, -steer * definition.TurnRate * speedFactor, 0)
    model:SetAttribute("VehicleSpeed", math.floor(root.AssemblyLinearVelocity.Magnitude * 10 + 0.5) / 10)
    model:SetAttribute("VehicleOperational", healthRatio > 0.2)
end

function VehicleService.Initialize()
    if heartbeatConnection then return end
    vehicleFolder = workspace:FindFirstChild("OMW_Vehicles")
    if not vehicleFolder then
        vehicleFolder = Instance.new("Folder")
        vehicleFolder.Name = "OMW_Vehicles"
        vehicleFolder.Parent = workspace
    end
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local vehicleRequest = remotes:WaitForChild(RemoteNames.VehicleRequest)
    vehicleRequest.OnServerEvent:Connect(function(player, action, value)
        if action ~= "Vertical" and action ~= "TurretAim" then return end
        for _, state in vehicles do
            local occupant = state.Seat.Occupant
            if not occupant or Players:GetPlayerFromCharacter(occupant.Parent) ~= player then continue end
            local validContext = state.Team == "Training" and player:GetAttribute("InTraining") == true
                or state.Team ~= "Training" and player:GetAttribute("InMatch") == true and player:GetAttribute("Team") == state.Team
            if not validContext then return end
            if action == "Vertical" and state.Config.Kind == "Air" and typeof(value) == "number" then
                state.VerticalInput = math.clamp(value, -1, 1)
                return
            elseif action == "TurretAim" and state.TurretMotor and typeof(value) == "Vector3" then
                local now = os.clock()
                if now - (state.LastTurretRequest or 0) < 0.08 then return end
                if (value - state.Root.Position).Magnitude < 2 then return end
                state.LastTurretRequest = now
                local localDirection = state.Root.CFrame:VectorToObjectSpace((value - state.Root.Position).Unit)
                state.TurretYaw = math.atan2(-localDirection.X, -localDirection.Z)
                state.TurretMotor.C0 = CFrame.new(0, 2.9, 0.5) * CFrame.Angles(0, 0, math.pi / 2) * CFrame.Angles(0, state.TurretYaw, 0)
                return
            end
        end
    end)
    heartbeatConnection = RunService.Heartbeat:Connect(function(deltaTime)
        for _, state in vehicles do updateVehicle(state, math.min(deltaTime, 0.1)) end
    end)
    Players.PlayerRemoving:Connect(function(player)
        if player:GetAttribute("InVehicle") then
            player:SetAttribute("InVehicle", false)
            player:SetAttribute("VehicleId", nil)
        end
    end)
end

function VehicleService.ApplyDamage(hitPart, damage, attacker)
    if not hitPart or not hitPart:IsA("BasePart") then return false end
    local model = hitPart:FindFirstAncestorOfClass("Model")
    while model and model:GetAttribute("OMW_Vehicle") ~= true do
        model = model.Parent and model.Parent:FindFirstAncestorOfClass("Model") or nil
    end
    if not model or model:GetAttribute("VehicleDestroyed") == true then return false end
    local health = model:GetAttribute("VehicleHealth") or 0
    local multiplier = hitPart:GetAttribute("VehicleDamageMultiplier") or 1
    health = math.max(0, health - math.max(1, damage) * multiplier)
    model:SetAttribute("VehicleHealth", health)
    if health <= (model:GetAttribute("VehicleMaxHealth") or 1) * 0.45 and not model:GetAttribute("OMW_VehicleSmoking") then
        model:SetAttribute("OMW_VehicleSmoking", true)
        local root = model.PrimaryPart
        if root then
            local smoke = Instance.new("Smoke")
            smoke.Name = "VehicleDamageSmoke"
            smoke.Opacity = 0.45
            smoke.RiseVelocity = 7
            smoke.Size = 9
            smoke.Parent = root
        end
    end
    if health <= 0 then
        model:SetAttribute("VehicleDestroyed", true)
        model:SetAttribute("VehicleOperational", false)
        for _, descendant in model:GetDescendants() do
            if descendant:IsA("Seat") or descendant:IsA("VehicleSeat") then
                descendant.Disabled = true
                if descendant.Occupant then descendant.Occupant.Sit = false end
            elseif descendant:IsA("ProximityPrompt") then
                descendant.Enabled = false
            end
        end
        local root = model.PrimaryPart
        if root then
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            local fire = Instance.new("Fire")
            fire.Name = "VehicleWreckFire"
            fire.Heat = 10
            fire.Size = 12
            fire.Parent = root
        end
        Logger.Info(string.format("Vehicle %s destroyed by %s.", model.Name, attacker and attacker.Name or "environment"))
        return true
    end
    return false
end

function VehicleService.ApplyExplosion(position, radius, damage, attacker)
    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Exclude
    overlap.FilterDescendantsInstances = {}
    overlap.MaxParts = 200
    local seen = {}
    for _, part in workspace:GetPartBoundsInRadius(position, radius, overlap) do
        local model = part:FindFirstAncestorOfClass("Model")
        while model and model:GetAttribute("OMW_Vehicle") ~= true do
            model = model.Parent and model.Parent:FindFirstAncestorOfClass("Model") or nil
        end
        if model and not seen[model] then
            seen[model] = true
            local distance = (model:GetPivot().Position - position).Magnitude
            local scale = math.clamp(1 - distance / math.max(1, radius), 0, 1)
            VehicleService.ApplyDamage(part, damage * scale, attacker)
        end
    end
end

function VehicleService.FindDamagedVehicle(team, position, radius)
    local bestPosition, bestDistance
    for _, state in vehicles do
        if state.Team == team and state.Model.Parent and state.Model:GetAttribute("VehicleDestroyed") ~= true then
            local health = state.Model:GetAttribute("VehicleHealth") or 0
            local maximum = state.Model:GetAttribute("VehicleMaxHealth") or 0
            if health < maximum and state.Root then
                local distance = (state.Root.Position - position).Magnitude
                if distance <= radius and (not bestDistance or distance < bestDistance) then
                    bestPosition, bestDistance = state.Root.Position, distance
                end
            end
        end
    end
    return bestPosition, bestDistance
end

function VehicleService.RepairNearby(team, position, radius, amount)
    local repaired = false
    for _, state in vehicles do
        if state.Team == team and state.Model.Parent and state.Model:GetAttribute("VehicleDestroyed") ~= true and state.Root then
            local distance = (state.Root.Position - position).Magnitude
            local health = state.Model:GetAttribute("VehicleHealth") or 0
            local maximum = state.Model:GetAttribute("VehicleMaxHealth") or 0
            if distance <= radius and health < maximum then
                local nextHealth = math.min(maximum, health + math.max(1, amount))
                state.Model:SetAttribute("VehicleHealth", nextHealth)
                if nextHealth > maximum * 0.45 then
                    state.Model:SetAttribute("OMW_VehicleSmoking", false)
                    local smoke = state.Root:FindFirstChild("VehicleDamageSmoke")
                    if smoke then smoke:Destroy() end
                end
                repaired = true
            end
        end
    end
    return repaired
end

function VehicleService.ExitAIDrivers(team)
    local exited = 0
    for _, state in vehicles do
        if (not team or state.Team == team) and state.AIDriver then
            local occupant = state.Seat.Occupant
            if occupant and occupant.Parent and occupant.Parent:GetAttribute("IsAI") == true then
                occupant.Sit = false
                state.AIDriver = false
                state.AITarget = nil
                exited += 1
            end
        end
    end
    return exited
end

function VehicleService.AssignAIDrivers(requestedTeam)
    local npcFolder = workspace:FindFirstChild("OMW_AI")
    local map = workspace:FindFirstChild("OMW_ActiveMap")
    local bases = map and map:FindFirstChild("MilitaryBases")
    if not npcFolder or not bases then return 0 end
    local assigned = 0
    for _, team in {"Friendly", "Enemy"} do
        if not requestedTeam or requestedTeam == team then
        local targetTeam = team == "Friendly" and "Enemy" or "Friendly"
        local targetBase = bases:FindFirstChild(targetTeam .. "MilitaryBase")
        local targetApron = targetBase and targetBase:FindFirstChild("BaseApron")
        local state
        for _, candidate in vehicles do
            if candidate.Team == team and candidate.Config.Kind == "Ground" and candidate.Model:GetAttribute("VehicleType") == "Jeep" and not candidate.Seat.Occupant then
                state = candidate
                break
            end
        end
        local soldier
        for _, model in npcFolder:GetChildren() do
            if model:GetAttribute("Team") == team and model:GetAttribute("IsAI") == true then
                local humanoid = model:FindFirstChildOfClass("Humanoid")
                if humanoid and humanoid.Health > 0 and not humanoid.Sit then
                    soldier = humanoid
                    break
                end
            end
        end
        if state and soldier and targetApron then
            state.AIDriver = true
            state.AITarget = targetApron.Position
            state.AIWaypointIndex = 1
            state.AIWaypoints = nil
            local path = PathfindingService:CreatePath({AgentRadius = 5, AgentHeight = 7, AgentCanJump = false, WaypointSpacing = 24})
            local ok = pcall(function() path:ComputeAsync(state.Root.Position, targetApron.Position) end)
            if ok and path.Status == Enum.PathStatus.Success then state.AIWaypoints = path:GetWaypoints() end
            state.Seat:Sit(soldier)
            assigned += 1
        end
        end
    end
    workspace:SetAttribute("OMW_AIVehicleDrivers", assigned)
    Logger.Info(string.format("Assigned %d AI vehicle drivers.", assigned))
    return assigned
end

function VehicleService.SpawnTrainingVehicle(player)
    if player:GetAttribute("InTraining") ~= true then return false end
    if not vehicleFolder then VehicleService.Initialize() end
    for _, state in vehicles do
        if state.Team == "Training" and state.Model.Parent then return true end
    end
    local course = workspace:FindFirstChild("OMW_VehicleTrainingCourse")
    if not course then
        course = Instance.new("Folder")
        course.Name = "OMW_VehicleTrainingCourse"
        course.Parent = workspace
        for index = 1, 8 do
            local cone = Instance.new("Part")
            cone.Name = "SlalomMarker_" .. index
            cone.Shape = Enum.PartType.Cylinder
            cone.Size = Vector3.new(2.2, 2.2, 3.2)
            cone.CFrame = CFrame.new(index % 2 == 0 and 26 or -26, 3, 875 - index * 12)
            cone.Anchored = true
            cone.CanCollide = false
            cone.Color = Color3.fromRGB(235, 126, 42)
            cone.Material = Enum.Material.Neon
            cone.Parent = course
        end
        for index = 1, 3 do
            local gate = Instance.new("Part")
            gate.Name = "DrivingCheckpoint_" .. index
            gate.Size = Vector3.new(64, 0.5, 2)
            gate.CFrame = CFrame.new(0, 1.2, 860 - index * 36)
            gate.Anchored = true
            gate.CanCollide = false
            gate.Transparency = 0.55
            gate.Color = Color3.fromRGB(45, 145, 255)
            gate.CanTouch = true
            gate:SetAttribute("CheckpointIndex", index)
            gate.Parent = course
            gate.Touched:Connect(function(hit)
                local vehicleModel = hit:FindFirstAncestorOfClass("Model")
                if not vehicleModel or vehicleModel:GetAttribute("TrainingVehicle") ~= true then return end
                local driverSeat = vehicleModel:FindFirstChild("DriverSeat")
                local occupant = driverSeat and driverSeat.Occupant
                local trainingPlayer = occupant and Players:GetPlayerFromCharacter(occupant.Parent)
                if not trainingPlayer or trainingPlayer:GetAttribute("InTraining") ~= true then return end
                local progress = trainingPlayer:GetAttribute("VehicleTrainingCheckpoint") or 0
                if index == progress + 1 then
                    trainingPlayer:SetAttribute("VehicleTrainingCheckpoint", index)
                    if index == 3 then trainingPlayer:SetAttribute("VehicleTrainingComplete", true) end
                end
            end)
        end
    end
    local state = createVehicle("Jeep", "Training", CFrame.new(0, 5, 920))
    if state then
        state.Model:SetAttribute("TrainingVehicle", true)
        player:SetAttribute("VehicleTrainingCheckpoint", 0)
        player:SetAttribute("VehicleTrainingComplete", false)
        Logger.Info("Training jeep spawned at the vehicle handling course for " .. player.Name .. ".")
        return true
    end
    return false
end

function VehicleService.ClearMatchVehicles()
    for _, player in Players:GetPlayers() do
        player:SetAttribute("InVehicle", false)
        player:SetAttribute("VehicleId", nil)
    end
    table.clear(vehicles)
    if vehicleFolder then vehicleFolder:Destroy() end
    vehicleFolder = Instance.new("Folder")
    vehicleFolder.Name = "OMW_Vehicles"
    vehicleFolder.Parent = workspace
    workspace:SetAttribute("OMW_VehicleCount", 0)
end

function VehicleService.RemoveTrainingVehicle()
    for index = #vehicles, 1, -1 do
        local state = vehicles[index]
        if state.Team == "Training" then
            local vehicleId = state.Model:GetAttribute("VehicleId")
            for _, player in Players:GetPlayers() do
                if player:GetAttribute("VehicleId") == vehicleId then
                    player:SetAttribute("InVehicle", false)
                    player:SetAttribute("VehicleId", nil)
                end
            end
            state.Model:Destroy()
            table.remove(vehicles, index)
        end
    end
end

function VehicleService.ValidateFleet()
    local expected = {Jeep = 2, Truck = 1, APC = 1, Tank = 1, Helicopter = 1}
    local passed = true
    local messages = {}
    for _, team in {"Friendly", "Enemy"} do
        local counts = {}
        for _, state in vehicles do
            if state.Team == team and state.Model.Parent then
                local kind = state.Model:GetAttribute("VehicleType")
                counts[kind] = (counts[kind] or 0) + 1
                local seatCount = 0
                for _, descendant in state.Model:GetDescendants() do
                    if descendant:IsA("Seat") or descendant:IsA("VehicleSeat") then seatCount += 1 end
                end
                if not state.Model.PrimaryPart or seatCount ~= state.Config.Seats then
                    passed = false
                    table.insert(messages, team .. " " .. tostring(kind) .. " has invalid root/seat setup")
                end
            end
        end
        for kind, amount in expected do
            if (counts[kind] or 0) ~= amount then
                passed = false
                table.insert(messages, team .. " " .. kind .. " count " .. tostring(counts[kind] or 0) .. "/" .. amount)
            end
        end
    end
    local padFallbacks = workspace:GetAttribute("OMW_VehicleSpawnPadFallbacks") or 0
    if padFallbacks > 0 then
        passed = false
        table.insert(messages, tostring(padFallbacks) .. " vehicle spawn pads were missing; apron fallback was used")
    end
    workspace:SetAttribute("OMW_VehicleFleetValidationPassed", passed)
    workspace:SetAttribute("OMW_VehicleFleetValidationMessage", #messages > 0 and table.concat(messages, "; ") or "Both team fleets have expected vehicle and seat counts.")
    return passed, messages
end

function VehicleService.SpawnForMatch()
    if not vehicleFolder then VehicleService.Initialize() end
    table.clear(vehicles)
    local old = workspace:FindFirstChild("OMW_Vehicles")
    if old then old:Destroy() end
    vehicleFolder = Instance.new("Folder")
    vehicleFolder.Name = "OMW_Vehicles"
    vehicleFolder.Parent = workspace

    local map = workspace:FindFirstChild("OMW_ActiveMap")
    local bases = map and map:FindFirstChild("MilitaryBases")
    if not bases then
        Logger.Warn("Vehicle spawning skipped: active map has no military bases.")
        return false
    end
    local spawned = 0
    local spawnPadFallbacks = 0
    for _, team in {"Friendly", "Enemy"} do
        local base = bases:FindFirstChild(team .. "MilitaryBase")
        local apron = base and base:FindFirstChild("BaseApron")
        local pads = base and base:FindFirstChild("VehicleSpawnPads")
        if apron then
            for index, entry in VehicleConfig.SpawnPerTeam do
                local pad = pads and pads:FindFirstChild("VehicleSpawn_" .. entry.Type .. "_" .. index)
                if not pad then spawnPadFallbacks += 1 end
                local spawnCFrame = pad and pad.CFrame or (apron.CFrame * CFrame.new(entry.Offset))
                if createVehicle(entry.Type, team, spawnCFrame) then spawned += 1 end
            end
        end
    end
    workspace:SetAttribute("OMW_VehicleCount", spawned)
    workspace:SetAttribute("OMW_VehicleSpawnPadFallbacks", spawnPadFallbacks)
    local fleetPassed, fleetMessages = VehicleService.ValidateFleet()
    if not fleetPassed then Logger.Warn("Vehicle fleet validation failed: " .. table.concat(fleetMessages, "; ")) end
    Logger.Info(string.format("Spawned %d battlefield vehicles. Fleet validation: %s.", spawned, tostring(fleetPassed)))
    return spawned > 0
end

return VehicleService
