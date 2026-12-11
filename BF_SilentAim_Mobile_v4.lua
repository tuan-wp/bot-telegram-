--[[ ==================================================================
     Blox Fruits · SILENT AIM (Mobile)  v4  —  BẢN CHỐNG GIẬT
     ------------------------------------------------------------------
     BẠN BÁO:  "Nó bị giật giật"  (bật aim lên là màn hình rung/giật)

     NGUYÊN NHÂN THẬT  —  đo từ video bạn gửi:
       ·  Camera KHÔNG hề dịch chuyển: phân tích khung hình cho thấy
          độ dịch giữa các frame = 0 px (cả 4 góc màn hình).
          => không phải khoá camera, không phải aim kéo camera.
       ·  Nhưng từ giây 1.6 trở đi, số pixel thay đổi mỗi frame
          nhảy từ ~200 lên 60.000 – 600.000 (gần như toàn màn hình).
          => hình bị XOAY/QUAY liên tục, không phải dịch chuyển.
       ·  Đúng đặc trưng của việc NHÂN VẬT BỊ QUAY ĐI QUAY LẠI.

     Vì sao nhân vật bị quay:
       v3 spoof Mouse.Hit 24/7. Blox Fruits khi đánh sẽ xoay nhân vật
       theo hướng Mouse.Hit NGAY LÚC đánh. Auto hit lại gọi
       Tool:Activate() mỗi 0.12s  ->  mỗi 0.12s nhân vật xoay theo
       một hướng hơi khác  ->  camera bám sau lưng nhân vật  ->  GIẬT.
       Cộng thêm: điểm ngắm là Head, mà Head nhấp nhô theo animation
       chạy/đánh  ->  hướng ngắm đổi liên tục từng frame.

     ĐÃ SỬA (4 thay đổi cốt lõi):
       (1) SPOOF CÓ CỬA SỔ: Mouse.Hit/Target/UnitRay chỉ bị thay trong
           0.12s quanh lúc đánh. Ngoài cửa sổ đó trả về giá trị gốc
           ->  lúc bình thường nhân vật KHÔNG bị quay -> hết giật.
       (2) ĐIỂM NGẮM BỊ "KHOÁ" (lock point): neo vào HumanoidRootPart
           với độ cao cố định, KHÔNG dùng Head. Điểm này chỉ cập nhật
           khi mục tiêu di chuyển quá vùng chết (dead-zone) rồi đứng
           yên  ->  mỗi lần đánh xoay về ĐÚNG MỘT hướng  ->  không rung.
       (3) KHOÁ MỤC TIÊU CHẶT HƠN: chỉ đổi mục tiêu khi gần hơn 30%,
           và sau khi đổi phải chờ 0.4s  ->  không nhảy qua nhảy lại.
       (4) NHỊP ĐÁNH CHẬM LẠI: 0.25s thường / 0.30s khi sát nhau.
           Vẫn đủ nhanh, mà animation không bị restart liên tục.

     GIỮ NGUYÊN:
       ·  Camera KHÔNG bị khoá, bạn tự xoay bằng tay
       ·  Tầm aim 1000 studs (nút TẦM +/-)
       ·  Không giành joystick / nút chiêu (panel dời lên trên, có THU GỌN)
       ·  Silent ở tầng Mouse.Hit / Mouse.Target / Mouse.UnitRay
          và Workspace:Raycast / FindPartOnRay*
       ·  Không đụng .ROBLOSECURITY, không gửi dữ liệu ra ngoài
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
    -- ==== aim ====
    FOV           = 320,     -- đường kính vòng aim (px)
    MaxDist       = 1000,    -- tầm khoá tối đa (studs)
    LongRange     = 300,     -- trên mức này nhận mục tiêu bằng nón góc
    LongFovDeg    = 22,      -- nón góc cho mục tiêu xa (0 = tắt)

    -- ==== chống giật (mới v4) ====
    Anchor        = "HumanoidRootPart",  -- neo điểm ngắm vào đây, KHÔNG dùng Head
    YOffset       = 0.8,     -- độ cao điểm ngắm so với tâm nhân vật (studs)
    DeadzoneNear  = 0.9,     -- sát nhau: mục tiêu phải lệch > 0.9 studs mới cập nhật điểm ngắm
    DeadzoneFar   = 3.0,     -- xa: ngưỡng 3 studs
    CloseRange    = 35,
    SwitchBias    = 0.70,    -- mục tiêu mới phải gần hơn 30% mới đổi
    SwitchCD      = 0.40,    -- đổi mục tiêu xong chờ 0.4s mới được đổi tiếp
    AttackHold    = 0.12,    -- cửa sổ spoof quanh lúc đánh (giây)
    SpoofMode     = "attack",-- "attack" = chỉ spoof lúc đánh (HẾT GIẬT) | "always" = spoof 24/7 (bản cũ)

    -- ==== không giành tay với bạn ====
    RespectInput  = true,
    InputGrace    = 0.30,
    MovePause     = true,
    HitOnlyNear   = 26,
    SkillSafe     = true,

    -- ==== tự đánh ====
    AutoAttack    = true,
    AutoEquip     = true,
    HitCD         = 0.25,    -- nhịp đánh thường
    HitCDClose    = 0.30,    -- nhịp khi sát nhau

    -- ==== mục tiêu ====
    TargetMobs    = true,
    TargetPlayers = true,
    TeamCheck     = true,
    WallCheck     = false,

    -- ==== spoof ====
    RaySpoof      = true,
    MouseSpoof    = true,
}
-- ==================================================

local aimOn        = true
local targetModel, targetPart, targetLabel
local internalCall = false
local lastHit      = 0
local lastSwitch   = 0
local touchCount   = 0
local inputBusyAt  = 0

-- điểm ngắm đã khoá (world position)
local aimPoint, aimPart

-- cửa sổ spoof quanh lúc đánh
local attackHoldUntil = 0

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
    local p = m:FindFirstChild(CFG.Anchor) or m:FindFirstChild("HumanoidRootPart")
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

    -- giữ mục tiêu cũ (chống nhảy qua nhảy lại)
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
    local bias       = keep and CFG.SwitchBias or 1.0
    local canSwitch  = (keep == nil) or ((now() - lastSwitch) >= CFG.SwitchCD)

    local function consider(model)
        if model == keep then return end
        if not canSwitch then return end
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

    if best ~= targetModel then
        lastSwitch = now()
        aimPoint, aimPart = nil, nil   -- đổi mục tiêu -> khoá lại điểm ngắm
    end

    targetModel, targetPart = best, bestPart
    if best then
        targetLabel = string.format("%s [%dm]", best.Name, math.floor(bestDist))
    else
        targetLabel = nil
    end
end

-- ---------- ĐIỂM NGẮM BỊ KHOÁ (chống rung) ----------
-- Trả về 1 điểm CỐ ĐỊNH trên mục tiêu. Chỉ đổi khi mục tiêu đi quá dead-zone.
local function updateAimPoint()
    if not (targetPart and targetPart.Parent and targetModel) then
        aimPoint, aimPart = nil, nil
        return
    end

    -- neo: HumanoidRootPart + độ cao cố định -> không bám animation đầu/cổ
    local anchor = targetModel:FindFirstChild(CFG.Anchor)
    if not anchor then anchor = targetPart end
    local base = anchor.Position
    local want = Vector3.new(base.X, base.Y + CFG.YOffset, base.Z)

    if aimPart ~= anchor or not aimPoint then
        aimPart  = anchor
        aimPoint = want
        return
    end

    local dist = (want - Camera.CFrame.Position).Magnitude
    local dz   = (dist <= CFG.CloseRange) and CFG.DeadzoneNear or CFG.DeadzoneFar

    -- CHỈ cập nhật khi lệch quá ngưỡng, và cập nhật dứt khoát (không lerp từng frame)
    if (want - aimPoint).Magnitude > dz then
        aimPoint = want
    end
end

-- hướng ngắm: từ camera tới điểm khoá
local function aimDirPoint()
    if not aimPoint then return nil end
    local o = Camera.CFrame.Position
    local vec = aimPoint - o

    if vec.Magnitude < 3 then
        local root = myRoot()
        if root then
            local dd = aimPoint - root.Position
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

-- ---------- có đang trong cửa sổ spoof không ----------
local function spoofActive()
    if not aimOn or internalCall or not aimPoint then return false end
    if not CFG.MouseSpoof then return false end
    if CFG.SpoofMode == "always" then return true end
    return now() <= attackHoldUntil
end

-- ---------- HOOK SILENT ----------
local getNamecall = getnamecallmethod or get_namecall_method

local function handleNamecall(oldFn, self, ...)
    if not aimOn or internalCall or not aimPoint then
        return oldFn(self, ...)
    end

    local ok, method = pcall(getNamecall)
    if not ok or type(method) ~= "string" then
        return oldFn(self, ...)
    end

    -- Raycast / FindPartOnRay không quay nhân vật -> giữ spoof thường trực
    if CFG.RaySpoof and self == Workspace then
        local origin = Camera.CFrame.Position
        if method == "Raycast" then
            local _, _, params = ...
            local dir = aimPoint - origin
            if dir.Magnitude < 1e-3 then return oldFn(self, ...) end
            return oldFn(self, origin, dir, params)
        elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList"
            or method == "FindPartOnRayWithWhitelist" then
            local dir = aimPoint - origin
            if dir.Magnitude < 1e-3 then return oldFn(self, ...) end
            local args = { ... }
            args[1] = Ray.new(origin, dir)
            return oldFn(self, unpack(args))
        end
    end

    return oldFn(self, ...)
end

local function handleIndex(oldFn, self, key)
    if self == Mouse and spoofActive() then
        local origin = Camera.CFrame.Position
        if key == "Hit" then
            return safeCFrame(origin, aimPoint)
        elseif key == "Target" then
            if CFG.Anchor == "HumanoidRootPart" and targetModel then
                return targetModel:FindFirstChild("HumanoidRootPart") or targetPart
            end
            return targetPart
        elseif key == "UnitRay" then
            local dir = aimPoint - origin
            if dir.Magnitude > 1e-3 then
                return Ray.new(origin, dir)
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

-- ---------- THEO DÕI INPUT ----------
-- vùng nút chiêu trên mobile (góc dưới-phải) : chạm vào đây = sắp đánh
local function inSkillZone(pos)
    local vp = Camera.ViewportSize
    return pos.X > vp.X * 0.55 and pos.Y > vp.Y * 0.45
end

UserInput.InputBegan:Connect(function(input)
    local t = input.UserInputType
    if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
        touchCount = touchCount + 1
        inputBusyAt = now()
        -- bấm nút chiêu tay -> mở cửa sổ spoof ngắn để silent vẫn ăn
        if CFG.SpoofMode == "attack" then
            local ok, zone = pcall(inSkillZone, input.Position)
            if ok and zone then
                attackHoldUntil = now() + CFG.AttackHold
            end
        end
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
-- công cụ đang cầm: mỗi lần Activated (tự đánh hoặc bạn bấm) mở cửa sổ spoof
local watchedTool
local function watchTool()
    local char = myChar()
    if not char then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if tool and tool ~= watchedTool then
        watchedTool = tool
        pcall(function()
            tool.Activated:Connect(function()
                attackHoldUntil = now() + CFG.AttackHold
            end)
        end)
    end
end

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
    if not aimPoint then return end

    -- 1) đang chạm màn hình -> nhường tay bạn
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

    -- 2) đang di chuyển -> không đánh
    if CFG.MovePause and hum.MoveDirection.Magnitude > 0.1 then return end

    -- 3) chỉ đánh khi mục tiêu trong tầm đánh thật
    local d = (aimPoint - root.Position).Magnitude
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

    -- 4) tool đang CD / đang cast -> không chen vào
    if CFG.SkillSafe and tool.Enabled == false then return end

    lastHit = now()
    -- MỞ CỬA SỔ SPOOF đúng lúc đánh -> nhân vật chỉ xoay 1 lần, hướng luôn giống nhau
    attackHoldUntil = now() + CFG.AttackHold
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

    local frame = Instance.new("Frame")
    frame.Name = "Panel"
    frame.Size = UDim2.new(0, 178, 0, 212)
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
    title.Text = "SILENT AIM v4"
    title.Parent = frame

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -16, 0, 16)
    status.Position = UDim2.new(0, 8, 0, 24)
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.Gotham
    status.TextSize = 10
    status.TextColor3 = Color3.fromRGB(200, 205, 215)
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Text = "aim:ON hit:ON"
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
    local green= Color3.fromRGB(35, 130, 85)

    local bAim  = btn("AIM: ON",  8, 60, 82, blue)
    local bHit  = btn("HIT: ON", 94, 60, 82, blue)
    local bFovM = btn("FOV -",    8, 90, 82, gray)
    local bFovP = btn("FOV +",   94, 90, 82, gray)
    local bRngM = btn("TẦM -",    8, 118, 82, gray)
    local bRngP = btn("TẦM +",   94, 118, 82, gray)
    local bMov  = btn("MOV: OK",  8, 146, 82, blue)
    local bAnt  = btn("GIẬT: OFF", 94, 146, 82, green)
    local bHide = btn("THU GỌN",  8, 178, 168, Color3.fromRGB(40, 44, 55))

    local function refresh()
        bAim.Text = "AIM: " .. (aimOn and "ON" or "OFF")
        bHit.Text = "HIT: " .. (CFG.AutoAttack and "ON" or "OFF")
        bAim.BackgroundColor3 = aimOn and blue or red
        bHit.BackgroundColor3 = CFG.AutoAttack and blue or red

        local movOK = CFG.RespectInput or CFG.MovePause
        bMov.Text = "MOV: " .. (movOK and "OK" or "OFF")
        bMov.BackgroundColor3 = movOK and blue or red

        -- nút này: đang chống giật = "GIẬT: OFF" (màu xanh), tắt chống giật = "GIẬT: ON" (đỏ)
        local anti = (CFG.SpoofMode == "attack")
        bAnt.Text = "GIẬT: " .. (anti and "OFF" or "ON")
        bAnt.BackgroundColor3 = anti and green or red

        status.Text = string.format("aim:%s hit:%s spoof:%s",
            aimOn and "ON" or "OFF",
            CFG.AutoAttack and "ON" or "OFF",
            anti and "atk" or "24/7")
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
    bAnt.MouseButton1Click:Connect(function()
        -- đổi giữa "chỉ spoof lúc đánh" (hết giật) và "spoof 24/7" (bản cũ, sẽ giật)
        if CFG.SpoofMode == "attack" then
            CFG.SpoofMode = "always"
        else
            CFG.SpoofMode = "attack"
        end
        refresh()
    end)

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
        internalCall = true
        local ok = pcall(function()
            if aimOn then pickTarget()
            else targetModel, targetPart, targetLabel = nil, nil, nil end
            watchTool()
        end)
        internalCall = false
        if not ok then
            targetModel, targetPart, targetLabel = nil, nil, nil
        end
    end

    internalCall = true
    local okP = pcall(function()
        if aimOn and targetPart and targetPart.Parent then
            updateAimPoint()
        else
            aimPoint, aimPart = nil, nil
        end
    end)
    internalCall = false
    if not okP then aimPoint, aimPart = nil, nil end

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

if not (hookedNC and hookedIDX) then
    warn("[BF SilentAim v4] Executor khong cho hook day du -> silent chi chay mot phan.")
else
    print("[BF SilentAim v4] hook OK · range " .. CFG.MaxDist ..
          " · spoof:" .. CFG.SpoofMode .. " · khong khoa camera")
end
