local Workspace = game:GetService("Workspace")

local WorldQualityService = {}

function WorldQualityService.Validate()
    local issues = {}
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    if not world then
        table.insert(issues, "SWORDMASTERS_World folder")
    else
        for _, folderName in ipairs({ "Environment", "Buildings", "Interactables", "NPCs", "SpawnedObjects", "DestructionDebris" }) do
            if not world:FindFirstChild(folderName) then
                table.insert(issues, folderName .. " folder")
            end
        end
        local spawn = world:FindFirstChild("SwordmastersSpawn")
        if not spawn or not spawn:IsA("SpawnLocation") then
            table.insert(issues, "valid world spawn")
        end
    end

    if Workspace:GetAttribute("SwordmastersWorldGenerated") ~= true then
        table.insert(issues, "world generation completion flag")
    end
    if Workspace:FindFirstChild("Baseplate") then
        table.insert(issues, "default Baseplate removal")
    end
    if (Workspace:GetAttribute("SwordmastersTreeCount") or 0) < 1 then
        table.insert(issues, "generated vegetation")
    end
    if (Workspace:GetAttribute("SwordmastersLakeCount") or 0) < 1 then
        table.insert(issues, "generated lakes")
    end
    if (Workspace:GetAttribute("SwordmastersVillageBuildingCount") or 0) < 1 then
        table.insert(issues, "generated village buildings")
    end
    if (Workspace:GetAttribute("SwordmastersFortressCount") or 0) < 1 then
        table.insert(issues, "generated fortress landmark")
    end

    if #issues > 0 then
        Workspace:SetAttribute("SwordmastersWorldQuality", "NeedsReview")
        warn("[SWORDMASTERS] World validation failed: " .. table.concat(issues, ", "))
        return false, issues
    end

    Workspace:SetAttribute("SwordmastersWorldQuality", "Passed")
    return true, {}
end

function WorldQualityService.Initialize()
    WorldQualityService.Validate()
end

return WorldQualityService
