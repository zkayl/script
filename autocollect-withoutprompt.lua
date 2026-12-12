--[==[
 _  __    _    __   __ _
| |/ /   / \   \ \ / /| |
| ' /   / _ \   \ V / | |
| . \  / ___ \   | |  | |___
|_|\_\/_/   \_\  |_|  |_____|

 [+] script   : AUTO COLLECT SC (tanpa prompt)
 [+] coded by : Kayl
 [+] version  : 2.13.7
]==]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local META = {
	title = "AUTO COLLECT",
	version = "v2.13.7",
	author = "Kayl",
	guiName = "AutoCollectGui_SCFYL",
}

local PAL = {
	bg = Color3.fromRGB(14, 14, 16),
	panel = Color3.fromRGB(22, 22, 25),
	pill = Color3.fromRGB(44, 44, 50),
	pillHover = Color3.fromRGB(60, 60, 68),
	stroke = Color3.fromRGB(50, 50, 57),
	strokeHover = Color3.fromRGB(100, 100, 110),
	text = Color3.fromRGB(236, 236, 240),
	muted = Color3.fromRGB(140, 140, 150),
	white = Color3.fromRGB(240, 240, 244),
	whiteHover = Color3.fromRGB(255, 255, 255),
	dark = Color3.fromRGB(16, 16, 18),
	stop = Color3.fromRGB(64, 64, 70),
	stopHover = Color3.fromRGB(80, 80, 88),
	ok = Color3.fromRGB(74, 222, 128),
	introOutline = Color3.fromRGB(0, 0, 0),
}

-- ===================== PENGATURAN =====================
local SETTLE_TIME = 0.1    -- jeda setelah teleport biar posisi kebaca server (detik)
local PICK_TIMEOUT = 0.5    -- maksimal nunggu 1 item, habis itu langsung lanjut (detik)
local DONE_TIME = 3         -- item yang sudah keambil gak dicek lagi selama ini (detik)
local RETRY_TIME = 5        -- item yang gagal diambil dicoba lagi setelah ini (detik)
local DROP_WAIT = 1.5       -- lama diam di drop (detik)
local IDLE_DROP = 2         -- gak ada item selama ini: setor, lalu ulang dari awal (detik)
local FAIL_SELL = 3         -- gagal ambil beruntun sebanyak ini dianggap tas penuh: setor
local SAFE_DEPTH = 15       -- item di-skip kalau gak ada lantai sejauh ini di bawahnya (stud)
local HAZARD_GAP = 3        -- jarak aman dari part kill/lava (stud)
local AVOID_RADIUS = 6      -- jarak minimal item dari "counter" (diukur dari permukaan part, stud)
local MAX_DOWN = 30         -- item lebih rendah dari ini (dari tempat START / Drop) dianggap void (stud)
local MAX_UP = 60           -- item lebih tinggi dari ini juga di-skip (stud)
local HOTKEY = Enum.KeyCode.F1 -- start / stop
local CLICK_MIN, CLICK_MAX = 30, 90 -- anti AFK: jeda antar klik acak (detik)
local JUMP_MIN, JUMP_MAX = 45, 120  -- anti AFK: jeda antar lompat acak (detik)
local RESCAN_TIME = 3       -- scan ulang kalau item gak ketemu (detik)

local TAP_SLOP = 12         -- geser lebih dari ini dianggap muter kamera, bukan tap (px)
local PICK_PAD = 0.6        -- toleransi ukuran part saat di-tap (stud)
local PICK_SCREEN = 40      -- part kecil di sekitar titik tap ikut masuk pilihan (px)
local BIG_SIZE = 20         -- part lebih besar dari ini (jalan, lantai) ditaruh paling belakang
local MAX_PICKS = 10

-- ===================== HELPER UI =====================
local function mk(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do
		obj[k] = v
	end
	obj.Parent = parent
	return obj
end

local function corner(obj, radius)
	return mk("UICorner", { CornerRadius = UDim.new(0, radius) }, obj)
end

local function stroke(obj)
	return mk("UIStroke", {
		Color = PAL.stroke,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, obj)
end

local function pad(obj, top, bottom, left, right)
	return mk("UIPadding", {
		PaddingTop = UDim.new(0, top),
		PaddingBottom = UDim.new(0, bottom),
		PaddingLeft = UDim.new(0, left),
		PaddingRight = UDim.new(0, right),
	}, obj)
end

local function tw(obj, time, props, style, direction)
	local t = TweenService:Create(
		obj,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

local function hover(obj, onEnter, onLeave)
	obj.MouseEnter:Connect(onEnter)
	obj.MouseLeave:Connect(onLeave)
end

-- ===================== PARENT GUI =====================
local function guiParents()
	local list = {}
	if typeof(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then table.insert(list, h) end
	end
	local ok, core = pcall(game.GetService, game, "CoreGui")
	if ok and core then table.insert(list, core) end
	table.insert(list, playerGui)
	return list
end

for _, parent in ipairs(guiParents()) do
	for _, name in ipairs({ META.guiName, "AutoCollectIntro_SCFYL" }) do
		pcall(function()
			local old = parent:FindFirstChild(name)
			if old then old:Destroy() end
		end)
	end
end

local function newScreenGui(name, extra)
	local sg = Instance.new("ScreenGui")
	sg.Name = name
	sg.ResetOnSpawn = false
	sg.DisplayOrder = 999
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	for k, v in pairs(extra or {}) do
		sg[k] = v
	end
	for _, parent in ipairs(guiParents()) do
		if pcall(function() sg.Parent = parent end) and sg.Parent then
			break
		end
	end
	return sg
end

local gui = newScreenGui(META.guiName)

-- ===================== WINDOW =====================
local root = mk("CanvasGroup", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 16),
	Size = UDim2.new(0, 132, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = PAL.bg,
	BorderSizePixel = 0,
	GroupTransparency = 1,
	Visible = false,
}, gui)
corner(root, 10)
stroke(root)
pad(root, 8, 8, 8, 8)
mk("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, root)

local header = mk("Frame", {
	Active = true,
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 16),
	LayoutOrder = 1,
}, root)

local versionLbl = mk("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	Text = META.version,
	TextColor3 = PAL.muted,
	TextSize = 10,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
	Size = UDim2.new(1, -34, 1, 0),
}, header)

local function headBtn(text, xOffset)
	local b = mk("TextButton", {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextColor3 = PAL.muted,
		TextSize = 12,
		Position = UDim2.new(1, xOffset, 0, 0),
		Size = UDim2.new(0, 16, 0, 16),
	}, header)
	hover(b, function() b.TextColor3 = PAL.text end, function() b.TextColor3 = PAL.muted end)
	return b
end

local minBtn = headBtn("-", -34)
local closeBtn = headBtn("x", -16)

-- tombol START / STOP kecil di kiri tombol minimize, cuma muncul saat di-minimize
local miniRun = mk("TextButton", {
	AutoButtonColor = false,
	BackgroundColor3 = PAL.white,
	BorderSizePixel = 0,
	Font = Enum.Font.GothamBold,
	Text = "START",
	TextColor3 = PAL.dark,
	TextSize = 9,
	Position = UDim2.new(1, -76, 0, 0),
	Size = UDim2.new(0, 38, 0, 16),
	Visible = false,
}, header)
corner(miniRun, 5)

local body = mk("Frame", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	LayoutOrder = 2,
}, root)
mk("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)

local statusBox = mk("Frame", {
	BackgroundColor3 = PAL.panel,
	BorderSizePixel = 0,
	Size = UDim2.new(1, 0, 0, 24),
	LayoutOrder = 0,
}, body)
corner(statusBox, 6)
stroke(statusBox)

local statusDot = mk("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	BackgroundColor3 = PAL.muted,
	BorderSizePixel = 0,
	Position = UDim2.new(0, 8, 0.5, 0),
	Size = UDim2.new(0, 6, 0, 6),
}, statusBox)
corner(statusDot, 3)

local statusLbl = mk("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	Text = "Idle",
	TextColor3 = PAL.text,
	TextSize = 10,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.new(0, 20, 0, 0),
	Size = UDim2.new(1, -24, 1, 0),
}, statusBox)

local mainBtn = mk("TextButton", {
	AutoButtonColor = false,
	BackgroundColor3 = PAL.white,
	BorderSizePixel = 0,
	Font = Enum.Font.GothamBold,
	Text = "START [F1]",
	TextColor3 = PAL.dark,
	TextSize = 11,
	Size = UDim2.new(1, 0, 0, 28),
	LayoutOrder = 1,
}, body)
corner(mainBtn, 6)

local running = false
local mainHovered = false
local miniHovered = false

local function paintMain()
	mainBtn.Text = running and "STOP [F1]" or "START [F1]"
	mainBtn.TextColor3 = running and PAL.text or PAL.dark
	if running then
		mainBtn.BackgroundColor3 = mainHovered and PAL.stopHover or PAL.stop
	else
		mainBtn.BackgroundColor3 = mainHovered and PAL.whiteHover or PAL.white
	end
	statusDot.BackgroundColor3 = running and PAL.ok or PAL.muted

	miniRun.Text = running and "STOP" or "START"
	miniRun.TextColor3 = running and PAL.text or PAL.dark
	if running then
		miniRun.BackgroundColor3 = miniHovered and PAL.stopHover or PAL.stop
	else
		miniRun.BackgroundColor3 = miniHovered and PAL.whiteHover or PAL.white
	end
end

hover(mainBtn,
	function() mainHovered = true paintMain() end,
	function() mainHovered = false paintMain() end)
hover(miniRun,
	function() miniHovered = true paintMain() end,
	function() miniHovered = false paintMain() end)

local function fieldTitle(holder, title)
	local lbl = mk("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(0, 0, 0, 14),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = PAL.bg,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamMedium,
		Text = title,
		TextColor3 = PAL.muted,
		TextSize = 10,
		ZIndex = 3,
	}, holder)
	pad(lbl, 0, 0, 5, 5)
	return lbl
end

local function field(title, order, clickable)
	local holder = mk("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 41),
		LayoutOrder = order,
	}, body)
	fieldTitle(holder, title)

	local box = mk(clickable and "TextButton" or "Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 0, 7),
		Size = UDim2.new(1, 0, 0, 34),
	}, holder)
	if clickable then
		box.Text = ""
		box.AutoButtonColor = false
	end
	corner(box, 6)
	local fieldStroke = stroke(box)

	local val
	if clickable then
		val = mk("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 3),
			Size = UDim2.new(1, -12, 0, 20),
			BackgroundColor3 = PAL.pill,
			BorderSizePixel = 0,
			Font = Enum.Font.GothamBold,
			Text = "",
			TextColor3 = PAL.text,
			TextSize = 10,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, box)
		corner(val, 5)
		pad(val, 0, 0, 4, 4)
		hover(box, function()
			fieldStroke.Color = PAL.strokeHover
			val.BackgroundColor3 = PAL.pillHover
		end, function()
			fieldStroke.Color = PAL.stroke
			val.BackgroundColor3 = PAL.pill
		end)
	else
		hover(box,
			function() fieldStroke.Color = PAL.strokeHover end,
			function() fieldStroke.Color = PAL.stroke end)
	end
	return holder, box, val
end

local _, itemBox, itemVal = field("Item", 3, true)
local pickHolder, pickBox = field("Pick", 4, false)
local confirmHolder, confirmBox, confirmVal = field("Add", 5, true)
local _, dropField = field("Drop", 6, false)

-- dua pill bersebelahan di dalam field Drop
local function halfPill(anchor, position)
	local b = mk("TextButton", {
		AutoButtonColor = false,
		AnchorPoint = anchor,
		Position = position,
		Size = UDim2.new(0.5, -8, 0, 20),
		BackgroundColor3 = PAL.pill,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBold,
		Text = "",
		TextColor3 = PAL.text,
		TextSize = 10,
	}, dropField)
	corner(b, 5)
	hover(b,
		function() b.BackgroundColor3 = PAL.pillHover end,
		function() b.BackgroundColor3 = PAL.pill end)
	return b
end

local dropBtn = halfPill(Vector2.new(0, 0.5), UDim2.new(0, 6, 0.5, 3)) -- kiri: tandai drop
local tpBtn = halfPill(Vector2.new(1, 0.5), UDim2.new(1, -6, 0.5, 3))  -- kanan: teleport ke drop
pickHolder.Visible = false
confirmHolder.Visible = false

local function stepBtn(text, position, anchor)
	local b = mk("TextButton", {
		AutoButtonColor = false,
		AnchorPoint = anchor,
		Position = position,
		Size = UDim2.new(0, 20, 0, 20),
		BackgroundColor3 = PAL.pill,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextColor3 = PAL.text,
		TextSize = 12,
	}, pickBox)
	corner(b, 5)
	hover(b,
		function() b.BackgroundColor3 = PAL.pillHover end,
		function() b.BackgroundColor3 = PAL.pill end)
	return b
end

local prevBtn = stepBtn("<", UDim2.new(0, 6, 0.5, 3), Vector2.new(0, 0.5))
local nextBtn = stepBtn(">", UDim2.new(1, -6, 0.5, 3), Vector2.new(1, 0.5))
local pickVal = mk("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 3),
	Size = UDim2.new(0, 36, 0, 20),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "0/0",
	TextColor3 = PAL.text,
	TextSize = 11,
}, pickBox)

-- daftar yang ditandai (fieldset dengan tinggi otomatis)
local listHolder = mk("Frame", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	LayoutOrder = 9,
	Visible = false,
}, body)
fieldTitle(listHolder, "Marked")
local listBox = mk("Frame", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 0, 0, 7),
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
}, listHolder)
corner(listBox, 6)
stroke(listBox)
pad(listBox, 11, 6, 6, 6)
mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, listBox)

-- ===================== STATE =====================
local connections = {}
local function track(conn)
	table.insert(connections, conn)
	return conn
end

local marks = {}       -- [key] = mark
local marksByBase = {} -- [nama tanpa angka] = { mark, ... }
local candidates = {}  -- [part] = mark
local skipped = setmetatable({}, { __mode = "k" })

local marking = nil
local picks = {}
local pickIndex = 1
local collectToken = 0
local dropPos = nil
local dropName = nil
local dropRow = nil
local statusText = "Idle"
local flashUntil = 0
local saveConfig = function() end
local hazards = {}  -- part kill / lava yang ketemu saat scan
local avoids = {}   -- part counter yang ketemu saat scan
local startPos = nil

local function refreshStatus()
	if os.clock() >= flashUntil then
		statusLbl.Text = statusText
	end
end

local function setStatus(text)
	statusText = text
	refreshStatus()
end

local function flashStatus(text)
	flashUntil = os.clock() + 1.5
	statusLbl.Text = text
	task.delay(1.55, refreshStatus)
end

local function paintFields()
	local total = 0
	for _ in pairs(marks) do total += 1 end

	if marking == "item" then
		itemVal.Text = "Cancel"
		itemVal.TextColor3 = PAL.text
	else
		itemVal.Text = total > 0 and (total .. " marked") or "Add"
		itemVal.TextColor3 = total > 0 and PAL.ok or PAL.text
	end

	if marking == "drop" then
		dropBtn.Text = "Cancel"
		dropBtn.TextColor3 = PAL.text
	else
		dropBtn.Text = dropPos and "Saved" or "Set"
		dropBtn.TextColor3 = dropPos and PAL.ok or PAL.text
	end

	tpBtn.Text = "To drop"
	tpBtn.TextColor3 = dropPos and PAL.text or PAL.muted
end

-- ===================== ATURAN NAMA =====================
-- Nama pasaran: gak cukup dicocokkan lewat nama saja
local GENERIC = {
	part = true, meshpart = true, union = true, unionoperation = true,
	handle = true, hitbox = true, main = true, primarypart = true,
	touch = true, mesh = true, block = true,
}

-- "hitbox_9" -> "hitbox", true
local function baseOf(name)
	local base = (name:gsub("[%s_%-%.]*%d+$", ""))
	return base, base ~= name
end

local function isGeneric(base)
	return base == "" or GENERIC[(base:lower():gsub("[%s_%-]+", ""))] == true
end

local function meshOf(part)
	if part:IsA("MeshPart") then
		return part.MeshId
	end
	return ""
end

local function parentBase(part)
	local p = part.Parent
	if not p or p == workspace then
		return ""
	end
	return (baseOf(p.Name))
end

local function describe(part)
	local base, numbered = baseOf(part.Name)
	local strict = isGeneric(base)
	local s = part.Size
	local m = {
		name = part.Name,
		base = base,
		numbered = numbered,
		strict = strict,
		class = part.ClassName,
		parent = parentBase(part),
		size = { s.X, s.Y, s.Z },
		mesh = meshOf(part),
		visible = part.Transparency < 0.99,
	}
	local sizeKey = string.format("%.1fx%.1fx%.1f", s.X, s.Y, s.Z)
	if strict then
		m.key = table.concat({ base, m.class, m.parent, sizeKey, m.mesh }, "|")
		m.label = (m.parent ~= "" and (m.parent .. "/") or "") .. part.Name
	elseif numbered then
		m.key = table.concat({ base, m.class, sizeKey }, "|")
		m.label = base .. "*"
	else
		m.key = part.Name
		m.label = part.Name
	end
	return m
end

local function sameSize(part, size)
	local s = part.Size
	return math.abs(s.X - size[1]) <= math.max(0.2, size[1] * 0.15)
		and math.abs(s.Y - size[2]) <= math.max(0.2, size[2] * 0.15)
		and math.abs(s.Z - size[3]) <= math.max(0.2, size[3] * 0.15)
end

local function matchMark(part, base, m)
	if m.exact then -- tanda dari config versi lama
		return part.Name == m.name
	end
	if m.strict then
		return part.ClassName == m.class
			and sameSize(part, m.size)
			and parentBase(part) == m.parent
			and meshOf(part) == m.mesh
	end
	if m.numbered then
		return part.ClassName == m.class and sameSize(part, m.size)
	end
	return part.Name == m.name
		or (base == m.base and part.ClassName == m.class and sameSize(part, m.size))
end

local function isPlayerPart(part)
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if Players:GetPlayerFromCharacter(model) then
			return true
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return false
end

-- cari tanda yang cocok dengan part, di kumpulan tanda mana pun
local function matchIn(byBase, inst)
	local base = baseOf(inst.Name)
	local group = byBase[base]
	if not group then
		return nil
	end
	for _, m in ipairs(group) do
		if matchMark(inst, base, m) then
			return m
		end
	end
	return nil
end

local function markFor(inst)
	if not inst:IsA("BasePart") then
		return nil
	end
	local m = matchIn(marksByBase, inst)
	if m and (isPlayerPart(inst) or inst:FindFirstAncestorOfClass("Tool")) then
		return nil
	end
	return m
end

-- ===================== KEAMANAN =====================
local HAZARD_WORDS = { "kill", "lava", "death", "void", "damage", "acid", "spike" }

local function isHazard(inst)
	local name = inst.Name:lower()
	local p = inst.Parent
	if p and p ~= workspace then
		name = name .. " " .. p.Name:lower()
	end
	name = name:gsub("skill", "")
	for _, word in ipairs(HAZARD_WORDS) do
		if name:find(word, 1, true) then
			return true
		end
	end
	return false
end

local function nearHazard(pos)
	for part in pairs(hazards) do
		if not part:IsDescendantOf(workspace) then
			hazards[part] = nil
		else
			local o = part.CFrame:PointToObjectSpace(pos)
			local s = part.Size
			if math.abs(o.X) <= s.X / 2 + HAZARD_GAP
				and math.abs(o.Y) <= s.Y / 2 + HAZARD_GAP
				and math.abs(o.Z) <= s.Z / 2 + HAZARD_GAP then
				return true
			end
		end
	end
	return false
end

-- part counter: koin di dekatnya dilewati
-- 1) nama part / model / folder yang mengandung kata ini (silver_counter, golden_counter, dst)
local AVOID_WORDS = { "counter" }

-- 2) path pasti (nama dari bawah Workspace); part itu dan isinya dihindari
local AVOID_PATHS = {
	{ "store_render", "counter", "mesh" },
	{ "store_render", "silver_counter", "main" },
	{ "store_render", "golden_counter", "main" },
	{ "store_render", "diamond_counter", "main" },
	{ "store_render", "rainbow_counter", "mesh" },
}

local function hasAvoidWord(name)
	name = name:lower()
	for _, word in ipairs(AVOID_WORDS) do
		if name:find(word, 1, true) then
			return true
		end
	end
	return false
end

local function isAvoid(inst)
	local cur = inst
	while cur and cur ~= workspace do
		if hasAvoidWord(cur.Name) then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local function tagAvoidPaths()
	for _, path in ipairs(AVOID_PATHS) do
		local inst = workspace
		for _, name in ipairs(path) do
			inst = inst and inst:FindFirstChild(name)
		end
		if inst then
			if inst:IsA("BasePart") then
				avoids[inst] = true
			end
			for _, d in ipairs(inst:GetDescendants()) do
				if d:IsA("BasePart") then
					avoids[d] = true
				end
			end
		end
	end
end

local function tagAvoid(inst)
	if isAvoid(inst) then
		avoids[inst] = true
	end
end

-- jarak titik ke permukaan kotak part (0 kalau di dalam)
local function distToBox(part, pos)
	local o = part.CFrame:PointToObjectSpace(pos)
	local h = part.Size / 2
	local dx = math.max(math.abs(o.X) - h.X, 0)
	local dy = math.max(math.abs(o.Y) - h.Y, 0)
	local dz = math.max(math.abs(o.Z) - h.Z, 0)
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function nearAvoid(pos)
	for part in pairs(avoids) do
		if not part:IsDescendantOf(workspace) then
			avoids[part] = nil
		elseif (part.Position - pos).Magnitude <= part.Size.Magnitude / 2 + AVOID_RADIUS
			and distToBox(part, pos) <= AVOID_RADIUS then
			return true
		end
	end
	return false
end

-- tinggi lantai aman tepat di bawah item (nil = void / lava)
local function floorBelow(part)
	local ignore = { part }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true

	local up = math.max(part.Size.Y / 2 + 0.5, 1.5)
	local hit = workspace:Raycast(part.Position + Vector3.new(0, up, 0), Vector3.new(0, -(up + SAFE_DEPTH), 0), params)
	if hit and hit.Material ~= Enum.Material.CrackedLava and not isHazard(hit.Instance) then
		return hit.Position.Y
	end
	return nil
end

-- ketinggian masuk akal dibanding tempat START dan Drop
local function sensibleHeight(y)
	if y <= workspace.FallenPartsDestroyHeight + 20 then
		return false
	end
	local low = startPos and startPos.Y
	if not low then
		return true
	end
	local high = low
	if dropPos then
		low = math.min(low, dropPos.Y)
		high = math.max(high, dropPos.Y)
	end
	return y >= low - MAX_DOWN and y <= high + MAX_UP
end

-- nil = aman, selain itu alasan kenapa di-skip
local function unsafeReason(part)
	if not sensibleHeight(part.Position.Y) then
		return "height"
	end
	if isHazard(part) or nearHazard(part.Position) then
		return "hazard"
	end
	if nearAvoid(part.Position) then
		return "counter"
	end
	if not floorBelow(part) then
		return "no floor"
	end
	return nil
end

-- ===================== SCAN =====================
local scanning = false

local function scan()
	if scanning then
		return
	end
	scanning = true
	tagAvoidPaths()
	for i, inst in ipairs(workspace:GetDescendants()) do
		local m = markFor(inst)
		if m then
			candidates[inst] = m
		end
		if inst:IsA("BasePart") then
			if isHazard(inst) then
				hazards[inst] = true
			end
			if not m then
				tagAvoid(inst)
			end
		end
		if i % 3000 == 0 then
			task.wait()
		end
	end
	scanning = false
end

local function rescanAll()
	table.clear(candidates)
	table.clear(avoids)
	task.spawn(function()
		while scanning do task.wait() end
		scan()
	end)
end

track(workspace.DescendantAdded:Connect(function(inst)
	do
		task.defer(function()
			local m = markFor(inst)
			if m then
				candidates[inst] = m
			end
			if inst:IsA("BasePart") then
				if isHazard(inst) then
					hazards[inst] = true
				end
				if not m then
					tagAvoid(inst)
				end
			end
		end)
	end
end))

local function isGone(part, m)
	if not part:IsDescendantOf(workspace) then
		return true
	end
	return m.visible and part.Transparency >= 0.99
end

-- ===================== PILIH PART (tembus CanQuery) =====================
-- workspace:Raycast melewati part yang CanQuery = false (umum untuk koin),
-- makanya tap dulu selalu "nembus" ke jalan. Di sini ray dihitung sendiri.
local function slab(o, d, h, tMin, tMax)
	if math.abs(d) < 1e-8 then
		if math.abs(o) > h then
			return 1, 0
		end
		return tMin, tMax
	end
	local a, b = (-h - o) / d, (h - o) / d
	if a > b then a, b = b, a end
	return math.max(tMin, a), math.min(tMax, b)
end

local function rayHit(origin, dir, part)
	local cf, s = part.CFrame, part.Size
	local o = cf:PointToObjectSpace(origin)
	local d = cf:VectorToObjectSpace(dir)
	local tMin, tMax = -math.huge, math.huge
	tMin, tMax = slab(o.X, d.X, s.X / 2 + PICK_PAD, tMin, tMax)
	tMin, tMax = slab(o.Y, d.Y, s.Y / 2 + PICK_PAD, tMin, tMax)
	tMin, tMax = slab(o.Z, d.Z, s.Z / 2 + PICK_PAD, tMin, tMax)
	if tMax >= tMin and tMax >= 0 then
		return math.max(tMin, 0)
	end
	return nil
end

local function isInteractive(part)
	return part:FindFirstChildOfClass("TouchTransmitter") ~= nil
		or part:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
		or part:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
end

local function worldRay(screenPos)
	local cam = workspace.CurrentCamera
	local ray = cam:ScreenPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	return cam, ray, result
end

local function findPicks(screenPos)
	local cam, ray, result = worldRay(screenPos)
	local tap = Vector2.new(screenPos.X, screenPos.Y)

	-- benda padat yang kelihatan membatasi jarak, biar item di balik tembok gak kepilih
	local limit = 1000
	if result then
		local hit = result.Instance
		if hit:IsA("Terrain") or (hit.CanCollide and hit.Transparency < 0.5) then
			limit = result.Distance + 6
		end
	end

	local found = {}
	local character = player.Character
	for _, inst in ipairs(workspace:GetDescendants()) do
		if not inst:IsA("BasePart") or inst:IsA("Terrain") then
			continue
		end
		if character and inst:IsDescendantOf(character) then
			continue
		end

		local size = inst.Size
		local big = math.max(size.X, size.Y, size.Z) > BIG_SIZE
		local t = rayHit(ray.Origin, ray.Direction, inst)
		local onRay = t ~= nil and t <= limit
		local near = false

		if not onRay and not big then
			local sp, visible = cam:WorldToScreenPoint(inst.Position)
			if visible and sp.Z <= limit and (Vector2.new(sp.X, sp.Y) - tap).Magnitude <= PICK_SCREEN then
				near = true
				t = sp.Z
			end
		end

		if (onRay or near) and not isPlayerPart(inst) and not inst:FindFirstAncestorOfClass("Tool") then
			local rank
			if big then
				rank = 4
			elseif isInteractive(inst) then
				rank = 1
			else
				rank = onRay and 2 or 3
			end
			table.insert(found, { part = inst, rank = rank, dist = t })
		end
	end

	table.sort(found, function(a, b)
		if a.rank ~= b.rank then
			return a.rank < b.rank
		end
		return a.dist < b.dist
	end)

	local out, seen = {}, {}
	for _, f in ipairs(found) do
		local m = describe(f.part)
		if not seen[m.key] then
			seen[m.key] = true
			table.insert(out, { part = f.part, mark = m })
			if #out >= MAX_PICKS then break end
		end
	end
	return out
end

-- kotak penanda part yang lagi dipilih (tetap muncul walau part-nya invisible)
local selection = mk("SelectionBox", {
	Color3 = PAL.ok,
	LineThickness = 0.08,
	SurfaceColor3 = PAL.ok,
	SurfaceTransparency = 0.7,
}, gui)

local function showPick()
	local p = picks[pickIndex]
	pickHolder.Visible = p ~= nil
	confirmHolder.Visible = p ~= nil
	selection.Adornee = p and p.part or nil
	if not p then
		return
	end
	pickVal.Text = pickIndex .. "/" .. #picks
	prevBtn.TextColor3 = pickIndex > 1 and PAL.text or PAL.muted
	nextBtn.TextColor3 = pickIndex < #picks and PAL.text or PAL.muted
	confirmVal.Text = p.mark.label
	confirmVal.TextColor3 = PAL.ok
end

local function clearPicks()
	table.clear(picks)
	pickIndex = 1
	showPick()
end

local function setMarking(mode)
	marking = mode
	clearPicks()
	paintFields()
	if mode == "item" then
		setStatus("Tap an item")
	elseif mode == "drop" then
		setStatus("Tap drop spot")
	elseif not running then
		setStatus("Idle")
	else
		setStatus("Working")
	end
end

-- ===================== DAFTAR =====================
local rows = {}

local function naturalKey(s)
	return (s:lower():gsub("%d+", function(d)
		return string.rep("0", math.max(0, 12 - #d)) .. d
	end))
end

local function sortRows()
	for i = #rows, 1, -1 do
		if not rows[i].frame.Parent then
			table.remove(rows, i)
		end
	end
	table.sort(rows, function(a, b) return a.key < b.key end)
	for i, row in ipairs(rows) do
		row.frame.LayoutOrder = i
	end
	listHolder.Visible = #rows > 0
end

local function addRow(text, onDelete)
	local frame = mk("Frame", {
		BackgroundColor3 = PAL.pill,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 20),
	}, listBox)
	corner(frame, 5)

	local lbl = mk("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextColor3 = PAL.text,
		TextSize = 10,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 6, 0, 0),
		Size = UDim2.new(1, -24, 1, 0),
	}, frame)

	local delBtn = mk("TextButton", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "x",
		TextColor3 = PAL.muted,
		TextSize = 12,
		Position = UDim2.new(1, -18, 0, 0),
		Size = UDim2.new(0, 18, 1, 0),
	}, frame)
	hover(delBtn,
		function() delBtn.TextColor3 = PAL.text end,
		function() delBtn.TextColor3 = PAL.muted end)

	local row = { frame = frame, label = lbl, key = naturalKey(text) }
	delBtn.MouseButton1Click:Connect(function()
		onDelete()
		frame:Destroy()
		sortRows()
		paintFields()
		saveConfig()
	end)

	table.insert(rows, row)
	sortRows()
	return row
end

local function addMark(m)
	if marks[m.key] then
		return false
	end
	marks[m.key] = m
	marksByBase[m.base] = marksByBase[m.base] or {}
	table.insert(marksByBase[m.base], m)

	m.row = addRow(m.label, function()
		marks[m.key] = nil
		local group = marksByBase[m.base]
		table.remove(group, table.find(group, m))
		if #group == 0 then
			marksByBase[m.base] = nil
		end
		rescanAll()
	end)

	rescanAll()
	paintFields()
	return true
end

local function setDrop(pos, name)
	if dropRow then
		dropRow.frame:Destroy()
		sortRows()
	end
	dropPos = pos
	dropName = name
	dropRow = addRow("Drop: " .. name, function()
		dropPos, dropName, dropRow = nil, nil, nil
	end)
	paintFields()
end

-- ===================== COLLECT =====================
local function getChar()
	local chr = player.Character
	local hum = chr and chr:FindFirstChildOfClass("Humanoid")
	local hrp = chr and chr:FindFirstChild("HumanoidRootPart")
	return chr, hum, hrp
end

local function alive(token)
	return running and collectToken == token and gui.Parent ~= nil
end

local function nearestItem(hrp)
	local now = os.clock()
	local best, bestMark, bestDist = nil, nil, math.huge
	local reason = nil
	for part, m in pairs(candidates) do
		if not part:IsDescendantOf(workspace) then
			candidates[part] = nil
		elseif not isGone(part, m) and (skipped[part] == nil or skipped[part] < now) then
			local d = (part.Position - hrp.Position).Magnitude
			if d < bestDist then
				local why = unsafeReason(part)
				if why then
					reason = why
				else
					best, bestMark, bestDist = part, m, d
				end
			end
		end
	end
	return best, bestMark, reason
end

local function touch(part, hrp)
	local chr = hrp.Parent
	if typeof(firetouchinterest) == "function" and chr then
		local parts = {}
		for _, p in ipairs(chr:GetChildren()) do
			if p:IsA("BasePart") then
				table.insert(parts, p)
			end
		end
		for _, p in ipairs(parts) do
			pcall(firetouchinterest, p, part, 0)
		end
		RunService.Heartbeat:Wait()
		for _, p in ipairs(parts) do
			pcall(firetouchinterest, p, part, 1)
		end
	end
	local click = part:FindFirstChildWhichIsA("ClickDetector", true)
	if click and typeof(fireclickdetector) == "function" then
		pcall(fireclickdetector, click)
	end
	local prompt = part:FindFirstChildWhichIsA("ProximityPrompt", true)
		or (part.Parent and part.Parent ~= workspace
			and part.Parent:FindFirstChildWhichIsA("ProximityPrompt", true))
	if prompt and typeof(fireproximityprompt) == "function" then
		pcall(fireproximityprompt, prompt)
	end
end

local function teleport(hrp, pos)
	local chr = hrp.Parent
	local hum = chr and chr:FindFirstChildOfClass("Humanoid")
	if hum and hum.SeatPart then
		hum.Sit = false
		task.wait(0.1)
	end
	hrp.Anchored = false
	hrp.CFrame = CFrame.new(pos)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
end

-- balik ke tempat yang pasti aman: drop, atau tempat START
local function goSafe(hrp)
	local pos = dropPos and (dropPos + Vector3.new(0, 3, 0)) or startPos
	if hrp and pos then
		teleport(hrp, pos)
	end
end

-- hasil: true = keambil, false = belum, "danger" = berbahaya
local function collectItem(part, m, token)
	local _, hum, hrp = getChar()
	if not hrp or not hum then
		return false
	end

	local origin = part.Position
	local hadTouch = part:FindFirstChildOfClass("TouchTransmitter") ~= nil
	local couldTouch = part.CanTouch

	local function taken()
		return isGone(part, m)
			or (hadTouch and part:FindFirstChildOfClass("TouchTransmitter") == nil)
			or (couldTouch and not part.CanTouch)
			or (part.Position - origin).Magnitude > 6
	end

	local goal = origin + Vector3.new(0, 1.5, 0)
	local floorY = floorBelow(part) or (origin.Y - 10)

	-- jaring pengaman: kalau ternyata jatuh, langsung ditarik balik
	local function falling()
		local _, _, r = getChar()
		if r and r.Position.Y < floorY - 3 then
			goSafe(r)
			return true
		end
		return false
	end

	teleport(hrp, goal)
	hum:MoveTo(origin) -- sedikit gerak supaya Touched kepicu
	task.wait(SETTLE_TIME)

	local started = os.clock()
	local lastTouch = 0
	while os.clock() - started < PICK_TIMEOUT do
		if not alive(token) then
			return false
		end
		if falling() then
			return "danger"
		end
		if taken() then
			return true
		end
		if os.clock() - lastTouch > 0.35 then
			lastTouch = os.clock()
			local _, _, r = getChar()
			if r then
				touch(part, r)
			end
		end
		task.wait()
	end

	local _, _, r = getChar()
	if r and (r.Position - goal).Magnitude > 25 then
		flashStatus("Error: TP blocked")
	end
	return taken()
end

local function teleportToDrop()
	local _, _, hrp = getChar()
	if not dropPos or not hrp then
		return false
	end
	teleport(hrp, dropPos + Vector3.new(0, 3, 0))
	return true
end

local function collectLoop(token)
	local lastScan = 0
	local idleSince = nil
	local holding = false    -- ada item yang dicoba sejak setor terakhir
	local streak = 0         -- gagal ambil beruntun
	local canVanish = false  -- sudah pernah ada item yang hilang setelah diambil

	local function sell()
		setStatus("Selling")
		if teleportToDrop() then
			holding, streak = false, 0
			task.wait(DROP_WAIT)
			table.clear(skipped) -- item yang gagal tadi boleh dicoba lagi
		end
	end

	local function step()
		local _, hum, hrp = getChar()
		if not hrp or not hum or hum.Health <= 0 then
			setStatus("No character")
			task.wait(0.5)
			return
		end

		local part, m, reason = nearestItem(hrp)
		if part then
			idleSince = nil
			holding = true
			setStatus("Working")
			local result = collectItem(part, m, token)
			if result == true then
				canVanish = true
				streak = 0
				skipped[part] = os.clock() + DONE_TIME
			elseif alive(token) then
				skipped[part] = os.clock() + RETRY_TIME
				if result == "danger" then
					flashStatus("Skip: unsafe")
					task.wait(0.5)
				elseif canVanish then
					-- biasanya hilang tapi sekarang gak: kemungkinan tas penuh
					streak += 1
					if streak >= FAIL_SELL and dropPos then
						sell()
					end
				end
			end
			RunService.Heartbeat:Wait()
			return
		end

		setStatus(reason and ("Unsafe: " .. reason) or "Waiting items")
		idleSince = idleSince or os.clock()
		if os.clock() - idleSince >= IDLE_DROP then
			if holding and dropPos then
				sell()
			end
			-- ulang dari awal otomatis, sama seperti STOP lalu START
			idleSince = nil
			table.clear(skipped)
		end
		if os.clock() - lastScan >= RESCAN_TIME then
			lastScan = os.clock()
			scan()
		end
		task.wait(0.5)
	end

	scan()
	while alive(token) do
		-- kalau ada error, loop tetap jalan (detailnya di console F9)
		local ok, err = pcall(step)
		if not ok then
			warn("[AutoCollect] " .. tostring(err))
			setStatus("Error: see F9")
			scanning = false
			task.wait(1)
		end
	end
end

-- ===================== ANTI AFK =====================
-- Roblox menghitung idle dari input mouse/keyboard, bukan gerak karakter.
-- Jadi yang mencegah kick itu klik dari VirtualUser, lompat cuma variasi.
local okVU, VirtualUser = pcall(game.GetService, game, "VirtualUser")
local okCore, CoreGui = pcall(game.GetService, game, "CoreGui")

local function overButton(x, y)
	-- jangan di atas panel sendiri
	local p, s = root.AbsolutePosition, root.AbsoluteSize
	if x >= p.X - 10 and x <= p.X + s.X + 10 and y >= p.Y - 70 and y <= p.Y + s.Y + 70 then
		return true
	end
	local sources = { playerGui }
	if okCore then
		table.insert(sources, CoreGui)
	end
	for _, source in ipairs(sources) do
		local ok, list = pcall(function()
			return source:GetGuiObjectsAtPosition(x, y)
		end)
		if ok then
			for _, obj in ipairs(list) do
				if obj:IsA("GuiButton") or obj:IsA("TextBox") then
					return true
				end
			end
		end
	end
	return false
end

-- titik acak di area tengah layar yang gak ada tombolnya
local function freeSpot(size)
	for _ = 1, 15 do
		local x = math.random(math.floor(size.X * 0.3), math.floor(size.X * 0.7))
		local y = math.random(math.floor(size.Y * 0.3), math.floor(size.Y * 0.65))
		-- dicek dua kali karena tinggi topbar bisa bikin koordinat geser
		if not overButton(x, y) and not overButton(x, y - 58) then
			return Vector2.new(x, y)
		end
	end
	return Vector2.new(0, 0)
end

-- klik KANAN: dihitung sebagai input, tapi gak mencet tombol atau pakai tool
local function randomClick()
	local cam = workspace.CurrentCamera
	if not okVU or not cam then
		return
	end
	local spot = freeSpot(cam.ViewportSize)
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:Button2Down(spot, cam.CFrame)
		task.wait(0.1)
		VirtualUser:Button2Up(spot, cam.CFrame)
	end)
end

local function randomJump()
	local chr = player.Character
	local hum = chr and chr:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 and not hum.SeatPart and hum.FloorMaterial ~= Enum.Material.Air then
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end

local function antiAfk(token)
	local nextClick = os.clock() + math.random(CLICK_MIN, CLICK_MAX)
	local nextJump = os.clock() + math.random(JUMP_MIN, JUMP_MAX)
	while running and collectToken == token and gui.Parent do
		if os.clock() >= nextClick then
			nextClick = os.clock() + math.random(CLICK_MIN, CLICK_MAX)
			randomClick()
		end
		if os.clock() >= nextJump then
			nextJump = os.clock() + math.random(JUMP_MIN, JUMP_MAX)
			randomJump()
		end
		task.wait(1)
	end
end

-- cadangan: Roblox sendiri yang bilang kita idle
track(player.Idled:Connect(function()
	if running then
		randomClick()
	end
end))

local function setRunning(on)
	running = on
	collectToken += 1
	paintMain()
	local _, _, hrp = getChar()
	if on then
		startPos = hrp and hrp.Position
		table.clear(skipped)
		setStatus("Working")
		task.spawn(collectLoop, collectToken)
		task.spawn(antiAfk, collectToken)
	else
		setStatus("Idle")
	end
end

-- ===================== TOMBOL & INPUT =====================
local function toggleRun()
	if not running and next(marks) == nil then
		flashStatus("Error: no item")
		return
	end
	if not running and marking then
		setMarking(nil)
	end
	setRunning(not running)
end

mainBtn.MouseButton1Click:Connect(toggleRun)
miniRun.MouseButton1Click:Connect(toggleRun)

track(UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == HOTKEY and not UserInputService:GetFocusedTextBox() then
		toggleRun()
	end
end))

itemBox.MouseButton1Click:Connect(function()
	setMarking(marking ~= "item" and "item" or nil)
end)


dropBtn.MouseButton1Click:Connect(function()
	setMarking(marking ~= "drop" and "drop" or nil)
end)

tpBtn.MouseButton1Click:Connect(function()
	if not teleportToDrop() then
		flashStatus("Error: no drop")
	end
end)

prevBtn.MouseButton1Click:Connect(function()
	if pickIndex > 1 then
		pickIndex -= 1
		showPick()
	end
end)

nextBtn.MouseButton1Click:Connect(function()
	if pickIndex < #picks then
		pickIndex += 1
		showPick()
	end
end)

confirmBox.MouseButton1Click:Connect(function()
	local p = picks[pickIndex]
	if not p then
		return
	end
	local added = addMark(p.mark)
	setMarking(nil)
	flashStatus(added and "Done" or "Already added")
	saveConfig()
end)

local tapInput, tapStart = nil, nil

local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

track(UserInputService.InputBegan:Connect(function(input, processed)
	if marking and not processed and isPointer(input) then
		tapInput, tapStart = input, input.Position
	end
end))

track(UserInputService.InputEnded:Connect(function(input)
	if not tapStart or not isPointer(input) then
		return
	end
	if input.UserInputType == Enum.UserInputType.Touch and input ~= tapInput then
		return
	end
	local start = tapStart
	tapInput, tapStart = nil, nil
	if not marking or (input.Position - start).Magnitude > TAP_SLOP then
		return
	end

	if marking == "item" then
		picks = findPicks(input.Position)
		pickIndex = 1
		showPick()
		setStatus(#picks > 0 and "Pick, then add" or "Error: no part")
	else
		local _, _, result = worldRay(input.Position)
		if not result or isPlayerPart(result.Instance) then
			return
		end
		local target = result.Instance
		setDrop(result.Position, target:IsA("Terrain") and "Terrain" or target.Name)
		setMarking(nil)
		saveConfig()
	end
end))

-- jumlah item yang kedeteksi per tanda: "Coin [12]"
task.spawn(function()
	while gui.Parent do
		local counts = {}
		for part, m in pairs(candidates) do
			if part:IsDescendantOf(workspace) and not isGone(part, m) then
				counts[m] = (counts[m] or 0) + 1
			end
		end
		for _, m in pairs(marks) do
			m.row.label.Text = m.label .. " [" .. (counts[m] or 0) .. "]"
		end
		task.wait(1)
	end
end)

-- ===================== SIMPAN =====================
local CONFIG_DIR = "KaylCollect"
local canSave = typeof(writefile) == "function"
	and typeof(readfile) == "function"
	and typeof(isfile) == "function"

local CONFIG_FILE
do
	local hasDir = false
	if canSave and typeof(isfolder) == "function" and typeof(makefolder) == "function" then
		local ok, exists = pcall(isfolder, CONFIG_DIR)
		if ok and not exists then
			pcall(makefolder, CONFIG_DIR)
			ok, exists = pcall(isfolder, CONFIG_DIR)
		end
		hasDir = ok and exists
	end
	CONFIG_FILE = (hasDir and (CONFIG_DIR .. "/config_") or (CONFIG_DIR .. "_config_"))
		.. tostring(game.PlaceId) .. ".json"
end

saveConfig = function()
	if not canSave then
		return
	end
	local items = {}
	for _, m in pairs(marks) do
		local copy = table.clone(m)
		copy.row = nil
		table.insert(items, copy)
	end
	local p = root.Position
	local data = {
		version = 2,
		items = items,
		drop = dropPos and { dropPos.X, dropPos.Y, dropPos.Z } or nil,
		dropName = dropName,
		panel = { p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset },
	}
	local ok, json = pcall(HttpService.JSONEncode, HttpService, data)
	if ok then
		pcall(writefile, CONFIG_FILE, json)
	end
end

local function loadConfig()
	if not canSave then
		return
	end
	local okF, exists = pcall(isfile, CONFIG_FILE)
	if not (okF and exists) then
		return
	end
	local okR, raw = pcall(readfile, CONFIG_FILE)
	if not okR or type(raw) ~= "string" or raw == "" then
		return
	end
	local okD, data = pcall(HttpService.JSONDecode, HttpService, raw)
	if not okD or type(data) ~= "table" then
		return
	end

	if type(data.items) == "table" then
		if data.version == 2 then
			for _, m in ipairs(data.items) do
				if type(m) == "table" and type(m.key) == "string" and type(m.base) == "string" then
					addMark(m)
				end
			end
		else -- format lama: { [nama] = visible }
			for name, visible in pairs(data.items) do
				if type(name) == "string" then
					addMark({
						key = name, name = name, label = name, base = (baseOf(name)),
						exact = true, visible = visible ~= false,
					})
				end
			end
		end
	end
	if type(data.drop) == "table" and #data.drop == 3 then
		setDrop(Vector3.new(data.drop[1], data.drop[2], data.drop[3]), tostring(data.dropName or "Drop"))
	end
	-- posisi panel versi lama pakai anchor kiri, jadi gak dipakai
	local panel = data.panel
	if data.version == 2 and type(panel) == "table" and #panel == 4 then
		root.Position = UDim2.new(panel[1], panel[2], panel[3], panel[4])
	end
end

loadConfig()
rescanAll()
paintMain()
paintFields()
setStatus(canSave and "Idle" or "Error: no save")

-- ===================== DRAG, MINIMIZE, CLOSE =====================
do
	local dragging, dragStart, startPos

	header.InputBegan:Connect(function(input)
		if isPointer(input) then
			dragging = true
			dragStart = input.Position
			startPos = root.Position
			local conn
			conn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					conn:Disconnect()
					dragging = false
					if root.Position ~= startPos then
						saveConfig()
					end
				end
			end)
		end
	end)

	track(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			root.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end))
end

minBtn.MouseButton1Click:Connect(function()
	body.Visible = not body.Visible
	miniRun.Visible = not body.Visible
	-- versi dipendekkan supaya gak menabrak tombol START / STOP
	versionLbl.Size = body.Visible and UDim2.new(1, -34, 1, 0) or UDim2.new(1, -80, 1, 0)
	if not body.Visible and marking then
		setMarking(nil)
	end
end)

closeBtn.MouseButton1Click:Connect(function()
	setRunning(false)
	marking = nil
	for _, conn in ipairs(connections) do
		conn:Disconnect()
	end
	gui:Destroy()
end)

-- ===================== INTRO =====================
pcall(function()
	StarterGui:SetCore("SendNotification", {
		Title = META.title,
		Text = "by " .. META.author,
		Duration = 4,
	})
end)

task.spawn(function()
	local introGui = newScreenGui("AutoCollectIntro_SCFYL", { IgnoreGuiInset = true })

	local holder = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.4),
		Position = UDim2.new(0.5, 0, 0.4, 0),
		Size = UDim2.new(0, 500, 0, 70),
		BackgroundTransparency = 1,
	}, introGui)

	local function introText(text, size, y)
		local lbl = mk("TextLabel", {
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			Text = text,
			TextColor3 = PAL.text,
			TextSize = size,
			Position = UDim2.new(0, 0, 0, y),
			Size = UDim2.new(1, 0, 0, size + 6),
		}, holder)
		local s = mk("UIStroke", {
			Color = PAL.introOutline,
			Thickness = 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		}, lbl)
		return lbl, s
	end

	local titleLbl, titleStroke = introText(META.title, 28, 0)
	local subLbl, subStroke = introText(META.version, 20, 40)
	titleLbl.MaxVisibleGraphemes = 0
	subLbl.TextTransparency = 1
	subStroke.Transparency = 1

	for i = 1, #META.title do
		titleLbl.MaxVisibleGraphemes = i
		task.wait(0.07)
	end

	tw(subLbl, 0.4, { TextTransparency = 0, Position = UDim2.new(0, 0, 0, 36) })
	tw(subStroke, 0.4, { Transparency = 0 }).Completed:Wait()
	task.wait(1.1)

	tw(titleLbl, 0.3, { TextTransparency = 1 })
	tw(titleStroke, 0.3, { Transparency = 1 })
	tw(subLbl, 0.3, { TextTransparency = 1 })
	tw(subStroke, 0.3, { Transparency = 1 }).Completed:Wait()
	introGui:Destroy()

	if gui.Parent then
		local target = root.Position
		root.Position = target + UDim2.new(0, 0, 0, 16)
		root.Visible = true
		tw(root, 0.4, { GroupTransparency = 0, Position = target }, Enum.EasingStyle.Back)
	end
end)