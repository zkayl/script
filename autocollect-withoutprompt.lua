--[==[
 _  __    _    __   __ _
| |/ /   / \   \ \ / /| |
| ' /   / _ \   \ V / | |
| . \  / ___ \   | |  | |___
|_|\_\/_/   \_\  |_|  |_____|

 [+] script   : AUTO COLLECT SC (tanpa prompt)
 [+] coded by : Kayl
 [+] version  : 2.5.0 (auto setor saat penuh, list urut natural)
]==]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local COLOR = {
	bg      = Color3.fromRGB(16, 16, 16),
	stroke  = Color3.fromRGB(44, 44, 44),
	panel   = Color3.fromRGB(26, 26, 26),
	button  = Color3.fromRGB(34, 34, 34),
	hover   = Color3.fromRGB(50, 50, 50),
	text    = Color3.fromRGB(235, 235, 235),
	dim     = Color3.fromRGB(115, 115, 115),
	onBg    = Color3.fromRGB(240, 240, 240),
	onText  = Color3.fromRGB(15, 15, 15),
}

local WALK_TIMEOUT = 5   -- maksimal nunggu 1 item keambil setelah jalan masuk box (detik)
local OUTSIDE_GAP = 4    -- jarak teleport di luar box (stud)
local SKIP_TIME = 60     -- item/box yang udah diambil gak didatengin lagi selama ini (detik)
local DROP_WAIT = 1.5    -- lama diam di drop biar barang kesetor (detik)
local IDLE_DROP = 2      -- kalau item habis tapi masih bawa barang, setor setelah ini (detik)
local DROP_RETRY = 3     -- kalau habis setor tas masih penuh, TP ke drop lagi setelah ini (detik)
local COUNT_MAX = 30     -- kapasitas tas di game; counter x/y yang y-nya beda diabaikan (nil = terima semua)

local state = { collect = false }
local settings = { limit = 30 }

local function create(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do
		obj[k] = v
	end
	obj.Parent = parent
	return obj
end

local function round(obj, radius)
	create("UICorner", { CornerRadius = UDim.new(0, radius) }, obj)
end

local function makeButton(parent, text, position, size)
	local b = create("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = COLOR.button,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextColor3 = COLOR.text,
		TextSize = 12,
		Position = position,
		Size = size,
	}, parent)
	round(b, 6)

	b.MouseEnter:Connect(function()
		if not b:GetAttribute("On") then
			b.BackgroundColor3 = COLOR.hover
		end
	end)
	b.MouseLeave:Connect(function()
		if not b:GetAttribute("On") then
			b.BackgroundColor3 = COLOR.button
		end
	end)
	return b
end

local function setToggle(btn, on)
	btn:SetAttribute("On", on)
	btn.BackgroundColor3 = on and COLOR.onBg or COLOR.button
	btn.TextColor3 = on and COLOR.onText or COLOR.text
end

local function getChar()
	local chr = player.Character
	local hum = chr and chr:FindFirstChildOfClass("Humanoid")
	local root = chr and chr:FindFirstChild("HumanoidRootPart")
	return chr, hum, root
end

for _, name in ipairs({ "AutoCollectGui_SCFYL", "AutoCollectIntro_SCFYL" }) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local gui = create("ScreenGui", {
	Name = "AutoCollectGui_SCFYL",
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ResetOnSpawn = false,
}, playerGui)

local WIDTH = 230
local HEADER = 30
local FULL_SIZE = UDim2.new(0, WIDTH, 0, 310)
local MINI_SIZE = UDim2.new(0, WIDTH, 0, HEADER + 22)

local frame = create("Frame", {
	Name = "Main",
	Active = true,
	BackgroundColor3 = COLOR.bg,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
	Position = UDim2.new(0.08, 0, 0.3, 0),
	Size = FULL_SIZE,
}, gui)
round(frame, 10)
create("UIStroke", { Color = COLOR.stroke, Thickness = 1 }, frame)

local header = create("Frame", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, HEADER),
}, frame)

create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "AUTO COLLECT",
	TextColor3 = COLOR.text,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.new(0, 12, 0, 0),
	Size = UDim2.new(0, 120, 0, HEADER),
}, header)

local function headerButton(text, xOffset, size)
	local b = create("TextButton", {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextColor3 = COLOR.dim,
		TextSize = size or 15,
		Position = UDim2.new(1, xOffset, 0, 4),
		Size = UDim2.new(0, 22, 0, 22),
	}, header)
	b.MouseEnter:Connect(function() b.TextColor3 = COLOR.text end)
	b.MouseLeave:Connect(function()
		if not b:GetAttribute("On") then
			b.TextColor3 = COLOR.dim
		end
	end)
	return b
end

local closeBtn = headerButton("×", -28, 17)
local miniBtn  = headerButton("–", -50)
local infoBtn  = headerButton("i", -72, 13)

local divider = create("Frame", {
	BackgroundColor3 = COLOR.stroke,
	BorderSizePixel = 0,
	Position = UDim2.new(0, 0, 0, HEADER),
	Size = UDim2.new(1, 0, 0, 1),
}, frame)

local miniStatus = create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	Text = "Idle | 0/10",
	TextColor3 = COLOR.dim,
	TextScaled = true,
	TextWrapped = false,
	TextXAlignment = Enum.TextXAlignment.Center,
	Visible = false,
	Position = UDim2.new(0, 12, 0, HEADER + 2),
	Size = UDim2.new(1, -24, 0, 14),
}, frame)
create("UITextSizeConstraint", { MaxTextSize = 10, MinTextSize = 7 }, miniStatus)

local body = create("Frame", {
	Name = "Body",
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 10, 0, HEADER + 8),
	Size = UDim2.new(1, -20, 1, -(HEADER + 16)),
}, frame)

local ROW = 28

local function section(y, text)
	create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextColor3 = COLOR.dim,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 2, 0, y),
		Size = UDim2.new(1, 0, 0, 14),
	}, body)
end

section(0, "MARK")
local itemBtn = makeButton(body, "+ITEM", UDim2.new(0, 0, 0, 16), UDim2.new(0, 102, 0, ROW))
local dropBtn = makeButton(body, "+DROP", UDim2.new(0, 108, 0, 16), UDim2.new(0, 102, 0, ROW))

section(52, "COLLECT")
local collectBtn = makeButton(body, "AUTO", UDim2.new(0, 0, 0, 68), UDim2.new(0, 100, 0, ROW))

local tpBtn = makeButton(body, "TP DROP", UDim2.new(0, 106, 0, 68), UDim2.new(0, 104, 0, ROW))

local counterLabel = create("TextLabel", {
	BackgroundColor3 = COLOR.panel,
	BorderSizePixel = 0,
	Font = Enum.Font.GothamBold,
	Text = "Sentuh: 0",
	TextColor3 = COLOR.text,
	TextSize = 11,
	Position = UDim2.new(0, 0, 0, 102),
	Size = UDim2.new(0, 80, 0, 22),
}, body)
round(counterLabel, 6)

local statusLabel = create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	Text = "Idle",
	TextColor3 = COLOR.dim,
	TextSize = 10,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.new(0, 88, 0, 102),
	Size = UDim2.new(1, -88, 0, 22),
}, body)

section(132, "LIST")
local list = create("ScrollingFrame", {
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = COLOR.dim,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	Position = UDim2.new(0, 0, 0, 150),
	Size = UDim2.new(1, 0, 1, -150),
}, body)
create("UIListLayout", {
	Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, list)

local INFO = {
	{ "+ITEM", "Tekan, lalu tap item di map. Semua part dengan nama yang sama ikut ditandai. Bisa nandain beberapa jenis item." },
	{ "+DROP", "Tekan, lalu tap tempat setor di map. Ini cuma nandain posisi." },
	{ "AUTO", "Mulai / stop. Karakter teleport di luar box item terdekat, lalu jalan masuk. Kalau tas penuh (x/10 Pakete), otomatis teleport ke drop yang udah ditandai buat setor, lalu lanjut ambil lagi. Tandai +DROP dulu." },
	{ "TP DROP", "Teleport ke tempat drop yang udah ditandai. Pakai manual kapan aja kamu mau setor." },
	{ "PAKETE x/10", "Dibaca langsung dari tulisan counter di game. Kalau gak ketemu, tampil jumlah item yang dicoba script." },
	{ "×", "Di list: hapus tanda item atau drop itu." },
	{ "SIMPAN", "Tanda item, drop, dan posisi panel otomatis tersimpan." },
}

local infoView = create("ScrollingFrame", {
	Name = "Info",
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = COLOR.dim,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	Position = body.Position,
	Size = UDim2.new(1, -20, 1, -(HEADER + 16 + 24)),
}, frame)
create("UIListLayout", {
	Padding = UDim.new(0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, infoView)

for i, entry in ipairs(INFO) do
	create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		RichText = true,
		Text = string.format('<b><font color="#EBEBEB">%s</font></b>\n%s', entry[1], entry[2]),
		TextColor3 = COLOR.dim,
		TextSize = 11,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = i,
		Size = UDim2.new(1, -8, 0, 0),
	}, infoView)
end

local footerLine = create("Frame", {
	BackgroundColor3 = COLOR.stroke,
	BorderSizePixel = 0,
	Visible = false,
	Position = UDim2.new(0, 0, 1, -26),
	Size = UDim2.new(1, 0, 0, 1),
}, frame)

local footer = create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	Text = "Script by Kayl",
	TextColor3 = COLOR.dim,
	TextSize = 10,
	Visible = false,
	Position = UDim2.new(0, 0, 1, -25),
	Size = UDim2.new(1, 0, 0, 24),
}, frame)

local connections = {}
local function track(conn)
	table.insert(connections, conn)
	return conn
end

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

local saveConfig = function() end

do
	local dragging, dragStart, startPos

	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End and dragging then
					dragging = false
					if frame.Position ~= startPos then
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
			frame.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end))
end

local marked = {}
local candidates = {}
local skipped = setmetatable({}, { __mode = "k" })
local marking = nil
local collectToken = 0
local carried = 0
local dropPos = nil
local dropName = nil
local dropFrame = nil

local statusText = "Idle"

local gameCountStr = nil

local function refreshCounter()
	local text = gameCountStr and ("Pakete " .. gameCountStr) or ("Sentuh " .. carried)
	counterLabel.Text = text
	miniStatus.Text = statusText .. " | " .. text
end

local function setStatus(text)
	statusText = text
	statusLabel.Text = text
	refreshCounter()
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

local function matches(inst)
	return inst:IsA("BasePart")
		and marked[inst.Name] ~= nil
		and not isPlayerPart(inst)
		and inst:FindFirstAncestorOfClass("Tool") == nil
end

local function scan()
	local count = 0
	for _, inst in ipairs(workspace:GetDescendants()) do
		if matches(inst) then
			candidates[inst] = true
		end
		count += 1
		if count % 3000 == 0 then
			task.wait()
		end
	end
end

track(workspace.DescendantAdded:Connect(function(inst)
	if next(marked) and matches(inst) then
		candidates[inst] = true
	end
end))

local function isGone(part)
	if not part:IsDescendantOf(workspace) then
		return true
	end
	local info = marked[part.Name]
	return info ~= nil and info.visible and part.Transparency >= 1
end

local cooldowns = {}
local COOLDOWN_RADIUS = 4

local function onCooldown(part, now)
	local pos = part.Position
	for i = #cooldowns, 1, -1 do
		local c = cooldowns[i]
		if c.untilT <= now then
			table.remove(cooldowns, i)
		elseif (c.pos - pos).Magnitude <= COOLDOWN_RADIUS then
			return true
		end
	end
	return false
end

local function nearestItem(root)
	local now = os.clock()
	local best, bestDist = nil, math.huge
	for part in pairs(candidates) do
		if not part:IsDescendantOf(workspace) or marked[part.Name] == nil then
			candidates[part] = nil
		elseif not isGone(part) and (skipped[part] == nil or skipped[part] < now) and not onCooldown(part, now) then
			local d = (part.Position - root.Position).Magnitude
			if d < bestDist then
				best, bestDist = part, d
			end
		end
	end
	return best
end

local function charParts(chr)
	local parts = {}
	for _, p in ipairs(chr:GetChildren()) do
		if p:IsA("BasePart") then
			table.insert(parts, p)
		end
	end
	return parts
end

local function touch(part, root)
	local chr = root.Parent
	if typeof(firetouchinterest) == "function" and chr then
		local parts = charParts(chr)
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
		or (part.Parent and part.Parent:FindFirstChildWhichIsA("ProximityPrompt", true))
	if prompt and typeof(fireproximityprompt) == "function" then
		pcall(fireproximityprompt, prompt)
	end
end

local function teleport(root, pos)
	root.CFrame = CFrame.new(pos)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local countLabel = nil
local lastFind = 0

local function cleanText(t)
	return (t:gsub("<[^>]+>", ""))
end

local function parseCount(t)
	for a, b in cleanText(t):gmatch("(%d+)%s*/%s*(%d+)") do
		if not COUNT_MAX or tonumber(b) == COUNT_MAX then
			return tonumber(a), tonumber(b)
		end
	end
	return nil
end

local function nearPakete(inst)
	if cleanText(inst.Text):lower():find("pakete", 1, true) then
		return true
	end
	local parent = inst.Parent
	if parent then
		for _, o in ipairs(parent:GetDescendants()) do
			if (o:IsA("TextLabel") or o:IsA("TextButton")) and cleanText(o.Text):lower():find("pakete", 1, true) then
				return true
			end
		end
	end
	return false
end

local function findCountLabel()
	local fallback = nil
	for _, root in ipairs({ playerGui, player.Character }) do
		if root then
			for _, inst in ipairs(root:GetDescendants()) do
				if (inst:IsA("TextLabel") or inst:IsA("TextButton"))
					and not inst:IsDescendantOf(gui)
					and parseCount(inst.Text) then
					if nearPakete(inst) then
						return inst
					end
					fallback = fallback or inst
				end
			end
		end
	end
	return fallback
end

local function getCount()
	if not countLabel or not countLabel.Parent then
		countLabel = nil
		if os.clock() - lastFind > 1 then
			lastFind = os.clock()
			countLabel = findCountLabel()
		end
	end
	if countLabel then
		local n, m = parseCount(countLabel.Text)
		if n then
			gameCountStr = n .. "/" .. m
			refreshCounter()
			return n, m
		end
	end
	return nil
end

local function collectItem(part)
	local _, hum, root = getChar()
	if not root or not hum then
		return false
	end

	local before = getCount()

	local half = math.max(part.Size.X, part.Size.Z) / 2
	local dir = Vector3.new(1, 0, 0)
	local away = Vector3.new(root.Position.X - part.Position.X, 0, root.Position.Z - part.Position.Z)
	if away.Magnitude > 0.1 then
		dir = away.Unit
	end
	local startPos = part.Position + dir * (half + OUTSIDE_GAP) + Vector3.new(0, 3, 0)

	teleport(root, startPos)
	task.wait(0.15)

	local started = os.clock()
	local lastMove = 0
	while os.clock() - started < WALK_TIMEOUT do
		if not state.collect then
			return false
		end
		if isGone(part) then
			return true
		end
		local n = getCount()
		if before and n and n > before then
			return true
		end

		local _, h, r = getChar()
		if not r or not h then
			break
		end
		if os.clock() - lastMove > 0.5 then
			lastMove = os.clock()
			h:MoveTo(part.Position)
		end
		task.wait(0.05)
	end
	return false
end

local function teleportToDrop()
	if not dropPos then
		return false
	end
	local _, _, root = getChar()
	if not root then
		return false
	end
	teleport(root, dropPos + Vector3.new(0, 3, 0))
	return true
end

local function collectLoop(token)
	scan()
	local lastDropTP = 0

	while state.collect and collectToken == token do
		local _, hum, root = getChar()
		if not root or not hum or hum.Health <= 0 then
			setStatus("Nunggu karakter")
			task.wait(0.5)
			continue
		end

		local n, max = getCount()
		-- penuh: pakai counter game, kalau gak ketemu pakai hitungan script (settings.limit)
		local full = (n and max and n >= max) or (n == nil and carried >= settings.limit)

		if full then
			if dropPos then
				if os.clock() - lastDropTP >= DROP_RETRY then
					lastDropTP = os.clock()
					setStatus("Penuh - setor ke drop")
					teleportToDrop()
					carried = 0
					refreshCounter()
					task.wait(DROP_WAIT)
				else
					setStatus("Nunggu setor")
					task.wait(0.3)
				end
			else
				setStatus("Penuh - tandai DROP")
				task.wait(0.5)
			end
			continue
		end

		local part = nearestItem(root)
		if part then
			setStatus("Ambil " .. part.Name)
			local pos = part.Position
			if collectItem(part) then
				carried += 1
			end
			refreshCounter()
			skipped[part] = os.clock() + SKIP_TIME
			table.insert(cooldowns, { pos = pos, untilT = os.clock() + SKIP_TIME })
			RunService.Heartbeat:Wait()
		else
			setStatus("Nunggu item muncul")
			task.wait(0.5)
		end
	end
end

local function stopCollect()
	state.collect = false
	collectToken += 1
	setToggle(collectBtn, false)
	setStatus("Idle")
end

local function flashText(btn, text, normal)
	btn.Text = text
	task.delay(1.2, function()
		btn.Text = normal
	end)
end

collectBtn.MouseButton1Click:Connect(function()
	if state.collect then
		stopCollect()
		return
	end

	if next(marked) == nil then
		flashText(collectBtn, "MARK ITEM", "AUTO")
		return
	end
	state.collect = true
	collectToken += 1
	carried = 0
	table.clear(cooldowns)
	setToggle(collectBtn, true)
	setStatus("Mulai")
	task.spawn(collectLoop, collectToken)
end)

tpBtn.MouseButton1Click:Connect(function()
	if not teleportToDrop() then
		flashText(tpBtn, "MARK DROP", "TP DROP")
	end
end)

local listEntries = {}

-- "hitbox_9" -> "hitbox_000000000009" supaya angka diurutkan sebagai angka
local function naturalKey(s)
	return (s:lower():gsub("%d+", function(d)
		return string.rep("0", math.max(0, 12 - #d)) .. d
	end))
end

local function sortList()
	-- buang entry yang frame-nya sudah dihapus
	for i = #listEntries, 1, -1 do
		if not listEntries[i].frame.Parent then
			table.remove(listEntries, i)
		end
	end

	table.sort(listEntries, function(a, b)
		return a.key < b.key
	end)

	for i, entry in ipairs(listEntries) do
		entry.frame.LayoutOrder = i
	end
end

local function addListItem(text, onDelete)
	local item = create("Frame", {
		BackgroundColor3 = COLOR.panel,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -6, 0, 26),
	}, list)
	round(item, 6)

	create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = text,
		TextColor3 = COLOR.text,
		TextSize = 11,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 8, 0, 0),
		Size = UDim2.new(1, -56, 1, 0),
	}, item)

	local delBtn = makeButton(item, "×", UDim2.new(1, -46, 0, 3), UDim2.new(0, 40, 0, 20))
	delBtn.TextSize = 14
	delBtn.MouseButton1Click:Connect(function()
		onDelete()
		item:Destroy()
		sortList()
		saveConfig()
	end)

	table.insert(listEntries, { frame = item, key = naturalKey(text) })
	sortList()

	return item
end

local function setMarking(mode)
	marking = mode

	setToggle(itemBtn, mode == "item")
	itemBtn.Text = mode == "item" and "TAP" or "+ITEM"

	setToggle(dropBtn, mode == "drop")
	dropBtn.Text = mode == "drop" and "TAP" or "+DROP"
end

itemBtn.MouseButton1Click:Connect(function()
	setMarking(marking == "item" and nil or "item")
end)

dropBtn.MouseButton1Click:Connect(function()
	setMarking(marking == "drop" and nil or "drop")
end)

local function addMark(name, visible)
	if marked[name] then return end

	marked[name] = { visible = visible }

	addListItem("Item: " .. name, function()
		marked[name] = nil
		for part in pairs(candidates) do
			if part.Name == name then
				candidates[part] = nil
			end
		end
	end)

	if state.collect then
		task.spawn(scan)
	end
end

local function setDrop(pos, name)
	if dropFrame then
		dropFrame:Destroy()
	end

	dropPos = pos
	dropName = name

	dropFrame = addListItem(string.format("Drop: %s (%d, %d, %d)", name, pos.X, pos.Y, pos.Z), function()
		dropPos = nil
		dropName = nil
		dropFrame = nil
	end)
end

track(UserInputService.InputBegan:Connect(function(input, processed)
	if not marking then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if processed then return end

	local cam = workspace.CurrentCamera
	local inset = GuiService:GetGuiInset()
	local ray = cam:ViewportPointToRay(input.Position.X + inset.X, input.Position.Y + inset.Y)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }

	local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	if not result then
		return
	end
	local target = result.Instance

	if marking == "item" then
		if target and target:IsA("BasePart") and not target:IsA("Terrain") and not isPlayerPart(target) then
			addMark(target.Name, target.Transparency < 1)
			setMarking(nil)
			saveConfig()
		end
	elseif marking == "drop" then
		if target and isPlayerPart(target) then
			return
		end
		local name = (target and not target:IsA("Terrain")) and target.Name or "Tanah"
		setDrop(result.Position, name)
		setMarking(nil)
		saveConfig()
	end
end))

saveConfig = function()
	if not canSave then
		return
	end
	local items = {}
	for name, info in pairs(marked) do
		items[name] = info.visible
	end
	local p = frame.Position
	local data = {
		version = 1,
		items = items,
		drop = dropPos and { dropPos.X, dropPos.Y, dropPos.Z } or nil,
		dropName = dropName,
		limit = settings.limit,
		panel = { p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset },
	}
	local ok, json = pcall(HttpService.JSONEncode, HttpService, data)
	if ok then
		pcall(writefile, CONFIG_FILE, json)
	end
end

local function loadConfig()
	if not canSave then
		return false
	end
	local okF, exists = pcall(isfile, CONFIG_FILE)
	if not (okF and exists) then
		return false
	end
	local okR, raw = pcall(readfile, CONFIG_FILE)
	if not okR or type(raw) ~= "string" or raw == "" then
		return false
	end
	local okD, data = pcall(HttpService.JSONDecode, HttpService, raw)
	if not okD or type(data) ~= "table" then
		return false
	end

	if type(data.items) == "table" then
		for name, visible in pairs(data.items) do
			if type(name) == "string" then
				addMark(name, visible ~= false)
			end
		end
	end
	if type(data.drop) == "table" and #data.drop == 3 then
		setDrop(Vector3.new(data.drop[1], data.drop[2], data.drop[3]), tostring(data.dropName or "Drop"))
	end
	local panel = data.panel
	if type(panel) == "table" and #panel == 4 then
		frame.Position = UDim2.new(panel[1], panel[2], panel[3], panel[4])
	end
	return true
end

if not canSave then
	setStatus("Executor gak support simpan")
elseif loadConfig() then
	setStatus("Config dimuat")
else
	refreshCounter()
end

local minimized = false
local showingInfo = false

local function refreshView()
	body.Visible = not minimized and not showingInfo
	infoView.Visible = not minimized and showingInfo
	footer.Visible = not minimized and showingInfo
	footerLine.Visible = not minimized and showingInfo
	divider.Visible = not minimized
	miniStatus.Visible = minimized
	frame.Size = minimized and MINI_SIZE or FULL_SIZE

	infoBtn.Visible = not minimized
	infoBtn:SetAttribute("On", showingInfo)
	infoBtn.TextColor3 = showingInfo and COLOR.text or COLOR.dim
	miniBtn.Text = minimized and "+" or "–"
end

infoBtn.MouseButton1Click:Connect(function()
	showingInfo = not showingInfo
	minimized = false
	refreshView()
end)

miniBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	refreshView()
end)

closeBtn.MouseButton1Click:Connect(function()
	stopCollect()
	setMarking(nil)
	for _, conn in ipairs(connections) do
		conn:Disconnect()
	end
	gui:Destroy()
end)

pcall(function()
	StarterGui:SetCore("SendNotification", {
		Title = "SCF-YL",
		Text = "by Kayl",
		Duration = 5,
	})
end)

task.spawn(function()
	local introGui = create("ScreenGui", {
		Name = "AutoCollectIntro_SCFYL",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)

	local intro = create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "Auto Collect by Kayl",
		TextColor3 = COLOR.onBg,
		TextSize = 36,
		TextTransparency = 1,
		TextStrokeColor3 = Color3.new(0, 0, 0),
		TextStrokeTransparency = 1,
		Position = UDim2.new(0.5, 0, 0.45, 0),
		Size = UDim2.new(0, 500, 0, 60),
	}, introGui)

	local tweenIn = TweenService:Create(
		intro,
		TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ TextTransparency = 0, TextStrokeTransparency = 0.5, Position = UDim2.new(0.5, 0, 0.5, 0) }
	)
	tweenIn:Play()
	tweenIn.Completed:Wait()

	task.wait(1.4)

	local tweenOut = TweenService:Create(
		intro,
		TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	)
	tweenOut:Play()
	tweenOut.Completed:Wait()

	introGui:Destroy()
	frame.Visible = true
end)