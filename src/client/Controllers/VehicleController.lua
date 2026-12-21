local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local Controller = {}
local player = Players.LocalPlayer
local initialized = false
local gui
local status
local seatedConnection
local renderConnection
local vehicleRequest
local FLIGHT_UP = "OMW_HelicopterUp"
local FLIGHT_DOWN = "OMW_HelicopterDown"
local VEHICLE_EXIT = "OMW_VehicleExit"
local lastTurretUpdate = 0

local function setVisible(visible)
    if status then status.Visible = visible end
end

function Controller.Initialize()
    if initialized then return end
    initialized = true
    gui = Instance.new("ScreenGui")
    gui.Name = "OMW_VehicleHUD"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    local frame = Instance.new("Frame")
    frame.AnchorPoint = Vector2.new(0.5, 1)
    frame.Position = UDim2.new(0.5, 0, 1, -100)
    frame.Size = UDim2.fromOffset(330, 64)
    frame.BackgroundColor3 = Color3.fromRGB(12, 19, 24)
    frame.BackgroundTransparency = 0.12
    frame.BorderSizePixel = 0
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    status = Instance.new("TextLabel")
    status.BackgroundTransparency = 1
    status.Size = UDim2.fromScale(1, 1)
    status.Font = Enum.Font.GothamBold
    status.TextColor3 = Color3.fromRGB(240, 245, 247)
    status.TextSize = 14
    status.TextWrapped = true
    status.Text = "VEHICLE"
    status.Parent = frame
    setVisible(false)
    gui.Parent = player:WaitForChild("PlayerGui")
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    vehicleRequest = remotes:WaitForChild(RemoteNames.VehicleRequest)
    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local seat = humanoid and humanoid.SeatPart
        local vehicle = seat and seat:FindFirstAncestorOfClass("Model")
        if not vehicle then return end
        if input.KeyCode == Enum.KeyCode.E then
            humanoid.Sit = false
        elseif vehicle:GetAttribute("VehicleType") == "Helicopter" then
            if input.KeyCode == Enum.KeyCode.Q then vehicleRequest:FireServer("Vertical", 1) end
            if input.KeyCode == Enum.KeyCode.Z then vehicleRequest:FireServer("Vertical", -1) end
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local seat = humanoid and humanoid.SeatPart
        local vehicle = seat and seat:FindFirstAncestorOfClass("Model")
        if vehicle and vehicle:GetAttribute("VehicleType") == "Helicopter"
            and (input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.Z) then
            vehicleRequest:FireServer("Vertical", 0)
        end
    end)

    local bindFlightControls
    local function bindCharacter(character)
        bindFlightControls(false)
        ContextActionService:UnbindAction(VEHICLE_EXIT)
        if seatedConnection then seatedConnection:Disconnect() end
        local humanoid = character:WaitForChild("Humanoid", 10)
        if not humanoid then return end
        seatedConnection = humanoid.Seated:Connect(function(active, seat)
            setVisible(active and seat and (seat:IsA("VehicleSeat") or seat:IsA("Seat")) or false)
            local vehicle = seat and seat:FindFirstAncestorOfClass("Model")
            local occupied = active and seat and (seat:IsA("VehicleSeat") or seat:IsA("Seat"))
            if occupied then
                ContextActionService:BindActionAtPriority(VEHICLE_EXIT, function(_, state)
                    if state == Enum.UserInputState.Begin then
                        local currentCharacter = player.Character
                        local currentHumanoid = currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
                        if currentHumanoid then currentHumanoid.Sit = false end
                    end
                    return Enum.ContextActionResult.Sink
                end, true, 3000, Enum.KeyCode.E, Enum.KeyCode.ButtonB)
                ContextActionService:SetTitle(VEHICLE_EXIT, "EXIT")
                ContextActionService:SetPosition(VEHICLE_EXIT, UDim2.new(1, -105, 1, -285))
            else
                ContextActionService:UnbindAction(VEHICLE_EXIT)
            end
            bindFlightControls(active and vehicle and vehicle:GetAttribute("VehicleType") == "Helicopter")
        end)
    end
    local function verticalAction(value)
        if vehicleRequest then vehicleRequest:FireServer("Vertical", value) end
    end
    bindFlightControls = function(enabled)
        if enabled then
            ContextActionService:BindAction(FLIGHT_UP, function(_, state)
                if state == Enum.UserInputState.Begin then verticalAction(1)
                elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then verticalAction(0) end
                return Enum.ContextActionResult.Sink
            end, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonR1)
            ContextActionService:SetTitle(FLIGHT_UP, "UP")
            ContextActionService:SetPosition(FLIGHT_UP, UDim2.new(1, -205, 1, -380))
            ContextActionService:BindAction(FLIGHT_DOWN, function(_, state)
                if state == Enum.UserInputState.Begin then verticalAction(-1)
                elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then verticalAction(0) end
                return Enum.ContextActionResult.Sink
            end, true, Enum.KeyCode.Z, Enum.KeyCode.ButtonL1)
            ContextActionService:SetTitle(FLIGHT_DOWN, "DOWN")
            ContextActionService:SetPosition(FLIGHT_DOWN, UDim2.new(1, -105, 1, -380))
        else
            ContextActionService:UnbindAction(FLIGHT_UP)
            ContextActionService:UnbindAction(FLIGHT_DOWN)
            verticalAction(0)
        end
    end
    player.CharacterAdded:Connect(bindCharacter)
    if player.Character then task.spawn(bindCharacter, player.Character) end
    renderConnection = RunService.RenderStepped:Connect(function()
        if not status or not status.Visible then return end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local seat = humanoid and humanoid.SeatPart
        local vehicle = seat and seat:FindFirstAncestorOfClass("Model")
        local root = vehicle and vehicle.PrimaryPart
        local speed = root and root.AssemblyLinearVelocity.Magnitude or 0
        local name = vehicle and vehicle:GetAttribute("VehicleType") or "VEHICLE"
        local health = vehicle and vehicle:GetAttribute("VehicleHealth") or 0
        local maxHealth = vehicle and vehicle:GetAttribute("VehicleMaxHealth") or 1
        local occupied = vehicle and vehicle:GetAttribute("OccupiedSeats") or 0
        local capacity = vehicle and vehicle:GetAttribute("VehicleSeatCapacity") or 1
        if name == "Helicopter" then
            status.Text = string.format("HELICOPTER  |  %d STUDS/S  |  HULL %d%%\nWASD / STICK FLY  •  RB UP  •  LB DOWN  •  B EXIT  •  SEATS %d/%d", math.floor(speed + 0.5), math.floor(health / math.max(1, maxHealth) * 100), occupied, capacity)
        elseif name == "Tank" then
            status.Text = string.format("MAIN BATTLE TANK  |  %d STUDS/S  |  HULL %d%%\nWASD / STICK DRIVE  •  AIM TURRET WITH CAMERA  •  B EXIT  •  CREW %d/%d", math.floor(speed + 0.5), math.floor(health / math.max(1, maxHealth) * 100), occupied, capacity)
            if seat and seat.Name == "DriverSeat" and os.clock() - lastTurretUpdate >= 0.12 and vehicleRequest then
                local camera = workspace.CurrentCamera
                if camera then
                    vehicleRequest:FireServer("TurretAim", camera.CFrame.Position + camera.CFrame.LookVector * 600)
                    lastTurretUpdate = os.clock()
                end
            end
        else
            status.Text = string.format("%s  |  %d STUDS/S  |  HULL %d%%\nWASD / STICK DRIVE  •  B EXIT  •  SEATS %d/%d", string.upper(tostring(name)), math.floor(speed + 0.5), math.floor(health / math.max(1, maxHealth) * 100), occupied, capacity)
        end
    end)
end

return Controller
