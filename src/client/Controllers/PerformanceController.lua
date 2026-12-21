local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Controller = {}
local player = Players.LocalPlayer
local initialized = false
local label
local elapsed = 0
local frames = 0

function Controller.Initialize()
    if initialized then return end
    initialized = true
    local gui = Instance.new("ScreenGui")
    gui.Name = "OMW_PerformanceHUD"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 15
    label = Instance.new("TextLabel")
    label.Name = "ClientPerformance"
    label.Position = UDim2.fromOffset(16, 18)
    label.Size = UDim2.fromOffset(178, 25)
    label.BackgroundColor3 = Color3.fromRGB(10, 16, 22)
    label.BackgroundTransparency = 0.28
    label.BorderSizePixel = 0
    label.Font = Enum.Font.GothamBold
    label.TextColor3 = Color3.fromRGB(190, 225, 195)
    label.TextSize = 12
    label.Text = "FPS: --"
    label.Parent = gui
    Instance.new("UICorner", label).CornerRadius = UDim.new(0, 5)
    gui.Parent = player:WaitForChild("PlayerGui")
    RunService.RenderStepped:Connect(function(deltaTime)
        elapsed += deltaTime
        frames += 1
        if elapsed >= 1 then
            local fps = math.floor(frames / elapsed + 0.5)
            player:SetAttribute("OMW_ClientFPS", fps)
            local serverFps = workspace:GetAttribute("OMW_ServerFPS")
            local tier = workspace:GetAttribute("OMW_PerformanceTier") or "Starting"
            label.Text = "FPS " .. fps .. "  |  SERVER " .. tostring(serverFps or "--")
            local degraded = fps < 28 or (typeof(serverFps) == "number" and serverFps < 28) or tier == "Critical"
            label.TextColor3 = degraded and Color3.fromRGB(255, 120, 100) or Color3.fromRGB(190, 225, 195)
            elapsed = 0
            frames = 0
        end
    end)
end

return Controller
