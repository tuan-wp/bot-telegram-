--[[ ==================================================================
     Blox Fruits · SILENT AIM (Mobile)  —  KHÔNG KHOÁ CAMERA
     --------------------------------------------------------------
     • Camera đứng yên, bạn tự xoay bằng tay như bình thường
     • Đòn đánh được "bẻ" hướng về mục tiêu ở tầng silent:
         - Mouse.Hit / Mouse.Target / Mouse.UnitRay  bị spoof
         - Workspace:Raycast / FindPartOnRay*         bị spoof
       => client gửi hit lên server với toạ độ mục tiêu
     • Auto hit bằng Tool:Activate() — không tap bừa vào UI mobile
     • Không đụng .ROBLOSECURITY, không gửi dữ liệu ra ngoài

     Dùng: dán vào executor (Delta / Fluxus / Zaka / Arceus / Hydrogen)
           rồi Execute. Bấm nút trên panel để bật/tắt.
     ================================================================== ]]

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInput  = game:GetService("UserInputService")
local Workspace  = game:GetService("Workspace")

local LP     = Players.LocalPlayer
local Mouse  = LP:GetMouse()
local Camera = Workspace.CurrentCamera
local unpack = unpack or table.unpack
local v2     = Vector2.new

-- ==================== CẤU HÌNH ====================
local CFG = {
    FOV           = 320,     -- đường kính vòng tròn aim (px). Mobile: 300-360
    MaxDist       = 220,     -- tầm xa tối đa (studs)
    HitPart       = "Head",  -- "Head" hoặc "HumanoidRootPart"
    AutoAttack    = true,    -- tự đánh khi có mục tiêu trong FOV
    AutoEquip     = true,    -- tự rút tool trong Backpack
    HitCD         = 0.10,    -- nghỉ giữa 2 lần đánh
    TargetMobs    = true,    -- nhắm quái (Workspace.Enemies)
    TargetPlayers = true,    -- nhắm người chơi khác
    TeamCheck     = true,    -- bỏ qua người cùng team
    WallCheck     = false,   -- true = chỉ nhắm mục tiêu nhìn thấy (nặng máy hơn)
}
-- ==================================================

local aimOn     = true
local targetModel, targetPart, targetLabel
local internalCall = false       -- chặn hook spoof chính script mình
local lastHit   = 0

-- ---------- helper ----------
local function now()
    return os.clock()
end

local function myChar()
    return LP.Character
end

local function myRoot()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function validPart(m)
    if not m or not m.Parent then return nil end
    local hum = m:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil end
    local p = m:FindFirstChild(CFG.HitPart) or m:FindFirstChild("HumanoidRootPart")
    if not p then return nil end
    return p
end

-- ---------- chọn mục tiêu ----------
local function screenPos(world)
    local sp, onScreen = Camera:WorldToViewportPoint(world)
    if not onScreen or sp.Z <= 0 then return nil end
    return v2(sp.X, sp.Y)
end

local function visible(pos, originPos)
    if not CFG.WallCheck then return true end
    local ok, clear = pcall(function()
        internalCall = true
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local filter = {}
        local c = myChar()
        if c then filter[#filter + 1] = c end
        if targetModel then filter[#filter + 1] = targetModel end
        params.FilterDescendantsInstances = filter
        local hit = Workspace:Raycast(originPos, pos - originPos, params)
        return hit == nil
    end)
    internalCall = false
    if not ok then return true end
    return clear
end

local function pickTarget()
    local root = myRoot()
    if not root then
        targetModel, targetPart, targetLabel = nil, nil, nil
        return
    end
    local myPos   = root.Position
    local originP = Camera.CFrame.Position
    local center  = Camera.ViewportSize * 0.5
    local radius  = CFG.FOV * 0.5

    local best, bestDist, bestPart = nil, math.huge, nil

    local function consider(model)
        local part = validPart(model)
        if not part then return end
        local d = (part.Position - myPos).Magnitude
        if d > CFG.MaxDist or d >= bestDist then return end
        local sp = screenPos(part.Position)
        if not sp then return end
        if (sp - center).Magnitude > radius then return end
        if not visible(part.Position, originP) then return end
        best, bestDist, bestPart = model, d, part
    end

    if CFG.TargetMobs then
        local folders = {
            Workspace:FindFirstChild("Enemies"),
            Workspace:FindFirstChild("Bosses"),
        }
        for _, f in ipairs(folders) do
            if f then
                for _, m in ipairs(f:GetChildren()) do
                    if m:IsA("Model") then consider(m) end
                end
            end
        end
    end

    if CFG.TargetPlayers then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and plr.Character then
                local skip = false
                if CFG.TeamCheck then
                    local t1, t2 = plr.Team, LP.Team
                    if t1 and t2 and t1 == t2 then skip = true end
                end
                if not skip then consider(plr.Character) end
            end
        end
    end

    targetModel, targetPart = best, bestPart
    if best then
        targetLabel = string.format("%s  [%dm]", best.Name, math.floor(bestDist))
    else
        targetLabel = nil
    end
end

-- ---------- HOOK SILENT ----------
local function aimPos()
    if targetPart and targetPart.Parent then
        return targetPart.Position
    end
    return nil
end

local function handleNamecall(oldFn, self, ...)
    local method = getnamecallmethod and getnamecallmethod() or ""
    if aimOn and not internalCall then
        local tp = aimPos()
        if tp then
            local origin = Camera.CFrame.Position
            if method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList"
               or method == "FindPartOnRayWithWhitelist" then
                local args = { ... }
                args[1] = Ray.new(origin, (tp - origin).Unit * 2000)
                return oldFn(self, unpack(args))
            elseif method == "Raycast" then
                local _, _, params = ...
                return oldFn(self, origin, (tp - origin).Unit * 2000, params)
            end
        end
    end
    return oldFn(self, ...)
end

local function handleIndex(oldFn, self, key)
    if aimOn and not internalCall and self == Mouse then
        local tp = aimPos()
        if tp then
            if key == "Hit" then
                return CFrame.lookAt(Camera.CFrame.Position, tp)
            elseif key == "Target" then
                return targetPart
            elseif key == "UnitRay" then
                local o = Camera.CFrame.Position
                return Ray.new(o, (tp - o).Unit * 2000)
            end
        end
    end
    return oldFn(self, key)
end

local hookedNC, hookedIDX = false, false
local refNamecall, refIndex

if hookmetamethod then
    local ok1, old1 = pcall(hookmetamethod, game, "__namecall", function(self, ...)
        return handleNamecall(refNamecall, self, ...)
    end)
    if ok1 then
        refNamecall = old1
        hookedNC = true
    end
    local ok2, old2 = pcall(hookmetamethod, game, "__index", function(self, key)
        return handleIndex(refIndex, self, key)
    end)
    if ok2 then
        refIndex = old2
        hookedIDX = true
    end
end

-- fallback nếu executor không có hookmetamethod
if (not hookedNC or not hookedIDX) and getrawmetatable then
    local mt = getrawmetatable(game)
    if mt then
        if not hookedNC and mt.__namecall then
            local old = mt.__namecall
            pcall(setreadonly, mt, false)
            mt.__namecall = function(self, ...)
                return handleNamecall(old, self, ...)
            end
            pcall(setreadonly, mt, true)
            hookedNC = true
        end
        if not hookedIDX and mt.__index then
            local old = mt.__index
            pcall(setreadonly, mt, false)
            mt.__index = function(self, key)
                return handleIndex(old, self, key)
            end
            pcall(setreadonly, mt, true)
            hookedIDX = true
        end
    end
end

-- ---------- AUTO ATTACK ----------
local function equipTool()
    local char = myChar()
    if not char then return nil end
    local held = char:FindFirstChildOfClass("Tool")
    if held then return held end
    local bp = LP:FindFirstChild("Backpack")
    if not bp then return nil end
    local pick
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") then
            local n = string.lower(t.Name)
            if string.find(n, "sword") or string.find(n, "gun")
               or string.find(n, "fruit") or string.find(n, "blade") then
                pick = t
                break
            end
            pick = pick or t
        end
    end
    if pick then
        pcall(function() pick.Parent = char end)
        return pick
    end
    return nil
end

-- ---------- UI ----------
local function makeUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "BF_SilentAim"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.Parent = (gethui and gethui()) or LP:WaitForChild("PlayerGui")

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 196, 0, 128)
    frame.Position = UDim2.new(0, 14, 0, 110)
    frame.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
    frame.BackgroundTransparency = 0.12
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Parent = gui
    do
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = frame
        local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(0, 190, 255); s.Transparency = 0.45; s.Parent = frame
    end

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -12, 0, 22)
    title.Position = UDim2.new(0, 8, 0, 4)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextColor3 = Color3.fromRGB(0, 200, 255)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = "SILENT AIM  ·  Blox Fruits"
    title.Parent = frame

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -16, 0, 18)
    status.Position = UDim2.new(0, 8, 0, 26)
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.Gotham
    status.TextSize = 11
    status.TextColor3 = Color3.fromRGB(200, 205, 215)
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Text = "aim: ON   hit: ON   fov: " .. CFG.FOV
    status.Parent = frame

    local function btn(text, x, y, w, color)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, w, 0, 26)
        b.Position = UDim2.new(0, x, 0, y)
        b.BackgroundColor3 = color
        b.BorderSizePixel = 0
        b.AutoButtonColor = true
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 12
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.Text = text
        b.Parent = frame
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 7); c.Parent = b
        return b
    end

    local bAim  = btn("AIM: ON", 8, 48, 86, Color3.fromRGB(0, 140, 200))
    local bHit  = btn("HIT: ON", 102, 48, 86, Color3.fromRGB(0, 140, 200))
    local bFovM = btn("FOV -", 8, 80, 86, Color3.fromRGB(52, 58, 72))
    local bFovP = btn("FOV +", 102, 80, 86, Color3.fromRGB(52, 58, 72))
    local bHide = btn("Ẩn", 8, 112, 180, Color3.fromRGB(40, 44, 55))

    local function refresh()
        bAim.Text = "AIM: " .. (aimOn and "ON" or "OFF")
        bHit.Text = "HIT: " .. (CFG.AutoAttack and "ON" or "OFF")
        bAim.BackgroundColor3  = aimOn and Color3.fromRGB(0, 140, 200) or Color3.fromRGB(120, 45, 45)
        bHit.BackgroundColor3  = CFG.AutoAttack and Color3.fromRGB(0, 140, 200) or Color3.fromRGB(120, 45, 45)
        status.Text = string.format("aim:%s  hit:%s  fov:%d", aimOn and "ON" or "OFF", CFG.AutoAttack and "ON" or "OFF", CFG.FOV)
    end

    bAim.MouseButton1Click:Connect(function() aimOn = not aimOn; refresh() end)
    bHit.MouseButton1Click:Connect(function() CFG.AutoAttack = not CFG.AutoAttack; refresh() end)
    bFovM.MouseButton1Click:Connect(function()
        CFG.FOV = math.max(120, CFG.FOV - 40); refresh()
    end)
    bFovP.MouseButton1Click:Connect(function()
        CFG.FOV = math.min(720, CFG.FOV + 40); refresh()
    end)
    bHide.MouseButton1Click:Connect(function() frame.Visible = false; gui.Enabled = false end)
    refresh()

    -- kéo panel bằng tay / chuột
    local dragging, dragStart, startPos
    frame.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
           or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = i.Position
            startPos = frame.Position
        end
    end)
    frame.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
           or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UserInput.InputChanged:Connect(function(i)
        if not dragging then return end
        if i.UserInputType == Enum.UserInputType.MouseMovement
           or i.UserInputType == Enum.UserInputType.Touch then
            local d = i.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)

    return gui
end

local okUI = pcall(makeUI)

-- ---------- FOV CIRCLE ----------
local circle
if typeof and typeof(Drawing) == "table" and Drawing.new then
    local ok = pcall(function()
        circle = Drawing.new("Circle")
        circle.Thickness = 1.5
        circle.NumSides = 48
        circle.Color = Color3.fromRGB(0, 200, 255)
        circle.Filled = false
        circle.Transparency = 0.85
        circle.Visible = false
    end)
    if not ok then circle = nil end
end

-- ---------- LOOP ----------
local acc = 0
RunService.RenderStepped:Connect(function(dt)
    acc = acc + dt
    if acc >= 0.06 then
        acc = 0
        if aimOn then pickTarget() else
            targetModel, targetPart, targetLabel = nil, nil, nil
        end
    end

    if circle then
        if aimOn then
            circle.Position = Camera.ViewportSize * 0.5
            circle.Radius   = CFG.FOV * 0.5
            circle.Visible  = true
        else
            circle.Visible = false
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if not aimOn or not CFG.AutoAttack then return end
    if not targetPart or not targetPart.Parent then return end
    if now() - lastHit < CFG.HitCD then return end

    local char = myChar()
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end

    local tool = char:FindFirstChildOfClass("Tool")
    if not tool and CFG.AutoEquip then
        tool = equipTool()
    end
    if not tool then return end

    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local d = (targetPart.Position - root.Position).Magnitude
    if d > CFG.MaxDist then return end

    lastHit = now()
    pcall(function() tool:Activate() end)
end)

-- báo trạng thái hook ra console
if not (hookedNC and hookedIDX) then
    warn("[BF SilentAim] Executor không cho hook đầy đủ -> silent chỉ chạy một phần (cần hookmetamethod).")
end
