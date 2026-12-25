
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lp = Players.LocalPlayer
local genv = (type(getgenv) == "function" and getgenv()) or {}


if genv.__TUAN_CLEAN then pcall(genv.__TUAN_CLEAN) end
local conns, guis = {}, {}
local function connect(sig, fn) local c = sig:Connect(fn) conns[#conns + 1] = c return c end
genv.__TUAN_CLEAN = function()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	for _, g in ipairs(guis) do pcall(function() g:Destroy() end) end
	pcall(function() RunService:UnbindFromRenderStep("TUAN_CamLock") end)
	genv.__TUAN_SA_ACTIVE = false
	pcall(function() RunService:UnbindFromRenderStep("TUAN_SilentPost") end)
	if genv.__TUAN_SILENT then genv.__TUAN_SILENT.Active = false end
	if genv.__TUAN_FLASH_STOP then pcall(genv.__TUAN_FLASH_STOP) end
end


local CFG = {
	
	Aimbot = true,
	Fov = 1200, MaxDist = 700, HitHead = true,
	HitCD = 0.10, SkipSafe = true, AutoV4 = false, FruitEsp = false, FruitNotify = true, AutoFruit = false, AutoFruitSpeed = 300, TargetMobs = true, TargetPlayers = true, TeamCheck = true, WallCheck = false,
	
	Speed = false, SpeedValue = 60, Jump = false, JumpPower = 100,
	WaterWalk = false,
	LockLine = true, Box = true, Line = true, Health = true, NameInfo = true, EspTeam = false, EspRange = 2000,
	FixLag = false,

	FlashAttack = false, FlashDist = 120, FlashPlayers = true, FlashMobs = true, FlashRate = 100,
}


local parentGui = (gethui and gethui()) or game:GetService("CoreGui")
for _, n in ipairs({ "TuanMenu", "TuanEsp" }) do
	pcall(function() if parentGui:FindFirstChild(n) then parentGui[n]:Destroy() end end)
end

local espGui = Instance.new("ScreenGui")
espGui.Name = "ESP"
espGui.IgnoreGuiInset = true
espGui.ResetOnSpawn = false
espGui.DisplayOrder = 5
espGui.Parent = parentGui
guis[#guis + 1] = espGui

local gui = Instance.new("ScreenGui")
gui.Name = "TUAN MOD GAME"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Parent = parentGui
guis[#guis + 1] = gui

--================= MENU =================--
local ACCENT = Color3.fromRGB(160, 90, 255)
local BG = Color3.fromRGB(14, 12, 24)
local PANEL = Color3.fromRGB(26, 22, 44)
local BTN_OFF = Color3.fromRGB(40, 36, 62)
local BTN_ON = Color3.fromRGB(70, 50, 150)
local W, H = 470, 260

local frame = Instance.new("Frame", gui)
frame.Size = UDim2.fromOffset(W, H)
frame.Position = UDim2.new(0.03, 0, 0.14, 0)
frame.BackgroundColor3 = BG
frame.BorderSizePixel = 0
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)
do
	local st = Instance.new("UIStroke", frame)
	st.Color = ACCENT
	st.Thickness = 1.5
	st.Transparency = 0.2
end

local LOGO_B64 = [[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]]

local function b64decode(data)
	local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local lookup = {}
	for i = 1, 64 do lookup[chars:sub(i, i)] = i - 1 end
	data = data:gsub("[^%w%+/=]", "")
	local out = {}
	for i = 1, #data, 4 do
		local a = lookup[data:sub(i, i)]
		local b = lookup[data:sub(i + 1, i + 1)]
		local c = lookup[data:sub(i + 2, i + 2)]
		local d = lookup[data:sub(i + 3, i + 3)]
		local n = a * 262144 + b * 4096 + (c or 0) * 64 + (d or 0)
		out[#out + 1] = string.char(math.floor(n / 65536) % 256)
		if c then out[#out + 1] = string.char(math.floor(n / 256) % 256) end
		if d then out[#out + 1] = string.char(n % 256) end
	end
	return table.concat(out)
end

local bgImage = Instance.new("ImageLabel", frame)
bgImage.Size = UDim2.fromScale(1, 1)
bgImage.BackgroundTransparency = 1
bgImage.ImageTransparency = 0.45
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.ZIndex = 0
Instance.new("UICorner", bgImage).CornerRadius = UDim.new(0, 12)
task.spawn(function()
	if not (writefile and getcustomasset) then return end
	pcall(function()
		writefile("tuan_pvp_logo.jpg", b64decode(LOGO_B64))
		bgImage.Image = getcustomasset("tuan_pvp_logo.jpg")
	end)
end)

-- thanh tiêu đề + avatar
local bar = Instance.new("Frame", frame)
bar.Size = UDim2.new(1, 0, 0, 34)
bar.BackgroundColor3 = PANEL
bar.BackgroundTransparency = 0.25
bar.BorderSizePixel = 0
Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 12)

local THUMB = "rbxthumb://type=AvatarHeadShot&id=" .. lp.UserId .. "&w=150&h=150"
local avatar = Instance.new("ImageLabel", bar)
avatar.Size = UDim2.fromOffset(26, 26)
avatar.Position = UDim2.fromOffset(8, 4)
avatar.BackgroundColor3 = BTN_OFF
avatar.BorderSizePixel = 0
avatar.Image = THUMB
Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)
do
	local st = Instance.new("UIStroke", avatar)
	st.Color = ACCENT
	st.Thickness = 1.5
end

local title = Instance.new("TextLabel", bar)
title.Size = UDim2.new(1, -90, 1, 0)
title.Position = UDim2.fromOffset(42, 0)
title.BackgroundTransparency = 1
title.Text = "TUAN MOD GAME •  " .. lp.DisplayName
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextTruncate = Enum.TextTruncate.AtEnd

local mini = Instance.new("TextButton", bar)
mini.Size = UDim2.fromOffset(28, 22)
mini.Position = UDim2.new(1, -34, 0, 6)
mini.Text = "-"
mini.BackgroundColor3 = BTN_OFF
mini.TextColor3 = Color3.new(1, 1, 1)
mini.Font = Enum.Font.GothamBold
mini.TextSize = 16
Instance.new("UICorner", mini)


local toggleBtn = Instance.new("ImageButton", gui)
toggleBtn.Size = UDim2.fromOffset(46, 46)
toggleBtn.Position = UDim2.new(0, 12, 0.5, -23)
toggleBtn.BackgroundColor3 = BTN_OFF
toggleBtn.Image = THUMB
toggleBtn.AutoButtonColor = false
toggleBtn.ZIndex = 20
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(1, 0)
do
	local st = Instance.new("UIStroke", toggleBtn)
	st.Color = ACCENT
	st.Thickness = 2
end
do
	local dragging, moved, startPos, startInput = false, false, nil, nil
	toggleBtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, moved, startPos, startInput = true, false, toggleBtn.Position, i.Position
		end
	end)
	connect(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - startInput
			if d.Magnitude > 6 then moved = true end
			if moved then
				toggleBtn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end
	end)
	connect(UIS.InputEnded, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			if not moved then frame.Visible = not frame.Visible end
		end
	end)
end


local sidebar = Instance.new("Frame", frame)
sidebar.Position = UDim2.fromOffset(8, 42)
sidebar.Size = UDim2.new(0, 96, 1, -50)
sidebar.BackgroundColor3 = PANEL
sidebar.BackgroundTransparency = 0.35
sidebar.BorderSizePixel = 0
Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 8)
do
	local l = Instance.new("UIListLayout", sidebar)
	l.Padding = UDim.new(0, 6)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	Instance.new("UIPadding", sidebar).PaddingTop = UDim.new(0, 8)
end

local body = Instance.new("Frame", frame)
body.Position = UDim2.fromOffset(112, 42)
body.Size = UDim2.new(1, -120, 1, -50)
body.BackgroundTransparency = 1

local pageLayouts = {}
local function makePage()
	local p = Instance.new("ScrollingFrame", body)
	p.Size = UDim2.new(1, 0, 1, -38)
	p.BackgroundTransparency = 1
	p.BorderSizePixel = 0
	p.ScrollBarThickness = 6
	p.ScrollBarImageColor3 = ACCENT
	p.VerticalScrollBarInset = Enum.ScrollBarInset.Always
	p.ScrollingDirection = Enum.ScrollingDirection.Y
	p.AutomaticCanvasSize = Enum.AutomaticSize.None
	p.CanvasSize = UDim2.new(0, 0, 0, 0)
	local g = Instance.new("UIGridLayout", p)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.CellPadding = UDim2.fromOffset(6, 6)
	g.CellSize = UDim2.new(0.5, -9, 0, 40)
	pageLayouts[p] = g
	local function refresh() p.CanvasSize = UDim2.fromOffset(0, g.AbsoluteContentSize.Y + 8) end
	g:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(refresh)
	refresh()
	return p
end

local pageAim, pageEsp, pageMove, pageFlash = makePage(), makePage(), makePage(), makePage()
pageEsp.Visible = false
pageMove.Visible = false
pageFlash.Visible = false
local list = pageAim

local tabs = {}
local function selectPage(page)
	for _, t in ipairs(tabs) do
		local on = t.page == page
		t.page.Visible = on
		t.btn.BackgroundColor3 = on and ACCENT or BTN_OFF
	end
	task.defer(function()
		local g = pageLayouts[page]
		if g then page.CanvasSize = UDim2.fromOffset(0, g.AbsoluteContentSize.Y + 8) end
	end)
end
local function makeTab(text, page)
	local b = Instance.new("TextButton", sidebar)
	b.Size = UDim2.new(1, -12, 0, 34)
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = BTN_OFF
	Instance.new("UICorner", b)
	tabs[#tabs + 1] = { btn = b, page = page }
	b.MouseButton1Click:Connect(function() selectPage(page) end)
end
makeTab("Aim", pageAim)
makeTab("ESP", pageEsp)
makeTab("Di chuyển", pageMove)
makeTab("Flash", pageFlash)
selectPage(pageAim)

local minimized = false
mini.MouseButton1Click:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	sidebar.Visible = not minimized
	frame.Size = minimized and UDim2.fromOffset(W, 34) or UDim2.fromOffset(W, H)
	mini.Text = minimized and "+" or "-"
end)


do
	local dragging, startPos, startInput
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, startPos, startInput = true, frame.Position, i.Position
		end
	end)
	connect(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - startInput
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	connect(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end)
end

local order = 0
local function addToggle(name, key)
	order += 1
	local b = Instance.new("TextButton", list)
	b.LayoutOrder = order
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.Gotham
	b.TextSize = 12
	b.TextWrapped = true
	b.TextXAlignment = Enum.TextXAlignment.Left
	b.Text = name
	b.BackgroundTransparency = 0.15
	Instance.new("UICorner", b)
	local pad = Instance.new("UIPadding", b)
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 22)
	local dot = Instance.new("Frame", b)
	dot.Size = UDim2.fromOffset(10, 10)
	dot.AnchorPoint = Vector2.new(1, 0.5)
	dot.Position = UDim2.new(1, 8, 0.5, 0)
	Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
	local function paint()
		b.BackgroundColor3 = CFG[key] and BTN_ON or BTN_OFF
		dot.BackgroundColor3 = CFG[key] and Color3.fromRGB(110, 255, 170) or Color3.fromRGB(120, 120, 135)
	end
	paint()
	b.MouseButton1Click:Connect(function() CFG[key] = not CFG[key] paint() end)
end


local function addSlider(label, key, minV, maxV, step)
	order += 1
	local pg = list
	local row = Instance.new("Frame", list)
	row.LayoutOrder = order
	row.BackgroundColor3 = BTN_OFF
	row.BackgroundTransparency = 0.15
	Instance.new("UICorner", row)

	local lbl = Instance.new("TextLabel", row)
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.new(1, -12, 0, 16)
	lbl.Position = UDim2.fromOffset(8, 3)
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 12
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextXAlignment = Enum.TextXAlignment.Left

	local track = Instance.new("Frame", row)
	track.Position = UDim2.new(0, 12, 1, -13)
	track.Size = UDim2.new(1, -24, 0, 6)
	track.BackgroundColor3 = PANEL
	track.BorderSizePixel = 0
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame", track)
	fill.BackgroundColor3 = ACCENT
	fill.BorderSizePixel = 0
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	local knob = Instance.new("Frame", track)
	knob.Size = UDim2.fromOffset(14, 14)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.BorderSizePixel = 0
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local function refresh()
		local rel = (CFG[key] - minV) / (maxV - minV)
		fill.Size = UDim2.new(rel, 0, 1, 0)
		knob.Position = UDim2.new(rel, 0, 0.5, 0)
		lbl.Text = label .. ": " .. tostring(CFG[key])
	end
	refresh()

	local function setFromX(x)
		local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local v = minV + rel * (maxV - minV)
		v = math.floor(v / step + 0.5) * step
		CFG[key] = math.clamp(math.floor(v * 100 + 0.5) / 100, minV, maxV)
		refresh()
	end

	local hit = Instance.new("TextButton", row)
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Position = UDim2.new(0, 4, 1, -28)
	hit.Size = UDim2.new(1, -8, 0, 28)
	local dragging = false
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			pg.ScrollingEnabled = false
			setFromX(i.Position.X)
		end
	end)
	connect(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			setFromX(i.Position.X)
		end
	end)
	connect(UIS.InputEnded, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			pg.ScrollingEnabled = true
		end
	end)
end


local dbgLabel = Instance.new("TextLabel", body)
dbgLabel.Position = UDim2.new(0, 0, 1, -34)
dbgLabel.Size = UDim2.new(1, 0, 0, 34)
dbgLabel.BackgroundColor3 = PANEL
dbgLabel.BackgroundTransparency = 0.25
dbgLabel.TextColor3 = Color3.fromRGB(215, 205, 255)
dbgLabel.Font = Enum.Font.Code
dbgLabel.TextSize = 11
dbgLabel.TextWrapped = true
dbgLabel.TextXAlignment = Enum.TextXAlignment.Left
dbgLabel.TextYAlignment = Enum.TextYAlignment.Top
dbgLabel.Text = ""
Instance.new("UICorner", dbgLabel)
do
	local pd = Instance.new("UIPadding", dbgLabel)
	pd.PaddingLeft = UDim.new(0, 8)
	pd.PaddingTop = UDim.new(0, 3)
end


local cachedPing, lastPingAt = 0.06, 0
local function pingSec()
	local now = os.clock()
	if now - lastPingAt < 0.5 then return cachedPing end
	lastPingAt = now
	local ok, ms = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	cachedPing = (ok and type(ms) == "number" and ms > 0) and math.clamp(ms / 1000, 0.03, 0.16) or 0.06
	return cachedPing
end

local function validChar(model)
	if not model or not model.Parent then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not hum or not root or not root:IsA("BasePart") or hum.Health <= 0 then return false end
	return true, hum, root
end


local function isTeammate(plr)
	local okAlly, ally = pcall(function()
		return lp:HasTag("Ally" .. plr.Name) and plr:HasTag("Ally" .. lp.Name)
	end)
	if okAlly and ally then return true end
	local t1 = lp.Team and lp.Team.Name or nil
	local t2 = plr.Team and plr.Team.Name or nil
	if t1 == "Pirates" or t1 == "Marines" or t2 == "Pirates" or t2 == "Marines" then
		return t1 == "Marines" and t2 == "Marines"
	end
	if lp.Neutral or plr.Neutral then return false end
	if lp.Team ~= nil and plr.Team ~= nil and lp.Team == plr.Team then return true end
	return false
end

local function screenCenter(cam)
	if UIS.TouchEnabled and not UIS.MouseEnabled then
		local vp = cam.ViewportSize
		return Vector2.new(vp.X / 2, vp.Y / 2)
	end
	return UIS:GetMouseLocation()
end


local esp = {}

-- Danh sách người chơi khác (không tính bản thân), cập nhật khi có người vào/ra thay vì dò lại mỗi khung hình
local otherPlayers = {}
local function addOtherPlayer(plr) if plr ~= lp then otherPlayers[plr] = true end end
local function removeOtherPlayer(plr) otherPlayers[plr] = nil end
for _, plr in ipairs(Players:GetPlayers()) do addOtherPlayer(plr) end
connect(Players.PlayerAdded, addOtherPlayer)
connect(Players.PlayerRemoving, removeOtherPlayer)

local function newEsp()
	local o = {}
	o.box = Instance.new("Frame", espGui)
	o.box.BackgroundTransparency = 1
	o.box.BorderSizePixel = 0
	o.boxStroke = Instance.new("UIStroke", o.box)
	o.boxStroke.Thickness = 1.5

	o.line = Instance.new("Frame", espGui)
	o.line.AnchorPoint = Vector2.new(0.5, 0.5)
	o.line.BorderSizePixel = 0

	o.hpBack = Instance.new("Frame", espGui)
	o.hpBack.BackgroundColor3 = Color3.new(0, 0, 0)
	o.hpBack.BackgroundTransparency = 0.35
	o.hpBack.BorderSizePixel = 0
	o.hpFill = Instance.new("Frame", o.hpBack)
	o.hpFill.AnchorPoint = Vector2.new(0, 1)
	o.hpFill.Position = UDim2.fromScale(0, 1)
	o.hpFill.BorderSizePixel = 0
	o.hpText = Instance.new("TextLabel", espGui)
	o.hpText.BackgroundTransparency = 1
	o.hpText.Font = Enum.Font.GothamBold
	o.hpText.TextSize = 10
	o.hpText.TextColor3 = Color3.new(1, 1, 1)
	o.hpText.TextStrokeTransparency = 0.3
	o.hpText.AnchorPoint = Vector2.new(0.5, 0)
	o.hpText.Size = UDim2.fromOffset(80, 12)

	o.name = Instance.new("TextLabel", espGui)
	o.name.AnchorPoint = Vector2.new(0.5, 1)
	o.name.Size = UDim2.fromOffset(170, 14)
	o.name.BackgroundTransparency = 1
	o.name.Font = Enum.Font.GothamBold
	o.name.TextSize = 12
	o.name.TextStrokeTransparency = 0.3
	return o
end

local function hideEsp(o)
	o.box.Visible = false
	o.line.Visible = false
	o.hpBack.Visible = false
	o.hpText.Visible = false
	o.name.Visible = false
end

local function removeEsp(plr)
	local o = esp[plr]
	if not o then return end
	for _, k in ipairs({ "box", "line", "hpBack", "hpText", "name" }) do pcall(function() o[k]:Destroy() end) end
	esp[plr] = nil
end
connect(Players.PlayerRemoving, removeEsp)


local Mouse = lp:GetMouse()
local unpackFn = unpack or table.unpack
local targetModel, targetPart, targetLabel
local internalCall = false

-- Tránh bẻ nhầm raycast của chính Roblox (camera module tự bắn tia để né tường),
-- không thì camera bị giật mỗi khi lại gần mục tiêu. Bỏ qua nếu script gọi raycast
-- là script hệ thống của Roblox (CameraModule/ControlModule/PlayerModule/...).
local function callerIsRobloxCamera()
	for lvl = 2, 5 do
		local ok, src = pcall(debug.info, lvl, "s")
		if not ok or not src then break end
		if src:find("CameraModule") or src:find("PlayerScriptsLoader") or src:find("PlayerModule")
			or src:find("ControlModule") or src:find("BaseCamera") or src:find("Poppercam")
			or src:find("ZoomController") or src:find("VehicleCamera") or src:find("LegacyCamera") then
			return true
		end
	end
	return false
end

local function myCharF() return lp.Character end
local function myRootF()
	local c = lp.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function validPart(m)
	if not m or not m.Parent then return nil end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	local p = m:FindFirstChild(CFG.HitHead and "Head" or "HumanoidRootPart") or m:FindFirstChild("HumanoidRootPart")
	if not p then return nil end
	return p
end

local function screenPos(cam, world)
	local sp, onScreen = cam:WorldToViewportPoint(world)
	if not onScreen or sp.Z <= 0 then return nil end
	return Vector2.new(sp.X, sp.Y)
end

local function visible(pos, originPos)
	if not CFG.WallCheck then return true end
	local ok, clear = pcall(function()
		internalCall = true
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local filter = {}
		local c = myCharF()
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

-- ---------- BỎ QUA NGƯỜI TRONG VÙNG AN TOÀN / TẮT PvP ----------
-- 1) Bản thân đang ở vùng an toàn (HUD hiện "Vùng An Toàn - Đã tắt PvP") -> không nhắm người chơi nào (đánh cũng vô ích)
-- 2) Mục tiêu có khiên ForceField (vừa hồi sinh / đang được bảo vệ) -> bỏ qua
-- 3) Mục tiêu đứng trong một part của thư mục SafeZones (nếu game có) -> bỏ qua
-- Mọi phép dò đều bọc pcall và lưu tạm, nên nếu game đổi tên thì chỉ là không bắt được chứ không lỗi/lag.
local safeCache = { t = 0, selfOff = false, zones = {}, hud = nil, zt = 0 }
local function findPvpHud()
	local pg = lp:FindFirstChild("PlayerGui")
	local main = pg and pg:FindFirstChild("Main")
	if not main then return nil end
	for _, n in ipairs({ "PvpDisabled", "SafeZone", "PVPDisabled", "SafeZoneLabel" }) do
		local f = main:FindFirstChild(n, true)
		if f and (f:IsA("GuiObject")) then return f end
	end
	return nil
end
local function hudShowsSafe(f)
	if not f or not f.Parent then return false end
	if not f.Visible then return false end
	local p = f.Parent
	while p and p:IsA("GuiObject") do
		if not p.Visible then return false end
		p = p.Parent
	end
	return true
end
local function selfInSafeZone()
	local now = os.clock()
	if now - safeCache.t < 0.3 then return safeCache.selfOff end
	safeCache.t = now
	local off = false
	pcall(function()
		if not safeCache.hud or not safeCache.hud.Parent then safeCache.hud = findPvpHud() end
		off = hudShowsSafe(safeCache.hud)
	end)
	safeCache.selfOff = off
	return off
end
local function refreshZones()
	local now = os.clock()
	if now - safeCache.zt < 5 then return end
	safeCache.zt = now
	local zones = {}
	pcall(function()
		local wo = Workspace:FindFirstChild("_WorldOrigin")
		local sz = wo and wo:FindFirstChild("SafeZones")
		if sz then
			for _, p in ipairs(sz:GetDescendants()) do
				if p:IsA("BasePart") then zones[#zones + 1] = p end
			end
		end
	end)
	safeCache.zones = zones
end
local function playerImmune(plr)
	local char = plr.Character
	if not char then return true end
	if char:FindFirstChildOfClass("ForceField") then return true end
	local root = char:FindFirstChild("HumanoidRootPart")
	if root then
		refreshZones()
		for _, z in ipairs(safeCache.zones) do
			if z.Parent then
				local lpnt = z.CFrame:PointToObjectSpace(root.Position)
				local h = z.Size * 0.5
				if math.abs(lpnt.X) <= h.X and math.abs(lpnt.Y) <= h.Y and math.abs(lpnt.Z) <= h.Z then return true end
			end
		end
	end
	return false
end

local function pickTarget()
	local cam = Workspace.CurrentCamera
	local root = myRootF()
	if not root or not cam then
		targetModel, targetPart, targetLabel = nil, nil, nil
		return
	end
	local myPos = root.Position
	local originP = cam.CFrame.Position
	local center = cam.ViewportSize * 0.5
	local radius = CFG.Fov * 0.5
	local best, bestDist, bestPart = nil, math.huge, nil

	local function consider(model)
		local part = validPart(model)
		if not part then return end
		local d = (part.Position - myPos).Magnitude
		if d > CFG.MaxDist or d >= bestDist then return end
		local sp = screenPos(cam, part.Position)
		if not sp then return end
		if (sp - center).Magnitude > radius then return end
		if not visible(part.Position, originP) then return end
		best, bestDist, bestPart = model, d, part
	end

	if CFG.TargetMobs then
		for _, name in ipairs({ "Enemies", "Bosses" }) do
			local f = Workspace:FindFirstChild(name)
			if f then
				for _, m in ipairs(f:GetChildren()) do
					if m:IsA("Model") then consider(m) end
				end
			end
		end
	end
	if CFG.TargetPlayers and not (CFG.SkipSafe and selfInSafeZone()) then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= lp and plr.Character then
				if not (CFG.TeamCheck and isTeammate(plr)) and not (CFG.SkipSafe and playerImmune(plr)) then consider(plr.Character) end
			end
		end
	end

	targetModel, targetPart = best, bestPart
	targetLabel = best and string.format("%s  [%dm]", best.Name, math.floor(bestDist)) or nil
end


local function aimPos()
	if targetPart and targetPart.Parent then
		return targetPart.Position
	end
	return nil
end


genv.__TUAN_SA_NC = function(oldFn, self, ...)
	local method = getnamecallmethod and getnamecallmethod() or ""
	if (method == "Raycast" or method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList"
		or method == "FindPartOnRayWithWhitelist") and CFG.Aimbot and not internalCall and not callerIsRobloxCamera() then
		local tp = aimPos()
		local cam = Workspace.CurrentCamera
		if tp and cam then
			local origin = cam.CFrame.Position
			-- CHỈ bẻ tia "ngắm chuột": bắn dài (>= 300 studs) và xuất phát từ camera.
			-- Các tia ngắn của game (dò mặt đất / tường khi LƯỚT, nhảy, di chuyển...) phải để nguyên,
			-- không thì cú lướt bị bẻ hướng về mục tiêu và nhân vật đứng yên một chỗ.
			local a1, a2 = ...
			local ro, rd
			if method == "Raycast" then
				ro, rd = a1, a2
			elseif typeof(a1) == "Ray" then
				ro, rd = a1.Origin, a1.Direction
			end
			local isAimRay = typeof(ro) == "Vector3" and typeof(rd) == "Vector3"
				and rd.Magnitude >= 300 and (ro - origin).Magnitude <= 15
			if not isAimRay then
				-- tia thường của game: không đụng tới
			elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList"
				or method == "FindPartOnRayWithWhitelist" then
				local args = { ... }
				args[1] = Ray.new(origin, (tp - origin).Unit * 2000)
				if setnamecallmethod then setnamecallmethod(method) end
				return oldFn(self, unpackFn(args))
			elseif method == "Raycast" then
				local _, _, params = ...
				if setnamecallmethod then setnamecallmethod(method) end
				return oldFn(self, origin, (tp - origin).Unit * 2000, params)
			end
		end
	end
	if setnamecallmethod and method ~= "" then setnamecallmethod(method) end
	return oldFn(self, ...)
end

genv.__TUAN_SA_IDX = function(oldFn, self, key)
	if CFG.Aimbot and not internalCall and rawequal(self, Mouse) then
		local tp = aimPos()
		local cam = Workspace.CurrentCamera
		if tp and cam then
			if key == "Hit" then
				return CFrame.lookAt(cam.CFrame.Position, tp)
			elseif key == "Target" then
				return targetPart
			elseif key == "UnitRay" then
				local o = cam.CFrame.Position
				return Ray.new(o, (tp - o).Unit * 2000)
			end
		end
	end
	return oldFn(self, key)
end

if not genv.__TUAN_SA_HOOKED and type(hookmetamethod) == "function" then
	local ok1, old1 = pcall(hookmetamethod, game, "__namecall", (newcclosure or function(f) return f end)(function(self, ...)
		-- đường nhanh: không có mục tiêu thì chuyển thẳng cho hàm gốc, không tốn gì thêm
		if genv.__TUAN_SA_ACTIVE and rawequal(self, Workspace) then
			local h = genv.__TUAN_SA_NC
			if h then return h(genv.__TUAN_SA_NC_REF, self, ...) end
		end
		return genv.__TUAN_SA_NC_REF(self, ...)
	end))
	if ok1 then genv.__TUAN_SA_NC_REF = old1 end
	local ok2, old2 = pcall(hookmetamethod, game, "__index", (newcclosure or function(f) return f end)(function(self, key)
		if genv.__TUAN_SA_ACTIVE and (key == "Hit" or key == "Target" or key == "UnitRay") and rawequal(self, Mouse) then
			local h = genv.__TUAN_SA_IDX
			if h then return h(genv.__TUAN_SA_IDX_REF, self, key) end
		end
		return genv.__TUAN_SA_IDX_REF(self, key)
	end))
	if ok2 then genv.__TUAN_SA_IDX_REF = old2 end
	genv.__TUAN_SA_HOOKED = ok1 and ok2
	genv.__TUAN_SA_NC_OK, genv.__TUAN_SA_IDX_OK = ok1, ok2
end
local hookStatus = "__namecall:" .. (genv.__TUAN_SA_NC_OK and "OK" or "không") .. " __index:" .. (genv.__TUAN_SA_IDX_OK and "OK" or "không")
dbgLabel.Text = hookStatus

--================= FLASH ATTACK (ghép từ Flash attack.txt, đã sửa lỗi) =================--
-- Cơ chế: bắn thẳng remote đánh của game (RE/RegisterAttack + RE/RegisterHit) với toàn bộ
-- mục tiêu trong tầm, nên đánh được nhiều mục tiêu cùng lúc và không phụ thuộc tốc độ tay.
-- Nếu game không có 2 remote đó (hoặc executor chặn) thì tự lùi về bấm Tool:Activate().
local Flash = {
	active = false,
	conn = nil,
	lastRun = 0,
	remotes = nil,
	remoteTried = false,
	hits = 0,
	status = "chưa chạy",
}

local function flashRemotes()
	if Flash.remotes then return Flash.remotes end
	if Flash.remoteTried then return nil end
	Flash.remoteTried = true
	local ok, res = pcall(function()
		local modules = ReplicatedStorage:FindFirstChild("Modules")
		local net = modules and modules:FindFirstChild("Net")
		if not net then return nil end
		local ra = net:FindFirstChild("RE/RegisterAttack") or net:WaitForChild("RE/RegisterAttack", 4)
		local rh = net:FindFirstChild("RE/RegisterHit") or net:WaitForChild("RE/RegisterHit", 4)
		if ra and rh then return { attack = ra, hit = rh } end
		return nil
	end)
	if ok and res then
		Flash.remotes = res
		Flash.status = "remote OK"
	else
		Flash.status = "không thấy remote → dùng click"
	end
	return Flash.remotes
end

local function flashScan(dist)
	local root = myRootF()
	if not root then return {} end
	local pos = root.Position
	local out, seen = {}, {}
	local function addFolder(folder)
		if not folder then return end
		for _, m in ipairs(folder:GetChildren()) do
			if not seen[m] and m:IsA("Model") then
				local hum = m:FindFirstChildOfClass("Humanoid")
				local hrp = m:FindFirstChild("HumanoidRootPart")
				if hum and hum.Health > 0 and hrp and (hrp.Position - pos).Magnitude <= dist then
					seen[m] = true
					out[#out + 1] = m
				end
			end
		end
	end
	if CFG.FlashMobs then
		for _, n in ipairs({ "Enemies", "Bosses" }) do addFolder(Workspace:FindFirstChild(n)) end
	end
	if CFG.FlashPlayers then
		for _, n in ipairs({ "Characters", "Players" }) do addFolder(Workspace:FindFirstChild(n)) end
		for _, plr in ipairs(Players:GetPlayers()) do
			local ch = plr.Character
			if plr ~= lp and ch and not seen[ch] then
				local hum = ch:FindFirstChildOfClass("Humanoid")
				local hrp = ch:FindFirstChild("HumanoidRootPart")
				if hum and hum.Health > 0 and hrp and (hrp.Position - pos).Magnitude <= dist then
					if not (CFG.TeamCheck and isTeammate(plr)) and not (CFG.SkipSafe and (selfInSafeZone() or playerImmune(plr))) then
						seen[ch] = true
						out[#out + 1] = ch
					end
				end
			end
		end
	end
	return out
end

local function flashFire(targets)
	local parts = {}
	for _, m in ipairs(targets) do
		local hrp = m:FindFirstChild("HumanoidRootPart")
		if hrp then parts[#parts + 1] = { m, hrp } end
	end
	if #parts == 0 then return 0 end
	local rem = flashRemotes()
	if rem then
		pcall(function() rem.attack:FireServer(-math.huge) end)
		local head = parts[1][1]:FindFirstChild("Head") or parts[1][2]
		pcall(function() rem.hit:FireServer(head, parts) end)
		return #parts
	end
	local tool = myCharF() and myCharF():FindFirstChildOfClass("Tool")
	if tool then pcall(function() tool:Activate() end) end
	return #parts
end

local flashConn = nil
local function flashStop()
	if flashConn then
		pcall(function() flashConn:Disconnect() end)
		flashConn = nil
	end
	Flash.active = false
	Flash.status = "đã tắt"
end

local function flashStart()
	if Flash.active then return end
	Flash.active = true
	Flash.lastRun = 0
	flashRemotes()
	flashConn = RunService.Heartbeat:Connect(function()
		if not CFG.FlashAttack then return end
		local now = os.clock()
		local cd = math.clamp((CFG.FlashRate or 100) / 1000, 0.02, 1)
		if now - Flash.lastRun < cd then return end
		Flash.lastRun = now
		local targets = flashScan(CFG.FlashDist or 120)
		if #targets > 0 then
			Flash.hits = Flash.hits + flashFire(targets)
		end
		local tool = myCharF() and myCharF():FindFirstChildOfClass("Tool")
		dbgLabel.Text = hookStatus .. "  |  FLASH: ON " .. tostring(#targets) .. " mục tiêu"
			.. (tool and (" • " .. tool.Name) or " • chưa cầm vũ khí")
	end)
end

genv.__TUAN_FLASH_STOP = flashStop

-- đồng bộ nút bật/tắt trong menu với module flash
task.spawn(function()
	while true do
		task.wait(0.25)
		if CFG.FlashAttack and not Flash.active then
			flashStart()
		elseif not CFG.FlashAttack and Flash.active then
			flashStop()
			dbgLabel.Text = hookStatus .. "  |  FLASH: OFF"
		end
	end
end)

-- ---------- VÒNG FOV ----------
if genv.__TUAN_CIRCLE then pcall(function() genv.__TUAN_CIRCLE:Remove() end) genv.__TUAN_CIRCLE = nil end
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
genv.__TUAN_CIRCLE = circle

-- dây đỏ nối từ mình tới mục tiêu đang bị ghim
local lockLine = Instance.new("Frame", espGui)
lockLine.Name = "LockLine"
lockLine.AnchorPoint = Vector2.new(0.5, 0.5)
lockLine.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
lockLine.BorderSizePixel = 0
lockLine.ZIndex = 5
lockLine.Visible = false

local function drawLine(frameObj, from, to, thick)
	local d = to - from
	frameObj.Size = UDim2.fromOffset(d.Magnitude, thick)
	frameObj.Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2)
	frameObj.Rotation = math.deg(math.atan2(d.Y, d.X))
end

--================= VÒNG LẶP CHÍNH =================--
local ENEMY, TEAM = Color3.fromRGB(255, 70, 90), Color3.fromRGB(90, 255, 150)
local lastSearch, nextStatus = 0, 0

connect(RunService.RenderStepped, function()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local now = os.clock()
	local myChar = lp.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")

	---------------- ESP (đã tối ưu) ----------------
	local anyEsp = CFG.Box or CFG.Line or CFG.Health or CFG.NameInfo
	if anyEsp or next(esp) ~= nil then -- bỏ hẳn vòng lặp khi ESP đang tắt và không còn gì phải ẩn
		for plr in pairs(otherPlayers) do
			local o = esp[plr]
			local ok, hum, root = validChar(plr.Character)
			local team = isTeammate(plr)
			local dist = (ok and myRoot) and (root.Position - myRoot.Position).Magnitude or 0
			if anyEsp and ok and (not team or CFG.EspTeam) and dist <= CFG.EspRange then
				local pos, on = cam:WorldToViewportPoint(root.Position)
				if on and pos.Z > 0 then
					if not o then o = newEsp() esp[plr] = o end
					local color = team and TEAM or ENEMY
					local top = cam:WorldToViewportPoint(root.Position + Vector3.new(0, 3, 0))
					-- chỉ bắn lại tia dưới chân ~7 lần/giây để tính chiều cao khung, đỡ tốn hơn bắn mỗi khung hình
					if not o.hT or now - o.hT > 0.15 then
						local bottom = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3.2, 0))
						o.h = math.max(math.abs(bottom.Y - top.Y), 8)
						o.bottomY = bottom.Y
						o.hT = now
					end
					local h = o.h
					local w = h * 0.55
					local left = pos.X - w / 2

					o.box.Visible = CFG.Box
					if CFG.Box then
						o.boxStroke.Color = color
						o.box.Position = UDim2.fromOffset(left, top.Y)
						o.box.Size = UDim2.fromOffset(w, h)
					end

					o.line.Visible = CFG.Line
					if CFG.Line then
						o.line.BackgroundColor3 = color
						drawLine(o.line, Vector2.new(vp.X / 2, vp.Y), Vector2.new(pos.X, o.bottomY), 1.5)
					end

					local hpOn = CFG.Health
					o.hpBack.Visible = hpOn
					o.hpText.Visible = hpOn
					if hpOn then
						o.hpBack.Position = UDim2.fromOffset(left - 6, top.Y)
						o.hpBack.Size = UDim2.fromOffset(3, h)
						o.hpText.Position = UDim2.fromOffset(pos.X, top.Y + h + 2)
					end

					o.name.Visible = CFG.NameInfo
					if CFG.NameInfo then
						o.name.TextColor3 = color
						o.name.Position = UDim2.fromOffset(pos.X, top.Y - 2)
					end

					-- Số máu và chữ tên/khoảng cách chỉ cập nhật ~10 lần/giây: đỡ tốn hơn dựng lại text mỗi khung hình
					if not o.txtT or now - o.txtT > 0.1 then
						if hpOn then
							local mx = math.max(hum.MaxHealth, 1)
							local ratio = math.clamp(hum.Health / mx, 0, 1)
							o.hpFill.Size = UDim2.fromScale(1, ratio)
							o.hpFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(70, 255, 110), ratio)
							o.hpText.Text = math.floor(hum.Health) .. "/" .. math.floor(mx)
						end
						if CFG.NameInfo then
							o.name.Text = plr.DisplayName .. " [" .. math.floor(dist) .. "m]"
						end
						o.txtT = now
					end
				elseif o then
					hideEsp(o)
				end
			elseif o then
				hideEsp(o)
			end
		end
	end

	---------------- AIM (silent) ----------------
	if circle then
		if CFG.Aimbot then
			circle.Position = cam.ViewportSize * 0.5
			circle.Radius = CFG.Fov * 0.5
			circle.Visible = true
		else
			circle.Visible = false
		end
	end
	if now - lastSearch >= 0.1 then
		lastSearch = now
		if CFG.Aimbot then
			pcall(pickTarget)
		else
			targetModel, targetPart, targetLabel = nil, nil, nil
		end
	end
	genv.__TUAN_SA_ACTIVE = (CFG.Aimbot and targetPart ~= nil and targetPart.Parent ~= nil) or false
	-- dây đỏ tới mục tiêu bị ghim
	local showLock = false
	if CFG.LockLine and CFG.Aimbot and targetPart and targetPart.Parent then
		local tp, tOn = cam:WorldToViewportPoint(targetPart.Position)
		if tOn and tp.Z > 0 then
			local from
			if myRoot then
				local mp, mOn = cam:WorldToViewportPoint(myRoot.Position)
				if mOn and mp.Z > 0 then from = Vector2.new(mp.X, mp.Y) end
			end
			from = from or Vector2.new(vp.X / 2, vp.Y)
			drawLine(lockLine, from, Vector2.new(tp.X, tp.Y), 2)
			showLock = true
		end
	end
	lockLine.Visible = showLock

	if now > nextStatus then
		nextStatus = now + 0.3
		dbgLabel.Text = hookStatus .. "\n" .. (CFG.Aimbot and (targetLabel and ("Khóa: " .. targetLabel) or "Mục tiêu: không có") or "Aim: TẮT")
	end
end)

--================= CHẠY NHANH / NHẢY CAO =================--
-- Blox Fruits liên tục đặt lại WalkSpeed/JumpPower nên không dùng 2 thuộc tính đó:
-- chạy nhanh = dịch chuyển thêm theo hướng đang đi; nhảy cao = bơm vận tốc lên mỗi lần nhảy (nhảy liên tục được)
connect(RunService.Heartbeat, function(dt)
	if not CFG.Speed then return end
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or hum.Health <= 0 then return end
	local dir = hum.MoveDirection
	if dir.Magnitude > 0.1 then
		local extra = math.max(0, CFG.SpeedValue - hum.WalkSpeed)
		hrp.CFrame = hrp.CFrame + dir.Unit * extra * dt
	end
end)

local lastJump = 0
local function doJump()
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or hum.Health <= 0 then return end
	local v = hrp.AssemblyLinearVelocity
	hrp.AssemblyLinearVelocity = Vector3.new(v.X, CFG.JumpPower, v.Z)
	lastJump = os.clock()
end
connect(UIS.JumpRequest, function()
	if CFG.Jump then doJump() end
end)
connect(RunService.Heartbeat, function()
	if not CFG.Jump then return end
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	-- giữ nút nhảy -> lặp lại sau mỗi 0,25 giây
	if hum and hum.Jump and os.clock() - lastJump > 0.25 then doJump() end
end)


-- ============================================
-- WATER WALK (platform vô hình dưới chân) - thay bằng code bạn đưa
-- Bật nút "Đi trên mặt nước" thì platform luôn nằm dưới chân, sát mặt nước (Y = 0); tắt thì cất platform đi.
-- ============================================
if Workspace:FindFirstChild("R_WaterPlatform") then
	Workspace.R_WaterPlatform:Destroy()
end

local platform = Instance.new("Part")
platform.Name = "R_WaterPlatform"
platform.Size = Vector3.new(10, 0.2, 10)
platform.Transparency = 1
platform.CanCollide = true
platform.Anchored = true
platform.Massless = true
platform.Parent = Workspace
guis[#guis + 1] = platform -- để __TUAN_CLEAN tự dọn khi chạy lại script

connect(RunService.Heartbeat, function()
	if not CFG.WaterWalk then
		platform.CFrame = CFrame.new(0, -1000, 0) -- cất platform đi khi tắt
		return
	end
	local char = lp.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	-- Platform luôn ở dưới chân, sát mặt nước
	-- Blox Fruits mặt nước thường ở Y ≈ 0, HRP cách chân ~3.4
	platform.CFrame = CFrame.new(
		hrp.Position.X,
		math.min(hrp.Position.Y - 3.4, 0), -- không vượt quá mặt nước
		hrp.Position.Z
	)
end)

-- Đã bỏ chức năng chống rung màn hình. Nếu bản cũ đã cài hook __newindex trong phiên chơi này (hook không gỡ được),
-- đặt lại genv.__TUAN_NI = nil để hook cũ chỉ còn chuyển tiếp nguyên trạng, không làm mượt camera nữa.
genv.__TUAN_NI = nil
genv.__TUAN_CAM_LAST = nil


--================= AUTO BẬT V4 (Thức Tỉnh / Awakening) KHI ĐỦ NỘ =================--
-- Lấy đúng theo bản RaceV4 gốc: khi Character.RaceEnergy.Value == 1 (đầy nộ) thì bấm phím Y để kích hoạt.
-- Đơn giản và đúng với cách game thật sự báo "đã đủ nộ", không cần đoán vật phẩm hay dò nút trên màn hình như bản cũ.
local v4VIM = nil
pcall(function() v4VIM = game:GetService("VirtualInputManager") end)
local v4Loop = nil

local function v4Activate()
	if not v4VIM then return end
	pcall(function()
		v4VIM:SendKeyEvent(true, Enum.KeyCode.Y, false, game)
		task.wait(0.1)
		v4VIM:SendKeyEvent(false, Enum.KeyCode.Y, false, game)
	end)
end

local function v4StartLoop()
	if v4Loop then return end
	v4Loop = task.spawn(function()
		while CFG.AutoV4 do
			task.wait(0.2)
			pcall(function()
				local char = lp.Character
				if char then
					local energy = char:FindFirstChild("RaceEnergy")
					if energy and energy.Value == 1 then
						v4Activate()
					end
				end
			end)
		end
		v4Loop = nil
	end)
end
connect(RunService.Heartbeat, function()
	if CFG.AutoV4 then v4StartLoop() end
end)
-- bật lại vòng lặp sau khi hồi sinh, phòng khi vòng cũ vừa thoát đúng lúc nhân vật đổi
connect(lp.CharacterAdded, function()
	if CFG.AutoV4 then task.wait(1) v4StartLoop() end
end)

--================= ESP TRÁI ÁC QUỶ (lấy từ MarciPvP FruitESP) =================--
local fruitTracked, fruitNotified = {}, {}
local function fruitPartOf(obj)
	if not obj or not obj.Parent then return nil end
	local h = obj:FindFirstChild("Handle")
	if h and h:IsA("BasePart") then return h end
	if obj:IsA("Model") then
		if obj.PrimaryPart and obj.PrimaryPart:IsA("BasePart") then return obj.PrimaryPart end
		return obj:FindFirstChildWhichIsA("BasePart")
	end
	return obj:FindFirstChildWhichIsA("BasePart")
end
local function fruitOwnedByPlayer(obj)
	local cur = obj and obj.Parent
	while cur and cur ~= Workspace do
		if cur:IsA("Backpack") or cur:IsA("Player") then return true end
		if cur:IsA("Model") and Players:GetPlayerFromCharacter(cur) then return true end
		cur = cur.Parent
	end
	return false
end
local function isSpawnedFruit(obj)
	if not obj or not obj.Parent then return false end
	if not (obj:IsA("Tool") or obj:IsA("Model")) then return false end
	if fruitOwnedByPlayer(obj) then return false end
	local n = string.lower(obj.Name or "")
	local looks = string.find(n, "fruit", 1, true) ~= nil or obj:FindFirstChild("Fruit") ~= nil
		or obj:GetAttribute("OriginalName") ~= nil or obj:GetAttribute("FruitName") ~= nil
	if not looks then return false end
	return fruitPartOf(obj) ~= nil
end
local function fruitNameOf(obj)
	local a = obj:GetAttribute("OriginalName") or obj:GetAttribute("FruitName")
	if type(a) == "string" and #a > 0 then return a end
	local v = obj:FindFirstChild("FruitName") or obj:FindFirstChild("OriginalName")
	if v and v:IsA("StringValue") and #v.Value > 0 then return v.Value end
	local tr = (obj.Name or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if #tr == 0 or string.lower(tr) == "fruit" then return "Trái Ác Quỷ" end
	return tr
end
local function fruitDestroy(obj)
	local e = fruitTracked[obj]
	if not e then return end
	fruitTracked[obj] = nil
	if e.bb then pcall(function() e.bb:Destroy() end) end
end
local function fruitClear()
	for obj in pairs(fruitTracked) do fruitDestroy(obj) end
end
local function fruitBillboard(part)
	local bb = Instance.new("BillboardGui")
	bb.Name = "FruitESP"
	bb.AlwaysOnTop = true
	bb.MaxDistance = math.huge
	bb.Size = UDim2.fromOffset(190, 34)
	bb.StudsOffset = Vector3.new(0, 2.5, 0)
	bb.Adornee = part
	bb.Parent = espGui
	local function lbl(y, h, size, col, font)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, 0, 0, h)
		l.Position = UDim2.fromOffset(0, y)
		l.BackgroundTransparency = 1
		l.Font = font
		l.TextSize = size
		l.TextColor3 = col
		l.TextStrokeTransparency = 0.15
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.Text = ""
		l.Parent = bb
		return l
	end
	return bb, lbl(0, 16, 12, Color3.fromRGB(251, 191, 36), Enum.Font.GothamBold), lbl(16, 14, 11, Color3.fromRGB(196, 181, 253), Enum.Font.GothamSemibold)
end
local lastFruitScan = 0
connect(RunService.Heartbeat, function()
	if not CFG.FruitEsp then
		if next(fruitTracked) ~= nil then fruitClear() end
		return
	end
	local now = os.clock()
	if now - lastFruitScan < 0.35 then return end
	lastFruitScan = now
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	local cam = Workspace.CurrentCamera
	local ref = (root and root.Position) or (cam and cam.CFrame.Position) or Vector3.zero
	local seen = {}
	local containers = { Workspace }
	local ff = Workspace:FindFirstChild("Fruits")
	if ff then containers[2] = ff end
	for _, c in ipairs(containers) do
		for _, obj in ipairs(c:GetChildren()) do
			if isSpawnedFruit(obj) then
				local part = fruitPartOf(obj)
				if part then
					seen[obj] = true
					local dist = (ref - part.Position).Magnitude
					local name = fruitNameOf(obj)
					if CFG.FruitNotify and not fruitNotified[obj] then
						fruitNotified[obj] = true
						pcall(function()
							game:GetService("StarterGui"):SetCore("SendNotification", {
								Title = "ESP Fruit", Text = string.format("Phát hiện %s cách %dm!", name, math.floor(dist)), Duration = 4 })
						end)
					end
					local e = fruitTracked[obj]
					if not e or e.part ~= part or not e.bb or not e.bb.Parent then
						fruitDestroy(obj)
						local bb, t1, t2 = fruitBillboard(part)
						e = { part = part, bb = bb, t1 = t1, t2 = t2 }
						fruitTracked[obj] = e
					end
					e.t1.Text = "[FRUIT] " .. name
					e.t2.Text = string.format("%dm", math.floor(dist))
				end
			end
		end
	end
	for obj in pairs(fruitTracked) do
		if not seen[obj] then fruitDestroy(obj) end
	end
	for obj in pairs(fruitNotified) do
		if not obj.Parent then fruitNotified[obj] = nil end
	end
end)

--================= AUTO NHẶT TRÁI (tự bay tới trái đang rơi trong server) =================--
-- Bật công tắc "Tự bay nhặt trái": cứ có trái spawn trong server là nhân vật bay (xuyên vật cản) tới trái gần nhất.
-- Nhặt trái trong Blox Fruits = chạm vào Handle của trái, nên chỉ cần bay tới đúng chỗ rồi đứng chờ một chút.
local fruitFly = { obj = nil, since = 0, hold = nil, skip = setmetatable({}, { __mode = "k" }), pickAt = 0 }

local function nearestSpawnedFruit(ref)
	local best, bestD
	local containers = { Workspace }
	local ff = Workspace:FindFirstChild("Fruits")
	if ff then containers[2] = ff end
	for _, c in ipairs(containers) do
		for _, obj in ipairs(c:GetChildren()) do
			if not fruitFly.skip[obj] and isSpawnedFruit(obj) then
				local part = fruitPartOf(obj)
				if part then
					local d = (part.Position - ref).Magnitude
					if not bestD or d < bestD then best, bestD = obj, d end
				end
			end
		end
	end
	return best, bestD
end

connect(RunService.Heartbeat, function(dt)
	if not CFG.AutoFruit then
		fruitFly.obj, fruitFly.hold = nil, nil
		return
	end
	local char = lp.Character
	local my = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not my or not hum or hum.Health <= 0 then
		fruitFly.obj, fruitFly.hold = nil, nil
		return
	end
	dt = math.min(dt, 0.05)
	local now = os.clock()
	local cur = fruitFly.obj
	if cur and (not cur.Parent or fruitOwnedByPlayer(cur) or not fruitPartOf(cur)) then
		cur = nil
		fruitFly.obj, fruitFly.hold = nil, nil
	end
	if not cur then
		if now - fruitFly.pickAt < 0.5 then return end
		fruitFly.pickAt = now
		local o, d = nearestSpawnedFruit(my.Position)
		if not o then return end
		cur = o
		fruitFly.obj, fruitFly.since, fruitFly.hold = o, now, nil
		if CFG.FruitNotify then
			pcall(function()
				game:GetService("StarterGui"):SetCore("SendNotification", {
					Title = "Auto nhặt trái", Text = string.format("Đang bay tới %s (%dm)", fruitNameOf(o), math.floor(d)), Duration = 3 })
			end)
		end
	end
	local part = fruitPartOf(cur)
	if not part then return end
	if now - fruitFly.since > 90 then -- bay quá lâu mà chưa nhặt được: bỏ qua trái này
		fruitFly.skip[cur] = true
		fruitFly.obj = nil
		return
	end
	for _, p in ipairs(char:GetChildren()) do
		if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
	end
	local pos, tp = my.Position, part.Position
	local d = (tp - pos).Magnitude
	if d > 2.5 then
		local spd = math.clamp(tonumber(CFG.AutoFruitSpeed) or 300, 50, 600)
		local step = math.min(spd * dt, d)
		my.AssemblyLinearVelocity = Vector3.zero
		my.CFrame = CFrame.new(pos + (tp - pos).Unit * step) * (my.CFrame - my.CFrame.Position)
		fruitFly.hold = nil
	else
		-- tới nơi: đứng đè lên trái để chạm nhặt (thêm firetouchinterest nếu executor hỗ trợ)
		my.AssemblyLinearVelocity = Vector3.zero
		my.CFrame = CFrame.new(tp) * (my.CFrame - my.CFrame.Position)
		if type(firetouchinterest) == "function" then
			pcall(firetouchinterest, my, part, 0)
			pcall(firetouchinterest, my, part, 1)
		end
		fruitFly.hold = fruitFly.hold or now
		if now - fruitFly.hold > 3 then -- đứng 3 giây vẫn không nhặt được (đầy túi, trái bị khóa...): bỏ qua
			fruitFly.skip[cur] = true
			fruitFly.obj, fruitFly.hold = nil, nil
		end
	end
end)

list = pageAim
addToggle("AIMBOT", "Aimbot")
addToggle("Nhắm quái", "TargetMobs")
addToggle("Nhắm người chơi", "TargetPlayers")
addToggle("Bỏ qua đồng đội", "TeamCheck")
addToggle("Bỏ qua người trong vùng an toàn / tắt PvP", "SkipSafe")
addToggle("Dây đỏ nối mục tiêu ghim", "LockLine")
addToggle("Chỉ nhắm khi không bị vật cản", "WallCheck")
addSlider("Cỡ vòng FOV", "Fov", 120, 2400, 40)
addSlider("Tầm ngắm", "MaxDist", 50, 1000, 10)

list = pageEsp
addToggle("ESP Box", "Box")
addToggle("ESP Line", "Line")
addToggle("ESP Máu", "Health")
addToggle("ESP Trái Ác Quỷ", "FruitEsp")
addToggle("Thông báo khi có trái", "FruitNotify")
addToggle("Tự bay nhặt trái", "AutoFruit")
addSlider("Tốc độ bay nhặt trái", "AutoFruitSpeed", 100, 500, 10)
addToggle("ESP Tên + khoảng cách", "NameInfo")
addToggle("Hiện cả đồng đội", "EspTeam")
addSlider("Tầm ESP", "EspRange", 100, 5000, 50)


local EFFECT_CLASSES = {
	ParticleEmitter = true, Trail = true, Beam = true, Smoke = true,
	Fire = true, Sparkles = true, Explosion = true, Highlight = true,
}
local FIXLAG_CHANCE = 0.9 -- giảm ~90% hiệu ứng chiêu thức
local fixlagDone = setmetatable({}, { __mode = "k" }) -- tránh xử lý trùng 1 hiệu ứng nhiều lần

-- Hiệu ứng nằm trên nhân vật/quái/Tool: chỉ tắt (Enabled=false), KHÔNG Destroy, để không làm hỏng script lướt/kỹ năng cần chúng.
local function onCharacterOrTool(inst)
	if inst:FindFirstAncestorOfClass("Tool") then return true end
	local m = inst:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") then return true end
		local p = m.Parent
		m = p and p:FindFirstAncestorOfClass("Model") or nil
	end
	return false
end

local function killEffect(inst)
	fixlagDone[inst] = true
	if inst.ClassName == "Explosion" then
		pcall(function() inst.BlastPressure = 0 inst.BlastRadius = 0 inst.Visible = false end)
	else
		pcall(function() inst.Enabled = false end)
		if not onCharacterOrTool(inst) then
			task.delay(0.05, function() pcall(function() if inst.Parent then inst:Destroy() end end) end)
		end
	end
end

-- ---------- BẦU TRỜI MÀU XÁM ----------
local Lighting = game:GetService("Lighting")
local skySaved, skyMade = nil, nil
local SKY_FACES = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" }
local GRAY = Color3.fromRGB(150, 150, 150)
local function setGraySky(on)
	pcall(function()
		if on then
			if not skySaved then
				skySaved = { ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient, top = Lighting.ColorShift_Top,
					bottom = Lighting.ColorShift_Bottom, sky = {}, atmo = {} }
			end
			Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(130, 130, 130), Color3.fromRGB(130, 130, 130)
			Lighting.ColorShift_Top, Lighting.ColorShift_Bottom = GRAY, GRAY
			for _, s in ipairs(Lighting:GetChildren()) do
				if s:IsA("Sky") then
					if not skySaved.sky[s] then
						local o = { stars = s.StarCount, bodies = s.CelestialBodiesShown }
						for _, f in ipairs(SKY_FACES) do o[f] = s[f] end
						skySaved.sky[s] = o
					end
					for _, f in ipairs(SKY_FACES) do s[f] = "" end
					s.StarCount = 0
					s.CelestialBodiesShown = false
				elseif s:IsA("Atmosphere") then
					if not skySaved.atmo[s] then
						skySaved.atmo[s] = { c = s.Color, d = s.Decay, den = s.Density, off = s.Offset, g = s.Glare, h = s.Haze }
					end
					s.Color, s.Decay, s.Density, s.Offset, s.Glare, s.Haze = GRAY, GRAY, 0.3, 1, 0, 0
				end
			end
			if not Lighting:FindFirstChildOfClass("Atmosphere") then
				skyMade = Instance.new("Atmosphere")
				skyMade.Color, skyMade.Decay, skyMade.Density, skyMade.Offset, skyMade.Glare, skyMade.Haze = GRAY, GRAY, 0.3, 1, 0, 0
				skyMade.Parent = Lighting
			end
		elseif skySaved then
			Lighting.Ambient, Lighting.OutdoorAmbient = skySaved.ambient, skySaved.outdoor
			Lighting.ColorShift_Top, Lighting.ColorShift_Bottom = skySaved.top, skySaved.bottom
			for s, o in pairs(skySaved.sky) do
				if s.Parent then
					for _, f in ipairs(SKY_FACES) do s[f] = o[f] end
					s.StarCount, s.CelestialBodiesShown = o.stars, o.bodies
				end
			end
			for s, o in pairs(skySaved.atmo) do
				if s.Parent then s.Color, s.Decay, s.Density, s.Offset, s.Glare, s.Haze = o.c, o.d, o.den, o.off, o.g, o.h end
			end
			if skyMade then skyMade:Destroy() skyMade = nil end
			skySaved = nil
		end
	end)
end
local skyWasOn = false
connect(RunService.Heartbeat, function()
	local on = CFG.FixLag == true
	if on ~= skyWasOn then skyWasOn = on setGraySky(on) end
end)

local function maybeKill(inst)
	if not CFG.FixLag then return end
	if fixlagDone[inst] then return end
	if EFFECT_CLASSES[inst.ClassName] then
		fixlagDone[inst] = true
		if math.random() < FIXLAG_CHANCE then killEffect(inst) end
	end
end

connect(Workspace.DescendantAdded, maybeKill)

task.spawn(function()
	while true do
		task.wait(3)
		if CFG.FixLag then
			for _, inst in ipairs(Workspace:GetDescendants()) do
				maybeKill(inst)
			end
		end
	end
end)

list = pageMove
addToggle("Auto bật V4", "AutoV4")
addToggle("Chạy nhanh", "Speed")
addSlider("Tốc độ", "SpeedValue", 16, 300, 2)
addToggle("Nhảy cao (nhảy liên tục)", "Jump")
addSlider("Lực nhảy", "JumpPower", 50, 300, 5)
addToggle("Đi trên mặt nước", "WaterWalk")
addToggle("Fix Lag ", "FixLag")

list = pageFlash
addToggle("FLASH ATTACK", "FlashAttack")
addToggle("Đánh quái", "FlashMobs")
addToggle("Đánh người chơi", "FlashPlayers")
addSlider("Tầm flash", "FlashDist", 40, 300, 10)
addSlider("Nhịp đánh (ms)", "FlashRate", 30, 400, 10)

local flashNote = Instance.new("TextLabel", pageFlash)
flashNote.LayoutOrder = 999
flashNote.Size = UDim2.new(1, 0, 0, 60)
flashNote.BackgroundTransparency = 1
flashNote.Font = Enum.Font.Gotham
flashNote.TextSize = 11
flashNote.TextWrapped = true
flashNote.TextXAlignment = Enum.TextXAlignment.Left
flashNote.TextColor3 = Color3.fromRGB(190, 180, 230)
flashNote.Text = ""


do

    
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
	orbit = true, anti = true, flee = true, fast = true, predict = true, m1 = true, fleeing = false, fleeY = 0, orbitAng = 0, orbitDir = 1, orbitFlip = 0 }

local VIM
pcall(function() VIM = game:GetService("VirtualInputManager") end)
local conns, guis = {}, {}
local function connect(sig, fn) local c = sig:Connect(fn) conns[#conns + 1] = c return c end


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
	if not (CFG.Predict and state.predict) then return pos end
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
	
	dt = math.min(dt, 0.05)
	local char = lp.Character
	local my = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not my or not hum or hum.Health <= 0 then
		if noclipSet then noclipSet = false end
		clearSilent()
		return
	end
	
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
				for _ = 1, (state.m1 and CFG.M1Count or 0) do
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
gui.Name = "TUAN MOD GAME"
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
	Size = UDim2.fromOffset(230, 500), Position = UDim2.new(0, 10, 0, 44),
	BackgroundColor3 = Color3.fromRGB(22, 24, 32), BackgroundTransparency = 0.1, Active = true,
}, gui)
mk("UICorner", { CornerRadius = UDim.new(0, 8) }, panel)
mk("UIStroke", { Color = Color3.fromRGB(255, 90, 90), Transparency = 0.5 }, panel)
mk("TextLabel", {
	Size = UDim2.new(1, -12, 0, 16), Position = UDim2.fromOffset(6, 3), BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Color3.fromRGB(255, 120, 120),
	TextXAlignment = Enum.TextXAlignment.Left, Text = "TUAN MOD GAME",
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
toggleBtn("Bay tới", 6, 80, 104, function() return state.fly end, function(v) state.fly = v end)
toggleBtn("Melee", 120, 80, 104, function() return state.use.Melee end, function(v) state.use.Melee = v end)
toggleBtn("Fruit", 6, 108, 104, function() return state.use.Fruit end, function(v) state.use.Fruit = v end)
toggleBtn("Sword", 120, 108, 104, function() return state.use.Sword end, function(v) state.use.Sword = v end)
toggleBtn("Gun", 6, 136, 104, function() return state.use.Gun end, function(v) state.use.Gun = v end)
toggleBtn("Bay vòng", 120, 136, 104, function() return state.orbit end, function(v) state.orbit = v end)
toggleBtn("Anti stun", 6, 164, 104, function() return state.anti end, function(v) state.anti = v end)
toggleBtn("Trốn máu thấp", 120, 164, 104, function() return state.flee end, function(v) state.flee = v if not v then state.fleeing = false end end)
toggleBtn("Chiêu nhanh", 6, 192, 104, function() return state.fast end, function(v) state.fast = v end)
toggleBtn("Dự đoán vị trí", 120, 192, 104, function() return state.predict end, function(v) state.predict = v end)
toggleBtn("Đánh thường M1", 6, 220, 218, function() return state.m1 end, function(v) state.m1 = v end)


local VALID_SKILL_KEYS = { Z = true, X = true, C = true, V = true, F = true }
local function skillInput(kind, y)
	local lab = mk("TextLabel", {
		Size = UDim2.fromOffset(64, 22), Position = UDim2.fromOffset(6, y),
		BackgroundTransparency = 1, Text = kind, TextColor3 = Color3.fromRGB(220, 225, 235),
		Font = Enum.Font.GothamBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
	local box = mk("TextBox", {
		Size = UDim2.fromOffset(158, 22), Position = UDim2.fromOffset(66, y),
		BackgroundColor3 = C_BTN, TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold, TextSize = 10, ClearTextOnFocus = false,
		Text = table.concat(CFG.Skills[kind] or {}, ","),
		PlaceholderText = "Z,X,C",
	}, panel)
	mk("UICorner", { CornerRadius = UDim.new(0, 5) }, box)
	box.FocusLost:Connect(function()
		local parsed, seen = {}, {}
		for token in string.gmatch(string.upper(box.Text), "[^,%s]+") do
			local key = string.gsub(token, "[^A-Z]", "")
			if VALID_SKILL_KEYS[key] and not seen[key] then
				parsed[#parsed + 1] = key
				seen[key] = true
			end
		end
		if #parsed > 0 then
			CFG.Skills[kind] = parsed
			box.Text = table.concat(parsed, ",")
		else
			box.Text = table.concat(CFG.Skills[kind] or {}, ",")
		end
	end)
end
skillInput("Melee", 250)
skillInput("Fruit", 276)
skillInput("Sword", 302)
skillInput("Gun", 328)

-- Ô chỉnh thông số: nhập số rồi chạm ra ngoài để áp dụng.
local function configInput(label, key, y, minimum, maximum, integer)
	local lab = mk("TextLabel", {
		Size = UDim2.fromOffset(112, 22), Position = UDim2.fromOffset(6, y),
		BackgroundTransparency = 1, Text = label, TextColor3 = Color3.fromRGB(220, 225, 235),
		Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
	local box = mk("TextBox", {
		Size = UDim2.fromOffset(104, 22), Position = UDim2.fromOffset(120, y),
		BackgroundColor3 = C_BTN, TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold, TextSize = 10, ClearTextOnFocus = false,
		Text = tostring(CFG[key]), PlaceholderText = tostring(CFG[key]),
	}, panel)
	mk("UICorner", { CornerRadius = UDim.new(0, 5) }, box)
	box.FocusLost:Connect(function()
		local n = tonumber(box.Text)
		if n then
			n = math.clamp(n, minimum, maximum)
			if integer then n = math.floor(n) end
			CFG[key] = n
			box.Text = tostring(n)
		else
			box.Text = tostring(CFG[key])
		end
	end)
end
configInput("Tầm tìm mục tiêu", "DetectRange", 356, 100, 6000, true)
configInput("Tốc độ bay", "FlySpeed", 382, 20, 1000, true)
configInput("Tầm dùng chiêu", "SkillRange", 408, 5, 500, true)
configInput("Bán kính bay vòng", "OrbitRadius", 434, 3, 100, true)
configInput("Máu bắt đầu trốn", "FleeHP", 460, 100, 100000, true)
configInput("Độ cao khi trốn", "FleeHeight", 486, 100, 50000, true)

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
end

-- Combined cleanup: stop both Aim and AutoPvP modules.
do
    local aimCleanup = genv.__TUAN_CLEAN
    genv.__TUAN_CLEAN = function()
        if type(aimCleanup) == "function" then pcall(aimCleanup) end
        if type(genv.__TUAN_PVP_CLEAN) == "function" then pcall(genv.__TUAN_PVP_CLEAN) end
    end
end
