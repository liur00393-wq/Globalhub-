-- Universal Hub by Script Team
-- No key required. Rayfield UI.
-- Use on alt account. Some functions may be blocked by game anti-cheat.

if getgenv().UniversalHubLoaded then
    game.Players.LocalPlayer:Kick("Universal Hub already loaded.")
    return
end
getgenv().UniversalHubLoaded = true

-- ==================== RAYFIELD ====================
local Rayfield
local mirrors = {
    "https://sirius.menu/rayfield",
    "https://raw.githubusercontent.com/Footagesus/Rayfield/main/Rayfield.lua",
    "https://raw.githubusercontent.com/Footagesus/Rayfield/main/init.lua"
}
for _, url in ipairs(mirrors) do
    local ok, res = pcall(function() return loadstring(game:HttpGet(url))() end)
    if ok and res then Rayfield = res break end
end
if not Rayfield then
    game.Players.LocalPlayer:Kick("Rayfield failed to load. Check VPN/network.")
    return
end

local Window = Rayfield:CreateWindow({
    Name = "Universal Hub | Script Team",
    LoadingTitle = "Universal Hub",
    LoadingSubtitle = "No key required",
    Theme = "Default",
    ToggleUIKeybind = "K",
    ConfigurationSaving = { Enabled = false },
    KeySystem = false
})

-- ==================== SERVICES ====================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer

-- ==================== SETTINGS ====================
local Settings = {
    -- Movement
    SpeedEnabled = false,
    SpeedValue = 60,
    JumpEnabled = false,
    JumpPower = 120,
    InfiniteJump = false,
    FlyEnabled = false,
    FlySpeed = 50,
    Noclip = false,
    AntiFling = true,
    AntiRagdoll = true,

    -- Visuals
    ESPPlayers = false,
    ESPCustom = false,
    CustomESPName = "Egg",
    Fullbright = false,
    FOV = 70,

    -- Combat
    Aimbot = false,
    AimbotFOV = 120,
    AimbotSmooth = 0.25,
    AimbotCheckWalls = true,
    HitboxEnabled = false,
    HitboxSize = 2,

    -- Teleports
    SelectedPlayer = "None",
    CoordX = "0",
    CoordY = "10",
    CoordZ = "0",

    -- Misc
    AutoInteract = false,
    InteractRange = 20,
    Godmode = false,
    Invisible = false,
    AntiAFK = true
}

local origFOV = Workspace.CurrentCamera and Workspace.CurrentCamera.FieldOfView or 70
local origLighting = {
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime,
    FogEnd = Lighting.FogEnd,
    GlobalShadows = Lighting.GlobalShadows
}

local character, hrp, humanoid
local function refreshChar()
    character = player.Character or player.CharacterAdded:Wait()
    hrp = character:WaitForChild("HumanoidRootPart", 10)
    humanoid = character:WaitForChild("Humanoid", 10)
end
pcall(refreshChar)
player.CharacterAdded:Connect(function(c)
    character = c
    hrp = c:WaitForChild("HumanoidRootPart", 10)
    humanoid = c:WaitForChild("Humanoid", 10)
    -- reset fly
    if flyBV then flyBV:Destroy() flyBV = nil end
end)

-- ==================== HELPERS ====================
local function getPart(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then return obj end
    if obj:IsA("Model") or obj:IsA("Folder") or obj:IsA("Accessory") then
        return obj:FindFirstChildWhichIsA("BasePart", true)
    end
    return nil
end

local function distTo(part)
    if not part or not hrp or not hrp.Parent then return math.huge end
    return (hrp.Position - part.Position).Magnitude
end

-- ==================== FLY ====================
local flyBV, flyConn
local flyUp = false

local function startFly()
    if flyBV or not hrp then return end
    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = hrp
    flyConn = RunService.RenderStepped:Connect(function()
        if not Settings.FlyEnabled or not hrp then return end
        local moveDir = humanoid and humanoid.MoveDirection or Vector3.zero
        local vertical = 0
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) or flyUp then vertical = 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vertical = -1 end
        if flyBV then
            flyBV.Velocity = moveDir * Settings.FlySpeed + Vector3.new(0, vertical * Settings.FlySpeed, 0)
        end
    end)
end

local function stopFly()
    if flyConn then flyConn:Disconnect() flyConn = nil end
    if flyBV then flyBV:Destroy() flyBV = nil end
end

UserInputService.JumpRequest:Connect(function()
    if Settings.FlyEnabled then
        flyUp = true
        task.delay(0.15, function() flyUp = false end)
    end
    if Settings.InfiniteJump and humanoid then
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

-- ==================== NOCLIP ====================
local function updateNoclip()
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            if Settings.Noclip then
                if not part:GetAttribute("OrigCanCollide") then
                    part:SetAttribute("OrigCanCollide", part.CanCollide)
                end
                part.CanCollide = false
            else
                local orig = part:GetAttribute("OrigCanCollide")
                if orig ~= nil then
                    part.CanCollide = orig
                    part:SetAttribute("OrigCanCollide", nil)
                end
            end
        end
    end
end

-- ==================== INVISIBLE ====================
local function updateInvisible()
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
            if Settings.Invisible then
                if not part:GetAttribute("OrigLTM") then
                    part:SetAttribute("OrigLTM", part.LocalTransparencyModifier)
                end
                part.LocalTransparencyModifier = 1
            else
                local orig = part:GetAttribute("OrigLTM")
                if orig ~= nil then
                    part.LocalTransparencyModifier = orig
                    part:SetAttribute("OrigLTM", nil)
                end
            end
        end
    end
end

-- ==================== ESP ====================
local espFolder = Instance.new("Folder")
espFolder.Name = "UniversalESP"
espFolder.Parent = Workspace
local espTable = {}
local customESPTable = {}

local function clearESP()
    espFolder:ClearAllChildren()
    espTable = {}
    customESPTable = {}
end

local function createPlayerESP(plr)
    local char = plr.Character
    if not char then return end
    local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    if not head then return end

    local bill = Instance.new("BillboardGui")
    bill.Name = "ESP_" .. plr.Name
    bill.Size = UDim2.new(0, 140, 0, 40)
    bill.AlwaysOnTop = true
    bill.Adornee = head
    bill.Parent = espFolder

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(255, 80, 80)
    label.TextStrokeTransparency = 0
    label.TextScaled = true
    label.Parent = bill

    local hl = Instance.new("Highlight")
    hl.Adornee = char
    hl.FillColor = Color3.fromRGB(255, 80, 80)
    hl.OutlineColor = Color3.new(1, 1, 1)
    hl.Parent = char

    espTable[plr] = {bill = bill, hl = hl, label = label}
end

local function updatePlayerESP()
    if not Settings.ESPPlayers then
        for plr, data in pairs(espTable) do
            if data.bill then data.bill:Destroy() end
            if data.hl then data.hl:Destroy() end
            espTable[plr] = nil
        end
        return
    end

    for plr, data in pairs(espTable) do
        if not plr.Parent or not plr.Character or not data.hl or not data.hl.Parent then
            if data.bill then data.bill:Destroy() end
            if data.hl then data.hl:Destroy() end
            espTable[plr] = nil
        end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player and plr.Character then
            if not espTable[plr] or not espTable[plr].hl or not espTable[plr].hl.Parent then
                createPlayerESP(plr)
            end
            local data = espTable[plr]
            if data and data.label then
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChild("HumanoidRootPart")
                local dist = head and hrp and (hrp.Position - head.Position).Magnitude or 0
                local health = hum and math.floor(hum.Health) or 0
                data.label.Text = string.format("%s | %d HP | %.0fm", plr.Name, health, dist)
            end
        end
    end
end

local function updateCustomESP()
    if not Settings.ESPCustom then
        for obj, data in pairs(customESPTable) do
            if data.bill then data.bill:Destroy() end
            if data.hl then data.hl:Destroy() end
            customESPTable[obj] = nil
        end
        return
    end

    -- periodic rebuild
    for obj, data in pairs(customESPTable) do
        if not obj or not obj.Parent then
            if data.bill then data.bill:Destroy() end
            if data.hl then data.hl:Destroy() end
            customESPTable[obj] = nil
        end
    end

    local count = 0
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if count >= 50 then break end
        if (obj:IsA("Model") or obj:IsA("BasePart")) and obj.Name:lower():find(Settings.CustomESPName:lower(), 1, true) then
            if not customESPTable[obj] then
                local part = getPart(obj)
                if part then
                    local bill = Instance.new("BillboardGui")
                    bill.Size = UDim2.new(0, 100, 0, 30)
                    bill.AlwaysOnTop = true
                    bill.Adornee = part
                    bill.Parent = espFolder
                    local label = Instance.new("TextLabel")
                    label.Size = UDim2.new(1,0,1,0)
                    label.BackgroundTransparency = 1
                    label.TextColor3 = Color3.fromRGB(80, 255, 120)
                    label.TextStrokeTransparency = 0
                    label.TextScaled = true
                    label.Text = obj.Name
                    label.Parent = bill
                    local hl = Instance.new("Highlight")
                    hl.Adornee = obj
                    hl.FillColor = Color3.fromRGB(80, 255, 120)
                    hl.OutlineColor = Color3.new(1,1,1)
                    hl.Parent = obj
                    customESPTable[obj] = {bill = bill, hl = hl}
                end
            end
            count += 1
        end
    end
end

-- ==================== AIMBOT ====================
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Blacklist

local function getClosestPlayerInFOV()
    local camera = Workspace.CurrentCamera
    if not camera then return nil end
    local screenCenter = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
    local closest, closestDist = nil, math.huge

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player and plr.Character then
            local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChild("HumanoidRootPart")
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if head and hum and hum.Health > 0 then
                local pos, onScreen = camera:WorldToViewportPoint(head.Position)
                if onScreen then
                    local dist = (screenCenter - Vector2.new(pos.X, pos.Y)).Magnitude
                    if dist <= Settings.AimbotFOV and dist < closestDist then
                        if Settings.AimbotCheckWalls then
                            rayParams.FilterDescendantsInstances = {player.Character}
                            local result = Workspace:Raycast(camera.CFrame.Position, head.Position - camera.CFrame.Position, rayParams)
                            if result and not result.Instance:IsDescendantOf(plr.Character) then
                                continue
                            end
                        end
                        closest = head
                        closestDist = dist
                    end
                end
            end
        end
    end
    return closest
end

RunService.RenderStepped:Connect(function()
    if not Settings.Aimbot then return end
    local target = getClosestPlayerInFOV()
    if target then
        local camera = Workspace.CurrentCamera
        local newCF = CFrame.new(camera.CFrame.Position, target.Position)
        camera.CFrame = camera.CFrame:Lerp(newCF, Settings.AimbotSmooth)
    end
end)

-- ==================== HITBOX EXPANDER ====================
local function updateHitbox()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player and plr.Character then
            for _, part in ipairs(plr.Character:GetDescendants()) do
                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                    if Settings.HitboxEnabled then
                        if not part:GetAttribute("OrigSize") then
                            part:SetAttribute("OrigSize", part.Size)
                        end
                        local orig = part:GetAttribute("OrigSize")
                        part.Size = orig * Settings.HitboxSize
                    else
                        local orig = part:GetAttribute("OrigSize")
                        if orig then
                            part.Size = orig
                            part:SetAttribute("OrigSize", nil)
                        end
                    end
                end
            end
        end
    end
end

-- ==================== AUTO INTERACT ====================
local interactCooldown = {}
local lastInteractGlobal = 0

local function autoInteract()
    if not Settings.AutoInteract or not hrp then return end
    local now = tick()
    if now - lastInteractGlobal < 0.25 then return end
    lastInteractGlobal = now

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("ProximityPrompt") and obj.Enabled then
            local parent = obj.Parent
            local part = getPart(parent)
            if part and distTo(part) <= Settings.InteractRange then
                local id = tostring(obj)
                if not interactCooldown[id] or now - interactCooldown[id] > 1 then
                    interactCooldown[id] = now
                    task.spawn(function()
                        pcall(function()
                            obj:InputHoldBegin()
                            task.wait(math.max(0.05, obj.HoldDuration or 0))
                            obj:InputHoldEnd()
                        end)
                    end)
                    break
                end
            end
        end
    end
end

-- ==================== MAIN LOOPS ====================
task.spawn(function()
    while task.wait(0.2) do
        pcall(function()
            if not character or not character.Parent or not hrp or not humanoid then
                refreshChar()
            end

            -- speed/jump
            if humanoid and humanoid.Parent then
                humanoid.WalkSpeed = Settings.SpeedEnabled and Settings.SpeedValue or 16
                if Settings.JumpEnabled then
                    humanoid.JumpPower = Settings.JumpPower
                else
                    humanoid.JumpPower = 50
                end
            end

            -- fly control
            if Settings.FlyEnabled and hrp and not flyBV then startFly() end
            if not Settings.FlyEnabled and flyBV then stopFly() end

            -- godmode
            if Settings.Godmode and humanoid then
                humanoid.MaxHealth = math.huge
                humanoid.Health = math.huge
            end

            updateNoclip()
            updateInvisible()
            updatePlayerESP()
            updateCustomESP()
            updateHitbox()
            autoInteract()

            -- fullbright
            if Settings.Fullbright then
                Lighting.Brightness = 2
                Lighting.ClockTime = 14
                Lighting.FogEnd = 1e6
                Lighting.GlobalShadows = false
            else
                Lighting.Brightness = origLighting.Brightness
                Lighting.ClockTime = origLighting.ClockTime
                Lighting.FogEnd = origLighting.FogEnd
                Lighting.GlobalShadows = origLighting.GlobalShadows
            end

            -- FOV
            if Workspace.CurrentCamera then
                Workspace.CurrentCamera.FieldOfView = Settings.FOV
            end
        end)
    end
end)

-- anti-fling & ragdoll
RunService.Heartbeat:Connect(function()
    if not hrp or not hrp.Parent then return end
    if Settings.AntiFling then
        local vel = hrp.AssemblyLinearVelocity
        if vel.Magnitude > 200 then
            hrp.AssemblyLinearVelocity = Vector3.new(0, math.clamp(vel.Y, -50, 50), 0)
        end
    end
    if Settings.AntiRagdoll and humanoid then
        local st = humanoid:GetState()
        if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown then
            pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
        end
    end
end)

player.Idled:Connect(function()
    if Settings.AntiAFK then
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end
end)

-- ==================== UI TABS ====================
local MoveTab = Window:CreateTab("Movement", 4483362458)
local VisTab = Window:CreateTab("Visuals", 4483362458)
local CombatTab = Window:CreateTab("Combat", 4483362458)
local TeleTab = Window:CreateTab("Teleports", 4483362458)
local MiscTab = Window:CreateTab("Misc", 4483362458)
local CreditsTab = Window:CreateTab("Credits", 4483362458)

-- Movement
MoveTab:CreateSection("Speed & Jump")
MoveTab:CreateToggle({Name="Speed Hack", CurrentValue=Settings.SpeedEnabled, Flag="SpeedEnabled", Callback=function(v) Settings.SpeedEnabled=v end})
MoveTab:CreateSlider({Name="WalkSpeed", Range={16,500}, Increment=1, CurrentValue=Settings.SpeedValue, Flag="SpeedValue", Callback=function(v) Settings.SpeedValue=v end})
MoveTab:CreateToggle({Name="Jump Power", CurrentValue=Settings.JumpEnabled, Flag="JumpEnabled", Callback=function(v) Settings.JumpEnabled=v end})
MoveTab:CreateSlider({Name="JumpPower", Range={50,500}, Increment=1, CurrentValue=Settings.JumpPower, Flag="JumpPower", Callback=function(v) Settings.JumpPower=v end})
MoveTab:CreateToggle({Name="Infinite Jump", CurrentValue=Settings.InfiniteJump, Flag="InfiniteJump", Callback=function(v) Settings.InfiniteJump=v end})
MoveTab:CreateSection("Fly & Noclip")
MoveTab:CreateToggle({Name="Fly (Space/Ctrl or Jump)", CurrentValue=Settings.FlyEnabled, Flag="FlyEnabled", Callback=function(v) Settings.FlyEnabled=v end})
MoveTab:CreateSlider({Name="Fly Speed", Range={10,300}, Increment=1, CurrentValue=Settings.FlySpeed, Flag="FlySpeed", Callback=function(v) Settings.FlySpeed=v end})
MoveTab:CreateToggle({Name="Noclip", CurrentValue=Settings.Noclip, Flag="Noclip", Callback=function(v) Settings.Noclip=v end})
MoveTab:CreateSection("Protection")
MoveTab:CreateToggle({Name="Anti-Fling", CurrentValue=Settings.AntiFling, Flag="AntiFling", Callback=function(v) Settings.AntiFling=v end})
MoveTab:CreateToggle({Name="Anti-Ragdoll", CurrentValue=Settings.AntiRagdoll, Flag="AntiRagdoll", Callback=function(v) Settings.AntiRagdoll=v end})

-- Visuals
VisTab:CreateSection("ESP")
VisTab:CreateToggle({Name="ESP Players", CurrentValue=Settings.ESPPlayers, Flag="ESPPlayers", Callback=function(v) Settings.ESPPlayers=v end})
VisTab:CreateToggle({Name="ESP Custom Objects", CurrentValue=Settings.ESPCustom, Flag="ESPCustom", Callback=function(v) Settings.ESPCustom=v end})
VisTab:CreateInput({Name="Custom ESP Name", PlaceholderText="Egg / Money / etc", CurrentValue=Settings.CustomESPName, RemoveTextAfterFocusLost=false, Callback=function(t) Settings.CustomESPName=t end})
VisTab:CreateButton({Name="Clear ESP", Callback=function() clearESP() end})
VisTab:CreateSection("Lighting & Camera")
VisTab:CreateToggle({Name="Fullbright", CurrentValue=Settings.Fullbright, Flag="Fullbright", Callback=function(v) Settings.Fullbright=v end})
VisTab:CreateSlider({Name="Camera FOV", Range={70,120}, Increment=1, CurrentValue=Settings.FOV, Flag="FOV", Callback=function(v) Settings.FOV=v end})

-- Combat
CombatTab:CreateSection("Aimbot")
CombatTab:CreateToggle({Name="Aimbot (Always On)", CurrentValue=Settings.Aimbot, Flag="Aimbot", Callback=function(v) Settings.Aimbot=v end})
CombatTab:CreateSlider({Name="Aimbot FOV", Range={30,300}, Increment=5, CurrentValue=Settings.AimbotFOV, Flag="AimbotFOV", Callback=function(v) Settings.AimbotFOV=v end})
CombatTab:CreateSlider({Name="Aimbot Smoothness", Range={0.05,1}, Increment=0.05, CurrentValue=Settings.AimbotSmooth, Flag="AimbotSmooth", Callback=function(v) Settings.AimbotSmooth=v end})
CombatTab:CreateToggle({Name="Check Walls", CurrentValue=Settings.AimbotCheckWalls, Flag="AimbotCheckWalls", Callback=function(v) Settings.AimbotCheckWalls=v end})
CombatTab:CreateSection("Hitbox")
CombatTab:CreateToggle({Name="Hitbox Expander", CurrentValue=Settings.HitboxEnabled, Flag="HitboxEnabled", Callback=function(v) Settings.HitboxEnabled=v end})
CombatTab:CreateSlider({Name="Hitbox Size", Range={1,5}, Increment=0.1, CurrentValue=Settings.HitboxSize, Flag="HitboxSize", Callback=function(v) Settings.HitboxSize=v end})

-- Teleports
TeleTab:CreateSection("Player Teleport")
local playerNames = {"None"}
for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= player then table.insert(playerNames, plr.Name) end
end
local playerDropdown = TeleTab:CreateDropdown({
    Name = "Select Player",
    Options = playerNames,
    CurrentOption = Settings.SelectedPlayer,
    Flag = "SelectedPlayer",
    Callback = function(v) Settings.SelectedPlayer = type(v)=="table" and v[1] or v end
})
TeleTab:CreateButton({
    Name = "Refresh Player List",
    Callback = function()
        local names = {"None"}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player then table.insert(names, plr.Name) end
        end
        playerDropdown:Refresh(names, Settings.SelectedPlayer)
    end
})
TeleTab:CreateButton({
    Name = "Teleport To Selected Player",
    Callback = function()
        local target = Players:FindFirstChild(Settings.SelectedPlayer)
        if target and target.Character then
            local tHRP = target.Character:FindFirstChild("HumanoidRootPart")
            if tHRP and hrp then hrp.CFrame = tHRP.CFrame + Vector3.new(0, 3, 0) end
        end
    end
})
TeleTab:CreateSection("Other Teleports")
TeleTab:CreateButton({
    Name = "Teleport To Spawn",
    Callback = function()
        local spawn = Workspace:FindFirstChildOfClass("SpawnLocation")
        if spawn and hrp then hrp.CFrame = spawn.CFrame + Vector3.new(0, 3, 0) end
    end
})
TeleTab:CreateInput({Name="X", PlaceholderText="X", CurrentValue=Settings.CoordX, RemoveTextAfterFocusLost=false, Callback=function(t) Settings.CoordX=t end})
TeleTab:CreateInput({Name="Y", PlaceholderText="Y", CurrentValue=Settings.CoordY, RemoveTextAfterFocusLost=false, Callback=function(t) Settings.CoordY=t end})
TeleTab:CreateInput({Name="Z", PlaceholderText="Z", CurrentValue=Settings.CoordZ, RemoveTextAfterFocusLost=false, Callback=function(t) Settings.CoordZ=t end})
TeleTab:CreateButton({
    Name = "Teleport To Coordinates",
    Callback = function()
        local x, y, z = tonumber(Settings.CoordX), tonumber(Settings.CoordY), tonumber(Settings.CoordZ)
        if x and y and z and hrp then hrp.CFrame = CFrame.new(x, y, z) end
    end
})
local savedPos = nil
TeleTab:CreateButton({
    Name = "Save Current Position",
    Callback = function()
        if hrp then savedPos = hrp.CFrame end
    end
})
TeleTab:CreateButton({
    Name = "Load Saved Position",
    Callback = function()
        if savedPos and hrp then hrp.CFrame = savedPos end
    end
})

-- Misc
MiscTab:CreateSection("Auto Interact")
MiscTab:CreateToggle({Name="Auto Interact Prompts", CurrentValue=Settings.AutoInteract, Flag="AutoInteract", Callback=function(v) Settings.AutoInteract=v end})
MiscTab:CreateSlider({Name="Interact Range", Range={5,100}, Increment=1, CurrentValue=Settings.InteractRange, Flag="InteractRange", Callback=function(v) Settings.InteractRange=v end})
MiscTab:CreateSection("Protection")
MiscTab:CreateToggle({Name="Client Godmode", CurrentValue=Settings.Godmode, Flag="Godmode", Callback=function(v) Settings.Godmode=v end})
MiscTab:CreateToggle({Name="Invisible", CurrentValue=Settings.Invisible, Flag="Invisible", Callback=function(v) Settings.Invisible=v end})
MiscTab:CreateToggle({Name="Anti-AFK", CurrentValue=Settings.AntiAFK, Flag="AntiAFK", Callback=function(v) Settings.AntiAFK=v end})
MiscTab:CreateSection("Server")
MiscTab:CreateButton({
    Name = "Rejoin Server",
    Callback = function()
        TeleportService:Teleport(game.PlaceId, player)
    end
})

-- Credits
CreditsTab:CreateParagraph({
    Title = "Universal Hub by Script Team",
    Content = "No key required. Rayfield UI.\nUse on alt account only.\nSome functions may be blocked by game anti-cheat.\n\nKeys for private hubs will be added to Discord / future key store."
})

-- Mobile Rayfield fix
task.spawn(function()
    task.wait(0.5)
    local pg = player:FindFirstChild("PlayerGui")
    if not pg then return end
    for _, v in ipairs(pg:GetDescendants()) do
        if v:IsA("ScrollingFrame") then
            v.CanvasSize = UDim2.new(0, 0, 0, 0)
            v.AutomaticCanvasSize = Enum.AutomaticSize.Y
            v.ScrollBarThickness = 3
        end
    end
end)

Rayfield:Notify({
    Title = "Universal Hub",
    Content = "Loaded! No key required. Use on alt account.",
    Duration = 5
})
