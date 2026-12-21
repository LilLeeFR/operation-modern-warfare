local Players=game:GetService("Players")
local UserInputService=game:GetService("UserInputService")
local ContextActionService=game:GetService("ContextActionService")
local GuiService=game:GetService("GuiService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RemoteNames=require(ReplicatedStorage.Shared.RemoteNames)
local WeaponConfig=require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Config=require(ReplicatedStorage.Shared.Config.PlayerSystemsConfig)
local CursorController=require(script.Parent.CursorController)

local Controller={}
local player=Players.LocalPlayer
local request,stateRemote,commandRemote,profile,gui,panel,hotbar
local hotbarButtons={}
local initialized=false
local selectedTab="PROFILE"
local panelScale
local hotbarScale
local viewportConnection

local function addLabel(text,height)
    local l=Instance.new("TextLabel")
    l.BackgroundTransparency=1
    l.Size=UDim2.new(1,-12,0,height or 24)
    l.Font=Enum.Font.GothamBold
    l.Text=text
    l.TextSize=12
    l.TextColor3=Color3.fromRGB(220,230,234)
    l.TextXAlignment=Enum.TextXAlignment.Left
    l.TextWrapped=true
    l.Parent=panel
    return l
end

local function addButton(text,callback)
    local b=Instance.new("TextButton")
    b.Size=UDim2.new(1,-12,0,30)
    b.BackgroundColor3=Color3.fromRGB(38,49,56)
    b.BorderSizePixel=0
    b.AutoButtonColor=true
    b.Selectable=true
    b.Text=text
    b.TextColor3=Color3.fromRGB(235,240,242)
    b.TextSize=12
    b.Font=Enum.Font.GothamMedium
    b.Parent=panel
    b.Selectable=true
    b.AutoButtonColor=true
    b.Activated:Connect(callback)
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,5)
    corner.Parent=b
    local stroke=Instance.new("UIStroke")
    stroke.Color=Color3.fromRGB(116,145,125)
    stroke.Transparency=0.7
    stroke.Thickness=1
    stroke.Parent=b
    b.SelectionGained:Connect(function() stroke.Transparency=0.15 end)
    b.SelectionLost:Connect(function() stroke.Transparency=0.7 end)
    return b
end

local function renderHotbar()
    if not profile then return end
    for item,button in hotbarButtons do
        local count=profile.Inventory[item] or 0
        local slot=({Medkit=1,ArmorPlate=2,AmmoCrate=3,SmokeGrenade=4})[item]
        local gamepadHint=({"↑","→","↓","←"})[slot]
        button.Text=tostring(slot).." / "..gamepadHint.."  |  "..item.."\n"..tostring(count).." remaining"
        button.TextColor3=count>0 and Color3.fromRGB(242,246,248) or Color3.fromRGB(135,145,150)
        button.BackgroundColor3=count>0 and Color3.fromRGB(42,57,62) or Color3.fromRGB(25,31,35)
    end
end

local function createHotbar()
    hotbar=Instance.new("Frame")
    hotbar.Name="InventoryHotbar"
    hotbar.AnchorPoint=Vector2.new(0.5,1)
    hotbar.Position=UDim2.new(0.5,0,1,-18)
    hotbar.Size=UDim2.fromOffset(440,68)
    hotbar.BackgroundColor3=Color3.fromRGB(12,18,22)
    hotbar.BackgroundTransparency=0.12
    hotbar.BorderSizePixel=0
    hotbar.Parent=gui
    hotbarScale=Instance.new("UIScale")
    hotbarScale.Name="ResponsiveScale"
    hotbarScale.Parent=hotbar
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,8)
    corner.Parent=hotbar
    local layout=Instance.new("UIListLayout")
    layout.FillDirection=Enum.FillDirection.Horizontal
    layout.HorizontalAlignment=Enum.HorizontalAlignment.Center
    layout.VerticalAlignment=Enum.VerticalAlignment.Center
    layout.Padding=UDim.new(0,6)
    layout.Parent=hotbar
    for _,item in {"Medkit","ArmorPlate","AmmoCrate","SmokeGrenade"} do
        local button=Instance.new("TextButton")
        button.Name=item
        button.Size=UDim2.fromOffset(102,54)
        button.BackgroundColor3=Color3.fromRGB(42,57,62)
        button.BorderSizePixel=0
        button.Font=Enum.Font.GothamBold
        button.Text=item.."\n..."
        button.TextSize=12
        button.TextWrapped=true
        button.TextColor3=Color3.fromRGB(242,246,248)
        button.Parent=hotbar
        local buttonCorner=Instance.new("UICorner")
        buttonCorner.CornerRadius=UDim.new(0,6)
        buttonCorner.Parent=button
        button.Activated:Connect(function()
            if profile and (profile.Inventory[item] or 0)>0 then
                request:FireServer("UseItem",item)
            end
        end)
        hotbarButtons[item]=button
    end
end

local setPanelVisible

local function render()
    if not profile or not panel then return end
    renderHotbar()
    for _,child in panel:GetChildren() do
        if child:IsA("GuiObject") and not child:IsA("UIListLayout") then child:Destroy() end
    end
    addLabel("SOLDIER COMMAND CENTER",32)
    addLabel(string.format("LEVEL %d  |  %d / %d XP  |  %d KILLS  /  %d DEATHS",profile.Level,profile.XP,profile.XPToNextLevel,profile.Kills,profile.Deaths),28)
    local tabs=Instance.new("Frame")
    tabs.Name="CategoryTabs"
    tabs.Size=UDim2.new(1,-12,0,38)
    tabs.BackgroundTransparency=1
    tabs.Parent=panel
    local tabLayout=Instance.new("UIListLayout")
    tabLayout.FillDirection=Enum.FillDirection.Horizontal
    tabLayout.HorizontalAlignment=Enum.HorizontalAlignment.Center
    tabLayout.VerticalAlignment=Enum.VerticalAlignment.Center
    tabLayout.Padding=UDim.new(0,4)
    tabLayout.Parent=tabs
    local tabNames={"PROFILE","LOADOUT","INVENTORY","SQUAD","TRAINING"}
    for _,tabName in tabNames do
        local tab=Instance.new("TextButton")
        tab.Name=tabName.."Tab"
        tab.Size=UDim2.new(0.2,-4,1,0)
        tab.BackgroundColor3=selectedTab==tabName and Color3.fromRGB(55,104,83) or Color3.fromRGB(30,42,47)
        tab.BorderSizePixel=0
        tab.Text=tabName
        tab.TextColor3=Color3.fromRGB(238,244,239)
        tab.TextSize=10
        tab.Font=Enum.Font.GothamBold
        tab.TextWrapped=true
        tab.AutoButtonColor=true
        tab.Selectable=true
        tab.Parent=tabs
        Instance.new("UICorner",tab).CornerRadius=UDim.new(0,5)
        tab.Activated:Connect(function()
            selectedTab=tabName
            render()
            task.defer(function()
                local playerGui = player:FindFirstChildOfClass("PlayerGui")
                if not panel.Visible or not playerGui or not panel:IsDescendantOf(playerGui) then return end
                for _,descendant in panel:GetDescendants() do
                    if descendant:IsA("GuiButton") and descendant.Selectable and descendant.Visible
                        and descendant:IsDescendantOf(playerGui) then
                        GuiService.SelectedObject=descendant
                        return
                    end
                end
            end)
        end)
    end
    addLabel("KILLS CONFIRMED  "..tostring(profile.Kills).."     DEATHS  "..tostring(profile.Deaths).."     SHOTS  "..tostring(profile.ShotsFired),22)
    if selectedTab=="PROFILE" then
        addLabel("SOLDIER CLASS",24)
        for classId,class in Config.Classes do
            addButton((profile.Class==classId and "✓  " or "")..classId.." — "..class.Description,function()
                request:FireServer("SelectClass",classId)
            end)
        end
        addLabel("UNIFORM",24)
        for _,uniform in {"Olive","Desert","Urban"} do
            addButton((profile.Uniform==uniform and "✓  " or "")..uniform,function()
                request:FireServer("SelectUniform",uniform)
            end)
        end
        addLabel("PROTECTIVE EQUIPMENT",24)
        local options={
            {Slot="Helmet",Items={"CombatHelmet","LightHelmet"}},
            {Slot="Vest",Items={"StandardVest","HeavyVest","ReconVest"}},
            {Slot="Backpack",Items={"FieldPack","AssaultPack","MedicalPack"}},
        }
        for _,entry in options do
            addLabel(entry.Slot,20)
            for _,item in entry.Items do
                addButton(item..(profile.Equipment[entry.Slot]==item and "  ✓ EQUIPPED" or ""),function()
                    request:FireServer("Equip",{Slot=entry.Slot,Item=item})
                end)
            end
        end
    elseif selectedTab=="LOADOUT" then
        addLabel("SAVED LOADOUTS",24)
        addLabel("Save or restore your class, uniform, equipment and weapon configuration.",34)
        for slot=1,3 do
            local saved=profile.Loadouts[slot]
            local savedName=saved and (saved.Class.." / "..(WeaponConfig.Weapons[saved.WeaponId] and WeaponConfig.Weapons[saved.WeaponId].Name or saved.WeaponId)) or "EMPTY"
            addButton("SAVE SLOT "..slot.."  |  "..savedName,function() request:FireServer("SaveLoadout",slot) end)
            addButton("LOAD SLOT "..slot,function() request:FireServer("LoadLoadout",slot) end)
        end
        addLabel("WEAPON UNLOCKS",24)
        addLabel("Unlocked: "..table.concat(profile.UnlockedWeapons,", "),64)
        addLabel("WEAPON MASTERY",24)
        if next(profile.WeaponMastery) then
            for weaponId,shots in profile.WeaponMastery do
                addLabel(weaponId.." — "..tostring(shots).." shots",20)
            end
        else
            addLabel("No weapon mastery recorded yet.",24)
        end
        addLabel("ACHIEVEMENTS",24)
        if #profile.Achievements>0 then
            for _,id in profile.Achievements do
                local achievement=Config.Achievements[id]
                addLabel(achievement and (achievement.Name.." — "..achievement.Description) or id,34)
            end
        else
            addLabel("No achievements earned yet.",28)
        end
    elseif selectedTab=="INVENTORY" then
        addLabel("TACTICAL INVENTORY",24)
        addLabel("Use the four numbered slots at the bottom of your screen, or select an item below.",38)
        for _,entry in {{1,"Medkit"},{2,"ArmorPlate"},{3,"AmmoCrate"},{4,"SmokeGrenade"}} do
            local slot,item=entry[1],entry[2]
            local count=profile.Inventory[item] or 0
            addButton(string.format("SLOT %d  |  %s  |  %d REMAINING",slot,item,count),function()
                if count>0 then request:FireServer("UseItem",item) end
            end)
        end
        addLabel("Consumables replenish on respawn according to the selected loadout.",32)
    elseif selectedTab=="SQUAD" then
        if player:GetAttribute("InMatch") == true then
            addLabel("SQUAD ORDERS",24)
            addLabel("Issue tactical orders to your friendly AI soldiers.",32)
            for _,command in {"Follow","Hold","Defend","Attack","Regroup","Move","Support","Protect","EnterVehicle","ExitVehicle"} do
                addButton("ORDER  /  "..string.upper(command),function()
                    if commandRemote then commandRemote:FireServer(command) end
                end)
            end
            addLabel("CALL IN SUPPORT",24)
            addButton("REQUEST ARTILLERY SUPPORT",function() request:FireServer("RequestArtillery") end)
            addButton("REQUEST AIR SUPPORT",function() request:FireServer("RequestAirSupport") end)
            addLabel("RADIO CALLOUTS",24)
            for _,callout in {{"EnemySpotted","ENEMY SPOTTED"},{"NeedMedic","NEED MEDIC"},{"NeedAmmo","NEED AMMO"},{"Regroup","REGROUP"},{"Defend","DEFEND THIS POSITION"}} do
                addButton("RADIO  /  "..callout[2],function() request:FireServer("RadioCallout",callout[1]) end)
            end
            addLabel("AI DIFFICULTY",24)
            for _,difficulty in {"Easy","Normal","Hard","Expert","Adaptive"} do
                addButton("DIFFICULTY  /  "..string.upper(difficulty),function()
                    if commandRemote then commandRemote:FireServer("Difficulty:"..difficulty) end
                end)
            end
        else
            addLabel("SQUAD COMMANDS ARE AVAILABLE AFTER DEPLOYMENT.",48)
        end
    elseif selectedTab=="TRAINING" then
        addLabel("TRAINING & PRACTICE",24)
        addLabel("Practice movement, aiming, weapon handling and equipment before deploying.",42)
        addButton("ENTER TRAINING RANGE",function() request:FireServer("Training") end)
        addButton("RETURN FROM TRAINING",function() request:FireServer("ReturnFromTraining") end)
    end
    addButton("CLOSE COMMAND CENTER  /  SELECT",function() setPanelVisible(false) end)
end

setPanelVisible = function(visible)
    if not panel then return end
    panel.Visible=visible
    CursorController.SetMenuOpen("Soldier",visible)
    if visible then
        request:FireServer("Sync")
        render()
        task.defer(function()
            if not panel.Visible then return end
            for _,descendant in panel:GetDescendants() do
                if descendant:IsA("GuiButton") and descendant.Selectable and descendant.Visible then
                    GuiService.SelectedObject=descendant
                    break
                end
            end
        end)
    end
end

local function toggle()
    if panel then setPanelVisible(not panel.Visible) end
end

function Controller.OpenMenu()
    if panel then setPanelVisible(true) end
end

function Controller.CloseMenu()
    if panel then setPanelVisible(false) end
end

function Controller.Initialize()
    if initialized then return end
    initialized=true
    local remotes=ReplicatedStorage:WaitForChild("Remotes")
    request=remotes:WaitForChild(RemoteNames.PlayerSystemsRequest)
    stateRemote=remotes:WaitForChild(RemoteNames.PlayerSystemsState)
    commandRemote=remotes:WaitForChild(RemoteNames.AICommandRequest)
    gui=Instance.new("ScreenGui")
    gui.Name="OMW_PlayerSystems"
    gui.ResetOnSpawn=false
    gui.IgnoreGuiInset=true
    panel=Instance.new("ScrollingFrame")
    panel.Name="PlayerSystemsPanel"
    panel.Size=UDim2.fromOffset(460,620)
    panel.Position=UDim2.new(0,18,0.5,-310)
    panel.BackgroundColor3=Color3.fromRGB(15,21,26)
    panel.BackgroundTransparency=0.06
    panel.BorderSizePixel=0
    panel.ScrollBarThickness=6
    panel.CanvasSize=UDim2.fromOffset(0,0)
    panel.Visible=false
    panel.Parent=gui
    panelScale=Instance.new("UIScale")
    panelScale.Name="ResponsiveScale"
    panelScale.Parent=panel
    local function updateResponsiveScale()
        local camera=workspace.CurrentCamera
        if not camera then return end
        local viewport=camera.ViewportSize
        local panelFit=math.min((viewport.X*0.92)/460,(viewport.Y*0.86)/620)
        panelScale.Scale=math.clamp(panelFit,0.5,1)
        if hotbarScale then hotbarScale.Scale=math.clamp((viewport.X*0.94)/440,0.55,1) end
    end
    updateResponsiveScale()
    if viewportConnection then viewportConnection:Disconnect() end
    local camera=workspace.CurrentCamera
    if camera then viewportConnection=camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveScale) end
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(updateResponsiveScale)
    local layout=Instance.new("UIListLayout")
    layout.Padding=UDim.new(0,4)
    layout.Parent=panel
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        panel.CanvasSize=UDim2.fromOffset(0,layout.AbsoluteContentSize.Y+12)
    end)
    noticeLabel=Instance.new("TextLabel")
    noticeLabel.Name="SystemNotification"
    noticeLabel.AnchorPoint=Vector2.new(0.5,0)
    noticeLabel.Position=UDim2.new(0.5,0,0,116)
    noticeLabel.Size=UDim2.fromOffset(390,42)
    noticeLabel.BackgroundColor3=Color3.fromRGB(12,19,25)
    noticeLabel.BackgroundTransparency=0.12
    noticeLabel.BorderSizePixel=0
    noticeLabel.Font=Enum.Font.GothamBold
    noticeLabel.TextColor3=Color3.fromRGB(245,247,249)
    noticeLabel.TextSize=14
    noticeLabel.TextWrapped=true
    noticeLabel.Visible=false
    noticeLabel.Parent=gui
    Instance.new("UICorner",noticeLabel).CornerRadius=UDim.new(0,7)
    gui.Parent=player:WaitForChild("PlayerGui")
    createHotbar()
    updateResponsiveScale()
    stateRemote.OnClientEvent:Connect(function(kind,data)
        if kind=="Profile" and typeof(data)=="table" then
            profile=data
            renderHotbar()
            if panel.Visible then render() end
        elseif kind=="Notification" and typeof(data)=="table" then
            noticeToken+=1
            local token=noticeToken
            noticeLabel.Text=tostring(data.Message or "")
            noticeLabel.Visible=true
            task.delay(4,function()
                if token==noticeToken and noticeLabel then noticeLabel.Visible=false end
            end)
        end
    end)
    request:FireServer("Sync")
    UserInputService.InputBegan:Connect(function(input,processed)
        if input.KeyCode==Enum.KeyCode.Escape and panel.Visible then
            setPanelVisible(false)
            return
        end
        if not processed and input.KeyCode==Enum.KeyCode.K then toggle() end
        if not processed and profile then
            local itemByKey={
                [Enum.KeyCode.One]="Medkit",
                [Enum.KeyCode.Two]="ArmorPlate",
                [Enum.KeyCode.Three]="AmmoCrate",
                [Enum.KeyCode.Four]="SmokeGrenade",
            }
            local item=itemByKey[input.KeyCode]
            if item and (profile.Inventory[item] or 0)>0 then
                request:FireServer("UseItem",item)
            end
        end
    end)
    ContextActionService:BindAction("OMW_PlayerSystemsMenu",function(_,state)
        if state==Enum.UserInputState.Begin then toggle() end
        return Enum.ContextActionResult.Sink
    end,true,Enum.KeyCode.ButtonR3)
    ContextActionService:SetTitle("OMW_PlayerSystemsMenu","SOLDIER")
    local consumableKeys={
        {Name="Medkit",Key=Enum.KeyCode.DPadUp},
        {Name="ArmorPlate",Key=Enum.KeyCode.DPadRight},
        {Name="AmmoCrate",Key=Enum.KeyCode.DPadDown},
        {Name="SmokeGrenade",Key=Enum.KeyCode.DPadLeft},
    }
    for _,entry in consumableKeys do
        local actionName="OMW_Use_"..entry.Name
        ContextActionService:BindAction(actionName,function(_,state)
            if state~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
            if panel.Visible then return Enum.ContextActionResult.Pass end
            if player:GetAttribute("InMatch")==true and profile and (profile.Inventory[entry.Name] or 0)>0 then
                request:FireServer("UseItem",entry.Name)
                return Enum.ContextActionResult.Sink
            end
            return Enum.ContextActionResult.Pass
        end,false,entry.Key)
    end
    ContextActionService:BindActionAtPriority("OMW_SoldierMenuBack",function(_,state)
        if state==Enum.UserInputState.Begin and panel.Visible then
            setPanelVisible(false)
            return Enum.ContextActionResult.Sink
        end
        return Enum.ContextActionResult.Pass
    end,false,3500,Enum.KeyCode.ButtonB,Enum.KeyCode.Escape)
end

return Controller
