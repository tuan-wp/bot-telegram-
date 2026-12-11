--[[ ==================================================================
     Blox Fruits · SILENT AIM (Mobile)  v3
     ------------------------------------------------------------------
     v3 SỬA ĐÚNG 3 LỖI BẠN BÁO:  "bật aim lên là không di chuyển được,
                                  không bấm được chiêu"

     NGUYÊN NHÂN THẬT (không phải lỗi aim, là lỗi hook + UI):

     (1) HOOK BỊ ĐỆ QUY VÔ HẠN -> treo cả client
         v2 gọi aimDirPoint() ngay trong __namecall hook, mà aimDirPoint()
         lại gọi FindFirstChild (cũng là namecall) -> hook gọi lại chính nó
         -> đệ quy không đáy -> Lua thread của game treo
         -> CoreScript (di chuyển, nút chiêu) chết theo = đứng im + không bấm được.
         FIX: aim point được tính MỘT LẦN mỗi frame trong RenderStepped,
              hook chỉ đọc biến đã cache, không gọi hàm nặng, có khoá
              internalCall chặn hẳn đệ quy, toàn bộ hook bọc pcall.

     (2) PANEL ĐÈ LÊN CẦN ĐIỀU KHIỂN
         v2 đặt panel 196x196 ở góc trên-trái -> trên mobile nó trùm
         đúng vùng joystick, mà frame.Active = true nên nó NUỐT hết
         touch -> không kéo được joystick.
         FIX: panel dời lên giữa phía trên, nhỏ lại (178x184), thu gọn
              thành nút tròn "BF" 36x36, không nằm trên joystick / nút chiêu.

     (3) AUTO HIT GỌI Tool:Activate() LIÊN TỤC 0.12s
         Mỗi lần Activate là khoá nhân vật vào animation đánh.
         Bấm chiêu của bạn bị chính cái Activate đó cắt ngang -> "bấm không ra chiêu".
         FIX: chỉ tự đánh khi
               - không có ngón tay nào chạm màn hình (nhả tay 0.3s mới đánh lại)
               - nhân vật đang không di chuyển
               - mục tiêu nằm trong tầm đánh thật (26 studs)
               - tool đang bật (không phải lúc đang CD / đang cast)
             4 điều kiện này bật/tắt được trên panel (nút MOV + HIT).

     ------------------------------------------------------------------
     Giữ nguyên từ v2:
       • Camera KHÔNG bị khoá, bạn tự xoay bằng tay
       • Tầm aim tối đa 1000 studs (nút TẦM +/-)
       • Chống rung khi lại gần: bám HumanoidRootPart + lọc thông thấp
         + CFrame chống vector suy biến + khoá mục tiêu có trễ
       • Silent ở tầng Mouse.Hit / Mouse.Target / Mouse.UnitRay
         và Workspace:Raycast / FindPartOnRay*
       • Không đụng .ROBLOSECURITY, không gửi dữ liệu ra ngoài
     ================================================================== ]]

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInput  = game:GetService("UserInputService")
local Workspace  = game:GetService("Workspace")

local LP     = Players.LocalPlayer
local Mouse  = LP:GetMouse()
local Camera = Workspace.CurrentCamera
local unpack = unpack or table.unpack
local vec2   = Vector2.new

local RAY_LEN = 5000
local UP      = Vector3.new(0, 1, 0)
local ZAX     = Vector3.new(0, 0, 1)

-- ==================== CẤU HÌNH ====================
local CFG = {
    -- aim
    FOV           = 320,     -- đường kính vòng aim (px)
    MaxDist       = 1000,    -- tầm khoá tối đa (studs)
    LongRange     = 300,     -- trên mức này nhận mục tiêu bằng nón góc
    LongFovDeg    = 22,      -- nón góc cho mục tiêu xa (0 = tắt)

    HitPart       = "Head",
    CloseRange    = 35,
    SmoothNear    = 0.10,    -- làm mượt khi gần (tăng nếu vẫn rung)
    SmoothFar     = 0.015,

    -- ==== PHẦN CHỐNG KHOÁ DI CHUYỂN / KHOÁ CHIÊU (mới ở v3) ====
    RespectInput  = true,    -- đang chạm màn hình thì KHÔNG tự đánh
    InputGrace    = 0.30,    -- nhả tay bao lâu thì đánh lại (giây)
    MovePause     = true,    -- đang di chuyển thì KHÔNG tự đánh
    HitOnlyNear   = 26,      -- chỉ tự đánh khi mục tiêu trong 26 studs
    SkillSafe     = true,    -- không Activate khi tool đang CD / cast

    -- ==== tự đánh ====
    AutoAttack    = true,
    AutoEquip     = true,
    HitCD         = 0.14,
    HitCDClose    = 0.20,

    -- ==== mục tiêu ====
    TargetMobs    = true,
    TargetPlayers = true,
    TeamCheck     = true,
    WallCheck     = false,

    -- ==== spoof ====
    RaySpoof      = true,    -- bẻ Workspace:Raycast / FindPartOnRay*
    MouseSpoof    = true,    -- bẻ Mouse.Hit / Target / UnitRay
}
-- ==================================================

local aimOn       = true
local targetModel, targetPart, targetLabel
local internalCall = false       -- true = đang chạy code nội bộ, hook phải nhường
local lastHit     = 0
local touchCount  = 0            -- số ngón tay đang chạm màn hình
local inputBusyAt = 0            -- thời điểm cuối cùng có input

-- aim point đã tính sẵn cho frame hiện tại (hook chỉ đọc cái này)
local cachedPoint, cachedOrigin

local aimSmooth, aimSmoothPart, aimLastT

local function now() return os.clock() end

local function myChar() return LP.Character end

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
    return vec2(sp.X, sp.Y)
end

local function visible(pos, originPos)
    if not CFG.WallCheck then return true end
    local clear = true
    pcall(function()
        local params = RaycastParams.new()
        local okT, ft = pcall(function() return Enum.RaycastFilterType.Exclude end)
        params.FilterType = okT and ft or Enum.RaycastFilterType.Blacklist
        local filter = {}
        local c = myChar()
        if c then filter[#filter + 1] = c end
        if targetModel then filter[#filter + 1] = targetModel end
        params.FilterDescendantsInstances = filter
        clear = (Workspace:Raycast(originPos, pos - originPos, params) == nil)
    end)
    return clear
end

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

    -- giữ mục tiêu cũ -> chống nhảy qua nhảy lại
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
    local bias = keep and 0.75 or 1.0   -- phải gần hơn 25% mới đổi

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

local function smoothedAimPos()
    local raw = rawAimPos()
    if not raw then
        aimSmooth, aimSmoothPart, aimLastT = nil, nil, nil
        return nil
    end

    local t  = now()
    local dt = aimLastT and math.min(t - aimLastT, 0.10) or 0.016
    aimLastT = t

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

local function aimDirPoint()
    local tp = smoothedAimPos()
    if not tp then return nil end
    local o = Camera.CFrame.Position
    local vec = tp - o

    if vec.Magnitude < 3 then
        local root = myRoot()
        if root then
            local dd = tp - root.Position
            if dd.Magnitude > 1 then
                return o + dd.Unit * RAY_LEN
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
    local up = UP
    if math.abs(dir:Dot(up)) > 0.995 then up = ZAX end
    local ok, cf = pcall(CFrame.lookAt, o, o + dir, up)
    if ok and cf then return cf end
    return Camera.CFrame
end

-- ---------- HOOK SILENT (chỉ đọc cache, không tính toán) ----------
local getNamecall = getnamecallmethod or get_namecall_method

local function handleNamecall(oldFn, self, ...)
    if not aimOn or internalCall or not cachedPoint then
        return oldFn(self, ...)
    end

    local ok, method = pcall(getNamecall)
    if not ok or type(method) ~= "string" then
        return oldFn(self, ...)
    end

    if CFG.RaySpoof and self == Workspace then
        if method == "Raycast" then
            local _, _, params = ...
            local dir = cachedPoint - cachedOrigin
            if dir.Magnitude < 1e-3 then return oldFn(self, ...) end
            return oldFn(self, cachedOrigin, dir, params)
        elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList"
            or method == "FindPartOnRayWithWhitelist" then
            local dir = cachedPoint - cachedOrigin
            if dir.Magnitude < 1e-3 then return oldFn(self, ...) end
            local args = { ... }
            args[1] = Ray.new(cachedOrigin, dir)
            return oldFn(self, unpack(args))
        end
    end

    return oldFn(self, ...)
end

local function handleIndex(oldFn, self, key)
    if aimOn and not internalCall and self == Mouse and cachedPoint and CFG.MouseSpoof then
        if key == "Hit" then
            return safeCFrame(cachedOrigin, cachedPoint)
        elseif key == "Target" then
            return targetPart
        elseif key == "UnitRay" then
            local dir = cachedPoint - cachedOrigin
            if dir.Magnitude > 1e-3 then
                return Ray.new(cachedOrigin, dir)
            end
        end
    end
    return oldFn(self, key)
end

local hookedNC, hookedIDX = false, false

-- __namecall
do
    local oldNC
    local newNC = function(self, ...)
        if not oldNC then return self end
        local ok, a, b, c, d, e, f, g, h = pcall(handleNamecall, oldNC, self, ...)
        if ok then return a, b, c, d, e, f, g, h end
        return oldNC(self, ...)
    end

    if hookmetamethod then
        local ok, ret = pcall(hookmetamethod, game, "__namecall", newNC)
        if ok and ret then
            oldNC = ret
            hookedNC = true
        end
    end
    if not hookedNC and getrawmetatable then
        local mt = getrawmetatable(game)
        if mt and mt.__namecall then
            local old = mt.__namecall
            pcall(setreadonly, mt, false)
            mt.__namecall = function(self, ...)
                if not old then return self end
                local ok, a, b, c, d, e = pcall(handleNamecall, old, self, ...)
                if ok then return a, b, c, d, e end
                return old(self, ...)
            end
            pcall(setreadonly, mt, true)
            if not oldNC then oldNC = old end
            hookedNC = true
        end
    end
end

-- __index (chỉ dùng cho Mouse)
do
    local oldIDX
    local newIDX = function(self, key)
        if not oldIDX then return nil end
        local ok, v = pcall(handleIndex, oldIDX, self, key)
        if ok then return v end
        return oldIDX(self, key)
    end

    if hookmetamethod then
        local ok, ret = pcall(hookmetamethod, game, "__index", newIDX)
        if ok and ret then
            oldIDX = ret
            hookedIDX = true
        end
    end
    if not hookedIDX and getrawmetatable then
        local mt = getrawmetatable(game)
        if mt and mt.__index then
            local old = mt.__index
            pcall(setreadonly, mt, false)
            mt.__index = function(self, key)
                if not old then return nil end
                local ok, v = pcall(handleIndex, old, self, key)
                if ok then return v end
                return old(self, key)
            end
            pcall(setreadonly, mt, true)
            oldIDX = old
            hookedIDX = true
        end
    end
end

-- ---------- THEO DÕI INPUT (để không giành tay với bạn) ----------
UserInput.InputBegan:Connect(function(input)
    local t = input.UserInputType
    if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
        touchCount = touchCount + 1
        inputBusyAt = now()
    end
end)

UserInput.InputEnded:Connect(function(input)
    local t = input.UserInputType
    if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
        touchCount = math.max(0, touchCount - 1)
        inputBusyAt = now()
    end
end)

UserInput.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseMovement then
        inputBusyAt = now()
    end
end)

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

local function autoAttackStep()
    if not aimOn or not CFG.AutoAttack then return end
    if not targetPart or not targetPart.Parent then return end

    -- 1) đang chạm màn hình (joystick / nút chiêu) -> nhường tay bạn
    if CFG.RespectInput then
        if touchCount > 0 then return end
        if now() - inputBusyAt < CFG.InputGrace then return end
    end

    local char = myChar()
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end

    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    -- 2) đang di chuyển -> không đánh (đánh là khoá animation -> đi không được)
    if CFG.MovePause and hum.MoveDirection.Magnitude > 0.1 then return end

    -- 3) chỉ đánh khi mục tiêu trong tầm đánh thật
    local d = (targetPart.Position - root.Position).Magnitude
    if d > CFG.HitOnlyNear then return end
    if d > CFG.MaxDist then return end

    local cd = CFG.HitCD
    if d <= CFG.CloseRange then cd = math.max(CFG.HitCD, CFG.HitCDClose) end
    if now() - lastHit < cd then return end

    local tool = char:FindFirstChildOfClass("Tool")
    if not tool and CFG.AutoEquip then
        tool = equipTool()
    end
    if not tool then return end

    -- 4) tool đang CD / đang cast chiêu -> không chen vào
    if CFG.SkillSafe and tool.Enabled == false then return end

    lastHit = now()
    pcall(function() tool:Activate() end)
end

-- ---------- UI ----------
local refreshUI

local function makeUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "BF_SilentAim"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.Parent = (gethui and gethui()) or LP:WaitForChild("PlayerGui")

    -- panel nhỏ, đặt giữa phía TRÊN -> không đè joystick (dưới-trái) và nút chiêu (dưới-phải)
    local frame = Instance.new("Frame")
    frame.Name = "Panel"
    frame.Size = UDim2.new(0, 178, 0, 184)
    frame.Position = UDim2.new(0.5, -89, 0, 8)
    frame.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
    frame.BackgroundTransparency = 0.15
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.ClipsDescendants = true
    frame.Parent = gui
    do
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = frame
        local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(0, 190, 255); s.Transparency = 0.45; s.Parent = frame
    end

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -12, 0, 20)
    title.Position = UDim2.new(0, 8, 0, 4)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextColor3 = Color3.fromRGB(0, 200, 255)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = "SILENT AIM v3"
    title.Parent = frame

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -16, 0, 16)
    status.Position = UDim2.new(0, 8, 0, 24)
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.Gotham
    status.TextSize = 10
    status.TextColor3 = Color3.fromRGB(200, 205, 215)
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Text = "aim:ON hit:ON mov:OK"
    status.Parent = frame

    local info = Instance.new("TextLabel")
    info.Size = UDim2.new(1, -16, 0, 14)
    info.Position = UDim2.new(0, 8, 0, 42)
    info.BackgroundTransparency = 1
    info.Font = Enum.Font.Gotham
    info.TextSize = 9
    info.TextColor3 = Color3.fromRGB(140, 150, 165)
    info.TextXAlignment = Enum.TextXAlignment.Left
    info.TextTruncate = Enum.TextTruncate.AtEnd
    info.Text = "fov 320  range 1000"
    info.Parent = frame

    local function btn(text, x, y, w, color)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, w, 0, 26)
        b.Position = UDim2.new(0, x, 0, y)
        b.BackgroundColor3 = color
        b.BorderSizePixel = 0
        b.AutoButtonColor = true
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 10
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.Text = text
        b.Parent = frame
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 7); c.Parent = b
        return b
    end

    local blue = Color3.fromRGB(0, 140, 200)
    local gray = Color3.fromRGB(52, 58, 72)
    local red  = Color3.fromRGB(120, 45, 45)

    local bAim  = btn("AIM: ON",  8, 60, 82, blue)
    local bHit  = btn("HIT: ON", 94, 60, 82, blue)
    local bFovM = btn("FOV -",    8, 90, 82, gray)
    local bFovP = btn("FOV +",   94, 90, 82, gray)
    local bRngM = btn("TẦM -",    8, 118, 82, gray)
    local bRngP = btn("TẦM +",   94, 118, 82, gray)
    local bMov  = btn("MOV: OK",  8, 146, 82, blue)
    local bHide = btn("THU GỌN", 94, 146, 82, Color3.fromRGB(40, 44, 55))

    local function refresh()
        bAim.Text = "AIM: " .. (aimOn and "ON" or "OFF")
        bHit.Text = "HIT: " .. (CFG.AutoAttack and "ON" or "OFF")
        bAim.BackgroundColor3 = aimOn and blue or red
        bHit.BackgroundColor3 = CFG.AutoAttack and blue or red

        local movOK = CFG.RespectInput or CFG.MovePause
        bMov.Text = "MOV: " .. (movOK and "OK" or "OFF")
        bMov.BackgroundColor3 = movOK and blue or red

        status.Text = string.format("aim:%s hit:%s mov:%s hook:%s",
            aimOn and "ON" or "OFF",
            CFG.AutoAttack and "ON" or "OFF",
            movOK and "OK" or "OFF",
            hookedNC and "OK" or "half")
        info.Text = string.format("fov %d  range %d  %s", CFG.FOV, CFG.MaxDist, targetLabel or "no target")
    end
    refreshUI = refresh

    bAim.MouseButton1Click:Connect(function() aimOn = not aimOn; refresh() end)
    bHit.MouseButton1Click:Connect(function() CFG.AutoAttack = not CFG.AutoAttack; refresh() end)
    bFovM.MouseButton1Click:Connect(function() CFG.FOV = math.max(120, CFG.FOV - 40); refresh() end)
    bFovP.MouseButton1Click:Connect(function() CFG.FOV = math.min(720, CFG.FOV + 40); refresh() end)
    bRngM.MouseButton1Click:Connect(function() CFG.MaxDist = math.max(50, CFG.MaxDist - 250); refresh() end)
    bRngP.MouseButton1Click:Connect(function() CFG.MaxDist = math.min(1000, CFG.MaxDist + 250); refresh() end)
    bMov.MouseButton1Click:Connect(function()
        local v = not (CFG.RespectInput or CFG.MovePause)
        CFG.RespectInput, CFG.MovePause = v, v
        refresh()
    end)

    -- nút tròn thay cho panel sau khi thu gọn
    local dot = Instance.new("TextButton")
    dot.Size = UDim2.new(0, 38, 0, 38)
    dot.Position = UDim2.new(0.5, 60, 0, 8)
    dot.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
    dot.BackgroundTransparency = 0.15
    dot.BorderSizePixel = 0
    dot.AutoButtonColor = true
    dot.Font = Enum.Font.GothamBold
    dot.TextSize = 11
    dot.TextColor3 = Color3.fromRGB(0, 200, 255)
    dot.Text = "BF"
    dot.Visible = false
    dot.Parent = gui
    do
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = dot
        local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(0, 190, 255); s.Transparency = 0.45; s.Parent = dot
    end

    bHide.MouseButton1Click:Connect(function()
        frame.Visible = false
        dot.Visible = true
        refresh()
    end)
    dot.MouseButton1Click:Connect(function()
        frame.Visible = true
        dot.Visible = false
        refresh()
    end)

    -- kéo panel bằng tay
    local dragging, dragStart, startPos
    frame.InputBegan:Connect(function(i)
        local t = i.UserInputType
        if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
            dragging = true
            dragStart = i.Position
            startPos = frame.Position
        end
    end)
    frame.InputEnded:Connect(function(i)
        local t = i.UserInputType
        if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UserInput.InputChanged:Connect(function(i)
        if not dragging then return end
        local t = i.UserInputType
        if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
            local d = i.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)

    refresh()
    return gui
end

pcall(makeUI)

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
        internalCall = true          -- chặn hook trong lúc mình tự gọi hàm
        local ok = pcall(function()
            if aimOn then pickTarget()
            else targetModel, targetPart, targetLabel = nil, nil, nil end
        end)
        internalCall = false
        if not ok then
            targetModel, targetPart, targetLabel = nil, nil, nil
        end
    end

    -- tính aim point 1 lần / frame, hook chỉ đọc cache
    internalCall = true
    local okP = pcall(function()
        if aimOn and targetPart and targetPart.Parent then
            cachedPoint  = aimDirPoint()
            cachedOrigin = Camera.CFrame.Position
        else
            cachedPoint, cachedOrigin = nil, nil
        end
    end)
    internalCall = false
    if not okP then cachedPoint, cachedOrigin = nil, nil end

    if circle then
        if aimOn then
            circle.Position = Camera.ViewportSize * 0.5
            circle.Radius   = CFG.FOV * 0.5
            circle.Visible  = true
        else
            circle.Visible  = false
        end
    end

    uiAcc = uiAcc + dt
    if uiAcc >= 0.25 and refreshUI then
        uiAcc = 0
        pcall(refreshUI)
    end
end)

RunService.Heartbeat:Connect(function()
    pcall(autoAttackStep)
end)

-- trạng thái
if not (hookedNC and hookedIDX) then
    warn("[BF SilentAim v3] Executor khong cho hook day du -> silent chi chay mot phan.")
else
    print("[BF SilentAim v3] hook OK · range " .. CFG.MaxDist ..
          " · khong khoa di chuyen · khong gianh nut chieu")
end
