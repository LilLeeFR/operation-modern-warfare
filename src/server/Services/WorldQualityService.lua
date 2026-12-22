local Workspace = game:GetService("Workspace")

local WorldQualityService = {}

function WorldQualityService.Validate()
    local issues = {}
    if not Workspace.StreamingEnabled then
        table.insert(issues, "Workspace streaming must be enabled for the large generated world")
    end
    local roadConnections = Workspace:FindFirstChild("SWORDMASTERS_World")
        and Workspace.SWORDMASTERS_World:FindFirstChild("Environment")
        and Workspace.SWORDMASTERS_World.Environment:FindFirstChild("RoadConnections")
    local roadSegmentCount = 0
    if roadConnections then
        for _, child in ipairs(roadConnections:GetDescendants()) do
            if child:IsA("BasePart") and child.Name == "RoadSegment" then
                roadSegmentCount += 1
            end
        end
    end
    if (Workspace:GetAttribute("SwordmastersRoadConnectionCount") or 0) < 3
        or roadSegmentCount < 3 then
        table.insert(issues, "road connections to multiple settlements")
    end
    for _, roadName in ipairs({"RoadToVillage", "RoadToFarmstead", "RoadToHamlet", "RoadToCastle"}) do
        if not roadConnections or not roadConnections:FindFirstChild(roadName) then
            table.insert(issues, "settlement road connection " .. roadName)
        end
    end

    local generationSeconds = Workspace:GetAttribute("SwordmastersWorldGenerationSeconds")
    local generatedPartCount = Workspace:GetAttribute("SwordmastersWorldBasePartCount")
    if type(generationSeconds) ~= "number" or generationSeconds <= 0
        or type(generatedPartCount) ~= "number" or generatedPartCount <= 0 then
        table.insert(issues, "world generation timing and part-count metrics")
    end
    local world = Workspace:FindFirstChild("SWORDMASTERS_World")
    if not world then
        table.insert(issues, "SWORDMASTERS_World folder")
    else
        for _, folderName in ipairs({ "Environment", "Buildings", "Interactables", "NPCs", "SpawnedObjects", "DestructionDebris" }) do
            if not world:FindFirstChild(folderName) then
                table.insert(issues, folderName .. " folder")
            end
        end
        local buildings = world:FindFirstChild("Buildings")
        local cottageCount = 0
        if buildings then
            for _, building in ipairs(buildings:GetDescendants()) do
                if building:IsA("Model") and building.Name == "MedievalCottage" then
                    cottageCount += 1
                    for _, requiredPart in ipairs({"Door", "InteriorTableTop", "BedMattress", "StorageChestBase", "StorageChestLid", "HearthStoneBase"}) do
                        if not building:FindFirstChild(requiredPart, true) then
                            table.insert(issues, "cottage " .. requiredPart)
                        end
                    end
                    local door = building:FindFirstChild("Door", true)
                    local doorPrompt = door and door:FindFirstChild("OpenCloseDoor")
                    local doorHinge = door and door:FindFirstChild("InteractiveDoorHinge")
                    local doorHandle = building:FindFirstChild("DoorHandle", true)
                    local handleWeld = doorHandle and doorHandle:FindFirstChild("DoorHandleWeld")
                    if not doorPrompt or not doorPrompt:IsA("ProximityPrompt")
                        or not doorHinge or not doorHinge:IsA("HingeConstraint")
                        or not handleWeld or not handleWeld:IsA("WeldConstraint") then
                        table.insert(issues, "interactive hinged cottage door and attached handle")
                    end
                    local chestBase = building:FindFirstChild("StorageChestBase", true)
                    local chestLid = building:FindFirstChild("StorageChestLid", true)
                    local chestPrompt = chestBase and chestBase:FindFirstChild("OpenCloseChest")
                    local chestHinge = chestLid and chestLid:FindFirstChild("InteractiveChestHinge")
                    if not chestPrompt or not chestPrompt:IsA("ProximityPrompt") or not chestHinge or not chestHinge:IsA("HingeConstraint") then
                        table.insert(issues, "interactive hinged storage chest")
                    end

                    local usableSeats = 0
                    for _, child in ipairs(building:GetDescendants()) do
                        if child:IsA("Seat") and child:GetAttribute("SwordmastersUsableSeat") == true then
                            local seatPrompt = child:FindFirstChild("UseInteriorSeat")
                            if seatPrompt and seatPrompt:IsA("ProximityPrompt") then
                                usableSeats += 1
                            else
                                table.insert(issues, "interior seat interaction prompt")
                            end
                        end
                    end
                    if usableSeats < 2 then
                        table.insert(issues, "two usable cottage bench seats")
                    end
                end
            end
        end
        if cottageCount < 4 then
            table.insert(issues, "four furnished enterable cottages")
        end

        local villageModel = buildings and buildings:FindFirstChild("HeartlandVillage")
        local villageInn = villageModel and villageModel:FindFirstChild("VillageInn")
        local innDoor = villageInn and villageInn:FindFirstChild("Door", true)
        local innPrompt = innDoor and innDoor:FindFirstChild("OpenCloseDoor")
        local innHinge = innDoor and innDoor:FindFirstChild("InteractiveDoorHinge")
        local innSeatCount = 0
        if villageInn then
            for _, child in ipairs(villageInn:GetDescendants()) do
                if child:IsA("Seat") and child:GetAttribute("SwordmastersUsableSeat") == true
                    and child:FindFirstChild("UseInteriorSeat") then
                    innSeatCount += 1
                end
            end
        end
        local publicSeatCount = 0
        if villageModel then
            for _, seatName in ipairs({"VillageSquareBenchNorth", "VillageSquareBenchSouth"}) do
                local seat = villageModel:FindFirstChild(seatName, true)
                local prompt = seat and seat:FindFirstChild("UseInteriorSeat")
                if seat and seat:IsA("Seat") and prompt and prompt:IsA("ProximityPrompt") then
                    publicSeatCount += 1
                end
            end
        end
        if publicSeatCount < 2 then
            table.insert(issues, "two usable village square benches")
        end
        local marketStallCount = 0
        if villageModel then
            for _, child in ipairs(villageModel:GetChildren()) do
                if child:IsA("Model") and string.find(child.Name, "VillageMarketStall") then
                    marketStallCount += 1
                end
            end
        end
        if not villageInn or not villageInn:FindFirstChild("InnInteriorFloor")
            or not villageInn:FindFirstChild("InnTableTop")
            or not innPrompt or not innPrompt:IsA("ProximityPrompt")
            or not innHinge or not innHinge:IsA("HingeConstraint")
            or innSeatCount < 2 or marketStallCount < 2 then
            table.insert(issues, "enterable furnished village inn and two market stalls")
        end

        local hamlet = buildings and buildings:FindFirstChild("NorthfieldHamlet")
        local hamletCottages = 0
        if hamlet then
            for _, child in ipairs(hamlet:GetDescendants()) do
                if child:IsA("Model") and child.Name == "MedievalCottage" then
                    hamletCottages += 1
                end
            end
        end
        local hamletStall = hamlet and hamlet:FindFirstChild("HamletMarketStall")
        local hamletDoor = hamlet and hamlet:FindFirstChild("Door", true)
        local hamletDoorPrompt = hamletDoor and hamletDoor:FindFirstChild("OpenCloseDoor")
        local hamletDoorHinge = hamletDoor and hamletDoor:FindFirstChild("InteractiveDoorHinge")
        if (Workspace:GetAttribute("SwordmastersHamletCount") or 0) < 1
            or (Workspace:GetAttribute("SwordmastersHamletBuildingCount") or 0) < 3
            or hamletCottages < 3 or not hamletStall
            or not hamletDoorPrompt or not hamletDoorPrompt:IsA("ProximityPrompt")
            or not hamletDoorHinge or not hamletDoorHinge:IsA("HingeConstraint") then
            table.insert(issues, "second village hamlet with three cottages and market stall")
        end

        local smithy = villageModel and villageModel:FindFirstChild("VillageSmithy")
        local smithyDoor = smithy and smithy:FindFirstChild("Door", true)
        local smithyPrompt = smithyDoor and smithyDoor:FindFirstChild("OpenCloseDoor")
        local smithyHinge = smithyDoor and smithyDoor:FindFirstChild("InteractiveDoorHinge")
        local smithyGlow = smithy and smithy:FindFirstChild("SmithyFurnaceGlow", true)
        local smithyLight = smithyGlow and smithyGlow:FindFirstChild("SmithyFurnaceLight")
        if not smithy or not smithy:FindFirstChild("SmithyInteriorFloor")
            or not smithy:FindFirstChild("SmithyWorkBench")
            or not smithyPrompt or not smithyPrompt:IsA("ProximityPrompt")
            or not smithyHinge or not smithyHinge:IsA("HingeConstraint")
            or not smithyLight or not smithyLight:IsA("PointLight") then
            table.insert(issues, "enterable village smithy with interior work area and furnace light")
        end

        local castle = buildings and buildings:FindFirstChild("StonehillCastle")
        local castleDoor = castle and castle:FindFirstChild("Door", true)
        local castleDoorPrompt = castleDoor and castleDoor:FindFirstChild("OpenCloseDoor")
        local castleDoorHinge = castleDoor and castleDoor:FindFirstChild("InteractiveDoorHinge")
        local castleKeepSeat = castle and castle:FindFirstChild("CastleKeepThroneSeat", true)
        local castleSeatPrompt = castleKeepSeat and castleKeepSeat:FindFirstChild("UseInteriorSeat")
        local castleTowerCount = 0
        if castle then
            for _, child in ipairs(castle:GetChildren()) do
                if child:IsA("Model") and child.Name == "CastleCornerTower"
                    and child:FindFirstChild("CastleTowerShaft")
                    and child:FindFirstChild("CastleTowerRoof") then
                    castleTowerCount += 1
                end
            end
        end
        if (Workspace:GetAttribute("SwordmastersCastleCount") or 0) < 1
            or not castle or castleTowerCount < 4
            or not castle:FindFirstChild("CastleCourtyard")
            or not castle:FindFirstChild("CastleKeepInteriorFloor")
            or not castle:FindFirstChild("CastleKeepCouncilTable")
            or not castleDoorPrompt or not castleDoorPrompt:IsA("ProximityPrompt")
            or not castleDoorHinge or not castleDoorHinge:IsA("HingeConstraint")
            or not castleKeepSeat or not castleSeatPrompt or not castleSeatPrompt:IsA("ProximityPrompt") then
            table.insert(issues, "stonehill castle with courtyard, four towers, interactive gate, and keep interior")
        end

        local fortress = buildings and buildings:FindFirstChild("RuinedStoneFortress")
        if not fortress then
            table.insert(issues, "ruined fortress landmark")
        else
            for _, requiredPart in ipairs({"KeepInteriorFloor", "KeepWestWall", "KeepEastWall", "KeepRearWall", "KeepFrontLeftWall", "KeepFrontRightWall", "KeepRoof", "KeepThroneSeat", "KeepCouncilTable"}) do
                if not fortress:FindFirstChild(requiredPart, true) then
                    table.insert(issues, "fortress keep interior " .. requiredPart)
                end
            end
            local keepDoor = fortress:FindFirstChild("Door", true)
            local keepDoorPrompt = keepDoor and keepDoor:FindFirstChild("OpenCloseDoor")
            local keepDoorHinge = keepDoor and keepDoor:FindFirstChild("InteractiveDoorHinge")
            if not keepDoorPrompt or not keepDoorPrompt:IsA("ProximityPrompt")
                or not keepDoorHinge or not keepDoorHinge:IsA("HingeConstraint") then
                table.insert(issues, "interactive enterable fortress keep door")
            end
            local throne = fortress:FindFirstChild("KeepThroneSeat", true)
            local thronePrompt = throne and throne:FindFirstChild("UseInteriorSeat")
            if not throne or not throne:IsA("Seat") or not thronePrompt or not thronePrompt:IsA("ProximityPrompt") then
                table.insert(issues, "usable fortress throne seat")
            end
        end

        local npcs = world:FindFirstChild("NPCs")
        local civilianCount = 0
        if npcs then
            for _, npc in ipairs(npcs:GetChildren()) do
                if npc:IsA("Model") and npc:GetAttribute("SwordmastersNPCType") == "Civilian" then
                    local humanoid = npc:FindFirstChildOfClass("Humanoid")
                    local root = npc:FindFirstChild("HumanoidRootPart")
                    local prompt = root and root:FindFirstChild("TalkToVillager")
                    local tunic = npc:FindFirstChild("VillagerTunic")
                    if humanoid and humanoid.RigType == Enum.HumanoidRigType.R6
                        and root and root:IsA("BasePart")
                        and prompt and prompt:IsA("ProximityPrompt")
                        and tunic and tunic:IsA("BasePart")
                        and npc:GetAttribute("SwordmastersAnimationsReady") == true
                        and type(npc:GetAttribute("SwordmastersNPCSchedule")) == "string" then
                        civilianCount += 1
                    else
                        table.insert(issues, "R6 village civilian rig, clothing, animations, and conversation prompt")
                    end
                end
            end
        end
        if civilianCount < 4 then
            table.insert(issues, "four R6 village civilians")
        end

        local spawn = world:FindFirstChild("SwordmastersSpawn")
        if not spawn or not spawn:IsA("SpawnLocation") then
            table.insert(issues, "valid world spawn")
        else
            local environment = world:FindFirstChild("Environment")
            local platform = environment and environment:FindFirstChild("SwordmastersSpawnPlatform")
            if not platform or not platform:IsA("BasePart") then
                table.insert(issues, "solid spawn platform")
            elseif not platform.Anchored or not platform.CanCollide then
                table.insert(issues, "anchored collidable spawn platform")
            elseif spawn.Position.Y - spawn.Size.Y / 2 < platform.Position.Y + platform.Size.Y / 2 - 0.1 then
                table.insert(issues, "spawn location must sit above the spawn platform")
            end
            if not spawn.Enabled or not spawn.Anchored or not spawn.CanCollide then
                table.insert(issues, "enabled, anchored, collidable spawn location")
            end
        end
    end

    local clockTime = Workspace:GetAttribute("SwordmastersClockTime")
    local daylight = Workspace:GetAttribute("SwordmastersDaylight")
    if type(clockTime) ~= "number" or clockTime < 0 or clockTime >= 24 then
        table.insert(issues, "active world clock")
    end
    if type(daylight) ~= "number" or daylight < 0 or daylight > 1 then
        table.insert(issues, "day-night lighting state")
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
    if (Workspace:GetAttribute("SwordmastersRiverSegmentCount") or 0) < 1 then
        table.insert(issues, "generated river")
    end
    local worldForBridge = Workspace:FindFirstChild("SWORDMASTERS_World")
    local buildingsForBridge = worldForBridge and worldForBridge:FindFirstChild("Buildings")
    local bridge = buildingsForBridge and buildingsForBridge:FindFirstChild("RiverStoneBridge")
    if (Workspace:GetAttribute("SwordmastersBridgeCount") or 0) < 1
        or not bridge
        or not bridge:FindFirstChild("BridgeDeck")
        or not bridge:FindFirstChild("BridgeRailLeft")
        or not bridge:FindFirstChild("BridgeRailRight") then
        table.insert(issues, "generated river bridge with deck and rails")
    end

    local worldForRoads = Workspace:FindFirstChild("SWORDMASTERS_World")
    local environmentForRoads = worldForRoads and worldForRoads:FindFirstChild("Environment")
    local roadConnections = environmentForRoads and environmentForRoads:FindFirstChild("RoadConnections")
    local roadConnectionCount = 0
    if roadConnections then
        for _, roadName in ipairs({"RoadToVillage", "RoadToFarmstead", "RoadToHamlet", "RoadToCastle"}) do
            local road = roadConnections:FindFirstChild(roadName)
            local segments = 0
            if road then
                for _, child in ipairs(road:GetChildren()) do
                    if child:IsA("BasePart") and child.Name == "RoadSegment" then
                        segments += 1
                    end
                end
            end
            if segments > 0 then
                roadConnectionCount += 1
            else
                table.insert(issues, "settlement road connection " .. roadName)
            end
        end
    end
    if (Workspace:GetAttribute("SwordmastersRoadConnectionCount") or 0) < 4
        or roadConnectionCount < 4 then
        table.insert(issues, "four connected settlement road spurs")
    end

    local farmstead = buildingsForBridge and buildingsForBridge:FindFirstChild("HeartlandFarmstead")
    local farmBarn = farmstead and farmstead:FindFirstChild("FarmsteadBarn")
    local wheatField = farmstead and farmstead:FindFirstChild("WheatField")
    local barnDoor = farmBarn and farmBarn:FindFirstChild("Door", true)
    local barnPrompt = barnDoor and barnDoor:FindFirstChild("OpenCloseDoor")
    local barnHinge = barnDoor and barnDoor:FindFirstChild("InteractiveDoorHinge")
    if (Workspace:GetAttribute("SwordmastersFarmsteadCount") or 0) < 1
        or not farmBarn or not farmBarn:FindFirstChild("BarnFoundation")
        or not wheatField or not wheatField:FindFirstChild("CropSoil")
        or (Workspace:GetAttribute("SwordmastersFarmCropCount") or 0) < 30
        or not barnPrompt or not barnPrompt:IsA("ProximityPrompt")
        or not barnHinge or not barnHinge:IsA("HingeConstraint") then
        table.insert(issues, "heartland farmstead, wheat field, and interactive barn door")
    end

    local windmill = farmstead and farmstead:FindFirstChild("FarmsteadWindmill")
    local windmillRotor = windmill and windmill:FindFirstChild("WindmillRotorHub")
    local windmillMotor = windmillRotor and windmillRotor:FindFirstChild("WindmillMotor")
    local bladeCount = 0
    if windmill then
        for _, child in ipairs(windmill:GetChildren()) do
            if child:IsA("BasePart") and child.Name == "WindmillBlade"
                and child:FindFirstChild("WindmillBladeWeld") then
                bladeCount += 1
            end
        end
    end
    if (Workspace:GetAttribute("SwordmastersWindmillCount") or 0) < 1
        or not windmillMotor or not windmillMotor:IsA("HingeConstraint")
        or bladeCount < 4 then
        table.insert(issues, "animated four-blade farmstead windmill")
    end
    if (Workspace:GetAttribute("SwordmastersVillageBuildingCount") or 0) < 4 then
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
