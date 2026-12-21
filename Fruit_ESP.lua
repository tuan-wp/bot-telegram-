-- TUAN | FRUIT ESP standalone
-- ESP trái ác quỷ: tên + khoảng cách + thông báo khi phát hiện.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local StarterGui = game:GetService("StarterGui")
local lp = Players.LocalPlayer

local parentGui = (gethui and gethui()) or game:GetService("CoreGui")
local old = parentGui:FindFirstChild("TuanFruitESP")
if old then old:Destroy() end
local espGui = Instance.new("ScreenGui")
espGui.Name = "TuanFruitESP"
espGui.IgnoreGuiInset = true
espGui.ResetOnSpawn = false
espGui.DisplayOrder = 5
espGui.Parent = parentGui

local CFG = { FruitEsp = true, FruitNotify = true }
local conns = {}
local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(conns, c)
    return c
end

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
							StarterGui:SetCore("SendNotification", {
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

-- Cleanup manual: call TuanFruitESPCleanup() to stop and remove ESP.
function TuanFruitESPCleanup()
    CFG.FruitEsp = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    for obj in pairs(fruitTracked) do fruitDestroy(obj) end
    pcall(function() espGui:Destroy() end)
end
