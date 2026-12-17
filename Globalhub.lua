-- Global Hub Mobile FPS Edition
-- Auto Reload + Recoil Comp + Headshot Only + Mobile AIM button
-- No key required. Rayfield UI.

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
if not Rayfield then return end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UIS = game:GetService("UserInputService")
local VU = game:GetService("VirtualUser")
local VIM = game:GetService("VirtualInputManager")
local Lighting = game:GetService("Lighting")
local TPS = game:GetService("TeleportService")

local player = Players.LocalPlayer

local Window = Rayfield:CreateWindow({
    Name = "Global Hub | Mobile FPS",
    LoadingTitle = "Global Hub",
    LoadingSubtitle = "Mobile edition...",
    Theme = "Default",
    ToggleUIKeybind = "K",
    ConfigurationSaving = { Enabled = false },
    KeySystem = false
})

-- ==================== SETTINGS ====================
local Settings = {
    -- ESP
    ESPPlayers = true,
    ESPRefresh = 2,
    ESPTeamCheck = true,
    ESPHighlight = false,
    ESPMaxDist = 500,

    -- Aimbot / Headshot
    Aimbot = true,
    HeadshotOnly = true,
    AimPart = "Head",
    HeadOffset = 0,
    Prediction = 0.06,
    AimbotFOV = 120,
    AimbotSmooth = 0.9,
    AimbotCheckWalls = true,
    AimbotIgnoreSmoke = true,
    AimbotTeamCheck = true,
    IgnoreFlash = true,
    ShowFOV = true,
    AimWhileFiring = true,

    -- Mobile AIM button
    MobileAimButton = true,
    AimToggleMode = false,

    -- Recoil & Reload
    RecoilComp = true,
    RecoilStrength = 0.8,
    AutoReload = true,
    ReloadThreshold = 0,
    MagazineSizeFallback = 12,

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

    -- Misc
    AutoInteract = false,
    InteractRange = 20,
    Fullbright = false,
    FOV = 70,
    AntiAFK = true
}

-- ==================== CHARACTER ====================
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
    if flyBV then flyBV:Destroy() flyBV = nil end
end)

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

local function isAliveChar(ch)
    if not ch then return false end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    return hum ~= nil and hum.Health > 0 and ch:FindFirstChild("HumanoidRootPart") ~= nil
end

local function isEnemy(plr)
    if plr == player then return false end
    if Settings.ESPTeamCheck and plr.Team ~= nil and player.Team ~= nil and plr.Team == player.Team then
        return false
    end
    return true
end

-- ==================== FOV CIRCLE ====================
local fovGui = Instance.new("ScreenGui")
fovGui.Name = "SysOverlay"
fovGui.ResetOnSpawn = false
fovGui.IgnoreGuiInset = true
fovGui.DisplayOrder = 5
fovGui.Parent = player:WaitForChild("PlayerGui")

local fovCircle = Instance.new("Frame")
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
fovCircle.BackgroundTransparency = 1
fovCircle.Size = UDim2.new(0, Settings.AimbotFOV * 2, 0, Settings.AimbotFOV * 2)
fovCircle.Parent = fovGui

local fovCorner = Instance.new("UICorner")
fovCorner.CornerRadius = UDim.new(1, 0)
fovCorner.Parent = fovCircle

local fovStroke = Instance.new("UIStroke")
fovStroke.Color = Color3.fromRGB(0, 255, 130)
fovStroke.Thickness = 1.5
fovStroke.Transparency = 0.15
fovStroke.Parent = fovCircle

local function updateFovCircle()
    fovCircle.Visible = Settings.ShowFOV and Settings.Aimbot
    local d = math.clamp(Settings.AimbotFOV * 2, 20, 1200)
    fovCircle.Size = UDim2.new(0, d, 0, d)
end

-- ==================== MOBILE AIM BUTTON ====================
local mobileAimHeld = false
local mobileAimToggle = false

local aimBtnGui = Instance.new("ScreenGui")
aimBtnGui.Name = "SysMobileAim"
aimBtnGui.ResetOnSpawn = false
aimBtnGui.DisplayOrder = 10
aimBtnGui.Parent = player:WaitForChild("PlayerGui")

local aimBtn = Instance.new("TextButton")
aimBtn.Size = UDim2.new(0, 72, 0, 72)
aimBtn.Position = UDim2.new(1, -95, 0.5, -36)
aimBtn.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
aimBtn.BackgroundTransparency = 0.25
aimBtn.TextColor3 = Color3.fromRGB(0, 255, 140)
aimBtn.Text = "AIM"
aimBtn.TextScaled = true
aimBtn.Font = Enum.Font.GothamBold
aimBtn.AutoButtonColor = false
aimBtn.Active = true
aimBtn.Parent = aimBtnGui
local aimCorner = Instance.new("UICorner")
aimCorner.CornerRadius = UDim.new(1, 0)
aimCorner.Parent = aimBtn
local aimStroke = Instance.new("UIStroke")
aimStroke.Color = Color3.fromRGB(0, 255, 140)
aimStroke.Thickness = 2
aimStroke.Parent = aimBtn

local dragging, dragStart, startPos = false, nil, nil
aimBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragStart = input.Position
        startPos = aimBtn.Position
        if Settings.AimToggleMode then
            mobileAimToggle = not mobileAimToggle
            aimBtn.BackgroundColor3 = mobileAimToggle and Color3.fromRGB(0, 120, 70) or Color3.fromRGB(20, 20, 30)
        else
            mobileAimHeld = true
            aimBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 70)
        end
    end
end)
aimBtn.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        if dragStart and startPos and (input.Position - dragStart).Magnitude > 12 then
            dragging = true
            local delta = input.Position - dragStart
            aimBtn.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end
end)
aimBtn.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        if not dragging and not Settings.AimToggleMode then
            mobileAimHeld = false
            aimBtn.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
        end
        dragging = false
        dragStart = nil
        startPos = nil
    end
end)

-- ==================== ESP ====================
local espFolder = Instance.new("Folder")
espFolder.Name = "SysESP"
espFolder.Parent = Workspace
local espCache = {}

local function destroyESP(uid)
    local d = espCache[uid]
    if d then
        if d.bill then d.bill:Destroy() end
        if d.hl then d.hl:Destroy() end
        espCache[uid] = nil
    end
end

local function clearAllESP()
    for uid in pairs(espCache) do destroyESP(uid) end
end

local function createESP(plr)
    local uid = plr.UserId
    destroyESP(uid)
    local ch = plr.Character
    if not isAliveChar(ch) then return end
    local head = ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart")
    if not head then return end

    local bill = Instance.new("BillboardGui")
    bill.Size = UDim2.new(0, 95, 0, 32)
    bill.StudsOffset = Vector3.new(0, 2.2, 0)
    bill.AlwaysOnTop = false
    bill.Adornee = head
    bill.Parent = espFolder

    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
    bg.BackgroundTransparency = 0.35
    bg.BorderSizePixel = 0
    bg.Parent = bill
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 4)
    c.Parent = bg

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -4, 1, -2)
    label.Position = UDim2.new(0, 2, 0, 1)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(255, 95, 95)
    label.TextStrokeTransparency = 0.5
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.Text = plr.Name
    label.Parent = bill

    local hl = nil
    if Settings.ESPHighlight then
        hl = Instance.new("Highlight")
        hl.Adornee = ch
        hl.FillColor = Color3.fromRGB(255, 70, 70)
        hl.FillTransparency = 0.55
        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
        hl.OutlineTransparency = 0.3
        hl.Parent = ch
    end

    espCache[uid] = {bill = bill, label = label, hl = hl, char = ch}
end

task.spawn(function()
    while task.wait(math.clamp(Settings.ESPRefresh, 1, 5)) do
        pcall(function()
            if not Settings.ESPPlayers then clearAllESP() return end
            for uid, data in pairs(espCache) do
                local plr = Players:GetPlayerByUserId(uid)
                if not plr or not isEnemy(plr) or not isAliveChar(plr.Character) or data.char ~= plr.Character then
                    destroyESP(uid)
                end
            end
            for _, plr in ipairs(Players:GetPlayers()) do
                if isEnemy(plr) and isAliveChar(plr.Character) then
                    local d = espCache[plr.UserId]
                    if not d or d.char ~= plr.Character or not d.bill.Parent then
                        createESP(plr)
                    end
                end
            end
        end)
    end
end)

task.spawn(function()
    while task.wait(0.3) do
        pcall(function()
            for uid, d in pairs(espCache) do
                local plr = Players:GetPlayerByUserId(uid)
                if plr and isAliveChar(plr.Character) and d.label then
                    local ch = plr.Character
                    local head = ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart")
                    local hum = ch:FindFirstChildOfClass("Humanoid")
                    if head and hum then
                        local dist = hrp and (hrp.Position - head.Position).Magnitude or 0
                        if dist > Settings.ESPMaxDist then
                            d.bill.Enabled = false
                        else
                            d.bill.Enabled = true
                            d.label.Text = string.format("%s\n%d HP | %dm", plr.Name, math.floor(hum.Health), math.floor(dist))
                        end
                    end
                else
                    destroyESP(uid)
                end
            end
        end)
    end
end)

-- ==================== FIRE TRACKING / AUTO RELOAD ====================
local lastShotTime = 0
local firingNow = false
local lastReloadTime = 0
local shotsSinceReload = 0

local function getEquippedTool()
    if not character then return nil end
    return character:FindFirstChildOfClass("Tool")
end

local function getAmmo(tool)
    if not tool then return nil end
    local attrs = tool:GetAttributes()
    for name, val in pairs(attrs) do
        local n = name:lower()
        if (n:find("ammo") or n:find("mag") or n:find("bullet") or n:find("clip") or n:find("patron")) and type(val) == "number" then
            return val
        end
    end
    for _, d in ipairs(tool:GetDescendants()) do
        if d:IsA("IntValue") or d:IsA("NumberValue") then
            local n = d.Name:lower()
            if n:find("ammo") or n:find("mag") or n:find("bullet") or n:find("clip") or n:find("patron") then
                return tonumber(d.Value)
            end
        elseif d:IsA("StringValue") then
            local n = d.Name:lower()
            if n:find("ammo") or n:find("mag") or n:find("clip") then
                local num = tonumber(d.Value)
                if num then return num end
            end
        end
    end
    return nil
end

local function attemptReload()
    local now = tick()
    if now - lastReloadTime < 1.3 then return end
    lastReloadTime = now
    shotsSinceReload = 0

    local tool = getEquippedTool()

    -- 1) Нажать R через виртуальную клавиатуру
    pcall(function()
        VIM:SendKeyEvent(true, Enum.KeyCode.R, false, game)
        task.delay(0.06, function()
            pcall(function() VIM:SendKeyEvent(false, Enum.KeyCode.R, false, game) end)
        end)
    end)

    -- 2) Найти RemoteEvent / RemoteFunction с именем reload
    local function tryRemotes(container)
        if not container then return end
        for _, d in ipairs(container:GetDescendants()) do
            local n = d.Name:lower()
            if n:find("reload") or n:find("перезар") or n:find("ammo") then
                if d:IsA("RemoteEvent") then
                    pcall(function() d:FireServer() end)
                elseif d:IsA("RemoteFunction") then
                    pcall(function() d:InvokeServer() end)
                end
            end
        end
    end
    tryRemotes(tool)
    tryRemotes(character)

    -- 3) Найти кнопку Reload в PlayerGui и нажать
    pcall(function()
        local pg = player:FindFirstChild("PlayerGui")
        if not pg then return end
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextButton") or d:IsA("ImageButton") then
                local txt = (tostring(d.Name) .. " " .. tostring(d.Text or "")):lower()
                if txt:find("reload") or txt:find("перезар") or txt:find("recharge") then
                    if d.Visible then
                        pcall(function() d:Activate() end)
                        pcall(function() firesignal(d.MouseButton1Click) end)
                        break
                    end
                end
            end
        end
    end)

    -- 4) Последний шанс: tool:Activate()
    if tool then
        pcall(function() tool:Activate() end)
    end
end

local function bindTool(tool)
    if not tool or not tool:IsA("Tool") then return end
    pcall(function()
        tool.Activated:Connect(function()
            lastShotTime = tick()
            shotsSinceReload += 1
        end)
    end)
end

if character then
    for _, d in ipairs(character:GetChildren()) do
        if d:IsA("Tool") then bindTool(d) end
    end
    character.ChildAdded:Connect(function(d)
        if d:IsA("Tool") then bindTool(d) end
    end)
end
player.CharacterAdded:Connect(function(c)
    c.ChildAdded:Connect(function(d)
        if d:IsA("Tool") then bindTool(d) end
    end)
end)

UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        firingNow = true
        lastShotTime = tick()
        shotsSinceReload += 1
    end
end)
UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        firingNow = false
    end
end)

task.spawn(function()
    while task.wait(0.2) do
        pcall(function()
            if not Settings.AutoReload then return end
            local tool = getEquippedTool()
            if not tool then return end
            local ammo = getAmmo(tool)
            local needReload = false

            if ammo ~= nil then
                if ammo <= Settings.ReloadThreshold then needReload = true end
            else
                if shotsSinceReload >= Settings.MagazineSizeFallback then
                    needReload = true
                end
            end

            -- если давно не стреляем и магазин мал — перезарядка
            if ammo ~= nil and ammo <= 1 and tick() - lastShotTime > 0.6 then
                needReload = true
            end

            if needReload then
                attemptReload()
            end
        end)
    end
end)

-- ==================== AIMBOT HEADSHOT / RECOIL ====================
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function isEffectPart(inst)
    if not inst then return false end
    local n = inst.Name:lower()
    if n:find("smoke") or n:find("дым") or n:find("gas") or n:find("flash")
        or n:find("fog") or n:find("cloud") or n:find("effect") or n:find("particle")
        or n:find("grenade") or n:find("гранат") then
        return true
    end
    if inst.Transparency and inst.Transparency > 0.15 then return true end
    if inst.CanCollide == false then return true end
    return false
end

local function hasLineOfSight(fromPos, toPos, targetChar)
    if not Settings.AimbotCheckWalls then return true end
    if not Settings.AimbotIgnoreSmoke then
        rayParams.FilterDescendantsInstances = {player.Character}
        local res = Workspace:Raycast(fromPos, toPos - fromPos, rayParams)
        if res and not res.Instance:IsDescendantOf(targetChar) then return false end
        return true
    end
    local origin = fromPos
    local dir = toPos - origin
    local total = dir.Magnitude
    if total < 1 then return true end
    dir = dir.Unit
    local filter = {player.Character}
    for _ = 1, 6 do
        rayParams.FilterDescendantsInstances = filter
        local res = Workspace:Raycast(origin, dir * total, rayParams)
        if not res then return true end
        if res.Instance:IsDescendantOf(targetChar) then return true end
        if not isEffectPart(res.Instance) then return false end
        table.insert(filter, res.Instance)
        local step = (res.Position - origin).Magnitude + 0.2
        origin = res.Position + dir * 0.2
        total -= step
        if total <= 0 then return true end
    end
    return true
end

local function getAimPos(ch)
    if Settings.HeadshotOnly then
        local head = ch:FindFirstChild("Head")
        if not head then return nil end
        local pos = head.Position + Vector3.new(0, Settings.HeadOffset, 0)
        local vel = head.AssemblyLinearVelocity or Vector3.zero
        if Settings.Prediction > 0 then
            pos = pos + vel * Settings.Prediction
        end
        return pos
    else
        if Settings.AimPart == "HumanoidRootPart" then
            local p = ch:FindFirstChild("HumanoidRootPart")
            return p and p.Position or nil
        end
        local h = ch:FindFirstChild("Head")
        return h and h.Position or nil
    end
end

local function findAimTarget()
    local cam = Workspace.CurrentCamera
    if not cam then return nil end
    local vpSize = cam.ViewportSize
    local center = Vector2.new(vpSize.X / 2, vpSize.Y / 2)
    local bestPos, bestDist = nil, Settings.AimbotFOV

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player and isAliveChar(plr.Character) then
            if not (Settings.AimbotTeamCheck and plr.Team ~= nil and player.Team ~= nil and plr.Team == player.Team) then
                local pos = getAimPos(plr.Character)
                if pos then
                    local screenPos, onScreen = cam:WorldToViewportPoint(pos)
                    if onScreen and screenPos.Z > 0 then
                        local d = (center - Vector2.new(screenPos.X, screenPos.Y)).Magnitude
                        if d <= bestDist then
                            if hasLineOfSight(cam.CFrame.Position, pos, plr.Character) then
                                bestDist = d
                                bestPos = pos
                            end
                        end
                    end
                end
            end
        end
    end
    return bestPos
end

-- Ignore flash / local blindness
local origBright = Lighting.Brightness
local origExposure = Lighting.ExposureCompensation

task.spawn(function()
    while task.wait(0.12) do
        pcall(function()
            if not Settings.IgnoreFlash then return end
            local flashed = Lighting.Brightness > 3 or Lighting.ExposureCompensation > 0.5
            local hasBlur = false
            for _, e in ipairs(Lighting:GetChildren()) do
                if e:IsA("BlurEffect") and e.Size > 1 then
                    hasBlur = true
                    e.Size = 0
                elseif e:IsA("ColorCorrectionEffect") and (e.Brightness ~= 0 or e.Contrast ~= 0) then
                    e.Brightness = 0
                    e.Contrast = 0
                    flashed = true
                end
            end
            if flashed or hasBlur then
                Lighting.Brightness = 2
                Lighting.ExposureCompensation = 0
            end
        end)
    end
end)

local prevCamCF = nil
RunService:BindToRenderStep("SysAimRender", Enum.RenderPriority.Camera.Value + 1, function(dt)
    if not Settings.Aimbot then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end

    local wantAim = mobileAimHeld or mobileAimToggle
    if Settings.AimWhileFiring then
        local firing = firingNow or (tick() - lastShotTime < 0.28)
        if firing then wantAim = true end
    end
    if not wantAim then
        prevCamCF = cam.CFrame
        return
    end

    local targetPos = findAimTarget()
    if targetPos then
        local targetCF = CFrame.new(cam.CFrame.Position, targetPos)
        local alpha = math.clamp(Settings.AimbotSmooth, 0.05, 1)
        cam.CFrame = cam.CFrame:Lerp(targetCF, alpha)
    elseif Settings.RecoilComp and firingNow then
        -- если цель потеряна во время стрельбы — компенсируем отдачу вниз
        local kick = math.rad(1.4 * Settings.RecoilStrength) * (dt / 0.016)
        cam.CFrame = cam.CFrame * CFrame.Angles(-kick, 0, 0)
    end

    -- дополнительная компенсация отдачи: если камера резко ушла вверх
    if Settings.RecoilComp and firingNow and prevCamCF then
        local pitchNow = math.asin(cam.CFrame.LookVector.Y)
        local pitchPrev = math.asin(prevCamCF.LookVector.Y)
        if pitchNow > pitchPrev + 0.002 then
            local diff = pitchNow - pitchPrev
            cam.CFrame = cam.CFrame * CFrame.Angles(-diff * Settings.RecoilStrength, 0, 0)
        end
    end

    prevCamCF = cam.CFrame
end)

-- ==================== FLY / NOCLIP / LOOP ====================
local flyBV, flyConn
local function startFly()
    if flyBV or not hrp then return end
    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = hrp
    flyConn = RunService.RenderStepped:Connect(function()
        if not Settings.FlyEnabled or not hrp then return end
        local dir = humanoid and humanoid.MoveDirection or Vector3.zero
        local vert = 0
        if UIS:IsKeyDown(Enum.KeyCode.Space) then vert = 1 end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then vert = -1 end
        if flyBV then
            flyBV.Velocity = dir * Settings.FlySpeed + Vector3.new(0, vert * Settings.FlySpeed, 0)
        end
    end)
end

local function stopFly()
    if flyConn then flyConn:Disconnect() flyConn = nil end
    if flyBV then flyBV:Destroy() flyBV = nil end
end

UIS.JumpRequest:Connect(function()
    if Settings.InfiniteJump and humanoid then
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

local function updateNoclip()
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = not Settings.Noclip
        end
    end
end

task.spawn(function()
    while task.wait(0.2) do
        pcall(function()
            if not character or not character.Parent or not hrp or not humanoid then
                refreshChar()
            end
            if humanoid and humanoid.Parent then
                humanoid.WalkSpeed = Settings.SpeedEnabled and Settings.SpeedValue or 16
                if Settings.JumpEnabled then humanoid.JumpPower = Settings.JumpPower else humanoid.JumpPower = 50 end
            end
            if Settings.FlyEnabled and hrp and not flyBV then startFly() end
            if not Settings.FlyEnabled and flyBV then stopFly() end
            updateNoclip()
            updateFovCircle()
            if Workspace.CurrentCamera then
                Workspace.CurrentCamera.FieldOfView = Settings.FOV
            end
        end)
    end
end)

RunService.Heartbeat:Connect(function()
    if not hrp or not hrp.Parent then return end
    if Settings.AntiFling then
        local v = hrp.AssemblyLinearVelocity
        if v.Magnitude > 200 then
            hrp.AssemblyLinearVelocity = Vector3.new(0, math.clamp(v.Y, -50, 50), 0)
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
        VU:CaptureController()
        VU:ClickButton2(Vector2.new())
    end
end)

-- ==================== UI TABS ====================
local AimTab = Window:CreateTab("Aimbot / Headshot", 4483362458)
local EspTab = Window:CreateTab("ESP", 4483362458)
local WeapTab = Window:CreateTab("Reload / Recoil", 4483362458)
local MoveTab = Window:CreateTab("Movement", 4483362458)
local MiscTab = Window:CreateTab("Misc", 4483362458)

-- Aimbot Tab
AimTab:CreateSection("Headshot Aim")
AimTab:CreateToggle({Name="Enable Aimbot", CurrentValue=Settings.Aimbot, Flag="Aimbot", Callback=function(v) Settings.Aimbot=v updateFovCircle() end})
AimTab:CreateToggle({Name="Headshot Only (strict Head)", CurrentValue=Settings.HeadshotOnly, Flag="HeadshotOnly", Callback=function(v) Settings.HeadshotOnly=v end})
AimTab:CreateToggle({Name="Aim While Firing (auto)", CurrentValue=Settings.AimWhileFiring, Flag="AimWhileFiring", Callback=function(v) Settings.AimWhileFiring=v end})
AimTab:CreateToggle({Name="Show FOV Circle", CurrentValue=Settings.ShowFOV, Flag="ShowFOV", Callback=function(v) Settings.ShowFOV=v updateFovCircle() end})
AimTab:CreateSlider({Name="FOV Radius", Range={30,400}, Increment=5, CurrentValue=Settings.AimbotFOV, Flag="AimbotFOV", Callback=function(v) Settings.AimbotFOV=v updateFovCircle() end})
AimTab:CreateSlider({Name="Snappiness", Range={0.1,1}, Increment=0.05, CurrentValue=Settings.AimbotSmooth, Flag="AimbotSmooth", Callback=function(v) Settings.AimbotSmooth=v end})
AimTab:CreateSlider({Name="Head Offset Y", Range={-2,3}, Increment=0.1, CurrentValue=Settings.HeadOffset, Flag="HeadOffset", Callback=function(v) Settings.HeadOffset=v end})
AimTab:CreateSlider({Name="Prediction Lead", Range={0,0.2}, Increment=0.01, CurrentValue=Settings.Prediction, Flag="Prediction", Callback=function(v) Settings.Prediction=v end})
AimTab:CreateToggle({Name="Check Walls", CurrentValue=Settings.AimbotCheckWalls, Flag="AimbotCheckWalls", Callback=function(v) Settings.AimbotCheckWalls=v end})
AimTab:CreateToggle({Name="Ignore Smoke / Effects", CurrentValue=Settings.AimbotIgnoreSmoke, Flag="AimbotIgnoreSmoke", Callback=function(v) Settings.AimbotIgnoreSmoke=v end})
AimTab:CreateToggle({Name="Ignore Flashbang", CurrentValue=Settings.IgnoreFlash, Flag="IgnoreFlash", Callback=function(v) Settings.IgnoreFlash=v end})
AimTab:CreateToggle({Name="Team Check", CurrentValue=Settings.AimbotTeamCheck, Flag="AimbotTeamCheck", Callback=function(v) Settings.AimbotTeamCheck=v end})
AimTab:CreateSection("Mobile Button")
AimTab:CreateToggle({Name="Show Mobile AIM Button", CurrentValue=Settings.MobileAimButton, Flag="MobileAimButton", Callback=function(v)
    Settings.MobileAimButton=v
    aimBtnGui.Enabled=v
end})
AimTab:CreateToggle({Name="AIM Button Toggle Mode", CurrentValue=Settings.AimToggleMode, Flag="AimToggleMode", Callback=function(v) Settings.AimToggleMode=v end})

-- ESP Tab
EspTab:CreateSection("ESP")
EspTab:CreateToggle({Name="ESP Players", CurrentValue=Settings.ESPPlayers, Flag="ESPPlayers", Callback=function(v) Settings.ESPPlayers=v if not v then clearAllESP() end end})
EspTab:CreateSlider({Name="ESP Refresh (sec)", Range={1,5}, Increment=1, Suffix="s", CurrentValue=Settings.ESPRefresh, Flag="ESPRefresh", Callback=function(v) Settings.ESPRefresh=v end})
EspTab:CreateToggle({Name="Team Check", CurrentValue=Settings.ESPTeamCheck, Flag="ESPTeamCheck", Callback=function(v) Settings.ESPTeamCheck=v end})
EspTab:CreateToggle({Name="Highlight Silhouette", CurrentValue=Settings.ESPHighlight, Flag="ESPHighlight", Callback=function(v) Settings.ESPHighlight=v end})
EspTab:CreateSlider({Name="Max Distance", Range={50,1000}, Increment=10, CurrentValue=Settings.ESPMaxDist, Flag="ESPMaxDist", Callback=function(v) Settings.ESPMaxDist=v end})
EspTab:CreateSection("Camera")
EspTab:CreateToggle({Name="Fullbright", CurrentValue=Settings.Fullbright, Flag="Fullbright", Callback=function(v)
    Settings.Fullbright=v
    if v then Lighting.Brightness=2 Lighting.ClockTime=14 Lighting.FogEnd=1e6 Lighting.GlobalShadows=false
    else Lighting.Brightness=origBright Lighting.GlobalShadows=true end
end})
EspTab:CreateSlider({Name="Camera FOV", Range={70,120}, Increment=1, CurrentValue=Settings.FOV, Flag="FOV", Callback=function(v) Settings.FOV=v end})

-- Weapon Tab
WeapTab:CreateSection("Auto Reload")
WeapTab:CreateToggle({Name="Auto Reload", CurrentValue=Settings.AutoReload, Flag="AutoReload", Callback=function(v) Settings.AutoReload=v end})
WeapTab:CreateSlider({Name="Reload When Ammo <=", Range={0,5}, Increment=1, CurrentValue=Settings.ReloadThreshold, Flag="ReloadThreshold", Callback=function(v) Settings.ReloadThreshold=v end})
WeapTab:CreateSlider({Name="Fallback Mag Size", Range={5,40}, Increment=1, CurrentValue=Settings.MagazineSizeFallback, Flag="MagazineSizeFallback", Callback=function(v) Settings.MagazineSizeFallback=v end})
WeapTab:CreateSection("Recoil Control")
WeapTab:CreateToggle({Name="Recoil Compensation", CurrentValue=Settings.RecoilComp, Flag="RecoilComp", Callback=function(v) Settings.RecoilComp=v end})
WeapTab:CreateSlider({Name="Recoil Strength", Range={0,2}, Increment=0.1, CurrentValue=Settings.RecoilStrength, Flag="RecoilStrength", Callback=function(v) Settings.RecoilStrength=v end})

-- Movement Tab
MoveTab:CreateSection("Speed & Jump")
MoveTab:CreateToggle({Name="Speed Hack", CurrentValue=Settings.SpeedEnabled, Flag="SpeedEnabled", Callback=function(v) Settings.SpeedEnabled=v end})
MoveTab:CreateSlider({Name="WalkSpeed", Range={16,300}, Increment=1, CurrentValue=Settings.SpeedValue, Flag="SpeedValue", Callback=function(v) Settings.SpeedValue=v end})
MoveTab:CreateToggle({Name="Jump Power", CurrentValue=Settings.JumpEnabled, Flag="JumpEnabled", Callback=function(v) Settings.JumpEnabled=v end})
MoveTab:CreateSlider({Name="JumpPower", Range={50,300}, Increment=1, CurrentValue=Settings.JumpPower, Flag="JumpPower", Callback=function(v) Settings.JumpPower=v end})
MoveTab:CreateToggle({Name="Infinite Jump", CurrentValue=Settings.InfiniteJump, Flag="InfiniteJump", Callback=function(v) Settings.InfiniteJump=v end})
MoveTab:CreateSection("Fly & Noclip")
MoveTab:CreateToggle({Name="Fly", CurrentValue=Settings.FlyEnabled, Flag="FlyEnabled", Callback=function(v) Settings.FlyEnabled=v end})
MoveTab:CreateSlider({Name="Fly Speed", Range={10,200}, Increment=1, CurrentValue=Settings.FlySpeed, Flag="FlySpeed", Callback=function(v) Settings.FlySpeed=v end})
MoveTab:CreateToggle({Name="Noclip", CurrentValue=Settings.Noclip, Flag="Noclip", Callback=function(v) Settings.Noclip=v end})
MoveTab:CreateToggle({Name="Anti-Fling", CurrentValue=Settings.AntiFling, Flag="AntiFling", Callback=function(v) Settings.AntiFling=v end})
MoveTab:CreateToggle({Name="Anti-Ragdoll", CurrentValue=Settings.AntiRagdoll, Flag="AntiRagdoll", Callback=function(v) Settings.AntiRagdoll=v end})

-- Misc Tab
MiscTab:CreateSection("Other")
MiscTab:CreateToggle({Name="Anti-AFK", CurrentValue=Settings.AntiAFK, Flag="AntiAFK", Callback=function(v) Settings.AntiAFK=v end})
MiscTab:CreateButton({Name="Rejoin Server", Callback=function() TPS:Teleport(game.PlaceId, player) end})

-- Mobile Rayfield canvas fix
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
    Title = "Global Hub Mobile",
    Content = "AIM button on right. Headshot + AutoReload + Recoil ON.",
    Duration = 5
})
