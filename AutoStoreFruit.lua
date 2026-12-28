--[[
    AUTO CẤT TRÁI (Blox Fruits) - chạy riêng, không có menu
    - Tự cất mọi trái trong túi đồ vào kho trái.
    - Chạy lại script lần nữa để tắt bản cũ rồi bật bản mới.
    - Tắt hẳn: chạy dòng   getgenv().__AUTOSTORE_STOP()
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local CONFIG = {
	ScanInterval = 1,      -- giây giữa 2 lần quét túi đồ
	RetryAfter = 10,       -- trái cất không được (kho đầy...) thì thử lại sau bao nhiêu giây
	StoreEquipped = false, -- true: cất cả trái đang cầm trên tay (sẽ tự bỏ trái xuống trước)
	Notify = true,         -- hiện thông báo khi cất xong
}

local lp = Players.LocalPlayer
local genv = type(getgenv) == "function" and getgenv() or _G

if genv.__AUTOSTORE_STOP then
	pcall(genv.__AUTOSTORE_STOP)
end

local running = true
genv.__AUTOSTORE_STOP = function()
	running = false
	genv.__AUTOSTORE_STOP = nil
end

local tried = setmetatable({}, { __mode = "k" })
local remote

local function getRemote()
	if remote and remote.Parent then return remote end
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	remote = remotes and remotes:FindFirstChild("CommF_") or nil
	return remote
end

-- Tên gốc của trái, ví dụ "Bomb-Bomb" (game lưu trong attribute OriginalName của Tool)
local function fruitInternalName(tool)
	local a = tool:GetAttribute("OriginalName") or tool:GetAttribute("FruitName")
	if type(a) == "string" and #a > 0 then return a end
	local v = tool:FindFirstChild("OriginalName") or tool:FindFirstChild("FruitName")
	if v and v:IsA("StringValue") and #v.Value > 0 then return v.Value end
	return nil
end

local function notify(text)
	if not CONFIG.Notify then return end
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = "Auto cất trái", Text = text, Duration = 3 })
	end)
end

local function tryStore(tool, now)
	if tried[tool] and now - tried[tool] <= CONFIG.RetryAfter then return end
	local fname = fruitInternalName(tool)
	local rem = getRemote()
	if not fname or not rem then return end
	tried[tool] = now
	task.spawn(function()
		local ok = pcall(function() return rem:InvokeServer("StoreFruit", fname, tool) end)
		if ok and tool.Parent == nil then
			notify("Đã cất " .. fname)
		end
	end)
end

task.spawn(function()
	while running do
		local now = os.clock()
		local bp = lp:FindFirstChild("Backpack")
		if bp then
			for _, tool in ipairs(bp:GetChildren()) do
				if tool:IsA("Tool") then tryStore(tool, now) end
			end
		end
		if CONFIG.StoreEquipped then
			local char = lp.Character
			local held = char and char:FindFirstChildOfClass("Tool")
			if held and fruitInternalName(held) then
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum then pcall(function() hum:UnequipTools() end) end
			end
		end
		task.wait(CONFIG.ScanInterval)
	end
end)

notify("Đã bật tự cất trái")
