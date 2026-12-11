--[[
==============================================================
  BF MOBILE AIMBOT BUDDY  v2.1   (Blox Fruits)
  Dành cho executor MOBILE: Delta / Fluxus / Zaka / ArceusX /
  Hydrogen / Solara / Cryptic...
--------------------------------------------------------------
  Cách dùng:
    1. Copy toàn bộ file này
    2. Dán vào executor -> Execute (không cần chạy loader khác)
    3. Panel hiện ra, kéo bằng ngón tay
    4. Phím Z = bật/tắt aim (nếu executor có bàn phím ảo)

  Cơ chế (khác bản PC):
    - KHÔNG dùng chuột, KHÔNG mouse1click (mobile không có)
    - Khóa camera vào mục tiêu -> nhân vật xoay theo -> đánh là trúng
    - Auto hit bằng Tool:Activate() (chuẩn mobile)
    - Chỉ đánh khi CÓ mục tiêu trong FOV + trong khoảng cách
      => không còn "tự bấm tùm lum"
    - Silent aim (hook Mouse.Hit / UnitRay) bật được thì bật,
      executor không cho hook thì tự tắt, không lỗi

  Không đụng .ROBLOSECURITY, không gửi dữ liệu ra ngoài.
==============================================================
]]

------------------------------------------------------------
-- CONFIG  (sửa ở đây)
------------------------------------------------------------
local CFG = {
    Enabled     = true,    -- aim bật sẵn khi load
    AutoHit     = true,    -- tự đánh
    SilentAim   = true,    -- hook chuột (ai hỗ trợ hook thì tốt hơn)
    AutoEquip   = true,    -- tự rút vũ khí nếu đang cầm tay không

    FOV         = 280,     -- bán kính vòng tròn (pixel màn hình) - mobile để to
    MaxHitDist  = 34,      -- xa hơn số này thì CHỈ khóa, KHÔNG đánh
    Predict     = 0.12,    -- đoán trước di chuyển (mob chạy nhanh +0.05)
    HitCD       = 0.15,    -- nghỉ giữa 2 lần đánh (giây)
    Smooth      = 0.45,    -- 0.05 = xoay rất chậm ... 1 = khóa tức thì

    HitPart     = "Head",  -- "Head" hoặc "Root"
    TargetMob   = true,    -- đánh quái (Workspace.Enemies)
    TargetPlayer= true,    -- đánh người chơi khác
    TeamCheck   = true,    -- bỏ qua người cùng team
    WallCheck   = false,   -- true = không khóa mục tiêu sau tường
}

------------------------------------------------------------
-- SERVICE
------------------------------------------------------------
local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")
local UIS         = game:GetService("UserInputService")
local Workspace   = game:GetService("Workspace")
local VirtualUser = game:GetService("VirtualUser")
local LP          = Players.LocalPlayer

if getgenv then getgenv().BFAimMobile = getgenv().BFAimMobile or {} end
local ENV = getgenv and getgenv().BFAimMobile or {}

-- tránh load 2 lần
if ENV.loaded then
    pcall(function() ENV.ui:Destroy() end)
    pcall(function() ENV.circle:Remove() end)
    pcall(function() RunService:UnbindFromRenderStep("BFAimMobile") end)
end
ENV.loaded = true

local Target = nil          -- {part=BasePart, model=Model, pos=Vector3, dist=number}
local lastHit = 0
local cam = Workspace.CurrentCamera

------------------------------------------------------------
-- TIỆN ÍCH
------------------------------------------------------------
local function alive(model)
    if not model or not model.Parent then return false end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    return hum.Health > 0
end

local function rootOf(model)
    return model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChild("UpperTorso")
        or model:FindFirstChild("Torso")
end

local function aimPart(model)
    if CFG.HitPart == "Head" then
        local h = model:FindFirstChild("Head")
        if h then return h end
    end
    return rootOf(model)
end

------------------------------------------------------------
-- CHỌN MỤC TIÊU
------------------------------------------------------------
local function collectTargets()
    local list = {}
    local myChar = LP.Character

    if CFG.TargetMob then
        local enemies = Workspace:FindFirstChild("Enemies")
        if enemies then
            for _, m in ipairs(enemies:GetChildren()) do
                if alive(m) then
                    local p = aimPart(m)
                    if p then
                        table.insert(list, {model = m, part = p})
                    end
                end
            end
        end
    end

    if CFG.TargetPlayer then
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LP and pl.Character and alive(pl.Character) then
                local skip = false
                if CFG.TeamCheck and pl.Team and LP.Team and pl.Team == LP.Team then
                    skip = true
                end
                if not skip then
                    local p = aimPart(pl.Character)
                    if p then
                        table.insert(list, {model = pl.Character, part = p, player = pl})
                    end
                end
            end
        end
    end
    return list
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function visible(fromPos, toPos, ignoreList)
    if not CFG.WallCheck then return true end
    rayParams.FilterDescendantsInstances = ignoreList
    local hit = Workspace:Raycast(fromPos, toPos - fromPos, rayParams)
    if not hit then return true end
    return false
end

local function pickTarget()
    cam = Workspace.CurrentCamera
    if not cam then return nil end

    local camPos  = cam.CFrame.Position
    local vp      = cam.ViewportSize
    local center  = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    local ignore  = {LP.Character, cam}
    if LP.Character then
        for _, d in ipairs(LP.Character:GetDescendants()) do
            if d:IsA("BasePart") then table.insert(ignore, d) end
        end
    end

    local best, bestScore = nil, math.huge

    for _, c in ipairs(collectTargets()) do
        local ok, sp, onScreen = pcall(function()
            return cam:WorldToViewportPoint(c.part.Position)
        end)
        if not ok then sp, onScreen = nil, false end

        if sp then
            local sd = (Vector2.new(sp.X, sp.Y) - center).Magnitude
            local dist = (c.part.Position - camPos).Magnitude
            local behind = sp.Z <= 0

            if sd <= CFG.FOV and dist <= 500 and not behind then
                if visible(camPos, c.part.Position, ignore) then
                    -- ưu tiên: gần tâm màn hình trước, sau đó tới khoảng cách
                    local score = sd + dist * 0.35
                    if score < bestScore then
                        bestScore = score
                        best = {
                            model = c.model,
                            part  = c.part,
                            dist  = dist,
                        }
                    end
                end
            end
        end
    end

    if best then
        -- dự đoán vị trí theo vận tốc
        local vel = Vector3.new(0, 0, 0)
        pcall(function() vel = best.part.AssemblyLinearVelocity end)
        best.pos = best.part.Position + vel * CFG.Predict
    end
    return best
end

------------------------------------------------------------
-- VŨ KHÍ
------------------------------------------------------------
local weaponCache, weaponTime = nil, 0

local function getWeapon()
    local ch = LP.Character
    if not ch then return nil end
    local hum = ch:FindFirstChildOfClass("Humanoid")

    local equipped = ch:FindFirstChildOfClass("Tool")
    if equipped then return equipped end

    if CFG.AutoEquip and hum and os.clock() - weaponTime > 0.6 then
        weaponTime = os.clock()
        local bp = LP:FindFirstChild("Backpack")
        if bp then
            -- ưu tiên kiếm -> súng -> còn gì lấy đó
            local pick
            for _, t in ipairs(bp:GetChildren()) do
                if t:IsA("Tool") then
                    local n = t.Name:lower()
                    if n:find("sword") or n:find("katana") or n:find("cutlass")
                       or n:find("blade") or n:find("saber") or n:find("trident") then
                        pick = t; break
                    end
                    if not pick then pick = t end
                end
            end
            if pick then
                pcall(function() hum:EquipTool(pick) end)
                return pick
            end
        end
    end
    return nil
end

------------------------------------------------------------
-- ĐÁNH
------------------------------------------------------------
local function doHit()
    local tool = getWeapon()

    if tool then
        pcall(function() tool:Activate() end)
        return
    end

    -- không có tool: chạm giữa màn hình (một số executor mobile ăn cái này)
    pcall(function()
        local vp = cam.ViewportSize
        VirtualUser:ClickButton1(Vector2.new(vp.X * 0.5, vp.Y * 0.5))
    end)
end

------------------------------------------------------------
-- SILENT AIM (hook Mouse.Hit / UnitRay) - có thì tốt, không có bỏ
------------------------------------------------------------
local function hookSilent()
    if not CFG.SilentAim then return end
    local ok = pcall(function()
        local mouse = LP:GetMouse()
        local mt = getrawmetatable(game)
        if not mt then error("no mt") end
        local oldIndex = mt.__index
        setreadonly(mt, false)
        mt.__index = newcclosure(function(t, k)
            if t == mouse and Target and Target.pos then
                if k == "Hit" then
                    return CFrame.new(Target.pos)
                elseif k == "Target" then
                    return Target.pos
                elseif k == "UnitRay" then
                    local origin = cam.CFrame.Position
                    return Ray.new(origin, (Target.pos - origin).Unit)
                end
            end
            return oldIndex(t, k)
        end)
        setreadonly(mt, true)
    end)
    ENV.silentOK = ok
end

pcall(hookSilent)

------------------------------------------------------------
-- VÒNG LẶP CHÍNH
------------------------------------------------------------
pcall(function() RunService:UnbindFromRenderStep("BFAimMobile") end)

RunService:BindToRenderStep("BFAimMobile", Enum.RenderPriority.Camera.Value + 10, function(dt)
    cam = Workspace.CurrentCamera
    if not cam then return end

    if not CFG.Enabled then
        Target = nil
        return
    end

    Target = pickTarget()

    if Target and Target.pos then
        -- khóa camera (xoay theo mục tiêu, không cần chuột)
        local look = CFrame.lookAt(cam.CFrame.Position, Target.pos)
        local s = math.clamp(CFG.Smooth, 0.05, 1)
        if s >= 0.999 then
            cam.CFrame = look
        else
            cam.CFrame = cam.CFrame:Lerp(look, s)
        end

        -- auto hit: chỉ khi trong tầm đánh
        if CFG.AutoHit and Target.dist <= CFG.MaxHitDist then
            if os.clock() - lastHit >= CFG.HitCD then
                lastHit = os.clock()
                doHit()
            end
        end
    end
end)

------------------------------------------------------------
-- UI MOBILE
------------------------------------------------------------
local sg = Instance.new("ScreenGui")
sg.Name = "BFAimMobile"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local placed = pcall(function() sg.Parent = game:GetService("CoreGui") end)
if not placed or not sg.Parent then
    sg.Parent = LP:WaitForChild("PlayerGui")
end
ENV.ui = sg

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 178, 0, 0)
main.AutomaticSize = Enum.AutomaticSize.Y
main.Position = UDim2.new(0, 14, 0, 90)
main.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
main.BackgroundTransparency = 0.08
main.BorderSizePixel = 0
main.Active = true
main.Parent = sg

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = main

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(0, 220, 130)
stroke.Thickness = 1
stroke.Transparency = 0.45
stroke.Parent = main

local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 8)
pad.PaddingBottom = UDim.new(0, 8)
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 10)
pad.Parent = main

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 6)
layout.Parent = main

local title = Instance.new("TextLabel")
title.LayoutOrder = 1
title.Size = UDim2.new(1, 0, 0, 18)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextColor3 = Color3.fromRGB(0, 240, 150)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "BF AIM • MOBILE"
title.Parent = main

local status = Instance.new("TextLabel")
status.LayoutOrder = 2
status.Size = UDim2.new(1, 0, 0, 30)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Code
status.TextSize = 11
status.TextColor3 = Color3.fromRGB(190, 195, 205)
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextYAlignment = Enum.TextYAlignment.Top
status.TextWrapped = true
status.Text = "Đang chờ..."
status.Parent = main

local function makeBtn(text, order, color)
    local b = Instance.new("TextButton")
    b.LayoutOrder = order
    b.Size = UDim2.new(1, 0, 0, 30)
    b.BackgroundColor3 = color or Color3.fromRGB(32, 36, 46)
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 12
    b.TextColor3 = Color3.fromRGB(235, 238, 245)
    b.Text = text
    b.AutoButtonColor = true
    b.Parent = main
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 8)
    c.Parent = b
    return b
end

local GREEN = Color3.fromRGB(0, 170, 110)
local DARK  = Color3.fromRGB(32, 36, 46)

local btnAim  = makeBtn("AIM: ON",  3, GREEN)
local btnHit  = makeBtn("AUTO HIT: ON", 4, GREEN)
local btnFov  = makeBtn("FOV: " .. CFG.FOV, 5, DARK)
local btnClose= makeBtn("ẨN PANEL", 6, DARK)

local function refresh()
    btnAim.Text = "AIM: " .. (CFG.Enabled and "ON" or "OFF")
    btnAim.BackgroundColor3 = CFG.Enabled and GREEN or DARK
    btnHit.Text = "AUTO HIT: " .. (CFG.AutoHit and "ON" or "OFF")
    btnHit.BackgroundColor3 = CFG.AutoHit and GREEN or DARK
    btnFov.Text = "FOV: " .. CFG.FOV
end

btnAim.MouseButton1Click:Connect(function()
    CFG.Enabled = not CFG.Enabled
    if not CFG.Enabled then Target = nil end
    refresh()
end)

btnHit.MouseButton1Click:Connect(function()
    CFG.AutoHit = not CFG.AutoHit
    refresh()
end)

btnFov.MouseButton1Click:Connect(function()
    local steps = {180, 240, 280, 340, 420, 520}
    local idx = 1
    for i, v in ipairs(steps) do
        if v == CFG.FOV then idx = i break end
    end
    CFG.FOV = steps[(idx % #steps) + 1]
    if ENV.circle then ENV.circle.Radius = CFG.FOV end
    refresh()
end)

btnClose.MouseButton1Click:Connect(function()
    main.Visible = false
    local reopen = Instance.new("TextButton")
    reopen.Size = UDim2.new(0, 46, 0, 46)
    reopen.Position = UDim2.new(0, 14, 0, 90)
    reopen.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
    reopen.TextColor3 = Color3.fromRGB(0, 230, 140)
    reopen.Font = Enum.Font.GothamBold
    reopen.TextSize = 16
    reopen.Text = "BF"
    reopen.BorderSizePixel = 0
    reopen.Parent = sg
    local c2 = Instance.new("UICorner")
    c2.CornerRadius = UDim.new(1, 0)
    c2.Parent = reopen
    reopen.MouseButton1Click:Connect(function()
        reopen:Destroy()
        main.Visible = true
    end)
end)

-- kéo panel bằng ngón tay
do
    local dragging, startPos, startInput = false, nil, nil
    main.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            startPos = input.Position
            startInput = main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = input.Position - startPos
            main.Position = UDim2.new(
                startInput.X.Scale, startInput.X.Offset + d.X,
                startInput.Y.Scale, startInput.Y.Offset + d.Y)
        end
    end)
end

-- phím Z (nếu máy có bàn phím / executor hỗ trợ)
UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.Z then
        CFG.Enabled = not CFG.Enabled
        if not CFG.Enabled then Target = nil end
        refresh()
    end
end)

refresh()

------------------------------------------------------------
-- VÒNG FOV
------------------------------------------------------------
pcall(function()
    if Drawing and Drawing.new then
        local c = Drawing.new("Circle")
        c.Thickness  = 1.5
        c.Color      = Color3.fromRGB(0, 255, 140)
        c.Transparency = 0.55
        c.Radius     = CFG.FOV
        c.Filled     = false
        c.NumSides   = 72
        c.Visible    = true
        ENV.circle   = c
    end
end)

------------------------------------------------------------
-- CẬP NHẬT CHỮ + VÒNG FOV
------------------------------------------------------------
task.spawn(function()
    while sg.Parent do
        local vp = cam and cam.ViewportSize or Vector2.new(0, 0)
        if ENV.circle then
            ENV.circle.Position = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
            ENV.circle.Radius   = CFG.FOV
            ENV.circle.Visible  = CFG.Enabled
        end

        if Target then
            status.Text = string.format("🎯 %s\ndist %.0f  |  sil %s",
                Target.model.Name, Target.dist, ENV.silentOK and "OK" or "off")
            status.TextColor3 = Color3.fromRGB(0, 235, 140)
        else
            status.Text = "Không có mục tiêu\n(sil " .. (ENV.silentOK and "OK" or "off") .. ")"
            status.TextColor3 = Color3.fromRGB(150, 155, 165)
        end
        task.wait(0.15)
    end
end)

print("[BF Mobile Aimbot] loaded. Silent aim:", ENV.silentOK and "ON" or "OFF (executor không hỗ trợ hook)")
