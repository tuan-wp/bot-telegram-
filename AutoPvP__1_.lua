--[[ ==================================================================
     Blox Fruits · AUTO PvP: BAY TỚI NGƯỜI CHƠI KHÁC PHE + TỰ DÙNG CHIÊU  (mobile)
     • Bay (dịch chuyển mượt) tới người chơi địch gần nhất trong server
     • Tự dùng chiêu Melee / Fruit / Sword / Gun theo thứ tự (bật/tắt từng loại)
     • Silent aim: bẻ hướng chiêu về mục tiêu, không xoay camera
     • BỎ QUA: đồng đội/liên minh, người trong vùng an toàn, người không bật PvP, người có khiên
     • Nút nổi bật/tắt, bảng nhỏ kéo được. Không gửi dữ liệu ra ngoài
     ================================================================== ]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local lp = Players.LocalPlayer
local genv = (getgenv and getgenv()) or _G
if genv.__TUAN_PVP_CLEAN then pcall(genv.__TUAN_PVP_CLEAN) end

-- ================= CẤU HÌNH =================
local CFG = {
	DetectRange = 6000,   -- tìm địch trong bán kính này (gần như cả server)
	FlySpeed = 260,       -- tốc độ bay (studs/giây)
	StandOff = 7,         -- đứng cách mục tiêu bao nhiêu studs
	SkillRange = 45,      -- trong tầm này mới dùng chiêu
	SkillGap = 0.22,      -- nhịp tối thiểu giữa 2 chiêu (nhanh quá game bỏ chiêu)
	SwitchDelay = 0.3,    -- chờ sau khi đổi vũ khí
	M1Count = 3,          -- số lần đánh thường sau khi hết chiêu của 1 vũ khí
	Predict = true,       -- dự đoán chuyển động nhẹ
	FleeHP = 3000,       -- máu dưới mức này thì bay lên trời trốn
	ReturnHP = 5000,      -- máu hồi tới mức này thì bay xuống đánh tiếp
	FleeHeight = 20000,   -- bay cao hơn chỗ đang đứng bao nhiêu studs khi trốn
	FleeSpeed = 500,      -- tốc độ bay lên trời / bay xuống từ trời (studs/giây) — chậm lại để thấy rõ bay từ từ, không vọt thẳng lên
	OrbitRadius = 14,     -- bán kính vòng bay quanh mục tiêu
	OrbitSpeed = 2.6,     -- tốc độ bay vòng (radian/giây)
	OrbitBob = 4,         -- biên độ lên xuống khi bay vòng (né skill)
	Skills = {            -- chiêu dùng cho từng loại vũ khí (sửa tuỳ ý)
		Melee = { "Z", "X", "C" },
		Fruit = { "Z", "X", "C", "V", "F" },
		Sword = { "Z", "X" },
		Gun   = { "Z", "X" },
	},
}
local KINDS = { "Melee", "Fruit", "Sword", "Gun" }
local state = { on = false, fly = true, use = { Melee = true, Fruit = true, Sword = true, Gun = true },
	orbit = true, anti = true, flee = true, fast = true, fleeing = false, fleeY = 0, orbitAng = 0, orbitDir = 1, orbitFlip = 0 }

local VIM
pcall(function() VIM = game:GetService("VirtualInputManager") end)
local conns, guis = {}, {}
local function connect(sig, fn) local c = sig:Connect(fn) conns[#conns + 1] = c return c end

-- ================= SILENT AIM (từ MarciPvP) =================
local silent = { Active = false, TargetPos = nil, TargetPart = nil, OriginPos = nil }
genv.__TUAN_PVP_STATE = silent

local bfMouse
pcall(function()
	local mod = ReplicatedStorage:FindFirstChild("Mouse")
	if mod and mod:IsA("ModuleScript") then
		local m = require(mod)
		if type(m) == "table" then bfMouse = m end
	end
end)
local function buildAimCFrame(aimPos, originPos)
	if originPos then
		local d = aimPos - originPos
		if d.Magnitude > 0.05 then return CFrame.lookAt(aimPos, aimPos + d.Unit) end
	end
	return CFrame.new(aimPos)
end

if bfMouse and not genv.__TUAN_PVP_UM_HOOKED and type(filtergc) == "function" and type(hookfunction) == "function" then
	local fn
	local ok, all = pcall(filtergc, "function", {}, false)
	if ok and type(all) == "table" and type(debug.getupvalues) == "function" then
		for _, f in ipairs(all) do
			if typeof(f) == "function" then
				local info = debug.getinfo(f)
				if info and info.source and tostring(info.source):find("Mouse", 1, true) then
					for _, u in pairs(debug.getupvalues(f)) do
						if typeof(u) == "function" then
							local ui = debug.getinfo(u)
							if ui and ui.name == "updateMouse" then fn = u break end
						end
					end
				end
			end
			if fn then break end
		end
	end
	if not fn then
		local ok2, f2 = pcall(filtergc, "function", { Name = "updateMouse" }, true)
		if ok2 and type(f2) == "function" then fn = f2 end
	end
	if fn then
		if type(isfunctionhooked) == "function" and isfunctionhooked(fn) and type(restorefunction) == "function" then pcall(restorefunction, fn) end
		local orig
		local okH = pcall(function()
			orig = hookfunction(fn, function(...)
				orig(...)
				local s = genv.__TUAN_PVP_STATE
				if s and s.Active and s.TargetPos then
					bfMouse.Hit = buildAimCFrame(s.TargetPos, s.OriginPos)
					if s.TargetPart and s.TargetPart.Parent then bfMouse.Target = s.TargetPart end
				end
			end)
		end)
		if okH then genv.__TUAN_PVP_UM_HOOKED = true end
	end
end

local localMouse = lp:GetMouse()
genv.__TUAN_PVP_IDX = function(self, key)
	local s = genv.__TUAN_PVP_STATE
	if not s or not s.Active or not s.TargetPos or not rawequal(self, localMouse) then return nil end
	if key == "Hit" then return buildAimCFrame(s.TargetPos, s.OriginPos)
	elseif key == "Target" and s.TargetPart and s.TargetPart.Parent then return s.TargetPart
	elseif key == "UnitRay" then
		local cam = Workspace.CurrentCamera
		local o = (cam and cam.CFrame.Position) or s.OriginPos or Vector3.zero
		local d = s.TargetPos - o
		if d.Magnitude > 0.05 then return Ray.new(o, d.Unit) end
	end
	return nil
end
if not genv.__TUAN_PVP_IDX_HOOKED and type(hookmetamethod) == "function" and type(checkcaller) == "function" then
	local orig
	local ok = pcall(function()
		orig = hookmetamethod(game, "__index", (newcclosure or function(f) return f end)(function(self, key)
			local s = genv.__TUAN_PVP_STATE
			if s and s.Active and (key == "Hit" or key == "Target" or key == "UnitRay") and not checkcaller() then
				local h = genv.__TUAN_PVP_IDX
				if h then
					local o = h(self, key)
					if o ~= nil then return o end
				end
			end
			return orig(self, key)
		end))
	end)
	if ok then genv.__TUAN_PVP_IDX_HOOKED = true end
end
pcall(function() RunService:UnbindFromRenderStep("TUAN_PvPPost") end)
RunService:BindToRenderStep("TUAN_PvPPost", Enum.RenderPriority.Last.Value + 5, function()
	if silent.Active and silent.TargetPos and bfMouse then
		bfMouse.Hit = buildAimCFrame(silent.TargetPos, silent.OriginPos)
		if silent.TargetPart and silent.TargetPart.Parent then bfMouse.Target = silent.TargetPart end
	end
end)

-- ================= CHỌN MỤC TIÊU =================
local function hostile(plr)
	if not plr or plr == lp or plr.Parent ~= Players then return false end
	-- bỏ qua người trong vùng an toàn / không bật PvP (cờ của chính game)
	if plr:GetAttribute("InSafeZone") == true or plr:GetAttribute("PvPEnabled") == false then return false end
	local ch = plr.Character
	if not ch then return false end
	if ch:FindFirstChild("PvPDisabled") or ch:GetAttribute("SafeZone") == true then return false end
	if ch:FindFirstChildOfClass("ForceField") then return false end
	local t1 = lp.Team and lp.Team.Name or nil
	local t2 = plr.Team and plr.Team.Name or nil
	local okA, ally = pcall(function() return lp:HasTag("Ally" .. plr.Name) and plr:HasTag("Ally" .. lp.Name) end)
	if okA and ally then return false end
	if t1 == "Marines" and t2 == "Marines" then return false end -- cùng phe
	if t1 and t2 and t1 == t2 and t1 ~= "Pirates" then return false end
	return true
end
local function selfCanPvP()
	return lp:GetAttribute("InSafeZone") ~= true and lp:GetAttribute("PvPEnabled") ~= false
end
local function rootOf(plr)
	local ch = plr and plr.Character
	if not ch then return nil end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	local r = ch:FindFirstChild("HumanoidRootPart")
	return r and r:IsA("BasePart") and r or nil
end
local target = { plr = nil, root = nil }
local function pickTarget()
	local my = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not my then target.plr, target.root = nil, nil return end
	local best, bestR, bestD
	for _, plr in ipairs(Players:GetPlayers()) do
		if hostile(plr) then
			local r = rootOf(plr)
			if r then
				local d = (r.Position - my.Position).Magnitude
				if d <= CFG.DetectRange and (not bestD or d < bestD) then best, bestR, bestD = plr, r, d end
			end
		end
	end
	target.plr, target.root = best, bestR
end
local function targetValid()
	if not target.plr or not target.root or not target.root.Parent then return false end
	if not hostile(target.plr) then return false end
	return rootOf(target.plr) == target.root
end

local function predictedPos(r)
	local pos = r.Position
	if not CFG.Predict then return pos end
	local v = r.AssemblyLinearVelocity
	local hs = Vector3.new(v.X, 0, v.Z).Magnitude
	if hs <= 1 or v.Magnitude >= 280 then return pos end
	return pos + Vector3.new(v.X, 0, v.Z) * (0.12 * (hs > 65 and 0.32 or 1))
end

-- ================= VŨ KHÍ / CHIÊU (như bản macro combo) =================
local SLOT_KEY = { Melee = "1", Fruit = "2", Sword = "3", Gun = "4" }
local KEYCODE = {
	Z = Enum.KeyCode.Z, X = Enum.KeyCode.X, C = Enum.KeyCode.C, V = Enum.KeyCode.V, F = Enum.KeyCode.F,
	["1"] = Enum.KeyCode.One, ["2"] = Enum.KeyCode.Two, ["3"] = Enum.KeyCode.Three, ["4"] = Enum.KeyCode.Four,
}
-- "Chiêu nhanh": rút ngắn mọi khoảng chờ (nhịp chiêu, thời gian giữ phím, chờ đổi vũ khí, chờ M1)
local function gapT() return state.fast and 0.10 or CFG.SkillGap end
local function holdT() return state.fast and 0.04 or 0.1 end
local function m1T() return state.fast and 0.07 or 0.12 end
local function switchT() return state.fast and 0.12 or CFG.SwitchDelay end
local function pressKey(name, hold)
	if not VIM or not KEYCODE[name] then return end
	pcall(function() VIM:SendKeyEvent(true, KEYCODE[name], false, game) end)
	task.wait(hold or 0.08)
	pcall(function() VIM:SendKeyEvent(false, KEYCODE[name], false, game) end)
end
local function heldTool()
	local c = lp.Character
	return c and c:FindFirstChildOfClass("Tool") or nil
end
local function toolKind(tl)
	if not tl or not tl:IsA("Tool") then return nil end
	local tip = string.lower(tl.ToolTip or "")
	if string.find(tip, "melee", 1, true) then return "Melee" end
	if string.find(tip, "fruit", 1, true) then return "Fruit" end
	if string.find(tip, "sword", 1, true) then return "Sword" end
	if string.find(tip, "gun", 1, true) then return "Gun" end
	return nil
end
local function findTool(kind)
	local c = lp.Character
	if c then for _, t in ipairs(c:GetChildren()) do if toolKind(t) == kind then return t end end end
	local bp = lp:FindFirstChild("Backpack")
	if bp then for _, t in ipairs(bp:GetChildren()) do if toolKind(t) == kind then return t end end end
	return nil
end
local function hotbarItemName(slotStr)
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	local hb = pg and pg:FindFirstChild("Backpack")
	hb = hb and hb:FindFirstChild("Hotbar")
	local cont = hb and hb:FindFirstChild("Container")
	if not cont then return nil end
	for _, slot in ipairs(cont:GetChildren()) do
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
local function skillFrame(tool)
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	local main = pg and pg:FindFirstChild("Main")
	local sk = main and main:FindFirstChild("Skills")
	return sk and sk:FindFirstChild(tool.Name)
end
local function onCooldown(tool, key)
	local tf = skillFrame(tool)
	local kf = tf and tf:FindFirstChild(key)
	local cd = kf and kf:FindFirstChild("Cooldown")
	if cd and cd:IsA("GuiObject") and cd.Visible then return cd.Size.X.Scale > 0.02 end
	return false
end
local function hasSkill(tool, key)
	local tf = skillFrame(tool)
	return tf ~= nil and tf:FindFirstChild(key) ~= nil
end
local function clearBusy()
	local c = lp.Character
	local b = c and c:FindFirstChild("Busy")
	if b and b:IsA("BoolValue") and b.Value then b.Value = false end
end
local function equipKind(kind)
	if isKindEquipped(kind) then return heldTool() end
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	local prev = heldTool()
	clearBusy()
	local tStart = os.clock()
	pressKey(SLOT_KEY[kind], 0.03)
	local t0 = os.clock()
	while os.clock() - t0 < 0.4 do
		local t = heldTool()
		if t and t ~= prev and (isKindEquipped(kind) or toolKind(t) == kind) then break end
		RunService.Heartbeat:Wait()
	end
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
	local rem = switchT() - (os.clock() - tStart)
	if rem > 0 then task.wait(rem) end
	local tool = heldTool()
	if tool then
		local t1 = os.clock()
		while os.clock() - t1 < 0.5 do
			local tf = skillFrame(tool)
			if tf and tf:IsA("GuiObject") and tf.Visible then break end
			RunService.Heartbeat:Wait()
		end
	end
	return tool
end

-- ================= ANTI STUN =================
-- Blox Fruits đánh dấu choáng / ragdoll / đóng băng bằng giá trị trong nhân vật. Mỗi khung hình đặt lại về 0.
local STUN_NAMES = { "Stun", "Stunned", "Ragdoll", "Frozen", "Freeze", "Knocked", "Sleep", "Paralyzed", "Immobile" }
connect(RunService.Heartbeat, function()
	if not state.anti then return end
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then return end
	for _, n in ipairs(STUN_NAMES) do
		local v = char:FindFirstChild(n)
		if v then
			if v:IsA("BoolValue") then
				if v.Value then v.Value = false end
			elseif v:IsA("NumberValue") or v:IsA("IntValue") then
				if v.Value ~= 0 then v.Value = 0 end
			end
		end
		local a = char:GetAttribute(n)
		if a ~= nil and a ~= false and a ~= 0 then
			char:SetAttribute(n, type(a) == "boolean" and false or 0)
		end
	end
	if hum.PlatformStand then hum.PlatformStand = false end
	if root.Anchored then root.Anchored = false end
	local st = hum:GetState()
	if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown then
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
	end
end)

-- ================= VÒNG CHÍNH =================
local statusText = "TẮT"
local setStatus = function() end
local function dist2target()
	local my = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not my or not target.root then return math.huge end
	return (target.root.Position - my.Position).Magnitude
end

local function aimNow()
	local char = lp.Character
	local my = char and char:FindFirstChild("HumanoidRootPart")
	if not my or not target.root then return end
	local aim = predictedPos(target.root)
	silent.Active, silent.TargetPos, silent.TargetPart, silent.OriginPos = true, aim, target.root, my.Position
	local tool = char:FindFirstChildOfClass("Tool")
	local mp = tool and tool:FindFirstChild("MousePos")
	if mp and mp:IsA("Vector3Value") then mp.Value = aim end
	if bfMouse then
		bfMouse.Hit = buildAimCFrame(aim, my.Position)
		bfMouse.Target = target.root
	end
end
local function clearSilent()
	silent.Active, silent.TargetPos, silent.TargetPart, silent.OriginPos = false, nil, nil, nil
end

-- bay + quay mặt về mục tiêu (mỗi khung hình)
local noclipSet = false
local lastPick = 0
connect(RunService.Heartbeat, function(dt)
	-- chặn dt bất thường (lag/giật khung hình đúng lúc máu vừa tụt dưới ngưỡng): không chặn thì một khung hình
	-- dt lớn sẽ khiến "step = FleeSpeed * dt" nhảy gần hết quãng đường 20000 ngay trong một khung — đây chính là
	-- lý do trước đây nhìn như "bay 1 phát lên thẳng" thay vì bay từ từ.
	dt = math.min(dt, 0.05)
	local char = lp.Character
	local my = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not my or not hum or hum.Health <= 0 then
		if noclipSet then noclipSet = false end
		clearSilent()
		return
	end
	-- ===== MÁU THẤP: bay lên trời trốn, hồi đủ máu thì bay xuống đánh tiếp =====
	-- Chạy ĐỘC LẬP với công tắc AutoPvP chính: đây là lưới an toàn, máu xuống dưới 3000 là phải bay trốn ngay,
	-- kể cả khi bot chưa bật hoặc đang tắt để né bị phát hiện. Trước đây việc này bị khoá theo state.on nên
	-- tắt bot là tắt luôn cả phần trốn, khiến máu thấp mà không bay lên được.
	local hp, mhp = hum.Health, math.max(hum.MaxHealth, 1)
	local retHP = math.min(CFG.ReturnHP, mhp * 0.98)
	if state.flee then
		if not state.fleeing and hp < CFG.FleeHP then
			state.fleeing = true
			state.fleeY = my.Position.Y + CFG.FleeHeight
		elseif state.fleeing and hp >= retHP then
			state.fleeing = false
		end
	else
		state.fleeing = false
	end
	if state.fleeing then
		clearSilent()
		for _, p in ipairs(char:GetChildren()) do
			if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
		end
		noclipSet = true
		local pos = my.Position
		local dy = state.fleeY - pos.Y
		local step = math.min(CFG.FleeSpeed * dt, math.abs(dy))
		local np = Vector3.new(pos.X, pos.Y + (dy >= 0 and step or -step), pos.Z)
		my.AssemblyLinearVelocity = Vector3.zero
		my.CFrame = CFrame.new(np) * (my.CFrame - my.CFrame.Position)
		setStatus(string.format("Máu %d/%d thấp - đang trốn trên trời, chờ hồi tới %d", math.floor(hp), math.floor(mhp), math.floor(retHP)))
		return
	end
	if not state.on then
		if noclipSet then noclipSet = false end
		return
	end
	if not selfCanPvP() then
		clearSilent()
		setStatus("Bạn đang ở vùng an toàn / tắt PvP — tạm dừng")
		return
	end
	local now = os.clock()
	if not targetValid() or now - lastPick > 1.0 then
		lastPick = now
		pickTarget()
	end
	if not targetValid() then
		clearSilent()
		setStatus("Không có địch hợp lệ")
		return
	end
	local tp = target.root.Position
	local d = (tp - my.Position).Magnitude
	local ring = state.orbit and CFG.OrbitRadius or CFG.StandOff
	local function noclip()
		for _, p in ipairs(char:GetChildren()) do
			if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
		end
		noclipSet = true
	end
	if state.fly and d > ring + 3 then
		-- bay thẳng tới vòng quanh mục tiêu, xuyên vật cản
		noclip()
		-- quãng đường rất xa (vd. từ trên trời xuống) thì bay nhanh, gần thì bay như bình thường
		local spd = d > 1500 and CFG.FleeSpeed or CFG.FlySpeed
		local step = math.min(spd * dt, d - ring)
		local np = my.Position + (tp - my.Position).Unit * step
		my.AssemblyLinearVelocity = Vector3.zero
		my.CFrame = CFrame.lookAt(np, Vector3.new(tp.X, np.Y, tp.Z))
		-- giữ góc hiện tại để vòng quay nối liền mạch khi tới nơi
		state.orbitAng = math.atan2(np.Z - tp.Z, np.X - tp.X)
	elseif state.fly and state.orbit then
		-- bay vòng quanh mục tiêu, đảo chiều ngẫu nhiên + lên xuống + đổi bán kính nhẹ để khó bị trúng
		noclip()
		if now > state.orbitFlip then
			state.orbitDir = -state.orbitDir
			state.orbitFlip = now + 1.2 + math.random() * 1.8
		end
		state.orbitAng = state.orbitAng + state.orbitDir * CFG.OrbitSpeed * dt
		local r = CFG.OrbitRadius + math.sin(now * 2.1) * 3
		local bob = math.sin(now * 3.3) * CFG.OrbitBob
		local np = Vector3.new(tp.X + math.cos(state.orbitAng) * r, tp.Y + bob, tp.Z + math.sin(state.orbitAng) * r)
		my.AssemblyLinearVelocity = Vector3.zero
		my.CFrame = CFrame.lookAt(np, Vector3.new(tp.X, np.Y, tp.Z))
	elseif d <= CFG.SkillRange then
		my.AssemblyLinearVelocity = Vector3.zero
		local flat = Vector3.new(tp.X, my.Position.Y, tp.Z)
		if (flat - my.Position).Magnitude > 0.3 then my.CFrame = CFrame.lookAt(my.Position, flat) end
	end
	if d <= CFG.SkillRange + 20 then aimNow() else clearSilent() end
	setStatus(string.format("%s  [%dm]", target.plr.Name, math.floor(d)))
end)

-- dùng chiêu: lần lượt từng loại vũ khí đã bật
local lastSkillAt = 0
local function useRound()
	for _, kind in ipairs(KINDS) do
		if not state.on or state.fleeing or not targetValid() or dist2target() > CFG.SkillRange then return end
		if state.use[kind] then
			local tool = equipKind(kind)
			if tool then
				for _, key in ipairs(CFG.Skills[kind] or {}) do
					if not state.on or state.fleeing or not targetValid() or dist2target() > CFG.SkillRange then return end
					if (not hasSkill(tool, key)) or not onCooldown(tool, key) then
						local gap = gapT() - (os.clock() - lastSkillAt)
						if gap > 0 then task.wait(gap) end
						aimNow()
						clearBusy()
						pressKey(key, holdT())
						lastSkillAt = os.clock()
						setStatus(string.format("%s %s → %s", kind, key, target.plr and target.plr.Name or "?"))
					end
				end
				for _ = 1, CFG.M1Count do
					if not state.on or not targetValid() then return end
					aimNow()
					pcall(function() tool:Activate() end)
					task.wait(m1T())
				end
			end
		end
	end
end
local alive = true
task.spawn(function()
	while alive do
		if state.on and not state.fleeing and targetValid() and dist2target() <= CFG.SkillRange then
			pcall(useRound)
			task.wait(state.fast and 0.02 or 0.05)
		else
			task.wait(0.1)
		end
	end
end)

-- ================= GIAO DIỆN =================
local gui = Instance.new("ScreenGui")
gui.Name = "TuanAutoPvP"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 58
gui.Parent = (gethui and gethui()) or lp:WaitForChild("PlayerGui")
guis[#guis + 1] = gui
local C_ON, C_OFF, C_BTN = Color3.fromRGB(30, 130, 80), Color3.fromRGB(150, 50, 50), Color3.fromRGB(52, 58, 76)
local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local panel = mk("Frame", {
	Size = UDim2.fromOffset(190, 226), Position = UDim2.new(0, 10, 0, 44),
	BackgroundColor3 = Color3.fromRGB(22, 24, 32), BackgroundTransparency = 0.1, Active = true,
}, gui)
mk("UICorner", { CornerRadius = UDim.new(0, 8) }, panel)
mk("UIStroke", { Color = Color3.fromRGB(255, 90, 90), Transparency = 0.5 }, panel)
mk("TextLabel", {
	Size = UDim2.new(1, -12, 0, 16), Position = UDim2.fromOffset(6, 3), BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.fromRGB(255, 120, 120),
	TextXAlignment = Enum.TextXAlignment.Left, Text = "AUTO PvP",
}, panel)
local stLbl = mk("TextLabel", {
	Size = UDim2.new(1, -12, 0, 26), Position = UDim2.fromOffset(6, 19), BackgroundTransparency = 1,
	Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Color3.fromRGB(200, 205, 215), TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "TẮT",
}, panel)
setStatus = function(t) stLbl.Text = t end

local function toggleBtn(text, x, y, w, getter, setter)
	local b = mk("TextButton", {
		Size = UDim2.fromOffset(w, 24), Position = UDim2.fromOffset(x, y), TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold, TextSize = 10,
	}, panel)
	mk("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	local function paint()
		b.Text = text .. ": " .. (getter() and "BẬT" or "TẮT")
		b.BackgroundColor3 = getter() and C_ON or C_OFF
	end
	paint()
	b.MouseButton1Click:Connect(function() setter(not getter()) paint() end)
	return b, paint
end
local mainBtn, paintMain
mainBtn, paintMain = toggleBtn("AUTO PvP", 6, 48, 178, function() return state.on end, function(v)
	state.on = v
	if not v then clearSilent() setStatus("TẮT") end
end)
mainBtn.Size = UDim2.fromOffset(178, 28)
mainBtn.TextSize = 12
toggleBtn("Bay tới", 6, 80, 86, function() return state.fly end, function(v) state.fly = v end)
toggleBtn("Melee", 98, 80, 86, function() return state.use.Melee end, function(v) state.use.Melee = v end)
toggleBtn("Fruit", 6, 108, 86, function() return state.use.Fruit end, function(v) state.use.Fruit = v end)
toggleBtn("Sword", 98, 108, 86, function() return state.use.Sword end, function(v) state.use.Sword = v end)
toggleBtn("Gun", 6, 136, 86, function() return state.use.Gun end, function(v) state.use.Gun = v end)
toggleBtn("Bay vòng", 6, 164, 86, function() return state.orbit end, function(v) state.orbit = v end)
toggleBtn("Anti stun", 98, 164, 86, function() return state.anti end, function(v) state.anti = v end)
toggleBtn("Trốn máu thấp", 6, 192, 86, function() return state.flee end, function(v) state.flee = v if not v then state.fleeing = false end end)
toggleBtn("Chiêu nhanh", 98, 192, 86, function() return state.fast end, function(v) state.fast = v end)
local hide = mk("TextButton", {
	Size = UDim2.fromOffset(86, 24), Position = UDim2.fromOffset(98, 136), BackgroundColor3 = C_BTN, TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold, TextSize = 10, Text = "Thu gọn",
}, panel)
mk("UICorner", { CornerRadius = UDim.new(0, 6) }, hide)
hide.MouseButton1Click:Connect(function() panel.Visible = false end)

-- nút nổi: bấm = bật/tắt, giữ kéo = di chuyển; nút nhỏ bên cạnh mở bảng
local function floating(text, x, y, color, onTap)
	local b = mk("TextButton", {
		Size = UDim2.fromOffset(44, 44), Position = UDim2.new(1, x, 0.5, y), BackgroundColor3 = color, BackgroundTransparency = 0.15,
		TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 10, Text = text, ZIndex = 10,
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
local pvpFloat = floating("PvP", -64, -70, C_OFF, function()
	state.on = not state.on
	if not state.on then clearSilent() setStatus("TẮT") end
	paintMain()
end)
floating("MENU", -64, -20, Color3.fromRGB(70, 70, 110), function() panel.Visible = not panel.Visible end)
connect(RunService.Heartbeat, function()
	pvpFloat.BackgroundColor3 = state.on and C_ON or C_OFF
end)

-- kéo bảng
do
	local dragging, startIn, startPos
	panel.InputBegan:Connect(function(i)
		if (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) and i.Position.Y - panel.AbsolutePosition.Y < 24 then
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

genv.__TUAN_PVP_CLEAN = function()
	alive = false
	state.on = false
	clearSilent()
	pcall(function() RunService:UnbindFromRenderStep("TUAN_PvPPost") end)
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	for _, g in ipairs(guis) do pcall(function() g:Destroy() end) end
end
