-- Universal Hub (FPS Optimized) by Script Team
-- No key required. Rayfield UI.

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
    return
end

local _Players = game:GetService("Players")
local _Run = game:GetService("RunService")
local _Ws = game:GetService("Workspace")
local _UIS = game:GetService("UserInputService")
local _VU = game:GetService("VirtualUser")
local _Light = game:GetService("Lighting")
local _TPS = game:GetService("TeleportService")
local _player = _Players.LocalPlayer

local Window = Rayfield:CreateWindow({
    Name = "Global Hub | FPS Edition",
    LoadingTitle = "Global Hub",
    LoadingSubtitle = "Loading modules...",
    Theme = "Default",
    ToggleUIKeybind = "K",
    ConfigurationSaving = { Enabled = false },
    KeySystem = false
})

-- ==================== SETTINGS ====================
local Settings = {
    -- ESP
    ESPPlayers = true,
    ESPRefresh = 2,          -- обновление каждые 2 сек
    ESPTeamCheck = true,
    ESPHighlight = false,    -- красный силуэт (выключен, чтобы не палить)
    ESPMaxDist = 500,

    -- Aimbot
    Aimbot = false,
    AimOnHold = true,        -- наводиться только когда зажат ПКМ / кнопка
    ShowFOV = true,
    AimbotFOV = 120,         -- радиус в пикселях
    AimbotSmooth = 0.85,     -- 1 = мгновенно
    AimbotCheckWalls = true,
    AimbotIgnoreSmoke = true,
    AimbotTeamCheck = true,
    IgnoreFlash = true,
    AimPart = "Head",        -- Head / HumanoidRootPart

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
    character = _player.Character or _player.CharacterAdded:Wait()
    hrp = character:WaitForChild("HumanoidRootPart", 10)
    humanoid = character:WaitForChild("Humanoid", 10)
end
pcall(refreshChar)
_player.CharacterAdded:Connect(function(c)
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
    if plr == _player then return false end
    if Settings.ESPTeamCheck and plr.Team ~= nil and _player.Team ~= nil and plr.Team == _player.Team then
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
fovGui.Parent = _player:WaitForChild("PlayerGui")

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

-- ==================== ESP (FIXED) ====================
local espFolder = Instance.new("Folder")
espFolder.Name = "SysESP"
espFolder.Parent = _Ws

local espCache = {} -- [userId] = {bill, label, hl, char}

local function destroyESP(userId)
    local d = espCache[userId]
    if d then
        if d.bill then d.bill:Destroy() end
        if d.hl then d.hl:Destroy() end
        espCache[userId] = nil
    end
end

local function clearAllESP()
    for userId in pairs(espCache) do
        destroyESP(userId)
    end
end

local function createESP(plr)
    local uid = plr.UserId
    destroyESP(uid)

    local ch = plr.Character
    if not isAliveChar(ch) then return end
    local head = ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart")
    if not head then return end

    local bill = Instance.new("BillboardGui")
    bill.Name = "e_" .. tostring(uid)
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
        hl.DepthMode = Enum.HighlightDepthMode.Occluded
        hl.Parent = ch
    end

    espCache[uid] = {bill = bill, label = label, hl = hl, char = ch}
end

-- Обновление списка раз в 2 секунды (как просил)
task.spawn(function()
    while task.wait(math.clamp(Settings.ESPRefresh, 1, 5)) do
        pcall(function()
            if not Settings.ESPPlayers then
                clearAllESP()
                return
            end

            -- Убираем мёртвых/вышедших/союзников/дубли
            for uid, data in pairs(espCache) do
                local plr = _Players:GetPlayerByUserId(uid)
                if not plr or not isEnemy(plr) or not isAliveChar(plr.Character) or data.char ~= plr.Character then
                    destroyESP(uid)
                end
            end

            -- Создаём/пересоздаём для живых врагов
            for _, plr in ipairs(_Players:GetPlayers()) do
                if isEnemy(plr) and isAliveChar(plr.Character) then
                    local d = espCache[plr.UserId]
                    if not d or d.char ~= plr.Character or not d.bill.Parent then
                        createESP(plr)
                    elseif Settings.ESPHighlight and not d.hl then
                        local hl = Instance.new("Highlight")
                        hl.Adornee = plr.Character
                        hl.FillColor = Color3.fromRGB(255, 70, 70)
                        hl.FillTransparency = 0.55
                        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                        hl.OutlineTransparency = 0.3
                        hl.DepthMode = Enum.HighlightDepthMode.Occluded
                        hl.Parent = plr.Character
                        d.hl = hl
                    elseif not Settings.ESPHighlight and d.hl then
                        d.hl:Destroy()
                        d.hl = nil
                    end
                end
            end
        end)
    end
end)

-- Только обновление текста дистанции/HP (без пересоздания GUI)
task.spawn(function()
    while task.wait(0.3) do
        pcall(function()
            for uid, d in pairs(espCache) do
                local plr = _Players:GetPlayerByUserId(uid)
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

-- ==================== AIMBOT (FAST + SMOKE/FLASH BYPASS) ====================
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function isEffectPart(inst)
    if not inst then return false end
    local n = inst.Name:lower()
    if n:find("smoke") or n:find("дым") or n:find("gas") or n:find("flash")
        or n:find("свет") or n:find("fog") or n:find("cloud") or n:find("effect")
        or n:find("particle") or n:find("grenade") or n:find("гранат") then
        return true
    end
    if inst.Transparency and inst.Transparency > 0.15 then
        return true
    end
    if inst.CanCollide == false then
        return true
    end
    return false
end

local function hasLineOfSight(fromPos, toPos, targetChar)
    if not Settings.AimbotCheckWalls then return true end
    if not Settings.AimbotIgnoreSmoke then
        rayParams.FilterDescendantsInstances = {_player.Character}
        local res = _Ws:Raycast(fromPos, toPos - fromPos, rayParams)
        if res and not res.Instance:IsDescendantOf(targetChar) then
            return false
        end
        return true
    end

    -- Мульти-рейкаст: пробиваем дым/эффекты, останавливаемся только на твёрдой стене
    local origin = fromPos
    local dir = toPos - origin
    local total = dir.Magnitude
    if total < 1 then return true end
    dir = dir.Unit

    local filter = {_player.Character}
    for _ = 1, 6 do
        rayParams.FilterDescendantsInstances = filter
        local res = _Ws:Raycast(origin, dir * total, rayParams)
        if not res then return true end
        if res.Instance:IsDescendantOf(targetChar) then return true end
        if not isEffectPart(res.Instance) then
            return false -- твёрдая стена
        end
        table.insert(filter, res.Instance)
        local step = (res.Position - origin).Magnitude + 0.2
        origin = res.Position + dir * 0.2
        total -= step
        if total <= 0 then return true end
    end
    return true
end

local function getAimPartPos(ch)
    if Settings.AimPart == "HumanoidRootPart" then
        local p = ch:FindFirstChild("HumanoidRootPart")
        return p and p.Position or nil
    end
    local h = ch:FindFirstChild("Head")
    return h and h.Position or nil
end

local function findAimTarget()
    local cam = _Ws.CurrentCamera
    if not cam then return nil end
    local vpSize = cam.ViewportSize
    local center = Vector2.new(vpSize.X / 2, vpSize.Y / 2)
    local bestPos, bestDist = nil, Settings.AimbotFOV

    for _, plr in ipairs(_Players:GetPlayers()) do
        if plr ~= _player and isAliveChar(plr.Character) then
            if not (Settings.AimbotTeamCheck and plr.Team ~= nil and _player.Team ~= nil and plr.Team == _player.Team) then
                local pos = getAimPartPos(plr.Character)
                if pos then
                    local screenPos, onScreen = cam:WorldToViewportPoint(pos)
                    if onScreen and screenPos.Z > 0 then
                        local screen2D = Vector2.new(screenPos.X, screenPos.Y)
                        local d = (center - screen2D).Magnitude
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

-- ==================== IGNORE FLASH ====================
local origBright = _Light.Brightness
local origExposure = _Light.ExposureCompensation
local flashSaved = false

local function handleFlash()
    if not Settings.IgnoreFlash then
        if flashSaved then
            _Light.Brightness = origBright
            _Light.ExposureCompensation = origExposure
            for _, e in ipairs(_Light:GetChildren()) do
                if e:IsA("BlurEffect") then e.Size = 0 end
                if e:IsA("ColorCorrectionEffect") then e.Brightness = 0 e.Contrast = 0 end
            end
            flashSaved = false
        end
        return
    end

    local flashed = _Light.Brightness > 3 or _Light.ExposureCompensation > 0.5
    local hasBlur = false
    for _, e in ipairs(_Light:GetChildren()) do
        if e:IsA("BlurEffect") and e.Size > 1 then
            hasBlur = true
            e.Size = 0
        elseif e:IsA("ColorCorrectionEffect") then
            if e.Brightness ~= 0 or e.Contrast ~= 0 then
                e.Brightness = 0
                e.Contrast = 0
                flashed = true
            end
        end
    end

    if flashed or hasBlur then
        flashSaved = true
        _Light.Brightness = 2
        _Light.ExposureCompensation = 0
    end
end

task.spawn(function()
    while task.wait(0.15) do
        pcall(handleFlash)
    end
end)

-- Быстрый рендер камеры (после стандартного скрипта камеры)
_Run:BindToRenderStep("_SysAim", Enum.RenderPriority.Camera.Value + 1, function(dt)
    if not Settings.Aimbot then return end
    local cam = _Ws.CurrentCamera
    if not cam then return end

    local holding = false
    if Settings.AimOnHold then
        holding = _UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
            or _UIS:IsKeyDown(Enum.KeyCode.E)
            or _UIS:IsKeyDown(Enum.KeyCode.Q)
            or _UIS:IsKeyDown(Enum.KeyCode.F)
    else
        holding = true
    end

    if not holding then return end

    local targetPos = findAimTarget()
    if targetPos then
        local targetCF = CFrame.new(cam.CFrame.Position, targetPos)
        -- 1 = мгновенно; 0.85 = быстро и чуть плавнее
        local alpha = math.clamp(Settings.AimbotSmooth, 0.05, 1)
        cam.CFrame = cam.CFrame:Lerp(targetCF, alpha)
    end
end)

-- ==================== MOVEMENT / FLY / NOCLIP ====================
local flyBV, flyConn
local function startFly()
    if flyBV or not hrp then return end
    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = hrp
    flyConn = _Run.RenderStepped:Connect(function()
        if not Settings.FlyEnabled or not hrp then return end
        local dir = humanoid and humanoid.MoveDirection or Vector3.zero
        local vert = 0
        if _UIS:IsKeyDown(Enum.KeyCode.Space) then vert = 1 end
        if _UIS:IsKeyDown(Enum.KeyCode.LeftControl) then vert = -1 end
        if flyBV then
            flyBV.Velocity = dir * Settings.FlySpeed + Vector3.new(0, vert * Settings.FlySpeed, 0)
        end
    end)
end

local function stopFly()
    if flyConn then flyConn:Disconnect() flyConn = nil end
    if flyBV then flyBV:Destroy() flyBV = nil end
end

_UIS.JumpRequest:Connect(function()
    if Settings.InfiniteJump and humanoid then
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

local function updateNoclip()
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            if Settings.Noclip then
                part.CanCollide = false
            elseif part:GetAttribute("_origCC") ~= nil then
                part.CanCollide = part:GetAttribute("_origCC")
                part:SetAttribute("_origCC", nil)
            end
        end
    end
end

-- ==================== AUTO INTERACT ====================
local lastInteract = 0
local function autoInteract()
    if not Settings.AutoInteract or not hrp then return end
    local now = tick()
    if now - lastInteract < 0.35 then return end
    lastInteract = now
    for _, obj in ipairs(_Ws:GetDescendants()) do
        if obj:IsA("ProximityPrompt") and obj.Enabled then
            local part = getPart(obj.Parent)
            if part and distTo(part) <= Settings.InteractRange then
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

-- ==================== MAIN LOOP ====================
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
            autoInteract()

            if _Ws.CurrentCamera then
                _Ws.CurrentCamera.FieldOfView = Settings.FOV
            end
        end)
    end
end)

-- Anti-fling / ragdoll
_Run.Heartbeat:Connect(function()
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

_player.Idled:Connect(function()
    if Settings.AntiAFK then
        _VU:CaptureController()
        _VU:ClickButton2(Vector2.new())
    end
end)

-- ==================== TABS ====================
local CombatTab = Window:CreateTab("Aimbot", 4483362458)
local VisTab = Window:CreateTab("ESP", 4483362458)
local MoveTab = Window:CreateTab("Movement", 4483362458)
local MiscTab = Window:CreateTab("Misc", 4483362458)

-- Aimbot Tab
CombatTab:CreateSection("Aimbot")
CombatTab:CreateToggle({Name="Enable Aimbot", CurrentValue=Settings.Aimbot, Flag="Aimbot", Callback=function(v) Settings.Aimbot=v updateFovCircle() end})
CombatTab:CreateToggle({Name="Aim On Hold (RMB / E / Q / F)", CurrentValue=Settings.AimOnHold, Flag="AimOnHold", Callback=function(v) Settings.AimOnHold=v end})
CombatTab:CreateToggle({Name="Show FOV Circle (CS style)", CurrentValue=Settings.ShowFOV, Flag="ShowFOV", Callback=function(v) Settings.ShowFOV=v updateFovCircle() end})
CombatTab:CreateSlider({Name="FOV Radius", Range={30,400}, Increment=5, CurrentValue=Settings.AimbotFOV, Flag="AimbotFOV", Callback=function(v) Settings.AimbotFOV=v updateFovCircle() end})
CombatTab:CreateSlider({Name="Snappiness (0.1 slow - 1 instant)", Range={0.1,1}, Increment=0.05, CurrentValue=Settings.AimbotSmooth, Flag="AimbotSmooth", Callback=function(v) Settings.AimbotSmooth=v end})
CombatTab:CreateDropdown({Name="Aim Part", Options={"Head","HumanoidRootPart"}, CurrentOption=Settings.AimPart, Flag="AimPart", Callback=function(v) Settings.AimPart=type(v)=="table" and v[1] or v end})
CombatTab:CreateToggle({Name="Check Walls", CurrentValue=Settings.AimbotCheckWalls, Flag="AimbotCheckWalls", Callback=function(v) Settings.AimbotCheckWalls=v end})
CombatTab:CreateToggle({Name="Ignore Smoke / Effects", CurrentValue=Settings.AimbotIgnoreSmoke, Flag="AimbotIgnoreSmoke", Callback=function(v) Settings.AimbotIgnoreSmoke=v end})
CombatTab:CreateToggle({Name="Ignore Flashbang (Local)", CurrentValue=Settings.IgnoreFlash, Flag="IgnoreFlash", Callback=function(v) Settings.IgnoreFlash=v end})
CombatTab:CreateToggle({Name="Team Check", CurrentValue=Settings.AimbotTeamCheck, Flag="AimbotTeamCheck", Callback=function(v) Settings.AimbotTeamCheck=v end})

-- ESP Tab
VisTab:CreateSection("ESP (Refresh every 2s)")
VisTab:CreateToggle({Name="ESP Players", CurrentValue=Settings.ESPPlayers, Flag="ESPPlayers", Callback=function(v) Settings.ESPPlayers=v if not v then clearAllESP() end end})
VisTab:CreateSlider({Name="ESP Refresh Interval", Range={1,5}, Increment=1, Suffix="s", CurrentValue=Settings.ESPRefresh, Flag="ESPRefresh", Callback=function(v) Settings.ESPRefresh=v end})
VisTab:CreateToggle({Name="Team Check (hide allies)", CurrentValue=Settings.ESPTeamCheck, Flag="ESPTeamCheck", Callback=function(v) Settings.ESPTeamCheck=v end})
VisTab:CreateToggle({Name="Highlight Silhouette (risky/visible)", CurrentValue=Settings.ESPHighlight, Flag="ESPHighlight", Callback=function(v) Settings.ESPHighlight=v end})
VisTab:CreateSlider({Name="Max ESP Distance", Range={50,1000}, Increment=10, Suffix=" studs", CurrentValue=Settings.ESPMaxDist, Flag="ESPMaxDist", Callback=function(v) Settings.ESPMaxDist=v end})
VisTab:CreateSection("Camera & Light")
VisTab:CreateToggle({Name="Fullbright", CurrentValue=Settings.Fullbright, Flag="Fullbright", Callback=function(v)
    Settings.Fullbright = v
    if v then _Light.Brightness = 2 _Light.ClockTime = 14 _Light.FogEnd = 1e6 _Light.GlobalShadows = false
    else _Light.Brightness = origBright _Light.GlobalShadows = true end
end})
VisTab:CreateSlider({Name="Camera FOV", Range={70,120}, Increment=1, CurrentValue=Settings.FOV, Flag="FOV", Callback=function(v) Settings.FOV=v end})

-- Movement Tab
MoveTab:CreateSection("Speed & Jump")
MoveTab:CreateToggle({Name="Speed Hack", CurrentValue=Settings.SpeedEnabled, Flag="SpeedEnabled", Callback=function(v) Settings.SpeedEnabled=v end})
MoveTab:CreateSlider({Name="WalkSpeed", Range={16,300}, Increment=1, CurrentValue=Settings.SpeedValue, Flag="SpeedValue", Callback=function(v) Settings.SpeedValue=v end})
MoveTab:CreateToggle({Name="Jump Power", CurrentValue=Settings.JumpEnabled, Flag="JumpEnabled", Callback=function(v) Settings.JumpEnabled=v end})
MoveTab:CreateSlider({Name="JumpPower", Range={50,300}, Increment=1, CurrentValue=Settings.JumpPower, Flag="JumpPower", Callback=function(v) Settings.JumpPower=v end})
MoveTab:CreateToggle({Name="Infinite Jump", CurrentValue=Settings.InfiniteJump, Flag="InfiniteJump", Callback=function(v) Settings.InfiniteJump=v end})
MoveTab:CreateSection("Fly & Noclip")
MoveTab:CreateToggle({Name="Fly (Space / Ctrl)", CurrentValue=Settings.FlyEnabled, Flag="FlyEnabled", Callback=function(v) Settings.FlyEnabled=v end})
MoveTab:CreateSlider({Name="Fly Speed", Range={10,200}, Increment=1, CurrentValue=Settings.FlySpeed, Flag="FlySpeed", Callback=function(v) Settings.FlySpeed=v end})
MoveTab:CreateToggle({Name="Noclip", CurrentValue=Settings.Noclip, Flag="Noclip", Callback=function(v) Settings.Noclip=v end})
MoveTab:CreateToggle({Name="Anti-Fling", CurrentValue=Settings.AntiFling, Flag="AntiFling", Callback=function(v) Settings.AntiFling=v end})
MoveTab:CreateToggle({Name="Anti-Ragdoll", CurrentValue=Settings.AntiRagdoll, Flag="AntiRagdoll", Callback=function(v) Settings.AntiRagdoll=v end})

-- Misc Tab
MiscTab:CreateSection("Auto Interact")
MiscTab:CreateToggle({Name="Auto Interact Prompts", CurrentValue=Settings.AutoInteract, Flag="AutoInteract", Callback=function(v) Settings.AutoInteract=v end})
MiscTab:CreateSlider({Name="Interact Range", Range={5,80}, Increment=1, CurrentValue=Settings.InteractRange, Flag="InteractRange", Callback=function(v) Settings.InteractRange=v end})
MiscTab:CreateSection("Other")
MiscTab:CreateToggle({Name="Anti-AFK", CurrentValue=Settings.AntiAFK, Flag="AntiAFK", Callback=function(v) Settings.AntiAFK=v end})
MiscTab:CreateButton({
    Name = "Rejoin Server",
    Callback = function()
        _TPS:Teleport(game.PlaceId, _player)
    end
})

-- Mobile Rayfield canvas fix
task.spawn(function()
    task.wait(0.5)
    local pg = _player:FindFirstChild("PlayerGui")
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
    Title = "Global Hub",
    Content = "FPS edition loaded. FOV circle + fixed ESP ready.",
    Duration = 4
})
