--[[ ==================================================================
     Blox Fruits · MACRO COMBO TỰ CHỈNH (mobile)
     • Tự xếp combo theo ý: Melee / Fruit / Sword / Gun / Nhảy
     • Mỗi bước chọn phím (M1, Z, X, C, V, F) và thời gian chờ sau bước
     • Tốc độ đổi vũ khí mặc định 0.4s (chỉnh được)
     • Lưu/tải 3 slot combo, chạy lặp, nút nổi kéo được
     • Không gửi dữ liệu ra ngoài
     ================================================================== ]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local lp = Players.LocalPlayer
local genv = (getgenv and getgenv()) or _G
if genv.__TUAN_MACRO_CLEAN then pcall(genv.__TUAN_MACRO_CLEAN) end

local VIM
pcall(function() VIM = game:GetService("VirtualInputManager") end)

-- ================= DỮ LIỆU =================
local KINDS = { "Melee", "Fruit", "Sword", "Gun" }
local KEYS = { "M1", "Z", "X", "C", "V", "F" }
local KEYCODE = { Z = Enum.KeyCode.Z, X = Enum.KeyCode.X, C = Enum.KeyCode.C, V = Enum.KeyCode.V, F = Enum.KeyCode.F }
local SAVE_FILE = "tuan_combo.json"

local state = {
	switchDelay = 0.4,           -- thời gian chờ sau khi đổi vũ khí
	loop = false,
	steps = {
		{ kind = "Melee", key = "Z", wait = 0.1 },
		{ kind = "Fruit", key = "X", wait = 0.1 },
		{ kind = "Sword", key = "Z", wait = 0.1 },
		{ kind = "Gun",   key = "M1", wait = 0.1 },
	},
}
local running = false
local conns, guis = {}, {}
local function connect(sig, fn) local c = sig:Connect(fn) conns[#conns + 1] = c return c end

-- ================= TÌM VŨ KHÍ THEO LOẠI =================
-- Blox Fruits gán loại vũ khí vào Tool.ToolTip: "Melee", "Blox Fruit", "Sword", "Gun"
local function toolKind(tl)
	if not tl or not tl:IsA("Tool") then return nil end
	local tip = string.lower(tl.ToolTip or "")
	if string.find(tip, "melee", 1, true) then return "Melee" end
	if string.find(tip, "fruit", 1, true) then return "Fruit" end
	if string.find(tip, "sword", 1, true) then return "Sword" end
	if string.find(tip, "gun", 1, true) then return "Gun" end
	local n = string.lower(tl.Name)
	if string.find(n, "fruit", 1, true) then return "Fruit" end
	return nil
end

local function findTool(kind)
	local char = lp.Character
	if char then
		for _, c in ipairs(char:GetChildren()) do
			if toolKind(c) == kind then return c, true end
		end
	end
	local bp = lp:FindFirstChild("Backpack")
	if bp then
		for _, c in ipairs(bp:GetChildren()) do
			if toolKind(c) == kind then return c, false end
		end
	end
	return nil
end

-- ================= CHẠY COMBO =================
local setStatus = function() end

-- Giống MarciPvP: đổi vũ khí bằng PHÍM SỐ trên hotbar (1 Melee, 2 Fruit, 3 Sword, 4 Gun) vì game chỉ nhận kỹ năng
-- sau khi vũ khí được rút bằng đúng cách của nó; hum:EquipTool chỉ là phương án dự phòng.
local SLOT_KEY = { Melee = "1", Fruit = "2", Sword = "3", Gun = "4" }
local DIGIT = { ["1"] = Enum.KeyCode.One, ["2"] = Enum.KeyCode.Two, ["3"] = Enum.KeyCode.Three, ["4"] = Enum.KeyCode.Four }

local function keyCodeOf(name) return KEYCODE[name] or DIGIT[name] end
local function pressKey(name, hold)
	if not VIM then return end
	local kc = keyCodeOf(name)
	if not kc then return end
	pcall(function() VIM:SendKeyEvent(true, kc, false, game) end)
	task.wait(hold or 0.05)
	pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
end

local function alive()
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0 and hum or nil
end
local function heldTool()
	local char = lp.Character
	return char and char:FindFirstChildOfClass("Tool") or nil
end

-- tên vật phẩm ở ô hotbar số N (đọc từ giao diện Backpack của game)
local function hotbarItemName(slotStr)
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	local hb = pg and pg:FindFirstChild("Backpack")
	hb = hb and hb:FindFirstChild("Hotbar")
	local container = hb and hb:FindFirstChild("Container")
	if not container then return nil end
	for _, slot in ipairs(container:GetChildren()) do
		if slot:IsA("GuiObject") then
			local h = slot:FindFirstChild("Hotkey") or slot:FindFirstChild("Number")
			if h and h:IsA("TextLabel") and h.Text == slotStr then
				local n = slot:GetAttribute("ItemName")
				if type(n) == "string" and #n > 0 then return n end
			end
		end
	end
	return nil
end

local function isKindEquipped(kind)
	local t = heldTool()
	if not t then return false end
	local name = hotbarItemName(SLOT_KEY[kind])
	if name then return t.Name == name end
	return toolKind(t) == kind
end

-- đợi nhân vật hết "Busy" (đang diễn hoạt ảnh chiêu) để các bước không đè nhau -> đúng thứ tự
local function waitIdle(maxWait)
	local t0 = os.clock()
	while os.clock() - t0 < maxWait do
		local char = lp.Character
		local busy = char and char:FindFirstChild("Busy")
		if not (busy and busy:IsA("BoolValue") and busy.Value) then return end
		RunService.Heartbeat:Wait()
	end
end

local function onCooldown(tool, key)
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	local main = pg and pg:FindFirstChild("Main")
	local skills = main and main:FindFirstChild("Skills")
	local tf = skills and skills:FindFirstChild(tool.Name)
	local kf = tf and tf:FindFirstChild(key)
	local cd = kf and kf:FindFirstChild("Cooldown")
	if cd and cd:IsA("GuiObject") and cd.Visible then return cd.Size.X.Scale > 0.02 end
	return false
end

local function equipKind(kind)
	if isKindEquipped(kind) then return heldTool() end
	local hum = alive()
	if not hum then return nil end
	local prev = heldTool()
	local tStart = os.clock()
	-- cách 1: bấm phím số ô vũ khí
	pressKey(SLOT_KEY[kind], 0.03)
	local t0 = os.clock()
	while os.clock() - t0 < 0.4 do
		local t = heldTool()
		if t and t ~= prev and (isKindEquipped(kind) or toolKind(t) == kind) then break end
		RunService.Heartbeat:Wait()
	end
	-- cách 2 (dự phòng): EquipTool trực tiếp
	if not isKindEquipped(kind) then
		local tool = findTool(kind)
		if tool then
			pcall(function() hum:UnequipTools() end)
			task.wait(0.05)
			pcall(function() hum:EquipTool(tool) end)
			task.wait(0.15)
		end
	end
	if not isKindEquipped(kind) then return nil end
	-- thời gian đổi vũ khí tính từ lúc bấm phím (mặc định 0.4s), phần đã trôi qua được trừ đi
	local rem = state.switchDelay - (os.clock() - tStart)
	if rem > 0 then task.wait(rem) end
	return heldTool()
end

local function runStep(step)
	local hum = alive()
	if not hum then return false end
	if step.kind == "Jump" then
		pcall(function() hum.Jump = true hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
		return true
	end
	local tool = equipKind(step.kind)
	if not tool then
		setStatus("Không rút được " .. step.kind)
		return true -- bỏ qua bước này
	end
	if step.key == "M1" then
		pcall(function() tool:Activate() end)
	else
		if onCooldown(tool, step.key) then
			setStatus(string.format("%s %s đang hồi, bỏ qua", step.kind, step.key))
			return true
		end
		pressKey(step.key, 0.05)
	end
	return true
end

local function stopCombo()
	running = false
end

local function startCombo()
	if running then return end
	if #state.steps == 0 then setStatus("Combo trống") return end
	running = true
	task.spawn(function()
		repeat
			for i, step in ipairs(state.steps) do
				if not running then break end
				setStatus(string.format("Bước %d/%d: %s %s", i, #state.steps, step.kind, step.key or ""))
				if not runStep(step) then running = false break end
				local w = step.wait or 0
				if w > 0 then task.wait(w) end
			end
		until not running or not state.loop
		running = false
		setStatus(alive() and "Sẵn sàng" or "Đã chết")
	end)
end

-- ================= LƯU / TẢI =================
local function readAll()
	if not (isfile and readfile and isfile(SAVE_FILE)) then return {} end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(SAVE_FILE)) end)
	return ok and type(data) == "table" and data or {}
end
local function saveSlot(n)
	if not writefile then setStatus("Executor không hỗ trợ lưu file") return end
	local all = readAll()
	all["slot" .. n] = { switchDelay = state.switchDelay, loop = state.loop, steps = state.steps }
	local ok = pcall(function() writefile(SAVE_FILE, HttpService:JSONEncode(all)) end)
	setStatus(ok and ("Đã lưu slot " .. n) or "Lưu thất bại")
end
local refresh
local function loadSlot(n)
	local d = readAll()["slot" .. n]
	if type(d) ~= "table" or type(d.steps) ~= "table" then setStatus("Slot " .. n .. " trống") return end
	state.switchDelay = tonumber(d.switchDelay) or 0.4
	state.loop = d.loop == true
	state.steps = {}
	for _, s in ipairs(d.steps) do
		if type(s) == "table" and (s.kind == "Jump" or table.find(KINDS, s.kind)) then
			state.steps[#state.steps + 1] = { kind = s.kind, key = s.key or "M1", wait = tonumber(s.wait) or 0.2 }
		end
	end
	setStatus("Đã tải slot " .. n)
	if refresh then refresh() end
end

-- ================= GIAO DIỆN =================
local gui = Instance.new("ScreenGui")
gui.Name = "TuanMacroCombo"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 60
gui.Parent = (gethui and gethui()) or lp:WaitForChild("PlayerGui")
guis[#guis + 1] = gui

local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local C_BG, C_BTN, C_ON, C_OFF = Color3.fromRGB(22, 24, 32), Color3.fromRGB(52, 58, 76), Color3.fromRGB(30, 130, 80), Color3.fromRGB(150, 50, 50)
local function button(parent, text, x, y, w, h, color)
	local b = mk("TextButton", {
		Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y), BackgroundColor3 = color or C_BTN,
		TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12, Text = text, AutoButtonColor = true,
	}, parent)
	mk("UICorner", { CornerRadius = UDim.new(0, 7) }, b)
	return b
end

-- khung chính
local panel = mk("Frame", {
	Size = UDim2.fromOffset(372, 400), Position = UDim2.new(0, 14, 0, 60),
	BackgroundColor3 = C_BG, BackgroundTransparency = 0.08, Visible = true, Active = true,
}, gui)
mk("UICorner", { CornerRadius = UDim.new(0, 10) }, panel)
mk("UIStroke", { Color = Color3.fromRGB(0, 190, 255), Transparency = 0.5 }, panel)

local title = mk("TextLabel", {
	Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 4), BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.fromRGB(0, 200, 255),
	TextXAlignment = Enum.TextXAlignment.Left, Text = "MACRO COMBO",
}, panel)
local status = mk("TextLabel", {
	Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(8, 26), BackgroundTransparency = 1,
	Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(200, 205, 215),
	TextXAlignment = Enum.TextXAlignment.Left, Text = "Sẵn sàng",
}, panel)
setStatus = function(t) status.Text = t end

-- hàng thêm bước
local addY = 46
do
	local x = 8
	for _, kind in ipairs(KINDS) do
		local b = button(panel, "+ " .. kind, x, addY, 66, 28)
		b.MouseButton1Click:Connect(function()
			state.steps[#state.steps + 1] = { kind = kind, key = (kind == "Gun" or kind == "Fruit") and "M1" or "Z", wait = 0.1 }
			refresh()
		end)
		x = x + 70
	end
	local j = button(panel, "+ Nhảy", x, addY, 66, 28)
	j.MouseButton1Click:Connect(function()
		state.steps[#state.steps + 1] = { kind = "Jump", key = "", wait = 0.1 }
		refresh()
	end)
end

-- danh sách bước (cuộn)
local list = mk("ScrollingFrame", {
	Size = UDim2.new(1, -16, 0, 190), Position = UDim2.fromOffset(8, 80), BackgroundColor3 = Color3.fromRGB(14, 16, 22),
	BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, panel)
mk("UICorner", { CornerRadius = UDim.new(0, 8) }, list)
mk("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, list)
mk("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }, list)

local function fmt(w) return string.format("%.2fs", w) end

refresh = function()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	for i, step in ipairs(state.steps) do
		local row = mk("Frame", { Size = UDim2.new(1, -6, 0, 32), BackgroundColor3 = Color3.fromRGB(32, 36, 48), LayoutOrder = i }, list)
		mk("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
		mk("TextLabel", {
			Size = UDim2.fromOffset(74, 32), Position = UDim2.fromOffset(4, 0), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left, Text = i .. ". " .. (step.kind == "Jump" and "Nhảy" or step.kind),
		}, row)
		if step.kind ~= "Jump" then
			local kb = button(row, step.key, 78, 3, 40, 26, Color3.fromRGB(0, 120, 180))
			kb.MouseButton1Click:Connect(function()
				local idx = table.find(KEYS, step.key) or 1
				step.key = KEYS[idx % #KEYS + 1]
				kb.Text = step.key
			end)
		end
		local minus = button(row, "-", 122, 3, 26, 26)
		local val = mk("TextLabel", {
			Size = UDim2.fromOffset(46, 32), Position = UDim2.fromOffset(150, 0), BackgroundTransparency = 1,
			Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.new(1, 1, 1), Text = fmt(step.wait),
		}, row)
		local plus = button(row, "+", 198, 3, 26, 26)
		minus.MouseButton1Click:Connect(function() step.wait = math.max(0, math.floor((step.wait - 0.05) * 100 + 0.5) / 100) val.Text = fmt(step.wait) end)
		plus.MouseButton1Click:Connect(function() step.wait = math.min(5, math.floor((step.wait + 0.05) * 100 + 0.5) / 100) val.Text = fmt(step.wait) end)
		local up = button(row, "^", 230, 3, 26, 26)
		up.MouseButton1Click:Connect(function()
			if i > 1 then state.steps[i], state.steps[i - 1] = state.steps[i - 1], state.steps[i] refresh() end
		end)
		local dn = button(row, "v", 260, 3, 26, 26)
		dn.MouseButton1Click:Connect(function()
			if i < #state.steps then state.steps[i], state.steps[i + 1] = state.steps[i + 1], state.steps[i] refresh() end
		end)
		local del = button(row, "X", 292, 3, 26, 26, C_OFF)
		del.MouseButton1Click:Connect(function() table.remove(state.steps, i) refresh() end)
	end
end

-- hàng điều khiển dưới
local ctrlY = 276
local swLbl = mk("TextLabel", {
	Size = UDim2.fromOffset(150, 28), Position = UDim2.fromOffset(8, ctrlY), BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
}, panel)
local function refreshSwitch() swLbl.Text = "Đổi vũ khí: " .. fmt(state.switchDelay) end
refreshSwitch()
local swM = button(panel, "-", 160, ctrlY, 30, 28)
local swP = button(panel, "+", 194, ctrlY, 30, 28)
swM.MouseButton1Click:Connect(function() state.switchDelay = math.max(0, math.floor((state.switchDelay - 0.05) * 100 + 0.5) / 100) refreshSwitch() end)
swP.MouseButton1Click:Connect(function() state.switchDelay = math.min(3, math.floor((state.switchDelay + 0.05) * 100 + 0.5) / 100) refreshSwitch() end)

local loopBtn = button(panel, "Lặp: TẮT", 232, ctrlY, 80, 28, C_OFF)
loopBtn.MouseButton1Click:Connect(function()
	state.loop = not state.loop
	loopBtn.Text = "Lặp: " .. (state.loop and "BẬT" or "TẮT")
	loopBtn.BackgroundColor3 = state.loop and C_ON or C_OFF
end)
local clearBtn = button(panel, "Xoá hết", 316, ctrlY, 48, 28, C_OFF)
clearBtn.MouseButton1Click:Connect(function() state.steps = {} refresh() end)

local runBtn = button(panel, "CHẠY COMBO", 8, ctrlY + 36, 170, 34, C_ON)
runBtn.MouseButton1Click:Connect(function() if running then stopCombo() else startCombo() end end)
local stopBtn = button(panel, "DỪNG", 184, ctrlY + 36, 80, 34, C_OFF)
stopBtn.MouseButton1Click:Connect(stopCombo)
local hideBtn = button(panel, "Thu gọn", 270, ctrlY + 36, 94, 34)
hideBtn.MouseButton1Click:Connect(function() panel.Visible = false end)

-- slot
do
	local x = 8
	for n = 1, 3 do
		local sv = button(panel, "Lưu " .. n, x, ctrlY + 76, 56, 26, Color3.fromRGB(70, 70, 110))
		local ld = button(panel, "Tải " .. n, x + 58, ctrlY + 76, 56, 26, Color3.fromRGB(70, 90, 70))
		sv.MouseButton1Click:Connect(function() saveSlot(n) end)
		ld.MouseButton1Click:Connect(function() loadSlot(n) end)
		x = x + 118
	end
end

-- nút nổi (kéo được): bấm = mở/đóng bảng, nút ▶ = chạy/dừng
local function floating(text, x, y, color, onTap)
	local b = mk("TextButton", {
		Size = UDim2.fromOffset(54, 54), Position = UDim2.new(1, x, 0.5, y), BackgroundColor3 = color, BackgroundTransparency = 0.15,
		TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 13, Text = text, ZIndex = 10,
	}, gui)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	local dragging, startIn, startPos, moved = false, nil, nil, 0
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging, startIn, startPos, moved = true, i.Position, b.Position, 0
		end
	end)
	connect(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - startIn
			moved = math.max(moved, d.Magnitude)
			if moved > 8 then b.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y) end
		end
	end)
	connect(UIS.InputEnded, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) then
			dragging = false
			if moved <= 8 then onTap(b) end
		end
	end)
	return b
end
floating("COMBO", -140, -90, Color3.fromRGB(0, 120, 180), function() panel.Visible = not panel.Visible end)
local goBtn = floating("▶", -140, -28, C_ON, function() if running then stopCombo() else startCombo() end end)
connect(RunService.Heartbeat, function()
	local want = running and "■" or "▶"
	if goBtn.Text ~= want then
		goBtn.Text = want
		goBtn.BackgroundColor3 = running and C_OFF or C_ON
		runBtn.Text = running and "ĐANG CHẠY..." or "CHẠY COMBO"
	end
end)
-- phím tắt trên PC: G
connect(UIS.InputBegan, function(i, gp)
	if gp then return end
	if i.KeyCode == Enum.KeyCode.G then if running then stopCombo() else startCombo() end end
end)

-- kéo bảng
do
	local dragging, startIn, startPos
	title.Active = true
	panel.InputBegan:Connect(function(i)
		if (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) and i.Position.Y - panel.AbsolutePosition.Y < 44 then
			dragging, startIn, startPos = true, i.Position, panel.Position
		end
	end)
	connect(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - startIn
			panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	connect(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end)
end

refresh()
pcall(function() if isfile and isfile(SAVE_FILE) then loadSlot(1) end end)

genv.__TUAN_MACRO_CLEAN = function()
	running = false
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	for _, g in ipairs(guis) do pcall(function() g:Destroy() end) end
end
