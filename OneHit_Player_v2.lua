--[[=========================================================================
    ONE HIT PLAYER  v2  ·  Roblox combat script (PC + Mobile)

    Khac ban cu o 3 cho:
      1. KHONG doan ten remote nua -> co SPY + tu hoc remote danh that
      2. Ban damage vao moi tham so so trong remote da hoc (co clamp)
      3. AOE: 1 cu bam danh nhieu muc tieu (spoof Mouse.Hit tung muc tieu)

    Lan dau chay: bat Debug + Spy, vao game danh vai cai, roi xem console.
    No se in ra ten remote that + kieu tham so -> biet chinh xac no gui gi.
=========================================================================]]

--============================  CAU HINH  ==================================
local CFG = {
    Enabled       = true,
    ShowPanel     = true,
    ToggleKey     = Enum.KeyCode.RightControl,
    Debug         = true,     -- lan dau de true, xong doi false cho nhe

    -- ---- nhan damage ----
    Multiplier    = 999,      -- server kick thi ha 50 / 200 / 30
    Cap           = 1000000,  -- tran sau khi nhan
    MinNum        = 2,        -- chi nhan so >= 2 (0/1 la flag, khong phai dmg)
    MaxNum        = 5000,     -- so lon hon coi la toa do / id -> khong dung

    -- ---- tu hoc remote danh ----
    Learn         = true,     -- tu danh dau remote nao la remote danh
    AttackWindow  = 0.45,     -- giay: remote fire trong khoang nay sau khi bam = remote danh

    -- ---- AOE ----
    AOE           = true,     -- 1 don danh nhieu muc tieu
    AOERange      = 34,

    -- ---- auto danh ----
    AutoRange     = 34,
    AutoDelay     = 0.10,
    HitPart       = "Head",

    -- ---- mob ----
    LocalMobKill  = false,    -- ep Humanoid.Health = 0 cho mob gan minh

    -- ---- spy ----
    Spy           = true,
    SpyLimit      = 80,       -- giu toi da bao nhieu ten remote trong bang
}
--==========================================================================

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP         = Players.LocalPlayer

--============================  TIEN ICH  ==================================
local function pack(...)
    return { n = select("#", ...), ... }
end

local function unpackp(t)
    return table.unpack(t, 1, t.n or #t)
end

local function log(...)
    if CFG.Debug then
        print("[ONEHIT]", ...)
    end
end

local function notify(txt)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "ONE HIT v2",
            Text = tostring(txt),
            Duration = 3,
        })
    end)
end

--==============================  SPY  =====================================
-- Ghi lai moi remote ma client gui di: ten + kieu/vi du tham so.
-- Day la thu tra loi cau hoi "vi sao no khong one hit".
local SPY = { order = {}, data = {} }

-- Bang remote da hoc la "remote danh" (khai bao truoc dumpSpy de khong bi nil)
local learned = {}

local function spyRecord(name, pk)
    local d = SPY.data[name]
    if not d then
        d = { hits = 0, types = {}, sample = {}, first = os.clock() }
        SPY.data[name] = d
        table.insert(SPY.order, name)
        if #SPY.order > CFG.SpyLimit then
            local drop = table.remove(SPY.order, 1)
            SPY.data[drop] = nil
        end
    end

    d.hits = d.hits + 1
    d.types, d.sample = {}, {}

    local cnt = math.min(pk.n or 0, 8)
    for i = 1, cnt do
        local v = pk[i]
        table.insert(d.types, typeof(v))
        if type(v) == "number" then
            table.insert(d.sample, string.format("%.4f", v))
        elseif typeof(v) == "Instance" then
            table.insert(d.sample, v.Name)
        elseif typeof(v) == "string" then
            table.insert(d.sample, v:sub(1, 32))
        elseif typeof(v) == "Vector3" or typeof(v) == "CFrame" then
            table.insert(d.sample, typeof(v))
        else
            table.insert(d.sample, tostring(v):sub(1, 24))
        end
    end

    if pk.n == 0 then
        d.types = { "<khong co tham so>" }
        d.sample = { "-" }
    end
end

local function dumpSpy()
    print("===== ONE HIT · SPY (remote client gui di) =====")
    for _, name in ipairs(SPY.order) do
        local d = SPY.data[name]
        print(string.format("[%4d] %s", d.hits, name))
        print("       type : " .. table.concat(d.types, " , "))
        print("       value: " .. table.concat(d.sample, " , "))
        print(learned[name] and "       -> DANH DAU: remote danh" or "       -> chua hoc")
    end
    print("================================================")
end

--========================  TU HOC REMOTE DANH  ============================
local lastAttack = 0
local attackMark = false

local function markAttack()
    lastAttack = os.clock()
    attackMark = true
end

-- Remote chac chan khong phai don danh -> bo qua
local SKIP_KEYS = {
    "transport", "check", "get", "stat", "data", "sync", "ping", "chat",
    "report", "analytic", "buy", "sell", "shop", "inv", "quest", "spawn",
    "follow", "camera", "mouse", "move", "walk", "sit", "equip", "load",
}

local function skipName(name)
    local n = string.lower(name)
    for _, k in ipairs(SKIP_KEYS) do
        if string.find(n, k, 1, true) then return true end
    end
    return false
end

-- Goi trong namecall: neu dang trong cua so danh -> hoc ten nay
local function tryLearn(name)
    if not attackMark then return end
    if (os.clock() - lastAttack) > CFG.AttackWindow then
        attackMark = false
        return
    end
    if skipName(name) then return end
    if not learned[name] then
        learned[name] = true
        log("hoc duoc remote danh:", name)
        notify("Remote danh: " .. name)
    end
end

--========================  NHAN DAMAGE TRONG ARGS  ========================
local function scaleArgs(pk)
    local changed = false
    for i = 1, (pk.n or 0) do
        local v = pk[i]
        if type(v) == "number" and v >= CFG.MinNum and v <= CFG.MaxNum then
            local nv = v * CFG.Multiplier
            if nv > CFG.Cap then nv = CFG.Cap end
            pk[i] = nv
            changed = true
        end
    end
    return changed
end

local function shouldScale(name)
    if not CFG.Enabled then return false end
    if skipName(name) then return false end
    if learned[name] then return true end
    -- chua hoc xong: chi nhan trong cua so danh de thu
    if (os.clock() - lastAttack) <= CFG.AttackWindow then return true end
    return false
end

--==============================  HOOK  ====================================
local oldNamecall, oldIndex
local hookedNamecall, hookedIndex = false, false

local function getMethod()
    local ok, m = pcall(function()
        return getnamecallmethod()
    end)
    if ok then return m end
    return nil
end

local function newNamecall(self, ...)
    local method = getMethod()

    if method == "FireServer" or method == "InvokeServer" or method == "Fire" then
        local name = "?"
        if typeof(self) == "Instance" then
            name = self.Name
        else
            local ok, n = pcall(function() return self.Name end)
            if ok and type(n) == "string" then name = n end
        end

        local pk = pack(...)

        if CFG.Spy then spyRecord(name, pk) end
        if CFG.Learn then tryLearn(name) end

        if shouldScale(name) and scaleArgs(pk) then
            log("scale", name, "<-", CFG.Multiplier .. "x")
            return oldNamecall(self, unpackp(pk))
        end
    end

    return oldNamecall(self, ...)
end

local function tryHookNamecall()
    if hookedNamecall then return true end
    local ok = pcall(function()
        oldNamecall = hookmetamethod(game, "__namecall", newNamecall)
    end)
    hookedNamecall = ok and oldNamecall ~= nil
    return hookedNamecall
end

--============================  MOUSE SPOOF  ===============================
-- Chi spoof trong luc danh (aimPos ~= nil) -> khong lam giat camera 24/7
local mouse = LP:GetMouse()
local mouseOrigin = Vector3.zero
local aimPos, aimPart

local function newIndex(self, key)
    if aimPos and self == mouse then
        if key == "Hit" then
            return CFrame.new(aimPos)
        elseif key == "Target" then
            return aimPart
        elseif key == "UnitRay" then
            local dir = (aimPos - mouseOrigin)
            if dir.Magnitude < 0.001 then dir = Vector3.new(0, 0, -1) end
            return Ray.new(mouseOrigin, dir.Unit * 2000)
        elseif key == "Origin" then
            return mouseOrigin
        end
    end
    return oldIndex(self, key)
end

local function tryHookIndex()
    if hookedIndex then return true end
    local ok = pcall(function()
        oldIndex = hookmetamethod(game, "__index", newIndex)
    end)
    hookedIndex = ok and oldIndex ~= nil
    return hookedIndex
end

--========================  TIM MUC TIEU  ==================================
local function isPlayerChar(model)
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character == model then return true end
    end
    return false
end

local function alive(part)
    if not part or not part.Parent then return false end
    local hum = part.Parent:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    return true
end

local function getTargets()
    local char = LP.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return {} end

    local list = {}
    for _, m in ipairs(workspace:GetChildren()) do
        local hum = m:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 and m ~= char then
            local hrp = m:FindFirstChild("HumanoidRootPart")
            if hrp then
                local isP = isPlayerChar(m)
                if (isP and CFG.AutoRange > 0) or (not isP) then
                    local d = (hrp.Position - root.Position).Magnitude
                    if d <= CFG.AutoRange then
                        local part = m:FindFirstChild(CFG.HitPart) or hrp
                        table.insert(list, { model = m, part = part, dist = d })
                    end
                end
            end
        end
    end

    table.sort(list, function(a, b) return a.dist < b.dist end)
    return list
end

--========================  DANH 1 MUC TIEU  ===============================
local function equippedTool()
    local char = LP.Character
    if not char then return nil end
    return char:FindFirstChildOfClass("Tool")
end

local function strikeAt(part)
    local tool = equippedTool()
    if not tool then return false end

    aimPos  = part.Position
    aimPart = part

    local ok = pcall(function()
        tool:Activate()
    end)

    task.delay(0.08, function()
        if aimPart == part then
            aimPos  = nil
            aimPart = nil
        end
    end)

    return ok
end

--============================  AUTO DANH  =================================
local autoOn = false

local function autoLoop()
    if autoOn then return end
    autoOn = true

    task.spawn(function()
        while CFG.Enabled and autoOn do
            local ok, err = pcall(function()
                if CFG.Enabled then
                    local targets = getTargets()
                    if #targets > 0 then
                        if CFG.AOE then
                            for i = 1, math.min(#targets, 6) do
                                strikeAt(targets[i].part)
                                task.wait(CFG.AutoDelay)
                            end
                        else
                            strikeAt(targets[1].part)
                        end
                    end
                end
            end)
            if not ok and CFG.Debug then
                warn("[ONEHIT] auto:", err)
            end
            task.wait(CFG.AutoDelay)
        end
        autoOn = false
    end)
end

--========================  LOCAL MOB KILL  ================================
task.spawn(function()
    while true do
        task.wait(0.25)
        if CFG.Enabled and CFG.LocalMobKill then
            pcall(function()
                local char = LP.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if not root then return end
                for _, m in ipairs(workspace:GetChildren()) do
                    local hum = m:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 and not isPlayerChar(m) then
                        local hrp = m:FindFirstChild("HumanoidRootPart")
                        if hrp and (hrp.Position - root.Position).Magnitude <= CFG.AutoRange then
                            hum.Health = 0
                        end
                    end
                end
            end)
        end
    end
end)

--============================  PANEL  =====================================
local function buildPanel()
    local parent = (gethui and gethui()) or LP:WaitForChild("PlayerGui")
    if parent:FindFirstChild("OneHitV2") then
        parent.OneHitV2:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "OneHitV2"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parent

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 168, 0, 96)
    frame.Position = UDim2.new(0, 12, 0, 76)
    frame.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    frame.BackgroundTransparency = 0.12
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Draggable = true
    frame.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 24)
    title.BackgroundTransparency = 1
    title.Text = "ONE HIT v2"
    title.TextColor3 = Color3.fromRGB(255, 210, 90)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.Parent = frame

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 34)
    btn.Position = UDim2.new(0, 10, 0, 28)
    btn.BackgroundColor3 = Color3.fromRGB(40, 168, 96)
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.Text = "DANG BAT"
    btn.Parent = frame

    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(0, 8)
    bc.Parent = btn

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, -20, 0, 24)
    sub.Position = UDim2.new(0, 10, 0, 66)
    sub.BackgroundTransparency = 1
    sub.Text = "x" .. CFG.Multiplier .. " · cho danh"
    sub.TextColor3 = Color3.fromRGB(160, 160, 170)
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 11
    sub.Parent = frame

    local function refresh()
        btn.Text = CFG.Enabled and "DANG BAT" or "DANG TAT"
        btn.BackgroundColor3 = CFG.Enabled
            and Color3.fromRGB(40, 168, 96)
            or Color3.fromRGB(130, 46, 46)
    end

    btn.MouseButton1Click:Connect(function()
        CFG.Enabled = not CFG.Enabled
        refresh()
        if CFG.Enabled then autoLoop() end
    end)

    local n = 0
    for name in pairs(learned) do n = n + 1 end
    sub.Text = "x" .. CFG.Multiplier .. " · " .. n .. " remote"

    return refresh
end

--============================  KHOI DONG  =================================
local hasHook = tryHookNamecall()
tryHookIndex()

if not hasHook then
    notify("Executor thieu hookmetamethod")
    print("[ONEHIT] Thieu hookmetamethod -> khong ban duoc vao remote.")
end

RunService.RenderStepped:Connect(function()
    if aimPos then
        pcall(function()
            mouseOrigin = oldIndex(mouse, "Origin")
        end)
    end
end)

-- bam tool = danh dau cua so danh (de tu hoc remote)
task.spawn(function()
    while true do
        task.wait(0.1)
        local char = LP.Character
        local tool = char and char:FindFirstChildOfClass("Tool")
        if tool and not tool:FindFirstChild("__onehit_bound") then
            local tag = Instance.new("BoolValue")
            tag.Name = "__onehit_bound"
            tag.Parent = tool
            pcall(function()
                tool.Activated:Connect(markAttack)
            end)
            log("gan cue danh cho tool:", tool.Name)
        end
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and not hum:FindFirstChild("__onehit_hb") then
                local tag = Instance.new("BoolValue")
                tag.Name = "__onehit_hb"
                tag.Parent = hum
                pcall(function()
                    hum.HealthChanged:Connect(function(h)
                        if h > 1 then markAttack() end
                    end)
                end)
            end
        end
    end
end)

if CFG.ToggleKey then
    pcall(function()
        game:GetService("UserInputService").InputBegan:Connect(function(input, gp)
            if gp then return end
            if input.KeyCode == CFG.ToggleKey then
                CFG.Enabled = not CFG.Enabled
                notify(CFG.Enabled and "BAT" or "TAT")
            end
        end)
    end)
end

if CFG.ShowPanel then
    pcall(buildPanel)
end

-- in bang SPY moi 5 giay (khi Debug bat)
if CFG.Spy then
    task.spawn(function()
        while true do
            task.wait(5)
            if CFG.Debug and #SPY.order > 0 then dumpSpy() end
        end
    end)
end

autoLoop()

print("=================================================")
print(" ONE HIT v2 · hook=" .. tostring(hasHook) .. " · spy=" .. tostring(CFG.Spy))
print(" Vao game danh vai cai, roi doc bang SPY trong console.")
print(" Remote nao hien 'DANH DAU: remote danh' la da hoc duoc.")
print("=================================================")

--==============================  GHI CHU  =================================
--[[
Vi sao ban cu khong one hit:
  - Blox Fruits khong gui "damage" trong remote danh. No gui check id / huong.
    Damage la server tu tinh tu weapon stats + player stats.
  - Hook chi sua duoc cai client gui di. Khong co so damage de nhan = khong one hit.
  - Blox Fruits la server-authoritative: Humanoid.Health o phia server.

Ban nay lam duoc gi:
  - Liet ke chinh xac remote that (bang SPY)
  - Nhan moi tham so so trong remote da hoc (neu co)
  - AOE: mot cu bam danh toi 6 muc tieu gan nhat
  - Local mob kill cho mob server khong sync

Chinh trong CFG:
  Multiplier  999     -> server kick thi ha 50 / 200
  AttackWindow 0.45   -> hoc nham remote thi giam 0.2
  AOE          true   -> 1 danh nhieu
  AutoDelay    0.10   -> 0.05 cho nhanh (de bi flag)
]]
