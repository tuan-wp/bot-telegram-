--[[
    BLOX FRUITS — MACRO PvP TỰ CHỈNH COMBO
    ───────────────────────────────────────────────────────────────
    • Combo tự chỉnh: thêm / xoá / đổi thứ tự / chỉnh delay từng bước
    • Combo mẫu: trái (Dough/Dragon/Leopard/Kitsune/Portal), kiếm (Sword/Sword2), súng (Gun/Gun2), melee (Melee/Melee2)
    • Chạy combo: bấm hotkey (mặc định Q) hoặc bật LOOP tự lặp khi có địch
    • Silent aim: mỗi chiêu bắn đúng mục tiêu, camera không xoay
    • Tự chọn địch gần nhất trong tầm, bỏ qua đồng đội
    RightShift bật/tắt toàn bộ. getgenv().BFMacro để chỉnh realtime.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local lp = Players.LocalPlayer
local mouse = (function()
	local ok, m = pcall(function() return lp:GetMouse() end)
	if ok and m then return m end
	return {}
end)()

local CFG = {
	Enabled = true,
	Loop = false,
	Aim = true,
	Range = 60,
	BetweenCombos = 0.35,
	TargetPlayers = true,
	TargetMobs = true,
	Hotkey = Enum.KeyCode.Q,
	ListTop = 100,
}

-- thứ tự bước: { key = "Z"|"X"|"C"|"V"|"M1", delay = số giây }
local combo = {
	{ key = "Z", delay = 0.18 },
	{ key = "X", delay = 0.18 },
	{ key = "C", delay = 0.18 },
	{ key = "M1", delay = 0.12 },
	{ key = "V", delay = 0.20 },
}

local PRESETS = {
	["Dough"]   = { {key="Z",delay=0.15},{key="X",delay=0.16},{key="C",delay=0.18},{key="M1",delay=0.10},{key="V",delay=0.22},{key="M1",delay=0.10} },
	["Dragon"]  = { {key="Z",delay=0.16},{key="X",delay=0.18},{key="C",delay=0.20},{key="M1",delay=0.12},{key="V",delay=0.25} },
	["Leopard"] = { {key="Z",delay=0.14},{key="X",delay=0.15},{key="C",delay=0.16},{key="V",delay=0.20},{key="M1",delay=0.10} },
	["Kitsune"] = { {key="Z",delay=0.16},{key="X",delay=0.16},{key="C",delay=0.18},{key="V",delay=0.22} },
	-- KIẾM: 3 chém lấy đà -> Z (skill 1) -> 2 chém -> X (skill 2)
	["Sword"]   = { {key="M1",delay=0.10},{key="M1",delay=0.10},{key="M1",delay=0.10},{key="Z",delay=0.20},{key="X",delay=0.20} },
	-- KIẾM burst: Z trước cho dính cứng -> chém -> X -> chém
	["Sword2"]  = { {key="Z",delay=0.16},{key="M1",delay=0.10},{key="X",delay=0.18},{key="M1",delay=0.10},{key="M1",delay=0.10} },
	-- SÚNG: bắn thường -> Z (skill 1) -> bắn -> X (skill 2)
	["Gun"]     = { {key="M1",delay=0.12},{key="Z",delay=0.18},{key="M1",delay=0.12},{key="X",delay=0.20} },
	-- SÚNG skill-first: Z -> bắn -> X -> bắn -> bắn
	["Gun2"]    = { {key="Z",delay=0.16},{key="M1",delay=0.11},{key="X",delay=0.18},{key="M1",delay=0.11},{key="M1",delay=0.11} },
	-- MELEE (Godhuman / Superhuman / Dragon Talon...): Z -> X -> C -> đấm -> đấm
	["Melee"]   = { {key="Z",delay=0.15},{key="X",delay=0.16},{key="C",delay=0.18},{key="M1",delay=0.09},{key="M1",delay=0.09} },
	-- MELEE áp sát: đấm mở -> Z -> đấm -> X -> C -> đấm
	["Melee2"]  = { {key="M1",delay=0.09},{key="Z",delay=0.15},{key="M1",delay=0.09},{key="X",delay=0.16},{key="C",delay=0.18},{key="M1",delay=0.09} },
	-- PORTAL: Z đặt cổng ngay dưới địch (silent aim lo phần ngắm) -> X chui qua cổng
	-- áp sát -> M1 -> C hút giữ -> V burst
	["Portal"]  = { {key="Z",delay=0.14},{key="X",delay=0.16},{key="M1",delay=0.10},{key="C",delay=0.16},{key="M1",delay=0.10},{key="V",delay=0.20} },
	-- PORTAL CATCH: C hút trước cho địch khỏi chạy -> Z -> X áp sát -> M1 -> V
	["Portal2"] = { {key="C",delay=0.18},{key="Z",delay=0.14},{key="X",delay=0.16},{key="M1",delay=0.10},{key="V",delay=0.22} },
}

local API = {
	cfg = CFG, combo = combo, presets = PRESETS,
	running = false, enabled = true, target = nil,
	stepsDone = 0, combosDone = 0, lastKey = "-",
}
if getgenv then getgenv().BFMacro = API end

-- ================= tiện ích =================

local function getChar(plr)
	local c = plr.Character
	if not c or not c.Parent then return nil end
	local hum = c:FindFirstChildOfClass("Humanoid")
	local hrp = c:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp) or hum.Health <= 0 then return nil end
	return c, hum, hrp
end

local function isTeammate(plr)
	local t1 = lp.Team and lp.Team.Name or nil
	local t2 = plr.Team and plr.Team.Name or nil
	if t1 and t2 and t1 == t2 then return true end
	local ok, ally = pcall(function()
		return lp:HasTag("Ally" .. plr.Name) and plr:HasTag("Ally" .. lp.Name)
	end)
	return ok and ally
end

local function pickTarget()
	local myChar, _, myRoot = getChar(lp)
	if not myRoot then return nil end
	local best, bestD = nil, math.huge

	if CFG.TargetPlayers then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= lp and not isTeammate(plr) then
				local c, hum, hrp = getChar(plr)
				if hrp then
					local d = (hrp.Position - myRoot.Position).Magnitude
					if d <= CFG.Range and d < bestD then bestD = d; best = hrp end
				end
			end
		end
	end

	if CFG.TargetMobs then
		for _, name in ipairs({ "Enemies", "Bosses" }) do
			local f = Workspace:FindFirstChild(name)
			if f then
				for _, m in ipairs(f:GetChildren()) do
					if m:IsA("Model") then
						local hum = m:FindFirstChildOfClass("Humanoid")
						local hrp = m:FindFirstChild("HumanoidRootPart")
						if hum and hrp and hum.Health > 0 then
							local d = (hrp.Position - myRoot.Position).Magnitude
							if d <= CFG.Range and d < bestD then bestD = d; best = hrp end
						end
					end
				end
			end
		end
	end

	return best, bestD
end

local function pressKey(k)
	API.lastKey = k
	if k == "M1" then
		pcall(function() mouse1click() end)
		pcall(function()
			local VIM = game:GetService("VirtualInputManager")
			VIM:SendMouseButtonEvent(0, 0, 0, true, game, 0)
			task.wait(0.02)
			VIM:SendMouseButtonEvent(0, 0, 0, false, game, 0)
		end)
		return
	end
	pcall(function() keypress(k) end)
	pcall(function() keyrelease(k) end)
	pcall(function()
		local VIM = game:GetService("VirtualInputManager")
		VIM:SendKeyEvent(true, k, false, game)
		task.wait(0.02)
		VIM:SendKeyEvent(false, k, false, game)
	end)
end

-- ================= silent aim =================

local inCalc = false
local function installAim()
	if not (hookmetamethod and newcclosure) then return end
	pcall(function()
		local oldIndex
		oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
			local t = API.target
			if CFG.Aim and t and not inCalc then
				if self == mouse then
					if key == "Hit" then
						inCalc = true
						local camCF = oldIndex(Workspace.CurrentCamera, "CFrame")
						inCalc = false
						return CFrame.new(t.Position)
					elseif key == "Target" then
						return t
					elseif key == "UnitRay" then
						inCalc = true
						local camCF = oldIndex(Workspace.CurrentCamera, "CFrame")
						inCalc = false
						return Ray.new(camCF.Position, (t.Position - camCF.Position).Unit)
					end
				end
			end
			return oldIndex(self, key)
		end))
	end)
end

-- ================= chạy combo =================

local function runCombo()
	if API.running or not CFG.Enabled or API.enabled == false then return end
	API.running = true

	local t = pickTarget()
	if not t then
		API.running = false
		return
	end
	API.target = t

	local list = {}
	for i, s in ipairs(API.combo) do list[i] = s end

	for _, step in ipairs(list) do
		if not (CFG.Enabled and API.enabled ~= false) then break end
		local tt = pickTarget()
		if tt then API.target = tt end
		pressKey(step.key)
		API.stepsDone = API.stepsDone + 1
		task.wait(math.max(0.03, step.delay or 0.15))
	end

	API.target = nil
	API.combosDone = API.combosDone + 1
	API.running = false
end
API.run = runCombo

task.spawn(function()
	while task.wait(0.12) do
		if CFG.Enabled and CFG.Loop and API.enabled ~= false and not API.running then
			if pickTarget() then
				runCombo()
				task.wait(CFG.BetweenCombos)
			end
		end
	end
end)

-- ================= UI =================

local parentGui
do
	local ok, h = pcall(function() return gethui and gethui() end)
	parentGui = ok and h or nil
	if not parentGui then
		ok, parentGui = pcall(function() return game:GetService("CoreGui") end)
	end
	if not ok or not parentGui then parentGui = lp:WaitForChild("PlayerGui") end
end

local gui = Instance.new("ScreenGui")
gui.Name = "BFMacroUI"
gui.ResetOnSpawn = false
gui.Parent = parentGui

local f = Instance.new("Frame")
f.Size = UDim2.new(0, 270, 0, 420)
f.Position = UDim2.new(0, 12, 0, CFG.ListTop)
f.BackgroundColor3 = Color3.fromRGB(13, 13, 20)
f.BorderSizePixel = 0
f.Active = true
f.Draggable = true
f.Parent = gui
Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 24)
title.BackgroundColor3 = Color3.fromRGB(28, 28, 42)
title.Text = "  PVP MACRO — COMBO"
title.TextColor3 = Color3.fromRGB(150, 210, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 11
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = f

-- hàng preset
local presetBar = Instance.new("Frame")
presetBar.Size = UDim2.new(1, -12, 0, 72)
presetBar.Position = UDim2.new(0, 6, 0, 28)
presetBar.BackgroundTransparency = 1
presetBar.Parent = f
local presetLayout = Instance.new("UIGridLayout", presetBar)
presetLayout.CellSize = UDim2.fromOffset(46, 20)
presetLayout.CellPadding = UDim2.fromOffset(4, 4)
presetLayout.SortOrder = Enum.SortOrder.LayoutOrder

local stepList = Instance.new("ScrollingFrame")
stepList.Size = UDim2.new(1, -12, 0, 150)
stepList.Position = UDim2.new(0, 6, 0, 104)
stepList.BackgroundColor3 = Color3.fromRGB(18, 18, 26)
stepList.BorderSizePixel = 0
stepList.ScrollBarThickness = 4
stepList.CanvasSize = UDim2.new(0, 0, 0, 0)
stepList.Parent = f
Instance.new("UICorner", stepList).CornerRadius = UDim.new(0, 6)
local stepLayout = Instance.new("UIListLayout", stepList)
stepLayout.Padding = UDim.new(0, 3)

local rows = {}

local function refreshSteps()
	for _, r in ipairs(rows) do r.frame.Visible = false end
	local n = 0
	for i, s in ipairs(API.combo) do
		n = i
		local r = rows[i]
		if not r then
			r = {}
			r.frame = Instance.new("Frame", stepList)
			r.frame.Size = UDim2.new(1, -6, 0, 26)
			r.frame.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
			r.frame.BorderSizePixel = 0
			Instance.new("UICorner", r.frame)

			r.key = Instance.new("TextButton", r.frame)
			r.key.Size = UDim2.new(0, 46, 1, -8)
			r.key.Position = UDim2.new(0, 4, 0, 4)
			r.key.BackgroundColor3 = Color3.fromRGB(60, 50, 110)
			r.key.TextColor3 = Color3.fromRGB(255, 255, 255)
			r.key.Font = Enum.Font.GothamBold
			r.key.TextSize = 11
			Instance.new("UICorner", r.key)

			r.del = Instance.new("TextButton", r.frame)
			r.del.Size = UDim2.new(0, 22, 1, -8)
			r.del.Position = UDim2.new(1, -50, 0, 4)
			r.del.BackgroundColor3 = Color3.fromRGB(120, 50, 50)
			r.del.Text = "x"
			r.del.TextColor3 = Color3.fromRGB(255, 255, 255)
			r.del.Font = Enum.Font.GothamBold
			r.del.TextSize = 11

			r.up = Instance.new("TextButton", r.frame)
			r.up.Size = UDim2.new(0, 20, 1, -8)
			r.up.Position = UDim2.new(1, -76, 0, 4)
			r.up.BackgroundColor3 = Color3.fromRGB(44, 44, 60)
			r.up.Text = "↑"
			r.up.TextColor3 = Color3.fromRGB(230, 230, 240)
			r.up.Font = Enum.Font.GothamBold
			r.up.TextSize = 11

			r.dn = Instance.new("TextButton", r.frame)
			r.dn.Size = UDim2.new(0, 20, 1, -8)
			r.dn.Position = UDim2.new(1, -102, 0, 4)
			r.dn.BackgroundColor3 = Color3.fromRGB(44, 44, 60)
			r.dn.Text = "↓"
			r.dn.TextColor3 = Color3.fromRGB(230, 230, 240)
			r.dn.Font = Enum.Font.GothamBold
			r.dn.TextSize = 11

			r.delay = Instance.new("TextButton", r.frame)
			r.delay.Size = UDim2.new(0, 54, 1, -8)
			r.delay.Position = UDim2.new(0, 56, 0, 4)
			r.delay.BackgroundColor3 = Color3.fromRGB(34, 34, 48)
			r.delay.TextColor3 = Color3.fromRGB(160, 230, 200)
			r.delay.Font = Enum.Font.Code
			r.delay.TextSize = 10

			rows[i] = r
		end
		r.frame.Visible = true
		r.key.Text = s.key
		r.delay.Text = string.format("%.2fs", s.delay or 0.15)
		r.frame.LayoutOrder = i

		local idx = i
		r.del.MouseButton1Click:Connect(function()
			table.remove(API.combo, idx)
			refreshSteps()
		end)
		r.up.MouseButton1Click:Connect(function()
			if idx > 1 then
				API.combo[idx], API.combo[idx - 1] = API.combo[idx - 1], API.combo[idx]
				refreshSteps()
			end
		end)
		r.dn.MouseButton1Click:Connect(function()
			if idx < #API.combo then
				API.combo[idx], API.combo[idx + 1] = API.combo[idx + 1], API.combo[idx]
				refreshSteps()
			end
		end)
		r.delay.MouseButton1Click:Connect(function()
			local s2 = API.combo[idx]
			if not s2 then return end
			s2.delay = math.floor(((s2.delay or 0.15) + 0.05) / 0.05 + 0.5) * 0.05
			if s2.delay > 1.0 then s2.delay = 0.05 end
			refreshSteps()
		end)
	end
	stepList.CanvasSize = UDim2.new(0, 0, 0, n * 29)
end

for pi, pname in ipairs({ "Dough", "Dragon", "Leopard", "Kitsune", "Portal", "Portal2", "Sword", "Sword2", "Gun", "Gun2", "Melee", "Melee2" }) do
	local b = Instance.new("TextButton", presetBar)
	b.LayoutOrder = pi
	b.Size = UDim2.fromOffset(46, 20)
	b.BackgroundColor3 = Color3.fromRGB(40, 40, 58)
	b.Text = pname
	b.TextColor3 = Color3.fromRGB(220, 220, 235)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 9
	Instance.new("UICorner", b)
	b.MouseButton1Click:Connect(function()
		local src = PRESETS[pname]
		if not src then return end
		API.combo = {}
		for i, s in ipairs(src) do API.combo[i] = { key = s.key, delay = s.delay } end
		API.presets = PRESETS
		refreshSteps()
	end)
end

-- nút thêm bước (chờ bấm phím)
local captureMode = false
local btnAdd = Instance.new("TextButton")
btnAdd.Size = UDim2.new(0, 82, 0, 24)
btnAdd.Position = UDim2.new(0, 6, 0, 260)
btnAdd.BackgroundColor3 = Color3.fromRGB(45, 120, 100)
btnAdd.Text = "+ BƯỚC"
btnAdd.TextColor3 = Color3.fromRGB(255, 255, 255)
btnAdd.Font = Enum.Font.GothamBold
btnAdd.TextSize = 10
Instance.new("UICorner", btnAdd)
btnAdd.Parent = f
btnAdd.MouseButton1Click:Connect(function()
	captureMode = true
	btnAdd.Text = "BẤM PHÍM..."
end)

local btnRun = Instance.new("TextButton")
btnRun.Size = UDim2.new(0, 82, 0, 24)
btnRun.Position = UDim2.new(0, 92, 0, 260)
btnRun.BackgroundColor3 = Color3.fromRGB(60, 90, 150)
btnRun.Text = "CHẠY (Q)"
btnRun.TextColor3 = Color3.fromRGB(255, 255, 255)
btnRun.Font = Enum.Font.GothamBold
btnRun.TextSize = 10
Instance.new("UICorner", btnRun)
btnRun.Parent = f
btnRun.MouseButton1Click:Connect(function() runCombo() end)

local btnLoop = Instance.new("TextButton")
btnLoop.Size = UDim2.new(0, 82, 0, 24)
btnLoop.Position = UDim2.new(0, 178, 0, 260)
btnLoop.BackgroundColor3 = Color3.fromRGB(50, 50, 68)
btnLoop.Text = "LOOP: OFF"
btnLoop.TextColor3 = Color3.fromRGB(255, 255, 255)
btnLoop.Font = Enum.Font.GothamBold
btnLoop.TextSize = 10
Instance.new("UICorner", btnLoop)
btnLoop.Parent = f
btnLoop.MouseButton1Click:Connect(function()
	CFG.Loop = not CFG.Loop
	btnLoop.Text = CFG.Loop and "LOOP: ON" or "LOOP: OFF"
	btnLoop.BackgroundColor3 = CFG.Loop and Color3.fromRGB(150, 110, 50) or Color3.fromRGB(50, 50, 68)
end)

local info = Instance.new("TextLabel")
info.Size = UDim2.new(1, -12, 0, 70)
info.Position = UDim2.new(0, 6, 0, 290)
info.BackgroundTransparency = 1
info.Font = Enum.Font.Code
info.TextSize = 10
info.TextColor3 = Color3.fromRGB(170, 220, 190)
info.TextXAlignment = Enum.TextXAlignment.Left
info.TextYAlignment = Enum.TextYAlignment.Top
info.Parent = f
task.spawn(function()
	while task.wait(0.4) do
		info.Text = string.format(
			"bước: %d | combo: %d | đang chạy: %s\nphím cuối: %s | aim: %s",
			API.stepsDone, API.combosDone, API.running and "có" or "không",
			tostring(API.lastKey), CFG.Aim and "ON" or "OFF")
	end
end)

refreshSteps()

UIS.InputBegan:Connect(function(i, gp)
	if gp then return end
	if captureMode then
		captureMode = false
		btnAdd.Text = "+ BƯỚC"
		local k = i.KeyCode
		local name
		if k == Enum.KeyCode.ButtonX then name = "X"
		elseif k == Enum.KeyCode.ButtonY then name = "Y"
		else name = (typeof(k) == "EnumItem" and k.Name) or tostring(k) end
		if name == "MouseButton1" then name = "M1" end
		table.insert(API.combo, { key = name, delay = 0.15 })
		refreshSteps()
		return
	end
	if i.KeyCode == CFG.Hotkey then
		runCombo()
	elseif i.KeyCode == Enum.KeyCode.RightShift then
		CFG.Enabled = not CFG.Enabled
		print("[BFMacro] " .. (CFG.Enabled and "ON" or "OFF"))
	end
end)

installAim()
print("[BFMacro] loaded — macro PvP tự chỉnh combo")
