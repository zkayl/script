--[==[
 _  __    _    __   __ _     
| |/ /   / \   \ \ / /| |    
| ' /   / _ \   \ V / | |    
| . \  / ___ \   | |  | |___ 
|_|\_\/_/   \_\  |_|  |_____|

 [+] script   : EVENT LOGGER
 [+] coded by : Kayl
 [+] created  : 2026-12-01
 [+] version  : 1.2.2
]==]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local env = (typeof(getgenv) == "function" and getgenv()) or _G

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
	out     = Color3.fromRGB(255, 190, 110),
	inc     = Color3.fromRGB(130, 200, 255),
	dump    = Color3.fromRGB(150, 230, 150),
}

local state = { logging = false, paused = false, group = true }
local types = { OUT = true, IN = true, ATTR = true, VALUE = true, DUMP = true }
local MAX_ENTRIES = 300
local DUMP_JUNK = {
	"OriginalSize", "OriginalPosition", "AvatarPartScaleType", "RBXRefinementScale",
	"RBXOriginalAttachmentRotation", ".Animate.", ".Humanoid.Body", ".Humanoid.HeadScale", "RestCF",
}
local outReady = true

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

local function makeButton(parent, text, position, size, textSize)
	local b = create("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = COLOR.button,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextColor3 = COLOR.text,
		TextSize = textSize or 12,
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

for _, name in ipairs({ "RemoteLoggerGui_SCFYL", "RemoteLoggerIntro_SCFYL" }) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local gui = create("ScreenGui", {
	Name = "RemoteLoggerGui_SCFYL",
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ResetOnSpawn = false,
}, playerGui)

local WIDTH = 360
local HEADER = 30
local FULL_SIZE = UDim2.new(0, WIDTH, 0, 470)
local MINI_SIZE = UDim2.new(0, WIDTH, 0, HEADER)

local frame = create("Frame", {
	Name = "Main",
	Active = true,
	BackgroundColor3 = COLOR.bg,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
	Position = UDim2.new(0.08, 0, 0.18, 0),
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
	Text = "REMOTE LOGGER",
	TextColor3 = COLOR.text,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.new(0, 12, 0, 0),
	Size = UDim2.new(0, 140, 0, HEADER),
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

local body = create("Frame", {
	Name = "Body",
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 10, 0, HEADER + 8),
	Size = UDim2.new(1, -20, 1, -(HEADER + 16)),
}, frame)

local ROW = 28

local logBtn   = makeButton(body, "START LOG", UDim2.new(0, 0, 0, 0), UDim2.new(0, 84, 0, ROW), 11)
local pauseBtn = makeButton(body, "PAUSE", UDim2.new(0, 88, 0, 0), UDim2.new(0, 62, 0, ROW), 11)
local clearBtn = makeButton(body, "CLEAR", UDim2.new(0, 154, 0, 0), UDim2.new(0, 52, 0, ROW), 11)
local copyBtn  = makeButton(body, "COPY", UDim2.new(0, 210, 0, 0), UDim2.new(0, 40, 0, ROW), 11)
local saveBtn  = makeButton(body, "SAVE", UDim2.new(0, 254, 0, 0), UDim2.new(0, 40, 0, ROW), 11)
local dumpBtn  = makeButton(body, "DUMP", UDim2.new(0, 298, 0, 0), UDim2.new(0, 42, 0, ROW), 11)

local typeButtons = {}
local TYPE_LIST = { "OUT", "IN", "ATTR", "VALUE" }
for i, kind in ipairs(TYPE_LIST) do
	local b = makeButton(body, kind, UDim2.new(0, (i - 1) * 69, 0, 34), UDim2.new(0, 64, 0, ROW), 11)
	setToggle(b, true)
	typeButtons[kind] = b
end
local groupBtn = makeButton(body, "GROUP", UDim2.new(0, 276, 0, 34), UDim2.new(0, 64, 0, ROW), 11)
setToggle(groupBtn, true)

local function makeBox(placeholder, y)
	local box = create("TextBox", {
		BackgroundColor3 = COLOR.panel,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Font = Enum.Font.Gotham,
		PlaceholderText = placeholder,
		PlaceholderColor3 = COLOR.dim,
		Text = "",
		TextColor3 = COLOR.text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 0, 0, y),
		Size = UDim2.new(1, 0, 0, ROW),
	}, body)
	round(box, 6)
	create("UIPadding", { PaddingLeft = UDim.new(0, 8) }, box)
	return box
end

local filterBox = makeBox("Filter log...", 68)
local excludeBox = makeBox("Exclude (pisah koma): AnimStamp, MinasGolpe", 102)

local status = create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	Text = "Belum jalan",
	TextColor3 = COLOR.dim,
	TextSize = 11,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.new(0, 2, 0, 136),
	Size = UDim2.new(1, 0, 0, 16),
}, body)

local list = create("ScrollingFrame", {
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = COLOR.dim,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	Position = UDim2.new(0, 0, 0, 158),
	Size = UDim2.new(1, 0, 1, -158),
}, body)
create("UIListLayout", {
	Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, list)

local INFO = {
	{ "START LOG", "Mulai nyatet semua RemoteEvent dan RemoteFunction yang masuk ke client, remote yang client tembak ke server (FireServer / InvokeServer, lengkap dengan nama script pemanggilnya kalau executor support), plus perubahan Attribute dan nilai Value object di ReplicatedStorage atau Workspace." },
	{ "PAUSE", "Tahan pencatatan sementara tanpa ngosongin daftar. Klik lagi buat lanjut." },
	{ "CLEAR", "Kosongin daftar log yang udah tercatat." },
	{ "COPY", "Salin log yang lagi tampil (ngikutin filter, exclude, dan tombol tipe) ke clipboard, atau ke console kalau setclipboard nggak ada." },
	{ "SAVE", "Simpan log yang lagi tampil ke file .txt di folder workspace executor (butuh writefile)." },
	{ "DUMP", "Ambil snapshot semua Attribute dan Value yang lagi ada sekarang (hijau), nggak nunggu ada perubahan. Cocok buat flag yang nyala terus kayak perk atau buff. Cakupannya: Player kamu, ReplicatedStorage, anak langsung Workspace, dan karakter semua pemain. Isi Filter dulu (misal temper) biar hasilnya nggak banjir. Bisa dipakai walau log lagi berhenti." },
	{ "OUT / IN / ATTR / VALUE", "Tombol tipe. OUT = client ke server, IN = server ke client, ATTR = perubahan Attribute, VALUE = perubahan Value object. Klik buat sembunyiin / tampilin tipe itu." },
	{ "GROUP", "Baris yang persis sama dan beruntun digabung jadi satu dengan penanda xN, biar log nggak penuh sama spam." },
	{ "Filter log...", "Ketik kata kunci buat nyempitin daftar, misal isi \"pick\" cuma nampilin baris yang ada kata pick-nya." },
	{ "Exclude", "Kata kunci yang dibuang, pisah pakai koma, misal AnimStamp, MinasGolpe. Baris yang cocok langsung nggak dicatat sama sekali, jadi nggak makan jatah daftar." },
	{ "Catatan OUT", "Butuh hookmetamethod dan getnamecallmethod dari executor. Kalau nggak ada, tipe OUT nggak aktif dan statusnya diberi tahu." },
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

do
	local dragging, dragStart, startPos

	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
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

local entries = {}
local orderCounter = 0
local filterText = ""
local excludes = {}
local dirty = false
local follow = true

local function dump(value, depth)
	depth = depth or 0
	if depth > 2 then return "..." end

	local t = typeof(value)
	if t == "table" then
		local parts = {}
		local count = 0
		for k, v in pairs(value) do
			count += 1
			if count > 8 then
				table.insert(parts, "...")
				break
			end
			table.insert(parts, tostring(k) .. "=" .. dump(v, depth + 1))
		end
		return "{" .. table.concat(parts, ", ") .. "}"
	elseif t == "string" then
		return string.format("%q", value)
	elseif t == "number" then
		if value % 1 == 0 then
			return tostring(value)
		end
		return string.format("%.3f", value)
	elseif t == "Vector3" then
		return string.format("Vector3(%.2f, %.2f, %.2f)", value.X, value.Y, value.Z)
	elseif t == "Vector2" then
		return string.format("Vector2(%.2f, %.2f)", value.X, value.Y)
	elseif t == "CFrame" then
		local p = value.Position
		return string.format("CFrame(%.2f, %.2f, %.2f)", p.X, p.Y, p.Z)
	elseif t == "Instance" then
		local ok, full = pcall(function() return value:GetFullName() end)
		return "Instance<" .. value.ClassName .. ">(" .. (ok and full or value.Name) .. ")"
	else
		return tostring(value)
	end
end

local function pathOf(inst)
	local ok, full = pcall(function() return inst:GetFullName() end)
	return ok and full or inst.Name
end

local function stamp()
	local t = tick()
	return string.format("%s.%03d", os.date("%H:%M:%S", math.floor(t)), math.floor((t % 1) * 1000))
end

local function entryText(e)
	local s = "[" .. e.time .. "] " .. e.body
	if e.count > 1 then
		s = s .. "  x" .. e.count
	end
	return s
end

local function excluded(text)
	if #excludes == 0 then return false end
	local low = string.lower(text)
	for _, ex in ipairs(excludes) do
		if string.find(low, ex, 1, true) then
			return true
		end
	end
	return false
end

local function visible(e, text)
	if not types[e.kind] then return false end
	if filterText ~= "" and not string.find(string.lower(text), filterText, 1, true) then
		return false
	end
	return not excluded(text)
end

local function renderRow(e)
	local color = COLOR.text
	if e.kind == "OUT" then
		color = COLOR.out
	elseif e.kind == "IN" then
		color = COLOR.inc
	elseif e.kind == "DUMP" then
		color = COLOR.dump
	end

	local row = create("TextLabel", {
		BackgroundColor3 = COLOR.panel,
		BorderSizePixel = 0,
		Font = Enum.Font.Code,
		Text = entryText(e),
		TextColor3 = color,
		TextSize = 11,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = e.order,
		Size = UDim2.new(1, -6, 0, 0),
	}, list)
	round(row, 4)
	create("UIPadding", {
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
	}, row)
	e.row = row
end

local function clearRows()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("TextLabel") then c:Destroy() end
	end
	for _, e in ipairs(entries) do
		e.row = nil
	end
end

local function renderAll()
	clearRows()
	for _, e in ipairs(entries) do
		if visible(e, entryText(e)) then
			renderRow(e)
		end
	end
	follow = true
	dirty = true
end

local function addEntry(kind, inst, args, tag, caller, force)
	if not force and (not state.logging or state.paused) then return end

	local line = {}
	for i = 1, args.n or #args do
		table.insert(line, dump(args[i]))
	end

	local body = string.format("%s(%s)  <- %s", pathOf(inst), table.concat(line, ", "), tag)
	if caller then
		body = body .. "  @" .. caller
	end

	if excluded(body) then return end

	if force then
		if filterText ~= "" and not string.find(string.lower(body), filterText, 1, true) then
			return
		end
		for _, junk in ipairs(DUMP_JUNK) do
			if string.find(body, junk, 1, true) then
				return
			end
		end
	end

	local last = entries[#entries]
	if state.group and last and last.kind == kind and last.body == body then
		last.count += 1
		last.time = stamp()
		if last.row and last.row.Parent then
			last.row.Text = entryText(last)
		end
		dirty = true
		return
	end

	orderCounter += 1
	local e = { kind = kind, body = body, time = stamp(), count = 1, order = orderCounter }
	table.insert(entries, e)

	if #entries > MAX_ENTRIES then
		local idx = 1
		for i = 1, #entries - 1 do
			if not visible(entries[i], entryText(entries[i])) then
				idx = i
				break
			end
		end
		local old = table.remove(entries, idx)
		if old.row then old.row:Destroy() end
	end

	if visible(e, entryText(e)) then
		renderRow(e)
	end
	dirty = true
end

local function visibleText()
	local lines = {}
	for _, e in ipairs(entries) do
		local t = entryText(e)
		if visible(e, t) then
			table.insert(lines, t)
		end
	end
	return table.concat(lines, "\n")
end

task.spawn(function()
	while gui.Parent do
		task.wait(0.2)
		if dirty then
			dirty = false

			local shown = 0
			for _, e in ipairs(entries) do
				if visible(e, entryText(e)) then
					shown += 1
				end
			end

			local prefix = "Berhenti"
			if state.logging then
				prefix = state.paused and "Pause" or "Jalan"
			end
			local note = (state.logging and not outReady) and " (OUT gak aktif)" or ""
			status.Text = string.format("%s - %d / %d log tampil%s", prefix, shown, #entries, note)

			if follow then
				list.CanvasPosition = Vector2.new(0, list.AbsoluteCanvasSize.Y)
			end
		end
	end
end)

track(list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
	follow = list.CanvasPosition.Y + list.AbsoluteWindowSize.Y >= list.AbsoluteCanvasSize.Y - 24
end))

filterBox:GetPropertyChangedSignal("Text"):Connect(function()
	filterText = string.lower(filterBox.Text)
	renderAll()
end)

excludeBox:GetPropertyChangedSignal("Text"):Connect(function()
	excludes = {}
	for part in string.gmatch(string.lower(excludeBox.Text), "[^,]+") do
		local trimmed = part:match("^%s*(.-)%s*$")
		if trimmed ~= "" then
			table.insert(excludes, trimmed)
		end
	end
	renderAll()
end)

local hooked = {}
local hookedAttr = {}

local function inWatchZone(inst)
	return inst:IsDescendantOf(ReplicatedStorage) or inst:IsDescendantOf(workspace)
end

local function hookRemote(inst)
	if inst:IsA("RemoteEvent") and not hooked[inst] then
		hooked[inst] = true
		track(inst.OnClientEvent:Connect(function(...)
			addEntry("IN", inst, table.pack(...), "RemoteEvent")
		end))
	elseif inst:IsA("RemoteFunction") and not hooked[inst] then
		hooked[inst] = true
		local original = inst.OnClientInvoke
		inst.OnClientInvoke = function(...)
			addEntry("IN", inst, table.pack(...), "RemoteFunction")
			if original then
				return original(...)
			end
		end
	elseif inst:IsA("ValueBase") and not hooked[inst] and inWatchZone(inst) then
		hooked[inst] = true
		track(inst:GetPropertyChangedSignal("Value"):Connect(function()
			addEntry("VALUE", inst, { inst.Value, n = 1 }, "Value")
		end))
	end

	if not hookedAttr[inst] and inWatchZone(inst) then
		hookedAttr[inst] = true
		track(inst.AttributeChanged:Connect(function(name)
			addEntry("ATTR", inst, { inst:GetAttribute(name), n = 1 }, "Attribute:" .. name)
		end))
	end
end

local function installOutgoing()
	if env.SCFYL_HOOKED then return true end
	if typeof(hookmetamethod) ~= "function" or typeof(getnamecallmethod) ~= "function" then
		return false
	end

	local wrap = typeof(newcclosure) == "function" and newcclosure or function(f) return f end
	local isOwn = typeof(checkcaller) == "function" and checkcaller or function() return false end
	local old

	old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
		local method = getnamecallmethod()
		local sink = env.SCFYL_SINK

		if sink and (method == "FireServer" or method == "InvokeServer") and not isOwn() then
			local cls = typeof(self) == "Instance" and self.ClassName
			if cls == "RemoteEvent" or cls == "RemoteFunction" then
				local caller
				if typeof(getcallingscript) == "function" then
					local ok, scr = pcall(getcallingscript)
					if ok and scr then
						caller = scr.Name
					end
				end
				task.defer(sink, self, method, caller, table.pack(...))
			end
		end

		return old(self, ...)
	end))

	env.SCFYL_HOOKED = true
	return true
end

local function scanExisting()
	local n = 0
	for _, inst in ipairs(game:GetDescendants()) do
		if inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction") or inst:IsA("ValueBase") or inWatchZone(inst) then
			hookRemote(inst)
		end
		n += 1
		if n % 500 == 0 then
			task.wait()
		end
	end
end

track(game.DescendantAdded:Connect(function(inst)
	if state.logging then
		hookRemote(inst)
	end
end))

logBtn.MouseButton1Click:Connect(function()
	state.logging = not state.logging
	setToggle(logBtn, state.logging)
	logBtn.Text = state.logging and "STOP LOG" or "START LOG"

	if state.logging then
		outReady = installOutgoing()
		env.SCFYL_SINK = function(inst, method, caller, args)
			addEntry("OUT", inst, args, "OUT:" .. method, caller)
		end
		task.spawn(scanExisting)
	else
		env.SCFYL_SINK = nil
		state.paused = false
		setToggle(pauseBtn, false)
		pauseBtn.Text = "PAUSE"
	end
	dirty = true
end)

pauseBtn.MouseButton1Click:Connect(function()
	if not state.logging then return end
	state.paused = not state.paused
	setToggle(pauseBtn, state.paused)
	pauseBtn.Text = state.paused and "RESUME" or "PAUSE"
	dirty = true
end)

clearBtn.MouseButton1Click:Connect(function()
	entries = {}
	clearRows()
	dirty = true
end)

copyBtn.MouseButton1Click:Connect(function()
	local text = visibleText()

	if typeof(setclipboard) == "function" then
		pcall(setclipboard, text)
		status.Text = "Log disalin ke clipboard"
	else
		print(text)
		status.Text = "setclipboard gak ada, log ditampilin di console"
	end
end)

saveBtn.MouseButton1Click:Connect(function()
	if typeof(writefile) ~= "function" then
		status.Text = "writefile gak ada di executor ini"
		return
	end
	local name = "SCFYL_log_" .. os.date("%Y%m%d_%H%M%S") .. ".txt"
	local ok = pcall(writefile, name, visibleText())
	status.Text = ok and ("Disimpan: " .. name) or "Gagal nyimpen file"
end)

local dumpSeen = {}

local function dumpInstance(inst)
	if dumpSeen[inst] then return end
	dumpSeen[inst] = true
	for name, value in pairs(inst:GetAttributes()) do
		addEntry("DUMP", inst, { value, n = 1 }, "Attribute:" .. name, nil, true)
	end
	if inst:IsA("ValueBase") then
		addEntry("DUMP", inst, { inst.Value, n = 1 }, "Value", nil, true)
	end
end

local dumping = false

dumpBtn.MouseButton1Click:Connect(function()
	if dumping then return end
	dumping = true
	dumpSeen = {}
	status.Text = "Dump jalan..."

	task.spawn(function()
		local count = 0
		local function step()
			count += 1
			if count % 400 == 0 then
				task.wait()
			end
		end

		local function dumpTree(root)
			if not root then return end
			dumpInstance(root)
			for _, d in ipairs(root:GetDescendants()) do
				dumpInstance(d)
				step()
			end
		end

		dumpTree(player)
		dumpTree(ReplicatedStorage)

		dumpInstance(workspace)
		for _, c in ipairs(workspace:GetChildren()) do
			dumpInstance(c)
			step()
		end

		for _, p in ipairs(Players:GetPlayers()) do
			dumpTree(p.Character)
		end

		follow = true
		dirty = true
		dumping = false
	end)
end)

for kind, btn in pairs(typeButtons) do
	btn.MouseButton1Click:Connect(function()
		types[kind] = not types[kind]
		setToggle(btn, types[kind])
		renderAll()
	end)
end

groupBtn.MouseButton1Click:Connect(function()
	state.group = not state.group
	setToggle(groupBtn, state.group)
end)

local minimized = false
local showingInfo = false

local function refreshView()
	body.Visible = not minimized and not showingInfo
	infoView.Visible = not minimized and showingInfo
	footer.Visible = not minimized and showingInfo
	footerLine.Visible = not minimized and showingInfo
	divider.Visible = not minimized
	frame.Size = minimized and MINI_SIZE or FULL_SIZE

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
	state.logging = false
	env.SCFYL_SINK = nil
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
		Name = "RemoteLoggerIntro_SCFYL",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)

	local intro = create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "Remote Logger by Kayl",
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