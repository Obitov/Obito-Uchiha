--[[ Obito Uchiha Hub v1 · Blox Fruits (xác nhận kết quả + lưu tiến trình)
  * Thanh tab tròn có icon, ô tìm kiếm (tìm xuyên mọi tab) + "Đang bật: N", nút Cấu hình / Đặt lại / thu gọn
  * Cấu hình lưu ở ObitoUchiha/BloxFruits.txt (Khóa:giá trị)
  * Gắn logic:   Library:OnChange("TênKhóa", function(v) ... end)   hoặc đọc  getgenv().ObitoFlags.TênKhóa
  * Menu chỉ còn mục có logic trong file. Có logic KHÔNG có nghĩa là đã được kiểm chứng trong game.
]]
local Players, UIS, TweenService, RunService = game:GetService("Players"), game:GetService("UserInputService"), game:GetService("TweenService"), game:GetService("RunService")
local HttpService, Lighting, TeleportService = game:GetService("HttpService"), game:GetService("Lighting"), game:GetService("TeleportService")
local LP = Players.LocalPlayer
local TextService = game:GetService("TextService")
local function detectSea()
	local id = game.PlaceId
	local s = (id == 2753915549 and 1) or (id == 4442272183 and 2) or (id == 7449423635 and 3) or 0
	if s ~= 0 then return s end
	local m = workspace:FindFirstChild("Map")
	if m then
		if m:FindFirstChild("Boat Castle") or m:FindFirstChild("Haunted Castle") or m:FindFirstChild("Hydra Island") or m:FindFirstChild("Turtle") then return 3 end
		if m:FindFirstChild("CircleIsland") or m:FindFirstChild("Mansion") then return 2 end
		if m:FindFirstChild("Jungle") or m:FindFirstChild("Desert") then return 1 end
	end
	return 0
end
local SEA = detectSea()
if SEA == 0 then task.spawn(function() for _ = 1, 120 do task.wait(0.5); local s = detectSea(); if s ~= 0 then SEA = s break end end end) end

local LOGO   = "rbxassetid://106812861411226"
local FOLDER, FILE = "ObitoUchiha", "ObitoUchiha/BloxFruits.txt"
local genv = (type(getgenv) == "function" and getgenv()) or _G
if genv.ObitoUchihaUI and genv.ObitoUchihaUI.Destroy then pcall(genv.ObitoUchihaUI.Destroy, genv.ObitoUchihaUI) end

------------------------------------------------------------------ MÀU
local C = {
	Bg = Color3.fromRGB(21, 22, 25), Card = Color3.fromRGB(29, 30, 34), Row = Color3.fromRGB(29, 30, 34),
	Pill = Color3.fromRGB(44, 45, 50), Off = Color3.fromRGB(44, 45, 50), Stroke = Color3.fromRGB(58, 59, 65),
	Text = Color3.fromRGB(240, 240, 240), Sub = Color3.fromRGB(138, 140, 147), Cyan = Color3.fromRGB(110, 220, 195),
	Link = Color3.fromRGB(240, 240, 240), Accent = Color3.fromRGB(235, 220, 170), OnRow = Color3.fromRGB(52, 48, 37),
	Dark = Color3.fromRGB(28, 27, 22),
}
local THEMES = {
	["Vàng Kem"] = Color3.fromRGB(235, 220, 170),
	["Obito Blue"] = Color3.fromRGB(60, 140, 255), ["Obito Cam"] = Color3.fromRGB(238, 157, 86),
	["Obito Xanh Lá"] = Color3.fromRGB(80, 200, 120), ["Obito Tím"] = Color3.fromRGB(160, 110, 255),
}

------------------------------------------------------------------ LÕI
local Library = { Flags = {}, Defaults = {}, Errors = {}, _setters = {}, _listeners = {}, _conns = {}, _tabs = {}, _rows = {}, _secs = {}, _refresh = {}, _dd = {}, _toggles = {}, _cleanups = {} }
genv.ObitoFlags = Library.Flags
-- TaskManager: mỗi tài nguyên (move = bay/di chuyển, target = farmMob) chỉ một chủ tại một thời điểm.
-- Chủ ưu tiên cao hơn được cướp quyền; hợp đồng hết hạn sau 8 giây không gia hạn.
Library.Version = "v1.6"
Library.ChristmasEnd = os.time({ year = 2027, month = 1, day = 4, hour = 0 })
Library.Beat = {}
Library.ConfigIssues = {}
Library.States = { IDLE = true, CHECKING = true, RUNNING = true, WAITING = true, VERIFYING = true, COMPLETED = true, UNVERIFIED = true, BLOCKED = true, ERROR = true, FAILED = true, STOPPED = true }
Library.EventManager = { Log = function() end }
Library.ErrorLog = {}
function Library.LogErr(src, msg)
	local L = Library.ErrorLog
	L[#L + 1] = os.date("%H:%M:%S") .. " [" .. tostring(src) .. "] " .. tostring(msg):sub(1, 160)
	if #L > 60 then table.remove(L, 1) end
end
Library.HopGuard = { times = {} }
Library.WeaponState = { swings = 0 }
-- Di chuyển KHÔNG tele: mỗi lần gọi chỉ tiến tối đa (tốc độ bay x dt) về phía đích; xa quá thì trả false để chức năng gọi flyWait.
function Library.HoldTo(r, cf, dt, lookAt)
	local d = (r.Position - cf.Position).Magnitude
	if d > 180 then return false end
	local sp = math.max(Library.Flags.FlySpeed or 175, 20)
	if d > 6 then
		local step = math.min(d, sp * (dt or 0.03))
		r.CFrame = CFrame.new(r.Position + (cf.Position - r.Position).Unit * step, lookAt or cf.Position)
	else
		r.CFrame = cf
	end
	return true
end
Library.TM = (function()
	local TM, held = { PR = { UI = 100, AutoBuyChip = 90, AutoStartRaid = 90, AutoFarmRaid = 90, AutoShootHeart = 85, AutoDeliverHeart = 82, AutoKillLeviathan = 80, AutoFindLeviathan = 78, AutoHydraTower = 60, SeaGroupHunt = 70, AutoEliteHunter = 70, AutoDojoQuest = 40, AutoDragonHunter = 40, AutoPrehistoricAll = 40, AutoFarmLevel = 30 }, denied = {} }, {}
	function TM.claim(res, owner)
		local h, now = held[res], os.clock()
		if h and h.owner ~= owner and now - h.t < 8 and (TM.PR[h.owner] or 10) >= (TM.PR[owner] or 10) then
			local k = res .. ": " .. tostring(owner) .. " bị " .. tostring(h.owner) .. " chặn"
			TM.denied[k] = (TM.denied[k] or 0) + 1
			return false, h.owner
		end
		held[res] = { owner = owner, t = now }
		return true
	end
	function TM.owns(res, owner) local h = held[res]; return h ~= nil and h.owner == owner end
	function TM.holder(res) local h = held[res]; return h and h.owner end
	function TM.release(res, owner) if held[res] and held[res].owner == owner then held[res] = nil end end
	function TM.releaseOwner(owner) for r, h in pairs(held) do if h.owner == owner then held[r] = nil end end end
	function TM.releaseAll() for r in pairs(held) do held[r] = nil end end
	function TM.dump() local t = {}; for r, h in pairs(held) do t[r] = { owner = h.owner, age = os.clock() - h.t } end return t end
	return TM
end)()
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(o, r) new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function tween(o, t, p) TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), p):Play() end
local function connect(sig, fn) local c = sig:Connect(fn); Library._conns[#Library._conns + 1] = c; return c end
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end

-- string.lower chỉ hạ chữ ASCII: thêm bảng chữ hoa tiếng Việt để gõ "đảo" tìm ra "Đảo"
local VN_LOWER = {}
do
	local upper = "ÀÁẢÃẠĂẰẮẲẴẶÂẦẤẨẪẬĐÈÉẺẼẸÊỀẾỂỄỆÌÍỈĨỊÒÓỎÕỌÔỒỐỔỖỘƠỜỚỞỠỢÙÚỦŨỤƯỪỨỬỮỰỲÝỶỸỴ"
	local lower = "àáảãạăằắẳẵặâầấẩẫậđèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵ"
	local lows = {}
	for ch in lower:gmatch(utf8.charpattern) do lows[#lows + 1] = ch end
	local i = 0
	for ch in upper:gmatch(utf8.charpattern) do i = i + 1; VN_LOWER[ch] = lows[i] end
end
local function vnLower(s) return (string.lower(s):gsub(utf8.charpattern, VN_LOWER)) end

-- file cấu hình
local canFile = (type(writefile) == "function" and type(readfile) == "function")
local TRANSIENT = { TeleportToIsland = true, TeleportToNPC = true, StopInstantKill = true, LearnRemotes = true, EatLightningFruit = true, EatControlFruit = true, BuyChipLaw = true } -- hành động một lần: không lưu, tránh vừa vào game đã tự bay
local DYNAMIC = { TPIsland = true, TPNpc = true } -- danh sách nạp sau nên không kiểm tra giá trị
local autosave, closed = true, false
local function ensureFolder()
	pcall(function() if type(makefolder) == "function" and type(isfolder) == "function" and not isfolder(FOLDER) then makefolder(FOLDER) end end)
end
-- trả về (bảng, lỗi)
local function readSaved()
	if not canFile then return {}, "Executor không hỗ trợ đọc/ghi file" end
	ensureFolder()
	if type(isfile) == "function" then
		local ok, exists = pcall(isfile, FILE)
		if ok and not exists then return {}, "Chưa có file cấu hình" end
	end
	local ok, raw = pcall(readfile, FILE)
	if not ok or type(raw) ~= "string" then return {}, "Không đọc được file: " .. tostring(raw) end
	local t = {}
	for line in string.gmatch(raw, "[^\r\n]+") do
		if line:sub(1, 1) ~= "#" then local k, v = line:match("^([^:]+):(.*)$"); if k then t[k] = v end end
	end
	Library.ConfigVersion, Library.ConfigGame = tonumber(t.Version), t.Game
	t.Game, t.Version = nil, nil
	return t
end
local saved = readSaved()
if Library.ConfigVersion and Library.ConfigVersion ~= 2 then Library.ConfigIssues[#Library.ConfigIssues + 1] = ("File cấu hình phiên bản %s (hiện tại 2): chỉ nạp các khóa còn hợp lệ"):format(tostring(Library.ConfigVersion)) end
if Library.ConfigGame and Library.ConfigGame ~= "BloxFruits" then Library.ConfigIssues[#Library.ConfigIssues + 1] = "File cấu hình thuộc game khác (" .. tostring(Library.ConfigGame) .. ") - bỏ qua"; saved = {} end
-- tắt tự tải => dùng mặc định và GIỮ NGUYÊN file đã lưu (chỉ ghi lại khi bấm Lưu / Tải)
if saved.AutoLoad == "false" then saved, autosave = { AutoLoad = "false" }, false end
local function serialize(values)
	local keys = {}
	for k in pairs(values) do if not TRANSIENT[k] then keys[#keys + 1] = k end end
	table.sort(keys)
	local out = { "# Obito Uchiha config - one setting per line, Key:value", "Game:BloxFruits", "Version:2" }
	for _, k in ipairs(keys) do out[#out + 1] = k .. ":" .. tostring(values[k]) end
	return table.concat(out, "\n")
end
local function writeConfig(values)
	if not canFile then return false, "Executor không hỗ trợ ghi file" end
	ensureFolder()
	if not Library.BackedUp then -- sao lưu file cấu hình như lúc vừa nạp (một lần mỗi phiên) để không ghi đè mất
		Library.BackedUp = true
		if type(isfile) == "function" then
			local okE, ex = pcall(isfile, FILE)
			if okE and ex then local okR, old = pcall(readfile, FILE); if okR and type(old) == "string" and #old > 20 then pcall(writefile, FILE .. ".bak", old) end end
		end
	end
	local ok, err = pcall(writefile, FILE, serialize(values))
	if not ok then return false, tostring(err) end
	return true
end
Library.ConfigStatus = (not canFile and "Executor không hỗ trợ ghi file")
	or (not autosave and "Tự tải đang TẮT: không tự lưu, file cũ được giữ nguyên. Bấm Lưu hoặc Tải.")
	or "Tự lưu đang bật"
local saveQueued, saveWarned = false, false
function Library:Save(now)
	if now then
		local ok, err = writeConfig(self.Flags)
		if ok then autosave = true; self.ConfigStatus = "Đã lưu lúc " .. os.date("%H:%M:%S")
		else self.ConfigStatus = "Lỗi ghi file: " .. err end
		return ok, err
	end
	if saveQueued or closed or not autosave or not canFile then return end
	saveQueued = true
	task.delay(1, function()
		saveQueued = false
		if closed or not autosave then return end
		local ok, err = writeConfig(self.Flags)
		if ok then
			self.ConfigStatus, saveWarned = "Đã tự lưu lúc " .. os.date("%H:%M:%S"), false
		else
			self.ConfigStatus = "Lỗi ghi file: " .. err
			if not saveWarned then saveWarned = true; self:Notify("Cấu hình", "Không tự lưu được: " .. err, 5) end
		end
	end)
end
function Library:RestoreBackup()
	if not canFile then self:Notify("Cấu hình", "Executor không hỗ trợ ghi file", 4) return end
	local okR, raw = pcall(readfile, FILE .. ".bak")
	if not okR or type(raw) ~= "string" or #raw < 20 then self:Notify("Cấu hình", "Chưa có bản sao lưu đầu phiên", 4) return end
	autosave = false
	pcall(writefile, FILE, raw)
	self:Notify("Cấu hình", "Đã khôi phục bản đầu phiên. Chạy lại script để áp dụng (tự lưu tạm tắt).", 6)
end
local function restore(key, default)
	local s = saved[key]
	if s == nil or TRANSIENT[key] then return default end
	local issues = Library.ConfigIssues
	if type(default) == "boolean" then
		if s ~= "true" and s ~= "false" then issues[#issues + 1] = key .. ": '" .. tostring(s) .. "' không phải true/false -> dùng mặc định"; return default end
		return s == "true"
	end
	if type(default) == "number" then
		local n = tonumber(s)
		if not n then issues[#issues + 1] = key .. ": '" .. tostring(s) .. "' không phải số -> dùng mặc định"; return default end
		return n
	end
	return s
end

local countLabel
local function updateCount()
	if not countLabel then return end
	local n = 0
	for k in pairs(Library._toggles) do if Library.Flags[k] == true then n = n + 1 end end
	countLabel.Text = "Đang bật: " .. n
end
local errAt = {}
-- ghi lại lỗi và báo lên màn hình (mỗi nguồn tối đa 1 thông báo / 20 giây)
function Library:ReportError(key, err)
	err = tostring(err)
	self.Errors[key] = err
	if self.LogErr then self.LogErr(key, err) end
	warn("[Obito] " .. key .. ": " .. err)
	if self.Notify and tick() - (errAt[key] or 0) > 20 then
		errAt[key] = tick()
		self:Notify("Lỗi " .. key, err, 5)
	end
end
local function safe(key, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then Library:ReportError(key, err) end
end
local function fire(key, v)
	Library.Flags[key] = v
	Library.Errors[key] = nil
	Library:Save()
	updateCount()
	for _, fn in ipairs(Library._listeners[key] or {}) do task.spawn(safe, key, fn, v) end
end
function Library:OnChange(key, fn)
	self._listeners[key] = self._listeners[key] or {}
	table.insert(self._listeners[key], fn)
	if self.Flags[key] ~= nil then task.spawn(safe, key, fn, self.Flags[key]) end
end
function Library:Set(key, v) if self._setters[key] then self._setters[key](v) end end

------------------------------------------------------------------ GUI GỐC (bố cục ngang: thanh bên + lưới 2 cột)
local gui = new("ScreenGui", { Name = "ObitoUchihaMobile", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999, IgnoreGuiInset = true })
local okP = pcall(function() gui.Parent = (type(gethui) == "function" and gethui()) or game:GetService("CoreGui") end)
if not okP or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local WIN_W, WIN_H = 760, 480
local TAB_NAMES = { collect = "Thu Thập", setup = "Cài Đặt", events = "Event", race = "Nâng Cấp Tộc", shop = "Cửa Hàng",
	home = "Trang chủ", settings = "Cài đặt farm", quest = "Nhiệm Vụ", farm = "Farm", boss = "Boss", raid = "Raid", tp = "Dịch chuyển",
	fruit = "Trái ác quỷ", esp = "ESP", pvp = "Nhân vật", cfg = "Giao diện",
	fish = "Câu Cá", fruitraid = "Fruit & Raid, Dungeon", items = "Get & Upgrade Items", tpshop = "Dịch Chuyển & Shop", pvp = "PVP", mastery = "Mastery & Võ", dojo = "Dojo & Ken", sword = "Kiếm / Vũ Khí", mat = "Beli & Craft",
	v4 = "Race / V4", sea = "Sea Event", levi = "Leviathan", pre = "Tiền Sử",
}
local function label(parent, text, size, color, props)
	local l = new("TextLabel", { BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamMedium, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left }, parent)
	for k, v in pairs(props or {}) do l[k] = v end
	return l
end
local function stroke(o) return new("UIStroke", { Color = C.Stroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end
local function hlist(o, pad) new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, pad), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, o) end
local function scroller(parent, props)
	local f = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = C.Stroke, CanvasSize = UDim2.new() }, parent)
	for k, v in pairs(props) do f[k] = v end
	return f
end

local main = new("Frame", {
	Size = UDim2.fromOffset(WIN_W, WIN_H), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = C.Bg, BackgroundTransparency = 0.04, BorderSizePixel = 0, ClipsDescendants = true,
}, gui)
corner(main, 16); stroke(main)
local uiscale = new("UIScale", { Scale = 1 }, main)
local collapsed, visible = false, true
local function layout()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local limit = math.min((vp.X - 16) / WIN_W, (vp.Y - 16) / WIN_H) -- cỡ menu không được vượt màn hình
	uiscale.Scale = math.min(math.min(1, limit) * math.clamp((Library.Flags.MenuScale or 100) / 100, 0.6, 1.4), limit)
	main.Size = UDim2.fromOffset(WIN_W, collapsed and 52 or WIN_H)
end
if workspace.CurrentCamera then connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), layout) end
local function setVisible(v) visible = v; main.Visible = v end
function Library:Toggle() setVisible(not visible) end

-- thanh tiêu đề (kéo để di chuyển)
local titleBar = new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, Active = true }, main)
new("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, 51), BackgroundColor3 = C.Stroke, BorderSizePixel = 0 }, titleBar)
local logoBtn = new("ImageButton", { Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(12, 10), BackgroundColor3 = C.Accent, Image = LOGO, ScaleType = Enum.ScaleType.Crop, AutoButtonColor = false, BorderSizePixel = 0 }, titleBar)
corner(logoBtn, 8)
label(titleBar, "Obito Uchiha", 15, C.Text, { Size = UDim2.fromOffset(110, 52), Position = UDim2.fromOffset(54, 0), Font = Enum.Font.GothamBold })
corner(label(titleBar, "Mobile", 11, C.Accent, { Size = UDim2.fromOffset(50, 22), Position = UDim2.fromOffset(166, 15), BackgroundTransparency = 0, BackgroundColor3 = C.OnRow, TextXAlignment = Enum.TextXAlignment.Center }), 11)
label(titleBar, "|   Blox Fruits", 12, C.Sub, { Size = UDim2.fromOffset(140, 52), Position = UDim2.fromOffset(228, 0) })
countLabel = label(titleBar, "Đang bật: 0", 12, C.Cyan, { Size = UDim2.fromOffset(110, 28), Position = UDim2.new(1, -266, 0, 12), TextXAlignment = Enum.TextXAlignment.Center })
corner(countLabel, 14); stroke(countLabel)
local stats = label(titleBar, "", 11, C.Sub, { Size = UDim2.fromOffset(100, 52), Position = UDim2.new(1, -148, 0, 0), Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Right })
do
	local frames, last = 0, os.clock()
	connect(RunService.RenderStepped, function()
		frames = frames + 1
		local dt = os.clock() - last
		if dt >= 1 then
			local ok, ping = pcall(function() return LP:GetNetworkPing() * 1000 end)
			stats.Text = math.floor(frames / dt + 0.5) .. " fps  " .. (ok and math.floor(ping) or 0) .. " ms"
			frames, last = 0, os.clock()
		end
	end)
end
local minBtn = new("TextButton", { Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -40, 0, 11), BackgroundColor3 = C.Card, AutoButtonColor = false, Text = "–", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = C.Text, BorderSizePixel = 0 }, titleBar)
corner(minBtn, 15); stroke(minBtn)
do
	local dragging, sp, si
	connect(titleBar.InputBegan, function(i) if isPress(i) then dragging, sp, si = true, main.Position, i.Position end end)
	connect(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - si
			main.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
		end
	end)
	connect(UIS.InputEnded, function(i) if isPress(i) then dragging = false end end)
end

local body = new("Frame", { Size = UDim2.new(1, 0, 1, -52), Position = UDim2.fromOffset(0, 52), BackgroundTransparency = 1 }, main)
connect(minBtn.MouseButton1Click, function()
	collapsed = not collapsed
	body.Visible = not collapsed
	minBtn.Text = collapsed and "+" or "–"
	layout()
end)

-- thanh bên
local side = new("Frame", { Size = UDim2.new(0, 176, 1, 0), BackgroundTransparency = 1 }, body)
new("Frame", { Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0), BackgroundColor3 = C.Stroke, BorderSizePixel = 0 }, side)
local searchBox = new("TextBox", {
	Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = C.Card, BorderSizePixel = 0, Text = "", ClearTextOnFocus = false,
	PlaceholderText = "⌕  Tìm nhanh...", PlaceholderColor3 = C.Sub, TextColor3 = C.Text, Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
}, side)
corner(searchBox, 17); stroke(searchBox)
new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 8) }, searchBox)
label(side, "Danh mục", 11, C.Sub, { Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(16, 52) })
local tabBar = scroller(side, { Size = UDim2.new(1, -16, 1, -116), Position = UDim2.fromOffset(8, 74), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y })
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, tabBar)
label(side, "Ẩn / hiện menu", 11, C.Sub, { Size = UDim2.fromOffset(90, 26), Position = UDim2.new(0, 12, 1, -34) })
local keyHint = label(side, "LCtrl", 10, C.Sub, { Size = UDim2.fromOffset(60, 24), Position = UDim2.new(1, -70, 1, -33), Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Center })
corner(keyHint, 6); stroke(keyHint)

-- phần phải: tiêu đề trang, nút, tab phụ, nội dung
local right = new("Frame", { Size = UDim2.new(1, -176, 1, 0), Position = UDim2.fromOffset(176, 0), BackgroundTransparency = 1 }, body)
local pageTitle = label(right, "", 17, C.Text, { Size = UDim2.new(1, -240, 0, 22), Position = UDim2.fromOffset(16, 10), Font = Enum.Font.GothamBold })
local pageDesc = label(right, "", 11, C.Sub, { Size = UDim2.new(1, -240, 0, 16), Position = UDim2.fromOffset(16, 33) })
local chipRow = new("Frame", { Size = UDim2.fromOffset(210, 30), Position = UDim2.new(1, -222, 0, 14), BackgroundTransparency = 1 }, right)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }, chipRow)
local function chip(text, w, cb)
	local b = new("TextButton", { Size = UDim2.fromOffset(w, 30), BackgroundColor3 = C.Card, AutoButtonColor = false, Text = text, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.Text, BorderSizePixel = 0 }, chipRow)
	corner(b, 15); stroke(b)
	connect(b.MouseButton1Click, cb)
	return b
end
new("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, 58), BackgroundColor3 = C.Stroke, BorderSizePixel = 0 }, right)
local subBar = scroller(right, { Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 64), ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X })
hlist(subBar, 4)
local content = scroller(right, { Size = UDim2.new(1, -16, 1, -108), Position = UDim2.fromOffset(8, 102), ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y })
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, content)
new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 6) }, content)

------------------------------------------------------------------ TAB
local activeTab
local function applyFilter()
	local q = vnLower(((searchBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")))
	local searching = q ~= ""
	for _, t in ipairs(Library._tabs) do t.page.Visible = searching or (t == activeTab) end
	for _, r in ipairs(Library._rows) do r.frame.Visible = (not searching) or (string.find(r.text, q, 1, true) ~= nil) end
	for _, s in ipairs(Library._secs) do
		local any = searching or s.tab.sub == nil or s.tab.sub == s
		if searching then
			any = false
			for _, r in ipairs(s.rows) do if r.frame.Visible then any = true break end end
		end
		s.wrap.Visible = any
		s.body.Visible = searching or not s.closed
	end
end
local function buildSubTabs(t)
	for _, c in ipairs(subBar:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
	local function pill(text, sec, order)
		local on = t.sub == sec
		local b = new("TextButton", { Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = on and C.Pill or C.Card, AutoButtonColor = false, Text = text, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = on and C.Text or C.Sub, BorderSizePixel = 0, LayoutOrder = order }, subBar)
		corner(b, 13); stroke(b)
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, b)
		b.MouseButton1Click:Connect(function() t.sub = sec; buildSubTabs(t); applyFilter(); content.CanvasPosition = Vector2.new(0, 0) end)
	end
	pill("Tất cả", nil, 0)
	for i, s in ipairs(t.secs) do pill(s.title, s, i) end
end
local function selectTab(t)
	activeTab = t
	for _, x in ipairs(Library._tabs) do
		x.btn.BackgroundTransparency = (x == t) and 0 or 1
		x.bar.Visible = x == t
	end
	pageTitle.Text = t.name
	pageDesc.Text = #t.secs .. " nhóm chức năng"
	buildSubTabs(t)
	applyFilter()
	content.CanvasPosition = Vector2.new(0, 0)
end
connect(searchBox:GetPropertyChangedSignal("Text"), applyFilter)
connect(logoBtn.MouseButton1Click, function() setVisible(false) end)
-- số công tắc đang bật trên từng tab
connect(countLabel:GetPropertyChangedSignal("Text"), function()
	for _, t in ipairs(Library._tabs) do
		local n = 0
		for _, k in ipairs(t.keys) do if Library.Flags[k] == true then n = n + 1 end end
		t.badge.Text = tostring(n); t.badge.Visible = n > 0
	end
end)

local Section = {}
Section.__index = Section

function Library:AddTab(id, icon)
	local name = TAB_NAMES[id] or id
	local order = #Library._tabs + 1
	local btn = new("TextButton", { Size = UDim2.new(1, -4, 0, 34), BackgroundColor3 = C.Pill, BackgroundTransparency = 1, AutoButtonColor = false, Text = "", LayoutOrder = order, BorderSizePixel = 0 }, tabBar)
	corner(btn, 9)
	local bar = new("Frame", { Size = UDim2.new(0, 2, 1, -14), Position = UDim2.fromOffset(0, 7), BackgroundColor3 = C.Accent, BorderSizePixel = 0, Visible = false }, btn)
	label(btn, icon, 13, C.Text, { Size = UDim2.fromOffset(22, 34), Position = UDim2.fromOffset(8, 0), TextXAlignment = Enum.TextXAlignment.Center })
	label(btn, name, 12, C.Text, { Size = UDim2.new(1, -62, 1, 0), Position = UDim2.fromOffset(36, 0) })
	local badge = label(btn, "0", 10, C.Accent, { Size = UDim2.fromOffset(22, 18), Position = UDim2.new(1, -28, 0.5, -9), BackgroundTransparency = 0, BackgroundColor3 = C.OnRow, TextXAlignment = Enum.TextXAlignment.Center, Visible = false })
	corner(badge, 9)
	local page = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = order }, content)
	local t = { id = id, name = name, btn = btn, bar = bar, badge = badge, page = page, order = 0, secs = {}, keys = {}, cols = {}, load = { 0, 0 } }
	for i = 1, 2 do
		t.cols[i] = new("Frame", { Size = UDim2.new(0.5, -5, 0, 0), Position = UDim2.new((i - 1) * 0.5, (i - 1) * 5, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, page)
		new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, t.cols[i])
	end
	Library._tabs[order] = t
	connect(btn.MouseButton1Click, function() selectTab(t) end)
	return t
end

function Library:AddSection(tab, icon, title, count)
	tab.order = tab.order + 1
	local col = (tab.load[1] <= tab.load[2]) and 1 or 2
	tab.load[col] = tab.load[col] + (count or 1) + 1
	local wrap = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.Card, BorderSizePixel = 0, LayoutOrder = tab.order }, tab.cols[col])
	corner(wrap, 12); stroke(wrap)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, wrap)
	local head = new("TextButton", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Text = "", LayoutOrder = 1 }, wrap)
	label(head, title, 12, C.Text, { Size = UDim2.new(1, -78, 1, 0), Position = UDim2.fromOffset(12, 0), Font = Enum.Font.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd })
	local info = label(head, (count or 0) .. " mục ⌄", 10, C.Sub, { Size = UDim2.fromOffset(60, 34), Position = UDim2.new(1, -70, 0, 0), Font = Enum.Font.Code, TextXAlignment = Enum.TextXAlignment.Right })
	new("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = C.Stroke, BorderSizePixel = 0 }, head)
	local card = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2 }, wrap)
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, card)
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, card)
	local s = setmetatable({ card = card, body = card, wrap = wrap, title = title, rows = {}, n = 0, tab = tab }, Section)
	connect(head.MouseButton1Click, function()
		s.closed = not s.closed
		card.Visible = not s.closed
		info.Text = (count or 0) .. (s.closed and " mục ›" or " mục ⌄")
	end)
	tab.secs[#tab.secs + 1] = s
	Library._secs[#Library._secs + 1] = s
	return s
end

local function mkRow(sec, h, searchText)
	sec.n = sec.n + 1
	local r = new("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = C.Row, BorderSizePixel = 0, LayoutOrder = sec.n }, sec.card)
	corner(r, 9)
	local rec = { frame = r, text = vnLower(searchText or "") }
	sec.rows[#sec.rows + 1] = rec
	Library._rows[#Library._rows + 1] = rec
	return r
end
local function rowLabel(r, text, rightW)
	return label(r, text, 12, C.Text, { Size = UDim2.new(1, -(rightW or 60), 1, 0), Position = UDim2.fromOffset(10, 0), TextWrapped = true })
end

function Section:AddToggle(key, text, default)
	local r = mkRow(self, 44, text); rowLabel(r, text, 64)
	local sw = new("TextButton", { Size = UDim2.fromOffset(40, 22), Position = UDim2.new(1, -48, 0.5, -11), BackgroundColor3 = C.Off, AutoButtonColor = false, Text = "", BorderSizePixel = 0 }, r)
	corner(sw, 11); stroke(sw)
	local dot = new("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = C.Text, BorderSizePixel = 0 }, sw)
	corner(dot, 8)
	local function paint()
		local v = Library.Flags[key] == true
		sw.BackgroundColor3 = v and C.Accent or C.Off
		r.BackgroundColor3 = v and C.OnRow or C.Row
		dot.BackgroundColor3 = v and C.Dark or C.Sub
		dot.Position = UDim2.fromOffset(v and 21 or 3, 3)
	end
	local function set(v) Library.Flags[key] = v and true or false; paint(); fire(key, v and true or false) end
	connect(sw.MouseButton1Click, function() set(not Library.Flags[key]) end)
	self.tab.keys[#self.tab.keys + 1] = key
	Library._setters[key] = set; Library.Defaults[key] = default or false; Library._toggles[key] = true
	Library._refresh[#Library._refresh + 1] = paint
	Library.Flags[key] = restore(key, default or false); paint(); fire(key, Library.Flags[key])
end

function Section:AddSlider(key, text, min, max, default)
	local r = mkRow(self, 58, text)
	new("TextLabel", { Size = UDim2.new(0.75, -10, 0, 28), Position = UDim2.fromOffset(10, 4), BackgroundTransparency = 1, Text = text, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = C.Text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, r)
	local val = new("TextLabel", { Size = UDim2.new(0.3, -14, 0, 28), Position = UDim2.new(0.7, 0, 0, 4), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Right }, r)
	local bar = new("Frame", { Size = UDim2.new(1, -36, 0, 6), Position = UDim2.new(0, 18, 0, 42), BackgroundColor3 = C.Pill, BorderSizePixel = 0 }, r)
	corner(bar, 3)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Accent, BorderSizePixel = 0 }, bar)
	corner(fill, 3)
	local knob = new("Frame", { Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, bar)
	corner(knob, 10)
	local function paint() fill.BackgroundColor3 = C.Accent end
	local function set(v)
		v = math.clamp(math.floor(v + 0.5), min, max)
		local a = (max > min) and (v - min) / (max - min) or 0
		fill.Size = UDim2.fromScale(a, 1); knob.Position = UDim2.fromScale(a, 0.5); val.Text = tostring(v)
		fire(key, v)
	end
	local sliding = false
	local function fromX(x) set(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)) end
	-- chỉ vùng quanh thanh trượt nhận chạm: vuốt để cuộn trang không còn làm đổi giá trị
	local hit = new("TextButton", { Size = UDim2.new(1, -12, 0, 30), Position = UDim2.new(0, 6, 0, 28), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2 }, r)
	connect(hit.InputBegan, function(i) if isPress(i) then sliding = true; content.ScrollingEnabled = false; fromX(i.Position.X) end end)
	connect(UIS.InputChanged, function(i) if sliding and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then fromX(i.Position.X) end end)
	connect(UIS.InputEnded, function(i) if sliding and isPress(i) then sliding = false; content.ScrollingEnabled = true end end)
	Library._setters[key] = set; Library.Defaults[key] = (default ~= nil) and default or min
	Library._refresh[#Library._refresh + 1] = paint
	set(restore(key, (default ~= nil) and default or min))
end

-- ô chọn: single hoặc multi (chọn nhiều, lưu dạng "Z,X,C")
function Section:AddDropdown(key, text, options, default, multi)
	local r = mkRow(self, 62, text); rowLabel(r, text, 20).Size = UDim2.new(1, -20, 0, 26)
	local btn = new("TextButton", {
		Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 27), BackgroundColor3 = C.Pill, AutoButtonColor = false,
		Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = C.Text, Text = "", TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, BorderSizePixel = 0,
	}, r)
	corner(btn, 8)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 26) }, btn)
	new("TextLabel", { Size = UDim2.fromOffset(24, 30), Position = UDim2.new(1, 22, 0, 0), AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 1, Text = "⌄", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = C.Sub }, btn)
	self.n = self.n + 1
	local list = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.Row, Visible = false, LayoutOrder = self.n, BorderSizePixel = 0 }, self.card)
	corner(list, 10)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local picked, marks = {}, {}
	local function csv() local t = {}; for _, o in ipairs(options) do if picked[tostring(o)] then t[#t + 1] = tostring(o) end end; return table.concat(t, ",") end
	local function show()
		if multi then
			local n = 0; for _ in pairs(picked) do n = n + 1 end
			btn.Text = (n == 0) and "Không" or ("Đã chọn " .. n)
		end
	end
	local function set(v)
		if multi then
			picked = {}
			for part in string.gmatch(tostring(v), "[^,]+") do picked[part] = true end
			for o, m in pairs(marks) do m.Visible = picked[o] == true end
			show(); fire(key, csv())
		else
			v = tostring(v)
			-- giá trị lạ (file cũ hoặc sửa tay) thì về mặc định
			if not DYNAMIC[key] and not table.find(options, v) then v = Library.Defaults[key] end
			btn.Text = v
			for o, m in pairs(marks) do m.Visible = (o == v) end
			list.Visible = false
			fire(key, v)
		end
	end
	local function build(opts)
		options = opts
		for _, c in ipairs(list:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		marks = {}
		for i, opt in ipairs(opts) do
			local o = new("TextButton", {
				Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Text = "   " .. tostring(opt), Font = Enum.Font.Gotham, TextSize = 14,
				TextColor3 = C.Text, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i, AutoButtonColor = false,
			}, list)
			marks[tostring(opt)] = new("TextLabel", { Size = UDim2.fromOffset(30, 38), Position = UDim2.new(1, -36, 0, 0), BackgroundTransparency = 1, Text = "✓", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = C.Accent, Visible = false }, o)
			connect(o.MouseButton1Click, function()
				if multi then picked[tostring(opt)] = not picked[tostring(opt)] or nil; marks[tostring(opt)].Visible = picked[tostring(opt)] == true; show(); fire(key, csv())
				else set(opt) end
			end)
		end
	end
	build(options)
	connect(btn.MouseButton1Click, function() list.Visible = not list.Visible end)
	Library._setters[key] = set
	local def = default
	if def == nil then def = multi and "" or options[1] end
	Library.Defaults[key] = def
	set(restore(key, def))
	Library._dd[key] = function(opts, keep)
		build(opts)
		local cur = Library.Flags[key]
		if multi then set(cur) elseif not table.find(opts, cur) then set(keep or opts[1] or "Không") else set(cur) end
	end
end

function Section:AddInput(key, text, default)
	local r = mkRow(self, 44, text); rowLabel(r, text, 110)
	local box = new("TextBox", {
		Size = UDim2.fromOffset(84, 30), Position = UDim2.new(1, -98, 0.5, -15), BackgroundTransparency = 1, Text = tostring(default), ClearTextOnFocus = false,
		Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Right,
	}, r)
	local function set(v) v = tonumber(v) or default; box.Text = tostring(v); fire(key, v) end
	connect(box.FocusLost, function() set(box.Text) end)
	Library._setters[key] = set; Library.Defaults[key] = default
	set(restore(key, default))
end

function Section:AddLink(title, desc, fn)
	self.n = self.n + 1
	local b = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.Row, LayoutOrder = self.n, BorderSizePixel = 0 }, self.card)
	corner(b, 10)
	new("UISizeConstraint", { MinSize = Vector2.new(0, 52) }, b)
	local inner = new("Frame", { Size = UDim2.new(1, -118, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, b)
	new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9) }, inner)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, inner)
	new("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = title, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = C.Link, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, LayoutOrder = 1 }, inner)
	if desc and desc ~= "" then
		new("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = desc, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, LayoutOrder = 2 }, inner)
	end
	-- nút "Click" vàng bóng, bo tròn, nằm bên phải hàng
	local btn = new("TextButton", { Size = UDim2.fromOffset(92, 32), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), BackgroundColor3 = Color3.fromRGB(255, 255, 255), AutoButtonColor = false, Text = "Click", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.fromRGB(62, 32, 10), BorderSizePixel = 0 }, b)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, btn)
	new("UIStroke", { Color = Color3.fromRGB(255, 226, 0), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, btn)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 160)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(252, 208, 80)), ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 170, 28)) }) }, btn)
	local rec = { frame = b, text = vnLower(title .. " " .. (desc or "")) }
	self.rows[#self.rows + 1] = rec; Library._rows[#Library._rows + 1] = rec
	connect(btn.MouseButton1Down, function() tween(btn, 0.08, { Size = UDim2.fromOffset(86, 30) }) end)
	connect(btn.MouseButton1Up, function() tween(btn, 0.15, { Size = UDim2.fromOffset(92, 32) }) end)
	connect(btn.MouseLeave, function() tween(btn, 0.15, { Size = UDim2.fromOffset(92, 32) }) end)
	connect(btn.MouseButton1Click, function() if fn then task.spawn(fn) end end)
end

local function shown(o) local a = o; while a and a ~= gui do if a:IsA("GuiObject") and not a.Visible then return false end a = a.Parent end return a == gui end
local function every(sec, fn)
	task.spawn(function() while gui.Parent do pcall(fn); task.wait(1.5) end end)
end
function Section:AddInfo(text, getter)
	local r = mkRow(self, 44, text); rowLabel(r, text, 150)
	local v = new("TextLabel", { Size = UDim2.new(0, 140, 1, 0), Position = UDim2.new(1, -154, 0, 0), BackgroundTransparency = 1, Text = "—", Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd }, r)
	every(self, function() if visible and shown(r) then local ok, s = pcall(getter); v.Text = (not ok and "Lỗi đọc") or (s ~= nil and tostring(s)) or "—" end end)
end
function Section:AddStatus(title, getter)
	local r = mkRow(self, 0, title)
	r.AutomaticSize = Enum.AutomaticSize.Y
	new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9) }, r)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, r)
	new("TextLabel", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = title, Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = C.Text, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1 }, r)
	local d = new("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = "—", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, LayoutOrder = 2 }, r)
	every(self, function() if visible and shown(r) then local ok, s = pcall(getter); d.Text = (not ok and ("Lỗi: " .. tostring(s))) or (s and tostring(s)) or "—" end end)
end
-- công tắc có thanh tiến độ (Lightning V2 / Control V2 ...)
function Section:AddProgress(key, text, getter)
	self:AddToggle(key, text, false)
	local rec = self.rows[#self.rows]
	rec.frame.Size = UDim2.new(1, 0, 0, 74)
	local lbl = rec.frame:FindFirstChildOfClass("TextLabel"); if lbl then lbl.Size = UDim2.new(1, -64, 0, 40) end
	new("TextLabel", { Size = UDim2.fromOffset(80, 20), Position = UDim2.fromOffset(14, 40), BackgroundTransparency = 1, Text = "Status", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Left }, rec.frame)
	local pct = new("TextLabel", { Size = UDim2.fromOffset(60, 20), Position = UDim2.new(1, -74, 0, 40), BackgroundTransparency = 1, Text = "0%", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Right }, rec.frame)
	local bar = new("Frame", { Size = UDim2.new(1, -28, 0, 4), Position = UDim2.new(0, 14, 0, 62), BackgroundColor3 = C.Pill, BorderSizePixel = 0 }, rec.frame)
	corner(bar, 2)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Accent, BorderSizePixel = 0 }, bar)
	corner(fill, 2)
	every(self, function() local p = math.clamp(tonumber(getter()) or 0, 0, 100); pct.Text = math.floor(p) .. "%"; fill.Size = UDim2.fromScale(p / 100, 1) end)
end

------------------------------------------------------------------ THÔNG BÁO (góc dưới phải, mờ dần + trượt)
local toastHolder = new("Frame", { Size = UDim2.fromOffset(340, 400), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), BackgroundTransparency = 1 }, gui)
new("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, toastHolder)
local toastN = 0
function Library:Notify(title, text, dur)
	if closed then return end
	toastN = toastN + 1
	text = tostring(text or "")
	-- đo chữ để thông báo lỗi dài không bị cắt mất
	local ok, size = pcall(function() return TextService:GetTextSize(text, 13, Enum.Font.Gotham, Vector2.new(264, 400)) end)
	local textH = math.clamp(ok and size.Y + 4 or 40, 22, 96)
	local h = math.max(64, 40 + textH)
	local wrap = new("Frame", { Size = UDim2.fromOffset(340, h), BackgroundTransparency = 1, LayoutOrder = toastN }, toastHolder)
	local card = new("CanvasGroup", { Size = UDim2.fromOffset(340, h), Position = UDim2.fromOffset(0, 28), BackgroundColor3 = Color3.fromRGB(18, 18, 20), BackgroundTransparency = 0.1, GroupTransparency = 1, BorderSizePixel = 0 }, wrap)
	corner(card, 12)
	new("UIStroke", { Color = C.Stroke, Thickness = 1 }, card)
	corner(new("ImageLabel", { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, Image = LOGO, ScaleType = Enum.ScaleType.Crop }, card), 18)
	new("TextLabel", { Size = UDim2.new(1, -66, 0, 22), Position = UDim2.fromOffset(60, 9), BackgroundTransparency = 1, Text = title or "Obito Uchiha", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = C.Text, TextXAlignment = Enum.TextXAlignment.Left }, card)
	new("TextLabel", { Size = UDim2.new(1, -66, 0, textH), Position = UDim2.fromOffset(60, 31), BackgroundTransparency = 1, Text = text, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = C.Sub, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd }, card)
	TweenService:Create(card, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(0, 0), GroupTransparency = 0 }):Play()
	task.delay(dur or 3, function()
		if not wrap.Parent then return end
		TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(0, 18), GroupTransparency = 1 }):Play()
		task.wait(0.32)
		if wrap.Parent then TweenService:Create(wrap, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = UDim2.fromOffset(340, 0) }):Play() end
		task.wait(0.3)
		if wrap.Parent then wrap:Destroy() end
	end)
end

------------------------------------------------------------------ LOGO NỔI (không viền, kéo được)
local floatBtn = new("ImageButton", { Size = UDim2.fromOffset(50, 50), Position = UDim2.fromOffset(14, 110), BackgroundColor3 = C.Bg, Image = LOGO, ScaleType = Enum.ScaleType.Crop, AutoButtonColor = false, BorderSizePixel = 0 }, gui)
corner(floatBtn, 25)
new("UIStroke", { Color = C.Accent, Thickness = 2 }, floatBtn)
do
	local down, moved, sp, si
	connect(floatBtn.InputBegan, function(i) if isPress(i) then down, moved, sp, si = true, false, floatBtn.Position, i.Position end end)
	connect(UIS.InputChanged, function(i)
		if down and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - si
			if d.Magnitude > 6 then moved = true end
			if moved then floatBtn.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y) end
		end
	end)
	connect(UIS.InputEnded, function(i) if down and isPress(i) then down = false; if not moved then Library:Toggle() end end end)
end

------------------------------------------------------------------ HÀM THẬT (bay, dịch chuyển, server)
local function char() return LP.Character end
local function hrp() local c = char(); return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c = char(); return c and c:FindFirstChildOfClass("Humanoid") end
local function dataVal(n) local d = LP:FindFirstChild("Data"); local v = d and d:FindFirstChild(n); return v and v.Value end

local curTween
local function stopFly()
	local t = curTween
	curTween = nil
	if t then pcall(function() t:Cancel() end) end
end
-- chỉ BAY (tween tuyến tính theo tốc độ bay), không dịch chuyển tức thời. done(đã_tới_nơi)
local function flyTo(cf, done, owner)
	local r = hrp(); if not r then return nil end
	if typeof(cf) ~= "CFrame" then Library:Notify("Di chuyển", "Địa điểm không hợp lệ (không phải CFrame)", 4) return nil end
	local p = cf.Position
	if p.X ~= p.X or p.Y ~= p.Y or p.Z ~= p.Z or p.Magnitude > 1e6 or p.Magnitude < 1 then
		Library:Notify("Di chuyển", "Tọa độ không xác định/không hợp lệ - đã huỷ lệnh bay", 4)
		Library.LogErr("flyTo", "tọa độ không hợp lệ " .. tostring(p))
		return nil
	end
	owner = owner or "UI"
	local TM = Library.TM
	if not TM.claim("move", owner) then Library:Notify("Di chuyển", "Đang có lệnh di chuyển ưu tiên cao hơn (" .. tostring(TM.holder("move")) .. ")", 3) return nil end
	stopFly()
	local sp = math.max(Library.Flags.FlySpeed or 175, 20)
	local dist = (r.Position - p).Magnitude
	local mine = TweenService:Create(r, TweenInfo.new(dist / sp, Enum.EasingStyle.Linear), { CFrame = cf })
	curTween = mine
	mine.Completed:Connect(function(state)
		if curTween == mine then curTween = nil; TM.release("move", owner) elseif curTween == nil then TM.release("move", owner) end
		if done then done(state == Enum.PlaybackState.Completed) end
	end)
	mine:Play()
	if owner == "UI" then task.spawn(function() while curTween == mine do TM.claim("move", "UI"); task.wait(1) end end) end
	return mine
end
local function listNames(folder)
	local t = {}
	if folder then for _, c in ipairs(folder:GetChildren()) do t[#t + 1] = c.Name end end
	table.sort(t)
	if #t == 0 then t[1] = "Không" end
	return t
end
local function mapFolder() return workspace:FindFirstChild("Map") end
local function npcFolder() return workspace:FindFirstChild("NPCs") end
local function pivotOf(inst)
	if inst:IsA("BasePart") then return inst.CFrame end
	if inst:IsA("Model") then
		local cf = inst:GetPivot()
		-- model rỗng (chưa tải) trả về gốc toạ độ: coi là không hợp lệ
		if cf.Position.Magnitude > 1 or inst:FindFirstChildWhichIsA("BasePart", true) then return cf end
	end
end

local function commF(arg)
	local ok, err = pcall(function() return game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer(arg) end)
	Library:Notify("Dịch chuyển", ok and "Đã gửi yêu cầu chuyển biển (game có thể từ chối nếu chưa đủ cấp)" or ("Lỗi: " .. tostring(err)), 4)
end

-- server đã vào được nhớ 30 phút (ghi file vì script mất bộ nhớ sau khi đổi server)
local SERVERS_FILE = FOLDER .. "/servers.txt"
local visited, hopping = {}, false
if canFile then
	pcall(function()
		for id, at in string.gmatch(readfile(SERVERS_FILE), "([^%s]+) (%d+)") do
			if os.time() - tonumber(at) < 1800 then visited[id] = tonumber(at) end
		end
	end)
end
local function saveVisited()
	if not canFile then return end
	local out = {}
	for id, at in pairs(visited) do out[#out + 1] = id .. " " .. at end
	ensureFolder()
	pcall(writefile, SERVERS_FILE, table.concat(out, "\n"))
end
local function fetchServers(order, cursor)
	local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&limit=100"):format(game.PlaceId, order)
	if cursor then url = url .. "&cursor=" .. HttpService:UrlEncode(cursor) end
	local why
	for attempt = 1, 3 do
		local ok, res = pcall(function() return HttpService:JSONDecode(game:HttpGet(url)) end)
		if ok and type(res) == "table" and type(res.data) == "table" then return res end
		if not ok then why = tostring(res)
		else why = (type(res) == "table" and res.errors and res.errors[1] and res.errors[1].message) or "phản hồi không hợp lệ" end
		if attempt < 3 then task.wait(attempt * 2) end
	end
	return nil, tostring(why)
end
local function hop(order)
	if hopping then Library:Notify("Server", "Đang tìm hoặc chuyển server rồi, chờ chút…", 3) return end
	hopping = true
	Library:Notify("Server", "Đang tìm server…", 3)
	task.spawn(function()
		visited[game.JobId] = os.time()
		local cursor, skipped = nil, 0
		for _ = 1, 5 do -- tối đa 5 trang (500 server)
			local res, why = fetchServers(order, cursor)
			if closed then return end
			if not res then hopping = false; Library:Notify("Server", "Không lấy được danh sách: " .. why, 6) return end
			for _, s in ipairs(res.data) do
				if s.id ~= game.JobId and (tonumber(s.playing) or math.huge) < (tonumber(s.maxPlayers) or 0) then
					if visited[s.id] then
						skipped = skipped + 1
					else
						visited[s.id] = os.time(); saveVisited()
						local ok, err = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, LP) end)
						if ok then
							Library:Notify("Server", "Đang chuyển sang server " .. s.playing .. "/" .. s.maxPlayers .. " người", 4)
							task.delay(15, function() hopping = false end)
						else hopping = false; Library:Notify("Server", "Không chuyển được: " .. tostring(err), 6) end
						return
					end
				end
			end
			cursor = res.nextPageCursor
			if type(cursor) ~= "string" then break end
		end
		hopping = false
		if skipped > 0 then
			table.clear(visited); saveVisited()
			Library:Notify("Server", "Đã vào hết server còn chỗ - đã xoá lịch sử, bấm lại", 5)
		else
			Library:Notify("Server", "Không có server nào còn chỗ", 4)
		end
	end)
end
connect(TeleportService.TeleportInitFailed, function(player, _, message)
	if player ~= LP then return end
	hopping = false
	Library:Notify("Server", "Vào server thất bại: " .. tostring(message), 6)
end)
local function rejoin()
	local ok, err = pcall(function()
		if #Players:GetPlayers() > 1 then TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
		else TeleportService:Teleport(game.PlaceId, LP) end
	end)
	Library:Notify("Server", ok and "Đang vào lại…" or ("Không vào lại được: " .. tostring(err)), 4)
end

-- vòng lặp nền: một lỗi không còn làm vòng lặp chết âm thầm trong khi công tắc vẫn sáng
local function loop(key, interval, fn)
	task.spawn(function()
		while gui.Parent do
			local ok, err = pcall(fn)
			Library.Beat[key] = { at = os.clock(), every = interval }
			if ok then Library.Errors[key] = nil else Library:ReportError(key, err) end
			task.wait(interval)
		end
	end)
end

------------------------------------------------------------------ DỌN DẸP (đăng ký sớm: chạy lại script giữa chừng vẫn gỡ được bản cũ)
function Library:Destroy()
	if closed then return end
	self.Destroying = true
	-- ghi cấu hình TRƯỚC khi tắt công tắc, rồi khoá lại để không bị ghi đè bằng trạng thái đã tắt
	if autosave then writeConfig(self.Flags) end
	closed = true
	-- tắt mọi công tắc (khôi phục ánh sáng, dừng bay, xoá ESP...) trước khi gỡ menu
	for k in pairs(self._toggles) do
		self.Flags[k] = false
		for _, fn in ipairs(self._listeners[k] or {}) do pcall(fn, false) end
	end
	for _, fn in ipairs(self._cleanups) do pcall(fn) end
	for _, c in ipairs(self._conns) do pcall(function() c:Disconnect() end) end
	stopFly()
	pcall(function() RunService:Set3dRenderingEnabled(true) end)
	pcall(function() local vu = game:GetService("VirtualUser"); vu:CaptureController(); vu:Button1Up(Vector2.new(1280, 672)) end) -- nhả nút chuột ảo
	if gui then gui:Destroy() end
	genv.ObitoUchihaUI = nil
end
genv.ObitoUchihaUI = Library

------------------------------------------------------------------ ĐỊNH NGHĨA MENU (khóa theo file config mẫu)
local T = function(k, t, d) return { "T", k, t, d } end
local S = function(k, t, a, b, d) return { "S", k, t, a, b, d } end
local D = function(k, t, o, d) return { "D", k, t, o, d } end
local M = function(k, t, o, d) return { "M", k, t, o, d } end
local I = function(k, t, d) return { "I", k, t, d } end
local L = function(t, d, f) return { "L", t, d, f } end
local N = function(t, g) return { "N", t, g } end
local Z = function(t, g) return { "Z", t, g } end
local P = function(k, t, g) return { "P", k, t, g } end
local WEAPONS = { "Melee", "Sword", "Gun", "Blox Fruit" }

-- mua đồ trong shop (chỉ chạy khi bấm nút)
local function buy(label, ...)
	local a = table.pack(...)
	local ok, r = pcall(function() return game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer(table.unpack(a, 1, a.n)) end)
	Library:Notify("Cửa hàng", label .. (ok and (" → server trả về: " .. tostring(r)) or (" lỗi: " .. tostring(r))), 4)
end

------------------------------------------------------------------ HÀM CHO CÁC TAB MỚI
-- Mục không có logic được gắn "(chưa có)" và tự tắt lại khi bật, để công tắc không sáng giả.
local STUBS = {}
local ST = function(k, t) STUBS[#STUBS + 1] = k; return { "T", k, t .. " (chưa có)", false } end
local SD = function(k, t, o, d) return { "D", k, t .. " (chưa có)", o, d } end
local SS = function(k, t, a, b, d) return { "S", k, t .. " (chưa có)", a, b, d } end

-- tìm vật thể theo tên (Map, NPCs, workspace) rồi BAY tới; không bịa toạ độ, không thấy thì báo
local function findNamed(pats, folders)
	local function matches(n)
		n = n:lower()
		for _, p in ipairs(pats) do if n:find(p, 1, true) then return true end end
	end
	for _, root in ipairs(folders or { mapFolder(), npcFolder(), workspace }) do
		if root then
			for _, c in ipairs(root:GetChildren()) do
				if (c:IsA("Model") or c:IsA("BasePart")) and matches(c.Name) then
					local cf = pivotOf(c); if cf then return cf, c.Name end
				end
			end
		end
	end
	local m = mapFolder()
	if m then
		for _, d in ipairs(m:GetDescendants()) do
			if (d:IsA("Model") or d:IsA("BasePart")) and matches(d.Name) then
				local cf = pivotOf(d); if cf then return cf, d.Name end
			end
		end
	end
end
local function goFind(label, pats, folders)
	local cf, nm = findNamed(pats, folders)
	if not cf then Library:Notify(label, "Không tìm thấy trong map (có thể ở Biển khác hoặc chưa tải tới gần).", 4) return end
	Library:Notify(label, "Đang bay tới: " .. nm, 3)
	flyTo(cf + Vector3.new(0, 6, 0))
end
local function stopAllFly() stopFly(); Library:Set("Fly", false); Library:Set("TeleportToIsland", false); Library:Set("TeleportToNPC", false) end

local RS0 = game:GetService("ReplicatedStorage")
local eliteCache, eliteAt = "—", -100
local function eliteProgress()
	if os.clock() - eliteAt > 15 then
		eliteAt = os.clock()
		task.spawn(function()
			local ok, r = pcall(function() return RS0.Remotes.CommF_:InvokeServer("EliteHunter", "Progress") end)
			if ok and r ~= nil then eliteCache = tostring(r) end
		end)
	end
	return eliteCache
end
local function fmtTime(t) t = math.floor(t); return string.format("%d giờ %d phút %d giây", t // 3600, (t % 3600) // 60, t % 60) end
local function awakenedStatus()
	local e = workspace:FindFirstChild("Enemies")
	local n, names = 0, {}
	if e then for _, c in ipairs(e:GetChildren()) do if c.Name:lower():find("awakened", 1, true) then n = n + 1; names[#names + 1] = c.Name end end end
	return n > 0 and ("Đang có: " .. table.concat(names, ", ")) or "Chưa thấy Boss thức tỉnh"
end
local function boatNames()
	local t, b = {}, workspace:FindFirstChild("Boats")
	if b then for _, c in ipairs(b:GetChildren()) do t[#t + 1] = c.Name end end
	if #t == 0 then t[1] = "Không" end
	return t
end
local function playerNames()
	local t = {}
	for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then t[#t + 1] = p.Name end end
	if #t == 0 then t[1] = "Không" end
	return t
end
local function findLeviathan()
	for _, root in ipairs({ workspace:FindFirstChild("SeaBeasts"), workspace:FindFirstChild("Enemies") }) do
		if root then for _, c in ipairs(root:GetChildren()) do if c.Name:lower():find("leviathan", 1, true) then local cf = pivotOf(c); if cf then return cf, c.Name end end end end
	end
end
local function heartStatus()
	for _, holder in ipairs({ LP:FindFirstChildOfClass("Backpack"), char() }) do
		if holder then for _, t in ipairs(holder:GetChildren()) do if t.Name:lower():find("leviathan heart", 1, true) then return "Đang có trong túi" end end end
	end
	return "Chưa thấy trong túi"
end

local DEF = {
	{ id = "home", icon = "🏠", sections = {
		{ "📊", "Thống Kê Máy Chủ", {
			N("Place Id", function() return game.PlaceId end),
			N("Biển", function() return SEA > 0 and ("Biển " .. SEA) or "Không rõ" end),
			N("Players", function() return #Players:GetPlayers() .. " / " .. Players.MaxPlayers end),
			N("Tuổi Máy Chủ", function() return fmtTime(workspace.DistributedGameTime) end),
			N("Thời Gian Phiên", function() local t = math.floor(time()); return string.format("%d phút %d giây", t // 60, t % 60) end),
		} },
		{ "📈", "Dashboard Tổng Hợp", {
			Z("Tiến Độ Tổng (Progress Manager)", function() return Library.Dash and Library.Dash.Progress() or "—" end),
			Z("Hiệu Suất Phiên", function() return Library.Dash and Library.Dash.Perf() or "—" end),
			Z("Farm / Quest / Mục Tiêu", function() return Library.Dash and Library.Dash.Farm() or "—" end),
			Z("Thời Gian Chạy Từng Chức Năng", function() return Library.Dash and Library.Dash.Uptime() or "—" end),
			Z("Lịch Sử Lỗi / Lý Do Thất Bại", function() return Library.Dash and Library.Dash.Errors() or "—" end),
			Z("Kho Nguyên Liệu", function() return Library.Dash and Library.Dash.Materials() or "—" end),
		} },
		{ "🛰", "Hệ Thống Theo Dõi", {
			T("EventNotify", "Thông Báo Khi Sự Kiện Bắt Đầu/Kết Thúc", true),
			Z("Update Checker", function() return Library.Reports and Library.Reports.UpdateChecker() or "—" end),
			Z("Server Info", function() return Library.Reports and Library.Reports.ServerInfo() or "—" end),
			Z("Event Timer", function() return Library.Reports and Library.Reports.EventTimer() or "—" end),
			Z("Bảng Trạng Thái Sự Kiện", function() return Library.Reports and Library.Reports.EventTable() or "—" end),
			Z("Lịch Sử Sự Kiện", function() return Library.Reports and Library.Reports.EventHistory() or "—" end),
			Z("Error Dashboard", function() return Library.Reports and Library.Reports.ErrorDash() or "—" end),
			Z("Quy Trình Khởi Động", function() return Library.Reports and Library.Reports.Boot() or "—" end),
			Z("Dashboard Health (vòng cập nhật)", function() return Library.Reports and Library.Reports.Health() or "—" end),
			Z("Feature Audit (lệch trạng thái / rò rỉ)", function() return Library.Reports and Library.Reports.Audit() or "—" end),
			Z("TaskManager (ai đang giữ di chuyển/mục tiêu)", function() return Library.Reports and Library.Reports.TaskManager() or "—" end),
			Z("Kiểm Tra Cấu Hình", function() return Library.Reports and Library.Reports.Config() or "—" end),
			Z("Kiểm Tra Giao Diện / Điện Thoại", function() return Library.Reports and Library.Reports.UI() or "—" end),
		} },
		{ "👤", "Thống Kê Nhân Vật", {
			N("Cấp Độ", function() return dataVal("Level") end),
			N("Tộc", function() return dataVal("Race") end),
			N("Beli", function() return dataVal("Beli") end),
			N("Fragments", function() return dataVal("Fragments") end),
			N("Điểm Chưa Cộng", function() return dataVal("Points") end),
			N("Elite Progress", eliteProgress),
			N("Ken Level", function() local v, n = nil, nil; if Library.KenValue then v, n = Library.KenValue() end; return v and (n .. " = " .. v) or "không đọc được (xem Diagnose > Data)" end),
			N("Máu", function() local h = hum(); return h and (math.floor(h.Health) .. " / " .. math.floor(h.MaxHealth)) end),
		} },
		{ "🧾", "Trạng Thái Chức Năng", { Z("Đang bật / lỗi", function() return Library.FeatureReport and Library.FeatureReport() or "—" end) } },
		{ "⭐", "Sự Kiện", {
			N("Mystic Island", function() local m = mapFolder(); return (m and m:FindFirstChild("MysticIsland")) and "Đang có" or "Chưa có" end),
			N("Prehistoric Island", function() local m = mapFolder(); return (m and m:FindFirstChild("PrehistoricIsland")) and "Đang có" or "Chưa có" end),
		} },
	} },
	{ id = "settings", icon = "🔧", sections = {
		{ "⚔", "Cài Đặt Vũ Khí", {
			D("FarmWeapon", "Chọn Vũ Khí", WEAPONS, "Melee"), T("AutoClick", "Auto Click", false),
			T("FastAttack", "Fast Attack (Võ / Kiếm, chỉ quái)", false), S("AttackRange", "Tầm Fast Attack", 20, 60, 55),
			T("DoubleAttack", "Double Attack", false),
		} },
		{ "🍇", "Blox Fruit", {
			T("FruitM1", "Use Blox Fruit M1 Attack", false),
			T("UseSkillsM1", "Use Skills + M1", false),
			M("SkillKeys", "Phím Kỹ Năng", { "Z", "X", "C", "V", "F" }, "Z,X,C,V"),
			T("DoubleDamage", "Double Damage", false),
		} },
		{ "🐉", "Dragonstorm", {
			T("DragonstormAttack", "Attack with Dragonstorm Gun", false),
			T("DragonstormKillAura", "Kill Aura bằng Dragonstorm", false),
			T("DragonstormKillAuraFast", "Kill Aura Dragonstorm nhanh", false),
			S("KillAuraRange", "Tầm Kill Aura", 30, 1000, 300),
			Z("Trạng Thái Cài Đặt Farm", function() return Library.SettingFarm and Library.SettingFarm.Status() or "—" end),
		} },
		{ "🧍", "Cài Đặt Nhân Vật", {
			T("AllowPvP", "Allow Attacking Players", false),
			T("AutoUseBuso", "Tự Động Sử Dụng Buso", true), T("AutoUseKen", "Tự Động Sử Dụng Ken (gửi phím E)", false),
			T("AutoStats", "Tự Động Cộng Điểm", false), D("StatTarget", "Cộng Điểm Vào", { "Melee", "Defense", "Sword", "Gun", "Demon Fruit" }, "Melee"),
		} },
		{ "📏", "Khoảng Cách Đứng Đánh", { S("Distance_Y", "Khoảng Cách Y", -50, 100, 15) } },
		{ "🧲", "Gom Quái", { T("BringMob", "Gom Quái", true), S("BringMobCount", "Số Quái Gom", 1, 40, 8) } },
		{ "📍", "Di Chuyển", { S("FlySpeed", "Tốc Độ Bay", 50, 350, 175), T("Fly", "Bay (Điều Khiển Bằng Joystick)", false) } },
		{ "🎯", "Bộ Lọc Mục Tiêu", {
			T("FarmCustomMobs", "Farm Theo Danh Sách Quái Tùy Chỉnh (bỏ qua quest)", false), I("CustomMobList", "Danh sách quái (phẩy ngăn cách)", "Bandit"),
			S("MobLevelMin", "Cấp Quái Tối Thiểu", 0, 2800, 0), S("MobLevelMax", "Cấp Quái Tối Đa (0 = không giới hạn)", 0, 2800, 0),
			D("MobPriority", "Mục Tiêu Ưu Tiên", { "Gần nhất", "Máu thấp nhất", "Máu cao nhất", "Cấp cao nhất" }, "Gần nhất"),
		} },
	} },
	{ id = "farm", icon = "⚔", sections = {
		{ "⚔", "Farm", {
			T("AutoFarmLevel", "Tự Động Farm Cấp Độ", false), T("AutoKillMonster", "Tự Động Đánh Quái Gần Nhất", false),
			T("AutoFarmBone", "Farm Bone (tự nhận quest Haunted Castle)", false), D("BoneMob", "Chọn Quái Bone", { "Tự Động", "Demonic Soul", "Posessed Mummy" }, "Tự Động"), T("AutoRandomBone", "Random Bone Tự Động", false), Z("Farm Bone Status", function() return Library.Reports and Library.Reports.BoneFarm() or "—" end),
		} },
		{ "📊", "Trạng Thái Farm", {
			Z("Báo Cáo Farm", function() return Library.Dash and Library.Dash.Farm() or "—" end),
			Z("Farm Progress", function() return Library.Reports and Library.Reports.FarmProgress() or "—" end),
			Z("Quest Status", function() return Library.Reports and Library.Reports.Quest() or "—" end),
		} },
		{ "💰", "Beli & Material", { T("AutoMasteryItem", "Tự Động Farm Độ Thành Thạo Vật Phẩm", false), T("AutoFarmBeli", "Tự Động Farm Beli", false), T("HopFarmBeli", "Nhảy Server Farm Beli", false), T("AutoFarmMaterial", "Tự Động Farm Nguyên Liệu", false), D("MaterialTarget", "Nguyên Liệu Cần Farm", { "Bones", "Fish Tail", "Magma Ore", "Mystic Droplet", "Vampire Fang", "Demonic Wisp", "Gunpowder", "Radioactive Material", "Ectoplasm", "Conjured Cocoa" }, "Bones"), S("MasteryTarget", "Mastery Mục Tiêu", 1, 600, 600), Z("Nguyên Liệu Còn Thiếu", function() return Library.MatReport and Library.MatReport() or "—" end), Z("Mastery Manager", function() return Library.Dash and Library.Dash.Mastery() or "—" end), Z("Điều Kiện Võ", function() return Library.Dash and Library.Dash.Styles() or "—" end), Z("Fruit Manager", function() return Library.Dash and Library.Dash.Fruit() or "—" end), Z("Fish Collection", function() return Library.Reports and Library.Reports.FishCollection() or "—" end), Z("Bait Inventory", function() return Library.Reports and Library.Reports.BaitInventory() or "—" end), Z("Mastery Progress", function() return Library.Reports and Library.Reports.MasteryProgress() or "—" end), Z("Material Requirement Tracker", function() return Library.Reports and Library.Reports.MatTracker() or "—" end), Z("Nguyên Liệu Theo Sea", function() return Library.Reports and Library.Reports.MatBySea() or "—" end), S("MaterialGoal", "Mục Tiêu Số Lượng Nguyên Liệu", 1, 500, 50), I("MasteryWeaponName", "Tên Vũ Khí Nâng Mastery (trống = đang cầm)", "") } },
		{ "🏯", "Dojo", { T("DojoResume", "Tiếp Tục Lại Khi Luyện Dojo", false) } },
		{ "👁", "Ken", { Z("Dojo / Ken", function() return Library.DojoReport and Library.DojoReport() or "—" end),  T("AutoKenV2", "Tự Động Nâng Cấp Ken V2", false), T("AutoFarmKen", "Tự Động Farm Ken", false), T("RejoinFarmKen", "Vào Lại Server Farm Ken", false) } },
	} },
	{ id = "boss", icon = "👹", sections = {
		{ "👑", "Tyrant", {
			T("AutoFarmTyrant", "Auto Farm Tyrant", false), T("AcceptQuestTyrant", "Accept Quest: Defeat Tyrant of the Skies", false), T("HopFindTyrant", "Hop Find Tyrant", false),
		} },
		{ "🎂", "Cake Prince", { T("AutoFarmCakePrince", "Auto Farm Cake Prince", false) } },
		{ "🎂", "Farm Nâng Cao", { T("FarmCakeQuest", "Auto Quest Cake Prince (nhận quest Cake)", false), D("CakeMob", "Chọn Quái Cake", { "Tự Động", "Baking Staff", "Head Baker" }, "Tự Động") } },
		{ "👊", "Boss Indra", { T("AutoRipIndra", "Tự Động Rip Indra", false), T("FarmEliteIndra", "Farm Elite + Indra", false), T("HopFarmEliteIndra", "Đổi Server Tìm Indra", false) } },
		{ "☠", "Boss Thức Tỉnh", {
			N("Awakened Boss Status", awakenedStatus),
			T("SelectAllAwakened", "Chọn Tất Cả Boss Thức Tỉnh", true), I("AwakenedNames", "Tên Boss Muốn Đánh (phẩy ngăn cách, khi tắt 'Tất Cả')", "Awakened Ice Admiral"),
			D("AwakenedMode", "Chế Độ Chọn Boss", { "Gần nhất", "Máu thấp nhất" }, "Gần nhất"), T("FarmAwakenedLoop", "Farm Boss Thức Tỉnh Liên Tục", false),
			T("HopFindAwakened", "Đổi Server Tìm Boss Đã Chọn", false),
			T("AutoSpawnBoss", "Auto Spawn Boss (Cake Prince)", false), T("AutoSpawnRipIndra", "Auto Spawn Rip Indra", false), T("AutoTradeSweetChalice", "Auto Trade Sweet Chalice", false),
			Z("Bảng Điều Kiện Boss", function() return Library.Dash and Library.Dash.Boss() or "—" end),
			Z("Boss Spawn Tracker", function() return Library.Reports and Library.Reports.BossTracker() or "—" end),
			Z("Danh Sách Boss Theo Sea", function() return Library.Reports and Library.Reports.BossBySea() or "—" end),
		} },
		{ "🏹", "Elite & Khác", {
			T("AutoEliteHunter", "Tự Động Elite Hunter", false), T("HopFarmElite", "Đổi Server Tìm Elite", false),
			T("AutoFarmDarkbeard", "Farm Darkbeard", false), T("HopFarmDarkbeard", "Đổi Server Tìm Darkbeard", false),
			T("AutoFarmSoulReaper", "Farm Soul Reaper", false), T("HopFarmSoulReaper", "Đổi Server Tìm Soul Reaper", false),
			T("AutoFarmLawBoss", "Farm Boss Law", false), T("AutoFarmSeaEvent", "Đánh Terror Shark", false),
		} },
	} },
	{ id = "events", icon = "🎄", sections = {
		{ "🎄", "Christmas Event", {
			T("AutoCollectChristmas", "Tự Động Nhặt Quà / Candy", false),
			T("AutoClaimFreeFruit", "Tự Động Nhận Trái Miễn Phí (xác minh số trái tăng)", false), S("FreeFruitMinutes", "Chu Kỳ Nhận Trái Miễn Phí (phút)", 5, 240, 60),
			Z("Christmas / North Pole / Krampus / Gacha", function() return Library.Reports and Library.Reports.Christmas() or "—" end),
			Z("Gift Delivery Tracker", function() return Library.Reports and Library.Reports.GiftDelivery() or "—" end),
			Z("Free Fruit Timer", function() return Library.Reports and Library.Reports.FreeFruitTimer() or "—" end),
			Z("Lịch Kết Thúc Event", function() return Library.Reports and Library.Reports.ChristmasSchedule() or "—" end),
		} },
		{ "🍎", "Fruit Rework", { Z("Dark / Venom / Dragon / Fruit Collection", function() return Library.Reports and Library.Reports.FruitRework() or "—" end), Z("Update 31 (Venom, Northern Dragon, trái mới)", function() return Library.Reports and Library.Reports.Update31() or "—" end) } },
		{ "🌊", "Sea Lairs", { T("AutoCollectRelics", "Tự Động Nhặt Relic / Shard", false), Z("Sea Lair / Relic / Fruit Shards", function() return Library.Reports and Library.Reports.SeaLair() or "—" end), Z("Fruit Upgrade Tracker", function() return Library.Reports and Library.Reports.FruitUpgrade() or "—" end), Z("Lịch Sử Thu Thập", function() return Library.Reports and Library.Reports.CollectHistory() or "—" end) } },
		{ "👨‍🍳", "Chef Subclass", { Z("Chef Status / Cooking / Recipe / Food Effect", function() return Library.Reports and Library.Reports.Chef() or "—" end), Z("Chef Process (theo kho)", function() return Library.Reports and Library.Reports.ChefProcess() or "—" end) } },
	} },
	{ id = "quest", icon = "📜", sections = {
		{ "🧭", "Quest Manager", { Z("Quest Manager", function() return Library.QM.report() end) } },
		{ "🦈", "Sharkman Master", {
			Z("Sharkman Master", function() return Library.SettingFarm and Library.SettingFarm.Shark() or "—" end),
			T("AutoSharkmanMaster", "Auto Sharkman Master", false),
		} },
		{ "🐉", "Quest Dragon", {
			T("AutoDojoQuest", "Auto Quest Dojo Trainer", false),
			T("AutoDragonHunter", "Auto Quest Dragon Hunter", false),
		} },
		{ "🌍", "Auto World", {
			ST("AutoNewWorld", "Auto New World"),
			ST("AutoThirdWorld", "Auto Third World"),
		} },
		{ "🎉", "Event Game", {
			ST("AutoFactory", "Auto Factory"),
			ST("AutoPirateRaid", "Auto Pirate Raid"),
		} },
		{ "🔭", "Farm Observation", {
			ST("FarmObservation", "Farm Observation"),
			ST("AutoUPObservationV2", "Auto UP Observation V2"),
			ST("FarmObservationHop", "Farm Observation (Hop Server)"),
		} },
	} },
	{ id = "fruitraid", icon = "🍎", sections = {
		{ "🍎", "Trái Ác Quỷ", {
			T("AutoRandomFruit", "Random Trái Ác Quỷ", false), T("AutoStoreFruit", "Tự Cất Trái", false), T("AutoUnstoreFruit", "Tự Lấy Trái Ra", false),
			T("AutoFindFruit", "Tự Động Tìm Trái", false), T("HopFindFruit", "Đổi Server Tìm Trái", false),
		} },
		{ "⚔", "Raid", {
			D("RaidChip", "Chọn Chip Raid", { "Flame", "Ice", "Quake", "Light", "Dark", "Spider", "Rumble", "Magma", "Buddha", "Sand", "Phoenix", "Dough" }, "Flame"), T("AutoBuyChip", "Tự Động Mua Chip Raid", false),
			T("AutoStartRaid", "Tự Động Bắt Đầu Raid", false), T("AutoFarmRaid", "Tự Động Farm Raid", false), T("AutoAwakeFruit", "Tự Động Thức Tỉnh Trái Ác Quỷ", false),
			T("StopInstantKill", "Dừng Giết Ngay Lập Tức", false),
		} },
		{ "⚡", "Lightning / Control", { T("LightningV2", "Lightning V2", false), T("EatLightningFruit", "Auto Eat Lightning Fruit", false), T("EatControlFruit", "Auto Eat Control Fruit", false), T("BuyChipLaw", "Mua Chip Raid Law", false) } },
		{ "👥", "Raid Tổ Đội", { T("MultiRaid", "Raid Tổ Đội", false), T("EnableMultiRaid", "Bật Raid Tổ Đội", false) } },
		{ "📋", "Raid Manager", { Z("Raid History", function() return Library.Reports and Library.Reports.RaidHistory() or "—" end), Z("Raid Result", function() return Library.Reports and Library.Reports.RaidResult() or "—" end), Z("Raid Status Manager", function() return Library.Reports and Library.Reports.RaidStatus() or "—" end), Z("Raid Island Tracker", function() return Library.Reports and Library.Reports.RaidIslands() or "—" end), Z("Raid Timer", function() return Library.Reports and Library.Reports.RaidTimer() or "—" end), Z("Chip Inventory", function() return Library.Reports and Library.Reports.ChipInventory() or "—" end), Z("Awakening Progress", function() return Library.Reports and Library.Reports.AwakenProgress() or "—" end), Z("Trạng Thái Raid", function() return Library.Dash and Library.Dash.Raid() or "—" end) } },
	} },
	{ id = "sea", icon = "🌊", sections = {
		{ "🌊", "Săn Biển", { T("SeaM1Fruit", "Dùng M1 Trái Cho Sự Kiện Biển", false), S("SeaFarmDistance", "Khoảng Cách Farm", 10, 100, 40), S("SeaExtraX", "Thêm Khoảng Cách Trục X", -50, 50, 0), S("SeaExtraZ", "Thêm Khoảng Cách Trục Z", -50, 50, 0) } },
		{ "👥", "Săn Biển Theo Nhóm", {
			T("SeaGroupHunt", "Tự Động Săn Biển Theo Nhóm", false), D("SeaLeader", "Trưởng Nhóm Săn Biển", { "Không" }, "Không"),
			L("Làm Mới Danh Sách Người Chơi", "Cập nhật danh sách người chơi trong server.", function() if Library._dd.SeaLeader then Library._dd.SeaLeader(playerNames()) end end),
		} },
		{ "🐉", "Leviathan", {
			L("Tìm Leviathan", "Tìm Leviathan đang có và bay lên phía trên nó.", function()
				local cf, nm = findLeviathan()
				if not cf then Library:Notify("Leviathan", "Chưa thấy Leviathan trong server.", 4) return end
				Library:Notify("Leviathan", "Đang bay tới: " .. nm, 3); flyTo(cf + Vector3.new(0, 80, 0))
			end),
			T("AutoKillLeviathan", "Tự Động Giết Leviathan", false), T("SplitDamage", "Chia Sát Thương Từng Đoạn", false), S("DamagePerPhase", "Sát Thương Mỗi Đoạn", 1, 100, 50),
			T("AutoFindLeviathan", "Tự Động Tìm Cộng Leviathan", false), D("LeviSearchDir", "Hướng Tìm Leviathan", { "Bắc", "Nam", "Đông", "Tây" }, "Bắc"),
			T("AutoShootHeart", "Tự Động Bắn Tim Leviathan", false), T("AutoDeliverHeart", "Tự Động Giao Tim Leviathan", false),
			N("Leviathan Heart Status", heartStatus),
			T("SeaEventWatch", "Theo Dõi Sea Event", false),
			Z("Bảng Mục Tiêu Sea Event", function() return Library.Dash and Library.Dash.SeaTable() or "—" end),
			Z("Dòng Thời Gian Sự Kiện", function() return Library.Dash and Library.Dash.SeaTimeline() or "—" end),
			Z("Sea Lair Tracker", function() return Library.Reports and Library.Reports.SeaLair() or "—" end),
			Z("Bảng Phân Loại Sự Kiện Biển", function() return Library.Reports and Library.Reports.SeaKinds() or "—" end),
			Z("Heart / Leviathan History", function() return Library.Reports and Library.Reports.LeviHistory() or "—" end),
			Z("Sea Event History", function() return Library.Reports and Library.Reports.SeaHistory() or "—" end),
			Z("Server Check", function() return Library.Levi and Library.Levi.ServerReport() or "—" end),
			Z("Sea Event", function() return Library.Levi and Library.Levi.EventSummary or "—" end),
			Z("Leviathan Tracker", function() return Library.Levi and Library.Levi.TrackReport() or "—" end),
			Z("Boat Manager", function() return Library.Levi and Library.Levi.BoatReport() or "—" end),
			Z("Heart Manager", function() return Library.Levi and Library.Levi.HeartReport() or "—" end),
		} },
		{ "⛵", "Thuyền & Tiki", {
			L("Dịch Chuyển Đến Tiki", "Tìm Tiki Outpost rồi bay tới (Biển 3).", function() goFind("Tiki", { "tiki" }) end),
			D("LeviBoat", "Chọn Thuyền", { "Không" }, "Không"),
			L("Làm Mới Danh Sách Thuyền", "Cập nhật thuyền đang có trong server.", function() if Library._dd.LeviBoat then Library._dd.LeviBoat(boatNames()) end end),
			T("AutoHydraTower", "Tự Động Tháp Nước Hydra", false),
		} },
		{ "🦖", "Đảo Tiền Sử", { T("AutoCollectBones", "Tự Động Nhặt Xương", false), T("AutoCraftMagnet", "Tự Động Chế Tạo Volcanic Magnet", false), T("AutoPrehistoricAll", "Tự Động Tiền Sử Toàn Bộ", false), Z("Theo Dõi Đảo Tiền Sử", function() return Library.Dash and Library.Dash.Pre() or "—" end), Z("Island Event History", function() return Library.Reports and Library.Reports.PreHistory() or "—" end) } },
		{ "⚙", "Chế Độ Toàn Bộ", { T("AllCraftMagnet", "Chế Tạo Nam Châm Trong Chế Độ Toàn Bộ", false), T("AllSkipBones", "Bỏ Qua Xương Trong Chế Độ Toàn Bộ", false), T("AllSkipEggs", "Bỏ Qua Trứng Trong Chế Độ Toàn Bộ", false) } },
	} },
	{ id = "race", icon = "🧬", sections = {
		{ "⚙", "Trang Bị V4", { T("AutoChooseGear", "Tự Động Chọn Trang Bị", false), D("GearType", "Loại Trang Bị Auto", { "Gear 1", "Gear 2", "Gear 3" }, "Gear 1"), T("AutoChooseGearDraco", "Tự Động Chọn Trang Bị Draco", false), D("GearTypeDraco", "Loại Trang Bị Draco", { "Gear 1", "Gear 2", "Gear 3" }, "Gear 1") } },
		{ "🧬", "Tiến Trình Tộc", { T("AutoRaceV3", "Auto Race V3", false), T("AutoRaceV4", "Auto Race V4", false), Z("Bảng Tiến Trình Tộc / Ken", function() return Library.Dash and Library.Dash.Race() or "—" end), Z("Gear Status", function() return Library.Reports and Library.Reports.Gear() or "—" end), Z("Điều Kiện & Tiến Trình Thử Thách Tộc", function() return Library.Reports and Library.Reports.RaceTrial() or "—" end) } },
		{ "🧬", "Tộc & Haki", {
			T("AutoTurnOnV3", "Tự Bật Tộc V3", false), T("AutoTurnOnV4", "Tự Bật Tộc V4 (phím Y)", false),
			T("AutoBuyHakiColor", "Tự Mua Màu Haki", false), T("Noclip", "Đi Xuyên Tường", false),
		} },
		{ "🧬", "Lấy Tộc", {
			T("AutoGetGhoul", "Tự Động Lấy Tộc Ghoul", false), T("AutoFarmCursedCaptain", "Farm Boss Cursed Captain", false),
			T("HopCursedCaptain", "Hop Server Tìm Boss Cursed Captain", false),
			T("AutoGetCyborg", "Tự Động Lấy Cyborg", false), T("AutoAcceptCyborg", "Tự Động Nhận Cyborg (bấm xác nhận)", false),
		} },
		{ "⏳", "Ancient Clock", {
			L("Dịch Chuyển Đến Ancient Clock", "Tìm 'Ancient Clock' rồi bay tới.", function() goFind("Ancient Clock", { "ancient clock", "ancientclock" }) end),
			L("Dừng Dịch Chuyển", "Dừng bay.", stopAllFly),
		} },
	} },
	{ id = "items", icon = "🎒", sections = {
		{ "🥋", "Tự Động Nhận Võ", { T("AutoElectricClaw", "Tự Động Nhận Electric Claw", false), T("AutoDragonTalon", "Tự Động Nhận Dragon Talon", false), T("AutoGodhuman", "Tự Động Nhận Godhuman", false), T("AutoSanguineArt", "Tự Động Nhận Sanguine Art", false) } },
		{ "🗡", "Kiếm", { T("AutoDarkBladeV2", "Tự Động Dark Blade V2", false), T("AutoTTK", "Tự Động Lấy True Triple Katana", false), T("AutoRengoku", "Tự Động Lấy Rengoku", false), T("AutoMidnightBlade", "Tự Động Lấy Midnight Blade", false), Z("Vũ Khí Đang Có", function() return Library.WeaponReport and Library.WeaponReport() or "—" end) } },
		{ "🎣", "Câu Cá", { D("SelectBait", "Chọn Mồi Câu", { "Basic Bait", "Kelp Bait", "Fish Head" }, "Basic Bait"), T("AutoBuyBait", "Auto Buy Bait", false), T("AutoSellFish", "Auto Sell Fish", false), T("AutoFishing", "Auto Fishing", false) } },
		{ "🔨", "Craft", { T("AutoCraftSharkAnchor", "Tự Động Chế Tạo Shark Anchor", false) } },
		{ "🧺", "Rương", { T("AutoFarmChest", "Nhặt Rương", false), T("HopFarmChest", "Đổi Server Khi Hết Rương", false) } },
	} },
	{ id = "esp", icon = "👁", sections = {
		{ "👁", "ESP", { T("ESP_Players", "ESP Người Chơi", false), S("ESPPlayerRange", "Khoảng Cách ESP Người Chơi (0 = không giới hạn)", 0, 5000, 0), T("ESP_Island", "ESP Đảo", false), T("ESP_DevilFruit", "ESP Trái Ác Quỷ", true),
			T("ESP_NPC", "ESP NPC", false), T("ESP_Boss", "ESP Boss", false), T("ESP_Chest", "ESP Rương", false), T("ESP_Material", "ESP Nguyên Liệu", false), T("ESP_Beli", "ESP Beli", false), T("ESP_Boat", "ESP Thuyền", false), T("ESP_SeaBeast", "ESP Sea Beast", false), T("ESP_Info", "Bảng Thông Tin Mục Tiêu Gần Nhất (HP/khoảng cách)", false), S("ESPMax", "Giới Hạn Số Nhãn Mỗi Loại (nhẹ máy)", 10, 150, 60), T("ESP_Event", "ESP Sự Kiện (Krampus/North Pole/Chef)", false), T("ESP_Relic", "ESP Relic / Shard / Lair", false), T("ESP_Gift", "ESP Quà / Candy", false), Z("Sức Khỏe ESP", function() return Library.Dash and Library.Dash.ESP() or "—" end) } },
	} },
	{ id = "tpshop", icon = "📍", sections = {
		{ "📍", "Dịch Chuyển Biển", {
			L("Dịch Chuyển Đến Biển 1", "Dịch chuyển bạn đến Biển 1.", function() commF("TravelMain") end),
			L("Dịch Chuyển Đến Biển 2", "Dịch chuyển bạn đến Biển 2.", function() commF("TravelDressrosa") end),
			L("Dịch Chuyển Đến Biển 3", "Dịch chuyển bạn đến Biển 3.", function() commF("TravelZou") end),
		} },
		{ "🏝", "Dịch Chuyển Đảo", {
			D("TPIsland", "Chọn Đảo", { "Không" }, "Không"), T("TeleportToIsland", "Dịch Chuyển Đến Đảo (Bay)", false),
			L("Làm Mới Danh Sách Đảo", "Cập nhật danh sách đảo hiện có.", function() if Library._dd.TPIsland then Library._dd.TPIsland(listNames(mapFolder())) end end),
		} },
		{ "🧑", "Dịch Chuyển Đến NPC", {
			D("TPNpc", "Chọn NPC", { "Không" }, "Không"), T("TeleportToNPC", "Dịch Chuyển Đến NPC (Bay)", false),
			L("Làm Mới Danh Sách NPC", "Cập nhật danh sách NPC có thể chọn.", function() if Library._dd.TPNpc then Library._dd.TPNpc(listNames(npcFolder())) end end),
		} },
		{ "🛑", "Dừng Bay", { L("Dừng Bay", "Dừng mọi chuyển động bay và tắt Bay / Dịch chuyển.", stopAllFly) } },
		{ "⏳", "Teleport V4", {
			L("Dịch Chuyển Đến Đền Thời Gian", "Tìm 'Temple of Time' trong map rồi bay tới (Biển 3).", function() goFind("Đền Thời Gian", { "temple of time", "templeoftime", "temple" }) end),
			L("Dịch Chuyển Đến Ancient One", "Tìm NPC Ancient One rồi bay tới.", function() goFind("Ancient One", { "ancient one", "ancientone" }) end),
			L("Dịch Chuyển Đến Phòng Đồng Hồ", "Tìm 'Clock Room' rồi bay tới.", function() goFind("Phòng Đồng Hồ", { "clock room", "clockroom" }) end),
			L("Dịch Chuyển Đến Ancient Clock", "Tìm 'Ancient Clock' rồi bay tới.", function() goFind("Ancient Clock", { "ancient clock", "ancientclock" }) end),
			L("Dừng Dịch Chuyển V4", "Dừng bay.", stopAllFly),
		} },
		{ "🖥", "Server", {
			L("Vào Lại Server", "Vào lại server hiện tại (nếu chỉ còn mình bạn thì vào server mới).", rejoin),
			L("Nhảy Server", "Nhảy sang server khác.", function() hop("Desc") end),
			L("Đổi Sang Máy Chủ Ít Người", "Tìm máy chủ có ít người chơi nhất.", function() hop("Asc") end),
			L("Dừng Dịch Chuyển", "Dừng bay từ nút dịch chuyển.", function() stopFly(); Library:Set("TeleportToIsland", false); Library:Set("TeleportToNPC", false) end),
		} },
		{ "🥊", "Mua Võ", {
			L("Superhuman", "Mua võ Superhuman.", function() buy("Superhuman", "BuySuperhuman") end),
			L("Death Step", "Mua võ Death Step.", function() buy("Death Step", "BuyDeathStep") end),
			L("Sharkman Karate", "Mua võ Sharkman Karate.", function() buy("Sharkman Karate", "BuySharkmanKarate") end),
			L("Electric Claw", "Mua võ Electric Claw.", function() buy("Electric Claw", "BuyElectricClaw") end),
			L("Dragon Talon", "Mua võ Dragon Talon.", function() buy("Dragon Talon", "BuyDragonTalon") end),
			L("Godhuman", "Mua võ Godhuman.", function() buy("Godhuman", "BuyGodhuman") end),
		} },
		{ "✨", "Kỹ Năng", {
			L("Air Jump (Geppo)", "Giá 10.000 Beli.", function() buy("Geppo", "BuyHaki", "Geppo") end),
			L("Buso Haki", "Giá 25.000 Beli.", function() buy("Buso", "BuyHaki", "Buso") end),
			L("Soru", "Giá 100.000 Beli.", function() buy("Soru", "BuyHaki", "Soru") end),
		} },
	} },
	{ id = "pvp", icon = "🥊", sections = {
		{ "🌀", "Tốc Độ & Nhảy", {
			I("InputWalkSpeed", "Input WalkSpeed", 16), T("ChangeWalkSpeed", "Change WalkSpeed", false),
			I("InputJumpPower", "Input JumpPower", 50), T("ChangeJumpPower", "Change JumpPower", false),
			T("WalkOnWater", "Walk On Water", false), T("InfGeppo", "Nhảy Vô Hạn (Geppo)", false),
		} },
	} },
	{ id = "setup", icon = "⚙", sections = {
		{ "🎨", "Giao Diện", {
			D("InterfaceTheme", "Màu Giao Diện", { "Vàng Kem", "Obito Blue", "Obito Cam", "Obito Xanh Lá", "Obito Tím" }, "Vàng Kem"),
			S("MenuScale", "Cỡ Menu (%)", 60, 140, 100),
			D("MenuKeybind", "Phím Mở / Đóng Menu", { "LeftControl", "RightControl", "RightShift", "LeftAlt", "Insert", "Home", "K", "M" }, "LeftControl"),
		} },
		{ "⚙", "Hệ Thống", {
			T("AutoLoad", "Tự Tải Cấu Hình Khi Vào", true), T("AutoRejoin", "Tự Vào Lại Khi Mất Kết Nối", false), T("HideRain", "Ẩn Mưa", false), T("NoFog", "Xoá Sương Mù", false), T("FPSBoost", "Tăng FPS", true), T("BlackScreen", "Màn Hình Đen (Tiết Kiệm Pin)", false), T("FullBright", "Sáng Toàn Bản Đồ", false), T("LearnRemotes", "Ghi Remote Khi Thao Tác Tay (chẩn đoán)", false),
			D("LearnTarget", "Mục Cần Gán Remote", { "Không", "AutoKenV2", "AutoCraftMagnet", "AutoRengoku", "AutoDarkBladeV2", "AutoMidnightBlade", "AutoCraftSharkAnchor", "AutoDeliverHeart", "AutoBuyBait", "AutoSellFish", "AutoDojoQuest", "AutoDragonHunter", "AutoTTK", "AutoElectricClaw", "AutoDragonTalon", "AutoGodhuman", "AutoSanguineArt", "BuyChipLaw", "AutoSpawnRipIndra", "AutoTradeSweetChalice" }, "Không"),
			L("Khôi Phục Cấu Hình Đầu Phiên", "Khôi phục file cấu hình như lúc vừa mở script (nếu lỡ ghi đè sai). Cần chạy lại script để áp dụng.", function() Library:RestoreBackup() end),
			L("Gán Remote Vừa Ghi Cho Mục Đã Chọn", "Bật 'Ghi Remote', thao tác tay 1 lần, rồi bấm nút này để script tự lặp lại đúng lệnh đó và kiểm tra kết quả.", function() if Library.AssignLearned then Library.AssignLearned() end end),
			Z("Trạng Thái Cấu Hình", function() return Library.ConfigStatus end),
			L("Hủy Menu (Tắt Hoàn Toàn)", "Tắt menu và gỡ mọi chức năng đang chạy.", function() Library:Destroy() end),
		} },
	} },
}

for _, tdef in ipairs(DEF) do
	local tab = Library:AddTab(tdef.id, tdef.icon)
	for _, sdef in ipairs(tdef.sections) do
		local sec = Library:AddSection(tab, sdef[1], sdef[2], #sdef[3])
		for _, it in ipairs(sdef[3]) do
			local k = it[1]
			if k == "T" then sec:AddToggle(it[2], it[3], it[4])
			elseif k == "S" then sec:AddSlider(it[2], it[3], it[4], it[5], it[6])
			elseif k == "D" then sec:AddDropdown(it[2], it[3], it[4], it[5], false)
			elseif k == "M" then sec:AddDropdown(it[2], it[3], it[4], it[5], true)
			elseif k == "I" then sec:AddInput(it[2], it[3], it[4])
			elseif k == "L" then sec:AddLink(it[2], it[3], it[4])
			elseif k == "N" then sec:AddInfo(it[2], it[3])
			elseif k == "Z" then sec:AddStatus(it[2], it[3])
			elseif k == "P" then sec:AddProgress(it[2], it[3], it[4]) end
		end
	end
end
for _, k in ipairs(STUBS) do
	Library:OnChange(k, function(v)
		if v then
			Library:Notify("Chưa có chức năng", "Mục này chưa có logic trong file nên đã tự tắt.", 3)
			task.defer(function() Library:Set(k, false) end)
		end
	end)
end
selectTab(Library._tabs[1])

-- danh sách đảo / NPC lấy lúc đầu
task.defer(function()
	if Library._dd.TPIsland then Library._dd.TPIsland(listNames(mapFolder()), Library.Flags.TPIsland) end
	if Library._dd.TPNpc then Library._dd.TPNpc(listNames(npcFolder()), Library.Flags.TPNpc) end
	if Library._dd.LeviBoat then Library._dd.LeviBoat(boatNames(), Library.Flags.LeviBoat) end
	if Library._dd.SeaLeader then Library._dd.SeaLeader(playerNames(), Library.Flags.SeaLeader) end
end)

------------------------------------------------------------------ CHIP: Cấu hình / Đặt lại / thu gọn + bảng cấu hình
local cfgPanel = new("Frame", { Size = UDim2.fromOffset(260, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.new(1, -272, 0, 100), BackgroundColor3 = C.Card, Visible = false, ZIndex = 5, BorderSizePixel = 0 }, main)
corner(cfgPanel, 14)
new("UIStroke", { Color = C.Stroke, Thickness = 1 }, cfgPanel)
new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10) }, cfgPanel)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, cfgPanel)
new("TextLabel", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = "Cấu Hình", Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = C.Text, ZIndex = 5, LayoutOrder = 0 }, cfgPanel)
local function cfgBtn(text, order, fn)
	local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = C.Row, AutoButtonColor = true, Text = text, Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = C.Text, ZIndex = 5, LayoutOrder = order, BorderSizePixel = 0 }, cfgPanel)
	corner(b, 10)
	connect(b.MouseButton1Click, fn)
end
cfgBtn("💾  Lưu Cấu Hình", 1, function()
	local ok, err = Library:Save(true)
	Library:Notify("Cấu hình", ok and ("Đã lưu " .. FILE) or ("Lưu thất bại: " .. tostring(err)), 4)
end)
cfgBtn("📂  Tải Cấu Hình", 2, function()
	local s, err = readSaved()
	if err then Library:Notify("Cấu hình", err, 4) return end
	local n = 0
	for k, v in pairs(s) do
		if Library._setters[k] and not TRANSIENT[k] then
			local d = Library.Defaults[k]
			local val = v
			if type(d) == "boolean" then val = (v == "true") elseif type(d) == "number" then val = tonumber(v) or d end
			Library._setters[k](val); n = n + 1
		end
	end
	autosave = true -- menu đã khớp với file
	Library:Save()
	Library:Notify("Cấu hình", "Đã tải " .. n .. " mục", 3)
end)
cfgBtn("📋  Sao Chép Cấu Hình", 3, function()
	if type(setclipboard) ~= "function" then Library:Notify("Cấu hình", "Executor không hỗ trợ clipboard", 3) return end
	local ok, err = pcall(setclipboard, serialize(Library.Flags))
	Library:Notify("Cấu hình", ok and "Đã sao chép vào clipboard" or ("Lỗi: " .. tostring(err)), 3)
end)
cfgBtn("🩺  Báo Cáo Chẩn Đoán", 4, function() if Library.Diagnose then Library.Diagnose() end end)
cfgBtn("✕  Đóng", 5, function() cfgPanel.Visible = false end)

chip("⇅ Cấu hình", 96, function() cfgPanel.Visible = not cfgPanel.Visible end)
chip("↺ Đặt lại", 84, function()
	for k, v in pairs(Library.Defaults) do if Library._setters[k] then Library._setters[k](v) end end
	Library:Notify("Cấu hình", "Đã đặt lại về mặc định", 3)
end)
------------------------------------------------------------------ CHỨC NĂNG THẬT
Library:OnChange("MenuScale", function() layout() end)
Library:OnChange("MenuKeybind", function(v) keyHint.Text = (tostring(v):gsub("Left", "L"):gsub("Right", "R"):gsub("Control", "Ctrl")) end)
Library:OnChange("InterfaceTheme", function(v)
	C.Accent = THEMES[v] or C.Accent
	logoBtn.BackgroundColor3 = C.Accent
	for _, t in ipairs(Library._tabs) do t.bar.BackgroundColor3 = C.Accent; t.badge.TextColor3 = C.Accent end
	for _, f in ipairs(Library._refresh) do pcall(f) end
end)
connect(UIS.InputBegan, function(i, gp)
	if gp or UIS:GetFocusedTextBox() then return end
	local ok, code = pcall(function() return Enum.KeyCode[Library.Flags.MenuKeybind or "LeftControl"] end)
	if ok and code and i.KeyCode == code then Library:Toggle() end
end)

-- tắt tự tải thì không tự lưu, nhưng riêng lựa chọn AutoLoad vẫn phải được ghi nhớ
Library:OnChange("AutoLoad", function(on)
	if autosave or closed then return end
	Library.ConfigStatus = on and "Đã bật lại Tự tải cho lần sau. Phiên này chưa tự lưu: bấm Lưu hoặc Tải."
		or "Tự tải đang TẮT: không tự lưu, file cũ được giữ nguyên. Bấm Lưu hoặc Tải."
	local t, err = readSaved()
	if err or t.AutoLoad == tostring(on) then return end
	t.AutoLoad = tostring(on)
	local ok, why = writeConfig(t)
	if not ok then Library:ReportError("AutoLoad", why) end
end)

-- bay tới đảo / NPC (chỉ bay, xong tự tắt công tắc). Tắt công tắc giữa chừng sẽ dừng bay.
local function flyToggle(key, kind, getFolder, selKey, offset)
	local token, mine = 0, nil
	Library:OnChange(key, function(on)
		token = token + 1
		local my = token
		if not on then
			if mine and curTween == mine then stopFly() end
			mine = nil
			return
		end
		local function fail(msg) Library:Notify("Dịch chuyển", msg, 4); Library:Set(key, false) end
		local name, folder = tostring(Library.Flags[selKey]), getFolder()
		if name == "Không" then return fail("Chưa chọn " .. kind) end
		if not folder then return fail("Map chưa có danh sách " .. kind .. " (chưa tải xong?)") end
		local inst = folder:FindFirstChild(name)
		if not inst then return fail(kind .. " '" .. name .. "' không còn trên map - bấm Làm mới danh sách") end
		local pv = pivotOf(inst)
		if not pv then return fail(kind .. " '" .. name .. "' chưa có vị trí hợp lệ (có thể chưa tải)") end
		mine = flyTo(offset(pv), function(arrived)
			if my ~= token then return end
			mine = nil
			Library:Notify("Dịch chuyển", arrived and ("Đã tới " .. name) or "Đã dừng bay", 3)
			Library:Set(key, false)
		end)
		if not mine then return fail("Nhân vật chưa sẵn sàng") end
		Library:Notify("Dịch chuyển", "Đang bay tới " .. name, 3)
	end)
end
flyToggle("TeleportToIsland", "đảo", mapFolder, "TPIsland", function(pv) return pv + Vector3.new(0, 200, 0) end)
flyToggle("TeleportToNPC", "NPC", npcFolder, "TPNpc", function(pv) return pv * CFrame.new(0, 3, 6) end)

-- hiển thị
do
	local backup
	local function applyFB()
		Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows = 2, 14, 1e5, false
		Lighting.Ambient = Color3.new(1, 1, 1)
	end
	Library:OnChange("FullBright", function(on)
		if on then
			backup = backup or { Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows, Lighting.Ambient }
			applyFB()
		elseif backup then
			Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows, Lighting.Ambient = table.unpack(backup)
			backup = nil -- lần bật sau lưu lại ánh sáng mới nhất
		end
	end)
	-- game (đổi ngày/đêm, sương mù) có thể ghi đè ánh sáng: giữ lại khi công tắc còn bật
	loop("FullBright", 0.5, function()
		if Library.Flags.FullBright and backup and (Lighting.ClockTime ~= 14 or Lighting.FogEnd < 1e5 or Lighting.GlobalShadows) then applyFB() end
	end)
end
do
	local origQuality
	Library:OnChange("FPSBoost", function(on)
		local ok, err = pcall(function()
			local r = settings().Rendering
			if on then
				origQuality = origQuality or r.QualityLevel
				r.QualityLevel = Enum.QualityLevel.Level01
			elseif origQuality then
				r.QualityLevel = origQuality
				origQuality = nil
			end
		end)
		if not ok and on then Library:Set("FPSBoost", false); Library:ReportError("FPSBoost", "Executor không cho đổi đồ hoạ: " .. tostring(err)) end
	end)
end
Library:OnChange("BlackScreen", function(on)
	local ok, err = pcall(function() RunService:Set3dRenderingEnabled(not on) end)
	if not ok and on then Library:Set("BlackScreen", false); Library:ReportError("BlackScreen", err) end
end)

-- Geppo
connect(UIS.JumpRequest, function()
	if Library.Flags.InfGeppo then local h = hum(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
end)


-- bay + tốc độ + nhảy + đi trên nước
do
	local bv, plat, defWS, defJP, defUseJP = nil, nil, nil, nil, nil
	local function cleanupMovement()
		if bv then bv:Destroy(); bv = nil end
		if plat then plat:Destroy(); plat = nil end
		local h = hum()
		if h then
			if defWS ~= nil then h.WalkSpeed = defWS end
			if defJP ~= nil then h.JumpPower = defJP; h.UseJumpPower = defUseJP end
		end
		defWS, defJP, defUseJP = nil, nil, nil
	end
	Library._cleanups[#Library._cleanups + 1] = cleanupMovement
	-- nhân vật mới có chỉ số gốc riêng; bỏ các lực/platform gắn với nhân vật cũ
	connect(LP.CharacterAdded, function()
		if bv then bv:Destroy(); bv = nil end
		if plat then plat:Destroy(); plat = nil end
		defWS, defJP, defUseJP = nil, nil, nil
	end)
	Library:OnChange("WalkOnWater", function(on)
		if not on and plat then plat:Destroy(); plat = nil end
	end)
	Library:OnChange("Fly", function(on)
		if not on and bv then bv:Destroy(); bv = nil end
	end)
	Library:OnChange("ChangeWalkSpeed", function(on)
		if not on and defWS ~= nil then local h = hum(); if h then h.WalkSpeed = defWS end; defWS = nil end
	end)
	Library:OnChange("ChangeJumpPower", function(on)
		if not on and defJP ~= nil then local h = hum(); if h then h.JumpPower = defJP; h.UseJumpPower = defUseJP end; defJP, defUseJP = nil, nil end
	end)
	connect(RunService.Heartbeat, function()
		local r, h = hrp(), hum()
		if not (r and h) then return end
		if Library.Flags.Fly then
			if not bv or bv.Parent ~= r then
				if bv then bv:Destroy() end
				bv = new("BodyVelocity", { MaxForce = Vector3.new(1e9, 1e9, 1e9), Velocity = Vector3.zero }, r)
			end
			local camera = workspace.CurrentCamera
			if not camera then bv.Velocity = Vector3.zero; return end
			local cf = camera.CFrame
			local m = h.MoveDirection
			local fwd = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			local rgt = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
			local f = (fwd.Magnitude > 0) and m:Dot(fwd.Unit) or 0
			local rr = (rgt.Magnitude > 0) and m:Dot(rgt.Unit) or 0
			bv.Velocity = (cf.LookVector * f + cf.RightVector * rr) * (Library.Flags.FlySpeed or 175)
		elseif bv then bv:Destroy(); bv = nil end

		if Library.Flags.ChangeWalkSpeed then
			if defWS == nil then defWS = h.WalkSpeed end
			h.WalkSpeed = Library.Flags.InputWalkSpeed or 16
		elseif defWS ~= nil then h.WalkSpeed = defWS; defWS = nil end
		if Library.Flags.ChangeJumpPower then
			if defJP == nil then defJP, defUseJP = h.JumpPower, h.UseJumpPower end
			h.UseJumpPower = true; h.JumpPower = Library.Flags.InputJumpPower or 50
		elseif defJP ~= nil then h.JumpPower = defJP; h.UseJumpPower = defUseJP; defJP, defUseJP = nil, nil end

		if Library.Flags.WalkOnWater then
			local m = mapFolder(); local base = m and m:FindFirstChild("WaterBase-Plane")
			if base and base:IsA("BasePart") then
				local y = base.Position.Y + base.Size.Y / 2
				if not plat or not plat.Parent then plat = new("Part", { Size = Vector3.new(14, 1, 14), Anchored = true, Transparency = 1, CanCollide = true }, workspace) end
				if r.Position.Y < y + 10 then plat.Position = Vector3.new(r.Position.X, y - 0.5, r.Position.Z) else plat.Position = Vector3.new(0, -1e4, 0) end
			end
		elseif plat then plat:Destroy(); plat = nil end
	end)
	Library:OnChange("WalkOnWater", function(on)
		local m = mapFolder()
		if on and not (m and m:FindFirstChild("WaterBase-Plane")) then Library:Notify("Walk On Water", "Chưa thấy mặt nước (Map.WaterBase-Plane) nên chưa hoạt động", 4) end
	end)
end


-- ===== CHỨC NĂNG BỔ SUNG (thử nghiệm, phụ thuộc cấu trúc game Blox Fruits) =====
local RS = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local function commQuiet(...)
	local a = table.pack(...)
	local ok, r = pcall(function() return RS.Remotes.CommF_:InvokeServer(table.unpack(a, 1, a.n)) end)
	local key = "Remote " .. tostring(a[1])
	if not ok then Library:ReportError(key, r) return nil end
	Library.Errors[key] = nil
	return r
end
-- chống AFK
connect(LP.Idled, function() pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end) end)

-- Tự bật Buso
loop("AutoUseBuso", 2, function()
	if Library.Flags.AutoUseBuso then
		local c = char()
		if c and not c:FindFirstChild("HasBuso") then commQuiet("Buso") end
	end
end)

-- Random trái ác quỷ
loop("AutoRandomFruit", 1, function()
	if Library.Flags.AutoRandomFruit then commQuiet("Cousin", "Buy"); task.wait(3) end
end)

-- Đánh quái gần nhất: bay lên trên đầu quái + cầm vũ khí đã chọn + click
local function nearestEnemy()
	local r, best, bd = hrp(), nil, math.huge
	local folder = workspace:FindFirstChild("Enemies")
	if not (r and folder) then return end
	for _, e in ipairs(folder:GetChildren()) do
		local h, er = e:FindFirstChildOfClass("Humanoid"), e:FindFirstChild("HumanoidRootPart")
		if h and er and h.Health > 0 then
			local d = (er.Position - r.Position).Magnitude
			if d < bd then best, bd = e, d end
		end
	end
	return best
end
local function equipWeapon()
	local c, h = char(), hum()
	if not (c and h) then return end
	local ws = Library.WeaponState
	local lock = ws.lock
	local want = (Library.Flags.FruitM1 or Library.Flags.UseSkillsM1 or Library.Flags.DoubleDamage) and "Blox Fruit" or Library.Flags.FarmWeapon
	if not lock and (Library.Flags.DragonstormAttack or Library.Flags.DragonstormKillAura or Library.Flags.DragonstormKillAuraFast) and Library.FindDragonstorm then
		local dt = Library.FindDragonstorm()
		if dt then lock = dt.Name; want = "Dragonstorm" end
	end
	ws.want = lock or want
	local function matches(t) if lock then return t.Name == lock end return t.ToolTip == want end
	for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") and matches(t) then ws.equipped, ws.missing = t.Name, false return end end
	if tick() - (ws.lastEquip or 0) < 1.5 then return end -- không đổi vũ khí liên tục
	for _, t in ipairs(LP.Backpack:GetChildren()) do
		if t:IsA("Tool") and matches(t) then ws.lastEquip = tick(); ws.swaps = (ws.swaps or 0) + 1; h:EquipTool(t); ws.equipped, ws.missing = t.Name, false return end
	end
	ws.equipped, ws.missing = nil, true
end
-- ===== AUTO CLICK + FAST ATTACK =====
local lastSwing = 0
local function clickOnce()
	if tick() - lastSwing < 0.1 or UIS:GetFocusedTextBox() then return end
	lastSwing = tick()
	local c = char()
	local tool = c and c:FindFirstChildOfClass("Tool")
	Library.WeaponState.swings = (Library.WeaponState.swings or 0) + 1
	if tool then pcall(function() tool:Activate() end) end
	if Library.Flags.DoubleAttack and tool then
		task.delay(0.05, function() pcall(function() tool:Activate() end) end)
	end
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:Button1Down(Vector2.new(1280, 672))
		VirtualUser:Button1Up(Vector2.new(1280, 672))
	end)
end
loop("AutoClick", 0.1, function()
	if Library.Flags.AutoClick then clickOnce() end
end)

do
	local regAttack, regHit
	local function findRemotes()
		local m = RS:FindFirstChild("Modules")
		local net = m and m:FindFirstChild("Net")
		regAttack = net and net:FindFirstChild("RE/RegisterAttack")
		regHit = net and net:FindFirstChild("RE/RegisterHit")
		return regAttack and regHit
	end
	local HIT_PARTS = { "RightLowerArm", "RightUpperArm", "LeftLowerArm", "LeftUpperArm", "RightHand", "LeftHand", "HumanoidRootPart" }
	local warned = false
	loop("FastAttack", 0.12, function()
		if not Library.Flags.FastAttack then warned = false return end
		if not findRemotes() then
			if not warned then warned = true; Library:Notify("Fast Attack", "Không thấy remote RegisterAttack / RegisterHit (game có thể đã đổi)", 6) end
			return
		end
		local c, r, h = char(), hrp(), hum()
		local tool = c and c:FindFirstChildOfClass("Tool")
		local folder = workspace:FindFirstChild("Enemies")
		if not (r and h and h.Health > 0 and tool and folder) then return end
		if tool.ToolTip ~= "Melee" and tool.ToolTip ~= "Sword" then return end
		local range, targets, first = Library.Flags.AttackRange or 55, {}, nil
		for _, mob in ipairs(folder:GetChildren()) do
			local mh, mr = mob:FindFirstChildOfClass("Humanoid"), mob:FindFirstChild("HumanoidRootPart")
			if mh and mr and mh.Health > 0 and (mr.Position - r.Position).Magnitude <= range then
				local part
				for _, n in ipairs(HIT_PARTS) do part = mob:FindFirstChild(n); if part then break end end
				part = part or mr
				targets[#targets + 1] = { mob, part }
				first = first or part
				if #targets >= 30 then break end
			end
		end
		if not first then return end
		regAttack:FireServer(0)
		regHit:FireServer(first, targets)
		if Library.Flags.DoubleAttack then regAttack:FireServer(0); regHit:FireServer(first, targets) end
	end)
end

connect(RunService.Heartbeat, function(dt)
	if not Library.Flags.AutoKillMonster then return end
	local r = hrp(); if not r then return end
	local e = nearestEnemy(); if not e then return end
	local er = e:FindFirstChild("HumanoidRootPart")
	if not er or curTween then return end
	equipWeapon()
	local up = math.max(Library.Flags.Distance_Y or 15, 5)
	if not Library.HoldTo(r, CFrame.new(er.Position + Vector3.new(0, up, 0), er.Position), dt, er.Position) then
		-- quá xa: bay tới (không tele), tối đa 1 lệnh bay mỗi 3 giây
		if tick() - (Library._akf or 0) > 3 then Library._akf = tick(); flyTo(CFrame.new(er.Position + Vector3.new(0, up, 0)), nil, "AutoKillMonster") end
		return
	end
	r.AssemblyLinearVelocity = Vector3.zero
	clickOnce()
end)



-- ===== AUTO FARM LEVEL + AUTO RAID =====
-- Dữ liệu quest ghi theo trí nhớ (tên quest / chỉ số / tọa độ NPC), CHƯA kiểm chứng trong game.
local V3 = Vector3.new
local QUESTS = {
	[1] = {
		{0, "Bandit", "BanditQuest1", 1, V3(1059, 17, 1550)}, {15, "Monkey", "JungleQuest", 1, V3(-1598, 37, 153)},
		{20, "Gorilla", "JungleQuest", 2, V3(-1598, 37, 153)}, {30, "Pirate", "BuggyQuest1", 1, V3(-1141, 4, 3831)},
		{40, "Brute", "BuggyQuest1", 2, V3(-1141, 4, 3831)}, {60, "Desert Bandit", "DesertQuest", 1, V3(894, 5, 4392)},
		{75, "Desert Officer", "DesertQuest", 2, V3(894, 5, 4392)}, {90, "Snow Bandit", "SnowQuest", 1, V3(1389, 87, -1297)},
		{100, "Snowman", "SnowQuest", 2, V3(1389, 87, -1297)}, {120, "Chief Petty Officer", "MarineQuest2", 1, V3(-5039, 27, 4324)},
		{150, "Sky Bandit", "SkyQuest", 1, V3(-4839, 717, -2619)}, {175, "Dark Master", "SkyQuest", 2, V3(-4839, 717, -2619)},
		{190, "Prisoner", "PrisonerQuest", 1, V3(5308, 1, 475)}, {210, "Dangerous Prisoner", "PrisonerQuest", 2, V3(5308, 1, 475)},
		{250, "Toga Warrior", "ColosseumQuest", 1, V3(-1580, 6, -2986)}, {275, "Gladiator", "ColosseumQuest", 2, V3(-1580, 6, -2986)},
		{300, "Military Soldier", "MagmaQuest", 1, V3(-5313, 10, 8515)}, {325, "Military Spy", "MagmaQuest", 2, V3(-5313, 10, 8515)},
		{375, "Fishman Warrior", "FishmanQuest", 1, V3(61122, 18, 1567)}, {400, "Fishman Commando", "FishmanQuest", 2, V3(61122, 18, 1567)},
		{450, "God's Guard", "SkyExp1Quest", 1, V3(-4721, 845, -1951)}, {475, "Shanda", "SkyExp1Quest", 2, V3(-4721, 845, -1951)},
		{525, "Royal Squad", "SkyExp2Quest", 1, V3(-7906, 5545, -380)}, {550, "Royal Soldier", "SkyExp2Quest", 2, V3(-7906, 5545, -380)},
		{625, "Galley Pirate", "FountainQuest", 1, V3(5258, 39, 4052)}, {650, "Galley Captain", "FountainQuest", 2, V3(5258, 39, 4052)},
	},
	[2] = {
		{700, "Raider", "Area1Quest", 1, V3(-427, 73, 1835)}, {725, "Mercenary", "Area1Quest", 2, V3(-427, 73, 1835)},
		{775, "Swan Pirate", "Area2Quest", 1, V3(635, 73, 919)}, {800, "Factory Staff", "Area2Quest", 2, V3(635, 73, 919)},
		{875, "Marine Lieutenant", "MarineQuest3", 1, V3(-2440, 73, -3217)}, {900, "Marine Captain", "MarineQuest3", 2, V3(-2440, 73, -3217)},
		{950, "Zombie", "ZombieQuest", 1, V3(-5497, 48, -795)}, {975, "Vampire", "ZombieQuest", 2, V3(-5497, 48, -795)},
		{1000, "Snow Trooper", "SnowMountainQuest", 1, V3(609, 401, -5372)}, {1050, "Winter Warrior", "SnowMountainQuest", 2, V3(609, 401, -5372)},
		{1100, "Lab Subordinate", "IceSideQuest", 1, V3(-6064, 15, -4902)}, {1125, "Horned Warrior", "IceSideQuest", 2, V3(-6064, 15, -4902)},
		{1175, "Magma Ninja", "FireSideQuest", 1, V3(-5428, 15, -5299)}, {1200, "Lava Pirate", "FireSideQuest", 2, V3(-5428, 15, -5299)},
		{1250, "Ship Deckhand", "ShipQuest1", 1, V3(1037, 125, 32911)}, {1275, "Ship Engineer", "ShipQuest1", 2, V3(1037, 125, 32911)},
		{1300, "Ship Steward", "ShipQuest2", 1, V3(968, 125, 33244)}, {1325, "Ship Officer", "ShipQuest2", 2, V3(968, 125, 33244)},
		{1350, "Arctic Warrior", "FrostQuest", 1, V3(5669, 28, -6482)}, {1375, "Snow Lurker", "FrostQuest", 2, V3(5669, 28, -6482)},
		{1425, "Sea Soldier", "ForgottenQuest", 1, V3(-3054, 236, -10147)}, {1450, "Water Fighter", "ForgottenQuest", 2, V3(-3054, 236, -10147)},
	},
	[3] = {
		{1500, "Pirate Millionaire", "PiratePortQuest", 1, V3(-290, 43, 5577)}, {1525, "Pistol Billionaire", "PiratePortQuest", 2, V3(-290, 43, 5577)},
		{1575, "Dragon Crew Warrior", "AmazonQuest", 1, V3(5832, 51, -1101)}, {1600, "Dragon Crew Archer", "AmazonQuest", 2, V3(5832, 51, -1101)},
		{1625, "Female Islander", "AmazonQuest2", 1, V3(5448, 602, 751)}, {1650, "Giant Islander", "AmazonQuest2", 2, V3(5448, 602, 751)},
		{1700, "Marine Commodore", "MarineTreeIsland", 1, V3(2180, 29, -6738)}, {1725, "Marine Rear Admiral", "MarineTreeIsland", 2, V3(2180, 29, -6738)},
		{1775, "Fishman Raider", "DeepForestIsland3", 1, V3(-10582, 331, -8757)}, {1800, "Fishman Captain", "DeepForestIsland3", 2, V3(-10582, 331, -8757)},
		{1825, "Forest Pirate", "DeepForestIsland", 1, V3(-13232, 333, -7631)}, {1850, "Mythological Pirate", "DeepForestIsland", 2, V3(-13232, 333, -7631)},
		{1900, "Jungle Pirate", "DeepForestIsland2", 1, V3(-12682, 391, -9901)}, {1925, "Musketeer Pirate", "DeepForestIsland2", 2, V3(-12682, 391, -9901)},
		{1975, "Reborn Skeleton", "HauntedQuest1", 1, V3(-9479, 141, 5566)}, {2000, "Living Zombie", "HauntedQuest1", 2, V3(-9479, 141, 5566)},
		{2025, "Demonic Soul", "HauntedQuest2", 1, V3(-9516, 172, 6078)}, {2050, "Posessed Mummy", "HauntedQuest2", 2, V3(-9516, 172, 6078)},
		{2075, "Peanut Scout", "NutsIslandQuest", 1, V3(-2105, 38, -10194)}, {2100, "Peanut President", "NutsIslandQuest", 2, V3(-2105, 38, -10194)},
		{2125, "Ice Cream Chef", "IceCreamIslandQuest", 1, V3(-820, 65, -10965)}, {2150, "Ice Cream Commander", "IceCreamIslandQuest", 2, V3(-820, 65, -10965)},
		{2200, "Cookie Crafter", "CakeQuest1", 1, V3(-2022, 37, -12029)}, {2225, "Cake Guard", "CakeQuest1", 2, V3(-2022, 37, -12029)},
		{2250, "Baking Staff", "CakeQuest2", 1, V3(-1928, 37, -12842)}, {2275, "Head Baker", "CakeQuest2", 2, V3(-1928, 37, -12842)},
		{2300, "Cocoa Warrior", "ChocQuest1", 1, V3(233, 29, -12201)}, {2325, "Chocolate Bar Battler", "ChocQuest1", 2, V3(233, 29, -12201)},
		{2350, "Sweet Thief", "ChocQuest2", 1, V3(150, 25, -12775)}, {2375, "Candy Rebel", "ChocQuest2", 2, V3(150, 25, -12775)},
		{2400, "Candy Pirate", "CandyQuest1", 1, V3(-1150, 20, -14446)}, {2425, "Snow Demon", "CandyQuest1", 2, V3(-1150, 20, -14446)},
	},
}

local farmMob = nil
-- Đối chiếu bảng quest với module ReplicatedStorage.Quests của game: sửa cấp độ/tên quái, bỏ quest không tồn tại
do
	local ok, mod = pcall(function() return require(RS:WaitForChild("Quests", 5)) end)
	if ok and type(mod) == "table" then
		local good, bad = 0, 0
		Library.QuestCheck = { found = true, invalid = {} }
		for _, list in pairs(QUESTS) do
			for _, q in ipairs(list) do
				local qd = mod[q[3]] and mod[q[3]][q[4]]
				local mobName
				if type(qd) == "table" and type(qd.Task) == "table" then mobName = next(qd.Task) end
				if mobName then
					q[2] = mobName
					if type(qd.LevelReq) == "number" then q[1] = qd.LevelReq end
					good = good + 1
				else
					q.invalid = true; bad = bad + 1
					table.insert(Library.QuestCheck.invalid, q[3] .. "#" .. q[4] .. " (" .. q[2] .. ")")
				end
			end
			table.sort(list, function(x, y) return x[1] < y[1] end)
		end
		Library.QuestCheck.good, Library.QuestCheck.bad = good, bad
		Library:Notify("Farm Level", ("Quest khớp game: %d, bỏ qua: %d"):format(good, bad), 5)
	else
		Library.QuestCheck = { found = false, err = tostring(mod) }
		Library:Notify("Farm Level", "Không đọc được module Quests, dùng dữ liệu cũ (chưa kiểm chứng)", 5)
	end
end
if closed then return Library end -- menu bị gỡ trong lúc chờ module Quests
pcall(function()
	if type(sethiddenproperty) ~= "function" then return end
	local old = type(gethiddenproperty) == "function" and gethiddenproperty(LP, "SimulationRadius")
	sethiddenproperty(LP, "SimulationRadius", math.huge)
	if old then Library._cleanups[#Library._cleanups + 1] = function() sethiddenproperty(LP, "SimulationRadius", old) end end
end)

-- bay và chờ tới nơi; dừng nếu công tắc bị tắt
local function flyWait(cf, flag, maxT)
	local TM = Library.TM
	if not TM.claim("move", flag) then return false end
	local fin = false
	if not flyTo(cf, function() fin = true end, flag) then TM.release("move", flag) return false end
	local t = 0
	repeat
		task.wait(0.1); t = t + 0.1
		TM.claim("move", flag)
	until fin or not Library.Flags[flag] or t > (maxT or 120) or not TM.owns("move", flag)
	if (not fin or not Library.Flags[flag]) and TM.owns("move", flag) then stopFly() end
	TM.release("move", flag)
	local r = hrp()
	return r ~= nil and (r.Position - cf.Position).Magnitude < 30
end
local function matchMob(n, mob) return n == mob or n:sub(1, #mob + 2) == mob .. " [" end
local function findMob(mob)
	local r, best, bd = hrp(), nil, math.huge
	local folder = workspace:FindFirstChild("Enemies")
	if not (r and folder) then return end
	local Fm = Library.Farm
	for _, e in ipairs(folder:GetChildren()) do
		local h, er = e:FindFirstChildOfClass("Humanoid"), e:FindFirstChild("HumanoidRootPart")
		if h and er and h.Health > 0 and ((Fm and Fm.Accept(e, mob)) or (not Fm and matchMob(e.Name, mob))) then
			local d = (er.Position - r.Position).Magnitude
			local sc = Fm and Fm.Score(e, d, h) or d
			if sc < bd then best, bd = e, sc end
		end
	end
	return best
end
local function spawnPos(mob)
	local wo = workspace:FindFirstChild("_WorldOrigin")
	local f = wo and wo:FindFirstChild("EnemySpawns")
	if not f then return end
	for _, c in ipairs(f:GetChildren()) do if matchMob(c.Name, mob) and c:IsA("BasePart") then return c.Position end end
end
local function questActive(mob)
	local ok, res = pcall(function()
		local q = LP.PlayerGui.Main.Quest
		if not q.Visible then return false end
		local t, m = vnLower(q.Container.QuestTitle.Title.Text), vnLower(mob)
		if t:find(m, 1, true) then return true end
		-- tên số nhiều: "Posessed Mummy" -> "Posessed Mummies", "Military Spy" -> "Military Spies"
		if m:sub(-1) == "y" and t:find(m:sub(1, -2), 1, true) then return true end
		return false
	end)
	return ok and res == true
end
local function questVisible() local ok, v = pcall(function() return LP.PlayerGui.Main.Quest.Visible end); return ok and v end
local function pickQuest()
	local fq = Library.ForceQuest
	if fq then local fqq = fq(); if fqq then return fqq end end
	local lv, list, best = dataVal("Level") or 1, QUESTS[SEA], nil
	if not list then return end
	for _, q in ipairs(list) do if not q.invalid and q[1] <= lv then best = q end end
	return best
end

function Library.Conn(key, sig, fn)
	local F, c = Library.Features[key], sig:Connect(fn)
	if F then F.conns = F.conns or {}; F.conns[#F.conns + 1] = c end
	return c
end

local noQuestWarned, startFails, questRetryAt = false, 0, 0

-- ===== QUEST VERIFIER: chỉ tin nhận quest khi bảng quest (GUI) thật sự hiện quest đúng =====
local QV = {}
function QV.title()
	local ok, t = pcall(function()
		local q = LP.PlayerGui.Main.Quest
		if not q.Visible then return nil end
		return q.Container.QuestTitle.Title.Text
	end)
	if ok and type(t) == "string" and t ~= "" then return t end
	return nil
end
-- tiêu đề có chứa tên quái không (xử lý số nhiều: Military Spy -> Military Spies)
function QV.matches(title, mob)
	if not title or not mob then return false end
	local t, m = vnLower(title), vnLower(mob)
	if t:find(m, 1, true) then return true end
	if m:sub(-1) == "y" and t:find(m:sub(1, -2), 1, true) then return true end
	return false
end
-- chờ tối đa 4 giây: phải thấy tiêu đề mới, khớp quái cần, và khác tiêu đề trước khi bấm NPC
function QV.confirmStart(mob, before)
	local deadline, last = tick() + 4, nil
	repeat
		local t = QV.title()
		if t then last = t end
		if t and QV.matches(t, mob) and t ~= before then return true, t end
		task.wait(0.3)
	until tick() > deadline
	return false, last
end

-- ===== QUEST MANAGER: một nơi quyết định nhận / bỏ / xác nhận / hoàn thành quest, có trạng thái và lý do =====
local QM = { state = "IDLE", reason = "Chưa có quest nào đang chạy", owner = nil, quest = nil, confirmed = nil, done = 0, switches = 0, hist = {} }
Library.QM = QM
local function qmSet(state, reason, owner, quest)
	if QM.state ~= state or QM.reason ~= reason then
		QM.hist[#QM.hist + 1] = os.date("%H:%M:%S") .. " " .. state .. ": " .. tostring(reason)
		if #QM.hist > 12 then table.remove(QM.hist, 1) end
	end
	QM.state, QM.reason = state, reason
	if owner then QM.owner = owner end
	if quest then QM.quest = quest end
end
QM.set = qmSet
function QM.report()
	local out = {
		"Trạng thái: " .. QM.state,
		"Lý do: " .. tostring(QM.reason),
		"Quest: " .. tostring(QM.quest or "-") .. " | Chủ: " .. tostring(QM.owner or "-"),
		"Tiêu đề xác nhận trên bảng quest: " .. tostring(QM.confirmed or "-"),
		("Hoàn thành: %d | Đổi quest: %d | Nhận thất bại liên tiếp: %d/4"):format(QM.done, QM.switches, startFails),
	}
	for i = math.max(1, #QM.hist - 3), #QM.hist do out[#out + 1] = QM.hist[i] end
	return table.concat(out, "\n")
end
-- Farm Level gọi mỗi vòng. true = bảng quest đã xác nhận đúng quái đang farm; false = chưa, lý do ở QM.reason
function QM.ensure(owner, mob, qname, qi, qpos)
	if not Library.TM.claim("quest", owner) then
		qmSet("BLOCKED", "Quest đang do " .. tostring(Library.TM.holder("quest")) .. " giữ", owner, qname)
		return false
	end
	if tick() < questRetryAt then
		qmSet("BLOCKED", ("NPC %s chưa xác nhận - nghỉ %d giây rồi thử lại"):format(qname, math.ceil(questRetryAt - tick())), owner, qname)
		return false
	end
	if questActive(mob) then
		startFails = 0
		QM.confirmed = QV.title() or QM.confirmed
		if QM.state ~= "RUNNING" then qmSet("RUNNING", "Đang làm " .. qname, owner, qname) end
		return true
	end
	-- quest đang chạy đã đóng hẳn (game tự hoàn thành khi đủ quái): ghi nhận hoàn thành
	if QM.state == "RUNNING" and not QV.title() then
		QM.done = QM.done + 1
		qmSet("COMPLETED", "Quest " .. tostring(QM.quest) .. " đã đóng", owner, qname)
	end
	-- quest còn hiện nhưng không phải quest cần lúc này (Lv đổi / quest cũ): bỏ, ghi lý do
	local oldT = QV.title()
	if oldT then
		QM.switches = QM.switches + 1
		qmSet("DETECTING", ("Quest cũ '%s' không còn phù hợp, chuyển sang %s"):format(oldT, qname), owner, qname)
		farmMob = nil
		commQuiet("AbandonQuest"); task.wait(0.5)
	end
	qmSet("DETECTING", "Đang tìm NPC nhận " .. qname, owner, qname)
	local r = hrp()
	if not r then qmSet("BLOCKED", "Chờ nhân vật", owner, qname) return false end
	if (r.Position - qpos).Magnitude > 40 then
		qmSet("FOUND", "Đã xác định NPC " .. qname .. ", đang bay tới", owner, qname)
		if not flyWait(CFrame.new(qpos + V3(0, 3, 0)), owner, 180) then
			qmSet("BLOCKED", "Bay tới NPC " .. qname .. " thất bại", owner, qname)
			return false
		end
	end
	if Library.Farm and not Library.Farm.NpcNear(qpos) then
		local Fm = Library.Farm
		Fm.npcWait = Fm.npcWait + 1
		if Fm.npcWait <= 8 then
			Fm.Stats.npcWaits = Fm.Stats.npcWaits + 1
			Fm.Status = "NPC nhiệm vụ chưa xuất hiện - chờ (" .. Fm.npcWait .. "/8)"
			qmSet("DETECTING", "NPC " .. qname .. " chưa xuất hiện (" .. Fm.npcWait .. "/8)", owner, qname)
			task.wait(1.5)
			return false
		end
	end
	if Library.Farm then Library.Farm.npcWait = 0 end
	-- bấm NPC KHÔNG được coi là đã nhận: chờ bảng quest xác nhận
	local before = QV.title()
	qmSet("VERIFYING", "Đã bấm NPC, chờ bảng quest xác nhận " .. qname, owner, qname)
	commQuiet("StartQuest", qname, qi)
	local okc, got = QV.confirmStart(mob, before)
	if okc then
		startFails, questRetryAt = 0, 0
		QM.confirmed = got
		qmSet("RUNNING", "Xác nhận nhận quest: " .. got, owner, qname)
		return true
	end
	startFails = startFails + 1
	local why
	if got and not QV.matches(got, mob) then
		why = "bảng quest hiện '" .. got .. "' không có " .. mob .. " (NPC đưa quest khác)"
		commQuiet("AbandonQuest")
	else
		why = "bảng quest không hiện sau khi bấm NPC"
	end
	qmSet("BLOCKED", ("Chưa xác nhận %s (%d/4): %s"):format(qname, startFails, why), owner, qname)
	if startFails >= 4 then
		startFails = 0
		questRetryAt = tick() + 12
		Library:Notify("Farm Level", "NPC chưa xác nhận nhiệm vụ " .. qname .. ". Tạm chờ 12 giây rồi thử lại; Auto Farm vẫn bật.", 6)
	end
	return false
end

local function farmLevelStep()
	if not Library.TM.claim("target", "AutoFarmLevel") then task.wait(1) return end
	if Library.Flags.FarmCustomMobs and Library.Farm then return Library.Farm.CustomStep() end
	if tick() < questRetryAt then
		task.wait(math.min(1, questRetryAt - tick()))
		return
	end
	local q = pickQuest()
	if not q then
		if not noQuestWarned then noQuestWarned = true; Library:Notify("Farm Level", "Không có quest hợp lệ cho cấp độ/biển này", 4) end
		task.wait(3) return
	end
	local mob, qname, qi, qpos = q[2], q[3], q[4], q[5]
	local r = hrp(); if not r then task.wait(1) return end
	if not QM.ensure("AutoFarmLevel", mob, qname, qi, qpos) then return end
	local e = findMob(mob)
	if e then
		farmMob = e
		local h, er = e:FindFirstChildOfClass("Humanoid"), e:FindFirstChild("HumanoidRootPart")
		local up = math.max(Library.Flags.Distance_Y or 15, 5)
		if er and (r.Position - er.Position).Magnitude > 120 then
			if not flyWait(CFrame.new(er.Position + V3(0, up, 0)), "AutoFarmLevel", 120) then return end
		end
		local t = 0
		if h and Library.Farm then Library.Farm.Status = "Đang đánh " .. e.Name; Library.Farm.Watch(e, h, function() return Library.Flags.AutoFarmLevel and questActive(mob) end)
		elseif h then while Library.Flags.AutoFarmLevel and h.Health > 0 and e.Parent and t < 30 and questActive(mob) do task.wait(0.2); t = t + 0.2 end end
	else
		farmMob = nil
		local sp = spawnPos(mob) or qpos
		flyWait(CFrame.new(sp + V3(0, 40, 0)), "AutoFarmLevel", 120)
		task.wait(1.5)
	end
end
task.spawn(function()
	while gui.Parent do
		if Library.Flags.AutoFarmLevel then
			local ok, err = pcall(farmLevelStep)
			if ok then Library.Errors.AutoFarmLevel = nil else Library:ReportError("AutoFarmLevel", err); task.wait(1) end
			task.wait(0.2)
		else
			if not Library.Flags.AutoFarmRaid then farmMob = nil end
			noQuestWarned = false
			startFails, questRetryAt = 0, 0
			task.wait(0.5)
		end
	end
end)

-- giữ vị trí trên đầu quái, gom quái, đánh
local lastClick = 0
local bmOrig = setmetatable({}, { __mode = "k" })
local function restoreBring()
	for p, o in pairs(bmOrig) do
		if p and p.Parent then pcall(function() p.CanCollide = o end) end
		bmOrig[p] = nil
	end
end
local FARM_KEYS = { AutoFarmLevel = true, AutoFarmRaid = true }
connect(RunService.Heartbeat, function(dt)
	local active = false
	for k in pairs(FARM_KEYS) do if Library.Flags[k] then active = true break end end
	if not active or not farmMob then restoreBring(); return end
	local r = hrp()
	local er = farmMob:FindFirstChild("HumanoidRootPart")
	local h = farmMob:FindFirstChildOfClass("Humanoid")
	if not (r and er and h and h.Health > 0) then return end
	if curTween then return end -- đang bay bằng flyWait: không can thiệp
	equipWeapon()
	local up = math.max(Library.Flags.Distance_Y or 15, 5)
	if not Library.HoldTo(r, CFrame.new(er.Position + V3(0, up, 0), er.Position), dt, er.Position) then return end -- xa >180 studs: để chức năng tự bay tới
	r.AssemblyLinearVelocity = V3(0, 0, 0)
	if Library.Flags.BringMob and (r.Position - er.Position).Magnitude < 60 then
		local n, cap = 0, math.clamp(Library.Flags.BringMobCount or 8, 1, 40)
		for _, o in ipairs(workspace.Enemies:GetChildren()) do
			if n >= cap then break end
			local oh, orr = o:FindFirstChildOfClass("Humanoid"), o:FindFirstChild("HumanoidRootPart")
			if o ~= farmMob and oh and orr and oh.Health > 0 and o.Name == farmMob.Name and (orr.Position - er.Position).Magnitude < 350 then
				n = n + 1
				if (orr.Position - er.Position).Magnitude > 4 then
					if bmOrig[orr] == nil then bmOrig[orr] = orr.CanCollide end
					orr.CFrame = er.CFrame; orr.CanCollide = false
				end
			end
		end
	else
		restoreBring()
	end
	if tick() - lastClick > 0.12 then
		lastClick = tick()
		clickOnce()
	end
end)

-- ===== AUTO RAID =====
local function raidIslands()
	local t = {}
	local wo = workspace:FindFirstChild("_WorldOrigin")
	local loc = wo and wo:FindFirstChild("Locations")
	if loc then for _, c in ipairs(loc:GetChildren()) do local n = tonumber(c.Name:match("^Island (%d)")); if n then t[n] = c end end end
	return t
end
local function raidActive() return next(raidIslands()) ~= nil end
local function findChip()
	local c = char()
	local t = c and c:FindFirstChild("Special Microchip") or LP.Backpack:FindFirstChild("Special Microchip")
	return t
end
local function pressSummon()
	local m = mapFolder(); if not m then return false end
	local holder
	if SEA == 2 then local ci = m:FindFirstChild("CircleIsland"); holder = ci and ci:FindFirstChild("RaidSummon")
	else local bc = m:FindFirstChild("Boat Castle"); holder = bc and bc:FindFirstChild("RaidSummon2") end
	local btn = holder and holder:FindFirstChild("Button")
	local main = btn and btn:FindFirstChild("Main")
	local cd = main and main:FindFirstChild("ClickDetector")
	if not (cd and type(fireclickdetector) == "function") then return false end
	local r = hrp()
	if r and (r.Position - main.Position).Magnitude > 40 then
		if not flyWait(CFrame.new(main.Position + V3(0, 6, 0)), "AutoStartRaid", 120) then return false end
	end
	fireclickdetector(cd)
	return true
end
local raidIdx, lastAwaken = 1, 0
local function raidStep()
	local active = raidActive()
	if not active then raidIdx = 1; if Library.Flags.AutoFarmRaid and not Library.Flags.AutoFarmLevel then farmMob = nil end end
	if Library.Flags.AutoBuyChip and not active and not findChip() then
		commQuiet("RaidsNpc", "Select", Library.Flags.RaidChip or "Flame")
		task.wait(1.5)
	end
	if Library.Flags.AutoStartRaid and not active then
		local chip = findChip()
		if chip then
			local h = hum(); if h and chip.Parent ~= char() then h:EquipTool(chip) end
			if pressSummon() then task.wait(4) end
		end
	end
	if Library.Flags.AutoFarmRaid and active then
		local e = nearestEnemy()
		if e then
			farmMob = e
			local h = e:FindFirstChildOfClass("Humanoid")
			local t = 0
			while Library.Flags.AutoFarmRaid and h and h.Health > 0 and e.Parent and t < 20 do task.wait(0.2); t = t + 0.2 end
		else
			farmMob = nil
			local isl = raidIslands()
			local part = isl[raidIdx] or isl[1]
			local pv = part and pivotOf(part)
			if pv then flyWait(pv + V3(0, 60, 0), "AutoFarmRaid", 40) end
			task.wait(2)
			if not nearestEnemy() then raidIdx = math.min(raidIdx + 1, 5) end
		end
	end
	if Library.Flags.AutoAwakeFruit and not active and tick() - lastAwaken > 10 then
		lastAwaken = tick()
		commQuiet("Awakener", "Check"); commQuiet("Awakener", "Awaken")
	end
end
-- (vòng lặp raid cũ đã gỡ: Library.Raid là máy trạng thái thay thế)


-- ===== KHUNG CHỨC NĂNG: kiểm tra điều kiện, pcall, tắt là dừng, trạng thái thật =====
Library.Features = {}
local function featFail(key, msg, state)
	local F = Library.Features[key]
	F.Enabled, F.Error, F.Status, F.State = false, tostring(msg), "Lỗi: " .. tostring(msg), state or "ERROR"
	Library.LogErr(key, (state or "ERROR") .. ": " .. tostring(msg))
	warn("[Obito] " .. key .. ": " .. tostring(msg))
	Library:Notify("Lỗi " .. key, tostring(msg), 5)
	Library:Set(key, false)
end
-- def = { check ; step -> (chuỗi, trạng thái) ; interval ; onStop ; anyChar }
-- Trạng thái: IDLE CHECKING RUNNING VERIFYING COMPLETED | WAITING BLOCKED ERROR STOPPED UNVERIFIED
function Library:Feature(key, def)
	local F = { Enabled = false, Status = "Chưa khởi tạo", State = "IDLE", Error = nil, token = 0 }
	self.Features[key] = F
	self:OnChange(key, function(on)
		F.token = F.token + 1
		local my = F.token
		if not on then
			F.Enabled = false
			if F.since then F.total = (F.total or 0) + os.clock() - F.since; F.since = nil end
			if F.Error == nil then F.Status, F.State = "Đã tắt", "STOPPED" end
			if def.onStop then pcall(def.onStop) end
			if Library.TM then
				if Library.TM.holder("move") == key then stopFly() end
				if Library.TM.holder("target") == key then farmMob = nil end
				Library.TM.releaseOwner(key)
			end
			if F.conns then for _, c in ipairs(F.conns) do pcall(function() c:Disconnect() end) end F.conns = nil end
			return
		end
		F.Enabled, F.Error, F.Status, F.State = true, nil, "Đang kiểm tra điều kiện", "CHECKING"
		F.since = os.clock()
		if def.check then
			local ok, good, msg = pcall(def.check)
			if not ok then featFail(key, good) return end
			if not good then featFail(key, msg or "Không đủ điều kiện", "BLOCKED") return end
		end
		F.Status, F.State = "Đang chạy", "RUNNING"
		task.spawn(function()
			local errs = 0
			while gui.Parent and F.token == my and Library.Flags[key] do
				local h = hum()
				if not def.anyChar and not (hrp() and h and h.Health > 0) then
					F.Status, F.State = "Chờ nhân vật hồi sinh", "WAITING"
				else
					local ok, res, st = pcall(def.step, F)
					F.lastStep = os.clock()
					if ok then
						errs = 0
						-- cho phép ghi trạng thái cuối khi chính bước này vừa tự tắt công tắc (vd: hoàn tất)
						if F.token == my or (F.token == my + 1 and not Library.Flags[key] and F.Error == nil) then
							if res then F.Status = tostring(res) end
							F.State = (st and Library.States[st]) and st or "RUNNING"
							if (st == "BLOCKED" or st == "ERROR") and res and F.lastLog ~= res then F.lastLog = res; Library.LogErr(key, st .. ": " .. tostring(res)) end
						end
					else
						errs = errs + 1
						F.Status, F.State = "Lỗi tạm thời (" .. errs .. "/5): " .. tostring(res), "WAITING"
						Library.LogErr(key, "lỗi tạm thời " .. errs .. "/5: " .. tostring(res))
						if errs >= 5 then featFail(key, res) return end
					end
				end
				task.wait(def.interval or 1)
			end
		end)
	end)
end

-- ----- tìm / đánh boss theo tên (dùng chung engine farmMob) -----
local function findEnemyNamed(names)
	local r, best, bd = hrp(), nil, math.huge
	local folder = workspace:FindFirstChild("Enemies")
	if not (r and folder) then return end
	for _, e in ipairs(folder:GetChildren()) do
		local h, er = e:FindFirstChildOfClass("Humanoid"), e:FindFirstChild("HumanoidRootPart")
		if h and er and h.Health > 0 then
			for _, n in ipairs(names) do
				if matchMob(e.Name, n) then
					local d = (er.Position - r.Position).Magnitude
					if d < bd then best, bd = e, d end
					break
				end
			end
		end
	end
	return best
end
local lastHop = 0
local function hopMaybe()
	if tick() - lastHop <= 25 then return end
	local G, now = Library.HopGuard, tick()
	local keep = {}
	for _, t in ipairs(G.times) do if now - t < 600 then keep[#keep + 1] = t end end
	G.times = keep
	if #keep >= 6 then
		if not G.blocked then G.blocked = true; Library:Notify("Đổi server", "Đã đổi 6 lần trong 10 phút - tạm dừng để tránh bị chặn", 6) end
		return
	end
	G.blocked = false
	lastHop = now; keep[#keep + 1] = now
	hop("Desc")
end
local function huntFeature(key, label, names, opts)
	opts = opts or {}
	FARM_KEYS[key] = true
	Library.TM.PR[key] = opts.spawn and 30 or 60
	local tgt, snap
	local function core()
		local r = hrp()
		if not r then return "Chờ nhân vật", "WAITING" end
		local TM = Library.TM
		if tgt then
			local h = tgt.hum
			if h and h.Parent and h.Health > 0 and tgt.inst.Parent and os.clock() - tgt.t0 < 600 then
				if not TM.claim("target", key) then return "Mất quyền mục tiêu cho " .. tostring(TM.holder("target")), "WAITING" end
				farmMob = tgt.inst
				local er = tgt.inst:FindFirstChild("HumanoidRootPart")
				if er and (r.Position - er.Position).Magnitude > 120 then
					flyWait(CFrame.new(er.Position + V3(0, math.max(Library.Flags.Distance_Y or 15, 5), 0)), key, 120)
					return "Đang bay tới " .. tgt.inst.Name, "RUNNING"
				end
				local t = 0
				while Library.Flags[key] and h.Parent and h.Health > 0 and tgt.inst.Parent and t < 10 do
					tgt.last = h.Health; TM.claim("target", key); task.wait(0.2); t = t + 0.2
					local er2, r2 = tgt.inst:FindFirstChild("HumanoidRootPart"), hrp()
					if er2 and r2 and (r2.Position - er2.Position).Magnitude < 100 then tgt.near = (tgt.near or 0) + 0.2 end
				end
				if h.Parent then tgt.last = h.Health end
				return ("Đang đánh %s (%d%% máu)"):format(tgt.inst.Name, math.floor(100 * (tgt.last or 0) / math.max(tgt.max, 1))), "RUNNING"
			end
			local done, st = tgt, snap
			tgt, snap, farmMob = nil, nil, nil
			TM.release("target", key)
			local m = Library.Boss.Resolve(key, label, done, st, opts)
			local state = (m:find("Mất mục tiêu", 1, true) or m:find("người khác hạ", 1, true)) and "WAITING" or (m:find("KHÔNG đo", 1, true) and "UNVERIFIED") or "COMPLETED"
			return m, state
		end
		local nm = opts.namesFn and opts.namesFn() or names
		local e = (opts.find and opts.find()) or findEnemyNamed(nm)
		if not e then
			farmMob = nil
			if opts.pre then local m = opts.pre(); if m then return m, "WAITING" end end
			local bst, bd = "UNKNOWN", nil
			if Library.BossState then bst, bd = Library.BossState(nm) end
			if bst == "NOT_LOADED" and not opts.spawn then
				local sp
				for _, n in ipairs(nm) do sp = spawnPos(n); if sp then break end end
				if sp then flyWait(CFrame.new(sp + V3(0, 60, 0)), key, 90); return ("Mục tiêu CHƯA TẢI (điểm spawn cách %dm) - đang bay lại gần để game tải"):format(bd or 0), "RUNNING" end
			end
			if opts.spawn then
				for _, n in ipairs(nm) do
					local sp = spawnPos(n)
					if sp then flyWait(CFrame.new(sp + V3(0, 40, 0)), key, 90); return "Đang bay tới điểm spawn " .. n, "RUNNING" end
				end
			end
			if opts.hop and Library.Flags[opts.hop] then Library.U.pcount("Hops_" .. key); Library.U.pset("LastHop_" .. key, os.time()); hopMaybe(); return "Không thấy " .. label .. " - đang đổi server", "RUNNING" end
			local why = bst == "ABSENT" and ("CHƯA XUẤT HIỆN/đã chết (đang gần điểm spawn %dm)"):format(bd or 0) or (bst == "NOT_LOADED" and "CHƯA TẢI" or "không có điểm spawn đã biết nên không phân biệt được chưa tải hay chưa xuất hiện")
			return "Không thấy " .. label .. ": " .. why, "WAITING"
		end
		local er, h = e:FindFirstChild("HumanoidRootPart"), e:FindFirstChildOfClass("Humanoid")
		if not (er and h) then return "Mục tiêu " .. e.Name .. " chưa tải đủ", "WAITING" end
		local ok, holder = TM.claim("target", key)
		if not ok then return "Nhường mục tiêu cho " .. tostring(holder), "WAITING" end
		if opts.spawn then
			farmMob = e
			if (r.Position - er.Position).Magnitude > 120 then
				flyWait(CFrame.new(er.Position + V3(0, math.max(Library.Flags.Distance_Y or 15, 5), 0)), key, 120)
				return "Đang bay tới " .. e.Name, "RUNNING"
			end
			local t = 0
			while Library.Flags[key] and h.Health > 0 and e.Parent and t < 20 do TM.claim("target", key); task.wait(0.2); t = t + 0.2 end
			return "Đang đánh " .. e.Name, "RUNNING"
		end
		tgt = { inst = e, hum = h, last = h.Health, max = h.MaxHealth, name = e.Name, t0 = os.clock() }
		snap = Library.Boss.Snapshot()
		farmMob = e
		return "Bắt đầu đánh " .. e.Name, "RUNNING"
	end
	Library:Feature(key, {
		interval = 0.5,
		check = function()
			local sea = opts.seaFn and opts.seaFn() or opts.sea
			if sea and SEA ~= sea then return false, "Cần ở Biển " .. sea end
			return true
		end,
		step = function()
			local s, st = core()
			if opts.status then
				local x, st2 = opts.status()
				if x then return s .. " | " .. x, st2 or st end
			end
			return s, st
		end,
		onStop = function() farmMob = nil; tgt, snap = nil, nil end,
	})
end
local ELITES = { "Deandre", "Diablo", "Urban" }
huntFeature("AutoFarmTyrant", "Tyrant of the Skies", { "Tyrant of the Skies" }, { hop = "HopFindTyrant" })
huntFeature("AutoFarmCakePrince", "Cake Prince", { "Cake Prince", "Dough King" }, { sea = 3, after = function() return Library.CakeAfter() end,
	pre = function() -- Cake Land chưa tải: bay lại gần một lần để game tải boss, không bay vòng
		local r = hrp(); local P = V3(-2022, 37, -12029)
		if r and (r.Position - P).Magnitude > 1500 then
			flyWait(CFrame.new(P + V3(0, 60, 0)), "AutoFarmCakePrince", 180)
			return "Đang bay tới Cake Land để game tải boss"
		end
	end })
huntFeature("AutoRipIndra", "rip_indra", { "rip_indra True Form", "rip_indra" })
huntFeature("FarmEliteIndra", "Elite/Indra", { "Deandre", "Diablo", "Urban", "rip_indra True Form", "rip_indra" }, { hop = "HopFarmEliteIndra" })
huntFeature("AutoEliteHunter", "Elite Boss", ELITES, { hop = "HopFarmElite", pre = function() return Library.Elite.Ensure() end, after = function() return Library.Elite.After() end })
huntFeature("AutoFarmDarkbeard", "Darkbeard", { "Darkbeard" }, { hop = "HopFarmDarkbeard" })
huntFeature("AutoFarmSoulReaper", "Soul Reaper", { "Soul Reaper" }, { hop = "HopFarmSoulReaper" })
huntFeature("AutoFarmLawBoss", "Order (Law)", { "Order" })
huntFeature("AutoFarmSeaEvent", "Terror Shark", { "Terrorshark", "Terror Shark" })
-- Farm Bone: xem module G (nhận quest Haunted Castle rồi mới đánh)

-- ----- Nhặt rương (tag _ChestTagged) -----
local CollectionService = game:GetService("CollectionService")
do
	local visited = {}
	Library:Feature("AutoFarmChest", {
		interval = 0.3,
		step = function()
			local r = hrp(); if not r then return "Chờ nhân vật" end
			local best, bpos, bd = nil, nil, math.huge
			for _, c in ipairs(CollectionService:GetTagged("_ChestTagged")) do
				if c:IsDescendantOf(workspace) and not (visited[c] and tick() - visited[c] < 90) then
					local pv = pivotOf(c)
					if pv then
						local d = (pv.Position - r.Position).Magnitude
						if d < bd then best, bpos, bd = c, pv.Position, d end
					end
				end
			end
			if not best then
				if Library.Flags.HopFarmChest then hopMaybe(); return "Hết rương - đang đổi server" end
				return "Không thấy rương (tag _ChestTagged)"
			end
			local s0 = Library.Boss.Snapshot()
			flyWait(CFrame.new(bpos + V3(0, 3, 0)), "AutoFarmChest", 90)
			local r2 = hrp()
			if r2 and (r2.Position - bpos).Magnitude < 40 then flyWait(CFrame.new(bpos), "AutoFarmChest", 15) end
			task.wait(0.8)
			visited[best] = tick()
			local gone = (not best.Parent) or (not best:IsDescendantOf(workspace)) or (not CollectionService:HasTag(best, "_ChestTagged"))
			local dl = Library.U.delta(s0, Library.Boss.Snapshot())
			if gone or #dl > 0 then Library.U.pcount("ChestsOpened"); return "Đã nhặt rương " .. best.Name .. (#dl > 0 and (": " .. table.concat(dl, ", ")) or " (rương biến mất)"), "VERIFYING" end
			return "Đã tới rương " .. best.Name .. " nhưng rương vẫn còn và không đo được vật phẩm", "UNVERIFIED"
		end,
	})
end

-- ----- Trái ác quỷ: tìm / cất / lấy ra -----
local function worldFruits()
	local t = {}
	for _, o in ipairs(workspace:GetChildren()) do
		if (o:IsA("Tool") or o:IsA("Model")) and string.find(o.Name, "Fruit") then
			local hd = o:FindFirstChild("Handle"); if hd then t[#t + 1] = hd end
		end
	end
	return t
end
Library:Feature("AutoFindFruit", {
	interval = 1,
	step = function()
		local r = hrp(); if not r then return "Chờ nhân vật" end
		local best, bd = nil, math.huge
		for _, hd in ipairs(worldFruits()) do
			local d = (hd.Position - r.Position).Magnitude
			if d < bd then best, bd = hd, d end
		end
		if not best then return "Không có trái nào trên map" end
		local function fcount() local n = 0; for _, t in ipairs(LP.Backpack:GetChildren()) do if t:IsA("Tool") and t.ToolTip == "Blox Fruit" then n = n + 1 end end return n end
		local f0 = fcount()
		flyWait(CFrame.new(best.Position + V3(0, 3, 0)), "AutoFindFruit", 120)
		local r2 = hrp()
		if r2 and best.Parent and (r2.Position - best.Position).Magnitude < 40 then flyWait(CFrame.new(best.Position), "AutoFindFruit", 15) end
		task.wait(1)
		local nm = tostring(best.Parent and best.Parent.Name or "trái")
		if fcount() > f0 then return "Đã nhặt " .. nm .. " (xác nhận: số trái trong túi tăng)", "VERIFYING" end
		return "Đã bay tới " .. nm .. " nhưng số trái trong túi không tăng (chưa nhặt được)", "UNVERIFIED"
	end,
})
loop("HopFindFruit", 5, function()
	if Library.Flags.HopFindFruit and #worldFruits() == 0 then hopMaybe() end
end)
local function fruitTools()
	local t = {}
	local c = char()
	for _, src in ipairs({ LP.Backpack, c }) do
		if src then for _, o in ipairs(src:GetChildren()) do
			if o:IsA("Tool") and (o:GetAttribute("OriginalName") or string.find(o.Name, "Fruit")) then t[#t + 1] = o end
		end end
	end
	return t
end
Library:Feature("AutoStoreFruit", {
	interval = 3,
	step = function()
		local t = fruitTools()
		if #t == 0 then return "Không có trái trong túi" end
		local f = t[1]
		local res = commQuiet("StoreFruit", f:GetAttribute("OriginalName") or f.Name, f)
		task.wait(1)
		if not (f.Parent == LP.Backpack or f.Parent == char()) then Library.U.pcount("FruitsStored"); return "Đã cất " .. f.Name .. " (trái rời khỏi túi - xác minh)", "VERIFYING" end
		return "Gửi lệnh cất " .. f.Name .. " (server trả " .. tostring(res) .. ") nhưng trái vẫn trong túi", "UNVERIFIED"
	end,
})
Library:Feature("AutoUnstoreFruit", {
	interval = 4,
	step = function()
		local inv = commQuiet("getInventoryFruits")
		if type(inv) ~= "table" or #inv == 0 then return "Kho không có trái (hoặc remote không trả dữ liệu)" end
		local e = inv[1]
		local name = type(e) == "table" and e.Name or e
		return "Lấy " .. tostring(name) .. " -> server trả về: " .. tostring(commQuiet("LoadFruit", name))
	end,
})
-- cất và lấy ra cùng lúc sẽ lặp vô tận: bật cái này thì tắt cái kia
Library:OnChange("AutoStoreFruit", function(on) if on and Library.Flags.AutoUnstoreFruit then Library:Set("AutoUnstoreFruit", false) end end)
Library:OnChange("AutoUnstoreFruit", function(on) if on and Library.Flags.AutoStoreFruit then Library:Set("AutoStoreFruit", false) end end)

-- ----- Cộng điểm (xác minh bằng việc điểm giảm) -----
Library:Feature("AutoStats", {
	interval = 2,
	step = function()
		local pts = dataVal("Points")
		if type(pts) ~= "number" then return "Không đọc được Data.Points" end
		if pts <= 0 then return "Không còn điểm" end
		commQuiet("AddPoint", Library.Flags.StatTarget or "Melee", pts)
		task.wait(0.6)
		local after = dataVal("Points")
		if type(after) == "number" and after < pts then return ("Đã cộng %d điểm vào %s"):format(pts - after, tostring(Library.Flags.StatTarget)) end
		return "Gửi lệnh nhưng điểm không giảm (remote có thể đã đổi)"
	end,
})
-- ----- Ken: gửi phím E mỗi lần hồi sinh (không xác minh được trạng thái Ken) -----
do
	local lastChar
	Library:Feature("AutoUseKen", {
		interval = 2,
		check = function() return pcall(function() return game:GetService("VirtualInputManager") end) end,
		step = function()
			local c = char()
			if c and c ~= lastChar then
				lastChar = c
				task.wait(3)
				local VIM = game:GetService("VirtualInputManager")
				VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game); task.wait(0.1); VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game)
				task.wait(1.5)
				local on = Library.KenOn and Library.KenOn()
				if on == true then return "Ken đã bật (xác minh bằng cảm biến)", "VERIFYING" end
				if on == false then return "Đã gửi E nhưng Ken chưa bật", "WAITING" end
				return "Đã gửi phím E - game không có cảm biến Ken để xác minh", "UNVERIFIED"
			end
		end,
		onStop = function() lastChar = nil end,
	})
end


-- ===== BỔ SUNG THEO HALLOWIN v22.8 =====
do
	local GuiService = game:GetService("GuiService")
	connect(GuiService.ErrorMessageChanged, function()
		if not Library.Flags.AutoRejoin or hopping or GuiService:GetErrorMessage() == "" then return end
		task.wait(2)
		if closed then return end
		local ok, err = pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
		if not ok then Library:ReportError("AutoRejoin", err) end
	end)

	-- ẩn mưa (tắt thì trả lại như cũ)
	local saved, conns, rainOn = {}, {}, false
	local function hide(d)
		local n = d.Name:lower()
		if not (n:find("rain", 1, true) or n:find("drizzle", 1, true)) then return end
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
			if saved[d] == nil then saved[d] = d.Enabled end
			d.Enabled = false
		elseif d:IsA("Sound") then
			if saved[d] == nil then saved[d] = d.Volume end
			d.Volume = 0
		end
	end
	Library:OnChange("HideRain", function(on)
		if on == rainOn then return end
		rainOn = on
		if on then
			local n = 0
			for _, root in ipairs({ workspace, Lighting }) do
				conns[#conns + 1] = root.DescendantAdded:Connect(function(d) pcall(hide, d) end)
			end
			for _, root in ipairs({ workspace, Lighting }) do
				for _, d in ipairs(root:GetDescendants()) do
					if not rainOn then return end
					pcall(hide, d)
					n = n + 1
					if n % 400 == 0 then task.wait() end
				end
			end
		else
			for _, c in ipairs(conns) do c:Disconnect() end
			table.clear(conns)
			for d, v in pairs(saved) do
				pcall(function() if d:IsA("Sound") then d.Volume = v else d.Enabled = v end end)
			end
			table.clear(saved)
		end
	end)

	-- xoá sương mù
	local fog
	loop("NoFog", 0.5, function()
		if not Library.Flags.NoFog then return end
		fog = fog or { Lighting.FogStart, Lighting.FogEnd, {} }
		Lighting.FogStart, Lighting.FogEnd = 1e9, 1e9
		for _, a in ipairs(Lighting:GetChildren()) do
			if a:IsA("Atmosphere") then
				fog[3][a] = fog[3][a] or { a.Density, a.Haze }
				a.Density, a.Haze = 0, 0
			end
		end
	end)
	Library:OnChange("NoFog", function(on)
		if on or not fog then return end
		Lighting.FogStart, Lighting.FogEnd = fog[1], fog[2]
		for a, v in pairs(fog[3]) do
			if a and a.Parent then pcall(function() a.Density, a.Haze = v[1], v[2] end) end
		end
		fog = nil
	end)

	-- đi xuyên tường: lưu đúng trạng thái gốc để không bật va chạm nhầm cho phụ kiện/part vốn CanCollide=false
	local parts = {}
	local function restoreNoclip()
		for p, original in pairs(parts) do
			if p and p.Parent then pcall(function() p.CanCollide = original end) end
		end
		table.clear(parts)
	end
	connect(RunService.Stepped, function()
		if not Library.Flags.Noclip then return end
		local c = char(); if not c then return end
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") then
				if parts[p] == nil then parts[p] = p.CanCollide end
				if p.CanCollide then p.CanCollide = false end
			end
		end
	end)
	Library:OnChange("Noclip", function(on)
		if not on then restoreNoclip() end
	end)
	connect(LP.CharacterAdded, function() restoreNoclip() end)
	Library._cleanups[#Library._cleanups + 1] = restoreNoclip

	-- ===== MODULE v3: TỘC / HAKI / V4 + XÁC NHẬN BOSS + LƯU TIẾN TRÌNH =====
	-- Nguyên tắc: mọi thao tác đều ĐO LẠI trạng thái sau khi làm (Data.Race, Beli, Fragments, phản hồi server...).
	-- Không đổi được trạng thái => báo rõ phản hồi thô của server, KHÔNG báo "thành công".
	-- Tên remote ghi theo trí nhớ, chưa kiểm chứng trong game: phản hồi thô luôn nằm trong báo cáo Diagnose.
	;(function()
		local RSv = game:GetService("ReplicatedStorage")
		local VIM = game:GetService("VirtualInputManager")
		local GuiService = game:GetService("GuiService")
		local PFILE = FOLDER .. "/Progress.txt"
		local prog, rlog = {}, {}
		Library.RemoteLog = rlog

		---------------------------------------------------------- LƯU TIẾN TRÌNH (sống sót khi vào lại game)
		if canFile then
			pcall(function()
				for k, v in string.gmatch(readfile(PFILE), "([^\r\n:]+):([^\r\n]*)") do prog[k] = v end
			end)
		end
		local pQueued = false
		local function psave()
			if not canFile or pQueued then return end
			pQueued = true
			task.delay(1, function()
				pQueued = false
				local keys = {}
				for k in pairs(prog) do keys[#keys + 1] = k end
				table.sort(keys)
				local out = {}
				for _, k in ipairs(keys) do out[#out + 1] = k .. ":" .. prog[k] end
				ensureFolder()
				pcall(writefile, PFILE, table.concat(out, "\n"))
			end)
		end
		local function pget(k, d) local v = prog[k]; if v == nil then return d end return v end
		local function pset(k, v)
			local s = tostring(v)
			s = s:gsub("[\r\n]", " ")
			prog[k] = s
			psave()
		end
		local function pcount(k) local n = (tonumber(pget(k, "0")) or 0) + 1; pset(k, n); return n end
		Library.Progress = { get = pget, set = pset, data = prog }

		---------------------------------------------------------- GỌI SERVER + GHI PHẢN HỒI THÔ
		local function show(r)
			if type(r) == "table" then
				local ok, s = pcall(function() return HttpService:JSONEncode(r) end)
				return ok and s or "table"
			end
			return tostring(r)
		end
		local function inv(...)
			local a = table.pack(...)
			local done, ok, r = false, false, nil
			task.spawn(function()
				ok, r = pcall(function() return RSv.Remotes.CommF_:InvokeServer(table.unpack(a, 1, a.n)) end)
				done = true
			end)
			local waited = 0
			while not done and waited < 10 do task.wait(0.05); waited = waited + 0.05 end
			if not done then ok, r = false, "timeout 10s (remote không phản hồi)" end
			local p = {}
			for i = 1, a.n do p[i] = tostring(a[i]) end
			rlog[#rlog + 1] = ("%s CommF_(%s) -> %s"):format(os.date("%H:%M:%S"), table.concat(p, ","), ok and show(r) or ("LỖI " .. tostring(r)))
			if #rlog > 80 then table.remove(rlog, 1) end
			return ok, r
		end

		---------------------------------------------------------- TIỆN ÍCH ĐO TRẠNG THÁI
		local function race() local v = dataVal("Race"); return v and tostring(v) or "?" end
		local function raceEvolved()
			local d = LP:FindFirstChild("Data")
			local r = d and d:FindFirstChild("Race")
			return r ~= nil and r:FindFirstChild("Evolved") ~= nil
		end
		local hiOk, hiR, hiAt
		local function hasItem(pat)
			pat = pat:lower()
			for _, holder in ipairs({ LP:FindFirstChildOfClass("Backpack"), char() }) do
				if holder then
					for _, t in ipairs(holder:GetChildren()) do
						if t:IsA("Tool") and t.Name:lower():find(pat, 1, true) then return true end
					end
				end
			end
			local ok, r = hiOk, hiR
			if hiAt == nil or os.clock() - hiAt > 5 then ok, r = inv("getInventory"); hiOk, hiR, hiAt = ok, r, os.clock() end
			if ok and type(r) == "table" then
				for _, e in pairs(r) do
					local n = type(e) == "table" and e.Name or e
					if type(n) == "string" and n:lower():find(pat, 1, true) then return true end
				end
			end
			return false
		end
		local FULL_MOON = { ["http://www.roblox.com/asset/?id=9709149431"] = true, ["rbxassetid://9709149431"] = true }
		local function fullMoon()
			local sky = Lighting:FindFirstChildOfClass("Sky")
			return sky ~= nil and FULL_MOON[sky.MoonTextureId] == true
		end
		local function snapshot()
			local s = { beli = dataVal("Beli") or 0, frag = dataVal("Fragments") or 0, exp = dataVal("Exp") or 0, lvl = dataVal("Level") or 0, items = {} }
			for _, holder in ipairs({ LP:FindFirstChildOfClass("Backpack"), char() }) do
				if holder then
					for _, t in ipairs(holder:GetChildren()) do
						if t:IsA("Tool") then s.items[t.Name] = (s.items[t.Name] or 0) + 1 end
					end
				end
			end
			return s
		end
		local function delta(a, b)
			local parts = {}
			if b.beli ~= a.beli then parts[#parts + 1] = ("Beli %+d"):format(math.floor(b.beli - a.beli)) end
			if b.frag ~= a.frag then parts[#parts + 1] = ("Fragments %+d"):format(math.floor(b.frag - a.frag)) end
			if b.lvl ~= a.lvl then parts[#parts + 1] = ("Level %+d"):format(b.lvl - a.lvl)
			elseif b.exp ~= a.exp then parts[#parts + 1] = ("Exp %+d"):format(math.floor(b.exp - a.exp)) end
			for n, c in pairs(b.items) do
				if (a.items[n] or 0) < c then parts[#parts + 1] = "+" .. n end
			end
			return parts
		end

		---------------------------------------------------------- HỘP THOẠI XÁC NHẬN (Accept / Yes / Confirm)
		local YES = { ["yes"] = true, ["accept"] = true, ["confirm"] = true, ["ok"] = true, ["đồng ý"] = true, ["có"] = true }
		local function visibleChain(d)
			local a = d
			while a do
				if a:IsA("GuiObject") and not a.Visible then return false end
				if a:IsA("ScreenGui") and not a.Enabled then return false end
				a = a.Parent
			end
			return true
		end
		local function findDialogButton()
			local pg = LP:FindFirstChild("PlayerGui"); if not pg then return end
			for _, d in ipairs(pg:GetDescendants()) do
				if d:IsA("TextButton") and YES[vnLower((d.Text:gsub("^%s+", ""):gsub("%s+$", "")))] and visibleChain(d) then return d end
			end
		end
		local function clickGui(btn)
			if type(firesignal) == "function" then
				if pcall(firesignal, btn.MouseButton1Click) then return true end
			end
			local p, s, inset = btn.AbsolutePosition, btn.AbsoluteSize, GuiService:GetGuiInset()
			local x, y = p.X + s.X / 2, p.Y + s.Y / 2 + inset.Y
			VIM:SendMouseButtonEvent(x, y, 0, true, game, 0); task.wait(0.05); VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
			return true
		end
		-- bấm rồi kiểm tra nút đã biến mất chưa
		local function acceptDialog()
			local b = findDialogButton()
			if not b then return nil end
			local txt = b.Text
			clickGui(b)
			task.wait(0.8)
			local gone = (not b.Parent) or (not visibleChain(b))
			return gone and ("Đã bấm '" .. txt .. "' (hộp thoại đã đóng)") or ("Đã bấm '" .. txt .. "' nhưng hộp thoại vẫn còn")
		end

		---------------------------------------------------------- XÁC NHẬN HẠ BOSS
		local B = {}
		Library.Boss = B
		function B.Snapshot() return snapshot() end
		-- t = { inst, hum, last, max, name }
		function B.Resolve(key, label, t, snap, opts)
			local h = t.hum
			local hpNow = (h and h.Parent) and h.Health or nil
			local kind
			if hpNow and hpNow <= 0 then kind = "killed"
			elseif not t.inst.Parent and (t.last or math.huge) <= (t.max or 1) * 0.15 then kind = "probable"
			else kind = "lost" end
			if kind == "lost" then
				pcount("Lost_" .. key)
				return ("Mất mục tiêu %s khi còn %d%% máu - KHÔNG tính là đã hạ"):format(t.name, math.floor(((t.last or 0) / math.max(t.max or 1, 1)) * 100))
			end
			local parts
			for _ = 1, 10 do
				parts = delta(snap, snapshot())
				if #parts > 0 then break end
				task.wait(0.5)
			end
			if kind ~= "lost" and (t.near or 0) < 3 then
				pcount("KilledByOthers_" .. key)
				return ("%s chết khi bạn không ở gần (người khác hạ?) - KHÔNG tính vào số đã hạ"):format(t.name)
			end
			local defeated = pcount("Defeated_" .. key)
			local msg
			if #parts > 0 then
				pcount("Rewarded_" .. key)
				msg = ("ĐÃ HẠ %s (lần %d) - nhận: %s"):format(t.name, defeated, table.concat(parts, ", "))
			else
				msg = ("Đã hạ %s (lần %d) nhưng KHÔNG đo được phần thưởng trong 5 giây (người khác hạ / drop không đo được)"):format(t.name, defeated)
			end
			if kind == "probable" then msg = msg .. " [boss biến mất lúc còn ít máu, coi là đã chết]" end
			pset("LastKill_" .. key, os.time()); pset("LastKillJob_" .. key, game.JobId)
			local extra = opts and opts.after and opts.after(#parts > 0)
			if extra then msg = msg .. " | " .. tostring(extra) end
			return msg
		end

		---------------------------------------------------------- ELITE HUNTER: nhận nhiệm vụ + đọc tiến trình thật
		local E, lastEliteAsk = {}, 0
		Library.Elite = E
		function E.Progress()
			local ok, r = inv("EliteHunter", "Progress")
			if ok and tonumber(r) then return tonumber(r) end
			return nil
		end
		function E.Ensure()
			if questVisible() then return nil end
			if tick() - lastEliteAsk < 6 then return "Chờ trước khi xin nhiệm vụ Elite" end
			lastEliteAsk = tick()
			local ok, r = inv("EliteHunter")
			task.wait(1.5)
			if questVisible() then return "Đã nhận nhiệm vụ Elite (đã thấy bảng quest)" end
			return "Xin nhiệm vụ Elite: server trả " .. (ok and show(r) or "lỗi") .. " (chưa thấy bảng quest)"
		end
		function E.After()
			local p = E.Progress()
			if p then pset("Elite_progress", p) end
			return p and ("Elite Progress = " .. p) or "Không đọc được Elite Progress"
		end
		-- Nhận quest "Defeat Tyrant of the Skies": cùng NPC Elite Hunter; chỉ có khi Tyrant còn sống và KHÔNG có Elite Pirate nào sống
		Library:Feature("AcceptQuestTyrant", {
			interval = 3,
			check = function()
				if SEA ~= 3 then return false, "Quest Tyrant chỉ có ở Biển 3" end
				return true
			end,
			step = function()
				local ty = findEnemyNamed({ "Tyrant of the Skies" })
				if not ty then return "Chưa có Tyrant of the Skies trong server - Elite Hunter chưa có quest Tyrant", "WAITING" end
				if findEnemyNamed(ELITES) then return "Đang có Elite Pirate sống - Elite Hunter sẽ đưa quest Elite chứ không phải Tyrant", "BLOCKED" end
				if questVisible() then return "Bảng quest đang hiện (" .. tostring(QV.title() or "?") .. ")", "RUNNING" end
				return E.Ensure() or "Đã nhận quest", "VERIFYING"
			end,
		})

		---------------------------------------------------------- CAKE PRINCE
		local function cakeStatus()
			local ok, r = inv("CakePrinceSpawner")
			return ok and show(r) or nil
		end
		function Library.CakeAfter() return "Spawner: " .. tostring(cakeStatus()) end
		local function pickCake()
			local lv, best = dataVal("Level") or 1, nil
			for _, q in ipairs(QUESTS[3] or {}) do
				if not q.invalid and (q[3] == "CakeQuest1" or q[3] == "CakeQuest2") and q[1] <= lv and (not (Library.Flags.CakeMob and Library.Flags.CakeMob ~= "Tự Động") or q[2] == Library.Flags.CakeMob) then best = q end
			end
			return best
		end
		do
			local paused, started = false, false
			Library:Feature("FarmCakeQuest", {
				interval = 3,
				check = function()
					if SEA ~= 3 then return false, "Cake Quest chỉ có ở Biển 3" end
					if (dataVal("Level") or 0) < 2200 then return false, "Cần Level >= 2200" end
					return true
				end,
				step = function()
					if Library.ForceQuest and Library.ForceQuest ~= pickCake then return "Farm Bone đang giữ quyền chọn quest - tắt nó trước", "BLOCKED" end
					Library.ForceQuest = pickCake
					local boss = findEnemyNamed({ "Cake Prince", "Dough King" })
					if boss then
						if Library.Flags.AutoFarmLevel then Library:Set("AutoFarmLevel", false); paused = true end
						return "Boss " .. boss.Name .. " đã xuất hiện - tạm dừng farm quái (bật Auto Farm Cake Prince để đánh)"
					end
					if paused then paused = false; Library:Set("AutoFarmLevel", true) end
					if not Library.Flags.AutoFarmLevel then Library:Set("AutoFarmLevel", true); started = true end
					return "Đang farm Cake Quest | Spawner: " .. tostring(cakeStatus())
				end,
				onStop = function()
					if Library.ForceQuest == pickCake then Library.ForceQuest = nil end
					if started and Library.Flags.AutoFarmLevel then Library:Set("AutoFarmLevel", false) end
					started, paused = false, false
				end,
			})
			Library:Feature("AutoSpawnBoss", {
				interval = 10,
				check = function()
					if SEA ~= 3 then return false, "Spawn Cake Prince chỉ ở Biển 3" end
					return true
				end,
				step = function()
					local b = findEnemyNamed({ "Cake Prince", "Dough King" })
					if b then return "Boss " .. b.Name .. " đã có trong server" end
					local s = cakeStatus()
					task.wait(3)
					b = findEnemyNamed({ "Cake Prince", "Dough King" })
					if b then pset("Spawned_CakePrince", os.time()); return "ĐÃ SPAWN " .. b.Name .. " (xác nhận trong workspace.Enemies)" end
					return "Đã gọi spawner nhưng chưa có boss. Phản hồi: " .. tostring(s)
				end,
			})
		end

		---------------------------------------------------------- BOSS THỨC TỈNH
		local function awakenedFind()
			local folder, r = workspace:FindFirstChild("Enemies"), hrp()
			if not (folder and r) then return end
			local wanted
			if not Library.Flags.SelectAllAwakened then
				wanted = {}
				for n in tostring(Library.Flags.AwakenedNames or ""):gmatch("[^,]+") do
					n = n:gsub("^%s+", "")
					n = n:gsub("%s+$", "")
					if n ~= "" then wanted[#wanted + 1] = vnLower(n) end
				end
			end
			local best, bv = nil, math.huge
			for _, e in ipairs(folder:GetChildren()) do
				local h, er = e:FindFirstChildOfClass("Humanoid"), e:FindFirstChild("HumanoidRootPart")
				local nm = vnLower(e.Name)
				if h and er and h.Health > 0 and nm:find("awakened", 1, true) then
					local okName = wanted == nil
					if wanted then for _, w in ipairs(wanted) do if nm:find(w, 1, true) then okName = true break end end end
					if okName then
						local v = (Library.Flags.AwakenedMode == "Máu thấp nhất") and h.Health or (er.Position - r.Position).Magnitude
						if v < bv then best, bv = e, v end
					end
				end
			end
			return best
		end
		huntFeature("FarmAwakenedLoop", "Boss Thức Tỉnh", {}, { hop = "HopFindAwakened", find = awakenedFind })
		huntFeature("AutoFarmCursedCaptain", "Cursed Captain", { "Cursed Captain" }, { sea = 2, hop = "HopCursedCaptain" })

		---------------------------------------------------------- TỰ BẬT TỘC V3 / V4 (có xác minh)
		do
			local fails4, lastV3 = 0, 0
			Library:Feature("AutoTurnOnV4", {
				interval = 2,
				step = function()
					local c, h = char(), hum()
					if not (c and h and h.Health > 0) then return "Chờ nhân vật" end
					if UIS:GetFocusedTextBox() then return "Đang gõ chữ, tạm dừng" end
					local on = c:FindFirstChild("RaceTransformed")
					if on and on.Value then fails4 = 0; return "V4 đang bật (RaceTransformed = true)" end
					local energy = c:FindFirstChild("RaceEnergy")
					if not energy then return "Chưa có Tộc V4 (nhân vật không có RaceEnergy)" end
					if energy.Value < 1 then return ("Chờ đầy năng lượng: %d%%"):format(math.floor(energy.Value * 100)) end
					VIM:SendKeyEvent(true, Enum.KeyCode.Y, false, game); task.wait(0.1); VIM:SendKeyEvent(false, Enum.KeyCode.Y, false, game)
					task.wait(1.5)
					local t2 = c:FindFirstChild("RaceTransformed")
					if t2 and t2.Value then fails4 = 0; pset("V4_lastOn", os.time()); return "Đã bật V4 (đã xác minh RaceTransformed)" end
					fails4 = fails4 + 1
					if fails4 >= 3 then task.wait(10); fails4 = 0; return "Gửi phím Y 3 lần nhưng V4 không bật - kiểm tra phím Y / trạng thái nhân vật" end
					return ("Đã gửi Y nhưng chưa bật (%d/3)"):format(fails4)
				end,
			})
			Library:Feature("AutoTurnOnV3", {
				interval = 3,
				step = function()
					local c, h = char(), hum()
					if not (c and h and h.Health > 0) then return "Chờ nhân vật" end
					local on = c:FindFirstChild("RaceTransformed")
					if on and on.Value then return "V4 đang bật, bỏ qua V3" end
					if tick() - lastV3 < 8 then return "Chờ hồi chiêu kỹ năng tộc" end
					lastV3 = tick()
					local ok, err = pcall(function() RSv.Remotes.CommE:FireServer("ActivateAbility") end)
					if not ok then error(err) end
					return "Đã gửi ActivateAbility (V3 không có cờ trạng thái để xác minh)"
				end,
			})
		end

		---------------------------------------------------------- MUA MÀU HAKI (đo Beli/Fragments để biết có mua được không)
		do
			local noChange = 0
			Library:Feature("AutoBuyHakiColor", {
				interval = 20,
				step = function()
					local a = snapshot()
					local ok, r = inv("ColorsDealer", "2")
					task.wait(1.2)
					local parts = delta(a, snapshot())
					if #parts > 0 then noChange = 0; pcount("HakiColorBuys"); return "Đã mua màu Haki - " .. table.concat(parts, ", ") end
					noChange = noChange + 1
					if noChange >= 3 then
						Library:Notify("Màu Haki", "3 lần liên tiếp không trừ tiền. Phản hồi server: " .. (ok and show(r) or "lỗi"), 6)
						noChange = 0
						Library:Set("AutoBuyHakiColor", false)
					end
					return ("Không mua được (%d/3). Phản hồi: %s"):format(noChange, ok and show(r) or "lỗi")
				end,
			})
		end

		---------------------------------------------------------- AUTO RACE V3 / V4: đọc phản hồi, hành động, đọc lại, so sánh
		do
			local v3stall, v3last = 0, pget("V3_last", "")
			Library:Feature("AutoRaceV3", {
				interval = 8,
				check = function()
					if SEA < 2 then return false, "Cần Biển 2 trở lên" end
					if not raceEvolved() then return false, "Cần Tộc V2 (Evolved) trước khi làm V3" end
					return true
				end,
				step = function()
					local a0 = snapshot()
					local _, r1 = inv("Wenlocktoad", "1")
					local before = show(r1)
					local _, r2 = inv("Wenlocktoad", "2")
					task.wait(1)
					local _, r3 = inv("Wenlocktoad", "1")
					local after = show(r3)
					pset("V3_check", after); pset("V3_action", show(r2))
					local parts = delta(a0, snapshot())
					if after ~= before or after ~= v3last or #parts > 0 then
						v3last = after; v3stall = 0; pset("V3_last", after); pcount("V3_changes"); Library.EventManager.Log("Race", "V3 phản hồi server đổi: " .. before .. " -> " .. after)
						return "Tiến trình V3 thay đổi: " .. before .. " -> " .. after .. (#parts > 0 and (" | " .. table.concat(parts, ", ")) or "")
					end
					v3stall = v3stall + 1
					if v3stall >= 3 then
						v3stall = 0
						Library:Notify("Auto Race V3", "Server không đổi sau 3 lần. Phản hồi: " .. after .. ". Có thể thiếu điều kiện nhiệm vụ.", 7)
						Library:Set("AutoRaceV3", false)
					end
					return "Server không đổi: " .. after .. " (" .. v3stall .. "/3)"
				end,
			})

			local v4stall, v4last, v4idx = 0, pget("V4_last", ""), 1
			local ACTS = { "Begin", "Teleport", "Continue" }
			Library:Feature("AutoRaceV4", {
				interval = 10,
				check = function()
					if SEA ~= 3 then return false, "Race V4 chỉ làm ở Biển 3" end
					if not raceEvolved() then return false, "Cần Tộc V2 (Evolved) trước" end
					return true
				end,
				step = function()
					local _, c0 = inv("RaceV4Progress", "Check")
					local cur = show(c0)
					pset("V4_check", cur)
					if cur ~= v4last then v4last = cur; pset("V4_last", cur); v4stall = 0; pcount("V4_changes"); Library.EventManager.Log("Race", "V4 tiến trình đổi: " .. cur) end
					local cf = findNamed({ "temple of time", "templeoftime" })
					local r = hrp()
					if not (cf and r) then return "Không thấy Đền Thời Gian trong map (chưa tải tới gần?). Check = " .. cur end
					if (r.Position - cf.Position).Magnitude > 250 then
						flyWait(cf + V3(0, 8, 0), "AutoRaceV4", 120)
						return "Đang bay tới Đền Thời Gian. Check = " .. cur
					end
					local moon = fullMoon()
					local info = ("Trăng tròn=%s | Mirror Fractal=%s | Check=%s"):format(tostring(moon), tostring(hasItem("mirror fractal")), cur)
					if not moon then return "Chờ trăng tròn. " .. info end
					local act = ACTS[v4idx]
					local _, ar = inv("RaceV4Progress", act)
					task.wait(1.5)
					local _, c1 = inv("RaceV4Progress", "Check")
					local after = show(c1)
					if after ~= cur then
						v4last = after; pset("V4_last", after); v4stall = 0; pcount("V4_changes"); Library.EventManager.Log("Race", "V4 hành động '" .. act .. "' làm tiến trình đổi: " .. after)
						return ("Hành động '%s' làm tiến trình đổi: %s -> %s"):format(act, cur, after)
					end
					v4idx = v4idx % #ACTS + 1
					v4stall = v4stall + 1
					if v4stall >= #ACTS * 2 then
						v4stall = 0
						Library:Notify("Auto Race V4", "Đã thử đủ các bước nhưng server không đổi. Phản hồi: " .. after, 7)
						Library:Set("AutoRaceV4", false)
					end
					return ("Thử '%s' -> server trả %s, tiến trình không đổi (%d)"):format(act, show(ar), v4stall)
				end,
			})
		end

		---------------------------------------------------------- GEAR V4 / DRACO
		do
			local cache, cacheAt = { normal = {}, draco = {} }, -100
			local function scanGears()
				if os.clock() - cacheAt < 10 then return end
				cacheAt = os.clock()
				cache = { normal = {}, draco = {} }
				local m = mapFolder(); if not m then return end
				for _, d in ipairs(m:GetDescendants()) do
					if d:IsA("ClickDetector") or d:IsA("ProximityPrompt") then
						local part = d.Parent
						local n = ((part and part.Name) or ""):lower() .. "/" .. ((part and part.Parent and part.Parent.Name) or ""):lower()
						if n:find("gear", 1, true) then
							local list = n:find("draco", 1, true) and cache.draco or cache.normal
							list[#list + 1] = d
						end
					end
				end
				for _, l in pairs(cache) do table.sort(l, function(x, y) return x.Parent.Name < y.Parent.Name end) end
			end
			local function gearFeature(key, kind, selKey)
				Library:Feature(key, {
					interval = 5,
					check = function()
						if SEA ~= 3 then return false, "Gear V4 ở Biển 3 (Đền Thời Gian)" end
						return true
					end,
					step = function()
						local c = char()
						if not (c and c:FindFirstChild("RaceEnergy")) then return "Chưa có Tộc V4 (không có RaceEnergy)" end
						scanGears()
						local list = cache[kind]
						if #list == 0 then return "Không thấy vật thể Gear nào trong map (chưa tải tới gần hoặc đã chọn xong)" end
						local idx = tonumber(tostring(Library.Flags[selKey] or "Gear 1"):match("%d+")) or 1
						local d = list[math.min(idx, #list)]
						local part = d.Parent
						if not (part and part:IsA("BasePart")) then return "Gear không có BasePart hợp lệ" end
						local r = hrp(); if not r then return "Chờ nhân vật" end
						if (r.Position - part.Position).Magnitude > 15 then
							flyWait(CFrame.new(part.Position + V3(0, 4, 0)), key, 90)
						end
						local before = #list
						if d:IsA("ClickDetector") then
							if type(fireclickdetector) ~= "function" then error("Executor không hỗ trợ fireclickdetector") end
							fireclickdetector(d)
						else
							if type(fireproximityprompt) ~= "function" then error("Executor không hỗ trợ fireproximityprompt") end
							fireproximityprompt(d)
						end
						task.wait(1.5)
						local gone = (not d.Parent) or (d:IsA("ProximityPrompt") and not d.Enabled)
						cacheAt = -100; scanGears()
						if gone or #cache[kind] < before then pset("Gear_" .. kind, idx); return ("Đã chọn %s (xác nhận: vật thể biến mất)"):format(tostring(Library.Flags[selKey])) end
						return "Đã kích hoạt " .. part.Name .. " nhưng vật thể vẫn còn - chưa xác nhận được"
					end,
				})
			end
			gearFeature("AutoChooseGear", "normal", "GearType")
			gearFeature("AutoChooseGearDraco", "draco", "GearTypeDraco")
			Library.GearInfo = function() scanGears(); return #cache.normal, #cache.draco end
		end

		---------------------------------------------------------- LẤY TỘC: GHOUL / CYBORG
		do
			local ownHunt, ownDark = false, false
			Library:Feature("AutoGetGhoul", {
				interval = 3,
				check = function()
					if race() == "Ghoul" then return false, "Bạn đã là Ghoul" end
					if SEA ~= 2 then return false, "Cursed Captain chỉ có ở Biển 2" end
					return true
				end,
				step = function()
					if race() == "Ghoul" then
						Library:Notify("Ghoul", "Đã thành Ghoul (xác nhận Data.Race)", 5)
						pset("Race_done", "Ghoul")
						Library:Set("AutoGetGhoul", false)
						return "Hoàn tất: Data.Race = Ghoul"
					end
					if not Library.Flags.AutoFarmCursedCaptain then Library:Set("AutoFarmCursedCaptain", true); ownHunt = true end
					local d = acceptDialog()
					local kills = pget("Defeated_AutoFarmCursedCaptain", "0")
					return ("Đang săn Cursed Captain (đã hạ %s lần). Tộc hiện tại: %s%s"):format(kills, race(), d and (" | " .. d) or "")
				end,
				onStop = function()
					if ownHunt and Library.Flags.AutoFarmCursedCaptain then Library:Set("AutoFarmCursedCaptain", false) end
					ownHunt = false
				end,
			})
			Library:Feature("AutoGetCyborg", {
				interval = 4,
				check = function()
					if race() == "Cyborg" then return false, "Bạn đã là Cyborg" end
					return true
				end,
				step = function()
					if race() == "Cyborg" then
						Library:Notify("Cyborg", "Đã thành Cyborg (xác nhận Data.Race)", 5)
						pset("Race_done", "Cyborg")
						Library:Set("AutoGetCyborg", false)
						return "Hoàn tất: Data.Race = Cyborg"
					end
					local frag = dataVal("Fragments") or 0
					if frag < 2500 then return ("Thiếu Fragments: %d/2500"):format(frag) end
					if not hasItem("fist of darkness") then
						if SEA ~= 2 then return "Chưa có Fist of Darkness: sang Biển 2 để farm Darkbeard" end
						if not Library.Flags.AutoFarmDarkbeard then Library:Set("AutoFarmDarkbeard", true); ownDark = true end
						return "Đang farm Darkbeard lấy Fist of Darkness"
					end
					if ownDark and Library.Flags.AutoFarmDarkbeard then Library:Set("AutoFarmDarkbeard", false); ownDark = false end
					local cf = findNamed({ "cyborg", "beck" }, { npcFolder() })
					if not cf then return "Đủ điều kiện nhưng không thấy NPC Cyborg ở Biển hiện tại" end
					local r = hrp(); if not r then return "Chờ nhân vật" end
					if (r.Position - cf.Position).Magnitude > 20 then
						flyWait(cf * CFrame.new(0, 3, 6), "AutoGetCyborg", 120)
						return "Đang bay tới NPC Cyborg"
					end
					local ok, resp = inv("CyborgTrainer", "Buy")
					task.wait(1.5)
					local d = acceptDialog()
					task.wait(1)
					if race() == "Cyborg" then return "Đã đổi sang Cyborg (xác nhận Data.Race)" end
					return ("Gọi mua Cyborg: server trả %s, tộc vẫn là %s%s"):format(ok and show(resp) or "lỗi", race(), d and (" | " .. d) or "")
				end,
				onStop = function()
					if ownDark and Library.Flags.AutoFarmDarkbeard then Library:Set("AutoFarmDarkbeard", false) end
					ownDark = false
				end,
			})
			Library:Feature("AutoAcceptCyborg", {
				interval = 1,
				step = function()
					local d = acceptDialog()
					return d or "Chưa có hộp thoại xác nhận"
				end,
			})
		end

		---------------------------------------------------------- GHI REMOTE KHI THAO TÁC TAY (để lấy đúng tham số)
		do
			local hooked = false
			local function install()
				if hooked then return true end
				if not (type(hookmetamethod) == "function" and type(getnamecallmethod) == "function") then return false end
				local old
				local fn = function(self, ...)
					if Library.Flags.LearnRemotes and getnamecallmethod() == "InvokeServer" and not (type(checkcaller) == "function" and checkcaller()) then
						local okn, nm = pcall(function() return self.Name end)
						if okn and nm == "CommF_" then
							local a = table.pack(...)
							local p = {}
							for i = 1, a.n do p[i] = tostring(a[i]) end
							rlog[#rlog + 1] = "[TAY] CommF_(" .. table.concat(p, ",") .. ")"
							local lm = {}
							for i = 1, a.n do local v = a[i]; local tv = type(v); lm[i] = (tv == "string" or tv == "number" or tv == "boolean") and v or "?" end
							Library.LastManual = lm
							if #rlog > 80 then table.remove(rlog, 1) end
						end
					end
					return old(self, ...)
				end
				if type(newcclosure) == "function" then fn = newcclosure(fn) end
				local ok = pcall(function() old = hookmetamethod(game, "__namecall", fn) end)
				hooked = ok and old ~= nil
				return hooked
			end
			Library:OnChange("LearnRemotes", function(on)
				if on and not install() then
					Library:Notify("Ghi Remote", "Executor không hỗ trợ hookmetamethod", 4)
					Library:Set("LearnRemotes", false)
				end
			end)
		end

		Library.U = { inv = inv, show = show, pget = pget, pset = pset, pcount = pcount, hasItem = hasItem, snapshot = snapshot, delta = delta, acceptDialog = acceptDialog }
		---------------------------------------------------------- TIẾP TỤC SAU KHI VÀO LẠI
		if type(queue_on_teleport) == "function" and type(genv.ObitoReloadSource) == "string" then
			pcall(queue_on_teleport, genv.ObitoReloadSource)
		end
		task.defer(function()
			local n = 0
			for k in pairs(prog) do if k:find("^Defeated_") then n = n + 1 end end
			if n > 0 or prog.V3_last or prog.V4_last then
				Library:Notify("Tiến trình", "Đã nạp tiến trình cũ từ Progress.txt (V3/V4, số boss đã hạ...)", 4)
			end
		end)
	end)()

	-- ===== MODULE A (v1): HELPER CHUNG + RAID + ESP =====
	;(function()
		local U = Library.U
		local inv, show, pget, pset, pcount, hasItem, snapshot, delta = U.inv, U.show, U.pget, U.pset, U.pcount, U.hasItem, U.snapshot, U.delta
		local TM = Library.TM
		local VIM = game:GetService("VirtualInputManager")

		---------------------------------------------------------- VÒNG ĐỜI
		connect(LP.CharacterAdded, function() stopFly(); TM.releaseAll() end)
		Library._cleanups[#Library._cleanups + 1] = function() TM.releaseAll() end

		---------------------------------------------------------- KHO ĐỒ (Inventory Manager)
		local invCache, invAt = nil, -100
		local function invList(force)
			if invCache and not force and os.clock() - invAt < 4 then return invCache end
			local ok, r = inv("getInventory")
			local m = { byName = {}, byType = {}, list = {}, ok = ok }
			if ok and type(r) == "table" then
				for _, e in pairs(r) do
					local nm, cnt, ty, ms
					if type(e) == "table" then nm, cnt, ty, ms = e.Name, tonumber(e.Count or e.Amount or e.Quantity) or 1, e.Type, e.Mastery
					elseif type(e) == "string" then nm, cnt = e, 1 end
					if type(nm) == "string" then
						local k = nm:lower()
						m.byName[k] = (m.byName[k] or 0) + cnt
						local tk = ty and tostring(ty) or "?"
						m.byType[tk] = (m.byType[tk] or 0) + cnt
						m.list[#m.list + 1] = { name = nm, count = cnt, type = tk, mastery = ms }
					end
				end
			end
			invCache, invAt = m, os.clock()
			return m
		end
		local function toolsOf()
			local t = {}
			for _, holder in ipairs({ LP:FindFirstChildOfClass("Backpack"), char() }) do
				if holder then for _, o in ipairs(holder:GetChildren()) do if o:IsA("Tool") then t[#t + 1] = o end end end
			end
			return t
		end
		local function countItem(name, force)
			name = name:lower()
			local n = invList(force).byName[name] or 0
			local tn = 0
			for _, t in ipairs(toolsOf()) do if t.Name:lower() == name then tn = tn + 1 end end
			return math.max(n, tn)
		end
		local function mastery(tool)
			local l = tool:FindFirstChild("Level")
			return l and tonumber(l.Value) or nil
		end
		U.invList, U.toolsOf, U.countItem, U.mastery = invList, toolsOf, countItem, mastery

		---------------------------------------------------------- TƯƠNG TÁC NPC / VẬT THỂ
		local function matchesAny(n, pats) n = n:lower(); for _, p in ipairs(pats) do if n:find(p, 1, true) then return true end end return false end
		local function findInst(pats, roots)
			for _, root in ipairs(roots or { npcFolder(), mapFolder(), workspace }) do
				if root then
					for _, c in ipairs(root:GetChildren()) do
						if (c:IsA("Model") or c:IsA("BasePart")) and matchesAny(c.Name, pats) and pivotOf(c) then return c end
					end
				end
			end
		end
		-- bay tới đối tượng, kích hoạt prompt/detector gần nhất. Trả (true|nil, mô_tả, state)
		local function interact(pats, key, roots)
			local inst = findInst(pats, roots)
			if not inst then return nil, "Không thấy '" .. pats[1] .. "' ở Biển hiện tại", "BLOCKED" end
			local pv, r = pivotOf(inst), hrp()
			if not r then return nil, "Chờ nhân vật", "WAITING" end
			if (r.Position - pv.Position).Magnitude > 14 then
				flyWait(pv * CFrame.new(0, 3, 5), key, 120)
				return nil, "Đang bay tới " .. inst.Name, "RUNNING"
			end
			for _, d in ipairs(inst:GetDescendants()) do
				if d:IsA("ProximityPrompt") and type(fireproximityprompt) == "function" then fireproximityprompt(d); return true, "Đã kích hoạt prompt của " .. inst.Name end
				if d:IsA("ClickDetector") and type(fireclickdetector) == "function" then fireclickdetector(d); return true, "Đã click " .. inst.Name end
			end
			return false, "Không có prompt/click trong " .. inst.Name .. " (có thể tương tác bằng hộp thoại/remote)", "BLOCKED"
		end
		U.findInst, U.interact, U.matchesAny = findInst, interact, matchesAny

		---------------------------------------------------------- REMOTE ĐÃ "HỌC" (replay) - dùng cho mục chưa biết remote
		local function learned(key)
			local s = pget("Learned_" .. key, nil)
			if not s then return nil end
			local ok, t = pcall(function() return HttpService:JSONDecode(s) end)
			return (ok and type(t) == "table" and #t > 0) and t or nil
		end
		local function runLearned(key)
			local t = learned(key)
			if not t then return nil end
			return inv(table.unpack(t, 1, #t))
		end
		U.learned, U.runLearned = learned, runLearned
		function Library.AssignLearned()
			local key, lm = Library.Flags.LearnTarget, Library.LastManual
			if not key or key == "Không" then Library:Notify("Gán remote", "Chưa chọn mục cần gán", 4) return end
			if not lm then Library:Notify("Gán remote", "Chưa ghi được remote nào. Bật 'Ghi Remote' rồi thao tác tay 1 lần.", 5) return end
			local ok, s = pcall(function() return HttpService:JSONEncode(lm) end)
			if not ok then Library:Notify("Gán remote", "Không mã hoá được tham số", 4) return end
			pset("Learned_" .. key, s)
			Library:Notify("Gán remote", key .. " <- CommF_" .. s, 5)
		end

		---------------------------------------------------------- ĐÁNH MỘT MỤC TIÊU (qua TaskManager)
		local function fight(key, e, secs)
			local r, h, er = hrp(), e:FindFirstChildOfClass("Humanoid"), e:FindFirstChild("HumanoidRootPart")
			if not (r and h and er) then return "Mục tiêu chưa tải đủ", "WAITING" end
			local ok, holder = TM.claim("target", key)
			if not ok then return "Nhường mục tiêu cho " .. tostring(holder), "WAITING" end
			FARM_KEYS[key] = true
			if (r.Position - er.Position).Magnitude > 120 then
				flyWait(CFrame.new(er.Position + V3(0, math.max(Library.Flags.Distance_Y or 15, 5), 0)), key, 120)
				return "Đang bay tới " .. e.Name, "RUNNING"
			end
			farmMob = e
			local t = 0
			while Library.Flags[key] and h.Parent and h.Health > 0 and e.Parent and t < (secs or 6) do TM.claim("target", key); task.wait(0.2); t = t + 0.2 end
			return ("Đang đánh %s (%d%%)"):format(e.Name, h.Parent and math.floor(100 * h.Health / math.max(h.MaxHealth, 1)) or 0), "RUNNING"
		end
		local function dropTarget(key)
			if TM.holder("target") == key then farmMob = nil end
			TM.releaseOwner(key)
		end
		U.fight, U.dropTarget = fight, dropTarget

		---------------------------------------------------------- CÔNG THỨC (pre -> act -> kiểm tra lại)
		-- def: label, pre()->ok,msg,state ; act()->ok,resp (ok=nil: đang di chuyển) ; done()->bool ; learnedOnly ; maxTry
		local function recipe(key, def)
			local tries = 0
			Library:Feature(key, {
				interval = def.interval or 6,
				check = function()
					if def.sea and SEA ~= def.sea then return false, "Chỉ làm ở Biển " .. def.sea end
					if def.learnedOnly and not learned(key) then
						return false, "Chưa có remote. Bật 'Ghi Remote', làm tay 1 lần, rồi bấm 'Gán Remote Vừa Ghi' chọn đúng mục này."
					end
					if def.done and def.done() then return false, "Đã hoàn tất từ trước (đã xác minh)" end
					return true
				end,
				step = function()
					if def.done and def.done() then
						pset("Done_" .. key, os.time())
						Library:Notify(def.label, "Hoàn tất (đã xác minh)", 5)
						Library:Set(key, false)
						return "Hoàn tất", "COMPLETED"
					end
					if def.pre then
						local ok, msg, st = def.pre()
						if not ok then return msg, st or "BLOCKED" end
					end
					local s0 = snapshot()
					local ok, resp, st2 = def.act()
					if ok == nil then return resp or "Đang di chuyển", st2 or "RUNNING" end
					task.wait(def.wait or 1.5)
					if def.done and def.done() then
						pset("Done_" .. key, os.time())
						Library:Notify(def.label, "Hoàn tất (đã xác minh)", 5)
						Library:Set(key, false)
						return "Hoàn tất", "COMPLETED"
					end
					tries = tries + 1
					local d = delta(s0, snapshot())
					if #d > 0 then tries = 0; return "Có thay đổi sau thao tác: " .. table.concat(d, ", ") .. " (chưa đủ để hoàn tất)", "VERIFYING" end
					if tries >= (def.maxTry or 4) then
						tries = 0
						Library:Notify(def.label, "Thử nhiều lần không đổi. Phản hồi: " .. show(resp), 7)
						Library:Set(key, false)
						return "Dừng: server không đổi (" .. show(resp) .. ")", "BLOCKED"
					end
					return ("Server trả %s, chưa thấy thay đổi (%d/%d)"):format(show(resp), tries, def.maxTry or 4), "UNVERIFIED"
				end,
				onStop = function() dropTarget(key); tries = 0 end,
			})
		end
		U.recipe = recipe

		---------------------------------------------------------- RAID: máy trạng thái
		local RM = { state = "IDLE", since = os.clock(), retries = 0, kills = 0, idx = 1, lastRun = 0, status = "Chưa chạy", fstate = "IDLE", buyFails = 0, startTries = 0 }
		Library.Raid = RM
		local TO = { CHECK_CHIP = 40, CHECK_RAID = 10, START = 90, DETECT_ISLAND = 20, TRACK_ENEMIES = 180, CHECK_TIMER = 10, NEXT_ISLAND = 90, COMPLETE = 25, VERIFY_AWAKENING = 30 }
		local RAID_KEYS = { "AutoBuyChip", "AutoStartRaid", "AutoFarmRaid" }
		local function setState(s) RM.state, RM.since = s, os.clock() end
		local function raidFlagsOn() local f = Library.Flags; return f.AutoBuyChip or f.AutoStartRaid or f.AutoFarmRaid end
		local function timerText()
			local ok, t = pcall(function() local x = LP.PlayerGui.Main.Timer; return x.Visible and x.Text or nil end)
			return ok and t or nil
		end
		local function enemyNear(pos)
			local folder, r = workspace:FindFirstChild("Enemies"), hrp()
			if not (folder and r) then return end
			local best, bd = nil, math.huge
			for _, e in ipairs(folder:GetChildren()) do
				local h, er = e:FindFirstChildOfClass("Humanoid"), e:FindFirstChild("HumanoidRootPart")
				if h and er and h.Health > 0 then
					local d = (er.Position - (pos or r.Position)).Magnitude
					if d < (pos and 700 or math.huge) and d < bd then best, bd = e, d end
				end
			end
			return best
		end
		function RM.reset()
			setState("IDLE"); RM.retries, RM.buyFails, RM.startTries, RM.seen, RM.snap0, RM.endSince, RM.cur = 0, 0, 0, nil, nil, nil, nil
			dropTarget("AutoFarmRaid")
		end
		function RM.fail(msg)
			RM.retries = RM.retries + 1
			if RM.retries >= 3 then
				Library:Notify("Raid", "Dừng sau 3 lỗi liên tiếp: " .. msg, 7)
				for _, k in ipairs(RAID_KEYS) do Library:Set(k, false) end
				RM.reset()
				return "Dừng: " .. msg, "BLOCKED"
			end
			setState("CHECK_CHIP")
			return "Lỗi (" .. RM.retries .. "/3): " .. msg, "ERROR"
		end
		-- thức tỉnh trái: so sánh Awakener Check trước/sau + thay đổi vật phẩm
		function RM.awaken()
			local a = snapshot()
			local _, c1 = inv("Awakener", "Check")
			local _, c2 = inv("Awakener", "Awaken")
			task.wait(1.5)
			local _, c3 = inv("Awakener", "Check")
			local d = delta(a, snapshot())
			pcount("AwakenTries"); pset("Awaken_before", show(c1)); pset("Awaken_resp", show(c2)); pset("Awaken_after", show(c3)); pset("Awaken_at", os.date("%H:%M:%S"))
			if show(c3) ~= show(c1) or #d > 0 then pcount("Awakenings"); return "Thức tỉnh có thay đổi (Check: " .. show(c1) .. " -> " .. show(c3) .. ")", "COMPLETED" end
			return "Gọi Awaken, server trả " .. show(c2) .. " nhưng không đổi (chưa đủ điều kiện hoặc chưa có trái)", "UNVERIFIED"
		end
		function RM.step()
			local F = Library.Flags
			if RM.state == "IDLE" then setState("CHECK_CHIP") end
			if os.clock() - RM.since > (TO[RM.state] or 30) then return RM.fail("Hết thời gian ở bước " .. RM.state) end
			local active, st = raidActive(), RM.state
			if st == "CHECK_CHIP" then
				if RM.needClear then
					local ended = (not active) and next(raidIslands()) == nil and timerText() == nil
					RM.since = os.clock()
					if ended then
						RM.needSince = nil
						RM.clearSince = RM.clearSince or os.clock()
						if os.clock() - RM.clearSince < 5 then return "Xác nhận Raid trước đã kết thúc hẳn (5 giây: không đảo, không timer)", "VERIFYING" end
						RM.needClear, RM.clearSince = false, nil
					else
						RM.clearSince = nil
						RM.needSince = RM.needSince or os.clock()
						if os.clock() - RM.needSince > 90 then
							RM.needClear, RM.needSince = false, nil
							Library.LogErr("Raid", "Raid trước vẫn hiển thị >90 giây - coi là raid mới")
						else return "Chờ Raid trước kết thúc hẳn (đảo/timer còn hiển thị) - chưa bắt đầu lượt mới", "WAITING" end
					end
				end
				if active then setState("DETECT_ISLAND"); return "Raid đang diễn ra - dò đảo", "RUNNING" end
				if findChip() then setState("CHECK_RAID"); return "Đã có chip (xác nhận trong túi)", "RUNNING" end
				if F.MultiRaid then return "Chế độ tổ đội: chờ người khác mở raid", "WAITING" end
				if not F.AutoBuyChip then return "Không có chip và Auto Buy Chip đang tắt", "WAITING" end
				local frag0 = dataVal("Fragments") or 0
				local ok, resp = inv("RaidsNpc", "Select", F.RaidChip or "Flame")
				for _ = 1, 12 do if findChip() then break end task.wait(0.5) end
				if findChip() then
					RM.buyFails = 0; pcount("ChipsBought"); setState("CHECK_RAID")
					return ("Server xác nhận: đã có chip (Fragments %d -> %d)"):format(frag0, dataVal("Fragments") or 0), "VERIFYING"
				end
				RM.buyFails = RM.buyFails + 1
				if RM.buyFails >= 3 then
					RM.buyFails = 0
					Library:Notify("Mua chip", "3 lần không nhận được chip. Phản hồi: " .. (ok and show(resp) or "lỗi"), 7)
					Library:Set("AutoBuyChip", false)
					return "Mua chip thất bại: " .. (ok and show(resp) or "lỗi"), "BLOCKED"
				end
				return ("Đã gửi lệnh mua nhưng chưa có chip (server trả %s) %d/3"):format(ok and show(resp) or "lỗi", RM.buyFails), "UNVERIFIED"
			elseif st == "CHECK_RAID" then
				if active then setState("DETECT_ISLAND"); return "Raid đã bắt đầu", "RUNNING" end
				if not findChip() then setState("CHECK_CHIP"); return "Chip biến mất - kiểm tra lại", "WAITING" end
				if F.AutoStartRaid then RM.startTries = 0; RM.snap0 = snapshot(); setState("START"); return "Sẵn sàng bắt đầu raid", "RUNNING" end
				return "Có chip, Auto Start Raid đang tắt", "WAITING"
			elseif st == "START" then
				if active then setState("DETECT_ISLAND"); return "Raid đã bắt đầu (xác nhận có đảo raid)", "VERIFYING" end
				if RM.needClear then setState("CHECK_CHIP"); return "Raid trước chưa kết thúc hẳn - không bắt đầu lượt mới", "WAITING" end
				if F.EnableMultiRaid then
					local near, r = 0, hrp()
					for _, p in ipairs(Players:GetPlayers()) do
						local pr = p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
						if pr and r and (pr.Position - r.Position).Magnitude < 400 then near = near + 1 end
					end
					if near < 1 and os.clock() - RM.since < 45 then return "Chủ phòng: chờ người tham gia (0/1)", "WAITING" end
				end
				local chip = findChip()
				if not chip then setState("CHECK_CHIP"); return "Mất chip trước khi bắt đầu", "WAITING" end
				local h = hum(); if h and chip.Parent ~= char() then h:EquipTool(chip) end
				if RM.lastPress and os.clock() - RM.lastPress < 30 then return "Vừa bấm nút Raid chưa tới 30 giây - chờ xác nhận (tránh khởi động nhiều lần)", "WAITING" end
				RM.lastPress = os.clock()
				if not pressSummon() then
					RM.startTries = RM.startTries + 1
					if RM.startTries >= 3 then return RM.fail("Không bấm được nút Raid (fireclickdetector/đường bay)") end
					return "Chưa bấm được nút Raid (" .. RM.startTries .. "/3)", "RUNNING"
				end
				for _ = 1, 30 do if raidActive() then break end task.wait(0.5) end
				if raidActive() then pcount("RaidsStarted"); RM.startedAt, RM.died, RM.timerExpired, RM.left = os.time(), false, false, false; setState("DETECT_ISLAND"); return "Server xác nhận Raid đã bắt đầu", "VERIFYING" end
				RM.startTries = RM.startTries + 1
				if RM.startTries >= 3 then return RM.fail("Bấm nút nhưng server không mở Raid (3 lần)") end
				return ("Đã bấm nút nhưng chưa thấy đảo raid (%d/3)"):format(RM.startTries), "UNVERIFIED"
			elseif st == "DETECT_ISLAND" then
				local isl = raidIslands()
				if next(isl) == nil then
					if RM.seen then setState("COMPLETE"); return "Đảo raid đã biến mất", "VERIFYING" end
					return "Đang chờ đảo raid xuất hiện", "WAITING"
				end
				RM.seen = true; RM.startedAt = RM.startedAt or os.time()
				RM.idx = 99
				for n in pairs(isl) do if n < RM.idx then RM.idx = n end end
				RM.kills, RM.noEnemySince, RM.islandKills, RM.cleared = 0, nil, {}, {}
				setState("TRACK_ENEMIES")
				return "Phát hiện đảo raid, bắt đầu từ đảo " .. RM.idx, "RUNNING"
			elseif st == "TRACK_ENEMIES" then
				if not active then setState("COMPLETE"); return "Raid kết thúc", "VERIFYING" end
				if not F.AutoFarmRaid then return "Đang trong raid, Auto Farm Raid đang tắt", "WAITING" end
				local part = raidIslands()[RM.idx]
				local pv = part and pivotOf(part)
				local rr = hrp()
				if pv and rr and (rr.Position - pv.Position).Magnitude > 5000 then RM.left = true; setState("COMPLETE"); return "Đã rời khỏi raid (cách đảo raid >5000 studs)", "VERIFYING" end
				if RM.cur and RM.cur.hum.Health <= 0 then RM.kills = RM.kills + 1; RM.islandKills = RM.islandKills or {}; RM.islandKills[RM.idx] = (RM.islandKills[RM.idx] or 0) + 1; RM.cur = nil end
				local e = enemyNear(pv and pv.Position)
				if e then
					RM.noEnemySince = nil
					local h = e:FindFirstChildOfClass("Humanoid")
					if h then RM.cur = { hum = h } end
					local s, s2 = fight("AutoFarmRaid", e, 5)
					return ("Đảo %d | hạ %d quái | %s"):format(RM.idx, RM.kills, s), s2
				end
				RM.noEnemySince = RM.noEnemySince or os.clock()
				local r = hrp()
				if pv and r and (r.Position - pv.Position).Magnitude > 150 then flyWait(pv + V3(0, 60, 0), "AutoFarmRaid", 40) end
				if os.clock() - RM.noEnemySince > 6 then RM.cleared = RM.cleared or {}; RM.cleared[RM.idx] = true; setState("CHECK_TIMER") end
				return ("Đảo %d: không còn quái (hạ %d)"):format(RM.idx, RM.kills), "RUNNING"
			elseif st == "CHECK_TIMER" then
				if not active then setState("COMPLETE"); return "Raid kết thúc", "VERIFYING" end
				local t = timerText()
				local m, s = (t or ""):match("(%d+):(%d+)")
				if m and tonumber(m) * 60 + tonumber(s) <= 0 then RM.timerExpired = true end
				if m and tonumber(m) * 60 + tonumber(s) <= 0 and not enemyNear(nil) then setState("COMPLETE"); return "Hết giờ Raid", "VERIFYING" end
				setState("NEXT_ISLAND")
				return "Timer: " .. tostring(t or "không đọc được") .. " - chuyển đảo kế", "RUNNING"
			elseif st == "NEXT_ISLAND" then
				if not active then setState("COMPLETE"); return "Raid kết thúc", "VERIFYING" end
				RM.idx = RM.idx + 1
				if RM.idx > 5 then RM.idx = 1 end
				local part = raidIslands()[RM.idx]
				local pv = part and pivotOf(part)
				if pv then flyWait(pv + V3(0, 60, 0), "AutoFarmRaid", 40) end
				setState("TRACK_ENEMIES"); RM.noEnemySince = nil
				return "Chuyển sang đảo " .. RM.idx, "RUNNING"
			elseif st == "COMPLETE" then
				if active then setState("TRACK_ENEMIES"); RM.endSince = nil; return "Raid vẫn còn - tiếp tục", "RUNNING" end
				RM.endSince = RM.endSince or os.clock()
				if os.clock() - RM.endSince < 5 then return "Chờ xác nhận Raid kết thúc (5 giây)", "VERIFYING" end
				RM.endSince = nil
				local d = RM.snap0 and delta(RM.snap0, snapshot()) or {}
				local failReason = RM.died and "chết trong raid" or (RM.left and "rời khỏi raid") or (RM.timerExpired and "hết giờ" or nil)
				RM.result = failReason and ("THẤT BẠI: " .. failReason) or (#d > 0 and "HOÀN THÀNH (có thưởng)" or "KHÔNG XÁC MINH (không đo được thưởng)")
				if failReason then pcount("RaidsFailed") else pcount("RaidsDone") end
				pset("Raid_last", os.time())
				RM.history = RM.history or {}
				RM.history[#RM.history + 1] = { at = os.date("%H:%M:%S"), dur = RM.startedAt and (os.time() - RM.startedAt) or 0, kills = RM.kills or 0, result = RM.result, reward = #d > 0 and table.concat(d, ", ") or "-", islands = RM.islandKills }
				Library.EventManager.Log("Raid", RM.result .. " | quái " .. (RM.kills or 0) .. " | " .. (#d > 0 and table.concat(d, ", ") or "không đo được thưởng"))
				RM.lastReward = #d > 0 and table.concat(d, ", ") or "không đo được phần thưởng"
				dropTarget("AutoFarmRaid")
				RM.needClear, RM.clearSince, RM.needSince = true, nil, nil
				setState("VERIFY_AWAKENING")
				return "Raid kết thúc - " .. RM.result .. ". Thưởng: " .. RM.lastReward, failReason and "FAILED" or ((#d > 0) and "COMPLETED" or "UNVERIFIED")
			elseif st == "VERIFY_AWAKENING" then
				RM.retries = 0
				local msg, s2 = "", "COMPLETED"
				if F.AutoAwakeFruit then msg, s2 = RM.awaken() end
				RM.snap0 = nil; RM.seen = nil
				setState((F.AutoStartRaid or F.AutoBuyChip) and "CHECK_CHIP" or "IDLE")
				return "Raid xong (" .. tostring(RM.lastReward) .. ")" .. (msg ~= "" and (" | " .. msg) or ""), s2
			end
			setState("CHECK_CHIP")
			return "Khởi động lại máy trạng thái", "RUNNING"
		end
		function RM.run()
			if RM.busy then return RM.status, RM.fstate end
			if os.clock() - RM.lastRun < 0.4 then return RM.status, RM.fstate end
			RM.busy = true
			local ok, s, st = pcall(RM.step)
			RM.busy = false
			RM.lastRun = os.clock()
			if not ok then error(s) end
			RM.status, RM.fstate = ("[%s] %s"):format(RM.state, s), st
			return RM.status, st
		end
		for _, k in ipairs(RAID_KEYS) do
			Library:Feature(k, {
				interval = 0.6,
				check = function()
					if SEA < 2 then return false, "Raid chỉ có ở Biển 2/3" end
					return true
				end,
				step = function() return RM.run() end,
				onStop = function() if not raidFlagsOn() then RM.reset() end; dropTarget(k) end,
			})
		end
		do
			local last = 0
			Library:Feature("AutoAwakeFruit", {
				interval = 3,
				step = function()
					if raidFlagsOn() then return "Thức tỉnh sẽ chạy ở cuối Raid (bước VERIFY_AWAKENING)", "WAITING" end
					if tick() - last < 30 then return "Chờ 30 giây giữa các lần kiểm tra", "WAITING" end
					last = tick()
					return RM.awaken()
				end,
			})
		end
		-- Raid tổ đội: cờ chỉ đổi hành vi của máy trạng thái (không có vòng lặp riêng)
		for _, k in ipairs({ "MultiRaid", "EnableMultiRaid" }) do
			Library:Feature(k, {
				interval = 5,
				step = function()
					if k == "MultiRaid" then return "Chỉ tham gia raid do người khác mở (không mua/bắt đầu)", "RUNNING" end
					return "Chủ phòng: chờ ≥1 người trong 400 studs trước khi bấm nút", "RUNNING"
				end,
			})
		end

		---------------------------------------------------------- BUY CHIP LAW / ĂN TRÁI / LIGHTNING V2
		do
			local tries = 0
			Library:Feature("BuyChipLaw", {
				interval = 8,
				check = function() if SEA ~= 2 then return false, "Raid Law (Order) ở Biển 2" end return true end,
				step = function()
					if findEnemyNamed({ "Order" }) then Library:Set("BuyChipLaw", false); return "Boss Order đã xuất hiện (xác nhận)", "COMPLETED" end
					local a = snapshot()
					local ok, r1, r2
					if learned("BuyChipLaw") then ok, r1 = runLearned("BuyChipLaw")
					else
						ok, r1 = inv("BlackbeardReward", "Microchip", "1"); task.wait(1)
						_, r2 = inv("BlackbeardReward", "Microchip", "2")
					end
					task.wait(3)
					if findEnemyNamed({ "Order" }) then pcount("LawChips"); Library:Set("BuyChipLaw", false); return "Đã spawn Order (xác nhận trong Enemies)", "COMPLETED" end
					local d = delta(a, snapshot())
					tries = tries + 1
					if tries >= 3 then
						tries = 0
						Library:Notify("Chip Law", "Không spawn được Order sau 3 lần. Phản hồi: " .. show(r1) .. " / " .. show(r2), 7)
						Library:Set("BuyChipLaw", false)
						return "Dừng: " .. show(r1), "BLOCKED"
					end
					return ("Phản hồi %s/%s, thay đổi: %s (%d/3)"):format(show(r1), show(r2), #d > 0 and table.concat(d, ",") or "không", tries), "UNVERIFIED"
				end,
			})
			local function eatFeature(key, pats, label)
				Library:Feature(key, {
					interval = 4,
					step = function()
						local df = tostring(dataVal("DevilFruit") or ""):lower()
						for _, p in ipairs(pats) do
							if df:find(p, 1, true) then
								Library:Notify(label, "Đã ăn (Data.DevilFruit = " .. df .. ")", 5)
								Library:Set(key, false)
								return "Đã ăn (xác minh Data.DevilFruit)", "COMPLETED"
							end
						end
						local function findTool()
							for _, t in ipairs(toolsOf()) do if matchesAny(t.Name, pats) then return t end end
						end
						local tool = findTool()
						if not tool then
							local invl = invList(true)
							for _, e in ipairs(invl.list) do
								if matchesAny(e.name, pats) then inv("LoadFruit", e.name); break end
							end
							task.wait(1.5)
							tool = findTool()
						end
						if not tool then return "Không có " .. label .. " trong túi/kho", "BLOCKED" end
						local h = hum(); if h then h:EquipTool(tool) end
						task.wait(0.5)
						local er = tool:FindFirstChild("EatRemote")
						if er then pcall(function() er:InvokeServer() end) else pcall(function() tool:Activate() end) end
						task.wait(2)
						local df2 = tostring(dataVal("DevilFruit") or ""):lower()
						for _, p in ipairs(pats) do
							if df2:find(p, 1, true) then Library:Set(key, false); return "Đã ăn " .. label .. " (xác minh)", "COMPLETED" end
						end
						return "Đã thử ăn nhưng Data.DevilFruit = '" .. df2 .. "' (chưa xác nhận)", "UNVERIFIED"
					end,
				})
			end
			eatFeature("EatLightningFruit", { "rumble", "lightning" }, "Lightning/Rumble")
			eatFeature("EatControlFruit", { "control" }, "Control")

			-- Lightning V2: điều phối chuỗi ăn Rumble -> Raid -> Thức tỉnh, chỉ bật cái nào chưa bật
			local turned = {}
			Library:Feature("LightningV2", {
				interval = 5,
				step = function()
					local df = tostring(dataVal("DevilFruit") or ""):lower()
					local function on(k) if not Library.Flags[k] then Library:Set(k, true); turned[k] = true end end
					if not (df:find("rumble", 1, true) or df:find("lightning", 1, true)) then on("EatLightningFruit"); return "Bước 1: ăn trái Lightning/Rumble", "RUNNING" end
					if Library.Flags.RaidChip ~= "Rumble" then Library:Set("RaidChip", "Rumble") end
					on("AutoBuyChip"); on("AutoStartRaid"); on("AutoFarmRaid"); on("AutoAwakeFruit")
					local n = tonumber(pget("Awakenings", "0")) or 0
					if n > 0 and RM.state == "IDLE" then Library:Set("LightningV2", false); return "Đã có thức tỉnh (xác nhận Awakener)", "COMPLETED" end
					return "Bước 2: Raid chip Rumble -> thức tỉnh (Raid: " .. RM.status .. ")", "RUNNING"
				end,
				onStop = function()
					for k in pairs(turned) do if Library.Flags[k] then Library:Set(k, false) end end
					table.clear(turned)
				end,
			})
		end

		---------------------------------------------------------- ESP MANAGER (một vòng lặp, tái sử dụng BillboardGui)
		do
			local ESP = { tags = {}, cats = {} }
			Library.ESP = ESP
			local BOSS = { "tyrant", "cake prince", "dough king", "rip_indra", "deandre", "diablo", "urban", "darkbeard", "soul reaper", "order", "awakened", "cursed captain", "stone", "island empress", "kilo admiral", "captain elephant", "beautiful pirate", "longma", "smoke admiral", "greybeard", "vice admiral", "saber expert", "gorilla king", "mob leader", "warden", "magma admiral", "fishman lord", "wysper", "thunder god", "ice admiral", "diamond", "jeremy", "fajita", "don swan", "cake queen", "leviathan", "terrorshark" }
			local MATS = { "scrap metal", "leather", "fish tail", "magma ore", "mystic droplet", "dragon scale", "vampire fang", "demonic wisp", "conjured cocoa", "gunpowder", "radioactive", "ectoplasm", "bones" }
			local function dist(p) local r = hrp(); return r and math.floor((p.Position - r.Position).Magnitude) or 0 end
			local function partOf(o) if o:IsA("BasePart") then return o end if o:IsA("Model") then return o.PrimaryPart or o:FindFirstChild("HumanoidRootPart") or o:FindFirstChildWhichIsA("BasePart", true) end if o:IsA("Tool") then return o:FindFirstChild("Handle") end end
			local function hpText(o)
				local h = o:FindFirstChildOfClass("Humanoid")
				if h and h.MaxHealth > 0 then return (" | HP %d%%"):format(math.floor(100 * h.Health / h.MaxHealth)) end
				return ""
			end
			-- mỗi collector trả danh sách { obj, part, text, color }
			local function folderKids(f, filter, color, prefix)
				return function(out)
					if not f() then return end
					for _, o in ipairs(f():GetChildren()) do
						local p = partOf(o)
						if p and (not filter or filter(o)) then out[#out + 1] = { o, p, (prefix or "") .. o.Name .. hpText(o), color } end
					end
				end
			end
			ESP.cats.ESP_Players = function(out)
				local lim = Library.Flags.ESPPlayerRange or 0
				for _, pl in ipairs(Players:GetPlayers()) do
					local c = pl.Character
					local p = pl ~= LP and c and c:FindFirstChild("HumanoidRootPart")
					if p and (lim <= 0 or dist(p) <= lim) then out[#out + 1] = { c, p, pl.Name .. hpText(c), Color3.fromRGB(120, 200, 255) } end
				end
			end
			ESP.cats.ESP_Island = function(out)
				local wo = workspace:FindFirstChild("_WorldOrigin")
				local loc = wo and wo:FindFirstChild("Locations")
				if loc then for _, p in ipairs(loc:GetChildren()) do if p:IsA("BasePart") then out[#out + 1] = { p, p, p.Name, Color3.new(1, 1, 1) } end end end
			end
			ESP.cats.ESP_DevilFruit = function(out)
				for _, hd in ipairs(worldFruits()) do out[#out + 1] = { hd.Parent, hd, hd.Parent.Name, Color3.fromRGB(255, 200, 60) } end
			end
			ESP.cats.ESP_NPC = folderKids(npcFolder, nil, Color3.fromRGB(150, 255, 150), "NPC ")
			ESP.cats.ESP_Boss = function(out)
				local f = workspace:FindFirstChild("Enemies"); if not f then return end
				for _, o in ipairs(f:GetChildren()) do
					local h, p = o:FindFirstChildOfClass("Humanoid"), partOf(o)
					if h and p and h.Health > 0 and (matchesAny(o.Name, BOSS) or h.MaxHealth >= 150000) then out[#out + 1] = { o, p, "BOSS " .. o.Name .. hpText(o), Color3.fromRGB(255, 90, 90) } end
				end
			end
			ESP.cats.ESP_Chest = function(out)
				for _, c in ipairs(CollectionService:GetTagged("_ChestTagged")) do
					local p = c:IsDescendantOf(workspace) and partOf(c)
					if p then out[#out + 1] = { c, p, "Rương", Color3.fromRGB(255, 220, 90) } end
				end
			end
			ESP.cats.ESP_Material = function(out)
				for _, o in ipairs(workspace:GetChildren()) do
					if (o:IsA("Tool") or o:IsA("Model") or o:IsA("BasePart")) and matchesAny(o.Name, MATS) then
						local p = partOf(o); if p then out[#out + 1] = { o, p, o.Name, Color3.fromRGB(190, 160, 255) } end
					end
				end
			end
			ESP.cats.ESP_Beli = function(out)
				for _, o in ipairs(workspace:GetChildren()) do
					if (o:IsA("Model") or o:IsA("BasePart")) and (o.Name == "Beli" or o.Name == "Money") then
						local p = partOf(o); if p then out[#out + 1] = { o, p, "Beli", Color3.fromRGB(120, 255, 120) } end
					end
				end
			end
			ESP.cats.ESP_Boat = folderKids(function() return workspace:FindFirstChild("Boats") end, nil, Color3.fromRGB(110, 180, 255), "Thuyền ")
			ESP.cats.ESP_SeaBeast = function(out)
				local f = workspace:FindFirstChild("SeaBeasts")
				if f then for _, o in ipairs(f:GetChildren()) do local p = partOf(o); if p then out[#out + 1] = { o, p, "Sea Beast " .. o.Name .. hpText(o), Color3.fromRGB(255, 120, 200) } end end end
			end
			local KEYS = {}
			for k in pairs(ESP.cats) do KEYS[#KEYS + 1] = k; Library.Features[k] = { Enabled = false, State = "IDLE", Status = "Tắt" } end
			function ESP.Register(k, fn) ESP.cats[k] = fn; KEYS[#KEYS + 1] = k; Library.Features[k] = { Enabled = false, State = "IDLE", Status = "Tắt" } end
			local function destroyTag(o) local t = ESP.tags[o]; if t then t:Destroy(); ESP.tags[o] = nil end end
			local function clearAll() for o in pairs(ESP.tags) do destroyTag(o) end end
			Library._cleanups[#Library._cleanups + 1] = clearAll
			-- bảng thông tin mục tiêu
			local info = new("TextLabel", { Name = "ESPInfo", Size = UDim2.fromOffset(230, 70), Position = UDim2.new(0.5, -115, 0, 70), BackgroundColor3 = C.Card, BackgroundTransparency = 0.15, TextColor3 = C.Text, Font = Enum.Font.GothamMedium, TextSize = 13, TextWrapped = true, Visible = false, ZIndex = 20 }, gui)
			corner(info, 8)
			loop("ESP_Manager", 0.5, function()
				local seen, any = {}, false
				local nearest, nd = nil, math.huge
				for _, k in ipairs(KEYS) do
					local F = Library.Features[k]
					if Library.Flags[k] then
						any = true
						local list, cnt = {}, 0
						local ok, err = pcall(ESP.cats[k], list)
						if not ok then F.State, F.Status = "ERROR", tostring(err) else
							table.sort(list, function(x, y) return dist(x[2]) < dist(y[2]) end)
							for i = #list, (Library.Flags.ESPMax or 60) + 1, -1 do list[i] = nil end
							for _, it in ipairs(list) do
								local o, p, text, col = it[1], it[2], it[3], it[4]
								if p and p.Parent then
									cnt = cnt + 1
									seen[o] = true
									local b = ESP.tags[o]
									if not b or not b.Parent then
										b = new("BillboardGui", { Adornee = p, Size = UDim2.fromOffset(190, 20), AlwaysOnTop = true, StudsOffset = Vector3.new(0, 3, 0), ResetOnSpawn = false }, gui)
										new("TextLabel", { Name = "L", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = col, TextStrokeTransparency = 0.4 }, b)
										ESP.tags[o] = b
									end
									b.Adornee = p
									b.L.Text = text .. " [" .. dist(p) .. "m]"
									if k == "ESP_Boss" or k == "ESP_Players" or k == "ESP_SeaBeast" then
										local d = dist(p); if d < nd then nearest, nd = it, d end
									end
								end
							end
							F.State, F.Status = "RUNNING", cnt .. " đối tượng"
						end
					else F.State, F.Status = "STOPPED", "Tắt" end
				end
				for o, b in pairs(ESP.tags) do if (not seen[o]) or not (b.Adornee and b.Adornee:IsDescendantOf(workspace)) then destroyTag(o) end end
				if Library.Flags.ESP_Info and nearest then
					info.Visible = true
					info.Text = ("Mục tiêu gần nhất\n%s\n%dm"):format(nearest[3], nd)
				else info.Visible = false end
				if not any and next(ESP.tags) then clearAll() end
			end)
			Library:OnChange("ESP_Info", function(on) if not on then info.Visible = false end end)
		end
	end)()

	-- ===== MODULE B (v1): SEA EVENT + LEVIATHAN (mỗi mô-đun một Feature, trạng thái riêng) =====
	;(function()
		local U = Library.U
		local TM, inv, show, pset, pget, pcount, hasItem, snapshot, delta = Library.TM, U.inv, U.show, U.pset, U.pget, U.pcount, U.hasItem, U.snapshot, U.delta
		local fight, interact, findInst, dropTarget, matchesAny, learned, runLearned = U.fight, U.interact, U.findInst, U.dropTarget, U.matchesAny, U.learned, U.runLearned
		local LV = {}
		Library.Levi = LV

		local function serverCheck()
			if SEA ~= 3 then return false, "Leviathan/Sea Event cần Biển 3" end
			return true
		end
		local function equipType(tip)
			local c, h = char(), hum()
			if not (c and h) then return end
			for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") and t.ToolTip == tip then return end end
			for _, t in ipairs(LP.Backpack:GetChildren()) do if t:IsA("Tool") and t.ToolTip == tip then h:EquipTool(t) return end end
		end
		local function fmtPos(p) return p and ("(%d, %d, %d)"):format(p.X, p.Y, p.Z) or "?" end

		---------------------------------------------------------- 1. SERVER CHECK
		function LV.ServerReport()
			local ok, msg = serverCheck()
			local boats = workspace:FindFirstChild("Boats")
			return ("Biển %d | Người chơi %d/%d | Thuyền %d | %s"):format(SEA, #Players:GetPlayers(), Players.MaxPlayers, boats and #boats:GetChildren() or 0, ok and "ĐỦ ĐIỀU KIỆN" or msg)
		end

		---------------------------------------------------------- 2. SEA EVENT DETECTION
		local EVENT_PATS = { { "leviathan", "Leviathan" }, { "terrorshark", "Terror Shark" }, { "terror shark", "Terror Shark" }, { "seabeast", "Sea Beast" }, { "sea beast", "Sea Beast" }, { "piranha", "Piranha" }, { "fishboat", "Fish Boat" }, { "brigade", "Pirate Brigade" }, { "ghost", "Ghost Ship" } }
		function LV.Events()
			local found, n = {}, 0
			for _, root in ipairs({ workspace:FindFirstChild("SeaBeasts"), workspace:FindFirstChild("Enemies") }) do
				if root then
					for _, c in ipairs(root:GetChildren()) do
						local nm = c.Name:lower()
						for _, p in ipairs(EVENT_PATS) do
							if nm:find(p[1], 1, true) then
								local pv = pivotOf(c)
								if pv then found[c] = { kind = p[2], pos = pv.Position }; n = n + 1 end
								break
							end
						end
					end
				end
			end
			return found, n
		end
		do
			local prev = {}
			LV.EventSummary = "Chưa theo dõi"
			Library:Feature("SeaEventWatch", {
				interval = 2,
				check = serverCheck,
				step = function()
					local cur, n = LV.Events()
					local kinds = {}
					for o, e in pairs(cur) do
						kinds[e.kind] = (kinds[e.kind] or 0) + 1
						if not prev[o] then Library:Notify("Sea Event", "Xuất hiện: " .. e.kind .. " " .. fmtPos(e.pos), 4) end
					end
					for o, e in pairs(prev) do if not cur[o] then Library:Notify("Sea Event", "Đã biến mất/bị hạ: " .. e.kind, 3) end end
					prev = cur
					local t = {}
					for k, v in pairs(kinds) do t[#t + 1] = k .. " x" .. v end
					table.sort(t)
					LV.EventSummary = n == 0 and "Không có sự kiện biển" or table.concat(t, ", ")
					return LV.EventSummary, "RUNNING"
				end,
				onStop = function() prev = {} end,
			})
		end

		---------------------------------------------------------- 3. BOAT MANAGER
		local function boatList()
			local out, b = {}, workspace:FindFirstChild("Boats")
			if b then
				for _, m in ipairs(b:GetChildren()) do
					local owner = m:FindFirstChild("Owner")
					local seat = m:FindFirstChildWhichIsA("VehicleSeat", true) or m:FindFirstChildWhichIsA("Seat", true)
					local occ = seat and seat.Occupant
					out[#out + 1] = { inst = m, name = m.Name, owner = owner and tostring(owner.Value) or "?", driver = occ and occ.Parent and occ.Parent.Name or nil, seat = seat }
				end
			end
			return out
		end
		function LV.MyBoat()
			local list, want = boatList(), Library.Flags.LeviBoat
			for _, b in ipairs(list) do if b.owner == LP.Name and (want == nil or want == "Không" or b.name == want) then return b end end
			for _, b in ipairs(list) do if b.owner == LP.Name then return b end end
			for _, b in ipairs(list) do if want and b.name == want then return b end end
		end
		function LV.BoatReport()
			local list = boatList()
			if #list == 0 then return "Không có thuyền nào trong server" end
			local t = {}
			for _, b in ipairs(list) do
				local pax, hpTxt = {}, ""
				for _, d in ipairs(b.inst:GetDescendants()) do
					if (d:IsA("Seat") or d:IsA("VehicleSeat")) and d.Occupant and d.Occupant.Parent then pax[#pax + 1] = d.Occupant.Parent.Name end
				end
				local hh = b.inst:FindFirstChildWhichIsA("Humanoid", true)
				if hh then hpTxt = (" | HP %d%%"):format(math.floor(100 * hh.Health / math.max(hh.MaxHealth, 1))) end
				t[#t + 1] = ("%s | chủ: %s | lái: %s | trên thuyền: %s%s"):format(b.name, b.owner, b.driver or "trống", #pax > 0 and table.concat(pax, ", ") or "không có ai", hpTxt)
			end
			return table.concat(t, "\n")
		end
		function LV.Board(key)
			local h = hum(); if not h then return false, "Chờ nhân vật", "WAITING" end
			local boat = LV.MyBoat()
			if not boat then return false, "Không có thuyền của bạn (bấm 'Làm mới danh sách thuyền' hoặc mua thuyền)", "BLOCKED" end
			if h.SeatPart and h.SeatPart:IsDescendantOf(boat.inst) then return true, "Đang ngồi trên " .. boat.name end
			if not boat.seat then return false, "Thuyền không có ghế", "BLOCKED" end
			if boat.driver and boat.driver ~= LP.Name then return false, "Ghế đang có " .. boat.driver, "BLOCKED" end
			flyWait(boat.seat.CFrame * CFrame.new(0, 3, 0), key, 60)
			task.wait(1.5)
			if h.SeatPart and h.SeatPart:IsDescendantOf(boat.inst) then pcount("BoatBoards"); return true, "Đã lên thuyền (xác minh SeatPart)" end
			return false, "Đã bay tới ghế nhưng chưa ngồi được", "UNVERIFIED"
		end
		local boatTween
		local function stopBoat() if boatTween then pcall(function() boatTween:Cancel() end); boatTween = nil end end
		local function sailTo(boat, pos, speed)
			local part = boat.inst.PrimaryPart or boat.seat
			stopBoat()
			local d = (part.Position - pos).Magnitude
			local cf = CFrame.new(pos.X, part.Position.Y, pos.Z) * (part.CFrame - part.CFrame.Position)
			boatTween = TweenService:Create(part, TweenInfo.new(math.max(d / speed, 0.1), Enum.EasingStyle.Linear), { CFrame = cf })
			boatTween:Play()
			return boatTween
		end
		Library._cleanups[#Library._cleanups + 1] = stopBoat

		---------------------------------------------------------- 4. LEVIATHAN TRACKER
		local T = { state = "NONE", inst = nil, hum = nil, last = 0, max = 1, pos = nil, at = -1, seenAt = 0 }
		LV.T = T
		local function leviInst()
			for _, root in ipairs({ workspace:FindFirstChild("SeaBeasts"), workspace:FindFirstChild("Enemies") }) do
				if root then for _, c in ipairs(root:GetChildren()) do if c.Name:lower():find("leviathan", 1, true) and pivotOf(c) then return c end end end
			end
		end
		function LV.Track()
			if os.clock() - T.at < 0.25 then return T.state end
			T.at = os.clock()
			local c = leviInst()
			if c then
				if c ~= T.inst then T.inst, T.hum, T.handled = c, c:FindFirstChildOfClass("Humanoid"), nil; T.max = T.hum and T.hum.MaxHealth or 1; T.last = T.hum and T.hum.Health or 0 end
				if T.hum and T.hum.Parent then T.last = T.hum.Health end
				local pv = pivotOf(c); if pv then T.pos = pv.Position end
				T.seenAt = os.clock()
				T.state = (T.hum and T.hum.Parent and T.hum.Health <= 0) and "DEAD" or "ACTIVE"
			elseif T.inst then
				T.state = (T.hum and T.last > 0 and T.last <= T.max * 0.15) and "DEAD" or ((T.hum and T.last <= 0) and "DEAD" or "LOST")
				T.inst = nil
			end
			return T.state
		end
		function LV.TrackReport()
			local st = LV.Track()
			if st == "NONE" then
				local r0 = hrp()
				if T.pos and r0 then
					local d0 = (r0.Position - T.pos).Magnitude
					return d0 > 1500 and ("CHƯA TẢI - vị trí cuối đã biết cách %dm, cần lại gần để game tải mục tiêu"):format(d0) or "KHÔNG TÌM THẤY - đang ở gần vị trí cuối nhưng không còn Leviathan"
				end
				return "CHƯA TÌM THẤY - chưa từng thấy Leviathan trong server này"
			end
			local r = hrp()
			return ("%s | HP %d%% | vị trí %s | cách %sm"):format(st, T.hum and math.floor(100 * T.last / math.max(T.max, 1)) or -1, fmtPos(T.pos), (r and T.pos) and math.floor((r.Position - T.pos).Magnitude) or "?")
		end

		---------------------------------------------------------- 5. HEART MANAGER
		local function heartTool()
			for _, t in ipairs(U.toolsOf()) do if t.Name:lower():find("leviathan heart", 1, true) then return t end end
		end
		local function heartPart()
			local c = T.inst or leviInst()
			if not c then return end
			for _, d in ipairs(c:GetDescendants()) do
				if d:IsA("BasePart") and d.Name:lower():find("heart", 1, true) then return d end
			end
		end
		function LV.HeartReport()
			local own = heartTool() and "TRONG TÚI (đã nhận, xác nhận Tool)" or ((U.invList and U.invList().byName["leviathan heart"]) and "CHỈ THẤY TÊN TRONG KHO/DỮ LIỆU - CHƯA nhận vào túi" or "không có")
			local part = heartPart() and "có điểm tim trên Leviathan" or "không thấy điểm tim"
			return own .. " | " .. part .. " | đã giao: " .. pget("HeartsDelivered", "0") .. " | đã nhận: " .. pget("HeartsObtained", "0")
		end

		---------------------------------------------------------- 6. HOÀN TẤT SỰ KIỆN
		function LV.Complete(key)
			if T.handled then return "Đã xử lý Leviathan này", "WAITING" end
			if T.state == "LOST" then
				T.handled = true
				pcount("LeviathanLost"); Library.EventManager.Log("Leviathan", "MẤT DẤU (không tính là đã hạ)")
				return "Mất dấu Leviathan (không tính là đã hạ)", "WAITING"
			end
			local a = snapshot()
			for _ = 1, 16 do if heartTool() then break end task.wait(0.5) end
			T.handled = true
			pcount("LeviathanKills"); Library.EventManager.Log("Leviathan", "BỊ HẠ (HP về 0)")
			local have = heartTool() ~= nil
			if have then pcount("HeartsObtained"); Library.EventManager.Log("Leviathan", "NHẬN HEART (xác nhận trong túi)") else Library.EventManager.Log("Leviathan", "Bị hạ nhưng KHÔNG thấy Heart trong túi") end
			local d = delta(a, snapshot())
			Library:Notify("Leviathan", "Đã hạ. " .. (have and "Nhận Leviathan Heart." or "Chưa thấy Heart trong túi."), 6)
			return ("ĐÃ HẠ Leviathan (lần %s). Heart: %s. Thay đổi: %s"):format(pget("LeviathanKills", "1"), have and "CÓ" or "chưa thấy", #d > 0 and table.concat(d, ", ") or "không"), "COMPLETED"
		end

		---------------------------------------------------------- 7. CÁC FEATURE (mỗi cái an toàn, tự nhả tài nguyên khi tắt)
		local function cleanup(key) return function() dropTarget(key); TM.release("move", key); if key == "AutoFindLeviathan" then stopBoat() end end end

		Library:Feature("AutoFindLeviathan", {
			interval = 0.5, check = serverCheck,
			step = function()
				local key = "AutoFindLeviathan"
				if LV.Track() == "ACTIVE" then stopBoat(); return "Đã thấy Leviathan: " .. LV.TrackReport(), "COMPLETED" end
				local ok, msg, st = LV.Board(key)
				if not ok then return msg, st or "WAITING" end
				local boat = LV.MyBoat()
				local part = boat.inst.PrimaryPart or boat.seat
				local dirs = { ["Bắc"] = V3(0, 0, -1), ["Nam"] = V3(0, 0, 1), ["Đông"] = V3(1, 0, 0), ["Tây"] = V3(-1, 0, 0) }
				local dir = dirs[Library.Flags.LeviSearchDir] or dirs["Bắc"]
				if not TM.claim("move", key) then return "Nhường chuyển động cho " .. tostring(TM.holder("move")), "WAITING" end
				local start = part.Position
				local tw = sailTo(boat, start + dir * 1500, 110)
				local t = 0
				while Library.Flags[key] and t < 20 and boatTween == tw do
					task.wait(0.5); t = t + 0.5; TM.claim("move", key)
					if LV.Track() == "ACTIVE" then break end
				end
				return ("Đang tìm hướng %s (đi thêm %d studs)"):format(tostring(Library.Flags.LeviSearchDir), (part.Position - start).Magnitude), "RUNNING"
			end,
			onStop = cleanup("AutoFindLeviathan"),
		})

		do
			local phase = {}
			Library:Feature("AutoKillLeviathan", {
				interval = 0.2, check = serverCheck,
				step = function()
					local key = "AutoKillLeviathan"
					local st = LV.Track()
					if st == "NONE" then return "Chưa thấy Leviathan (dùng Auto Find hoặc nút Tìm Leviathan)", "WAITING" end
					if st ~= "ACTIVE" then return LV.Complete(key) end
					local r = hrp(); if not (r and T.pos) then return "Chờ nhân vật/vị trí", "WAITING" end
					if not TM.claim("move", key) then return "Nhường chuyển động cho " .. tostring(TM.holder("move")), "WAITING" end
					local F = Library.Flags
					phase.lastHp = phase.lastHp or T.last
					if T.last < phase.lastHp then phase.lastHp, phase.dmgAt = T.last, os.clock() end
					phase.dmgAt = phase.dmgAt or os.clock()
					if os.clock() - phase.dmgAt > 60 and not (phase.pauseUntil and os.clock() < phase.pauseUntil) then
						phase.dmgAt = nil
						Library.LogErr(key, "Không gây sát thương 60 giây - dừng an toàn")
						Library:Notify("Leviathan", "Không gây sát thương 60 giây - đã dừng an toàn", 6)
						Library:Set(key, false)
						return "DỪNG AN TOÀN: không gây sát thương 60 giây (kiểm tra vũ khí/khoảng cách)", "BLOCKED"
					end
					local dist = (F.SeaFarmDistance or 40) + 30
					local ex, ez = F.SeaExtraX or 0, F.SeaExtraZ or 0
					if F.SeaM1Fruit then equipType("Blox Fruit") else equipWeapon() end
					for _ = 1, 8 do
						if not (F[key] and LV.Track() == "ACTIVE") then break end
						if not TM.claim("move", key) then break end
						local lp, hp = T.pos, T.last
						if F.SplitDamage and T.max > 1 then
							if not phase.target then phase.target = hp - T.max * ((F.DamagePerPhase or 50) / 100) end
							if hp <= phase.target then phase.n = (phase.n or 0) + 1; phase.target = nil; phase.pauseUntil = os.clock() + 4 end
						end
						if phase.pauseUntil and os.clock() < phase.pauseUntil then
							if not Library.HoldTo(r, CFrame.new(lp + V3(ex, dist + 80, ez), lp), 0.25, lp) then flyWait(CFrame.new(lp + V3(ex, dist + 80, ez)), key, 60) end
						else
							if not Library.HoldTo(r, CFrame.new(lp + V3(ex, dist, ez), lp), 0.25, lp) then flyWait(CFrame.new(lp + V3(ex, dist, ez)), key, 60) end
							clickOnce()
						end
						r.AssemblyLinearVelocity = V3(0, 0, 0)
						task.wait(0.25)
					end
					return ("Đang đánh Leviathan | HP %d%% | đoạn đã chia: %d%s"):format(math.floor(100 * T.last / math.max(T.max, 1)), phase.n or 0, (phase.pauseUntil and os.clock() < phase.pauseUntil) and " | tạm dừng giữa đoạn" or ""), "RUNNING"
				end,
				onStop = function() cleanup("AutoKillLeviathan")(); phase = {} end,
			})
		end
		for _, k in ipairs({ "SplitDamage", "SeaM1Fruit" }) do
			Library:Feature(k, { interval = 5, step = function() return "Cờ cấu hình - có tác dụng khi Auto Kill Leviathan chạy", "RUNNING" end })
		end

		Library:Feature("AutoShootHeart", {
			interval = 0.5, check = serverCheck,
			step = function()
				local key = "AutoShootHeart"
				if heartTool() then Library:Set(key, false); return "Đã có Leviathan Heart trong túi (xác minh)", "COMPLETED" end
				local part = heartPart()
				if not part then return "Chưa thấy điểm tim trên Leviathan (cần phá các đoạn trước)", "WAITING" end
				local r = hrp(); if not r then return "Chờ nhân vật", "WAITING" end
				if not TM.claim("move", key) then return "Nhường chuyển động", "WAITING" end
				equipType("Gun"); 
				if not Library.HoldTo(r, CFrame.new(part.Position + V3(0, 45, 0), part.Position), 0.5, part.Position) then flyWait(CFrame.new(part.Position + V3(0, 45, 0)), key, 60) end
				local cam = workspace.CurrentCamera
				if cam then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, part.Position) end
				for _ = 1, 6 do clickOnce(); task.wait(0.2) end
				if not part.Parent or heartTool() then return "Tim đã biến mất/đã nhận (xác minh)", "VERIFYING" end
				return "Đang bắn tim Leviathan (chưa xác nhận trúng)", "RUNNING"
			end,
			onStop = cleanup("AutoShootHeart"),
		})

		Library:Feature("AutoDeliverHeart", {
			interval = 2, check = serverCheck,
			step = function()
				local key = "AutoDeliverHeart"
				local heart = heartTool()
				if not heart then return "Chưa có Leviathan Heart trong túi", "WAITING" end
				local h = hum(); if h and heart.Parent ~= char() then h:EquipTool(heart) end
				if learned(key) then
					local ok, r = runLearned(key)
					task.wait(1.5)
					if not heartTool() then pcount("HeartsDelivered"); Library.EventManager.Log("Leviathan", "Heart ĐÃ GIAO (tim biến mất khỏi túi)"); Library:Set(key, false); return "Đã giao tim (remote đã học, tim biến mất khỏi túi)", "COMPLETED" end
					return "Remote đã học trả " .. show(r) .. " nhưng tim vẫn còn", "UNVERIFIED"
				end
				local ok, msg, st = interact({ "leviathan", "hunter", "tiki" }, key, { npcFolder() })
				if ok == nil then return msg, st end
				task.wait(1)
				local d = U.acceptDialog()
				task.wait(1.5)
				if not heartTool() then pcount("HeartsDelivered"); Library.EventManager.Log("Leviathan", "Heart ĐÃ GIAO (tim biến mất khỏi túi)"); Library:Set(key, false); return "Đã giao tim (tim biến mất khỏi túi)", "COMPLETED" end
				return msg .. (d and (" | " .. d) or "") .. " - tim vẫn còn, chưa xác nhận giao", "UNVERIFIED"
			end,
			onStop = cleanup("AutoDeliverHeart"),
		})

		Library:Feature("AutoHydraTower", {
			interval = 0.5, check = serverCheck,
			step = function()
				local key = "AutoHydraTower"
				local m = mapFolder()
				local isl = m and (m:FindFirstChild("HydraIsland") or findInst({ "hydra" }, { m }))
				if not isl then return "Không thấy Hydra Island (chưa tải tới gần?)", "BLOCKED" end
				local pv, r = pivotOf(isl), hrp()
				if not (pv and r) then return "Chờ dữ liệu đảo", "WAITING" end
				if (r.Position - pv.Position).Magnitude > 700 then
					flyWait(pv + V3(0, 150, 0), key, 120)
					return "Đang bay tới Hydra Island", "RUNNING"
				end
				local folder, best, bd = workspace:FindFirstChild("Enemies"), nil, 600
				if folder then
					for _, e in ipairs(folder:GetChildren()) do
						local h, er = e:FindFirstChildOfClass("Humanoid"), e:FindFirstChild("HumanoidRootPart")
						if h and er and h.Health > 0 then local d = (er.Position - pv.Position).Magnitude; if d < bd then best, bd = e, d end end
					end
				end
				if not best then return "Không còn quái quanh Hydra Island (logic tháp chưa có dữ liệu)", "WAITING" end
				return fight(key, best, 6)
			end,
			onStop = cleanup("AutoHydraTower"),
		})

		Library:Feature("SeaGroupHunt", {
			interval = 1, check = serverCheck,
			step = function()
				local key = "SeaGroupHunt"
				local name = Library.Flags.SeaLeader
				if not name or name == "Không" then return "Chưa chọn trưởng nhóm", "BLOCKED" end
				local pl = Players:FindFirstChild(name)
				local lr = pl and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if not lr then return "Trưởng nhóm " .. name .. " không còn trong server/đã chết", "WAITING" end
				local r = hrp(); if not r then return "Chờ nhân vật", "WAITING" end
				if (r.Position - lr.Position).Magnitude > 120 then
					if not TM.claim("move", key) then return "Nhường chuyển động", "WAITING" end
					flyWait(CFrame.new(lr.Position + V3(0, 25, 0)), key, 60)
				end
				return ("Đang bám theo %s | Leviathan: %s"):format(name, LV.Track()), "RUNNING"
			end,
			onStop = cleanup("SeaGroupHunt"),
		})

		-- nút "Tìm Leviathan" cũ dùng chung tracker
		LV.GoToLeviathan = function()
			if LV.Track() ~= "ACTIVE" or not T.pos then Library:Notify("Leviathan", "Tracker: " .. LV.TrackReport(), 4) return end
			flyTo(CFrame.new(T.pos + V3(0, 80, 0)))
			Library:Notify("Leviathan", "Đang bay tới " .. fmtPos(T.pos), 3)
		end
	end)()

	-- ===== MODULE C (v1): DOJO / KEN / PREHISTORIC / CÂU CÁ / VẬT LIỆU / VÕ / KIẾM =====
	;(function()
		local U = Library.U
		local TM, inv, show, pset, pget, pcount, hasItem, snapshot, delta = Library.TM, U.inv, U.show, U.pset, U.pget, U.pcount, U.hasItem, U.snapshot, U.delta
		local fight, interact, findInst, dropTarget, matchesAny, learned, runLearned, recipe = U.fight, U.interact, U.findInst, U.dropTarget, U.matchesAny, U.learned, U.runLearned, U.recipe
		local invList, toolsOf, countItem, mastery = U.invList, U.toolsOf, U.countItem, U.mastery
		local VIM = game:GetService("VirtualInputManager")

		-- bật một công tắc khác nếu chưa bật (và nhớ để trả lại khi dừng)
		local function ensure(owned, k) if not Library.Flags[k] then Library:Set(k, true); owned[k] = true end end
		local function restore(owned) for k in pairs(owned) do if Library.Flags[k] then Library:Set(k, false) end end table.clear(owned) end

		---------------------------------------------------------- QUEST ENGINE (Dojo / Dragon Hunter): TALK -> FARM -> TURN_IN, lưu bước
		local function questText()
			local pg = LP:FindFirstChild("PlayerGui")
			local main = pg and pg:FindFirstChild("Main")
			local q = main and main:FindFirstChild("Quest")
			if not (q and q.Visible) then return nil end
			local parts = {}
			for _, d in ipairs(q:GetDescendants()) do if d:IsA("TextLabel") and d.Text ~= "" then parts[#parts + 1] = d.Text end end
			return #parts > 0 and table.concat(parts, " | ") or nil
		end
		local function mobFromQuest(qt)
			local n = qt:match("[Dd]efeat%s+%d*%s*([%w%s%-']-)%s*[%(|]") or qt:match("[Dd]efeat%s+%d*%s*([%w%s%-']-)%s*$")
			if n then n = n:gsub("^%s+", ""); n = n:gsub("%s+$", "") end
			return n
		end
		local function enemyLike(name)
			local folder, r = workspace:FindFirstChild("Enemies"), hrp()
			if not (folder and r) then return end
			local best, bd = nil, math.huge
			local want = vnLower(name or "")
			for _, e in ipairs(folder:GetChildren()) do
				local h, er = e:FindFirstChildOfClass("Humanoid"), e:FindFirstChild("HumanoidRootPart")
				if h and er and h.Health > 0 and (want == "" or vnLower(e.Name):find(want, 1, true) or want:find(vnLower(e.Name), 1, true)) then
					local d = (er.Position - r.Position).Magnitude
					if d < bd then best, bd = e, d end
				end
			end
			return best
		end
		local function questEngine(key, npcPats, label)
			local P = key .. "_"
			local started, tries, turnTries = false, 0, 0
			FARM_KEYS[key] = true
			Library:Feature(key, {
				interval = 0.6,
				step = function()
					pset(P .. "running", "1")
					if not TM.claim("quest", key) then return "Quest đang do " .. tostring(TM.holder("quest")) .. " giữ", "BLOCKED" end
					if not started then
						started = true
						Library.Conn(key, LP.CharacterAdded, function() pset(P .. "diedAt", os.time()); Library.LogErr(key, "Nhân vật hồi sinh ở bước " .. pget(P .. "step", "TALK")) end)
						if not Library.Flags.DojoResume then pset(P .. "step", "TALK")
						elseif pget(P .. "step", "TALK") == "FARM" and not questText() then
							pset(P .. "step", "TALK")
							Library.LogErr(key, "Resume: bước FARM đã lưu nhưng bảng quest không còn -> về bước TALK")
						end
					end
					local step, qt = pget(P .. "step", "TALK"), questText()
					if pget(P .. "diedAt", "") ~= "" then
						pset(P .. "diedAt", "")
						Library.EventManager.Log(label, ("Tiếp tục sau khi chết ở bước %s (quest %s)"):format(step, qt and "CÒN" or "MẤT"))
						if step == "FARM" and not qt then pset(P .. "step", "TALK"); step = "TALK" end
					end
					if step == "TALK" then
						local QMs = Library.QM
						if qt and QMs.owner and QMs.owner ~= key and (QMs.state == "RUNNING" or QMs.state == "VERIFYING") then
							-- quest đang hiện là của chức năng khác (vd Farm Level): không nhận làm của mình
							QMs.set("DETECTING", "Bỏ quest của " .. tostring(QMs.owner) .. " để nhận quest " .. label, key, key)
							commQuiet("AbandonQuest"); task.wait(0.5); qt = questText()
						end
						if qt then pset(P .. "step", "FARM"); QMs.set("RUNNING", "Đang làm quest " .. label .. ": " .. qt:sub(1, 80), key, key); return "Đã có nhiệm vụ: " .. qt, "VERIFYING" end
						local ok, msg, st
						if learned(key) then
							local _, r = runLearned(key); task.wait(1.5); ok, msg = true, "Remote đã học trả " .. show(r)
						else ok, msg, st = interact(npcPats, key) end
						if ok == nil then return msg, st end
						task.wait(1); local d = U.acceptDialog(); task.wait(1.5)
						local qa = questText()
						if qa then pset(P .. "step", "FARM"); pcount(P .. "accepted"); Library.QM.set("RUNNING", "Đã nhận quest " .. label .. ": " .. qa:sub(1, 80), key, key); return "Nhận nhiệm vụ (xác nhận bảng quest)", "VERIFYING" end
						tries = tries + 1
						if tries >= 3 then
							tries = 0
							Library:Notify(label, "Không nhận được nhiệm vụ: " .. tostring(msg), 7)
							Library:Set(key, false)
							return "Dừng: " .. tostring(msg), "BLOCKED"
						end
						return tostring(msg) .. (d and (" | " .. d) or "") .. (" - chưa thấy bảng quest (%d/3)"):format(tries), "UNVERIFIED"
					elseif step == "FARM" then
						if not qt then pset(P .. "step", "TURN_IN"); return "Bảng quest đã mất - sang bước nộp", "VERIFYING" end
						local cur, tot = qt:match("(%d+)%s*/%s*(%d+)")
						if cur and tonumber(cur) >= tonumber(tot) then pset(P .. "step", "TURN_IN"); return ("Đủ mục tiêu (%s/%s)"):format(cur, tot), "VERIFYING" end
						local mob = mobFromQuest(qt)
						local e = enemyLike(mob)
						if not e then return "Không thấy '" .. tostring(mob) .. "' | " .. qt, "WAITING" end
						return fight(key, e, 6)
					elseif step == "TURN_IN" then
						dropTarget(key)
						local s0 = snapshot()
						local ok, msg, st
						if learned(key) then ok, msg = true, "dùng remote đã học" else ok, msg, st = interact(npcPats, key) end
						if ok == nil then return msg, st end
						task.wait(1); U.acceptDialog(); task.wait(1.5)
						local d = delta(s0, snapshot())
						if not questText() then
							turnTries = 0
							pset(P .. "step", "TALK"); pcount(P .. "done")
							Library.QM.set("COMPLETED", "Hoàn thành quest " .. label, key, key)
							if #d > 0 then return "Hoàn thành & nhận thưởng: " .. table.concat(d, ", "), "COMPLETED" end
							return "Quest đã đóng nhưng KHÔNG đo được thưởng", "UNVERIFIED"
						end
						turnTries = turnTries + 1
						if turnTries >= 4 then turnTries = 0; pset(P .. "step", "TALK"); return "Nộp không được, quay lại bước nhận", "ERROR" end
						return "Đã tương tác nhưng quest vẫn còn (" .. turnTries .. "/4)", "UNVERIFIED"
					end
					pset(P .. "step", "TALK")
					return "Bước không hợp lệ, đặt lại", "ERROR"
				end,
				onStop = function()
					started = false
					dropTarget(key)
					if not Library.Destroying then pset(P .. "running", "0") end
				end,
			})
		end
		questEngine("AutoDojoQuest", { "dojo", "sensei", "trainer" }, "Dojo")
		questEngine("AutoDragonHunter", { "dragon hunter", "dragon" }, "Dragon Hunter")
		-- Dojo Resume: nếu phiên trước dừng giữa chừng (running=1) thì bật lại và đọc bước đã lưu
		Library:Feature("DojoResume", {
			interval = 3,
			step = function()
				for _, key in ipairs({ "AutoDojoQuest", "AutoDragonHunter" }) do
					if pget(key .. "_running", "0") == "1" and not Library.Flags[key] then
						Library:Set(key, true)
						return ("Tiếp tục %s ở bước %s (đã lưu)"):format(key, pget(key .. "_step", "TALK")), "RUNNING"
					end
				end
				return ("Bước đã lưu: Dojo=%s | Dragon=%s"):format(pget("AutoDojoQuest_step", "-"), pget("AutoDragonHunter_step", "-")), "RUNNING"
			end,
		})

		---------------------------------------------------------- KEN MANAGER
		local KS = { base = nil, incAt = os.clock(), last = nil }
		local function kenValue()
			local d = LP:FindFirstChild("Data")
			for _, holder in ipairs({ d, LP }) do
				if holder then
					for _, ch in ipairs(holder:GetChildren()) do
						local ln = ch.Name:lower()
						if (ln == "ken" or ln:find("^ken") or ln:find("_ken", 1, true)) and (ch:IsA("IntValue") or ch:IsA("NumberValue")) then return ch.Value, ch.Name end
					end
					for n, v in pairs(holder:GetAttributes()) do
						local ln = n:lower()
						if (ln == "ken" or ln:find("^ken")) and type(v) == "number" then return v, n end
					end
				end
			end
		end
		Library.KenValue = kenValue
		local function kenOn()
			local c = char(); if not c then return nil end
			for _, n in ipairs({ "KenActive", "KenEnabled", "Ken" }) do
				local a = c:GetAttribute(n)
				if a ~= nil then return a == true or a == 1 end
			end
			local k = c:FindFirstChild("Ken")
			if k and k:IsA("BoolValue") then return k.Value end
			return nil
		end
		Library.KenOn = kenOn
		function Library.KenReport()
			local v, n = kenValue()
			local on = kenOn()
			return ("Ken: %s | cảm biến bật/tắt: %s | Level/EXP: %s"):format(on == nil and "không có cảm biến" or tostring(on), n or "không đọc được (xem mục Data trong Diagnose)", v and tostring(v) or "?")
		end
		do
			local owned, lastE = {}, 0
			Library:Feature("AutoFarmKen", {
				interval = 2,
				step = function()
					ensure(owned, "AutoFarmLevel")
					local v = kenValue()
					if v ~= nil then
						if KS.last == nil then KS.last, KS.incAt = v, os.clock() end
						if v > KS.last then KS.last, KS.incAt = v, os.clock(); pcount("KenIncreases") end
					end
					local on = kenOn()
					if on == false and tick() - lastE > 3 then
						lastE = tick()
						VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game); task.wait(0.1); VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game)
						task.wait(1)
						return kenOn() and "Đã bật Ken (xác minh)" or "Đã gửi E nhưng Ken chưa bật", kenOn() and "VERIFYING" or "WAITING"
					end
					if v == nil then return "Đang farm quái nhưng không đọc được chỉ số Ken từ Data - không thể xác minh tiến độ", "UNVERIFIED" end
					local idle = math.floor((os.clock() - KS.incAt) / 60)
					return ("Farm Ken | %s | lần tăng gần nhất: %d phút trước"):format(Library.KenReport(), idle), idle >= 10 and "UNVERIFIED" or "RUNNING"
				end,
				onStop = function() restore(owned) end,
			})
			Library:Feature("RejoinFarmKen", {
				interval = 20,
				step = function()
					if not Library.Flags.AutoFarmKen then return "Chỉ hoạt động khi Auto Farm Ken bật", "WAITING" end
					if kenValue() == nil then return "Không đọc được Ken - không tự vào lại", "UNVERIFIED" end
					local idle = (os.clock() - KS.incAt) / 60
					if idle >= 10 then KS.incAt = os.clock(); pcount("KenRejoins"); hopMaybe(); return "10 phút không tăng Ken - đổi server", "RUNNING" end
					return ("Ken còn tăng, chưa cần vào lại (%.1f/10 phút)"):format(idle), "RUNNING"
				end,
			})
		end
		recipe("AutoKenV2", {
			label = "Ken V2", learnedOnly = true, interval = 8,
			act = function()
				if not pget("KenV2_base", nil) then pset("KenV2_base", kenValue() or 0) end
				return U.runLearned("AutoKenV2")
			end,
			done = function() local v = kenValue(); local b = tonumber(pget("KenV2_base", "")); return v ~= nil and b ~= nil and v > b end,
		})

		---------------------------------------------------------- PREHISTORIC MANAGER
		local function preIsland() local m = mapFolder(); return m and (m:FindFirstChild("PrehistoricIsland") or findInst({ "prehistoric" }, { m })) end
		local cache, cacheAt, cacheIsl = {}, -100, nil
		local function scan(isl, pats)
			if cacheIsl ~= isl or os.clock() - cacheAt > 5 then
				cacheAt, cache, cacheIsl = os.clock(), {}, isl
				for _, d in ipairs(isl:GetDescendants()) do
					if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") then
						local p = d.Parent
						local n = ((p and p.Name) or "") .. "/" .. ((p and p.Parent and p.Parent.Name) or "")
						cache[#cache + 1] = { d = d, n = n:lower() }
					end
				end
			end
			local r, best, bd = hrp(), nil, math.huge
			for _, c in ipairs(cache) do
				local part = c.d.Parent
				local live = c.d.Parent and part:IsDescendantOf(workspace) and c.d:IsDescendantOf(isl) and (not c.d:IsA("ProximityPrompt") or c.d.Enabled)
				if live and matchesAny(c.n, pats) and part:IsA("BasePart") and r then
					local d = (part.Position - r.Position).Magnitude
					if d < bd then best, bd = c.d, d end
				end
			end
			return best
		end
		-- trả (nil|true|"none", mô tả, state)
		local function collect(key, pats, itemPat)
			local isl = preIsland()
			if not isl then return nil, "Không thấy Đảo Tiền Sử (chưa spawn/chưa tải)", "BLOCKED" end
			local d = scan(isl, pats)
			if not d then return "none", "Không còn vật thể '" .. pats[1] .. "' trên đảo", "COMPLETED" end
			local part, r = d.Parent, hrp()
			if not r then return nil, "Chờ nhân vật", "WAITING" end
			if (r.Position - part.Position).Magnitude > 12 then
				flyWait(CFrame.new(part.Position + V3(0, 3, 0)), key, 60)
				return nil, "Đang bay tới " .. part.Name, "RUNNING"
			end
			local before = countItem(itemPat, true)
			if d:IsA("ClickDetector") then fireclickdetector(d) else fireproximityprompt(d) end
			task.wait(1.2)
			cacheAt = -100
			local gone = (not d.Parent) or (d:IsA("ProximityPrompt") and not d.Enabled)
			local after = countItem(itemPat, true)
			if after > before or gone then pcount("Collected_" .. itemPat); return true, ("Nhặt %s (%s)"):format(part.Name, after > before and ("kho " .. before .. "->" .. after) or "vật thể biến mất"), "VERIFYING" end
			return true, "Đã kích hoạt " .. part.Name .. " nhưng chưa xác nhận nhặt được", "UNVERIFIED"
		end
		local function collectFeature(key, pats, itemPat, label)
			Library:Feature(key, {
				interval = 1,
				step = function()
					local ok, msg, st = collect(key, pats, itemPat)
					if ok == "none" then return msg, "WAITING" end
					return msg, st
				end,
				onStop = function() TM.releaseOwner(key) end,
			})
		end
		collectFeature("AutoCollectBones", { "bone" }, "bone", "xương")
		recipe("AutoCraftMagnet", {
			label = "Volcanic Magnet", interval = 8,
			act = function()
				if learned("AutoCraftMagnet") then return U.runLearned("AutoCraftMagnet") end
				return inv("CraftItem", "Craft", "Volcanic Magnet")
			end,
			done = function() return hasItem("volcanic magnet") end,
		})
		do
			local STEPS = { "BONES", "EGGS", "MAGNET", "FIGHT" }
			Library:Feature("AutoPrehistoricAll", {
				interval = 1,
				step = function()
					local key, F = "AutoPrehistoricAll", Library.Flags
					local step = pget("Prehistoric_step", "BONES")
					local function nextStep() local i = table.find(STEPS, step) or 1; pset("Prehistoric_step", STEPS[i % #STEPS + 1]) end
					if not preIsland() then return "Không thấy Đảo Tiền Sử (chờ sự kiện xuất hiện)", "BLOCKED" end
					if step == "BONES" then
						if F.AllSkipBones then nextStep(); return "Bỏ qua xương", "RUNNING" end
						local ok, msg, st = collect(key, { "bone" }, "bone")
						if ok == "none" then nextStep(); return "Xong xương -> trứng", "RUNNING" end
						return "[XƯƠNG] " .. msg, st
					elseif step == "EGGS" then
						if F.AllSkipEggs then nextStep(); return "Bỏ qua trứng", "RUNNING" end
						local ok, msg, st = collect(key, { "egg" }, "egg")
						if ok == "none" then nextStep(); return "Xong trứng -> chế tạo", "RUNNING" end
						return "[TRỨNG] " .. msg, st
					elseif step == "MAGNET" then
						if not F.AllCraftMagnet or hasItem("volcanic magnet") then nextStep(); return "Bỏ qua/đã có Volcanic Magnet", "RUNNING" end
						local a = snapshot()
						if learned("AutoCraftMagnet") then U.runLearned("AutoCraftMagnet") else inv("CraftItem", "Craft", "Volcanic Magnet") end
						task.wait(1.5)
						nextStep()
						return hasItem("volcanic magnet") and "Đã chế Volcanic Magnet (xác minh)" or "Đã thử chế nhưng chưa thấy Magnet (UNVERIFIED)", hasItem("volcanic magnet") and "VERIFYING" or "UNVERIFIED"
					else
						local e = enemyLike("")
						local isl = preIsland(); local pv = isl and pivotOf(isl)
						local r, pe = hrp(), e and e.Parent and pivotOf(e)
						if pe and r and pv and (pe.Position - pv.Position).Magnitude < 900 then return fight(key, e, 6) end
						nextStep(); pcount("PrehistoricCycles")
						return "Hết quái trên đảo - hoàn tất 1 vòng (vòng " .. pget("PrehistoricCycles", "1") .. ")", "COMPLETED"
					end
				end,
				onStop = function() dropTarget("AutoPrehistoricAll") end,
			})
		end

		---------------------------------------------------------- FISHING MANAGER
		local function rodTool() for _, t in ipairs(toolsOf()) do if t.Name:lower():find("rod", 1, true) then return t end end end
		local function fishCount()
			local force = os.clock() - (Library._fishAt or -100) > 2
			if force then Library._fishAt = os.clock() end
			local m = invList(force)
			local n = m.byType["Fish"] or m.byType["fish"]
			if n then return n end
			n = 0
			for name, c in pairs(m.byName) do if name:find("fish", 1, true) and not name:find("tail", 1, true) and not name:find("head", 1, true) and not name:find("bait", 1, true) then n = n + c end end
			return n
		end
		do
			local tries = 0
			Library:Feature("AutoBuyBait", {
				interval = 6,
				step = function()
					local bait = Library.Flags.SelectBait or "Basic Bait"
					local have = countItem(bait, true)
					if have >= 10 then tries = 0; return ("Đủ mồi: %s x%d"):format(bait, have), "RUNNING" end
					local ok, msg, st
					if learned("AutoBuyBait") then U.runLearned("AutoBuyBait"); ok, msg = true, "remote đã học" else ok, msg, st = interact({ "bait", "fisher", "angler" }, "AutoBuyBait") end
					if ok == nil then return msg, st end
					task.wait(1); local d = U.acceptDialog(); task.wait(1.5)
					local after = countItem(bait, true)
					if after > have then tries = 0; pcount("BaitBought"); return ("Mua mồi thành công (%d -> %d)"):format(have, after), "VERIFYING" end
					tries = tries + 1
					if tries >= 3 then tries = 0; Library:Notify("Mua mồi", "3 lần không tăng số mồi: " .. tostring(msg), 6); Library:Set("AutoBuyBait", false); return "Dừng: " .. tostring(msg), "BLOCKED" end
					return tostring(msg) .. (d and (" | " .. d) or "") .. (" - số mồi không đổi (%d/3)"):format(tries), "UNVERIFIED"
				end,
				onStop = function() TM.releaseOwner("AutoBuyBait") end,
			})
			local tries2 = 0
			Library:Feature("AutoSellFish", {
				interval = 6,
				step = function()
					local n = fishCount()
					if n <= 0 then tries2 = 0; return "Không có cá để bán", "WAITING" end
					local b0 = dataVal("Beli") or 0
					local ok, msg, st
					if learned("AutoSellFish") then U.runLearned("AutoSellFish"); ok, msg = true, "remote đã học" else ok, msg, st = interact({ "fisher", "fish", "angler" }, "AutoSellFish") end
					if ok == nil then return msg, st end
					task.wait(1); local d = U.acceptDialog(); task.wait(1.5)
					local n2, b1 = fishCount(), dataVal("Beli") or 0
					if n2 < n or b1 > b0 then tries2 = 0; pcount("FishSold"); return ("Đã bán cá (cá %d -> %d, Beli %+d)"):format(n, n2, b1 - b0), "VERIFYING" end
					tries2 = tries2 + 1
					if tries2 >= 3 then tries2 = 0; Library:Notify("Bán cá", "3 lần không đổi: " .. tostring(msg), 6); Library:Set("AutoSellFish", false); return "Dừng: " .. tostring(msg), "BLOCKED" end
					return tostring(msg) .. (d and (" | " .. d) or "") .. (" - chưa bán được (%d/3)"):format(tries2), "UNVERIFIED"
				end,
				onStop = function() TM.releaseOwner("AutoSellFish") end,
			})
		end

		---------------------------------------------------------- MATERIAL MANAGER (nguyên liệu + farm)
		local MATS = {
			["Bones"] = { 3, { "Reborn Skeleton", "Living Zombie", "Demonic Soul", "Posessed Mummy" } },
			["Fish Tail"] = { 1, { "Fishman Warrior", "Fishman Commando" } },
			["Magma Ore"] = { 1, { "Military Soldier", "Military Spy" } },
			["Mystic Droplet"] = { 2, { "Water Fighter" } },
			["Vampire Fang"] = { 2, { "Vampire" } },
			["Demonic Wisp"] = { 3, { "Demonic Soul" } },
			["Gunpowder"] = { 3, { "Pistol Billionaire" } },
			["Radioactive Material"] = { 2, { "Factory Staff" } },
			["Ectoplasm"] = { 2, { "Ship Deckhand", "Ship Engineer", "Ship Steward", "Ship Officer" } },
			["Conjured Cocoa"] = { 3, { "Cocoa Warrior", "Chocolate Bar Battler" } },
		}
		Library.MATS = MATS
		local NEEDS = {
			{ "Godhuman", { ["Fish Tail"] = 20, ["Magma Ore"] = 20, ["Mystic Droplet"] = 10, ["Dragon Scale"] = 10 } },
			{ "Dragon Talon", { ["Fire Essence"] = 1 } },
		}
		Library.NEEDS = NEEDS
		function Library.MatReport()
			local t = { "(Bảng nguyên liệu theo trí nhớ, có thể lệch bản cập nhật)" }
			for _, n in ipairs(NEEDS) do
				local miss = {}
				for mat, need in pairs(n[2]) do
					local have = countItem(mat)
					if have < need then miss[#miss + 1] = ("%s %d/%d"):format(mat, have, need) end
				end
				table.sort(miss)
				t[#t + 1] = n[1] .. ": " .. (#miss == 0 and "ĐỦ nguyên liệu" or ("thiếu " .. table.concat(miss, ", ")))
			end
			return table.concat(t, "\n")
		end
		do
			local target, base, startAt, warned
			huntFeature("AutoFarmMaterial", "Quái nguyên liệu", {}, {
				spawn = true,
				seaFn = function() local m = MATS[Library.Flags.MaterialTarget or "Bones"]; return m and m[1] end,
				namesFn = function() local m = MATS[Library.Flags.MaterialTarget or "Bones"]; return m and m[2] or {} end,
				status = function()
					local want = Library.Flags.MaterialTarget or "Bones"
					if want ~= target then target, base, startAt = want, countItem(want, true), os.clock() end
					local n = countItem(want)
					if n > base then pcount("Material_" .. want); base, startAt = n, os.clock(); warned = nil end
					Library.MatSession = Library.MatSession or {}
					Library.MatSession[want] = Library.MatSession[want] or n
					local goal = Library.Flags.MaterialGoal or 50
					if n >= goal then Library:Notify("Nguyên liệu", want .. " đã đạt mục tiêu " .. goal, 5); Library.EventManager.Log("Material", want .. " đạt mục tiêu " .. goal); Library:Set("AutoFarmMaterial", false); return ("%s: %d/%d - ĐẠT MỤC TIÊU"):format(want, n, goal), "COMPLETED" end
					if os.clock() - startAt > 300 then
						if warned ~= want then warned = want; Library.LogErr("AutoFarmMaterial", want .. " không tăng sau 5 phút (danh sách quái có thể sai hoặc không rơi)"); Library:Notify("Nguyên liệu", "Không thu thập được " .. want .. " sau 5 phút", 6) end
						return ("%s: %d/%d - 5 phút chưa tăng, KHÔNG THỂ THU THẬP (danh sách quái có thể sai)"):format(want, n, goal), "UNVERIFIED"
					end
					return ("%s: %d/%d | nhận được từ lúc bật script: %+d"):format(want, n, goal, n - (Library.MatSession[want] or n))
				end,
			})
		end

		---------------------------------------------------------- MASTERY / BELI
		do
			local owned, b0, t0 = {}, nil, nil
			Library:Feature("AutoFarmBeli", {
				interval = 5,
				step = function()
					ensure(owned, "AutoFarmLevel")
					local b = dataVal("Beli") or 0
					if not b0 then b0, t0 = b, os.clock() end
					local mins = math.max((os.clock() - t0) / 60, 0.1)
					local gain = b - b0
					return ("Beli %+d trong %.1f phút (~%d/giờ)"):format(gain, mins, math.floor(gain / mins * 60)), (os.clock() - t0 > 180 and gain <= 0) and "UNVERIFIED" or "RUNNING"
				end,
				onStop = function() restore(owned); b0 = nil end,
			})
			local emptySince
			Library:Feature("HopFarmBeli", {
				interval = 3,
				step = function()
					local folder, alive = workspace:FindFirstChild("Enemies"), 0
					if folder then for _, e in ipairs(folder:GetChildren()) do local h = e:FindFirstChildOfClass("Humanoid"); if h and h.Health > 0 then alive = alive + 1 end end end
					if alive > 0 then emptySince = nil; return "Còn " .. alive .. " quái, chưa cần đổi server", "RUNNING" end
					emptySince = emptySince or os.clock()
					if os.clock() - emptySince > 20 then emptySince = nil; hopMaybe(); return "Hết quái 20 giây - đổi server", "RUNNING" end
					return "Hết quái, chờ trước khi đổi server", "WAITING"
				end,
			})
		end

		---------------------------------------------------------- FIGHTING STYLE MANAGER
		for key, d in pairs({
			AutoElectricClaw = { "Electric Claw", "BuyElectricClaw" },
			AutoDragonTalon = { "Dragon Talon", "BuyDragonTalon" },
			AutoGodhuman = { "Godhuman", "BuyGodhuman" },
			AutoSanguineArt = { "Sanguine Art", "BuySanguineArt" },
		}) do
			recipe(key, {
				label = d[1], interval = 10,
				act = function()
					if learned(key) then return U.runLearned(key) end
					return inv(d[2])
				end,
				done = function() return hasItem(d[1]:lower()) end,
			})
		end

		---------------------------------------------------------- WEAPON MANAGER
		local function needItems(list)
			return function()
				local miss = {}
				for _, n in ipairs(list) do if not hasItem(n) then miss[#miss + 1] = n end end
				if #miss > 0 then return false, "Thiếu vật phẩm: " .. table.concat(miss, ", "), "BLOCKED" end
				return true
			end
		end
		recipe("AutoTTK", {
			label = "True Triple Katana", interval = 10,
			pre = needItems({ "shisui", "saddi", "wando" }),
			act = function() if learned("AutoTTK") then return U.runLearned("AutoTTK") end return inv("MysteriousMan", "2") end,
			done = function() return hasItem("true triple katana") end,
		})
		recipe("AutoRengoku", { label = "Rengoku", learnedOnly = true, pre = needItems({ "hidden key" }), act = function() return U.runLearned("AutoRengoku") end, done = function() return hasItem("rengoku") end })
		recipe("AutoDarkBladeV2", { label = "Dark Blade V2", learnedOnly = true, act = function() return U.runLearned("AutoDarkBladeV2") end })
		recipe("AutoMidnightBlade", { label = "Midnight Blade", learnedOnly = true, act = function() return U.runLearned("AutoMidnightBlade") end, done = function() return hasItem("midnight blade") end })
		recipe("AutoCraftSharkAnchor", { label = "Shark Anchor", learnedOnly = true, act = function() return U.runLearned("AutoCraftSharkAnchor") end, done = function() return hasItem("shark anchor") end })
		recipe("AutoSpawnRipIndra", { label = "Spawn Rip Indra", learnedOnly = true, interval = 10, act = function() return U.runLearned("AutoSpawnRipIndra") end, done = function() return findEnemyNamed({ "rip_indra", "rip indra" }) ~= nil end })
		recipe("AutoTradeSweetChalice", { label = "Sweet Chalice", learnedOnly = true, interval = 10, act = function() return U.runLearned("AutoTradeSweetChalice") end })
		function Library.WeaponReport()
			local eq = {}
			local c = char()
			if c then for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") then eq[t.Name] = true end end end
			local lines, seen = {}, {}
			for _, t in ipairs(toolsOf()) do
				seen[t.Name:lower()] = true
				lines[#lines + 1] = ("%s%s [%s]%s"):format(eq[t.Name] and "▶ " or "• ", t.Name, t.ToolTip ~= "" and t.ToolTip or "?", mastery(t) and (" Mastery " .. mastery(t)) or "")
			end
			for _, e in ipairs(invList().list) do
				if (e.type == "Sword" or e.type == "Gun" or e.type == "Melee") and not seen[e.name:lower()] then
					lines[#lines + 1] = ("○ %s [%s] (trong kho)%s"):format(e.name, e.type, e.mastery and (" Mastery " .. tostring(e.mastery)) or "")
				end
			end
			if #lines == 0 then return "Không đọc được vũ khí nào" end
			return table.concat(lines, "\n")
		end
		function Library.DojoReport()
			return ("Dojo: bước %s | đã nhận %s | hoàn thành %s\nDragon Hunter: bước %s | hoàn thành %s\n%s"):format(
				pget("AutoDojoQuest_step", "-"), pget("AutoDojoQuest_accepted", "0"), pget("AutoDojoQuest_done", "0"),
				pget("AutoDragonHunter_step", "-"), pget("AutoDragonHunter_done", "0"), Library.KenReport())
		end
	end)()

	-- ===== MODULE D (v1.1): FARM MANAGER + DASHBOARD + PROGRESS MANAGER =====
	-- Nguyên tắc dashboard: chỉ hiển thị số đã đọc được từ game / đã đo bởi script. Không đọc được thì ghi rõ "không đọc được".
	;(function()
		local U = Library.U
		local TM, pget, pset, pcount, hasItem, snapshot, delta, inv, show = Library.TM, U.pget, U.pset, U.pcount, U.hasItem, U.snapshot, U.delta, U.inv, U.show
		local invList, toolsOf, countItem, mastery, matchesAny = U.invList, U.toolsOf, U.countItem, U.mastery, U.matchesAny
		local VIM = game:GetService("VirtualInputManager")
		local D = {}
		Library.Dash = D
		local function fmtT(s) s = math.floor(s); return ("%dp%02ds"):format(s // 60, s % 60) end
		local function safe(fn) return function() local ok, r = pcall(fn); return (ok and tostring(r) or ("Lỗi đọc: " .. tostring(r))) .. "\n⏱ cập nhật " .. os.date("%H:%M:%S") end end

		---------------------------------------------------------- FARM MANAGER
		local Fm = { Stats = { kills = 0, killsVerified = 0, expGain = 0, quests = 0, questsDone = 0, questsAbandoned = 0, switches = 0, stuck = 0, respawns = 0, npcWaits = 0 }, Black = {}, Status = "Chưa chạy", npcWait = 0 }
		Library.Farm = Fm
		local S = Fm.Stats
		local function lvOf(name) return tonumber(name:match("%[Lv%. (%d+)%]")) end
		local function customList()
			if not Library.Flags.FarmCustomMobs then return nil end
			local low, raw = {}, {}
			for n in tostring(Library.Flags.CustomMobList or ""):gmatch("[^,]+") do
				n = n:gsub("^%s+", ""); n = n:gsub("%s+$", "")
				if n ~= "" then low[#low + 1] = vnLower(n); raw[#raw + 1] = n end
			end
			if #low == 0 then return nil end
			return low, raw
		end
		function Fm.Accept(e, mob)
			if Fm.Black[e] and Fm.Black[e] > os.clock() then return false end
			local cl, ok = customList(), false
			if cl then
				local nm = vnLower(e.Name)
				for _, w in ipairs(cl) do if nm:find(w, 1, true) then ok = true break end end
			else ok = mob ~= nil and matchMob(e.Name, mob) end
			if ok then
				local lv = lvOf(e.Name)
				local mn, mx = Library.Flags.MobLevelMin or 0, Library.Flags.MobLevelMax or 0
				if lv and (lv < mn or (mx > 0 and lv > mx)) then ok = false end
			end
			return ok
		end
		function Fm.Score(e, d, h)
			local p = Library.Flags.MobPriority
			if p == "Máu thấp nhất" then return h.Health end
			if p == "Máu cao nhất" then return -h.Health end
			if p == "Cấp cao nhất" then return -(lvOf(e.Name) or 0) * 1000 + d end
			return d
		end
		function Fm.NpcNear(pos)
			local f = npcFolder()
			if not f then return true end
			for _, n in ipairs(f:GetChildren()) do
				local pv = pivotOf(n)
				if pv and (pv.Position - pos).Magnitude < 120 then return true end
			end
			return false
		end
		-- theo dõi một mục tiêu: chết / chuyển mục tiêu khi không mất máu / xác minh kinh nghiệm
		function Fm.Watch(e, h, cond)
			Fm.Flow = "WATCH"
			local s0 = snapshot()
			local t, lastHp, lastChange = 0, h.Health, 0
			while cond() and h.Parent and h.Health > 0 and e.Parent and t < 40 do
				task.wait(0.2); t = t + 0.2
				if h.Health < lastHp then lastHp, lastChange = h.Health, t end
				if t - lastChange > 8 then
					Fm.Black[e] = os.clock() + 25
					S.stuck = S.stuck + 1; S.switches = S.switches + 1
					Fm.Status = "Mục tiêu không mất máu 8 giây - chuyển mục tiêu khác"
					return "stuck"
				end
			end
			if (not h.Parent) or h.Health <= 0 then
				S.kills = S.kills + 1; Fm.Flow = "VERIFY_KILL"
				for _ = 1, 6 do
					local s1 = snapshot()
					if s1.lvl ~= s0.lvl or s1.exp ~= s0.exp or s1.beli ~= s0.beli then
						S.killsVerified = S.killsVerified + 1
						if s1.lvl == s0.lvl then S.expGain = S.expGain + (s1.exp - s0.exp) end
						return "killed"
					end
					task.wait(0.25)
				end
				Fm.Status = "Hạ " .. e.Name .. " nhưng không đo được EXP/Beli tăng"
				return "killed_unverified"
			end
			return "timeout"
		end
		-- farm theo danh sách quái tùy chỉnh (không cần quest)
		function Fm.CustomStep()
			local r = hrp(); if not r then task.wait(1) return end
			local low, raw = customList()
			if not low then Fm.Status = "Danh sách quái trống (nhập tên quái ở ô 'Danh sách quái')"; task.wait(2) return end
			local e = findMob(nil)
			if e then
				farmMob = e
				local h, er = e:FindFirstChildOfClass("Humanoid"), e:FindFirstChild("HumanoidRootPart")
				if not (h and er) then task.wait(0.5) return end
				if (r.Position - er.Position).Magnitude > 120 then
					if not flyWait(CFrame.new(er.Position + V3(0, math.max(Library.Flags.Distance_Y or 15, 5), 0)), "AutoFarmLevel", 120) then return end
				end
				Fm.Status = "Đang đánh " .. e.Name .. " (danh sách tùy chỉnh)"
				Fm.Watch(e, h, function() return Library.Flags.AutoFarmLevel and Library.Flags.FarmCustomMobs end)
			else
				farmMob = nil
				local sp
				for _, n in ipairs(raw) do sp = spawnPos(n); if sp then break end end
				Fm.Status = sp and "Không còn quái trong danh sách - bay tới điểm spawn" or "Không thấy quái trong danh sách và không biết điểm spawn"
				if sp then flyWait(CFrame.new(sp + V3(0, 40, 0)), "AutoFarmLevel", 120) end
				task.wait(1.5)
			end
		end
		-- theo dõi bảng quest: nhận / hoàn thành / bỏ
		local function questInfo()
			local ok, q = pcall(function() return LP.PlayerGui.Main.Quest end)
			if not (ok and q and q.Visible) then return nil end
			local parts = {}
			for _, d in ipairs(q:GetDescendants()) do if d:IsA("TextLabel") and d.Text ~= "" then parts[#parts + 1] = d.Text end end
			return table.concat(parts, " | ")
		end
		do
			local prev, full, sq
			loop("FarmQuestTrack", 0.5, function()
				local qt = questInfo()
				if qt and not prev then S.quests = S.quests + 1; full, sq = false, snapshot() end
				if qt then
					local cur, tot = qt:match("(%d+)%s*/%s*(%d+)")
					if cur and tonumber(cur) >= tonumber(tot) then full = true end
				elseif prev then
					local s1 = snapshot()
					if full or (sq and (s1.exp ~= sq.exp or s1.lvl ~= sq.lvl)) then S.questsDone = S.questsDone + 1 else S.questsAbandoned = S.questsAbandoned + 1 end
				end
				prev = qt
			end)
		end
		connect(LP.CharacterAdded, function() S.respawns = S.respawns + 1; farmMob = nil; Fm.Status = "Nhân vật hồi sinh - sẽ tự trang bị vũ khí và nối lại quest" end)
		function D.Farm()
			local ws = Library.WeaponState or {}
			local el = math.max((os.clock() - D.t0) / 3600, 0.001)
			return table.concat({
				("Quái đã hạ: %d (xác minh có EXP/Beli: %d) | EXP đo được: %d"):format(S.kills, S.killsVerified, S.expGain),
				("Quest: nhận %d | hoàn thành %d | bỏ/huỷ %d"):format(S.quests, S.questsDone, S.questsAbandoned),
				("Chuyển mục tiêu: %d (kẹt: %d) | Hồi sinh: %d | Chờ NPC quest: %d"):format(S.switches, S.stuck, S.respawns, S.npcWaits),
				("Vũ khí cần: %s | đang cầm: %s%s"):format(tostring(ws.want or "?"), tostring(ws.equipped or "không"), ws.missing and " | KHÔNG CÓ trong túi" or ""),
				("Bộ lọc: cấp %s-%s | ưu tiên: %s | danh sách tùy chỉnh: %s"):format(tostring(Library.Flags.MobLevelMin or 0), tostring((Library.Flags.MobLevelMax or 0) == 0 and "∞" or Library.Flags.MobLevelMax), tostring(Library.Flags.MobPriority or "Gần nhất"), Library.Flags.FarmCustomMobs and "BẬT" or "tắt"),
				"Trạng thái: " .. tostring(Fm.Status),
				"Quy trình: " .. tostring(Fm.Flow or "-") .. " (PICK_QUEST > GO_NPC > WAIT_NPC > START_QUEST > FIGHT > WATCH > VERIFY_KILL)",
				"Farm Level: game tự hoàn thành quest khi đủ quái (không cần trả NPC) - xác minh qua bảng quest đóng + EXP tăng",
				("Tốc độ kill: %.0f quái/giờ"):format(S.kills / el),
			}, "\n")
		end

		---------------------------------------------------------- DOUBLE ATTACK / FRUIT M1 / STOP INSTANT KILL
		Library:Feature("DoubleAttack", {
			interval = 2,
			step = function()
				local ws = Library.WeaponState or {}
				return ("Gửi 2 lệnh đánh mỗi lượt (đã gửi %d lượt). Hiệu quả thật do server quyết định, script không đo được sát thương."):format(ws.swings or 0), "UNVERIFIED"
			end,
		})
		Library:Feature("FruitM1", {
			interval = 1,
			step = function()
				local ws = Library.WeaponState or {}
				if ws.missing and ws.want == "Blox Fruit" then return "Không có trái ác quỷ trong túi để đánh M1", "BLOCKED" end
				local c = char()
				local t = c and c:FindFirstChildOfClass("Tool")
				if t and t.ToolTip == "Blox Fruit" then return ("Đang đánh M1 bằng trái %s (đã gửi %d lượt)"):format(t.Name, ws.swings or 0), "RUNNING" end
				return "Chưa cầm trái - sẽ tự trang bị khi một chức năng farm đang chạy", "WAITING"
			end,
		})
		-- "Dừng giết ngay lập tức" = DỪNG KHẨN CẤP: tắt mọi farm/đánh, nhả TaskManager, dừng bay
		Library:Feature("StopInstantKill", {
			interval = 0.2,
			step = function()
				local names = {}
				local function off(k) if k ~= "StopInstantKill" and Library.Flags[k] then Library:Set(k, false); names[#names + 1] = k end end
				for k in pairs(FARM_KEYS) do off(k) end
				for _, k in ipairs({ "AutoClick", "FastAttack", "AutoKillMonster", "AutoKillLeviathan", "AutoFarmChest", "AutoFarmRaid", "DragonstormAttack", "DragonstormKillAura", "DragonstormKillAuraFast", "UseSkillsM1", "DoubleDamage" }) do off(k) end
				stopFly(); farmMob = nil; TM.releaseAll()
				pset("LastEmergencyStop", os.time())
				Library:Notify("Dừng khẩn cấp", #names > 0 and ("Đã tắt: " .. table.concat(names, ", ")) or "Không có chức năng farm nào đang chạy", 5)
				Library:Set("StopInstantKill", false)
				return ("Đã dừng %d chức năng: %s"):format(#names, #names > 0 and table.concat(names, ", ") or "không có"), "COMPLETED"
			end,
		})

		---------------------------------------------------------- DASHBOARD
		D.t0 = os.clock()
		D.s0 = snapshot()
		function D.Perf()
			local s1, el = snapshot(), math.max((os.clock() - D.t0) / 3600, 0.0003)
			return ("Phiên %s | Beli %+d (%d/giờ) | Level %+d | Fragments %+d"):format(fmtT(os.clock() - D.t0), s1.beli - D.s0.beli, math.floor((s1.beli - D.s0.beli) / el), s1.lvl - D.s0.lvl, s1.frag - D.s0.frag)
		end
		function D.Uptime()
			local rows = {}
			for k, F in pairs(Library.Features) do
				local t = (F.total or 0) + ((F.Enabled and F.since) and (os.clock() - F.since) or 0)
				if t >= 1 then rows[#rows + 1] = { k, t, F.Enabled } end
			end
			table.sort(rows, function(a, b) return a[2] > b[2] end)
			if #rows == 0 then return "Chưa có chức năng nào chạy" end
			local out = {}
			for i = 1, math.min(#rows, 14) do out[#out + 1] = ("%s%s: %s"):format(rows[i][3] and "● " or "○ ", rows[i][1], fmtT(rows[i][2])) end
			return table.concat(out, "\n")
		end
		function D.Errors()
			local L = Library.ErrorLog or {}
			if #L == 0 then return "Chưa có lỗi nào trong phiên này" end
			local out = {}
			for i = math.max(1, #L - 9), #L do out[#out + 1] = L[i] end
			return table.concat(out, "\n")
		end
		function D.Materials()
			local m = invList()
			local rows = {}
			for _, e in ipairs(m.list) do if e.type:lower():find("material", 1, true) then rows[#rows + 1] = e end end
			table.sort(rows, function(a, b) return a.count > b.count end)
			if #rows == 0 then return m.ok and "Kho không có nguyên liệu (hoặc game không gắn Type=Material)" or "Không đọc được kho (getInventory)" end
			local out = {}
			for i = 1, math.min(#rows, 12) do out[#out + 1] = rows[i].name .. " x" .. rows[i].count end
			return table.concat(out, ", ")
		end
		function D.Mastery()
			local m0 = D.m0 or {}; D.m0 = m0
			local out = {}
			for _, t in ipairs(toolsOf()) do
				local m = mastery(t)
				if m then
					m0[t.Name] = m0[t.Name] or m
					out[#out + 1] = ("%s [%s]: %d (%+d phiên này)"):format(t.Name, t.ToolTip ~= "" and t.ToolTip or "?", m, m - m0[t.Name])
				end
			end
			if #out == 0 then return "Không đọc được Mastery (vật phẩm không có giá trị Level)" end
			return table.concat(out, "\n")
		end
		local STYLES = { "Superhuman", "Death Step", "Sharkman Karate", "Electric Claw", "Dragon Talon", "Godhuman", "Sanguine Art" }
		function D.Styles()
			local out, ok400 = {}, true
			for _, n in ipairs(STYLES) do
				local own, ms = hasItem(n:lower()), nil
				for _, t in ipairs(toolsOf()) do if t.Name:lower() == n:lower() then ms = mastery(t) end end
				if n ~= "Godhuman" and n ~= "Sanguine Art" and (not ms or ms < 400) then ok400 = false end
				out[#out + 1] = ("%s: %s%s"):format(n, own and "đã có" or "chưa có", ms and (" | Mastery " .. ms) or "")
			end
			out[#out + 1] = "Điều kiện Godhuman (theo trí nhớ): 5 võ đạt Mastery 400 → " .. (ok400 and "ĐẠT" or "CHƯA ĐẠT hoặc không đọc được")
			return table.concat(out, "\n")
		end
		function D.Fruit()
			local out = { "Đang ăn: " .. tostring(dataVal("DevilFruit") or "không có / không đọc được") }
			local bag, stored = {}, {}
			for _, t in ipairs(toolsOf()) do if t.ToolTip == "Blox Fruit" then bag[#bag + 1] = t.Name .. (mastery(t) and (" (M" .. mastery(t) .. ")") or "") end end
			for _, e in ipairs(invList().list) do if e.type:lower():find("fruit", 1, true) then stored[#stored + 1] = e.name end end
			out[#out + 1] = "Trong túi: " .. (#bag > 0 and table.concat(bag, ", ") or "không")
			out[#out + 1] = "Trong kho: " .. (#stored > 0 and table.concat(stored, ", ") or "không có / không đọc được")
			out[#out + 1] = ("Thức tỉnh: đã gọi %s lần có thay đổi | phản hồi Awakener gần nhất: xem Diagnose"):format(pget("Awakenings", "0"))
			return table.concat(out, "\n")
		end
		function D.Race()
			local data = LP:FindFirstChild("Data")
			local rv = data and data:FindFirstChild("Race")
			local kids = {}
			if rv then for _, c in ipairs(rv:GetChildren()) do kids[#kids + 1] = c.Name end end
			local c = char()
			local en, tr = c and c:FindFirstChild("RaceEnergy"), c and c:FindFirstChild("RaceTransformed")
			return table.concat({
				("Tộc: %s | V2 (Evolved): %s | Data.Race có: [%s]"):format(tostring(dataVal("Race")), (rv and rv:FindFirstChild("Evolved")) and "CÓ" or "chưa/không đọc được", table.concat(kids, ",")),
				"V3: game không có cờ V3 đọc được - dựa vào phản hồi server cuối: " .. pget("V3_last", "chưa kiểm tra"),
				("V4: RaceEnergy %s | đang bật: %s | tiến trình server cuối: %s"):format(en and (math.floor(en.Value * 100) .. "%") or "không có (chưa mở V4?)", tr and tostring(tr.Value) or "?", pget("V4_last", "chưa kiểm tra")),
				("V4 lần bật gần nhất: %s | thời lượng đo được: %ss"):format(pget("V4_lastOn", "-"), pget("V4_lastDur", "?")),
				("Gear đã chọn: thường=%s draco=%s"):format(pget("Gear_normal", "-"), pget("Gear_draco", "-")),
				("Trăng tròn: %s | Ghoul/Cyborg hoàn tất: %s"):format("xem Auto Race V4", pget("Race_done", "chưa")),
				Library.KenReport and Library.KenReport() or "Ken: —",
			}, "\n")
		end
		do
			local was, t0
			loop("V4Duration", 1, function()
				local c = char()
				local tr = c and c:FindFirstChild("RaceTransformed")
				local on = tr and tr.Value == true
				if on and not was then t0 = os.clock(); pset("V4_lastOn", os.date("%H:%M:%S")) end
				if was and not on and t0 then pset("V4_lastDur", math.floor(os.clock() - t0)) end
				was = on
			end)
		end

		---------------------------------------------------------- BOSS: bảng điều kiện + hồi sinh
		local BOSSES = {
			{ "AutoFarmTyrant", "Tyrant of the Skies", { "Tyrant of the Skies" }, 3, nil, "chưa có dữ liệu điều kiện triệu hồi" },
			{ "AutoFarmCakePrince", "Cake Prince / Dough King", { "Cake Prince", "Dough King" }, 3, "sweet chalice", "Cake Prince: ~500 quái Cake Land + CakePrinceSpawner; Dough King: Sweet Chalice" },
			{ "AutoRipIndra", "Rip Indra", { "rip_indra True Form", "rip_indra" }, 3, nil, "chưa có dữ liệu triệu hồi (dùng 'Gán Remote')" },
			{ "AutoEliteHunter", "Elite (Deandre/Diablo/Urban)", { "Deandre", "Diablo", "Urban" }, 3, nil, "xin nhiệm vụ qua EliteHunter; mỗi người chơi spawn riêng" },
			{ "AutoFarmDarkbeard", "Darkbeard", { "Darkbeard" }, 2, "fist of darkness", "cần Fist of Darkness đặt vào bệ" },
			{ "AutoFarmSoulReaper", "Soul Reaper", { "Soul Reaper" }, 3, "hallow essence", "cần Hallow Essence tại Haunted Castle" },
			{ "AutoFarmLawBoss", "Order (Law)", { "Order" }, 2, "microchip", "mua Chip Law rồi triệu hồi" },
			{ "AutoFarmSeaEvent", "Terror Shark", { "Terrorshark", "Terror Shark" }, 3, nil, "sự kiện biển, xuất hiện ngẫu nhiên" },
			{ "AutoFarmCursedCaptain", "Cursed Captain", { "Cursed Captain" }, 2, nil, "xuất hiện trên Tàu Nguyền Rủa (Biển 2)" },
			{ "FarmAwakenedLoop", "Boss Thức Tỉnh", { "Awakened Ice Admiral" }, nil, nil, "xuất hiện tự nhiên" },
		}
		Library.BossList = BOSSES
		do
			local seen = {}
			loop("BossWatch", 3, function()
				for _, b in ipairs(BOSSES) do
					local e = findEnemyNamed(b[3])
					if e and not seen[b[1]] then
						seen[b[1]] = true
						pset("LastSeen_" .. b[1], os.time())
						local lk = tonumber(pget("LastKill_" .. b[1], ""))
						if lk and pget("LastKillJob_" .. b[1], "") == game.JobId and os.time() - lk < 3600 then pset("Respawn_" .. b[1], os.time() - lk) end
					elseif not e then seen[b[1]] = nil end
				end
			end)
		end
		function D.Boss()
			local out = {}
			for _, b in ipairs(BOSSES) do
				local seaOk = b[4] == nil and "?" or ((SEA == b[4]) and "đúng Biển" or ("cần Biển " .. b[4]))
				local item = b[5] and (hasItem(b[5]) and "có vật phẩm" or "THIẾU " .. b[5]) or "không cần/không rõ"
				local here = findEnemyNamed(b[3]) and "ĐANG CÓ" or "không có"
				local lk = tonumber(pget("LastKill_" .. b[1], ""))
				out[#out + 1] = ("%s | %s | %s | server: %s | hạ %s | người khác hạ %s | hồi sinh đo được: %ss | hop %s | hạ gần nhất: %s | %s"):format(
					b[2], seaOk, item, here, pget("Defeated_" .. b[1], "0"), pget("KilledByOthers_" .. b[1], "0"), pget("Respawn_" .. b[1], "?"), pget("Hops_" .. b[1], "0"), lk and (fmtT(os.time() - lk) .. " trước") or "chưa", b[6])
			end
			local g = Library.HopGuard
			out[#out + 1] = ("Chống đổi server liên tục: tối đa 6 lần/10 phút, cách nhau ≥25s | đã đổi gần đây: %d%s"):format(g and #g.times or 0, (g and g.blocked) and " | ĐANG CHẶN" or "")
			return table.concat(out, "\n")
		end

		---------------------------------------------------------- RAID MANAGER (báo cáo)
		function D.Raid()
			local RM = Library.Raid
			if not RM then return "Chưa khởi tạo" end
			local ok, timer = pcall(function() local x = LP.PlayerGui.Main.Timer; return x.Visible and x.Text or nil end)
			local isl = {}
			for n, c in pairs(RM.islandKills or {}) do isl[#isl + 1] = ("đảo %d: %d"):format(n, c) end
			table.sort(isl)
			local near = {}
			local r = hrp()
			for _, p in ipairs(Players:GetPlayers()) do
				local pr = p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if pr and r and (pr.Position - r.Position).Magnitude < 500 then near[#near + 1] = ("%s (%dm)"):format(p.Name, (pr.Position - r.Position).Magnitude) end
			end
			return table.concat({
				("Bước: %s (%ds) | đảo hiện tại: %s | thử lại: %d | lỗi mua chip: %d"):format(RM.state, math.floor(os.clock() - RM.since), tostring(RM.idx), RM.retries, RM.buyFails),
				("Điều kiện mở Raid: Biển>=2: %s | có chip: %s | Raid đang chạy: %s | Fragments: %s"):format(tostring(SEA >= 2), tostring(findChip() ~= nil), tostring(raidActive()), tostring(dataVal("Fragments") or "?")),
				("Timer game: %s | quái hạ trong raid: %d (%s)"):format(tostring(ok and timer or "không có"), RM.kills or 0, #isl > 0 and table.concat(isl, ", ") or "chưa có"),
				("Đã mua chip %s | bắt đầu %s | hoàn thành %s | thức tỉnh có thay đổi %s"):format(pget("ChipsBought", "0"), pget("RaidsStarted", "0"), pget("RaidsDone", "0"), pget("Awakenings", "0")),
				"Thưởng raid gần nhất: " .. tostring(RM.lastReward or "chưa có"),
				"Thành viên gần (<500m): " .. (#near > 0 and table.concat(near, ", ") or "không có"),
			}, "\n")
		end

		---------------------------------------------------------- SEA EVENT MANAGER: bảng phân loại + dòng thời gian
		local TL = {}
		local function tlog(msg) TL[#TL + 1] = os.date("%H:%M:%S") .. " " .. msg; if #TL > 30 then table.remove(TL, 1) end; Library.EventManager.Log("SeaEvent", msg) end
		do
			local prev, myBoat, lastState = {}, nil, nil
			loop("SeaTimeline", 2, function()
				local LV = Library.Levi
				if not (LV and Library.Flags.SeaEventWatch) then prev = {}; return end
				local cur = LV.Events()
				for o, e in pairs(cur) do
					if not prev[o] then
						tlog("XUẤT HIỆN " .. e.kind .. " (" .. o.Name .. ")")
						cur[o].snap = snapshot()
					else cur[o].snap = prev[o].snap end
					local h = o:FindFirstChildOfClass("Humanoid")
					cur[o].hp = h and math.floor(100 * h.Health / math.max(h.MaxHealth, 1)) or nil
				end
				for o, e in pairs(prev) do
					if not cur[o] then
						local d = e.snap and delta(e.snap, snapshot()) or {}
						if Library.Flags.EventNotify then Library:Notify("Sea Event", e.kind .. " đã kết thúc", 4) end
						tlog(("BIẾN MẤT %s (HP cuối %s%%) | thay đổi: %s"):format(e.kind, tostring(e.hp or "?"), #d > 0 and table.concat(d, ", ") or "không đo được phần thưởng"))
					end
				end
				prev = cur
				D.SeaCur = cur
				local mb = LV.MyBoat()
				if mb then myBoat = mb.inst
				elseif myBoat and not myBoat:IsDescendantOf(workspace) then
					tlog("THUYỀN CỦA BẠN ĐÃ BIẾN MẤT/BỊ PHÁ HUỶ"); Library:Notify("Sea Event", "Thuyền của bạn đã biến mất", 5); myBoat = nil
				end
				local st = LV.T and LV.T.state
				if st and st ~= lastState then lastState = st; pset("Levi_last", st .. "@" .. os.date("%H:%M:%S")); tlog("Leviathan tracker: " .. st) end
			end)
		end
		function D.SeaTable()
			local LV = Library.Levi
			if not LV then return "Chưa khởi tạo" end
			local r, out = hrp(), {}
			for o, e in pairs(D.SeaCur or {}) do
				out[#out + 1] = ("%s | %s | HP %s | cách %sm"):format(e.kind, o.Name, e.hp and (e.hp .. "%") or "?", r and math.floor((r.Position - e.pos).Magnitude) or "?")
			end
			table.sort(out)
			local T = LV.T
			local pct = (Library.Flags.DamagePerPhase or 50)
			local phase = (T and T.state == "ACTIVE" and T.max > 1) and (math.floor((1 - T.last / T.max) * 100 / math.max(pct, 1)) + 1) or nil
			local fr = false
			local m = mapFolder()
			if m then for _, c in ipairs(m:GetChildren()) do if c.Name:lower():find("frozen", 1, true) or c.Name:lower():find("tiki", 1, true) then fr = true break end end end
			out[#out + 1] = ("Leviathan: %s | giai đoạn hiện tại: %s | Frozen/Tiki trong map: %s | phiên trước: %s"):format(T and T.state or "?", phase and tostring(phase) or "—", tostring(fr), pget("Levi_last", "chưa có"))
			out[#out + 1] = ("Đã hạ Leviathan: %s | mất dấu: %s | tim nhận: %s | tim giao: %s"):format(pget("LeviathanKills", "0"), pget("LeviathanLost", "0"), pget("HeartsObtained", "0"), pget("HeartsDelivered", "0"))
			if #out == 1 then table.insert(out, 1, "Không có mục tiêu sự kiện biển trong server (bật 'Theo Dõi Sea Event')") end
			return table.concat(out, "\n")
		end
		function D.SeaTimeline()
			if #TL == 0 then return "Chưa ghi nhận sự kiện (bật Theo Dõi Sea Event)" end
			local out = {}
			for i = math.max(1, #TL - 9), #TL do out[#out + 1] = TL[i] end
			return table.concat(out, "\n")
		end

		---------------------------------------------------------- PREHISTORIC (theo dõi)
		local Pre = { seen = false, bones = 0, eggs = 0, volcano = 0, active = false, at = -100 }
		loop("PrehistoricWatch", 2, function()
			local m = mapFolder()
			local isl = m and m:FindFirstChild("PrehistoricIsland")
			if isl then
				if Pre.isl ~= isl then Pre.isl = isl; Pre.at = -100; if Pre.seen then Library.EventManager.Log("Prehistoric", "Đảo mới thay đảo cũ - đã đặt lại bộ nhớ đệm") end end
				if not Pre.seen then Pre.seen = true; Pre.since = os.time(); Library:Notify("Tiền Sử", "Đảo Tiền Sử xuất hiện", 4); Library.EventManager.Log("Prehistoric", "Đảo xuất hiện") end
				if os.clock() - Pre.at > 6 then
					Pre.at, Pre.bones, Pre.eggs, Pre.volcano, Pre.active = os.clock(), 0, 0, 0, false
					for _, d in ipairs(isl:GetDescendants()) do
						local n = d.Name:lower()
						if (d:IsA("ProximityPrompt") or d:IsA("ClickDetector")) and d.Parent then
							local pn = d.Parent.Name:lower()
							if pn:find("bone", 1, true) then Pre.bones = Pre.bones + 1 elseif pn:find("egg", 1, true) then Pre.eggs = Pre.eggs + 1 end
						elseif n:find("volcano", 1, true) or n:find("lava", 1, true) then
							Pre.volcano = Pre.volcano + 1
						elseif d:IsA("ParticleEmitter") and d.Enabled and d:FindFirstAncestorWhichIsA("Model") and d:FindFirstAncestorWhichIsA("Model").Name:lower():find("volcano", 1, true) then
							Pre.active = true
						end
					end
				end
			elseif Pre.seen then
				Pre.seen, Pre.isl = false, nil; Library.EventManager.Log("Prehistoric", "Sự kiện kết thúc (đã nhặt xương: " .. pget("Collected_bone", "0") .. ")"); pset("Pre_lastEnd", os.date("%H:%M:%S"))
				Library:Notify("Tiền Sử", "Sự kiện Đảo Tiền Sử đã kết thúc (đã nhặt xương: " .. pget("Collected_bone", "0") .. ")", 5)
			end
		end)
		function D.Pre()
			return table.concat({
				("Đảo: %s%s | kết thúc lần trước: %s"):format(Pre.seen and "ĐANG CÓ" or "chưa có", Pre.seen and (" (" .. fmtT(os.time() - Pre.since) .. ")") or "", pget("Pre_lastEnd", "chưa")),
				("Còn trên đảo: xương %d | trứng %d | bộ phận núi lửa/dung nham %d | hiệu ứng phun (suy đoán từ ParticleEmitter): %s"):format(Pre.bones, Pre.eggs, Pre.volcano, tostring(Pre.active)),
				("Đã nhặt: xương %s | Volcanic Magnet: %s | chu kỳ hoàn tất: %s | bước lưu: %s"):format(pget("Collected_bone", "0"), hasItem("volcanic magnet") and "ĐÃ CÓ" or "chưa", pget("PrehistoricCycles", "0"), pget("Prehistoric_step", "BONES")),
			}, "\n")
		end

		---------------------------------------------------------- ESP health
		function D.ESP()
			local E = Library.ESP
			if not E then return "—" end
			local n, orphan = 0, 0
			for o, b in pairs(E.tags) do n = n + 1; if not (b.Adornee and b.Adornee.Parent) then orphan = orphan + 1 end end
			local rows = {}
			for k in pairs(E.cats) do local F = Library.Features[k]; if F and Library.Flags[k] then rows[#rows + 1] = k:gsub("ESP_", "") .. ": " .. tostring(F.Status) end end
			table.sort(rows)
			return ("Nhãn đang giữ: %d (mồ côi: %d) | giới hạn mỗi loại: %s | chu kỳ cập nhật 0.5s\n%s"):format(n, orphan, tostring(Library.Flags.ESPMax or 60), #rows > 0 and table.concat(rows, "\n") or "Chưa bật loại ESP nào")
		end

		---------------------------------------------------------- PROGRESS MANAGER (tổng hợp)
		function D.Progress()
			local defeated, others = 0, 0
			for k, v in pairs(Library.Progress.data) do
				if k:find("^Defeated_") then defeated = defeated + (tonumber(v) or 0) end
				if k:find("^KilledByOthers_") then others = others + (tonumber(v) or 0) end
			end
			local kv, kn = nil, nil
			if Library.KenValue then kv, kn = Library.KenValue() end
			return table.concat({
				("Tộc %s | V4: %s | Gear: %s/%s"):format(tostring(dataVal("Race")), (char() and char():FindFirstChild("RaceEnergy")) and "đã mở" or "chưa/không đọc được", pget("Gear_normal", "-"), pget("Gear_draco", "-")),
				("Ken: %s"):format(kv and (kn .. " = " .. kv) or "không đọc được (tên trường chưa xác định - xem Diagnose > Data)"),
				("Boss đã hạ (xác nhận): %d | chết khi bạn không ở gần: %d"):format(defeated, others),
				("Quest: farm hoàn thành %d | Dojo xong %s | Dragon Hunter xong %s | Elite progress %s"):format(S.questsDone, pget("AutoDojoQuest_done", "0"), pget("AutoDragonHunter_done", "0"), pget("Elite_progress", "?")),
				("Raid hoàn thành %s | Leviathan hạ %s | Cá câu %s | Rương nhặt %s | Trái đã cất %s"):format(pget("RaidsDone", "0"), pget("LeviathanKills", "0"), pget("FishCaught", "0"), pget("ChestsOpened", "0"), pget("FruitsStored", "0")),
				("Dojo: bước '%s' | Prehistoric: bước '%s' | Haki màu mua: %s"):format(pget("AutoDojoQuest_step", "-"), pget("Prehistoric_step", "-"), pget("HakiColorBuys", "0")),
			}, "\n")
		end
		for _, k in ipairs({ "Farm", "Perf", "Uptime", "Errors", "Materials", "Mastery", "Styles", "Fruit", "Race", "Boss", "Raid", "SeaTable", "SeaTimeline", "Pre", "ESP", "Progress" }) do D[k] = safe(D[k]) end
	end)()

	-- ===== MODULE E (v1.2): EVENT MANAGER + TRACKER SỰ KIỆN + CÂU CÁ CÓ XÁC MINH =====
	-- Nhận diện sự kiện bằng TÊN đối tượng trong map/kho/GUI (suy đoán có kiểm tra). Không thấy dữ liệu thì báo WAITING/UNKNOWN, không bịa số.
	;(function()
		local U = Library.U
		local TM, pget, pset, pcount, hasItem, snapshot, delta, inv, show = Library.TM, U.pget, U.pset, U.pcount, U.hasItem, U.snapshot, U.delta, U.inv, U.show
		local invList, toolsOf, countItem, mastery, interact, learned, runLearned = U.invList, U.toolsOf, U.countItem, U.mastery, U.interact, U.learned, U.runLearned
		local Stats = game:GetService("Stats")
		local findInst = U.findInst
		local VIM = game:GetService("VirtualInputManager")
		local E = {}
		Library.Reports = E
		local function fmtT(s) s = math.max(math.floor(s), 0); return ("%dp%02ds"):format(s // 60, s % 60) end
		local function nameMatch(n, pats) n = tostring(n):lower(); for _, p in ipairs(pats) do if n:find(p, 1, true) then return true end end return false end
		local function visibleChain(d)
			local a = d
			while a do
				if a:IsA("GuiObject") and not a.Visible then return false end
				if a:IsA("ScreenGui") and not a.Enabled then return false end
				a = a.Parent
			end
			return true
		end

		---------------------------------------------------------- EVENT MANAGER
		local EM = {
			CurrentEvent = "None", EventActive = false, LastUpdate = 0, Progress = {}, History = {}, Errors = {},
			State = { DETECTING = "Đang nhận diện", ACTIVE = "Đang diễn ra", WAITING = "Đang chờ", COMPLETED = "Hoàn thành", EXPIRED = "Đã kết thúc", UNKNOWN = "Chưa xác minh" },
			Detectors = {}, ByName = {}, BootLog = {},
		}
		Library.EventManager = EM
		do -- nạp lịch sử đã lưu
			local saved = pget("EventHistory", "")
			for line in saved:gmatch("[^¦]+") do EM.History[#EM.History + 1] = line end
		end
		local function persistHistory()
			local from = math.max(1, #EM.History - 24)
			pset("EventHistory", table.concat(EM.History, "¦", from, #EM.History))
		end
		function EM.Log(cat, msg)
			EM.History[#EM.History + 1] = ("%s [%s] %s"):format(os.date("%H:%M:%S"), cat, tostring(msg):gsub("¦", "|"))
			if #EM.History > 80 then table.remove(EM.History, 1) end
			persistHistory()
		end
		function EM.Err(src, msg)
			EM.Errors[#EM.Errors + 1] = ("%s [%s] %s"):format(os.date("%H:%M:%S"), src, tostring(msg):sub(1, 140))
			if #EM.Errors > 30 then table.remove(EM.Errors, 1) end
			Library.LogErr("EM:" .. src, msg)
		end
		function EM.Register(name, def)
			local d = { name = name, def = def, state = "DETECTING", since = os.time(), last = -100, info = "" }
			EM.Detectors[#EM.Detectors + 1] = d
			EM.ByName[name] = d
		end
		local function avgDur(name)
			local s = pget("EvDur_" .. name, "")
			local a, n = s:match("^(%d+):(%d+)$")
			return a and tonumber(a) or nil, n and tonumber(n) or 0
		end
		local function tickEM()
			local act
			for _, d in ipairs(EM.Detectors) do
				if os.clock() - d.last >= (d.def.interval or 3) then
					d.last = os.clock()
					local ok, st, info = pcall(d.def.run)
					if not ok then EM.Err(d.name, st); st, info = "UNKNOWN", "lỗi đọc dữ liệu" end
					info = info or ""
					if d.state == "ACTIVE" and st ~= "ACTIVE" then st = "EXPIRED" end
					if d.state == "EXPIRED" and st == "WAITING" then st = "EXPIRED" end
					EM.Progress[d.name] = info
					d.info = info
					if st ~= d.state then
						if d.state == "ACTIVE" then
							local dur = os.time() - d.since
							local a, n = avgDur(d.name)
							pset("EvDur_" .. d.name, math.floor(((a or dur) * n + dur) / (n + 1)) .. ":" .. (n + 1))
							info = info .. " | kéo dài " .. fmtT(dur)
						end
						d.state, d.since = st, os.time()
						EM.Log(d.name, EM.State[st] .. (info ~= "" and (" - " .. info) or ""))
						if Library.Flags.EventNotify and (st == "ACTIVE" or st == "EXPIRED" or st == "COMPLETED") then Library:Notify("Sự kiện: " .. d.name, EM.State[st] .. (info ~= "" and (" - " .. info) or ""), 4) end
					end
				end
				if d.state == "ACTIVE" and not act then act = d.name end
			end
			EM.CurrentEvent, EM.EventActive, EM.LastUpdate = act or "None", act ~= nil, os.time()
		end
		loop("EventManager", 1, tickEM)

		---------------------------------------------------------- QUY TRÌNH KHỞI ĐỘNG
		function EM.Boot()
			local L = EM.BootLog
			local function step(n, msg) L[#L + 1] = ("%d. %s"):format(n, msg) end
			local ver = tostring(game.PlaceVersion)
			local prevV, prevP = pget("Place_version", nil), pget("Place_id", nil)
			local lastSea = tonumber(pget("Last_sea", "0")) or 0
			if lastSea ~= 0 and lastSea ~= SEA then
				EM.Log("Session", ("Đổi Biển: %d -> %d (đã đặt lại dấu vết Leviathan/Sea Event)"):format(lastSea, SEA))
				pset("Levi_last", "reset@sea")
			end
			pset("Last_sea", SEA)
			if pget("Levi_last", ""):find("ACTIVE", 1, true) then EM.Log("Session", "Phiên trước dừng khi Leviathan đang ACTIVE (" .. pget("Levi_last", "") .. ") - có thể mất kết nối hoặc chuyển server") end
			for _, k in ipairs({ "AutoDojoQuest", "AutoDragonHunter" }) do
				if pget(k .. "_running", "0") == "1" then EM.Log("Session", ("Phiên trước dừng giữa chừng: %s ở bước %s (bật Dojo Resume để tiếp tục)"):format(k, pget(k .. "_step", "?"))) end
			end
			step(1, ("Place %s | phiên bản game %s | Biển %d"):format(game.PlaceId, ver, SEA))
			if prevV and prevV ~= ver then
				EM.Log("Update", ("Game đã cập nhật: phiên bản %s -> %s"):format(prevV, ver))
				Library:Notify("Update Checker", "Game đã cập nhật (" .. prevV .. " -> " .. ver .. ") - có thể một số remote/tên đối tượng đã đổi", 7)
				step(1, "PHÁT HIỆN CẬP NHẬT GAME so với lần chạy trước")
			end
			pset("Place_version", ver); pset("Place_id", game.PlaceId)
			if (pget("Hub_version", "") ~= Library.Version) then EM.Log("Update", "Hub: " .. pget("Hub_version", "(mới cài)") .. " -> " .. Library.Version); pset("Hub_version", Library.Version) end
			step(2, ("Nhận diện nội dung: %d bộ nhận diện sự kiện"):format(#EM.Detectors))
			step(3, "Phân loại: Christmas, Krampus, Sea Lair, Chef, Prehistoric, Sea Event, Leviathan, Raid, Boss")
			step(4, "Kiểm tra điều kiện/dữ liệu: chạy theo chu kỳ 3-5 giây, lỗi đọc ghi vào Error Dashboard")
			step(5, "Bảng trạng thái cập nhật mỗi giây (EventManager)")
			step(6, ("Lịch sử lưu vào Progress.txt (%d dòng đã nạp)"):format(#EM.History))
			step(7, "Thông báo khi sự kiện bắt đầu/kết thúc (công tắc Event Notification)")
		end

		---------------------------------------------------------- TIỆN ÍCH QUÉT
		local scanCache = {}
		local SKIP = { Enemies = true, Characters = true, Boats = true, NPCs = true, SeaBeasts = true }
		local function shallow(pats, key)
			local c = scanCache[key]
			if c and os.clock() - c.at < 3 then
				local keep = {}
				for _, o in ipairs(c.list) do if o.Parent and o:IsDescendantOf(workspace) then keep[#keep + 1] = o end end
				c.list = keep
				return keep
			end
			local list = {}
			local function visit(parent, depth)
				for _, ch in ipairs(parent:GetChildren()) do
					if not SKIP[ch.Name] and (ch:IsA("Model") or ch:IsA("BasePart") or ch:IsA("Folder")) then
						if nameMatch(ch.Name, pats) then list[#list + 1] = ch end
						if depth < 2 and (ch:IsA("Folder") or ch:IsA("Model")) and not ch:IsA("Humanoid") then visit(ch, depth + 1) end
					end
				end
			end
			for _, root in ipairs({ workspace, mapFolder(), workspace:FindFirstChild("_WorldOrigin") }) do
				if root then visit(root, root == workspace and 1 or 0) end
			end
			scanCache[key] = { at = os.clock(), list = list }
			return list
		end
		Library.Shallow = shallow
		local function posOf(o) local pv = pivotOf(o); return pv and pv.Position end
		local function nearest(list)
			local r, best, bd = hrp(), nil, math.huge
			for _, o in ipairs(list) do
				local p = posOf(o)
				if p and r then local d = (p - r.Position).Magnitude; if d < bd then best, bd = o, d end end
			end
			return best, bd ~= math.huge and math.floor(bd) or nil
		end
		local function countMatch(pats)
			local m, n = invList(), 0
			for name, c in pairs(m.byName) do if nameMatch(name, pats) then n = n + c end end
			for _, t in ipairs(toolsOf()) do if nameMatch(t.Name, pats) and not m.byName[t.Name:lower()] then n = n + 1 end end
			return n
		end
		local function dataCounter(pats)
			local d = LP:FindFirstChild("Data")
			for _, holder in ipairs({ d, LP }) do
				if holder then
					for _, ch in ipairs(holder:GetChildren()) do
						if (ch:IsA("IntValue") or ch:IsA("NumberValue")) and nameMatch(ch.Name, pats) then return ch.Value, ch.Name end
					end
					for n, v in pairs(holder:GetAttributes()) do if type(v) == "number" and nameMatch(n, pats) then return v, n end end
				end
			end
		end
		local function fruitCount()
			local n = 0
			for _, t in ipairs(toolsOf()) do if t.ToolTip == "Blox Fruit" then n = n + 1 end end
			for _, e in ipairs(invList().list) do if e.type:lower():find("fruit", 1, true) then n = n + e.count end end
			return n
		end

		---------------------------------------------------------- BỘ NHẬN DIỆN SỰ KIỆN
		local XMAS = { "northpole", "north pole", "christmas", "xmas" }
		EM.Register("Christmas", { interval = 5, run = function()
			local f = shallow(XMAS, "xmas")
			if #f > 0 then
				local _, d = nearest(f)
				return "ACTIVE", ("%d đối tượng North Pole/Christmas, gần nhất %sm | đồ sự kiện trong kho: %d"):format(#f, tostring(d or "?"), countMatch({ "candy", "gift", "present", "ornament" })) end
			return "WAITING", "chưa thấy North Pole/Christmas trong map"
		end })
		EM.Register("Krampus", { interval = 3, run = function()
			local e = findEnemyNamed({ "Krampus" })
			if not e then return "WAITING", "chưa thấy Krampus" end
			local h = e:FindFirstChildOfClass("Humanoid")
			return "ACTIVE", ("HP %s%%"):format(h and math.floor(100 * h.Health / math.max(h.MaxHealth, 1)) or "?")
		end })
		EM.Register("SeaLair", { interval = 5, run = function()
			local f = shallow({ "lair" }, "lair")
			if #f == 0 then return "WAITING", "chưa thấy Sea Lair" end
			local o, d = nearest(f)
			return "ACTIVE", ("%d lair, gần nhất '%s' cách %sm"):format(#f, o and o.Name or "?", tostring(d or "?"))
		end })
		EM.Register("Chef", { interval = 6, run = function()
			local n = findInst({ "chef", "cook" }, { npcFolder() })
			local v, vn = dataCounter({ "chef", "cook" })
			if n or v then return "ACTIVE", ("NPC: %s | Data: %s"):format(n and n.Name or "không", v and (vn .. "=" .. v) or "không có") end
			return "WAITING", "chưa thấy NPC/dữ liệu Chef"
		end })
		EM.Register("Prehistoric", { interval = 4, run = function()
			local m = mapFolder()
			if m and m:FindFirstChild("PrehistoricIsland") then return "ACTIVE", "Đảo Tiền Sử có trong map" end
			return "WAITING", "chưa có đảo"
		end })
		EM.Register("SeaEvent", { interval = 3, run = function()
			local LV = Library.Levi
			if not LV then return "UNKNOWN", "chưa khởi tạo" end
			local _, n = LV.Events()
			if n > 0 then return "ACTIVE", LV.EventSummary or (n .. " mục tiêu") end
			return "WAITING", "không có sự kiện biển"
		end })
		EM.Register("Raid", { interval = 2, run = function()
			if raidActive() then return "ACTIVE", "Raid đang diễn ra | bước: " .. tostring(Library.Raid and Library.Raid.state) end
			return "WAITING", "không có raid"
		end })

		---------------------------------------------------------- BOSS SPAWN TRACKER (lịch sử xuất hiện / biến mất + lý do)
		do
			local bs = {}
			loop("BossSpawnTracker", 3, function()
				if not hrp() then return end
				for _, b in ipairs(Library.BossList or {}) do
					local e = findEnemyNamed(b[3])
					local s = bs[b[1]]
					if e and not s then
						local p = posOf(e)
						bs[b[1]] = { at = os.time(), def = tonumber(pget("Defeated_" .. b[1], "0")) or 0, oth = tonumber(pget("KilledByOthers_" .. b[1], "0")) or 0, rw = tonumber(pget("Rewarded_" .. b[1], "0")) or 0 }
						EM.Log("Boss", ("%s XUẤT HIỆN %s"):format(b[2], p and ("(%d, %d, %d)"):format(p.X, p.Y, p.Z) or ""))
					elseif s and not e then
						local nd, no, nr = tonumber(pget("Defeated_" .. b[1], "0")) or 0, tonumber(pget("KilledByOthers_" .. b[1], "0")) or 0, tonumber(pget("Rewarded_" .. b[1], "0")) or 0
						local why = nd > s.def and (nr > s.rw and "BẠN HẠ + nhận thưởng (xác nhận)" or "BẠN HẠ nhưng không đo được thưởng") or (no > s.oth and "người khác hạ" or "biến mất không rõ lý do (despawn/rời server)")
						EM.Log("Boss", ("%s BIẾN MẤT sau %s: %s"):format(b[2], fmtT(os.time() - s.at), why))
						bs[b[1]] = nil
					end
				end
			end)
		end

		---------------------------------------------------------- SỰ KIỆN GIÁNG SINH: nhặt quà/candy + nhận trái miễn phí
		local function collector(key, pats, itemPats, label, rootsFn)
			local nextScan, list = -100, {}
			Library:Feature(key, {
				interval = 1,
				step = function()
					local roots = rootsFn()
					if #roots == 0 then return "Không thấy khu vực sự kiện (" .. label .. ")", "WAITING" end
					if os.clock() >= nextScan then
						nextScan, list = os.clock() + 5, {}
						for _, root in ipairs(roots) do
							for _, d in ipairs(root:GetDescendants()) do
								if (d:IsA("ProximityPrompt") or d:IsA("ClickDetector")) and d.Parent and nameMatch(d.Parent.Name, pats) then list[#list + 1] = d end
							end
						end
					end
					local r, best, bd = hrp(), nil, math.huge
					for i = #list, 1, -1 do
						local d = list[i]
						local p = d.Parent
						if not (p and p:IsDescendantOf(workspace)) then table.remove(list, i)
						elseif p:IsA("BasePart") and (not d:IsA("ProximityPrompt") or d.Enabled) and r then
							local dd = (p.Position - r.Position).Magnitude
							if dd < bd then best, bd = d, dd end
						end
					end
					if not best then return "Không còn vật thể cần nhặt (" .. label .. ")", "WAITING" end
					local part = best.Parent
					if bd > 12 then flyWait(CFrame.new(part.Position + V3(0, 3, 0)), key, 60); return "Đang bay tới " .. part.Name, "RUNNING" end
					local before = countMatch(itemPats)
					if best:IsA("ClickDetector") then fireclickdetector(best) else fireproximityprompt(best) end
					task.wait(1.2)
					nextScan = -100
					local gone = (not best.Parent) or (best:IsA("ProximityPrompt") and not best.Enabled)
					local after = countMatch(itemPats)
					if after > before or gone then pcount("Collected_" .. key); EM.Log("Collect", label .. ": " .. part.Name); return ("Đã nhặt %s (%s)"):format(part.Name, after > before and ("kho " .. before .. "->" .. after) or "vật thể biến mất"), "VERIFYING" end
					return "Đã kích hoạt " .. part.Name .. " nhưng chưa xác nhận nhặt được", "UNVERIFIED"
				end,
				onStop = function() TM.releaseOwner(key) end,
			})
		end
		collector("AutoCollectChristmas", { "gift", "present", "candy" }, { "candy", "gift", "present" }, "quà/candy", function() return shallow(XMAS, "xmas") end)
		collector("AutoCollectRelics", { "relic", "shard", "chest" }, { "relic", "shard" }, "relic/shard", function() return shallow({ "lair" }, "lair") end)
		Library:Feature("AutoClaimFreeFruit", {
			interval = 5,
			step = function()
				local last = tonumber(pget("FreeFruit_last", "0")) or 0
				local real = Library.FreeFruitReal and Library.FreeFruitReal()
				local left = real ~= nil and real or (last + (Library.Flags.FreeFruitMinutes or 60) * 60 - os.time())
				if left > 0 then return "Lần nhận kế tiếp sau " .. fmtT(left) .. (real ~= nil and " (đọc từ giao diện game)" or " (ước theo chu kỳ bạn đặt - không thấy đồng hồ trong game)"), "WAITING" end
				local b = fruitCount()
				local ok, msg, st
				if learned("AutoClaimFreeFruit") then U.runLearned("AutoClaimFreeFruit"); ok, msg = true, "remote đã học"
				else ok, msg, st = interact({ "free fruit", "santa", "gacha" }, "AutoClaimFreeFruit") end
				if ok == nil then return msg, st end
				task.wait(1); local d = U.acceptDialog(); task.wait(2)
				if fruitCount() > b then pset("FreeFruit_last", os.time()); pcount("FreeFruits"); EM.Log("Christmas", "Nhận trái miễn phí (xác minh số trái tăng)"); return "Nhận được trái (số trái " .. b .. " -> " .. fruitCount() .. ")", "COMPLETED" end
				return tostring(msg) .. (d and (" | " .. d) or "") .. " - số trái không tăng (chưa xác nhận)", "UNVERIFIED"
			end,
			onStop = function() TM.releaseOwner("AutoClaimFreeFruit") end,
		})

		---------------------------------------------------------- ESP sự kiện (đăng ký vào ESP Manager)
		if Library.ESP and Library.ESP.Register then
			local function cat(key, pats, color, prefix)
				Library.ESP.Register(key, function(out)
					for _, o in ipairs(shallow(pats, key)) do
						local p = o:IsA("BasePart") and o or (o:IsA("Model") and (o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart", true)))
						if p then out[#out + 1] = { o, p, prefix .. o.Name, color } end
					end
				end)
			end
			cat("ESP_Gift", { "gift", "present", "candy" }, Color3.fromRGB(255, 120, 120), "Quà ")
			cat("ESP_Relic", { "relic", "shard", "lair" }, Color3.fromRGB(120, 255, 220), "Relic ")
			cat("ESP_Event", { "krampus", "northpole", "north pole", "christmas", "chef" }, Color3.fromRGB(255, 255, 120), "Sự kiện ")
		end

		---------------------------------------------------------- CÂU CÁ: CAST -> WAIT_BITE -> REEL -> VERIFY
		local function rodTool() for _, t in ipairs(toolsOf()) do if t.Name:lower():find("rod", 1, true) then return t end end end
		local function fishCount()
			local force = os.clock() - (Library._fishAt or -100) > 2
			if force then Library._fishAt = os.clock() end
			local m = invList(force)
			local n = m.byType["Fish"] or m.byType["fish"]
			if n then return n end
			n = 0
			for name, c in pairs(m.byName) do if name:find("fish", 1, true) and not name:find("tail", 1, true) and not name:find("head", 1, true) and not name:find("bait", 1, true) then n = n + c end end
			return n
		end
		local FS = { state = "CAST", at = os.clock(), casts = 0, bobbers = 0, mini = 0, catches = 0, misses = 0, noSignal = 0, base = 0, pre = {}, sawBob = false }
		Library.Fish = FS
		local BOB = { "bobber", "float", "lure", "fishinghook" }
		local function bobbers()
			local t = {}
			for _, o in ipairs(shallow(BOB, "bob")) do t[o] = true end
			local c = char()
			if c then for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") and nameMatch(d.Name, BOB) then t[d] = true end end end
			return t
		end
		local miniAt, miniVal = -100, false
		local function miniVisible()
			if os.clock() - miniAt < 1 then return miniVal end
			miniAt, miniVal = os.clock(), false
			local pg = LP:FindFirstChild("PlayerGui")
			if pg then
				for _, d in ipairs(pg:GetDescendants()) do
					if (d:IsA("Frame") or d:IsA("ImageLabel") or d:IsA("TextLabel")) and nameMatch(d.Name, { "fishing", "reel", "catch", "bite" }) and visibleChain(d) then miniVal = true break end
				end
			end
			return miniVal
		end
		Library:Feature("AutoFishing", {
			interval = 0.4,
			step = function()
				local rod = rodTool()
				if not rod then return "Chưa có cần câu trong túi/kho", "BLOCKED" end
				local h = hum()
				if h and rod.Parent ~= char() then h:EquipTool(rod); task.wait(0.4) end
				if rod.Parent ~= char() then return "Không trang bị được cần câu", "BLOCKED" end
				local st, el = FS.state, os.clock() - FS.at
				if st == "CAST" then
					FS.base, FS.pre, FS.sawBob = fishCount(), bobbers(), false
					pcall(function() rod:Activate() end)
					FS.casts = FS.casts + 1; FS.state, FS.at = "WAIT_BITE", os.clock()
					return "Đã quăng cần (lần " .. FS.casts .. ")", "RUNNING"
				elseif st == "WAIT_BITE" then
					if not FS.sawBob then for o in pairs(bobbers()) do if not FS.pre[o] then FS.sawBob = true; FS.bobbers = FS.bobbers + 1 break end end end
					if miniVisible() then FS.mini = FS.mini + 1; FS.state, FS.at = "REEL", os.clock(); return "Có tín hiệu cá cắn (giao diện kéo cần hiện)", "RUNNING" end
					if fishCount() > FS.base then FS.state, FS.at = "VERIFY", os.clock(); return "Kho cá đã tăng - xác minh", "VERIFYING" end
					if el > 25 then
						FS.misses = FS.misses + 1; FS.noSignal = FS.noSignal + 1; FS.state = "CAST"
						if FS.noSignal >= 3 then return "3 lần quăng liên tiếp không có tín hiệu cá cắn - script không nhận ra cơ chế câu của game (xem Fish Collection)", "UNVERIFIED" end
						return "Hết 25 giây không có tín hiệu - quăng lại", "WAITING"
					end
					return ("Chờ cá cắn %ds | phao: %s"):format(math.floor(el), FS.sawBob and "thấy" or "không thấy"), "WAITING"
				elseif st == "REEL" then
					if miniVisible() and el < 20 then pcall(function() rod:Activate() end); return "Đang kéo cần", "RUNNING" end
					FS.state, FS.at = "VERIFY", os.clock()
					return "Giao diện kéo cần đã đóng - kiểm tra cá", "VERIFYING"
				end
				if fishCount() > FS.base then
					FS.catches, FS.noSignal, FS.state = FS.catches + 1, 0, "CAST"
					pcount("FishCaught")
					return "ĐÃ CÂU ĐƯỢC CÁ (xác minh kho tăng) - tổng " .. FS.catches, "COMPLETED"
				end
				if el > 6 then FS.misses = FS.misses + 1; FS.state = "CAST"; return "Không thấy cá mới trong kho sau khi kéo - tính là hụt", "UNVERIFIED" end
				return "Chờ cập nhật kho cá", "VERIFYING"
			end,
			onStop = function() FS.state, FS.at = "CAST", os.clock() end,
		})

		---------------------------------------------------------- GUARD: dừng đúng lúc
		loop("MaxLevelGuard", 5, function()
			if Library.Flags.AutoFarmLevel and not Library.Flags.FarmCustomMobs and (dataVal("Level") or 0) >= 2800 then
				Library:Set("AutoFarmLevel", false)
				Library:Notify("Farm Level", "Đã đạt Level tối đa 2800 - tự dừng", 5)
				EM.Log("Farm", "Tự dừng Auto Farm Level ở Level 2800")
			end
		end)
		connect(LP.CharacterAdded, function()
			local RM = Library.Raid
			if RM and RM.state ~= "IDLE" and raidActive() then RM.died = true; EM.Log("Raid", "Nhân vật chết/hồi sinh trong raid") end
		end)

		---------------------------------------------------------- BÁO CÁO
		local fps = 60
		connect(RunService.RenderStepped, function(dt) if dt > 0 then fps = fps * 0.95 + (1 / dt) * 0.05 end end)
		local function histOf(cat, n)
			local out = {}
			for _, l in ipairs(EM.History) do if not cat or l:find("[" .. cat .. "]", 1, true) then out[#out + 1] = l end end
			if #out == 0 then return "Chưa có lịch sử" end
			local from = math.max(1, #out - (n or 10) + 1)
			return table.concat(out, "\n", from, #out)
		end
		function E.UpdateChecker()
			return ("Place %s | phiên bản game: %s | lần chạy trước: %s\nHub: %s | lịch sử cập nhật:\n%s"):format(game.PlaceId, tostring(game.PlaceVersion), pget("Place_version", "?"), Library.Version, histOf("Update", 4))
		end
		function E.ServerInfo()
			local ping = "?"
			pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) .. "ms" end)
			return ("Players %d/%d | Biển %d | Ping %s | FPS %d | Tuổi server %s | Server riêng: %s | JobId %s"):format(#Players:GetPlayers(), Players.MaxPlayers, SEA, ping, math.floor(fps), fmtT(workspace.DistributedGameTime), tostring(game.PrivateServerId ~= ""), game.JobId:sub(1, 8))
		end
		function E.EventTimer()
			local out = {}
			for _, d in ipairs(EM.Detectors) do
				if d.state == "ACTIVE" then
					local a = avgDur(d.name)
					out[#out + 1] = ("%s: đã diễn ra %s%s"):format(d.name, fmtT(os.time() - d.since), a and (" | ước còn " .. fmtT(a - (os.time() - d.since)) .. " (TB các lần trước)") or " | chưa đủ dữ liệu để ước thời gian")
				end
			end
			local ff = (tonumber(pget("FreeFruit_last", "0")) or 0) + (Library.Flags.FreeFruitMinutes or 60) * 60 - os.time()
			out[#out + 1] = "Trái miễn phí kế tiếp: " .. (tonumber(pget("FreeFruit_last", "0")) == 0 and "chưa nhận lần nào" or (ff > 0 and fmtT(ff) or "đã đến giờ"))
			return ("Sự kiện hiện tại: %s\n%s"):format(EM.CurrentEvent, table.concat(out, "\n"))
		end
		function E.Boot() return table.concat(EM.BootLog, "\n") end
		function E.EventTable()
			local out = {}
			for _, d in ipairs(EM.Detectors) do out[#out + 1] = ("%s: %s (%s) - %s"):format(d.name, EM.State[d.state] or d.state, fmtT(os.time() - d.since), d.info) end
			return table.concat(out, "\n")
		end
		function E.EventHistory() return histOf(nil, 12) end
		function E.Christmas()
			local d = EM.ByName.Christmas
			local k = EM.ByName.Krampus
			local f = shallow(XMAS, "xmas")
			local gifts = shallow({ "gift", "present" }, "gift")
			local cv, cn = dataCounter({ "candy" })
			local gacha = findInst({ "gacha", "winter" }, { npcFolder() })
			local _, gd = nearest(gacha and { gacha } or {})
			local last = tonumber(pget("FreeFruit_last", "0")) or 0
			local left = last + (Library.Flags.FreeFruitMinutes or 60) * 60 - os.time()
			return table.concat({
				"Event Status: " .. EM.State[d.state] .. " - " .. d.info,
				("North Pole Tracker: %d đối tượng"):format(#f),
				("Gift Delivery: còn %d vật thể quà trên map | script đã nhặt: %s | (tiến trình giao quà thật: game không cung cấp cho script)"):format(#gifts, pget("Collected_AutoCollectChristmas", "0")),
				("Candy Counter: %s | đồ sự kiện trong kho: %d"):format(cv and (cn .. " = " .. cv) or (countMatch({ "candy" }) .. " (đếm trong kho)"), countMatch({ "candy", "gift", "present", "ornament", "snow" })),
				"Krampus: " .. EM.State[k.state] .. " - " .. k.info,
				("Winter Gacha: NPC %s%s | chi phí/tỉ lệ: game không cung cấp cho script"):format(gacha and gacha.Name or "chưa thấy", gd and (" cách " .. gd .. "m") or ""),
				("Free Fruit Timer: %s | đã nhận %s lần"):format((function() local rs = Library.FreeFruitReal and Library.FreeFruitReal(); if rs then return fmtT(rs) .. " (ĐỌC TỪ GAME)" end return (last == 0 and "chưa nhận" or (left > 0 and fmtT(left) or "đã đến giờ")) .. " (ước theo chu kỳ bạn đặt)" end)(), pget("FreeFruits", "0")),
				("Kết thúc dự kiến: %s (theo thông tin cập nhật, không đọc từ game)"):format(os.date("%d/%m/%Y", Library.ChristmasEnd)),
			}, "\n")
		end
		function E.FruitRework()
			local out = { "(Thông tin đọc trực tiếp từ dữ liệu game; script không chứa mô tả rework chính thức)" }
			local eaten = tostring(dataVal("DevilFruit") or ""):lower()
			local inv0 = invList()
			for _, fname in ipairs({ "Dark", "Venom", "Dragon", "Northern Dragon" }) do
				local l = fname:lower()
				local where = {}
				if eaten:find(l, 1, true) then where[#where + 1] = "ĐANG ĂN" end
				local tool
				for _, t in ipairs(toolsOf()) do if t.Name:lower():find(l, 1, true) and t.ToolTip == "Blox Fruit" then tool = t; where[#where + 1] = "trong túi" end end
				for _, e in ipairs(inv0.list) do if e.name:lower():find(l, 1, true) and e.type:lower():find("fruit", 1, true) then where[#where + 1] = "trong kho" break end end
				local extra = {}
				if tool then
					if mastery(tool) then extra[#extra + 1] = "Mastery " .. mastery(tool) end
					for n, v in pairs(tool:GetAttributes()) do extra[#extra + 1] = n .. "=" .. tostring(v) end
				end
				out[#out + 1] = ("%s: %s%s"):format(fname, #where > 0 and table.concat(where, ", ") or "không sở hữu", #extra > 0 and (" | " .. table.concat(extra, ", ")) or "")
			end
			local owned = {}
			for _, t in ipairs(toolsOf()) do if t.ToolTip == "Blox Fruit" then owned[t.Name] = true end end
			for _, e in ipairs(inv0.list) do if e.type:lower():find("fruit", 1, true) then owned[e.name] = true end end
			local n = 0; for _ in pairs(owned) do n = n + 1 end
			out[#out + 1] = "Fruit Collection: " .. n .. " loại trái (túi + kho)"
			out[#out + 1] = "Fruit Progress: đang ăn " .. tostring(dataVal("DevilFruit") or "không có")
			return table.concat(out, "\n")
		end
		function E.SeaLair()
			local d = EM.ByName.SeaLair
			local f = shallow({ "lair" }, "lair")
			local o, dist = nearest(f)
			local near = 0
			if o then
				local p, folder = posOf(o), workspace:FindFirstChild("Enemies")
				if p and folder then for _, e in ipairs(folder:GetChildren()) do local ep = posOf(e); local h = e:FindFirstChildOfClass("Humanoid"); if ep and h and h.Health > 0 and (ep - p).Magnitude < 500 then near = near + 1 end end end
			end
			local sv, sn = dataCounter({ "shard" })
			return table.concat({
				"Sea Lair Detection: " .. EM.State[d.state] .. " - " .. d.info,
				("Lair Status: %s%s"):format(o and o.Name or "chưa thấy", dist and (" cách " .. dist .. "m") or ""),
				("Dungeon Progress: %d quái trong 500 studs quanh lair (game không báo tiến độ dungeon cho script)"):format(near),
				("Relic Collection: %d relic trong kho | script đã nhặt %s"):format(countMatch({ "relic" }), pget("Collected_AutoCollectRelics", "0")),
				("Fruit Shards: %s"):format(sv and (sn .. " = " .. sv) or (countMatch({ "fruit shard", "shard" }) .. " (đếm trong kho)")),
			}, "\n")
		end
		function E.Chef()
			local d = EM.ByName.Chef
			local att = {}
			local c = char()
			if c then for n, v in pairs(c:GetAttributes()) do if nameMatch(n, { "food", "buff", "cook", "chef" }) then att[#att + 1] = n .. "=" .. tostring(v) end end end
			local gui = {}
			local pg = LP:FindFirstChild("PlayerGui")
			if pg then for _, x in ipairs(pg:GetDescendants()) do if (x:IsA("Frame") or x:IsA("ScreenGui")) and nameMatch(x.Name, { "cook", "chef", "recipe" }) then gui[#gui + 1] = x.Name .. (x:IsA("Frame") and (visibleChain(x) and "(hiện)" or "(ẩn)") or "") if #gui >= 4 then break end end end end
			return table.concat({
				"Chef Status: " .. EM.State[d.state] .. " - " .. d.info,
				("Cooking Progress: %s"):format((dataCounter({ "cook", "chef" })) and tostring(dataCounter({ "cook", "chef" })) or "game không cung cấp số liệu nấu ăn cho script"),
				("Recipe Collection: %d công thức/nguyên liệu/món trong kho"):format(countMatch({ "recipe", "ingredient", "dish", "food" })),
				"Food Effect: " .. (#att > 0 and table.concat(att, ", ") or "không thấy hiệu ứng món ăn trên nhân vật"),
				"Giao diện liên quan: " .. (#gui > 0 and table.concat(gui, ", ") or "không thấy"),
			}, "\n")
		end
		function E.RaidHistory()
			local RM = Library.Raid
			local h = RM and RM.history or {}
			if #h == 0 then return "Chưa có raid nào hoàn tất trong phiên này (đã lưu: xong " .. pget("RaidsDone", "0") .. " | thất bại " .. pget("RaidsFailed", "0") .. ")" end
			local out = {}
			for i = math.max(1, #h - 7), #h do out[#out + 1] = ("%s | %s | %s | quái %d | thưởng: %s"):format(h[i].at, fmtT(h[i].dur), h[i].result, h[i].kills, h[i].reward) end
			return table.concat(out, "\n")
		end
		function E.RaidResult()
			local RM = Library.Raid
			local h = RM and RM.history
			local l = h and h[#h]
			if not l then return "Chưa có kết quả raid" end
			local isl = {}
			for n, c in pairs(l.islands or {}) do isl[#isl + 1] = ("đảo %d: %d"):format(n, c) end
			table.sort(isl)
			return ("%s\nThời lượng %s | quái hạ %d (%s)\nThưởng đo được: %s"):format(l.result, fmtT(l.dur), l.kills, #isl > 0 and table.concat(isl, ", ") or "-", l.reward)
		end
		function E.BossTracker()
			local out = {}
			for _, b in ipairs(Library.BossList or {}) do
				local e = findEnemyNamed(b[3])
				if e then
					local h, p = e:FindFirstChildOfClass("Humanoid"), posOf(e)
					out[#out + 1] = ("ĐANG CÓ: %s | HP %s%% | %s"):format(e.Name, h and math.floor(100 * h.Health / math.max(h.MaxHealth, 1)) or "?", p and ("(%d, %d, %d)"):format(p.X, p.Y, p.Z) or "?")
				end
			end
			out[#out + 1] = "Lịch sử:\n" .. histOf("Boss", 8)
			return table.concat(out, "\n")
		end
		function E.Gear()
			local c = char()
			local en = c and c:FindFirstChild("RaceEnergy")
			local nn, nd = 0, 0
			if Library.GearInfo then nn, nd = Library.GearInfo() end
			local a, b = Library.Features.AutoChooseGear, Library.Features.AutoChooseGearDraco
			return table.concat({
				("V4: %s | Biển %d %s"):format(en and "ĐÃ MỞ" or "chưa/không đọc được", SEA, SEA == 3 and "(đúng)" or "(Gear ở Đền Thời Gian, Biển 3)"),
				("Vật thể Gear trong map: thường %d | Draco %d (chỉ tải khi ở gần Đền Thời Gian)"):format(nn, nd),
				("Đã chọn: thường %s | Draco %s"):format(pget("Gear_normal", "chưa"), pget("Gear_draco", "chưa")),
				"Auto Gear: " .. (a and (a.State .. " - " .. tostring(a.Status)) or "—"),
				"Auto Gear Draco: " .. (b and (b.State .. " - " .. tostring(b.Status)) or "—"),
			}, "\n")
		end
		function E.Quest()
			local ok, q = pcall(function() return LP.PlayerGui.Main.Quest end)
			local txt
			if ok and q and q.Visible then
				local parts = {}
				for _, d in ipairs(q:GetDescendants()) do if d:IsA("TextLabel") and d.Text ~= "" then parts[#parts + 1] = d.Text end end
				txt = table.concat(parts, " | ")
			end
			local S = Library.Farm and Library.Farm.Stats or {}
			return ("Quest hiện tại: %s\nĐã nhận %s | hoàn thành %s | bỏ/huỷ %s\nTrạng thái: %s"):format(txt or "không có", tostring(S.quests), tostring(S.questsDone), tostring(S.questsAbandoned), tostring(Library.Farm and Library.Farm.Status))
		end
		function E.FarmProgress()
			local lv = dataVal("Level") or 0
			local S = Library.Farm and Library.Farm.Stats or {}
			local D = Library.Dash
			return ("Level %d / 2800 (%.1f%%) | EXP %s\nQuái hạ %s (xác minh EXP/Beli: %s)\n%s"):format(lv, lv / 28, tostring(dataVal("Exp")), tostring(S.kills), tostring(S.killsVerified), D and D.Perf() or "")
		end
		do
			local m0 = {}
			function E.MasteryProgress()
				local target = Library.Flags.MasteryTarget or 600
				local out = {}
				for _, t in ipairs(toolsOf()) do
					local m = mastery(t)
					if m then
						m0[t.Name] = m0[t.Name] or { v = m, at = os.clock() }
						local s = m0[t.Name]
						local rate = (m - s.v) / math.max((os.clock() - s.at) / 60, 0.1)
						out[#out + 1] = ("%s: %d/%d (%d%%) | %+.1f/phút%s"):format(t.Name, m, target, math.min(100, math.floor(m * 100 / target)), rate, (rate > 0 and m < target) and (" | ETA " .. fmtT((target - m) / rate * 60)) or "")
					end
				end
				return #out > 0 and table.concat(out, "\n") or "Không đọc được Mastery"
			end
		end
		function E.MatTracker()
			local N = Library.NEEDS or {}
			local out, miss = {}, {}
			for _, r in ipairs(N) do
				local have, need = 0, 0
				for mat, n in pairs(r[2]) do have = have + math.min(countItem(mat), n); need = need + n; if countItem(mat) < n then miss[mat] = (miss[mat] or 0) + (n - countItem(mat)) end end
				out[#out + 1] = ("%s: %d/%d (%d%%)"):format(r[1], have, need, need > 0 and math.floor(have * 100 / need) or 100)
			end
			local ml = {}
			for m, n in pairs(miss) do ml[#ml + 1] = m .. " x" .. n end
			table.sort(ml)
			out[#out + 1] = "Tổng còn thiếu: " .. (#ml > 0 and table.concat(ml, ", ") or "không")
			out[#out + 1] = "(Công thức theo trí nhớ, có thể lệch bản cập nhật)"
			return table.concat(out, "\n")
		end
		function E.FishCollection()
			local m = invList()
			local rows = {}
			for _, e in ipairs(m.list) do if e.type == "Fish" or e.type == "fish" then rows[#rows + 1] = e.name .. " x" .. e.count end end
			return ("Cá trong kho: %d | %s\nQuăng %d | thấy phao %d | thấy giao diện kéo %d | câu được %d | hụt %d | trạng thái: %s"):format(fishCount(), #rows > 0 and table.concat(rows, ", ") or "không có/không đọc được loại Fish", FS.casts, FS.bobbers, FS.mini, FS.catches, FS.misses, FS.state)
		end
		function E.BaitInventory()
			local m, rows = invList(), {}
			for name, c in pairs(m.byName) do if name:find("bait", 1, true) then rows[#rows + 1] = name .. " x" .. c end end
			table.sort(rows)
			return ("Mồi đang chọn: %s (x%d)\nTrong kho: %s"):format(tostring(Library.Flags.SelectBait or "Basic Bait"), countItem(Library.Flags.SelectBait or "Basic Bait"), #rows > 0 and table.concat(rows, ", ") or "không có")
		end
		function E.ErrorDash()
			local cnt, L = {}, Library.ErrorLog or {}
			for _, l in ipairs(L) do local s = l:match("%[([^%]]+)%]"); if s then cnt[s] = (cnt[s] or 0) + 1 end end
			local rows = {}
			for s, n in pairs(cnt) do rows[#rows + 1] = { s, n } end
			table.sort(rows, function(a, b) return a[2] > b[2] end)
			local top = {}
			for i = 1, math.min(#rows, 6) do top[#top + 1] = rows[i][1] .. " x" .. rows[i][2] end
			return ("Tổng lỗi/lý do thất bại: %d | EventManager lỗi: %d\nNguồn nhiều nhất: %s\nGần nhất:\n%s"):format(#L, #EM.Errors, #top > 0 and table.concat(top, ", ") or "không", #L > 0 and table.concat(L, "\n", math.max(1, #L - 4), #L) or "—")
		end
		function E.LeviHistory() return histOf("Leviathan", 10) end
		function E.SeaHistory() return histOf("SeaEvent", 8) end
		function E.PreHistory() return histOf("Prehistoric", 8) end
		function E.RaidLog() return histOf("Raid", 6) end
		-- bọc: thêm thời điểm cập nhật + chống lỗi
		for k, fn in pairs(E) do
			E[k] = function()
				local ok, r = pcall(fn)
				return (ok and tostring(r) or ("Lỗi đọc: " .. tostring(r))) .. "\n⏱ cập nhật " .. os.date("%H:%M:%S")
			end
		end
		EM.Boot()
		Library._cleanups[#Library._cleanups + 1] = function() persistHistory() end
	end)()

	-- ===== MODULE F (v1.3): GIÁM SÁT HỆ THỐNG + BÁO CÁO THEO SEA + MASTERY + GIAO DIỆN =====
	;(function()
		local U = Library.U
		local TM, pget, pset, pcount, hasItem = Library.TM, U.pget, U.pset, U.pcount, U.hasItem
		local invList, toolsOf, countItem, mastery = U.invList, U.toolsOf, U.countItem, U.mastery
		local EM = Library.EventManager
		local R = Library.Reports
		local function fmtT(s) s = math.max(math.floor(s), 0); return ("%dp%02ds"):format(s // 60, s % 60) end
		local function add(name, fn)
			R[name] = function()
				local ok, r = pcall(fn)
				return (ok and tostring(r) or ("Lỗi đọc: " .. tostring(r))) .. "\n⏱ cập nhật " .. os.date("%H:%M:%S")
			end
		end

		---------------------------------------------------------- BOSS: chưa tải / chưa xuất hiện / đã tải
		function Library.BossState(names)
			local e = findEnemyNamed(names)
			if e then return "LOADED", nil, e end
			local r = hrp()
			if not r then return "UNKNOWN" end
			for _, n in ipairs(names) do
				local sp = spawnPos(n)
				if sp then
					local d = (sp - r.Position).Magnitude
					return (d > 1200) and "NOT_LOADED" or "ABSENT", d
				end
			end
			return "UNKNOWN_SPAWN"
		end
		local BY_SEA = {
			[1] = { "Gorilla King", "Bobby", "Yeti", "Mob Leader", "Vice Admiral", "Warden", "Saber Expert", "Chief Warden", "Swan", "Magma Admiral", "Fishman Lord", "Wysper", "Thunder God", "Cyborg" },
			[2] = { "Diamond", "Jeremy", "Fajita", "Don Swan", "Smoke Admiral", "Awakened Ice Admiral", "Tide Keeper", "Darkbeard", "Order", "Cursed Captain" },
			[3] = { "Stone", "Island Empress", "Kilo Admiral", "Captain Elephant", "Beautiful Pirate", "Cake Queen", "Longma", "Soul Reaper", "rip_indra True Form", "Dough King", "Cake Prince", "Tyrant of the Skies" },
		}
		Library.BossBySea = BY_SEA
		do
			local seen = {}
			loop("BossListTrack", 4, function()
				if not hrp() then return end
				for _, n in ipairs(BY_SEA[SEA] or {}) do
					local e = findEnemyNamed({ n })
					if e then
						if not seen[n] then seen[n] = true; pset("BS_" .. n:gsub("%s", "_") .. "_first", os.time()) end
						pset("BS_" .. n:gsub("%s", "_") .. "_last", os.time())
					else seen[n] = nil end
				end
			end)
		end
		add("BossBySea", function()
			local out = { ("Biển %d - %d boss trong danh sách:"):format(SEA, #(BY_SEA[SEA] or {})) }
			for _, n in ipairs(BY_SEA[SEA] or {}) do
				local st, d, e = Library.BossState({ n })
				local key = "BS_" .. n:gsub("%s", "_")
				local last = tonumber(pget(key .. "_last", ""))
				local txt
				if st == "LOADED" then
					local h = e:FindFirstChildOfClass("Humanoid")
					txt = ("ĐÃ TẢI | HP %s%%"):format(h and math.floor(100 * h.Health / math.max(h.MaxHealth, 1)) or "?")
				elseif st == "NOT_LOADED" then txt = ("CHƯA TẢI (điểm spawn cách %dm - cần lại gần)"):format(d)
				elseif st == "ABSENT" then txt = ("CHƯA XUẤT HIỆN / đã chết (đang gần điểm spawn %dm)"):format(d)
				elseif st == "UNKNOWN_SPAWN" then txt = "không có điểm spawn đã biết - không phân biệt được chưa tải/chưa xuất hiện"
				else txt = "chờ nhân vật" end
				out[#out + 1] = ("%s: %s | thấy lần cuối: %s"):format(n, txt, last and (fmtT(os.time() - last) .. " trước") or "chưa từng")
			end
			return table.concat(out, "\n")
		end)

		---------------------------------------------------------- HEALTH / AUDIT / TASKMANAGER
		add("Health", function()
			local out, stale, run = {}, 0, 0
			for k, b in pairs(Library.Beat) do
				local age = os.clock() - b.at
				if age > math.max(b.every * 5, 10) then stale = stale + 1; out[#out + 1] = ("TRỄ vòng '%s': %ds (chu kỳ %ss)"):format(k, math.floor(age), tostring(b.every)) end
			end
			for k, F in pairs(Library.Features) do
				if F.Enabled then
					run = run + 1
					if F.lastStep and F.State == "RUNNING" and os.clock() - F.lastStep > 20 then stale = stale + 1; out[#out + 1] = ("KẸT '%s': bước cuối %ds trước"):format(k, math.floor(os.clock() - F.lastStep)) end
				end
			end
			local cnt = 0; for _ in pairs(Library.Beat) do cnt = cnt + 1 end
			return ("Vòng nền theo dõi: %d | Feature đang chạy: %d | trễ/kẹt: %d\n%s"):format(cnt, run, stale, #out > 0 and table.concat(out, "\n") or "Mọi vòng cập nhật đúng chu kỳ")
		end)
		local function leaks()
			local out = {}
			for res, h in pairs(TM.dump()) do
				if not (Library.Flags[h.owner] or h.owner == "UI") then out[#out + 1] = ("tài nguyên '%s' còn bị giữ bởi '%s' (tắt rồi, %ds)"):format(res, h.owner, math.floor(h.age)) end
			end
			local anyFarm = false
			for k in pairs(FARM_KEYS) do if Library.Flags[k] then anyFarm = true break end end
			if farmMob and not anyFarm then out[#out + 1] = "farmMob còn tham chiếu nhưng không có chức năng farm nào bật" end
			return out
		end
		add("Audit", function()
			local out, en = {}, 0
			for k, F in pairs(Library.Features) do
				if F.token then
					local flag = Library.Flags[k] == true
					if F.Enabled then en = en + 1 end
					if flag and not F.Enabled and not (F.State == "BLOCKED" or F.State == "ERROR" or F.State == "FAILED" or F.State == "COMPLETED" or F.State == "STOPPED") then out[#out + 1] = "LỆCH: '" .. k .. "' công tắc BẬT nhưng feature không chạy (" .. tostring(F.State) .. ")" end
					if (not flag) and F.Enabled then out[#out + 1] = "LỆCH: '" .. k .. "' công tắc TẮT nhưng feature vẫn Enabled" end
				end
			end
			for _, l in ipairs(leaks()) do out[#out + 1] = "RÒ RỈ: " .. l end
			return ("Feature đang chạy: %d\n%s"):format(en, #out > 0 and table.concat(out, "\n") or "Không phát hiện lệch trạng thái hay rò rỉ tài nguyên")
		end)
		do
			local freeAt
			loop("FeatureWatchdog", 5, function()
				local anyFarm = false
				for k in pairs(FARM_KEYS) do if Library.Flags[k] then anyFarm = true break end end
				if farmMob and not anyFarm then farmMob = nil; Library.LogErr("Watchdog", "đã xoá farmMob rò rỉ") end
				if TM.holder("move") then freeAt = nil
				elseif curTween then
					freeAt = freeAt or os.clock()
					if os.clock() - freeAt > 3 then stopFly(); freeAt = nil; Library.LogErr("Watchdog", "đã dừng chuyển động không có chủ (rò rỉ)") end
				else freeAt = nil end
			end)
		end
		add("TaskManager", function()
			local out = {}
			for res, h in pairs(TM.dump()) do out[#out + 1] = ("%s: %s (ưu tiên %d, giữ %ds)%s"):format(res, h.owner, TM.PR[h.owner] or (h.owner == "UI" and 100 or 10), math.floor(h.age), h.age > 6 and " ⚠ lease 8s sắp hết, chủ chưa gia hạn" or "") end
			if #out == 0 then out[1] = "Không có tài nguyên nào đang bị giữ" end
			local rows = {}
			for k, n in pairs(TM.denied) do rows[#rows + 1] = { k, n } end
			table.sort(rows, function(a, b) return a[2] > b[2] end)
			out[#out + 1] = "Tranh chấp (bị từ chối):"
			for i = 1, math.min(#rows, 6) do out[#out + 1] = ("  %s x%d"):format(rows[i][1], rows[i][2]) end
			if #rows == 0 then out[#out + 1] = "  chưa có" end
			return table.concat(out, "\n")
		end)

		---------------------------------------------------------- CẤU HÌNH
		add("Config", function()
			local iss = Library.ConfigIssues or {}
			local hasBak = false
			if type(isfile) == "function" then pcall(function() hasBak = isfile(FILE .. ".bak") end) end
			return table.concat({
				("Phiên bản file: %s (hiện tại 2) | game: %s"):format(tostring(Library.ConfigVersion or "không có"), tostring(Library.ConfigGame or "?")),
				"Trạng thái: " .. tostring(Library.ConfigStatus),
				("Sao lưu đầu phiên: %s | hành động một lần KHÔNG được lưu: StopInstantKill, LearnRemotes, ăn trái, Chip Law, bay/teleport"):format(hasBak and "có" or "chưa có"),
				#iss > 0 and ("Vấn đề cấu hình (%d):\n  %s"):format(#iss, table.concat(iss, "\n  ")) or "Không phát hiện giá trị cấu hình lỗi",
			}, "\n")
		end)

		---------------------------------------------------------- GIAO DIỆN (điện thoại / màn hình nhỏ)
		local guiParent = gui.Parent
		do
			loop("UIGuard", 2, function()
				if not gui.Parent and guiParent then
					pcall(function() gui.Parent = guiParent end)
					Library.LogErr("UI", "ScreenGui bị gỡ - đã gắn lại để khôi phục giao diện")
				end
				layout()
				local cam = workspace.CurrentCamera
				if cam and main.Visible then
					local vp, p, s = cam.ViewportSize, main.AbsolutePosition, main.AbsoluteSize
					if p.X < -8 or p.Y < -8 or p.X + s.X > vp.X + 8 or p.Y + s.Y > vp.Y + 8 then
						main.Position = UDim2.fromScale(0.5, 0.5)
						Library.LogErr("UI", "menu tràn khỏi màn hình - đã căn giữa lại")
					end
				end
			end)
		end
		add("UI", function()
			local cam = workspace.CurrentCamera
			local vp = cam and cam.ViewportSize or Vector2.new(0, 0)
			local s = main.AbsoluteSize
			local small, minName, minSize = 0, "?", 1e9
			for _, d in ipairs(gui:GetDescendants()) do
				if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible and d.AbsoluteSize.Y > 0 then
					local m = math.min(d.AbsoluteSize.X, d.AbsoluteSize.Y)
					if m < minSize then minSize, minName = m, d.Name end
					if m < 30 then small = small + 1 end
				end
			end
			local touch = UIS.TouchEnabled
			return table.concat({
				("Màn hình %dx%d | cảm ứng: %s | UIScale %.2f | menu %dx%d px (%s)"):format(vp.X, vp.Y, tostring(touch), uiscale.Scale, s.X, s.Y, (s.X <= vp.X and s.Y <= vp.Y) and "vừa màn hình" or "TRÀN màn hình"),
				("Nút nhỏ nhất: %d px ('%s') | số nút <30px: %d%s"):format(minSize == 1e9 and 0 or minSize, minName, small, (touch and minSize < 36) and " - khuyên tăng 'Cỡ Menu' để dễ bấm" or ""),
				"Vị trí menu: " .. (main.Visible and ("X=%d Y=%d"):format(main.AbsolutePosition.X, main.AbsolutePosition.Y) or "đang ẩn"),
				("Cuộn nội dung: khung %d px / nội dung %d px %s | thanh tab: %s"):format(content.AbsoluteWindowSize.Y, content.AbsoluteCanvasSize.Y, content.AbsoluteCanvasSize.Y > content.AbsoluteWindowSize.Y and "(cuộn được)" or "(vừa khung)", tabBar:IsA("ScrollingFrame") and ("cuộn được, cao " .. tabBar.AbsoluteCanvasSize.Y .. " px") or "không cuộn"),
				("Vòng giám sát giao diện: %s"):format(Library.Beat.UIGuard and ("chạy (" .. math.floor(os.clock() - Library.Beat.UIGuard.at) .. "s trước)") or "chưa chạy"),
			}, "\n")
		end)

		---------------------------------------------------------- SEA EVENT: phân loại
		add("SeaKinds", function()
			local kinds = { "Leviathan", "Terror Shark", "Sea Beast", "Piranha", "Fish Boat", "Pirate Brigade", "Ghost Ship" }
			local cnt = {}
			for _, e in pairs((Library.Dash and Library.Dash.SeaCur) or {}) do cnt[e.kind] = (cnt[e.kind] or 0) + 1 end
			local out = {}
			for _, k in ipairs(kinds) do
				local last
				for i = #EM.History, 1, -1 do if EM.History[i]:find("[SeaEvent]", 1, true) and EM.History[i]:find(k, 1, true) then last = EM.History[i]:sub(1, 8); break end end
				out[#out + 1] = ("%s: %d trong server | ghi nhận gần nhất: %s"):format(k, cnt[k] or 0, last or "chưa")
			end
			out[#out + 1] = Library.Flags.SeaEventWatch and "Theo dõi: BẬT" or "Theo dõi: TẮT (bật 'Theo Dõi Sea Event' để cập nhật)"
			out[#out + 1] = ("Biển hiện tại %d | phiên trước ở Biển %s"):format(SEA, pget("Last_sea", "?"))
			return table.concat(out, "\n")
		end)

		---------------------------------------------------------- TỘC: điều kiện + tiến trình thử thách
		add("RaceTrial", function()
			local sky = Lighting:FindFirstChildOfClass("Sky")
			local moon = sky ~= nil and (sky.MoonTextureId:find("9709149431", 1, true) ~= nil)
			local temple = findNamed({ "temple of time", "templeoftime" }) ~= nil
			local c = char()
			local v4 = c and c:FindFirstChild("RaceEnergy") ~= nil
			local v3n, v4n = tonumber(pget("V3_changes", "0")) or 0, tonumber(pget("V4_changes", "0")) or 0
			local lines = {
				("Điều kiện V4: Biển 3 %s | V2 %s | trăng tròn %s | Mirror Fractal %s | thấy Đền Thời Gian %s"):format(tostring(SEA == 3), tostring(LP:FindFirstChild("Data") and LP.Data:FindFirstChild("Race") and LP.Data.Race:FindFirstChild("Evolved") ~= nil), tostring(moon), tostring(hasItem("mirror fractal")), tostring(temple)),
				("V3: %s | phản hồi server đổi %d lần | cuối: %s"):format(v3n > 0 and "ĐANG THỰC HIỆN (đã nhận nhiệm vụ)" or "chưa thấy tiến trình", v3n, pget("V3_last", "-")),
				("V4: %s | phản hồi server đổi %d lần | cuối: %s"):format(v4 and "ĐÃ HOÀN THÀNH (có RaceEnergy)" or (v4n > 0 and "ĐANG THỰC HIỆN" or "chưa bắt đầu/không rõ"), v4n, pget("V4_last", "-")),
				"Lưu ý: game không có cờ 'đã hoàn thành V3' đọc được - V3 chỉ biết tiến trình qua phản hồi server.",
			}
			local n = 0
			for i = #EM.History, 1, -1 do if EM.History[i]:find("[Race]", 1, true) then lines[#lines + 1] = EM.History[i]; n = n + 1; if n >= 4 then break end end end
			return table.concat(lines, "\n")
		end)

		---------------------------------------------------------- NGUYÊN LIỆU THEO SEA
		do
			local base = {}
			add("MatBySea", function()
				local MATS = Library.MATS
				if not MATS then return "Chưa nạp bảng nguyên liệu" end
				local goal, out = Library.Flags.MaterialGoal or 50, {}
				for sea = 1, 3 do
					out[#out + 1] = ("— Biển %d%s —"):format(sea, sea == SEA and " (đang ở đây)" or "")
					local names = {}
					for m, d in pairs(MATS) do if d[1] == sea then names[#names + 1] = m end end
					table.sort(names)
					for _, m in ipairs(names) do
						local have = countItem(m)
						base[m] = base[m] or have
						out[#out + 1] = ("%s: %d/%d (%d%%) | nhận phiên này %+d | quái: %s"):format(m, have, goal, math.min(100, math.floor(have * 100 / goal)), have - base[m], table.concat(MATS[m][2], ", "))
					end
				end
				local F = Library.Features.AutoFarmMaterial
				out[#out + 1] = "Auto Farm Material: " .. (F and (F.State .. " - " .. tostring(F.Status)) or "—")
				return table.concat(out, "\n")
			end)
		end

		---------------------------------------------------------- MASTERY: khoá vũ khí, không đổi liên tục
		do
			local owned, first = {}, nil
			Library:Feature("AutoMasteryItem", {
				interval = 3,
				step = function()
					local ws = Library.WeaponState
					local want = tostring(Library.Flags.MasteryWeaponName or "")
					want = want:gsub("^%s+", ""); want = want:gsub("%s+$", "")
					local c, tool = char(), nil
					if want == "" then
						if c then for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") and mastery(t) then want = t.Name break end end end
						if want == "" then for _, t in ipairs(toolsOf()) do if mastery(t) then want = t.Name break end end end
					end
					if want == "" then return "Không có vũ khí nào có chỉ số Mastery để nâng", "BLOCKED" end
					for _, t in ipairs(toolsOf()) do if t.Name:lower() == want:lower() then tool = t break end end
					if not tool then
						local stored = invList().byName[want:lower()]
						ws.lock = nil
						if stored then return ("'%s' CÓ trong kho nhưng CHƯA lấy ra túi (chưa trang bị được)"):format(want), "BLOCKED" end
						return ("'%s' CHƯA SỞ HỮU (không có trong túi hay kho)"):format(want), "BLOCKED"
					end
					ws.lock = tool.Name
					local m = mastery(tool)
					if not m then return tool.Name .. " không có chỉ số Mastery đọc được", "BLOCKED" end
					local target = Library.Flags.MasteryTarget or 600
					if m >= target then Library:Notify("Mastery", tool.Name .. " đã đạt " .. m, 5); EM.Log("Mastery", tool.Name .. " đạt mục tiêu " .. target); Library:Set("AutoMasteryItem", false); return "Đạt mục tiêu " .. target, "COMPLETED" end
					if not Library.Flags.AutoFarmLevel then Library:Set("AutoFarmLevel", true); owned.AutoFarmLevel = true end
					local equipped = c and tool.Parent == c
					if first == nil or first.name ~= tool.Name then first = { name = tool.Name, v = m, at = os.clock() } end
					if m > first.v then pcount("MasteryGains"); first.v, first.at = m, os.clock() end
					local stalled = os.clock() - first.at > 480
					return ("%s: %d/%d | %s | đổi vũ khí %d lần%s"):format(tool.Name, m, target, equipped and "ĐANG TRANG BỊ" or "sở hữu nhưng CHƯA trang bị (sẽ tự trang bị)", ws.swaps or 0, stalled and " | 8 phút chưa tăng - kiểm tra có đang đánh bằng vũ khí này" or ""), stalled and "UNVERIFIED" or "RUNNING"
				end,
				onStop = function()
					Library.WeaponState.lock = nil
					for k in pairs(owned) do if Library.Flags[k] then Library:Set(k, false) end end
					table.clear(owned); first = nil
				end,
			})
		end

		---------------------------------------------------------- HEART: theo dõi mọi thay đổi trong túi
		do
			local function isHeart(t) return t:IsA("Tool") and t.Name:lower():find("leviathan heart", 1, true) ~= nil end
			local function watch()
				local bp = LP:FindFirstChildOfClass("Backpack") or LP:WaitForChild("Backpack", 5)
				if not bp then return end
				connect(bp.ChildAdded, function(t) if isHeart(t) then EM.Log("Leviathan", "Heart XUẤT HIỆN trong túi (xác nhận Tool)") end end)
				connect(bp.ChildRemoved, function(t)
					if not isHeart(t) then return end
					task.delay(0.5, function()
						for _, x in ipairs(toolsOf()) do if isHeart(x) then return end end
						EM.Log("Leviathan", "Heart RỜI KHỎI túi (giao/mất/cất kho)")
					end)
				end)
			end
			task.spawn(watch)
			connect(LP.CharacterAdded, function() task.wait(1); watch() end)
		end

		-- tắt nhãn Leviathan cũ: dùng nhãn BossBySea thay thế cho thông tin từng boss
		Library._cleanups[#Library._cleanups + 1] = function() Library.WeaponState.lock = nil end
	end)()

	-- ===== MODULE G (v1.4): FARM BONE CÓ NHẬN QUEST + BẢNG QUẢN LÝ RAID =====
	;(function()
		local U = Library.U
		local TM, pget, pset, pcount, snapshot, delta, inv, show = Library.TM, U.pget, U.pset, U.pcount, U.snapshot, U.delta, U.inv, U.show
		local toolsOf, invList, countItem = U.toolsOf, U.invList, U.countItem
		local R = Library.Reports
		local EM = Library.EventManager
		local function fmtT(s) s = math.max(math.floor(s), 0); return ("%dp%02ds"):format(s // 60, s % 60) end
		local function add(name, fn)
			R[name] = function()
				local ok, r = pcall(fn)
				return (ok and tostring(r) or ("Lỗi đọc: " .. tostring(r))) .. "\n⏱ cập nhật " .. os.date("%H:%M:%S")
			end
		end

		---------------------------------------------------------- FARM BONE (nhận quest Haunted Castle -> đánh -> đo Bone)
		local function bonesNow() return dataVal("Bones") or countItem("Bones") end
		local function pickBone()
			local lv, best = dataVal("Level") or 1, nil
			for _, q in ipairs(QUESTS[3] or {}) do
				if not q.invalid and (q[3] == "HauntedQuest1" or q[3] == "HauntedQuest2") and q[1] <= lv and (not (Library.Flags.BoneMob and Library.Flags.BoneMob ~= "Tự Động") or q[2] == Library.Flags.BoneMob) then best = q end
			end
			return best
		end
		do
			local owned, base, baseAt, t0, lastGain = {}, nil, nil, nil, nil
			Library:Feature("AutoFarmBone", {
				interval = 2,
				check = function()
					if SEA ~= 3 then return false, "Farm Bone chỉ ở Biển 3 (Haunted Castle)" end
					if (dataVal("Level") or 0) < 1975 then return false, "Cần Level >= 1975 để nhận quest Haunted Castle" end
					return true
				end,
				step = function()
					if Library.ForceQuest and Library.ForceQuest ~= pickBone then return "Chức năng khác (Farm Cake Quest) đang giữ quyền chọn quest - tắt nó trước", "BLOCKED" end
					Library.ForceQuest = pickBone
					if not Library.Flags.AutoFarmLevel then Library:Set("AutoFarmLevel", true); owned.AutoFarmLevel = true end
					local q = pickBone()
					if not q then return "Không có quest Haunted hợp lệ cho cấp độ này", "BLOCKED" end
					local b = bonesNow()
					if base == nil and b then base, baseAt, t0 = b, os.clock(), os.clock() end
					if b and base and b > base then pcount("BoneGains"); pset("BonesGained", (tonumber(pget("BonesGained", "0")) or 0) + (b - base)); base, baseAt, lastGain = b, os.clock(), os.clock() end
					local active = questActive(q[2])
					local qtxt = active and "ĐÃ NHẬN" or ("CHƯA nhận (thử %d/4)"):format(startFails)
					local stalled = baseAt and os.clock() - baseAt > 300
					if stalled then pcall(commQuiet, "AbandonQuest"); baseAt = os.clock() end -- 5 phút không có Bone: hủy quest để nhận lại từ đầu
					local per = (t0 and b and base) and math.floor((tonumber(pget("BonesGained", "0")) or 0) / math.max((os.clock() - t0) / 3600, 0.01)) or 0
					return ("Quest %s (%s): %s | Bone: %s (+%s tổng) | ~%d/giờ%s"):format(q[3], q[2], qtxt, tostring(b or "?"), pget("BonesGained", "0"), per, (Library.QM and not active and (" | QM " .. Library.QM.state .. ": " .. tostring(Library.QM.reason)) or "") .. (stalled and " | 5 phút chưa có Bone mới - đã hủy quest để nhận lại" or "")), stalled and "UNVERIFIED" or (active and "RUNNING" or "WAITING")
				end,
				onStop = function()
					if Library.ForceQuest == pickBone then Library.ForceQuest = nil end
					for k in pairs(owned) do if Library.Flags[k] then Library:Set(k, false) end end
					table.clear(owned); base, baseAt, t0 = nil, nil, nil
				end,
			})
			-- Random Bone: kiểm tra Bone thật sự bị trừ
			local noChange = 0
			Library:Feature("AutoRandomBone", {
				interval = 3,
				check = function() if SEA ~= 3 then return false, "Cần ở Biển 3" end return true end,
				step = function()
					local b0 = dataVal("Bones")
					if b0 and b0 <= 0 then return "Hết Bone để quay", "WAITING" end
					local s0 = snapshot()
					local ok, r = inv("Bones", "Buy", 1, 1)
					task.wait(1)
					local b1 = dataVal("Bones")
					local d = delta(s0, snapshot())
					if b0 and b1 and b1 < b0 then
						noChange = 0; pcount("RandomBones")
						return ("Đã quay (Bone %d -> %d) | nhận: %s | server: %s"):format(b0, b1, #d > 0 and table.concat(d, ", ") or "không đo được", ok and show(r) or "lỗi"), "VERIFYING"
					end
					noChange = noChange + 1
					if noChange >= 3 then
						noChange = 0
						Library:Notify("Random Bone", "3 lần không trừ Bone. Phản hồi: " .. (ok and show(r) or "lỗi"), 6)
						Library:Set("AutoRandomBone", false)
					end
					return ("Gọi quay nhưng Bone không đổi (%d/3). Server: %s"):format(noChange, ok and show(r) or "lỗi"), "UNVERIFIED"
				end,
			})
			add("BoneFarm", function()
				local q = pickBone()
				return table.concat({
					("Quest hiện tại: %s | %s"):format(q and (q[3] .. " - " .. q[2]) or "chưa đủ cấp", (q and questActive(q[2])) and "ĐÃ NHẬN" or "chưa nhận"),
					("Level %s (cần >= 1975) | Bone: %s | tổng nhận (script đo): %s | quay random: %s lần"):format(tostring(dataVal("Level")), tostring(bonesNow() or "?"), pget("BoneGains", "0") .. " lần tăng / +" .. pget("BonesGained", "0"), pget("RandomBones", "0")),
					("Thử nhận quest thất bại liên tiếp: %d/4 | Farm Level bật: %s"):format(startFails, tostring(Library.Flags.AutoFarmLevel)),
				}, "\n")
			end)
		end

		---------------------------------------------------------- RAID: các bảng quản lý
		local function timerSecs()
			local ok, t = pcall(function() local x = LP.PlayerGui.Main.Timer; return x.Visible and x.Text or nil end)
			if not (ok and t) then return nil, nil end
			local m, s = t:match("(%d+):(%d+)")
			return m and (tonumber(m) * 60 + tonumber(s)) or nil, t
		end
		local PHASE = { IDLE = "CHUẨN BỊ", CHECK_CHIP = "CHUẨN BỊ", CHECK_RAID = "CHUẨN BỊ", START = "ĐANG KHỞI ĐỘNG", DETECT_ISLAND = "ĐANG CHẠY", TRACK_ENEMIES = "ĐANG CHẠY", CHECK_TIMER = "ĐANG CHẠY", NEXT_ISLAND = "ĐANG CHẠY", COMPLETE = "KẾT THÚC", VERIFY_AWAKENING = "THỨC TỈNH" }
		add("RaidStatus", function()
			local RM = Library.Raid
			if not RM then return "Chưa khởi tạo" end
			local fs = {}
			for _, k in ipairs({ "AutoBuyChip", "AutoStartRaid", "AutoFarmRaid", "AutoAwakeFruit" }) do
				local F = Library.Features[k]
				fs[#fs + 1] = ("%s=%s"):format(k:gsub("Auto", ""), F and F.State or "?")
			end
			local isDone = tonumber(pget("RaidsDone", "0")) or 0
			local isFail = tonumber(pget("RaidsFailed", "0")) or 0
			return table.concat({
				("Giai đoạn: %s | bước máy trạng thái: %s (%ds)"):format(PHASE[RM.state] or RM.state, RM.state, math.floor(os.clock() - RM.since)),
				("Raid trong game: %s | chờ raid trước kết thúc hẳn: %s | khoá chống bấm lặp: %s"):format(raidActive() and "ĐANG DIỄN RA" or "không có", tostring(RM.needClear == true), (RM.lastPress and os.clock() - RM.lastPress < 30) and ("còn " .. math.floor(30 - (os.clock() - RM.lastPress)) .. "s") or "không"),
				"Công tắc: " .. table.concat(fs, " | "),
				("Thử lại: %d | lỗi mua chip: %d | lần bấm nút lỗi: %d"):format(RM.retries, RM.buyFails, RM.startTries),
				("Tổng: bắt đầu %s | hoàn thành %d | thất bại %d | kết quả gần nhất: %s"):format(pget("RaidsStarted", "0"), isDone, isFail, tostring(RM.result or "chưa có")),
				"Thông điệp: " .. tostring(RM.status),
			}, "\n")
		end)
		add("RaidIslands", function()
			local RM = Library.Raid
			local isl = raidIslands()
			local folder, r = workspace:FindFirstChild("Enemies"), hrp()
			if next(isl) == nil then return "Không có đảo raid (không có raid đang chạy)" end
			local out = {}
			for n = 1, 5 do
				local part = isl[n]
				if not part then out[#out + 1] = ("Đảo %d: chưa xuất hiện/chưa tải"):format(n)
				else
					local pv = pivotOf(part)
					local cnt = 0
					if folder and pv then
						for _, e in ipairs(folder:GetChildren()) do
							local h, er = e:FindFirstChildOfClass("Humanoid"), e:FindFirstChild("HumanoidRootPart")
							if h and er and h.Health > 0 and (er.Position - pv.Position).Magnitude < 700 then cnt = cnt + 1 end
						end
					end
					local cleared = RM and RM.cleared and RM.cleared[n]
					local state = (RM and RM.idx == n and RM.state ~= "IDLE") and "ĐANG Ở ĐÂY" or (cleared and "ĐÃ DỌN" or "chưa dọn")
					out[#out + 1] = ("Đảo %d: %s | quái còn %d | đã hạ %s | cách %sm"):format(n, state, cnt, tostring((RM and RM.islandKills and RM.islandKills[n]) or 0), (r and pv) and math.floor((r.Position - pv.Position).Magnitude) or "?")
				end
			end
			return table.concat(out, "\n")
		end)
		add("RaidTimer", function()
			local RM = Library.Raid
			local secs, txt = timerSecs()
			local hist = RM and RM.history or {}
			local tot = 0
			for _, h in ipairs(hist) do tot = tot + h.dur end
			local avg = #hist > 0 and math.floor(tot / #hist) or nil
			return table.concat({
				("Timer của game: %s%s"):format(txt or "không hiển thị", secs and (" (" .. secs .. " giây)") or ""),
				("Đã chạy: %s | trung bình các raid trước: %s"):format((RM and RM.startedAt and raidActive()) and fmtT(os.time() - RM.startedAt) or "không có raid", avg and fmtT(avg) or "chưa có dữ liệu"),
				("Cảnh báo: %s"):format((secs and secs <= 60) and "SẮP HẾT GIỜ (<60 giây)" or "không"),
			}, "\n")
		end)
		do
			local warned = false
			loop("RaidTimerWatch", 1, function()
				local RM = Library.Raid
				if not (RM and raidActive()) then warned = false; return end
				local secs = timerSecs()
				if secs and secs <= 60 and not warned then
					warned = true
					local left = 0
					for n = 1, 5 do if not (RM.cleared and RM.cleared[n]) then left = left + 1 end end
					Library:Notify("Raid", ("Còn %d giây - %d/5 đảo chưa dọn"):format(secs, left), 5)
					EM.Log("Raid", ("Cảnh báo hết giờ: còn %ds, %d đảo chưa dọn"):format(secs, left))
				end
			end)
		end
		add("ChipInventory", function()
			local chips = {}
			for _, t in ipairs(toolsOf()) do if t.Name:lower():find("chip", 1, true) then chips[#chips + 1] = t.Name .. (t.Parent == char() and " (đang cầm)" or " (trong túi)") end end
			local stored = {}
			for name, c in pairs(invList().byName) do if name:find("chip", 1, true) then stored[#stored + 1] = name .. " x" .. c end end
			table.sort(stored)
			local dat = {}
			local d = LP:FindFirstChild("Data")
			if d then for _, ch in ipairs(d:GetChildren()) do if ch.Name:lower():find("chip", 1, true) then local okv, v = pcall(function() return ch.Value end); dat[#dat + 1] = ch.Name .. "=" .. (okv and tostring(v) or "?") end end end
			local RM = Library.Raid
			return table.concat({
				("Chip trong túi: %s"):format(#chips > 0 and table.concat(chips, ", ") or "KHÔNG CÓ"),
				("Chip trong kho: %s | Data: %s"):format(#stored > 0 and table.concat(stored, ", ") or "không", #dat > 0 and table.concat(dat, ", ") or "không có trường chip"),
				("Loại chip đang chọn: %s | Fragments: %s"):format(tostring(Library.Flags.RaidChip or "Flame"), tostring(dataVal("Fragments") or "?")),
				("Đã mua (script xác nhận): %s | thất bại liên tiếp: %d | chip Law đã spawn: %s"):format(pget("ChipsBought", "0"), RM and RM.buyFails or 0, pget("LawChips", "0")),
			}, "\n")
		end)
		add("AwakenProgress", function()
			return table.concat({
				("Trái đang ăn: %s"):format(tostring(dataVal("DevilFruit") or "không có / không đọc được")),
				("Lần gọi thức tỉnh: %s | có thay đổi xác nhận: %s | raid hoàn thành: %s"):format(pget("AwakenTries", "0"), pget("Awakenings", "0"), pget("RaidsDone", "0")),
				("Lần gọi gần nhất: %s"):format(pget("Awaken_at", "chưa")),
				("Awakener Check trước: %s"):format(pget("Awaken_before", "-")),
				("Awakener Awaken trả: %s"):format(pget("Awaken_resp", "-")),
				("Awakener Check sau: %s"):format(pget("Awaken_after", "-")),
				"Kết luận: " .. ((tonumber(pget("Awakenings", "0")) or 0) > 0 and "đã có thay đổi sau thức tỉnh (xác nhận bằng phản hồi/vật phẩm)" or "chưa xác nhận được thức tỉnh (cần hoàn thành raid hoặc đủ điều kiện)"),
			}, "\n")
		end)
	end)()

	-- ===== MODULE H (v1.5): TRACKER SỰ KIỆN BỔ SUNG =====
	-- Phân biệt rõ: số liệu ĐỌC TỪ GAME / ĐO bởi script / ƯỚC TÍNH. Không có dữ liệu thì nói không có.
	;(function()
		local U = Library.U
		local pget, pset, pcount = U.pget, U.pset, U.pcount
		local invList, toolsOf, countItem, mastery = U.invList, U.toolsOf, U.countItem, U.mastery
		local R, EM = Library.Reports, Library.EventManager
		local function fmtT(s) s = math.max(math.floor(s), 0); return ("%dp%02ds"):format(s // 60, s % 60) end
		local function nameMatch(n, pats) n = tostring(n):lower(); for _, p in ipairs(pats) do if n:find(p, 1, true) then return true end end return false end
		local function add(name, fn)
			R[name] = function()
				local ok, r = pcall(fn)
				return (ok and tostring(r) or ("Lỗi đọc: " .. tostring(r))) .. "\n⏱ cập nhật " .. os.date("%H:%M:%S")
			end
		end
		local function visibleChain(d)
			local a = d
			while a do
				if a:IsA("GuiObject") and not a.Visible then return false end
				if a:IsA("ScreenGui") and not a.Enabled then return false end
				a = a.Parent
			end
			return true
		end

		---------------------------------------------------------- LỊCH SỰ KIỆN (theo thông báo cập nhật, KHÔNG đọc từ game)
		add("ChristmasSchedule", function()
			local left = Library.ChristmasEnd - os.time()
			return ("Christmas Event 2026: kết thúc dự kiến %s (theo thông tin cập nhật, script không đọc được mốc này từ game)\n%s"):format(os.date("%d/%m/%Y", Library.ChristmasEnd), left > 0 and ("Còn khoảng %d ngày %d giờ"):format(left // 86400, (left % 86400) // 3600) or "Đã quá thời điểm dự kiến kết thúc")
		end)

		---------------------------------------------------------- GIFT DELIVERY TRACKER (đo số quà còn trên map theo thời gian)
		do
			local G = { max = 0, now = 0, first = nil }
			loop("GiftTrack", 4, function()
				if not Library.Shallow then return end
				local n = #Library.Shallow({ "gift", "present" }, "gift")
				G.now = n
				if n > G.max then G.max = n end
				if G.first == nil and n > 0 then G.first = os.time() end
			end)
			add("GiftDelivery", function()
				local got = tonumber(pget("Collected_AutoCollectChristmas", "0")) or 0
				return table.concat({
					("Quà đang thấy trên map: %d | nhiều nhất từng thấy: %d | ước tính đã biến mất: %d"):format(G.now, G.max, math.max(G.max - G.now, 0)),
					("Script đã nhặt/xác nhận: %d lần"):format(got),
					"Lưu ý: số 'ước tính biến mất' gồm cả quà người khác nhặt/chưa tải; game không cung cấp tiến độ giao quà thật cho script.",
				}, "\n")
			end)
		end

		---------------------------------------------------------- FREE FRUIT TIMER: ưu tiên đọc đồng hồ thật trong giao diện game
		do
			local cache, cacheAt = nil, -100
			function Library.FreeFruitReal()
				if os.clock() - cacheAt < 3 then return cache end
				cacheAt, cache = os.clock(), nil
				local pg = LP:FindFirstChild("PlayerGui")
				if not pg then return nil end
				for _, d in ipairs(pg:GetDescendants()) do
					if d:IsA("TextLabel") and d.Text ~= "" and d.Text:find("%d") then
						local ctx = (d.Name .. " " .. (d.Parent and d.Parent.Name or "") .. " " .. ((d.Parent and d.Parent.Parent) and d.Parent.Parent.Name or "")):lower()
						if (ctx:find("free", 1, true) or ctx:find("gacha", 1, true) or ctx:find("santa", 1, true)) and visibleChain(d) then
							local h, m, s = d.Text:match("(%d+):(%d+):(%d+)")
							if h then cache = tonumber(h) * 3600 + tonumber(m) * 60 + tonumber(s) break end
							m, s = d.Text:match("(%d+):(%d+)")
							if m then cache = tonumber(m) * 60 + tonumber(s) break end
						end
					end
				end
				return cache
			end
			add("FreeFruitTimer", function()
				local real = Library.FreeFruitReal()
				if real then return ("Đọc từ giao diện game: còn %s"):format(fmtT(real)) end
				local last = tonumber(pget("FreeFruit_last", "0")) or 0
				local left = last + (Library.Flags.FreeFruitMinutes or 60) * 60 - os.time()
				return ("Không thấy đồng hồ trong giao diện game - ƯỚC THEO CHU KỲ BẠN ĐẶT (%d phút): %s"):format(Library.Flags.FreeFruitMinutes or 60, last == 0 and "chưa nhận lần nào" or (left > 0 and ("còn " .. fmtT(left)) or "đã đến giờ"))
			end)
		end

		---------------------------------------------------------- CHEF: theo dõi quá trình qua thay đổi kho
		do
			local CHEF = { "recipe", "ingredient", "dish", "food", "cook", "meal" }
			local prev
			local changes = 0
			loop("ChefWatch", 5, function()
				local cur = {}
				for name, c in pairs(invList().byName) do if nameMatch(name, CHEF) then cur[name] = c end end
				for _, t in ipairs(toolsOf()) do if nameMatch(t.Name, CHEF) then cur[t.Name:lower()] = math.max(cur[t.Name:lower()] or 0, 1) end end
				if prev then
					for n, c in pairs(cur) do local p = prev[n] or 0; if c > p then changes = changes + 1; EM.Log("Chef", ("+%d %s (kho: %d)"):format(c - p, n, c)) end end
					for n, p in pairs(prev) do local c = cur[n] or 0; if c < p then changes = changes + 1; EM.Log("Chef", ("-%d %s (kho: %d)"):format(p - c, n, c)) end end
				end
				prev = cur
			end)
			add("ChefProcess", function()
				local n, tot = 0, 0
				for _, c in pairs(prev or {}) do n = n + 1; tot = tot + c end
				local out = { ("Món/công thức/nguyên liệu thấy trong kho: %d loại (%d cái) | thay đổi đã ghi nhận: %d"):format(n, tot, changes) }
				local cnt = 0
				for i = #EM.History, 1, -1 do
					if EM.History[i]:find("[Chef]", 1, true) then out[#out + 1] = EM.History[i]; cnt = cnt + 1; if cnt >= 8 then break end end
				end
				if cnt == 0 then out[#out + 1] = "Chưa có thay đổi nào liên quan đến nấu ăn trong phiên này" end
				out[#out + 1] = "Quy trình nấu: script suy ra từ thay đổi kho (nguyên liệu giảm, món tăng); game không cung cấp tiến độ nấu trực tiếp."
				return table.concat(out, "\n")
			end)
		end

		---------------------------------------------------------- FRUIT UPGRADE / SHARDS / RELICS
		do
			local base = {}
			add("FruitUpgrade", function()
				local out = {}
				local d = LP:FindFirstChild("Data")
				if d then
					for _, ch in ipairs(d:GetChildren()) do
						if (ch:IsA("IntValue") or ch:IsA("NumberValue")) and nameMatch(ch.Name, { "shard", "relic", "upgrade" }) then
							base[ch.Name] = base[ch.Name] or ch.Value
							out[#out + 1] = ("Data.%s = %s (%+d phiên này)"):format(ch.Name, tostring(ch.Value), ch.Value - base[ch.Name])
						end
					end
				end
				local inv0 = invList().byName
				for name, c in pairs(inv0) do
					if nameMatch(name, { "shard", "relic" }) then
						base["inv:" .. name] = base["inv:" .. name] or c
						out[#out + 1] = ("Kho: %s x%d (%+d phiên này)"):format(name, c, c - base["inv:" .. name])
					end
				end
				local fruit = tostring(dataVal("DevilFruit") or "")
				local tool
				for _, t in ipairs(toolsOf()) do if t.ToolTip == "Blox Fruit" then tool = t break end end
				out[#out + 1] = ("Trái đang ăn: %s%s"):format(fruit ~= "" and fruit or "không có", (tool and mastery(tool)) and (" | Mastery " .. mastery(tool)) or "")
				if #out == 1 then out[#out + 1] = "Không thấy dữ liệu Shard/Relic/Upgrade nào trong Data hay kho - game có thể chưa mở nội dung này hoặc dùng tên khác (xem Diagnose > LP.Data)" end
				return table.concat(out, "\n")
			end)
		end
		add("CollectHistory", function()
			local out = {}
			for i = #EM.History, 1, -1 do
				if EM.History[i]:find("[Collect]", 1, true) then out[#out + 1] = EM.History[i]; if #out >= 10 then break end end
			end
			return #out > 0 and table.concat(out, "\n") or "Chưa có lần thu thập nào được xác nhận"
		end)

		---------------------------------------------------------- UPDATE 31: Venom / Dark / Dragon / Northern Dragon + trái mới
		add("Update31", function()
			local owned = {}
			for _, t in ipairs(toolsOf()) do if t.ToolTip == "Blox Fruit" then owned[t.Name] = true end end
			for _, e in ipairs(invList().list) do if e.type:lower():find("fruit", 1, true) then owned[e.name] = true end end
			local known, knownSet = pget("KnownFruits", ""), {}
			for n in known:gmatch("[^|]+") do knownSet[n] = true end
			local new, all = {}, {}
			for n in pairs(owned) do
				all[#all + 1] = n
				if known ~= "" and not knownSet[n] then new[#new + 1] = n end
			end
			for n in pairs(knownSet) do if not owned[n] then all[#all + 1] = n end end
			table.sort(all)
			pset("KnownFruits", table.concat(all, "|"))
			local eaten = tostring(dataVal("DevilFruit") or ""):lower()
			local out = {}
			for _, f in ipairs({ "Venom", "Dark", "Dragon", "Northern Dragon" }) do
				local l = f:lower()
				local st = eaten:find(l, 1, true) and "ĐANG ĂN" or ""
				for n in pairs(owned) do if n:lower():find(l, 1, true) then st = st .. (st ~= "" and ", " or "") .. "sở hữu: " .. n end end
				out[#out + 1] = ("%s: %s"):format(f, st ~= "" and st or "không có")
			end
			out[#out + 1] = "Trái/vật phẩm mới so với lần chạy trước: " .. (#new > 0 and table.concat(new, ", ") or (known == "" and "lần đầu - đang lưu danh sách" or "không có"))
			out[#out + 1] = "(Chỉ thấy trái bạn sở hữu; script không có dữ liệu mô tả thay đổi Update 31 từ game)"
			return table.concat(out, "\n")
		end)
	end)()

	Library:OnChange("AutoFarmLevel", function(on) if not on then Library.TM.releaseOwner("AutoFarmLevel") end end)
end

-- ----- Bảng kiểm tra trạng thái TOÀN BỘ công tắc -----
do
	Library.FeatureReport = function()
		local lines, enabled, failed, unverified = {}, 0, 0, 0
		local keys = {}
		for key in pairs(Library._toggles) do keys[#keys + 1] = key end
		table.sort(keys)
		for _, key in ipairs(keys) do
			local F, err = Library.Features and Library.Features[key], Library.Errors[key]
			local on = Library.Flags[key] == true
			local status
			if err or (F and F.Error) then
				failed = failed + 1
				status = "LỖI: " .. tostring(err or F.Error)
			elseif not on then
				status = (F and F.State == "COMPLETED") and ("TẮT - HOÀN TẤT: " .. tostring(F.Status)) or "TẮT"
			elseif F then
				enabled = enabled + 1
				if F.State == "UNVERIFIED" then unverified = unverified + 1 end
				status = ("[%s] %s"):format(tostring(F.State or "?"), tostring(F.Status or "ĐANG CHẠY"))
			else
				enabled, unverified = enabled + 1, unverified + 1
				status = "ĐANG BẬT - CHƯA XÁC MINH KẾT QUẢ TRONG GAME"
			end
			lines[#lines + 1] = (on and "[ON] " or "[OFF] ") .. key .. ": " .. status
		end
		table.insert(lines, 1, ("Tổng: %d công tắc | Bật: %d | Lỗi: %d | Chưa xác minh: %d"):format(#keys, enabled, failed, unverified))
		return table.concat(lines, "\n")
	end
end


-- ===== BÁO CÁO CHẨN ĐOÁN (bước 1: thu dữ liệu thật từ game để sửa đúng chỗ) =====
do
	local logs = {}
	pcall(function()
		connect(game:GetService("LogService").MessageOut, function(msg)
			if string.find(msg, "[Obito]", 1, true) then logs[#logs + 1] = msg; if #logs > 30 then table.remove(logs, 1) end end
		end)
	end)
	local function try(fn) local ok, v = pcall(fn); return ok and v or ("lỗi: " .. tostring(v)) end
	function Library.Diagnose()
		local L = {}
		local function add(t) L[#L + 1] = t end
		add("=== OBITO DIAGNOSTIC ===")
		add("PlaceId: " .. game.PlaceId .. " | Biển: " .. SEA .. " | Level: " .. tostring(dataVal("Level")))
		add("Executor: " .. tostring(try(function() return identifyexecutor() end)))
		add(("Hỗ trợ: fireclickdetector=%s sethiddenproperty=%s setclipboard=%s writefile=%s gethui=%s"):format(
			tostring(type(fireclickdetector) == "function"), tostring(type(sethiddenproperty) == "function"),
			tostring(type(setclipboard) == "function"), tostring(canFile), tostring(type(gethui) == "function")))
		add("Remotes.CommF_: " .. tostring(try(function() return RS.Remotes.CommF_.ClassName end)))
		local qc = Library.QuestCheck
		if qc and qc.found then
			add(("Module Quests: có | khớp %d, bỏ qua %d"):format(qc.good or 0, qc.bad or 0))
			if #qc.invalid > 0 then add("Quest không khớp: " .. table.concat(qc.invalid, ", ")) end
		else add("Module Quests: KHÔNG đọc được " .. tostring(qc and qc.err or "")) end
		local q = pickQuest()
		add("Quest sẽ dùng: " .. (q and (q[3] .. "#" .. q[4] .. " mob=" .. q[2] .. " tại " .. tostring(q[5])) or "không có"))
		local en = workspace:FindFirstChild("Enemies")
		if en then
			local names, n = {}, 0
			for _, e in ipairs(en:GetChildren()) do names[e.Name] = (names[e.Name] or 0) + 1; n = n + 1 end
			local t = {}; for k, v in pairs(names) do t[#t + 1] = k .. "x" .. v end; table.sort(t)
			add("workspace.Enemies: " .. n .. " quái: " .. table.concat(t, ", "))
		else add("workspace.Enemies: KHÔNG có") end
		local wo = workspace:FindFirstChild("_WorldOrigin")
		add("_WorldOrigin: " .. tostring(wo ~= nil) .. " | Locations: " .. tostring(wo and wo:FindFirstChild("Locations") ~= nil) .. " | EnemySpawns: " .. tostring(wo and wo:FindFirstChild("EnemySpawns") ~= nil))
		add("Rương (_ChestTagged): " .. tostring(try(function() return #CollectionService:GetTagged("_ChestTagged") end)))
		add("Trái trên map: " .. tostring(try(function() return #worldFruits() end)))
		add("Map.WaterBase-Plane: " .. tostring(try(function() return mapFolder():FindFirstChild("WaterBase-Plane") ~= nil end)))
		add("Quest UI (PlayerGui.Main.Quest): " .. tostring(try(function() return LP.PlayerGui.Main.Quest.ClassName end)))
		add("Data.Points: " .. tostring(dataVal("Points")))
		add("--- Chức năng đang bật / lỗi ---")
		add(Library.FeatureReport and Library.FeatureReport() or "—")
		for k, F in pairs(Library.Features) do if F.Error then add("LỖI " .. k .. ": " .. tostring(F.Error)) end end
		add("--- LP.Data (tên = giá trị) ---")
		local dd = LP:FindFirstChild("Data")
		if dd then
			for _, ch in ipairs(dd:GetChildren()) do
				local okv, v = pcall(function() return ch.Value end)
				add("  " .. ch.Name .. " (" .. ch.ClassName .. ") = " .. (okv and tostring(v) or "-"))
				if ch.Name == "Race" then for _, c2 in ipairs(ch:GetChildren()) do add("    Race." .. c2.Name .. " (" .. c2.ClassName .. ")") end end
			end
			for n, v in pairs(dd:GetAttributes()) do add("  [attr] " .. n .. " = " .. tostring(v)) end
		end
		add("--- Lịch sử lỗi / lý do thất bại ---")
		for _, m in ipairs(Library.ErrorLog or {}) do add(m) end
		add("--- Tiến trình đã lưu (Progress.txt) ---")
		if Library.Progress then
			local ks = {}; for k in pairs(Library.Progress.data) do ks[#ks + 1] = k end
			table.sort(ks)
			for _, k in ipairs(ks) do add(k .. " = " .. tostring(Library.Progress.data[k])) end
		end
		add("--- Phản hồi remote gần nhất (CommF_) ---")
		for _, m in ipairs(Library.RemoteLog or {}) do add(m) end
		add("--- Log [Obito] gần nhất ---")
		for _, m in ipairs(logs) do add(m) end
		local text = table.concat(L, "\n")
		if type(setclipboard) == "function" and pcall(setclipboard, text) then Library:Notify("Chẩn đoán", "Đã sao chép báo cáo - dán vào chat", 4)
		else Library:Notify("Chẩn đoán", "Không sao chép được - xem console/file", 4) end
		if canFile then pcall(writefile, FOLDER .. "/diagnostic.txt", text) end
		print(text)
	end
end

-- ===== CÀI ĐẶT FARM: Dragonstorm / Kill Aura / PvP / Skills + M1 / Double Damage / Sharkman Master =====
-- Tên remote và NPC viết theo trí nhớ về Blox Fruits (RE/ShootGunEvent, LeftClickRemote, EnablePvp, PvpDisabled): CHƯA xác minh trong game.
-- Mọi trạng thái đều ghi đúng những gì script đã gửi; hiệu quả thật do server quyết định.
do
	local SF = { shots = 0, skills = 0, extra = 0, pvp = 0, aura = 0, shark = { tries = 0, last = 0, msg = "Chưa chạy" } }
	Library.SettingFarm = SF
	local okVIM, VIM = pcall(function() return game:GetService("VirtualInputManager") end)
	local function toolBy(sub)
		for _, holder in ipairs({ char(), LP:FindFirstChildOfClass("Backpack") }) do
			if holder then
				for _, t in ipairs(holder:GetChildren()) do
					if t:IsA("Tool") and t.Name:lower():find(sub, 1, true) then return t end
				end
			end
		end
	end
	Library.FindDragonstorm = function() return toolBy("dragonstorm") end
	local function held() local c = char(); return c and c:FindFirstChildOfClass("Tool") end
	-- mục tiêu hiện tại: quái của chức năng farm, hoặc quái gần nhất khi bật Tự Động Đánh Quái Gần Nhất
	local function target()
		local e = farmMob
		if not (e and e.Parent) then e = Library.Flags.AutoKillMonster and nearestEnemy() or nil end
		if not e then return end
		local h, er = e:FindFirstChildOfClass("Humanoid"), e:FindFirstChild("HumanoidRootPart")
		if h and er and h.Health > 0 then return e, er end
	end
	local function shootAt(er)
		local m = RS:FindFirstChild("Modules")
		local net = m and m:FindFirstChild("Net")
		local ev = net and net:FindFirstChild("RE/ShootGunEvent")
		if not ev then return false end
		pcall(function() ev:FireServer(er.Position, { er }) end)
		SF.shots = SF.shots + 1
		return true
	end
	local function press(keyName)
		if not okVIM then return false end
		local ok, code = pcall(function() return Enum.KeyCode[keyName] end)
		if not (ok and code) then return false end
		pcall(function() VIM:SendKeyEvent(true, code, false, game) end)
		task.wait(0.08)
		pcall(function() VIM:SendKeyEvent(false, code, false, game) end)
		return true
	end

	-- ----- Attack with Dragonstorm Gun: farm cầm Dragonstorm và bắn vào quái đang farm -----
	Library:Feature("DragonstormAttack", {
		interval = 0.3,
		step = function()
			local tool = toolBy("dragonstorm")
			if not tool then return "Không có Dragonstorm trong túi", "BLOCKED" end
			local e, er = target()
			if not e then return "Đã chọn Dragonstorm cho farm - chờ chức năng farm có quái", "WAITING" end
			equipWeapon()
			if held() ~= tool then return "Đang trang bị Dragonstorm", "WAITING" end
			local r = hrp()
			if r and (er.Position - r.Position).Magnitude > 250 then return "Quái ở xa hơn 250 stud", "WAITING" end
			if shootAt(er) then return ("Đang bắn Dragonstorm vào %s (đã bắn %d lượt)"):format(e.Name, SF.shots), "UNVERIFIED" end
			return "Không thấy remote RE/ShootGunEvent: chỉ dựa vào click của chức năng farm", "UNVERIFIED"
		end,
	})

	-- ----- Kill Aura Dragonstorm: đứng yên, bắn mọi quái trong tầm -----
	local function aura(fast)
		local tool = toolBy("dragonstorm")
		if not tool then return "Không có Dragonstorm trong túi", "BLOCKED" end
		equipWeapon()
		if held() ~= tool then return "Đang trang bị Dragonstorm", "WAITING" end
		local r, folder = hrp(), workspace:FindFirstChild("Enemies")
		if not (r and folder) then return "Chưa có nhân vật / workspace.Enemies", "WAITING" end
		local range = math.clamp(Library.Flags.KillAuraRange or 300, 30, 1000) * (fast and 1.5 or 1)
		local list = {}
		for _, mob in ipairs(folder:GetChildren()) do
			local h, er = mob:FindFirstChildOfClass("Humanoid"), mob:FindFirstChild("HumanoidRootPart")
			if h and er and h.Health > 0 then
				local d = (er.Position - r.Position).Magnitude
				if d <= range then list[#list + 1] = { er, d } end
			end
		end
		table.sort(list, function(a, b) return a[2] < b[2] end)
		if #list == 0 then return ("Không có quái trong %d stud"):format(math.floor(range)), "WAITING" end
		local n = 0
		for i = 1, math.min(#list, fast and 16 or 6) do
			if shootAt(list[i][1]) then n = n + 1 end
			if fast and shootAt(list[i][1]) then n = n + 1 end
		end
		pcall(function() tool:Activate() end)
		SF.aura = SF.aura + n
		if n == 0 then return "Không thấy remote RE/ShootGunEvent: chỉ gọi Activate", "UNVERIFIED" end
		return ("Kill Aura: %d quái trong tầm, đã bắn %d lượt (tổng %d)"):format(#list, n, SF.aura), "UNVERIFIED"
	end
	Library:Feature("DragonstormKillAura", { interval = 0.35, step = function() return aura(false) end })
	Library:Feature("DragonstormKillAuraFast", { interval = 0.06, step = function() return aura(true) end })
	Library:OnChange("DragonstormKillAura", function(on) if on and Library.Flags.DragonstormKillAuraFast then Library:Set("DragonstormKillAuraFast", false) end end)
	Library:OnChange("DragonstormKillAuraFast", function(on)
		if not on then return end
		if Library.Flags.DragonstormKillAura then Library:Set("DragonstormKillAura", false) end
		Library:Notify("Kill Aura Dragonstorm nhanh", "Rủi ro: bắn liên tục, tầm xa gấp 1.5 lần, dễ bị server phát hiện bất thường", 6)
	end)

	-- ----- Allow Attacking Players: bật PvP khi game đang tắt -----
	Library:Feature("AllowPvP", {
		interval = 3,
		step = function()
			local pg = LP:FindFirstChild("PlayerGui")
			local main = pg and pg:FindFirstChild("Main")
			local off = main and main:FindFirstChild("PvpDisabled")
			if not off then return "Không thấy PlayerGui.Main.PvpDisabled (giao diện game có thể đã đổi)", "UNVERIFIED" end
			if off.Visible then
				SF.pvp = SF.pvp + 1
				local res = commQuiet("EnablePvp")
				return ("PvP đang tắt: đã gửi EnablePvp lần %d (server trả: %s)"):format(SF.pvp, tostring(res)), "VERIFYING"
			end
			return "PvP đang bật: có thể đánh người chơi", "RUNNING"
		end,
	})

	-- ----- Use Skills + M1: bấm lần lượt các phím kỹ năng khi có quái, M1 do chức năng farm gửi -----
	local skillI = 0
	Library:Feature("UseSkillsM1", {
		interval = 0.35,
		check = function() if not okVIM then return false, "Executor không có VirtualInputManager" end return true end,
		step = function(F)
			local keys = {}
			for k in tostring(Library.Flags.SkillKeys or ""):gmatch("[^,%s]+") do keys[#keys + 1] = k end
			if #keys == 0 then return "Chưa chọn phím kỹ năng", "BLOCKED" end
			local e, er = target()
			if not e then return "Chờ có quái để dùng kỹ năng", "WAITING" end
			local r = hrp()
			if r and (er.Position - r.Position).Magnitude > 120 then return "Quái ở xa hơn 120 stud", "WAITING" end
			equipWeapon()
			local t = held()
			if not (t and t.ToolTip == "Blox Fruit") then return "Đang trang bị trái ác quỷ", "WAITING" end
			skillI = skillI % #keys + 1
			press(keys[skillI])
			SF.skills = SF.skills + 1
			return ("Đã bấm %s trên %s (tổng %d lần). Hồi chiêu / năng lượng do game quyết định"):format(keys[skillI], t.Name, SF.skills), "UNVERIFIED"
		end,
	})

	-- ----- Double Damage: gửi thêm một lệnh M1 của trái (LeftClickRemote) mỗi lượt -----
	Library:Feature("DoubleDamage", {
		interval = 0.2,
		step = function()
			local e, er = target()
			if not e then return "Chờ có quái", "WAITING" end
			equipWeapon()
			local t = held()
			if not (t and t.ToolTip == "Blox Fruit") then return "Đang trang bị trái ác quỷ", "WAITING" end
			local lc = t:FindFirstChild("LeftClickRemote")
			if not lc then return "Trái " .. t.Name .. " không có LeftClickRemote (loại trái hoặc game đã đổi)", "BLOCKED" end
			local r = hrp()
			if not r then return "Chờ nhân vật", "WAITING" end
			local dir = er.Position - r.Position
			if dir.Magnitude < 1 then return "Quá gần quái", "WAITING" end
			pcall(function() lc:FireServer(dir.Unit, 1) end)
			SF.extra = SF.extra + 1
			return ("Đã gửi thêm %d lệnh M1 của trái. Sát thương thật do server quyết định"):format(SF.extra), "UNVERIFIED"
		end,
	})

	-- ----- Sharkman Master: bay tới NPC và tương tác. Mini-game Fish Fights KHÔNG được tự động hoá -----
	local sharkCache, sharkAt = nil, 0
	local function findShark()
		if sharkCache and sharkCache.Parent then return sharkCache end
		if tick() - sharkAt < 6 then return nil end
		sharkAt = tick()
		for _, root in ipairs({ workspace:FindFirstChild("NPCs"), workspace:FindFirstChild("Map") }) do
			if root then
				for _, d in ipairs(root:GetDescendants()) do
					if d:IsA("Model") and d.Name:lower():find("sharkman", 1, true) then sharkCache = d return d end
				end
			end
		end
	end
	local function headbands()
		local out = {}
		for _, holder in ipairs({ char(), LP:FindFirstChildOfClass("Backpack") }) do
			if holder then for _, t in ipairs(holder:GetChildren()) do if t.Name:lower():find("headband", 1, true) then out[#out + 1] = t.Name end end end
		end
		return #out > 0 and table.concat(out, ", ") or "chưa có"
	end
	function SF.Shark()
		local npc = findShark()
		local pv = npc and pivotOf(npc)
		local r = hrp()
		local where = pv and r and ("%d stud"):format(math.floor((pv.Position - r.Position).Magnitude)) or "?"
		return table.concat({
			"NPC Sharkman Master: " .. (npc and ("thấy, cách " .. where) or "chưa thấy (sai biển / chưa tải / tên khác)"),
			"Headband: " .. headbands() .. " | Fragments: " .. tostring(dataVal("Fragments") or "?"),
			("Đã tương tác %d lần | %s"):format(SF.shark.tries, SF.shark.msg),
			"Mini-game Fish Fights phải làm tay: script chỉ đưa bạn tới NPC và mở hội thoại",
		}, "\n")
	end
	Library:Feature("AutoSharkmanMaster", {
		interval = 3,
		step = function()
			local npc = findShark()
			if not npc then SF.shark.msg = "Không thấy NPC"; return "Không thấy NPC Sharkman Master (sai biển / chưa tải)", "BLOCKED" end
			local pv, r = pivotOf(npc), hrp()
			if not (pv and r) then return "Chờ nhân vật / vị trí NPC", "WAITING" end
			if (r.Position - pv.Position).Magnitude > 14 then
				if not flyWait(pv * CFrame.new(0, 3, 6), "AutoSharkmanMaster", 120) then return "Đang bay tới Sharkman Master", "WAITING" end
			end
			if tick() - SF.shark.last < 60 then
				return ("Đã ở cạnh Sharkman Master, chờ %d giây trước lần tương tác kế tiếp"):format(math.ceil(60 - (tick() - SF.shark.last))), "WAITING"
			end
			SF.shark.last, SF.shark.tries = tick(), SF.shark.tries + 1
			local fired = 0
			for _, d in ipairs(npc:GetDescendants()) do
				if d:IsA("ProximityPrompt") and type(fireproximityprompt) == "function" then pcall(fireproximityprompt, d); fired = fired + 1
				elseif d:IsA("ClickDetector") and type(fireclickdetector) == "function" then pcall(fireclickdetector, d); fired = fired + 1 end
			end
			SF.shark.msg = fired > 0 and ("đã kích hoạt %d điểm tương tác lúc %s"):format(fired, os.date("%H:%M:%S")) or "NPC không có ProximityPrompt/ClickDetector hoặc executor thiếu hàm kích hoạt"
			return ("Lần %d: %s. Fish Fights cần làm tay"):format(SF.shark.tries, SF.shark.msg), "UNVERIFIED"
		end,
	})

	function SF.Status()
		local d = toolBy("dragonstorm")
		local on = {}
		for _, k in ipairs({ "DragonstormAttack", "DragonstormKillAura", "DragonstormKillAuraFast", "UseSkillsM1", "DoubleDamage", "AllowPvP" }) do
			local F = Library.Features[k]
			if Library.Flags[k] and F then on[#on + 1] = k .. ": " .. tostring(F.Status) end
		end
		return table.concat({
			"Dragonstorm: " .. (d and ("có (" .. d.Name .. ")") or "không có trong túi"),
			("Đã gửi: bắn %d | kỹ năng %d | M1 thêm %d | EnablePvp %d"):format(SF.shots, SF.skills, SF.extra, SF.pvp),
			#on > 0 and table.concat(on, "\n") or "Chưa bật chức năng nào ở tab này",
		}, "\n")
	end
end


------------------------------------------------------------------ KHỞI ĐỘNG
layout()
updateCount()
if not autosave then Library:Notify("Cấu hình", "Tự tải đang tắt: file đã lưu được giữ nguyên, bấm Tải khi cần", 5) end
Library:Notify("Obito Uchiha", "Đã tải menu thành công", 3)
return Library
