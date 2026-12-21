local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Logger = require(game:GetService("ReplicatedStorage").Shared.Util.Logger)

local PerformanceService = {}
local lastWarning = 0

local function countModels(folderName)
    local folder = workspace:FindFirstChild(folderName)
    if not folder then return 0 end
    local count = 0
    for _, child in folder:GetChildren() do
        if child:IsA("Model") then count += 1 end
    end
    return count
end

function PerformanceService.Initialize()
    task.spawn(function()
        while true do
            local started = os.clock()
            local frames = 0
            local frameTime = 0
            while os.clock() - started < 5 do
                local delta = RunService.Heartbeat:Wait()
                frames += 1
                frameTime += delta
            end
            local elapsed = math.max(0.001, os.clock() - started)
            local average = frameTime / math.max(1, frames)
            local serverFps = frames / elapsed
            local aiCount = countModels("OMW_AI")
            local vehicleCount = countModels("OMW_Vehicles")
            local activePlayers = 0
            for _, player in Players:GetPlayers() do
                if player:GetAttribute("InMatch") == true then activePlayers += 1 end
            end
            local combatantCount = aiCount + activePlayers
            local debrisFolder = workspace:FindFirstChild("OMW_DestructionDebris")
            local impactFolder = workspace:FindFirstChild("OMW_ImpactMarks")
            local debrisCount = debrisFolder and #debrisFolder:GetChildren() or 0
            local impactMarkCount = impactFolder and #impactFolder:GetChildren() or 0
            local activeFires = workspace:GetAttribute("OMW_DestructionActiveFires") or 0
            local explosionCandidates = workspace:GetAttribute("OMW_DestructionExplosionCandidateCount") or 0
            workspace:SetAttribute("OMW_ServerFPS", math.floor(serverFps + 0.5))
            workspace:SetAttribute("OMW_ServerFrameTimeMs", math.floor(average * 1000 * 10 + 0.5) / 10)
            workspace:SetAttribute("OMW_ActiveAICount", aiCount)
            workspace:SetAttribute("OMW_ActivePlayerCount", activePlayers)
            workspace:SetAttribute("OMW_ActiveCombatantCount", combatantCount)
            workspace:SetAttribute("OMW_ActiveVehicleCount", vehicleCount)
            workspace:SetAttribute("OMW_DestructionDebrisCount", debrisCount)
            workspace:SetAttribute("OMW_ImpactMarkCount", impactMarkCount)
            workspace:SetAttribute("OMW_DestructionActiveFires", activeFires)
            local warning = serverFps < 28 or debrisCount > 150 or impactMarkCount > 220
                or activeFires >= 12 or explosionCandidates >= 200
            workspace:SetAttribute("OMW_PerformanceWarning", warning)
            local tier = serverFps < 22 and "Critical" or (warning and "Watch" or "Healthy")
            workspace:SetAttribute("OMW_PerformanceTier", tier)
            if warning and os.clock() - lastWarning > 30 then
                lastWarning = os.clock()
                Logger.Warn(string.format("Performance warning: server %.1f FPS, %d AI models, %d vehicles, %d debris, %d impact marks, %d fires, %d blast candidates.", serverFps, aiCount, vehicleCount, debrisCount, impactMarkCount, activeFires, explosionCandidates))
            end
        end
    end)
    Logger.Info("Server performance diagnostics initialized.")
end

return PerformanceService
