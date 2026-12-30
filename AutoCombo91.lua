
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
local KEYCODE = { Z = Enum.KeyCode.Z, X = Enum.KeyCode.X, C = Enum.KeyCode.C, V = Enum.KeyCode.V, F = Enum.KeyCode.F, Space = Enum.KeyCode.Space }
local JUMP_GAP = 0.28        -- khoảng cách giữa các cú nhảy liên tiếp (nhảy trên không / Geppo)
local SAVE_FILE = "tuan_combo.json"

local state = {
	switchDelay = 0.1,           -- thời gian chờ sau khi đổi vũ khí
	minGap = 0.1,                -- nhịp tối thiểu giữa 2 lần bấm chiêu (bấm nhanh quá game bỏ chiêu)
	loop = false,
	waitFinish = true,           -- dùng chiêu xong (hết hoạt ảnh / hết Busy) mới sang chiêu tiếp theo
	maxCast = 2.5,               -- chờ chiêu tối đa bao nhiêu giây (chiêu kẹt thì bỏ qua)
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

-- Bỏ qua Busy: xoá cờ Busy của nhân vật (giống MarciPvP) để game không chặn chiêu kế tiếp
local function clearBusy()
	local char = lp.Character
	local b = char and char:FindFirstChild("Busy")
	if b and b:IsA("BoolValue") and b.Value then b.Value = false end
end

local function skillFrame(tool)
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	local main = pg and pg:FindFirstChild("Main")
	local skills = main and main:FindFirstChild("Skills")
	return skills and skills:FindFirstChild(tool.Name)
end
local function cooldownFrame(tool, key)
	local tf = skillFrame(tool)
	local kf = tf and tf:FindFirstChild(key)
	local cd = kf and kf:FindFirstChild("Cooldown")
	return cd and cd:IsA("GuiObject") and cd or nil
end
local function onCooldown(tool, key)
	local cd = cooldownFrame(tool, key)
	if cd and cd.Visible then return cd.Size.X.Scale > 0.02 end
	return false
end
-- nút chiêu trên màn hình (ô "Dùng [Z]" của game) – dùng khi bấm phím không ăn
local GuiService = game:GetService("GuiService")
local function skillButton(tool, key)
	local tf = skillFrame(tool)
	local kf = tf and tf:FindFirstChild(key)
	if not kf then return nil end
	if kf:IsA("GuiButton") then return kf end
	return kf:FindFirstChildWhichIsA("GuiButton", true)
end
local function fireButton(b)
	local fired = false
	if getconnections then
		for _, sig in ipairs({ b.MouseButton1Down, b.Activated, b.MouseButton1Click, b.MouseButton1Up }) do
			pcall(function()
				for _, c in ipairs(getconnections(sig)) do pcall(function() c:Fire() end) fired = true end
			end)
		end
	end
	if not fired and firesignal then
		pcall(function() firesignal(b.MouseButton1Down) firesignal(b.Activated) firesignal(b.MouseButton1Click) fired = true end)
	end
	return fired
end
local function tapButton(b)
	if not VIM then return false end
	local pos = b.AbsolutePosition + b.AbsoluteSize / 2
	local inset = GuiService:GetGuiInset()
	local x, y = pos.X, pos.Y + inset.Y
	local ok = pcall(function() VIM:SendTouchEvent(7, 0, x, y) task.wait(0.05) VIM:SendTouchEvent(7, 2, x, y) end)
	if not ok then
		ok = pcall(function() VIM:SendMouseButtonEvent(x, y, 0, true, game, 0) task.wait(0.05) VIM:SendMouseButtonEvent(x, y, 0, false, game, 0) end)
	end
	return ok
end

-- vũ khí vừa rút chỉ nhận chiêu khi bảng kỹ năng của nó đã hiện -> đợi bảng hiện (tối đa 0.5s) thay vì đoán thời gian
local function waitSkillsReady(tool)
	local t0 = os.clock()
	while os.clock() - t0 < 0.15 do
		local tf = skillFrame(tool)
		if not tf or (tf:IsA("GuiObject") and tf.Visible) then break end
		RunService.Heartbeat:Wait()
	end
end

local function equipKind(kind)
	if isKindEquipped(kind) then return heldTool() end
	local hum = alive()
	if not hum then return nil end
	local prev = heldTool()
	clearBusy()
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
	waitSkillsReady(heldTool() or tool)
	return heldTool()
end

-- Chiêu còn đang chạy? = cờ Busy của nhân vật đang bật, hoặc đang phát hoạt ảnh hành động (không lặp)
local function skillActive()
	local char = lp.Character
	if not char then return false end
	local b = char:FindFirstChild("Busy")
	if b and b:IsA("BoolValue") and b.Value then return true end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if animator then
		local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
		if ok then
			for _, tr in ipairs(tracks) do
				if tr.IsPlaying and not tr.Looped and tr.WeightCurrent > 0.1
					and tr.Priority.Value >= Enum.AnimationPriority.Action.Value and tr.Priority ~= Enum.AnimationPriority.Core then
					return true
				end
			end
		end
	end
	return false
end

-- Chờ chiêu vừa bấm ra xong: đợi chiêu bắt đầu (tối đa 0.15s), rồi đợi tới khi hết hoạt ảnh/Busy ổn định 0.06s.
-- Quá state.maxCast giây mà chưa xong thì bỏ chờ để combo không bị kẹt.
local function waitSkillDone()
	if not state.waitFinish then return end
	local t0 = os.clock()
	local began, quiet = false, 0
	while running and os.clock() - t0 < state.maxCast do
		local dt = RunService.Heartbeat:Wait()
		if not alive() then return end
		if skillActive() then
			began, quiet = true, 0
		elseif began then
			quiet = quiet + dt
			if quiet >= 0.06 then return end
		elseif os.clock() - t0 > 0.15 then
			return -- chiêu không hề chạy (hoặc ra tức thì), khỏi chờ
		end
	end
end

local lastSkillAt = 0
local function runStep(step)
	local hum = alive()
	if not hum then return false end
	if step.kind == "Jump" then
		-- nhảy liên tiếp 2-5 cái (cú đầu nhảy từ đất, các cú sau là nhảy trên không / Geppo)
		local n = math.clamp(math.floor(tonumber(step.count) or 2), 1, 5)
		for j = 1, n do
			if not running or not alive() then break end
			pcall(function() hum.Jump = true hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
			pressKey("Space", 0.05)
			setStatus(string.format("Nhảy %d/%d", j, n))
			if j < n then task.wait(JUMP_GAP) end
		end
		return true
	end
	local tool = equipKind(step.kind)
	if not tool then
		setStatus("Không rút được " .. step.kind)
		return true -- bỏ qua bước này
	end
	clearBusy()
	if step.key == "M1" then
		pcall(function() tool:Activate() end)
	else
		if onCooldown(tool, step.key) then
			setStatus(string.format("%s %s đang hồi, bỏ qua", step.kind, step.key))
			return true
		end
		-- bấm chiêu rồi kiểm tra chiêu có thật sự chạy (khung hồi chiêu hiện lên).
		-- Thử lần lượt: (1) phím  (2) nút chiêu trên màn hình  (3) chạm vào nút  (4) phím giữ lâu hơn
		local hasCd = cooldownFrame(tool, step.key) ~= nil
		local gapRem = state.minGap - (os.clock() - lastSkillAt)
		if gapRem > 0 then task.wait(gapRem) end
		local methods = {
			function() pressKey(step.key, 0.04) return "phím" end,
			function() local b = skillButton(tool, step.key) if b and fireButton(b) then return "nút" end end,
			function() local b = skillButton(tool, step.key) if b and tapButton(b) then return "chạm" end end,
			function() pressKey(step.key, 0.1) return "phím giữ" end,
		}
		local used
		for _, m in ipairs(methods) do
			clearBusy()
			used = m()
			if not hasCd then break end -- không kiểm tra được -> chỉ bấm 1 lần
			if used then
				local t0 = os.clock()
				local started = false
				while os.clock() - t0 < 0.12 do
					if onCooldown(tool, step.key) or skillActive() then started = true break end
					RunService.Heartbeat:Wait()
				end
				if started then
					setStatus(string.format("%s %s ra bằng %s", step.kind, step.key, used))
					break
				end
			end
		end
		waitSkillDone()
		lastSkillAt = os.clock()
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
	all["slot" .. n] = { switchDelay = state.switchDelay, minGap = state.minGap, loop = state.loop, waitFinish = state.waitFinish, maxCast = state.maxCast, steps = state.steps }
	local ok = pcall(function() writefile(SAVE_FILE, HttpService:JSONEncode(all)) end)
	setStatus(ok and ("Đã lưu slot " .. n) or "Lưu thất bại")
end
local refresh, refreshGap, refreshCast
local function loadSlot(n)
	local d = readAll()["slot" .. n]
	if type(d) ~= "table" or type(d.steps) ~= "table" then setStatus("Slot " .. n .. " trống") return end
	state.switchDelay = tonumber(d.switchDelay) or 0.1
	state.minGap = tonumber(d.minGap) or 0.1
	state.waitFinish = d.waitFinish ~= false
	state.maxCast = tonumber(d.maxCast) or 2.5
	if refreshGap then refreshGap() end
	if refreshCast then refreshCast() end
	state.loop = d.loop == true
	state.steps = {}
	for _, s in ipairs(d.steps) do
		if type(s) == "table" and (s.kind == "Jump" or table.find(KINDS, s.kind)) then
			state.steps[#state.steps + 1] = { kind = s.kind, key = s.key or "M1", wait = tonumber(s.wait) or 0.2, count = tonumber(s.count) or 2 }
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

-- khung chính (gọn)
local panel = mk("Frame", {
	Size = UDim2.fromOffset(266, 342), Position = UDim2.new(0, 10, 0, 44),
	BackgroundColor3 = C_BG, BackgroundTransparency = 0.1, Visible = true, Active = true,
}, gui)
mk("UICorner", { CornerRadius = UDim.new(0, 8) }, panel)
mk("UIStroke", { Color = Color3.fromRGB(0, 190, 255), Transparency = 0.5 }, panel)

local title = mk("TextLabel", {
	Size = UDim2.new(1, -12, 0, 16), Position = UDim2.fromOffset(6, 3), BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.fromRGB(0, 200, 255),
	TextXAlignment = Enum.TextXAlignment.Left, Text = "MACRO COMBO",
}, panel)
local status = mk("TextLabel", {
	Size = UDim2.new(1, -12, 0, 13), Position = UDim2.fromOffset(6, 19), BackgroundTransparency = 1,
	Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Color3.fromRGB(200, 205, 215),
	TextXAlignment = Enum.TextXAlignment.Left, Text = "Sẵn sàng",
}, panel)
setStatus = function(t) status.Text = t end

-- hàng thêm bước
local addY = 35
do
	local x = 6
	for _, kind in ipairs(KINDS) do
		local b = button(panel, "+" .. kind, x, addY, 48, 24)
		b.TextSize = 10
		b.MouseButton1Click:Connect(function()
			state.steps[#state.steps + 1] = { kind = kind, key = (kind == "Gun" or kind == "Fruit") and "M1" or "Z", wait = 0.1 }
			refresh()
		end)
		x = x + 51
	end
	local j = button(panel, "+Nhảy", x, addY, 48, 24)
	j.TextSize = 10
	j.MouseButton1Click:Connect(function()
		state.steps[#state.steps + 1] = { kind = "Jump", key = "", wait = 0.1, count = 2 }
		refresh()
	end)
end

-- danh sách bước (cuộn)
local list = mk("ScrollingFrame", {
	Size = UDim2.new(1, -12, 0, 128), Position = UDim2.fromOffset(6, 63), BackgroundColor3 = Color3.fromRGB(14, 16, 22),
	BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, panel)
mk("UICorner", { CornerRadius = UDim.new(0, 6) }, list)
mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, list)
mk("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2) }, list)

local function fmt(w) return string.format("%.2f", w) end

refresh = function()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	for i, step in ipairs(state.steps) do
		local row = mk("Frame", { Size = UDim2.new(1, -4, 0, 24), BackgroundColor3 = Color3.fromRGB(32, 36, 48), LayoutOrder = i }, list)
		mk("UICorner", { CornerRadius = UDim.new(0, 5) }, row)
		mk("TextLabel", {
			Size = UDim2.fromOffset(56, 24), Position = UDim2.fromOffset(3, 0), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left, Text = i .. "." .. (step.kind == "Jump" and "Nhảy" or step.kind),
		}, row)
		if step.kind ~= "Jump" then
			local kb = button(row, step.key, 60, 2, 30, 20, Color3.fromRGB(0, 120, 180))
			kb.TextSize = 10
			kb.MouseButton1Click:Connect(function()
				local idx = table.find(KEYS, step.key) or 1
				step.key = KEYS[idx % #KEYS + 1]
				kb.Text = step.key
			end)
		else
			step.count = math.clamp(math.floor(tonumber(step.count) or 2), 1, 5)
			local cb = button(row, "x" .. step.count, 60, 2, 30, 20, Color3.fromRGB(170, 110, 0))
			cb.TextSize = 10
			cb.MouseButton1Click:Connect(function()
				step.count = step.count >= 5 and 2 or step.count + 1 -- 2 -> 3 -> 4 -> 5 -> 2
				cb.Text = "x" .. step.count
			end)
		end
		local minus = button(row, "-", 94, 2, 20, 20)
		local val = mk("TextLabel", {
			Size = UDim2.fromOffset(32, 24), Position = UDim2.fromOffset(115, 0), BackgroundTransparency = 1,
			Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Color3.new(1, 1, 1), Text = fmt(step.wait),
		}, row)
		local plus = button(row, "+", 148, 2, 20, 20)
		minus.MouseButton1Click:Connect(function() step.wait = math.max(0, math.floor((step.wait - 0.05) * 100 + 0.5) / 100) val.Text = fmt(step.wait) end)
		plus.MouseButton1Click:Connect(function() step.wait = math.min(5, math.floor((step.wait + 0.05) * 100 + 0.5) / 100) val.Text = fmt(step.wait) end)
		local up = button(row, "^", 172, 2, 20, 20)
		up.MouseButton1Click:Connect(function()
			if i > 1 then state.steps[i], state.steps[i - 1] = state.steps[i - 1], state.steps[i] refresh() end
		end)
		local dn = button(row, "v", 194, 2, 20, 20)
		dn.MouseButton1Click:Connect(function()
			if i < #state.steps then state.steps[i], state.steps[i + 1] = state.steps[i + 1], state.steps[i] refresh() end
		end)
		local del = button(row, "X", 216, 2, 20, 20, C_OFF)
		del.MouseButton1Click:Connect(function() table.remove(state.steps, i) refresh() end)
	end
end

-- hàng điều khiển
local ctrlY = 196
local swLbl = mk("TextLabel", {
	Size = UDim2.fromOffset(94, 24), Position = UDim2.fromOffset(6, ctrlY), BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
}, panel)
local function refreshSwitch() swLbl.Text = "Đổi vũ khí " .. fmt(state.switchDelay) .. "s" end
refreshSwitch()
local swM = button(panel, "-", 102, ctrlY, 22, 24)
local swP = button(panel, "+", 126, ctrlY, 22, 24)
swM.MouseButton1Click:Connect(function() state.switchDelay = math.max(0, math.floor((state.switchDelay - 0.05) * 100 + 0.5) / 100) refreshSwitch() end)
swP.MouseButton1Click:Connect(function() state.switchDelay = math.min(3, math.floor((state.switchDelay + 0.05) * 100 + 0.5) / 100) refreshSwitch() end)

local gapLbl = mk("TextLabel", {
	Size = UDim2.fromOffset(94, 24), Position = UDim2.fromOffset(6, ctrlY + 26), BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Text = "",
}, panel)
refreshGap = function() gapLbl.Text = "Nhịp chiêu " .. fmt(state.minGap) .. "s" end
refreshGap()
local gapM = button(panel, "-", 102, ctrlY + 26, 22, 24)
local gapP = button(panel, "+", 126, ctrlY + 26, 22, 24)
gapM.MouseButton1Click:Connect(function() state.minGap = math.max(0, math.floor((state.minGap - 0.05) * 100 + 0.5) / 100) refreshGap() end)
gapP.MouseButton1Click:Connect(function() state.minGap = math.min(2, math.floor((state.minGap + 0.05) * 100 + 0.5) / 100) refreshGap() end)

-- chờ dùng chiêu xong mới sang chiêu khác
local castBtn = button(panel, "", 6, ctrlY + 52, 112, 24)
castBtn.TextSize = 10
local capLbl = mk("TextLabel", {
	Size = UDim2.fromOffset(66, 24), Position = UDim2.fromOffset(122, ctrlY + 52), BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Text = "",
}, panel)
refreshCast = function()
	castBtn.Text = "Chờ xong chiêu:" .. (state.waitFinish and "BẬT" or "TẮT")
	castBtn.BackgroundColor3 = state.waitFinish and C_ON or C_OFF
	capLbl.Text = "Tối đa " .. string.format("%.1f", state.maxCast) .. "s"
end
castBtn.MouseButton1Click:Connect(function() state.waitFinish = not state.waitFinish refreshCast() end)
local capM = button(panel, "-", 192, ctrlY + 52, 22, 24)
local capP = button(panel, "+", 216, ctrlY + 52, 22, 24)
capM.MouseButton1Click:Connect(function() state.maxCast = math.max(0.5, math.floor((state.maxCast - 0.5) * 10 + 0.5) / 10) refreshCast() end)
capP.MouseButton1Click:Connect(function() state.maxCast = math.min(8, math.floor((state.maxCast + 0.5) * 10 + 0.5) / 10) refreshCast() end)
refreshCast()

local loopBtn = button(panel, "Lặp:TẮT", 152, ctrlY, 60, 24, C_OFF)
loopBtn.TextSize = 10
loopBtn.MouseButton1Click:Connect(function()
	state.loop = not state.loop
	loopBtn.Text = "Lặp:" .. (state.loop and "BẬT" or "TẮT")
	loopBtn.BackgroundColor3 = state.loop and C_ON or C_OFF
end)
local clearBtn = button(panel, "Xoá hết", 216, ctrlY, 44, 24, C_OFF)
clearBtn.TextSize = 10
clearBtn.MouseButton1Click:Connect(function() state.steps = {} refresh() end)

local runBtn = button(panel, "CHẠY", 6, ctrlY + 80, 120, 26, C_ON)
runBtn.MouseButton1Click:Connect(function() if running then stopCombo() else startCombo() end end)
local stopBtn = button(panel, "DỪNG", 130, ctrlY + 80, 60, 26, C_OFF)
stopBtn.MouseButton1Click:Connect(stopCombo)
local hideBtn = button(panel, "Thu gọn", 194, ctrlY + 80, 66, 26)
hideBtn.MouseButton1Click:Connect(function() panel.Visible = false end)

-- slot
do
	local x = 6
	for n = 1, 3 do
		local sv = button(panel, "L" .. n, x, ctrlY + 110, 40, 22, Color3.fromRGB(70, 70, 110))
		local ld = button(panel, "T" .. n, x + 42, ctrlY + 110, 40, 22, Color3.fromRGB(70, 90, 70))
		sv.TextSize, ld.TextSize = 10, 10
		sv.MouseButton1Click:Connect(function() saveSlot(n) end)
		ld.MouseButton1Click:Connect(function() loadSlot(n) end)
		x = x + 86
	end
end

-- nút nổi (kéo được): bấm = mở/đóng bảng, nút ▶ = chạy/dừng
local function floating(text, x, y, color, onTap)
	local b = mk("TextButton", {
		Size = UDim2.fromOffset(42, 42), Position = UDim2.new(1, x, 0.5, y), BackgroundColor3 = color, BackgroundTransparency = 0.15,
		TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11, Text = text, ZIndex = 10,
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
floating("COMBO", -110, -70, Color3.fromRGB(0, 120, 180), function() panel.Visible = not panel.Visible end)
local goBtn = floating("▶", -110, -24, C_ON, function() if running then stopCombo() else startCombo() end end)
connect(RunService.Heartbeat, function()
	local want = running and "■" or "▶"
	if goBtn.Text ~= want then
		goBtn.Text = want
		goBtn.BackgroundColor3 = running and C_OFF or C_ON
		runBtn.Text = running and "ĐANG CHẠY" or "CHẠY"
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
		if (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) and i.Position.Y - panel.AbsolutePosition.Y < 30 then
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
