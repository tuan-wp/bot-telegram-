--[[ ==================================================================
     Blox Fruits · SILENT AIM (Mobile)  v2  —  KHÔNG KHOÁ CAMERA
     --------------------------------------------------------------
     v2 SỬA 2 THỨ BẠN YÊU CẦU:
       (1) Tầm aim xa tối đa 1000  (mặc định 1000, bấm TẦM +/- trên panel)
       (2) Fix màn hình giật giật khi lại gần mục tiêu:
            - gần thì bám HumanoidRootPart (Head nhấp nhô theo anim -> gây rung)
            - aim point được lọc thông thấp, gần thì mượt mạnh
            - CFrame.lookAt chống vector suy biến (mục tiêu sát camera)
            - khoá mục tiêu có trễ: phải gần hơn 25% mới đổi, không nhảy qua lại
            - tự giãn nhịp đánh khi ở gần -> không giật animation
       (3) Mục tiêu xa (> 300) được nhận thêm bằng nón góc nhìn,
           vì ở 1000 studs mục tiêu nằm ngoài vòng FOV pixel
     --------------------------------------------------------------
     • Camera đứng yên, bạn tự xoay bằng tay như bình thường
     • Đòn đánh được "bẻ" hướng về mục tiêu ở tầng silent:
         - Mouse.Hit / Mouse.Target / Mouse.UnitRay  bị spoof
         - Workspace:Raycast / FindPartOnRay*         bị spoof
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

local RAY_LEN = 5000      -- độ dài tia spoof, phải phủ hơn MaxDist

-- ==================== CẤU HÌNH ====================
local CFG = {
    FOV           = 320,     -- đường kính vòng tròn aim (px). Mobile: 300-360
    MaxDist       = 1000,    -- TẦM XA TỐI ĐA (studs ~ m)  <-- đã lên 1000
    LongRange     = 300,     -- trên mức này nhận mục tiêu thêm bằng nón góc
    LongFovDeg    = 22,      -- nón góc cho mục tiêu xa (độ). 0 = tắt

    HitPart       = "Head",  -- "Head" hoặc "HumanoidRootPart"
    CloseRange    = 35,      -- dưới mức này bật chế độ chống rung

    SmoothNear    = 0.10,    -- làm mượt khi gần (lớn = mượt hơn, 0 = tắt)
    SmoothFar     = 0.015,   -- khi xa (nhỏ = bám sát gần như tức thời)

    AutoAttack    = true,    -- tự đánh khi có mục tiêu
    AutoEquip     = true,    -- tự rút tool trong Backpack
    HitCD         = 0.12,    -- nghỉ giữa 2 lần đánh
    HitCDClose    = 0.20,    -- nghỉ khi ở gần (chống giật animation)

    TargetMobs    = true,    -- nhắm quái (Workspace.Enemies / Bosses)
    TargetPlayers = true,    -- nhắm người chơi khác
    TeamCheck     = true,    -- bỏ qua người cùng team
    WallCheck     = false,   -- true = chỉ nhắm mục tiêu nhìn thấy (nặng máy)
}
-- ==================================================

local aimOn     = true
local targetModel, targetPart, targetLabel
local internalCall = false       -- chặn hook spoof chính script mình
local lastHit   = 0

-- trạng thái làm mượt aim
local aimSmooth, aimSmoothPart, aimLastT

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

-- trong vòng FOV pixel, hoặc trong nón góc nếu mục tiêu ở rất xa
local function inFov(part, center, radius)
    local camPos = Camera.CFrame.Position
    local sp = screenPos(part.Position)
    if sp and (sp - center).Magnitude <= radius then return true end

    if CFG.LongFovDeg > 0 then
        local vec  = part.Position - camPos
        local dist = vec.Magnitude
        if dist > CFG.LongRange and dist > 0.5 then
            local dot = math.clamp(Camera.CFrame.LookVector:Dot(vec.Unit), -1, 1)
            if math.deg(math.acos(dot)) <= CFG.LongFovDeg then return true end
        end
    end
    return false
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

    -- 1) giữ mục tiêu cũ nếu vẫn hợp lệ -> chống nhảy qua nhảy lại (nguồn giật)
    local keep, keepDist, keepPart
    if targetModel then
        local p = validPart(targetModel)
        if p then
            local d = (p.Position - myPos).Magnitude
            if d <= CFG.MaxDist and inFov(p, center, radius)
               and visible(p.Position, originP) then
                keep, keepDist, keepPart = targetModel, d, p
            end
        end
    end

    local best, bestDist, bestPart = keep, keepDist, keepPart
    local bias = keep and 0.75 or 1.0   -- phải gần hơn 25% mới đổi mục tiêu

    local function consider(model)
        if model == keep then return end
        local part = validPart(model)
        if not part then return end
        local d = (part.Position - myPos).Magnitude
        if d > CFG.MaxDist then return end
        if best and d >= bestDist * bias then return end
        if not inFov(part, center, radius) then return end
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
        targetLabel = string.format("%s [%dm]", best.Name, math.floor(bestDist))
    else
        targetLabel = nil
    end
end

-- ---------- ĐIỂM NGẮM (chống rung) ----------
-- gần thì bám thân, chỉ nhích 25% về phía part -> vẫn trúng đầu nhưng không rung
local function rawAimPos()
    if not (targetPart and targetPart.Parent) then return nil end
    local camPos = Camera.CFrame.Position
    local d = (targetPart.Position - camPos).Magnitude
    if d <= CFG.CloseRange and targetModel then
        local hrp = targetModel:FindFirstChild("HumanoidRootPart")
        if hrp then
            return hrp.Position:Lerp(targetPart.Position, 0.25)
        end
    end
    return targetPart.Position
end

-- lọc thông thấp: gần mượt mạnh, xa gần như tức thời
local function smoothedAimPos()
    local raw = rawAimPos()
    if not raw then
        aimSmooth, aimSmoothPart, aimLastT = nil, nil, nil
        return nil
    end

    local t  = now()
    local dt = aimLastT and math.min(t - aimLastT, 0.10) or 0.016
    aimLastT = t

    -- đổi mục tiêu / đổi part -> bám ngay, không trượt
    if aimSmoothPart ~= targetPart or not aimSmooth then
        aimSmoothPart = targetPart
        aimSmooth = raw
        return raw
    end

    local dist = (raw - Camera.CFrame.Position).Magnitude
    local tau  = (dist <= CFG.CloseRange) and CFG.SmoothNear or CFG.SmoothFar
    if tau <= 0 then
        aimSmooth = raw
        return raw
    end

    local k = 1 - math.exp(-dt / tau)
    aimSmooth = aimSmooth:Lerp(raw, math.clamp(k, 0, 1))
    return aimSmooth
end

-- điểm đích ổn định, không suy biến khi mục tiêu sát camera
local function aimDirPoint()
    local tp = smoothedAimPos()
    if not tp then return nil end
    local o = Camera.CFrame.Position
    local vec = tp - o

    if vec.Magnitude < 3 then
        local root = myRoot()
        if root then
            local v2v = tp - root.Position
            if v2v.Magnitude > 1 then
                return o + v2v.Unit * RAY_LEN
            end
        end
        return o + Camera.CFrame.LookVector * RAY_LEN
    end
    return o + vec.Unit * RAY_LEN
end

local function safeCFrame(o, point)
    local vec = point - o
    if vec.Magnitude < 1e-3 then return Camera.CFrame end
    local dir = vec.Unit
    local up = Vector3.yAxis
    if math.abs(dir:Dot(up)) > 0.995 then up = Vector3.zAxis end
    local ok, cf = pcall(CFrame.lookAt, o, o + dir, up)
    if ok and cf then return cf end
    return Camera.CFrame
end

-- ---------- HOOK SILENT ----------
local function handleNamecall(oldFn, self, ...)
    local method = getnamecallmethod and getnamecallmethod() or ""
    if aimOn and not internalCall then
        local tp = aimDirPoint()
        if tp then
            local origin = Camera.CFrame.Position
            if method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList"
               or method == "FindPartOnRayWithWhitelist" then
                local args = { ... }
                args[1] = Ray.new(origin, (tp - origin))
                return oldFn(self, unpack(args))
            elseif method == "Raycast" then
                local _, _, params = ...
                return oldFn(self, origin, (tp - origin), params)
            end
        end
    end
    return oldFn(self, ...)
end

local function handleIndex(oldFn, self, key)
    if aimOn and not internalCall and self == Mouse then
        local tp = aimDirPoint()
        if tp then
            if key == "Hit" then
                return safeCFrame(Camera.CFrame.Position, tp)
            elseif key == "Target" then
                return targetPart
            elseif key == "UnitRay" then
                local o = Camera.CFrame.Position
                return Ray.new(o, (tp - o))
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
    frame.Size = UDim2.new(0, 196, 0, 196)
    frame.Position = UDim2.new(0, 14, 0, 100)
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
    title.Text = "SILENT AIM v2  ·  Blox Fruits"
    title.Parent = frame

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -16, 0, 18)
    status.Position = UDim2.new(0, 8, 0, 26)
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.Gotham
    status.TextSize = 11
    status.TextColor3 = Color3.fromRGB(200, 205, 215)
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Text = "aim: ON   hit: ON"
    status.Parent = frame

    local info = Instance.new("TextLabel")
    info.Size = UDim2.new(1, -16, 0, 18)
    info.Position = UDim2.new(0, 8, 0, 44)
    info.BackgroundTransparency = 1
    info.Font = Enum.Font.Gotham
    info.TextSize = 10
    info.TextColor3 = Color3.fromRGB(140, 150, 165)
    info.TextXAlignment = Enum.TextXAlignment.Left
    info.TextTruncate = Enum.TextTruncate.AtEnd
    info.Text = "fov 320   range 1000"
    info.Parent = frame

    local function btn(text, x, y, w, color)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, w, 0, 26)
        b.Position = UDim2.new(0, x, 0, y)
        b.BackgroundColor3 = color
        b.BorderSizePixel = 0
        b.AutoButtonColor = true
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 11
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.Text = text
        b.Parent = frame
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 7); c.Parent = b
        return b
    end

    local bAim  = btn("AIM: ON", 8, 66, 86, Color3.fromRGB(0, 140, 200))
    local bHit  = btn("HIT: ON", 102, 66, 86, Color3.fromRGB(0, 140, 200))
    local bFovM = btn("FOV -", 8, 96, 86, Color3.fromRGB(52, 58, 72))
    local bFovP = btn("FOV +", 102, 96, 86, Color3.fromRGB(52, 58, 72))
    local bRngM = btn("TẦM -", 8, 126, 86, Color3.fromRGB(52, 58, 72))
    local bRngP = btn("TẦM +", 102, 126, 86, Color3.fromRGB(52, 58, 72))
    local bHide = btn("Ẩn", 8, 160, 180, Color3.fromRGB(40, 44, 55))

    local function refresh()
        bAim.Text = "AIM: " .. (aimOn and "ON" or "OFF")
        bHit.Text = "HIT: " .. (CFG.AutoAttack and "ON" or "OFF")
        bAim.BackgroundColor3 = aimOn and Color3.fromRGB(0, 140, 200) or Color3.fromRGB(120, 45, 45)
        bHit.BackgroundColor3 = CFG.AutoAttack and Color3.fromRGB(0, 140, 200) or Color3.fromRGB(120, 45, 45)
        status.Text = string.format("aim:%s  hit:%s", aimOn and "ON" or "OFF", CFG.AutoAttack and "ON" or "OFF")
        info.Text = string.format("fov %d  range %d  %s", CFG.FOV, CFG.MaxDist, targetLabel or "no target")
    end

    bAim.MouseButton1Click:Connect(function() aimOn = not aimOn; refresh() end)
    bHit.MouseButton1Click:Connect(function() CFG.AutoAttack = not CFG.AutoAttack; refresh() end)
    bFovM.MouseButton1Click:Connect(function()
        CFG.FOV = math.max(120, CFG.FOV - 40); refresh()
    end)
    bFovP.MouseButton1Click:Connect(function()
        CFG.FOV = math.min(720, CFG.FOV + 40); refresh()
    end)
    bRngM.MouseButton1Click:Connect(function()
        CFG.MaxDist = math.max(50, CFG.MaxDist - 250); refresh()
    end)
    bRngP.MouseButton1Click:Connect(function()
        CFG.MaxDist = math.min(1000, CFG.MaxDist + 250); refresh()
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

    return gui, refresh
end

local okUI, gui, refreshUI = pcall(makeUI)
if type(refreshUI) ~= "function" then refreshUI = nil end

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
local acc, uiAcc = 0, 0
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

    uiAcc = uiAcc + dt
    if uiAcc >= 0.25 and refreshUI then
        uiAcc = 0
        pcall(refreshUI)
    end
end)

RunService.Heartbeat:Connect(function()
    if not aimOn or not CFG.AutoAttack then return end
    if not targetPart or not targetPart.Parent then return end

    local char = myChar()
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end

    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local d = (targetPart.Position - root.Position).Magnitude
    if d > CFG.MaxDist then return end

    -- gần thì giãn nhịp đánh -> không giật animation
    local cd = CFG.HitCD
    if d <= CFG.CloseRange then cd = math.max(CFG.HitCD, CFG.HitCDClose) end
    if now() - lastHit < cd then return end

    local tool = char:FindFirstChildOfClass("Tool")
    if not tool and CFG.AutoEquip then
        tool = equipTool()
    end
    if not tool then return end

    lastHit = now()
    pcall(function() tool:Activate() end)
end)

-- báo trạng thái hook ra console
if not (hookedNC and hookedIDX) then
    warn("[BF SilentAim] Executor không cho hook đầy đủ -> silent chỉ chạy một phần (cần hookmetamethod).")
else
    print("[BF SilentAim v2] hook OK · range " .. CFG.MaxDist .. " · anti-jitter ON")
end
