local Players=game:GetService("Players")
local UserInputService=game:GetService("UserInputService")
local ContextActionService=game:GetService("ContextActionService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RemoteNames=require(ReplicatedStorage.Shared.RemoteNames)
local WeaponConfig=require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Config=require(ReplicatedStorage.Shared.Config.PlayerSystemsConfig)
local CursorController=require(script.Parent.CursorController)

local Controller={}
local player=Players.LocalPlayer
local request,stateRemote,profile,gui,panel,hotbar
local hotbarButtons={}
local initialized=false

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
    b.Text=text
    b.TextColor3=Color3.fromRGB(235,240,242)
    b.TextSize=12
    b.Font=Enum.Font.GothamMedium
    b.Parent=panel
    b.Activated:Connect(callback)
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,5)
    corner.Parent=b
    return b
end

local function render()
    if not profile or not panel then return end
    renderHotbar()
    for _,child in panel:GetChildren() do
        if child:IsA("GuiObject") and not child:IsA("UIListLayout") then child:Destroy() end
    end
    addLabel(string.format("SOLDIER PROFILE  |  LEVEL %d  |  %d / %d XP",profile.Level,profile.XP,profile.XPToNextLevel),28)
    addLabel(string.format("KILLS %d     DEATHS %d     SHOTS %d",profile.Kills,profile.Deaths,profile.ShotsFired),22)
    addLabel("CLASS",22)
    for classId,class in Config.Classes do
        addButton((profile.Class==classId and "✓ " or "")..classId.." — "..class.Description,function()
            request:FireServer("SelectClass",classId)
        end)
    end
    addLabel("UNIFORM",22)
    for _,uniform in {"Olive","Desert","Urban"} do
        addButton((profile.Uniform==uniform and "✓ " or "")..uniform,function()
            request:FireServer("SelectUniform",uniform)
        end)
    end
    addLabel("INVENTORY — select an item to use",22)
    for _,item in {"Medkit","ArmorPlate","AmmoCrate","SmokeGrenade"} do
        addButton(item.."  x"..tostring(profile.Inventory[item] or 0),function()
            request:FireServer("UseItem",item)
        end)
    end
    addLabel("EQUIPMENT",22)
    local options={
        {Slot="Helmet",Items={"CombatHelmet","LightHelmet"}},
        {Slot="Vest",Items={"StandardVest","HeavyVest","ReconVest"}},
        {Slot="Backpack",Items={"FieldPack","AssaultPack","MedicalPack"}},
    }
    for _,entry in options do
        for _,item in entry.Items do
            addButton(entry.Slot..": "..item..(profile.Equipment[entry.Slot]==item and " ✓" or ""),function()
                request:FireServer("Equip",{Slot=entry.Slot,Item=item})
            end)
        end
    end
    addLabel("SAVED LOADOUTS — save current class, uniform, and weapon",34)
    for slot=1,3 do
        local saved=profile.Loadouts[slot]
        local savedName=saved and (saved.Class.." / "..(WeaponConfig.Weapons[saved.WeaponId] and WeaponConfig.Weapons[saved.WeaponId].Name or saved.WeaponId)) or "EMPTY"
        addButton("SAVE SLOT "..slot.."  |  "..savedName,function() request:FireServer("SaveLoadout",slot) end)
        addButton("LOAD SLOT "..slot,function() request:FireServer("LoadLoadout",slot) end)
    end
    addLabel("WEAPON UNLOCKS / MASTERY",22)
    addLabel("Unlocked: "..table.concat(profile.UnlockedWeapons,", "),52)
    if next(profile.WeaponMastery) then
        for weaponId,shots in profile.WeaponMastery do
            addLabel(weaponId.." — "..tostring(shots).." shots",20)
        end
    else
        addLabel("No weapon mastery recorded yet.",24)
    end
    addLabel("ACHIEVEMENTS",22)
    if #profile.Achievements>0 then
        for _,id in profile.Achievements do
            local achievement=Config.Achievements[id]
            addLabel(achievement and (achievement.Name.." — "..achievement.Description) or id,32)
        end
    else
        addLabel("No achievements earned yet.",28)
    end
    addButton("ENTER TRAINING RANGE",function() request:FireServer("Training") end)
    addButton("RETURN FROM TRAINING",function() request:FireServer("ReturnFromTraining") end)
end

local function setPanelVisible(visible)
    if not panel then return end
    panel.Visible=visible
    CursorController.SetMenuOpen("Soldier",visible)
    if visible then
        request:FireServer("Sync")
        render()
    end
end

local function toggle()
    if panel then setPanelVisible(not panel.Visible) end
end

function Controller.Initialize()
    if initialized then return end
    initialized=true
    local remotes=ReplicatedStorage:WaitForChild("Remotes")
    request=remotes:WaitForChild(RemoteNames.PlayerSystemsRequest)
    stateRemote=remotes:WaitForChild(RemoteNames.PlayerSystemsState)
    gui=Instance.new("ScreenGui")
    gui.Name="OMW_PlayerSystems"
    gui.ResetOnSpawn=false
    gui.IgnoreGuiInset=true
    panel=Instance.new("ScrollingFrame")
    panel.Name="PlayerSystemsPanel"
    panel.Size=UDim2.fromOffset(340,560)
    panel.Position=UDim2.new(0,18,0.5,-280)
    panel.BackgroundColor3=Color3.fromRGB(15,21,26)
    panel.BackgroundTransparency=0.06
    panel.BorderSizePixel=0
    panel.ScrollBarThickness=6
    panel.CanvasSize=UDim2.fromOffset(0,0)
    panel.Visible=false
    panel.Parent=gui
    local layout=Instance.new("UIListLayout")
    layout.Padding=UDim.new(0,4)
    layout.Parent=panel
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        panel.CanvasSize=UDim2.fromOffset(0,layout.AbsoluteContentSize.Y+12)
    end)
    gui.Parent=player:WaitForChild("PlayerGui")
    createHotbar()
    stateRemote.OnClientEvent:Connect(function(kind,data)
        if kind=="Profile" and typeof(data)=="table" then
            profile=data
            renderHotbar()
            if panel.Visible then render() end
        end
    end)
    request:FireServer("Sync")
    UserInputService.InputBegan:Connect(function(input,processed)
        if input.KeyCode==Enum.KeyCode.Escape and panel.Visible then
            setPanelVisible(false)
            return
        end
        if not processed and input.KeyCode==Enum.KeyCode.K then toggle() end
    end)
    ContextActionService:BindAction("OMW_PlayerSystemsMenu",function(_,state)
        if state==Enum.UserInputState.Begin then toggle() end
        return Enum.ContextActionResult.Sink
    end,true,Enum.KeyCode.ButtonSelect)
    ContextActionService:SetTitle("OMW_PlayerSystemsMenu","SOLDIER")
end

return Controller
