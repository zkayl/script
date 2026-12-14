--[==[
 _  __    _    __   __ _     
| |/ /   / \   \ \ / /| |    
| ' /   / _ \   \ V / | |    
| . \  / ___ \   | |  | |___ 
|_|\_\/_/   \_\  |_|  |_____|

 [+] script   : EVENT LOGGER
 [+] coded by : Kayl
 [+] created  : 2026-12-01
 [+] version  : 1.2.5
]==]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local env = (typeof(getgenv) == "function" and getgenv()) or _G

local META = {
	title = "REMOTE LOGGER",
	version = "v1.2.5",
	author = "Kayl",
	guiName = "RemoteLoggerGui_SCFYL",
	introName = "RemoteLoggerIntro_SCFYL",
}

local COLOR = {
	bg           = Color3.fromRGB(14, 14, 16),
	panel        = Color3.fromRGB(22, 22, 25),
	pill         = Color3.fromRGB(44, 44, 50),
	pillHover    = Color3.fromRGB(60, 60, 68),
	stroke       = Color3.fromRGB(50, 50, 57),
	strokeHover  = Color3.fromRGB(100, 100, 110),
	text         = Color3.fromRGB(236, 236, 240),
	soft         = Color3.fromRGB(188, 188, 196),
	muted        = Color3.fromRGB(140, 140, 150),
	white        = Color3.fromRGB(240, 240, 244),
	whiteHover   = Color3.fromRGB(255, 255, 255),
	dark         = Color3.fromRGB(16, 16, 18),
	stop         = Color3.fromRGB(64, 64, 70),
	stopHover    = Color3.fromRGB(80, 80, 88),
	ok           = Color3.fromRGB(74, 222, 128),
	introOutline = Color3.fromRGB(0, 0, 0),
}

local LOG_COLOR = {
	OUT = COLOR.text,
	IN = COLOR.muted,
	ATTR = COLOR.soft,
	VALUE = COLOR.soft,
	DUMP = COLOR.ok,
}

local WIDTH = 280
local MINI_WIDTH = 140
local BODY_HEIGHT = 365
local ROOT_POSITION = UDim2.new(1, -16, 0, 16)

local state = { logging = false, paused = false, group = true }
local types = { OUT = true, IN = true, ATTR = true, VALUE = true, DUMP = true }
local MAX_ENTRIES = 300
local DUMP_JUNK = {
	"OriginalSize", "OriginalPosition", "AvatarPartScaleType", "RBXRefinementScale",
	"RBXOriginalAttachmentRotation", ".Animate.", ".Humanoid.Body", ".Humanoid.HeadScale", "RestCF",
}
local outReady = true

-- =====================================================================
-- UI HELPERS
-- =====================================================================
local function create(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do
		obj[k] = v
	end
	obj.Parent = parent
	return obj
end

local function corner(obj, radius)
	create("UICorner", { CornerRadius = UDim.new(0, radius) }, obj)
end

local function stroke(obj, color, thickness, mode)
	return create("UIStroke", {
		Color = color or COLOR.stroke,
		Thickness = thickness or 1,
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border,
	}, obj)
end

local function pad(obj, left, right, top, bottom)
	create("UIPadding", {
		PaddingLeft = UDim.new(0, left),
		PaddingRight = UDim.new(0, right),
		PaddingTop = UDim.new(0, top),
		PaddingBottom = UDim.new(0, bottom),
	}, obj)
end

local function vlist(obj, gap)
	create("UIListLayout", {
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, obj)
end

local function tw(obj, time, props, style, direction)
	local tween = TweenService:Create(
		obj,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		props
	)
	tween:Play()
	return tween
end

local function guiParents()
	local found = {}
	if typeof(gethui) == "function" then
		local ok, ui = pcall(gethui)
		if ok and ui then table.insert(found, ui) end
	end
	local ok, core = pcall(function() return game:GetService("CoreGui") end)
	if ok and core then table.insert(found, core) end
	table.insert(found, playerGui)
	return found
end

local function mount(screenGui)
	for _, parent in ipairs(guiParents()) do
		local ok = pcall(function() screenGui.Parent = parent end)
		if ok and screenGui.Parent == parent then return end
	end
end

for _, parent in ipairs(guiParents()) do
	for _, name in ipairs({ META.guiName, META.introName }) do
		pcall(function()
			local old = parent:FindFirstChild(name)
			if old then old:Destroy() end
		end)
	end
end

-- =====================================================================
-- WINDOW
-- =====================================================================
local gui = create("ScreenGui", {
	Name = META.guiName,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ResetOnSpawn = false,
	DisplayOrder = 999,
})
mount(gui)

local frame = create("CanvasGroup", {
	Name = "Main",
	Active = true,
	AnchorPoint = Vector2.new(1, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = COLOR.bg,
	BorderSizePixel = 0,
	GroupTransparency = 1,
	Visible = false,
	Position = ROOT_POSITION,
	Size = UDim2.new(0, WIDTH, 0, 0),
}, gui)
corner(frame, 10)
stroke(frame)
pad(frame, 8, 8, 8, 8)
vlist(frame, 6)

local header = create("Frame", {
	Active = true,
	BackgroundTransparency = 1,
	LayoutOrder = 1,
	Size = UDim2.new(1, 0, 0, 16),
}, frame)

create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	Text = META.version,
	TextColor3 = COLOR.muted,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
	Size = UDim2.new(0, 40, 1, 0),
}, header)

local showingInfo = false
local minimized = false

local function headBtn(text, fromRight, isActive)
	local b = create("TextButton", {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextColor3 = COLOR.muted,
		TextSize = 12,
		Position = UDim2.new(1, -fromRight, 0, 0),
		Size = UDim2.new(0, 16, 0, 16),
	}, header)
	b.MouseEnter:Connect(function() b.TextColor3 = COLOR.text end)
	b.MouseLeave:Connect(function()
		b.TextColor3 = (isActive and isActive()) and COLOR.text or COLOR.muted
	end)
	return b
end

local closeBtn = headBtn("×", 16)
local miniBtn  = headBtn("–", 34)
local infoBtn  = headBtn("i", 52, function() return showingInfo end)

local hoveringMain = {}

local function paintMain(btn)
	local hovering = hoveringMain[btn]
	if state.logging then
		btn.BackgroundColor3 = hovering and COLOR.stopHover or COLOR.stop
		btn.TextColor3 = COLOR.text
	else
		btn.BackgroundColor3 = hovering and COLOR.whiteHover or COLOR.white
		btn.TextColor3 = COLOR.dark
	end
end

local function primaryBtn(parent, props, radius)
	props.AutoButtonColor = false
	props.BorderSizePixel = 0
	props.Font = Enum.Font.GothamBold
	local b = create("TextButton", props, parent)
	corner(b, radius)
	b.MouseEnter:Connect(function()
		hoveringMain[b] = true
		paintMain(b)
	end)
	b.MouseLeave:Connect(function()
		hoveringMain[b] = false
		paintMain(b)
	end)
	paintMain(b)
	return b
end

-- tombol start/stop saat minimize, di kiri tombol minimize
local miniLogBtn = primaryBtn(header, {
	Text = "START",
	TextSize = 10,
	Visible = false,
	Position = UDim2.new(1, -72, 0, 0),
	Size = UDim2.new(0, 36, 0, 16),
}, 5)

local body = create("Frame", {
	Name = "Body",
	BackgroundTransparency = 1,
	LayoutOrder = 2,
	Size = UDim2.new(1, 0, 0, BODY_HEIGHT),
}, frame)
vlist(body, 6)

local statusBox = create("Frame", {
	BackgroundColor3 = COLOR.panel,
	BorderSizePixel = 0,
	LayoutOrder = 1,
	Size = UDim2.new(1, 0, 0, 24),
}, body)
corner(statusBox, 6)
stroke(statusBox)

local statusDot = create("Frame", {
	BackgroundColor3 = COLOR.muted,
	BorderSizePixel = 0,
	Position = UDim2.new(0, 8, 0.5, -3),
	Size = UDim2.new(0, 6, 0, 6),
}, statusBox)
corner(statusDot, 3)

local status = create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	Text = "Idle",
	TextColor3 = COLOR.text,
	TextSize = 10,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.new(0, 20, 0, 0),
	Size = UDim2.new(1, -28, 1, 0),
}, statusBox)

local logBtn = primaryBtn(body, {
	Text = "START LOG",
	TextSize = 11,
	LayoutOrder = 2,
	Size = UDim2.new(1, 0, 0, 28),
}, 6)

local function field(parent, title, props)
	props.BackgroundTransparency = 1
	local holder = create("Frame", props, parent)
	local box = create("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 0, 7),
		Size = UDim2.new(1, 0, 0, 34),
	}, holder)
	corner(box, 6)
	local fieldStroke = stroke(box)
	local fieldLbl = create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = COLOR.bg,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamMedium,
		Text = title,
		TextColor3 = COLOR.muted,
		TextSize = 10,
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(0, 0, 0, 14),
		ZIndex = 3,
	}, holder)
	pad(fieldLbl, 5, 5, 0, 0)
	box.MouseEnter:Connect(function() fieldStroke.Color = COLOR.strokeHover end)
	box.MouseLeave:Connect(function() fieldStroke.Color = COLOR.stroke end)
	return box
end

local function pillBtn(box, text, index)
	local b = create("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = COLOR.pill,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextColor3 = COLOR.text,
		TextSize = 10,
		Position = UDim2.new(0, 7 + (index - 1) * 51, 0, 10),
		Size = UDim2.new(0, 47, 0, 20),
	}, box)
	corner(b, 5)
	b.MouseEnter:Connect(function() b.BackgroundColor3 = COLOR.pillHover end)
	b.MouseLeave:Connect(function() b.BackgroundColor3 = COLOR.pill end)
	return b
end

local function setToggle(btn, on)
	btn.TextColor3 = on and COLOR.ok or COLOR.muted
end

local actionBox = field(body, "Actions", { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 41) })
local pauseBtn = pillBtn(actionBox, "PAUSE", 1)
local clearBtn = pillBtn(actionBox, "CLEAR", 2)
local copyBtn  = pillBtn(actionBox, "COPY", 3)
local saveBtn  = pillBtn(actionBox, "SAVE", 4)
local dumpBtn  = pillBtn(actionBox, "DUMP", 5)

local typeBox = field(body, "Show", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 41) })
local typeButtons = {}
local TYPE_LIST = { "OUT", "IN", "ATTR", "VALUE" }
for i, kind in ipairs(TYPE_LIST) do
	local b = pillBtn(typeBox, kind, i)
	setToggle(b, true)
	typeButtons[kind] = b
end
local groupBtn = pillBtn(typeBox, "GROUP", 5)
setToggle(groupBtn, true)

local filterRow = create("Frame", {
	BackgroundTransparency = 1,
	LayoutOrder = 5,
	Size = UDim2.new(1, 0, 0, 41),
}, body)

local function makeBox(title, placeholder, position)
	local fieldBox = field(filterRow, title, { Position = position, Size = UDim2.new(0.5, -3, 1, 0) })
	return create("TextBox", {
		BackgroundTransparency = 1,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		Font = Enum.Font.Gotham,
		PlaceholderText = placeholder,
		PlaceholderColor3 = COLOR.muted,
		Text = "",
		TextColor3 = COLOR.text,
		TextSize = 10,
		Position = UDim2.new(0, 6, 0, 10),
		Size = UDim2.new(1, -12, 0, 20),
	}, fieldBox)
end

local filterBox = makeBox("Filter", "keyword", UDim2.new(0, 0, 0, 0))
local excludeBox = makeBox("Exclude", "word1, word2", UDim2.new(0.5, 3, 0, 0))

local list = create("ScrollingFrame", {
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = COLOR.muted,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	LayoutOrder = 6,
	Size = UDim2.new(1, 0, 0, 160),
}, body)
corner(list, 6)
stroke(list)
pad(list, 4, 4, 4, 4)
vlist(list, 4)

local INFO = {
	{ "START LOG", "Records incoming RemoteEvent and RemoteFunction calls, remotes the client fires to the server (FireServer / InvokeServer, with the calling script name if supported), and Attribute and Value changes in ReplicatedStorage or Workspace." },
	{ "PAUSE", "Holds logging without clearing the list. Click again to resume." },
	{ "CLEAR", "Empties the recorded log list." },
	{ "COPY", "Copies the visible log (follows filter, exclude and type toggles) to the clipboard. Long logs are split: paste, then press the button (e.g. 2/4) for the next part. If copying fails, saves it to a file or prints it to the console." },
	{ "SAVE", "Saves the visible log as a .txt file in the executor workspace folder (needs writefile)." },
	{ "DUMP", "Snapshots all current Attributes and Values (green) without waiting for a change. Good for always-on flags like perks or buffs. Covers your Player, ReplicatedStorage, direct children of Workspace and all player characters. Set Filter first (e.g. temper) to avoid flooding. Works while logging is stopped." },
	{ "OUT / IN / ATTR / VALUE", "Type toggles. OUT = client to server, IN = server to client, ATTR = Attribute changes, VALUE = Value object changes. Click to hide or show." },
	{ "GROUP", "Identical consecutive lines are merged into one with an xN counter." },
	{ "Filter", "Type a keyword to narrow the list, e.g. \"pick\" shows only lines containing pick." },
	{ "Exclude", "Comma-separated keywords to drop, e.g. AnimStamp, MinasGolpe. Matching lines are not recorded at all, so they do not use up the list." },
	{ "About OUT", "Needs hookmetamethod and getnamecallmethod from the executor. Without them OUT is inactive and the status says so." },
}

local infoView = create("ScrollingFrame", {
	Name = "Info",
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = COLOR.muted,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	LayoutOrder = 3,
	Size = UDim2.new(1, 0, 0, BODY_HEIGHT - 20),
}, frame)
vlist(infoView, 8)

for i, entry in ipairs(INFO) do
	create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		RichText = true,
		Text = string.format('<b><font color="#ECECF0">%s</font></b>\n%s', entry[1], entry[2]),
		TextColor3 = COLOR.muted,
		TextSize = 10,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = i,
		Size = UDim2.new(1, -8, 0, 0),
	}, infoView)
end

local footer = create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	Text = "Script by " .. META.author,
	TextColor3 = COLOR.muted,
	TextSize = 10,
	Visible = false,
	LayoutOrder = 4,
	Size = UDim2.new(1, 0, 0, 14),
}, frame)

-- =====================================================================
-- LOGIC
-- =====================================================================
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
	local row = create("TextLabel", {
		BackgroundColor3 = COLOR.panel,
		BorderSizePixel = 0,
		Font = Enum.Font.Gotham,
		Text = entryText(e),
		TextColor3 = LOG_COLOR[e.kind] or COLOR.text,
		TextSize = 10,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = e.order,
		Size = UDim2.new(1, -4, 0, 0),
	}, list)
	corner(row, 5)
	pad(row, 6, 6, 4, 4)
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

local COPY_LIMIT = 15000 -- byte per bagian, kecilkan kalau paste masih gagal
local copyParts, copyIndex = nil, 1

local function resetCopy()
	copyParts, copyIndex = nil, 1
	copyBtn.Text = "COPY"
end

local function splitText(text)
	local parts = {}
	local startAt = 1
	while startAt <= #text do
		local stopAt = math.min(startAt + COPY_LIMIT - 1, #text)
		if stopAt < #text then
			local cut = string.sub(text, startAt, stopAt):match("^.*()\n")
			if cut then stopAt = startAt + cut - 1 end
		end
		table.insert(parts, string.sub(text, startAt, stopAt))
		startAt = stopAt + 1
	end
	return parts
end

local function renderAll()
	resetCopy()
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

			local prefix = "Idle"
			if state.logging then
				prefix = state.paused and "Paused" or "Working"
			end
			local note = (state.logging and not outReady) and " no OUT" or ""
			status.Text = string.format("%s [%d/%d]%s", prefix, shown, #entries, note)
			statusDot.BackgroundColor3 = (state.logging and not state.paused) and COLOR.ok or COLOR.muted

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

local function paintPause()
	pauseBtn.Text = state.paused and "RESUME" or "PAUSE"
	pauseBtn.TextColor3 = state.paused and COLOR.ok or COLOR.text
end

local function setRunning()
	logBtn.Text = state.logging and "STOP LOG" or "START LOG"
	miniLogBtn.Text = state.logging and "STOP" or "START"
	paintMain(logBtn)
	paintMain(miniLogBtn)
end

local function toggleLog()
	state.logging = not state.logging
	setRunning()

	if state.logging then
		outReady = installOutgoing()
		env.SCFYL_SINK = function(inst, method, caller, args)
			addEntry("OUT", inst, args, "OUT:" .. method, caller)
		end
		task.spawn(scanExisting)
	else
		env.SCFYL_SINK = nil
		state.paused = false
		paintPause()
	end
	dirty = true
end

logBtn.MouseButton1Click:Connect(toggleLog)
miniLogBtn.MouseButton1Click:Connect(toggleLog)

pauseBtn.MouseButton1Click:Connect(function()
	if not state.logging then return end
	state.paused = not state.paused
	paintPause()
	dirty = true
end)

clearBtn.MouseButton1Click:Connect(function()
	entries = {}
	clearRows()
	resetCopy()
	dirty = true
end)

copyBtn.MouseButton1Click:Connect(function()
	if not copyParts then
		local all = visibleText()
		if all == "" then
			status.Text = "Error: nothing to copy"
			return
		end
		copyParts = splitText(all)
	end
	local text = copyParts[copyIndex]

	local copy = (typeof(setclipboard) == "function" and setclipboard)
		or (typeof(toclipboard) == "function" and toclipboard)
	local ok, err = false, "no setclipboard"
	if copy then
		ok, err = pcall(copy, text)
	end

	-- cek isi clipboard kalau executor bisa membacanya
	if ok and typeof(getclipboard) == "function" then
		local readOk, got = pcall(getclipboard)
		if readOk and typeof(got) == "string" and got ~= "" and got:gsub("\r", "") ~= text then
			ok, err = false, "clipboard mismatch"
		end
	end

	if ok then
		local total = #copyParts
		status.Text = string.format("Copied part %d/%d (%.1f KB)", copyIndex, total, #text / 1024)
		if copyIndex < total then
			copyIndex += 1
			copyBtn.Text = copyIndex .. "/" .. total
		else
			resetCopy()
		end
		return
	end

	-- cadangan: simpan ke file, atau console
	warn("[Logger] copy failed: " .. tostring(err))
	text = table.concat(copyParts)
	resetCopy()
	local name = "SCFYL_copy_" .. os.date("%H%M%S") .. ".txt"
	if typeof(writefile) == "function" and pcall(writefile, name, text) then
		status.Text = "Copy failed, saved: " .. name
	else
		print(text)
		status.Text = "Copy failed, see console"
	end
end)

saveBtn.MouseButton1Click:Connect(function()
	if typeof(writefile) ~= "function" then
		status.Text = "Error: no writefile"
		return
	end
	local name = "SCFYL_log_" .. os.date("%Y%m%d_%H%M%S") .. ".txt"
	local ok = pcall(writefile, name, visibleText())
	status.Text = ok and ("Saved: " .. name) or "Error: save failed"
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
	status.Text = "Dumping..."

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

local function refreshView()
	body.Visible = not minimized and not showingInfo
	infoView.Visible = not minimized and showingInfo
	footer.Visible = not minimized and showingInfo
	frame.Size = UDim2.new(0, minimized and MINI_WIDTH or WIDTH, 0, 0)

	miniLogBtn.Visible = minimized
	infoBtn.Position = UDim2.new(1, minimized and -90 or -52, 0, 0)
	infoBtn.TextColor3 = showingInfo and COLOR.text or COLOR.muted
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

-- =====================================================================
-- NOTIFICATION + INTRO
-- =====================================================================
pcall(function()
	StarterGui:SetCore("SendNotification", {
		Title = META.title,
		Text = "by " .. META.author,
		Duration = 4,
	})
end)

task.spawn(function()
	local introGui = create("ScreenGui", {
		Name = META.introName,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	mount(introGui)

	local function introText(text, size, yOffset)
		local label = create("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			Text = text,
			TextColor3 = COLOR.text,
			TextSize = size,
			Position = UDim2.new(0.5, 0, 0.4, yOffset),
			Size = UDim2.new(0, 500, 0, size + 8),
		}, introGui)
		return label, stroke(label, COLOR.introOutline, 2, Enum.ApplyStrokeMode.Contextual)
	end

	local titleLbl, titleStroke = introText(META.title, 28, 0)
	local versionLbl, versionStroke = introText(META.version, 20, 36)
	titleLbl.MaxVisibleGraphemes = 0
	versionLbl.TextTransparency = 1
	versionStroke.Transparency = 1

	for i = 1, #META.title do
		titleLbl.MaxVisibleGraphemes = i
		task.wait(0.07)
	end

	tw(versionStroke, 0.4, { Transparency = 0 })
	tw(versionLbl, 0.4, { TextTransparency = 0, Position = UDim2.new(0.5, 0, 0.4, 32) }).Completed:Wait()

	task.wait(1.1)

	tw(titleLbl, 0.3, { TextTransparency = 1 })
	tw(titleStroke, 0.3, { Transparency = 1 })
	tw(versionStroke, 0.3, { Transparency = 1 })
	tw(versionLbl, 0.3, { TextTransparency = 1 }).Completed:Wait()

	introGui:Destroy()

	frame.Position = UDim2.new(1, -16, 0, 32)
	frame.Visible = true
	tw(frame, 0.4, { GroupTransparency = 0, Position = ROOT_POSITION }, Enum.EasingStyle.Back)
end)