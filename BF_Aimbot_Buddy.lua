--[[
	██████  BLOX FRUITS | AIMBOT + AUTO HIT (BUDDY)  ██████
	Made by Zaka

	- Silent aim  : bẻ WorldToScreenPoint/WorldToViewportPoint -> đòn đánh luôn tính là trúng
	- Camera lock : khóa camera vào mục tiêu
	- Auto hit    : tự click chuột khi có mục tiêu trong FOV
	- FOV circle  : vòng tròn quanh chuột
	Phím tắt     : Z  (bật/tắt toàn bộ)
	Kéo thanh tiêu đề để di chuyển bảng.

	Executor: Delta / Fluxus / Codex / Solara / Synapse X / Wave...
	Nên test trên acc phụ.
]]

------------------------------------------------------------------------
-- 1. KHỞI TẠO + DỌN BẢN CŨ
------------------------------------------------------------------------
if getgenv().BF_Aimbot_Unload then pcall(getgenv().BF_Aimbot_Unload) end

local Players = game:GetService("Players")
local RS      = game:GetService("RunService")
local UIS     = game:GetService("UserInputService")
local VIM     = game:GetService("VirtualInputManager")
local WS      = game:GetService("Workspace")

local LP     = Players.LocalPlayer
local Camera = WS.CurrentCamera

------------------------------------------------------------------------
-- 2. CẤU HÌNH (sửa trực tiếp ở đây nếu muốn)
------------------------------------------------------------------------
local S = {
	On        = false,            -- trạng thái aimbot
	Silent    = true,             -- silent aim (bẻ screen point)
	AimLock   = false,            -- khóa camera vào mục tiêu
	AutoHit   = true,             -- tự click chuột
	HitCD     = 0.12,             -- nghỉ giữa 2 lần click (giây)
	FOV       = 250,              -- bán kính FOV (pixel)
	Predict   = 0.12,             -- dự đoán di chuyển (giây) - tăng nếu target chạy nhanh
	TeamCheck = true,             -- bỏ qua người cùng team
	WallCheck = true,             -- chỉ aim khi nhìn thấy (không xuyên tường)
	Part      = "Head",           -- "Head" hoặc "Root"
	Hotkey    = Enum.KeyCode.Z,   -- phím bật/tắt
	ShowFOV   = true,             -- hiện vòng tròn FOV
}

local target, targetPart = nil, nil

------------------------------------------------------------------------
-- 3. HÀM PHỤ
------------------------------------------------------------------------
local function aimPos(part)
	local v = part.AssemblyLinearVelocity or part.Velocity or Vector3.zero
	return part.Position + v * S.Predict
end

local rayParam = RaycastParams.new()
do
	local ok, ft = pcall(function() return Enum.RaycastFilterType.Exclude end)
	rayParam.FilterType = ft or Enum.RaycastFilterType.Blacklist
end

local function visible(part)
	rayParam.FilterDescendantsInstances = { LP.Character, WS.CurrentCamera }
	local origin = WS.CurrentCamera.CFrame.Position
	local hit = WS:Raycast(origin, part.Position - origin, rayParam)
	return hit == nil or (hit.Instance and hit.Instance:IsDescendantOf(part.Parent))
end

-- gom mục tiêu: mob trong Workspace.Enemies + người chơi khác
local function collectTargets()
	local list = {}
	local enemies = WS:FindFirstChild("Enemies")
	if enemies then
		for _, m in ipairs(enemies:GetChildren()) do
			if m:IsA("Model") then list[#list + 1] = m end
		end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP and plr.Character then
			local skipTeam = S.TeamCheck and LP.Team ~= nil and plr.Team == LP.Team
			if not skipTeam then list[#list + 1] = plr.Character end
		end
	end
	return list
end

local function pickTarget()
	if not S.On then return nil, nil end
	Camera = WS.CurrentCamera
	if not Camera then return nil, nil end

	local mp = UIS:GetMouseLocation()
	local best, bestPart, bestScore = nil, nil, math.huge

	for _, model in ipairs(collectTargets()) do
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			local head = model:FindFirstChild("Head")
			local part = (S.Part == "Head" and head) or hum.RootPart or model.PrimaryPart or head
			if part then
				local sp, onScreen = Camera:WorldToViewportPoint(aimPos(part))
				if onScreen or sp.Z > 0 then
					local d = (Vector2.new(sp.X, sp.Y) - mp).Magnitude
					if d <= S.FOV and d < bestScore then
						if (not S.WallCheck) or visible(part) then
							best, bestPart, bestScore = model, part, d
						end
					end
				end
			end
		end
	end
	return best, bestPart
end

------------------------------------------------------------------------
-- 4. SILENT AIM (hook __namecall)
------------------------------------------------------------------------
local hooked = false
if hookmetamethod and getnamecallmethod and checkcaller then
	local ok = pcall(function()
		local oldNamecall
		oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
			local method = getnamecallmethod()
			if not checkcaller() and S.On and S.Silent and targetPart then
				if (method == "WorldToScreenPoint" or method == "WorldToViewportPoint") and self == WS.CurrentCamera then
					local mp = UIS:GetMouseLocation()
					return Vector3.new(mp.X, mp.Y, 0), true
				end
			end
			return oldNamecall(self, ...)
		end)
	end)
	hooked = ok
end
if not hooked then S.Silent = false end

------------------------------------------------------------------------
-- 5. VÒNG TRÒN FOV (Drawing API)
------------------------------------------------------------------------
local circle
pcall(function()
	circle = Drawing.new("Circle")
	circle.Thickness   = 1.6
	circle.NumSides    = 80
	circle.Radius      = S.FOV
	circle.Filled      = false
	circle.Transparency = 1
	circle.Color       = Color3.fromRGB(60, 255, 160)
	circle.Visible     = false
end)

------------------------------------------------------------------------
-- 6. AUTO HIT
------------------------------------------------------------------------
local function clickOnce()
	local mp = UIS:GetMouseLocation()
	local ok = pcall(function()
		VIM:SendMouseButtonEvent(mp.X, mp.Y, 0, true, game, 1)
		task.wait(0.03)
		VIM:SendMouseButtonEvent(mp.X, mp.Y, 0, false, game, 1)
	end)
	if not ok and mouse1click then
		pcall(mouse1click)
	end
end

local function autoHitLoop()
	while true do
		task.wait(S.HitCD)
		if S.On and S.AutoHit and targetPart then
			local char = LP.Character
			local hum  = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				clickOnce()
			end
		end
	end
end
task.spawn(autoHitLoop)

------------------------------------------------------------------------
-- 7. VÒNG LẶP CHÍNH
------------------------------------------------------------------------
RS.RenderStepped:Connect(function(dt)
	Camera = WS.CurrentCamera or Camera
	target, targetPart = pickTarget()

	-- camera lock
	if S.On and S.AimLock and targetPart and Camera then
		pcall(function()
			local p = aimPos(targetPart)
			Camera.CFrame = Camera.CFrame:Lerp(
				CFrame.lookAt(Camera.CFrame.Position, p),
				math.clamp(dt * 18, 0, 1)
			)
		end)
	end

	-- FOV circle
	if circle then
		local mp = UIS:GetMouseLocation()
		circle.Position = Vector2.new(mp.X, mp.Y + 36)
		circle.Radius   = S.FOV
		circle.Visible  = S.ShowFOV and S.On
	end
end)

------------------------------------------------------------------------
-- 8. GUI
------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "BF_AimBuddy"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function()
	gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(232, 330)
main.Position = UDim2.new(0, 24, 0.5, -165)
main.BackgroundColor3 = Color3.fromRGB(17, 17, 21)
main.BorderSizePixel = 0
main.Active = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(60, 255, 160)
stroke.Transparency = 0.55

-- kéo bảng
do
	local dragging, dragStart, startPos
	main.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, i.Position, main.Position
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 34)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextColor3 = Color3.fromRGB(60, 255, 160)
title.Text = "BF AIMBOT  •  Z"
title.Parent = main

local list = Instance.new("Frame")
list.Size = UDim2.new(1, -16, 1, -44)
list.Position = UDim2.new(0, 8, 0, 38)
list.BackgroundTransparency = 1
list.Parent = main
local lay = Instance.new("UIListLayout", list)
lay.Padding = UDim.new(0, 5)
lay.SortOrder = Enum.SortOrder.LayoutOrder

local function mkButton(text, order, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 30)
	b.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamSemibold
	b.TextSize = 12
	b.TextColor3 = Color3.fromRGB(230, 230, 235)
	b.Text = text
	b.LayoutOrder = order
	b.AutoButtonColor = true
	b.Parent = list
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	b.MouseButton1Click:Connect(onClick)
	return b
end

local function mkToggle(label, key, order)
	local b
	b = mkButton(label, order, function()
		S[key] = not S[key]
		b.Text = label .. ":  " .. (S[key] and "ON" or "OFF")
		b.TextColor3 = S[key] and Color3.fromRGB(60, 255, 160) or Color3.fromRGB(200, 90, 90)
		if key == "On" then
			target, targetPart = nil, nil
		end
	end)
	b.Text = label .. ":  " .. (S[key] and "ON" or "OFF")
	b.TextColor3 = S[key] and Color3.fromRGB(60, 255, 160) or Color3.fromRGB(200, 90, 90)
	return b
end

mkToggle("Aimbot",    "On",      1)
mkToggle("Silent aim", "Silent",  2)
mkToggle("Auto hit",  "AutoHit", 3)
mkToggle("Camera lock","AimLock", 4)
mkToggle("Wall check","WallCheck",5)
mkToggle("Team check","TeamCheck",6)
mkToggle("FOV circle","ShowFOV", 7)

-- FOV -/+
local row = Instance.new("Frame")
row.Size = UDim2.new(1, 0, 0, 30)
row.BackgroundTransparency = 1
row.LayoutOrder = 8
row.Parent = list

local minus = Instance.new("TextButton")
minus.Size = UDim2.fromOffset(46, 30)
minus.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
minus.BorderSizePixel = 0
minus.Font = Enum.Font.GothamBold
minus.TextSize = 16
minus.TextColor3 = Color3.fromRGB(230, 230, 235)
minus.Text = "-"
minus.Parent = row
Instance.new("UICorner", minus).CornerRadius = UDim.new(0, 6)

local fovLabel = Instance.new("TextLabel")
fovLabel.Size = UDim2.new(1, -100, 1, 0)
fovLabel.Position = UDim2.fromOffset(50, 0)
fovLabel.BackgroundTransparency = 1
fovLabel.Font = Enum.Font.GothamSemibold
fovLabel.TextSize = 12
fovLabel.TextColor3 = Color3.fromRGB(200, 200, 210)
fovLabel.Text = "FOV: " .. S.FOV
fovLabel.Parent = row

local plus = Instance.new("TextButton")
plus.Size = UDim2.fromOffset(46, 30)
plus.Position = UDim2.new(1, -46, 0, 0)
plus.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
plus.BorderSizePixel = 0
plus.Font = Enum.Font.GothamBold
plus.TextSize = 16
plus.TextColor3 = Color3.fromRGB(230, 230, 235)
plus.Text = "+"
plus.Parent = row
Instance.new("UICorner", plus).CornerRadius = UDim.new(0, 6)

minus.MouseButton1Click:Connect(function()
	S.FOV = math.max(40, S.FOV - 25)
	fovLabel.Text = "FOV: " .. S.FOV
end)
plus.MouseButton1Click:Connect(function()
	S.FOV = math.min(800, S.FOV + 25)
	fovLabel.Text = "FOV: " .. S.FOV
end)

-- hướng dẫn nhỏ
local note = Instance.new("TextLabel")
note.Size = UDim2.new(1, 0, 0, 0)
note.Size = UDim2.new(1, 0, 0, 34)
note.BackgroundTransparency = 1
note.Font = Enum.Font.Gotham
note.TextSize = 10
note.TextWrapped = true
note.TextColor3 = Color3.fromRGB(140, 140, 150)
note.Text = hooked and "Silent aim: HOOK OK. Cầm tool (kiếm/súng/fruit) rồi đánh."
	or "Executor không hỗ trợ hook -> silent aim tạm tắt, dùng camera lock."
note.LayoutOrder = 9
note.Parent = list

------------------------------------------------------------------------
-- 9. PHÍM TẮT + UNLOAD
------------------------------------------------------------------------
local conn = UIS.InputBegan:Connect(function(i, gp)
	if gp then return end
	if i.KeyCode == S.Hotkey then
		S.On = not S.On
		if not S.On then target, targetPart = nil, nil end
		for _, b in ipairs(list:GetChildren()) do
			if b:IsA("TextButton") and b.Text:find("^Aimbot") then
				b.Text = "Aimbot:  " .. (S.On and "ON" or "OFF")
				b.TextColor3 = S.On and Color3.fromRGB(60, 255, 160) or Color3.fromRGB(200, 90, 90)
			end
		end
	end
end)

getgenv().BF_Aimbot_Unload = function()
	conn:Disconnect()
	pcall(function() if circle then circle:Remove() end end)
	pcall(function() gui:Destroy() end)
	getgenv().BF_Aimbot_Unload = nil
end

pcall(function()
	local hint = Instance.new("TextLabel")
	hint.Parent = gui
	hint.Size = UDim2.new(0, 200, 0, 18)
	hint.Position = UDim2.new(0, 24, 0.5, 172)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.Gotham
	hint.TextSize = 10
	hint.TextColor3 = Color3.fromRGB(120, 120, 130)
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Text = "Z = bật/tắt   •   Zaka"
end)

print("[BF Aimbot] loaded - nhan Z de bat/tat")
