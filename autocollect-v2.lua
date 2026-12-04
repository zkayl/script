--[==[
 _  __    _    __   __ _     
| |/ /   / \   \ \ / /| |    
| ' /   / _ \   \ V / | |    
| . \  / ___ \   | |  | |___ 
|_|\_\/_/   \_\  |_|  |_____|

 [+] script   : AUTO COLLECT SC V1 [SIMPLE] + MODE (ITEM / PROMPT)
 [+] coded by : Kayl
]==]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local ProximityPromptService = game:GetService("ProximityPromptService")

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

-- mode: "item" = tandai item/part, "prompt" = tandai ProximityPrompt langsung
local state = { collect = false, instant = false, unfreeze = false, mode = "item" }
local levels = { batch = 1 }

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
local FULL_SIZE = UDim2.new(0, WIDTH, 0, 342)
local MINI_SIZE = UDim2.new(0, WIDTH, 0, HEADER)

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

-- MODE (pilihan baru)
section(0, "MODE")
local modeItemBtn   = makeButton(body, "ITEM", UDim2.new(0, 0, 0, 16), UDim2.new(0, 102, 0, ROW))
local modePromptBtn = makeButton(body, "PROMPT", UDim2.new(0, 108, 0, 16), UDim2.new(0, 102, 0, ROW))

section(52, "MARK")
local itemBtn = makeButton(body, "+ITEM", UDim2.new(0, 0, 0, 68), UDim2.new(0, 66, 0, ROW))
local dropBtn = makeButton(body, "+DROP", UDim2.new(0, 72, 0, 68), UDim2.new(0, 66, 0, ROW))
local okBtn   = makeButton(body, "+OK", UDim2.new(0, 144, 0, 68), UDim2.new(0, 66, 0, ROW))

section(104, "COLLECT")
local collectBtn = makeButton(body, "AUTO", UDim2.new(0, 0, 0, 120), UDim2.new(0, 100, 0, ROW))

local minusBtn = makeButton(body, "−", UDim2.new(0, 106, 0, 120), UDim2.new(0, 30, 0, ROW))
minusBtn.TextSize = 15

local batchLabel = create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "1",
	TextColor3 = COLOR.text,
	TextSize = 13,
	Position = UDim2.new(0, 136, 0, 120),
	Size = UDim2.new(0, 44, 0, ROW),
}, body)

local plusBtn = makeButton(body, "+", UDim2.new(0, 180, 0, 120), UDim2.new(0, 30, 0, ROW))
plusBtn.TextSize = 15

local instantBtn = makeButton(body, "INSTANT", UDim2.new(0, 0, 0, 154), UDim2.new(0, 102, 0, ROW))
local freezeBtn  = makeButton(body, "NO FREEZE", UDim2.new(0, 108, 0, 154), UDim2.new(0, 102, 0, ROW))

section(190, "LIST")
local list = create("ScrollingFrame", {
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = COLOR.dim,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	Position = UDim2.new(0, 0, 0, 208),
	Size = UDim2.new(1, 0, 1, -208),
}, body)
create("UIListLayout", {
	Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, list)

local INFO = {
	{ "MODE ITEM", "Tandai item/part di map. Semua part dengan nama yang sama ikut ditandai. Dikumpulin lewat prompt / sentuh / klik." },
	{ "MODE PROMPT", "Tandai ProximityPrompt langsung. Karakter teleport ke tiap prompt yang ditandai lalu tahan / fire prompt-nya." },
	{ "+ITEM / +PROMPT", "Tekan, lalu tap item di map. Di mode PROMPT, bisa juga tap langsung tombol prompt yang lagi muncul di layar (deketin dulu sampai tombolnya keluar). Semua prompt dengan nama yang sama ikut ditandai." },
	{ "+DROP", "Tekan, lalu tap tempat setor, atau tap langsung tombol prompt-nya yang lagi muncul. Habis ngumpulin, karakter teleport ke situ dan setor otomatis." },
	{ "+OK", "Tekan, lalu tap tombol dialog game yang gak ketutup otomatis. Tombol itu bakal ditekan otomatis." },
	{ "AUTO", "Mulai / stop auto collect. Angka = jumlah item sebelum setor ke drop. Kalau belum ada drop, karakter balik ke posisi awal. Item yang belum muncul (jauh) tetap disamperin lewat posisi yang pernah kelihatan, jadi tandai dulu pas masih kelihatan." },
	{ "INSTANT", "Prompt \"tahan tombol\" langsung selesai tanpa nunggu durasi." },
	{ "NO FREEZE", "Karakter gak bisa dibekukan pas dialog atau cutscene." },
	{ "×", "Di list: hapus tanda item, prompt, drop, atau OK itu." },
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

local marked = {}            -- mode ITEM: nama part yang ditandai
local candidates = {}        -- mode ITEM: part kandidat
local markedPrompts = {}     -- mode PROMPT: nama holder prompt yang ditandai
local promptCandidates = {}  -- mode PROMPT: prompt kandidat
local marking = nil
local collectToken = 0
local dropPrompt = nil
local dropFrame = nil
local okNames = {}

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
	return inst:IsA("BasePart") and marked[inst.Name] == true and not isPlayerPart(inst)
end

-- key prompt = nama part/model tempat prompt menempel
local function promptKey(prompt)
	local holder = prompt.Parent
	if not holder then return nil end
	if holder:IsA("Attachment") and holder.Parent then
		return holder.Parent.Name
	end
	return holder.Name
end

local function matchesPrompt(inst)
	if not inst:IsA("ProximityPrompt") then return false end
	if inst == dropPrompt then return false end
	local key = promptKey(inst)
	return key ~= nil and markedPrompts[key] == true and not isPlayerPart(inst)
end

-- posisi item/prompt yang pernah kelihatan (buat StreamingEnabled)
local remembered = {}
local remember -- diisi di bawah, setelah promptCFrame ada

local function scan()
	local count = 0
	for _, inst in ipairs(workspace:GetDescendants()) do
		if matches(inst) then
			candidates[inst] = true
			remember(inst)
		elseif matchesPrompt(inst) then
			promptCandidates[inst] = true
			remember(inst)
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
		task.defer(remember, inst)
	elseif next(markedPrompts) and matchesPrompt(inst) then
		promptCandidates[inst] = true
		task.defer(remember, inst)
	end
end))

local function promptCFrame(prompt)
	local holder = prompt.Parent
	if not holder then return nil end

	if holder:IsA("BasePart") then
		return holder.CFrame
	elseif holder:IsA("Attachment") then
		return holder.WorldCFrame
	elseif holder:IsA("Model") then
		return holder:GetPivot()
	end
	return nil
end

local function findPrompt(inst)
	local found = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
	if found then return found end

	local model = inst:FindFirstAncestorOfClass("Model")
	return model and model:FindFirstChildWhichIsA("ProximityPrompt", true) or nil
end

local function instPos(inst)
	if inst:IsA("ProximityPrompt") then
		local cf = promptCFrame(inst)
		return cf and cf.Position
	end
	return inst:IsA("BasePart") and inst.Position or nil
end

remember = function(inst)
	if not inst.Parent then return end
	local pos = instPos(inst)
	if not pos then return end

	local kind = inst:IsA("ProximityPrompt") and "prompt" or "item"
	local key = kind == "prompt" and promptKey(inst) or inst.Name
	if not key then return end

	local id = string.format("%s|%s|%d,%d,%d", kind, key,
		math.floor(pos.X + 0.5), math.floor(pos.Y + 0.5), math.floor(pos.Z + 0.5))
	remembered[id] = { kind = kind, key = key, pos = pos }
end

local function forgetKey(kind, key)
	for id, entry in pairs(remembered) do
		if entry.kind == kind and entry.key == key then
			remembered[id] = nil
		end
	end
end

-- kandidat (mode sekarang) yang sudah ke-load dekat sebuah posisi
local function loadedNear(pos, radius)
	local found = {}
	local source = state.mode == "prompt" and promptCandidates or candidates

	for inst in pairs(source) do
		if inst.Parent and inst ~= dropPrompt then
			local p = instPos(inst)
			if p and (p - pos).Magnitude <= radius then
				table.insert(found, inst)
			end
		end
	end
	return found
end

-- posisi tersimpan yang itemnya belum ke-load (jauh dari karakter)
local function unloadedEntries()
	local list = {}
	local _, _, root = getChar()
	if not root then return list end

	local markedTable = state.mode == "prompt" and markedPrompts or marked

	for id, entry in pairs(remembered) do
		if entry.kind ~= state.mode then
			-- mode lain, biarin
		elseif not markedTable[entry.key] then
			remembered[id] = nil
		elseif #loadedNear(entry.pos, 15) == 0 then
			if (root.Position - entry.pos).Magnitude < 50 then
				-- kita udah deket tapi gak ada: item-nya udah hilang
				remembered[id] = nil
			else
				table.insert(list, entry)
			end
		end
	end

	table.sort(list, function(a, b)
		return (a.pos - root.Position).Magnitude < (b.pos - root.Position).Magnitude
	end)
	return list
end

-- samperin posisi biar item-nya ke-stream masuk
local function streamTo(pos)
	pcall(function()
		player:RequestStreamAroundAsync(pos, 2)
	end)

	local _, _, root = getChar()
	if root then
		root.CFrame = CFrame.new(pos + Vector3.new(0, 5, 0))
		root.AssemblyLinearVelocity = Vector3.zero
	end
	task.wait(0.7)
end

-- prompt yang lagi muncul di layar (tombol prompt-nya kelihatan)
local shownPrompts = {}

track(ProximityPromptService.PromptShown:Connect(function(prompt)
	shownPrompts[prompt] = true
end))

track(ProximityPromptService.PromptHidden:Connect(function(prompt)
	shownPrompts[prompt] = nil
end))

-- cari prompt yang tombolnya ke-tap di layar
local function promptAtScreen(position)
	local cam = workspace.CurrentCamera
	if not cam then return nil end

	local tap = Vector2.new(position.X, position.Y)
	local best, bestDist = nil, 80

	for prompt in pairs(shownPrompts) do
		if prompt.Parent and prompt ~= dropPrompt then
			local cframe = promptCFrame(prompt)
			if cframe then
				local screen, onScreen = cam:WorldToScreenPoint(cframe.Position)
				if onScreen then
					local pos = Vector2.new(screen.X, screen.Y) + prompt.UIOffset
					local dist = (pos - tap).Magnitude
					if dist < bestDist then
						best, bestDist = prompt, dist
					end
				end
			end
		end
	end

	return best
end

local function goToPrompt(prompt)
	local _, _, root = getChar()
	local cframe = promptCFrame(prompt)
	if not (root and cframe) then return nil end

	root.CFrame = CFrame.new(cframe.Position + Vector3.new(0, 3, 0))
	root.AssemblyLinearVelocity = Vector3.zero
	return root
end

local function holdPrompt(prompt)
	if not (prompt.Parent and prompt.Enabled) then return false end
	if not goToPrompt(prompt) then return false end

	task.wait(0.2)
	prompt.RequiresLineOfSight = false

	if state.instant then
		if typeof(fireproximityprompt) == "function" then
			pcall(fireproximityprompt, prompt)
			return true
		end

		local original = prompt.HoldDuration
		prompt.HoldDuration = 0
		pcall(function()
			prompt:InputHoldBegin()
		end)
		task.wait(0.1)
		pcall(function()
			prompt:InputHoldEnd()
		end)
		prompt.HoldDuration = original
		return true
	end

	local ok = pcall(function()
		prompt:InputHoldBegin()
	end)

	if ok then
		task.wait(math.max(prompt.HoldDuration, 0) + 0.2)
		pcall(function()
			prompt:InputHoldEnd()
		end)
	elseif typeof(fireproximityprompt) == "function" then
		pcall(fireproximityprompt, prompt)
	end

	return true
end

local function collectPart(part)
	local prompt = findPrompt(part)
	if prompt then
		return holdPrompt(prompt)
	end

	local _, _, root = getChar()
	if not root then return false end

	if typeof(firetouchinterest) == "function" then
		pcall(firetouchinterest, root, part, 0)
		pcall(firetouchinterest, root, part, 1)
	end

	local click = part:FindFirstChildWhichIsA("ClickDetector", true)
	if click and typeof(fireclickdetector) == "function" then
		pcall(fireclickdetector, click)
	end

	root.CFrame = part.CFrame
	return true
end

-- kumpulin 1 target: prompt (mode PROMPT) atau part (mode ITEM)
local function collectTarget(inst)
	if inst:IsA("ProximityPrompt") then
		return holdPrompt(inst)
	end
	return collectPart(inst)
end

local OK_TEXTS = {
	ok = true, oke = true, okay = true, okey = true, continue = true, next = true,
	lanjut = true, lanjutkan = true, yes = true, ya = true, claim = true,
	accept = true, confirm = true, skip = true, done = true, close = true,
}

local function isShown(obj)
	local current = obj
	while current and current ~= playerGui do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		end
		if current:IsA("ScreenGui") and not current.Enabled then
			return false
		end
		current = current.Parent
	end
	return obj.AbsoluteSize.X > 0 and obj.AbsoluteSize.Y > 0
end

local function buttonText(btn)
	if btn:IsA("TextButton") then
		return btn.Text
	end
	local label = btn:FindFirstChildWhichIsA("TextLabel", true)
	return label and label.Text or ""
end

local function findDialogButtons()
	local found = {}
	for _, obj in ipairs(playerGui:GetDescendants()) do
		if obj:IsA("GuiButton") and not obj:IsDescendantOf(gui) then
			local text = string.lower(buttonText(obj))
			text = string.gsub(text, "[%p%s]", "")
			if (OK_TEXTS[text] or okNames[obj.Name]) and isShown(obj) then
				table.insert(found, obj)
			end
		end
	end
	return found
end

local function pressButton(btn)
	if typeof(firesignal) == "function" then
		pcall(firesignal, btn.MouseButton1Click)
		pcall(firesignal, btn.Activated, Enum.UserInputType.MouseButton1, 1)
		return
	end

	if typeof(getconnections) == "function" then
		for _, signal in ipairs({ btn.MouseButton1Click, btn.Activated }) do
			for _, conn in ipairs(getconnections(signal)) do
				pcall(function()
					conn:Fire()
				end)
			end
		end
		return
	end

	local ok, vim = pcall(function()
		return game:GetService("VirtualInputManager")
	end)
	if ok and vim then
		local inset = GuiService:GetGuiInset()
		local pos = btn.AbsolutePosition + btn.AbsoluteSize / 2
		pcall(function()
			vim:SendMouseButtonEvent(pos.X + inset.X, pos.Y + inset.Y, 0, true, game, 0)
			vim:SendMouseButtonEvent(pos.X + inset.X, pos.Y + inset.Y, 0, false, game, 0)
		end)
	end
end

local function handleDialogs()
	local quiet = 0
	local deadline = os.clock() + 8

	task.wait(0.4)
	while os.clock() < deadline and quiet < 3 do
		local buttons = findDialogButtons()
		if #buttons == 0 then
			quiet += 1
		else
			quiet = 0
			for _, btn in ipairs(buttons) do
				pressButton(btn)
			end
		end
		task.wait(0.3)
	end
end

local lastSpeed = 16
local controls
local lastHeavy = 0

task.spawn(function()
	local ok, result = pcall(function()
		local scripts = player:WaitForChild("PlayerScripts", 5)
		local module = scripts and scripts:WaitForChild("PlayerModule", 5)
		return module and require(module):GetControls()
	end)
	if ok then
		controls = result
	end
end)

local function unfreezeNow(heavy)
	local chr, hum, root = getChar()
	local cam = workspace.CurrentCamera

	if hum then
		if hum.WalkSpeed == 0 then hum.WalkSpeed = lastSpeed end
		hum.PlatformStand = false
	end
	if root and root.Anchored then
		root.Anchored = false
	end
	if cam and cam.CameraType == Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Custom
		if hum then cam.CameraSubject = hum end
	end

	if heavy then
		if chr then
			for _, part in ipairs(chr:GetDescendants()) do
				if part:IsA("BasePart") and part.Anchored then
					part.Anchored = false
				end
			end
		end
		if controls then
			pcall(function()
				controls:Enable()
			end)
		end
	end
end

track(RunService.RenderStepped:Connect(function()
	local _, hum = getChar()
	if hum and hum.WalkSpeed > 0 then
		lastSpeed = hum.WalkSpeed
	end

	if state.unfreeze then
		local now = os.clock()
		local heavy = now - lastHeavy > 0.5
		if heavy then lastHeavy = now end
		unfreezeNow(heavy)
	end
end))

local function waitUnfrozen(timeout)
	local deadline = os.clock() + timeout
	while os.clock() < deadline and state.collect do
		local _, hum, root = getChar()
		if hum and root and hum.WalkSpeed > 0 and not root.Anchored then
			return
		end
		task.wait(0.25)
	end
end

local function deliver()
	if dropPrompt and dropPrompt.Parent then
		holdPrompt(dropPrompt)
		handleDialogs()
		if state.unfreeze then
			unfreezeNow(true)
		else
			waitUnfrozen(15)
		end
	end
end

local function hasMarks()
	if state.mode == "prompt" then
		return next(markedPrompts) ~= nil
	end
	return next(marked) ~= nil
end

local function buildQueue()
	local queue = {}
	local source = state.mode == "prompt" and promptCandidates or candidates

	for inst in pairs(source) do
		if inst.Parent and inst ~= dropPrompt then
			table.insert(queue, inst)
		else
			source[inst] = nil
		end
	end
	return queue
end

local function collectLoop(token)
	scan()

	while state.collect and collectToken == token do
		local _, _, root = getChar()
		if root then
			local origin = root.CFrame
			local queue = buildQueue()

			local carried = 0
			local moved = false

			for _, target in ipairs(queue) do
				if not (state.collect and collectToken == token) then break end

				if target.Parent and collectTarget(target) then
					moved = true
					carried += 1
					if dropPrompt and carried >= levels.batch then
						deliver()
						carried = 0
					end
				end
				task.wait(0.1)
			end

			-- item/prompt yang belum ke-load (StreamingEnabled): samperin posisinya dulu
			for _, entry in ipairs(unloadedEntries()) do
				if not (state.collect and collectToken == token) then break end

				streamTo(entry.pos)

				for _, target in ipairs(loadedNear(entry.pos, 25)) do
					if not (state.collect and collectToken == token) then break end

					if target.Parent and collectTarget(target) then
						moved = true
						carried += 1
						if dropPrompt and carried >= levels.batch then
							deliver()
							carried = 0
						end
					end
					task.wait(0.1)
				end
			end

			if dropPrompt and carried > 0 and state.collect and collectToken == token then
				deliver()
			end

			if moved and not dropPrompt then
				local _, _, currentRoot = getChar()
				if currentRoot then
					currentRoot.CFrame = origin
					currentRoot.AssemblyLinearVelocity = Vector3.zero
				end
			end
		end
		task.wait(0.5)
	end
end

local function stopCollect()
	state.collect = false
	collectToken += 1
	setToggle(collectBtn, false)
end

collectBtn.MouseButton1Click:Connect(function()
	if state.collect then
		stopCollect()
		return
	end

	if not hasMarks() then
		collectBtn.Text = state.mode == "prompt" and "MARK PROMPT" or "MARK ITEM"
		task.delay(1.2, function()
			collectBtn.Text = "AUTO"
		end)
		return
	end

	state.collect = true
	collectToken += 1
	setToggle(collectBtn, true)
	task.spawn(collectLoop, collectToken)
end)

minusBtn.MouseButton1Click:Connect(function()
	if levels.batch > 1 then
		levels.batch -= 1
		batchLabel.Text = tostring(levels.batch)
	end
end)

plusBtn.MouseButton1Click:Connect(function()
	if levels.batch < 99 then
		levels.batch += 1
		batchLabel.Text = tostring(levels.batch)
	end
end)

instantBtn.MouseButton1Click:Connect(function()
	state.instant = not state.instant
	setToggle(instantBtn, state.instant)
end)

freezeBtn.MouseButton1Click:Connect(function()
	state.unfreeze = not state.unfreeze
	setToggle(freezeBtn, state.unfreeze)
end)

local listOrder = 0

local function addListItem(text, onDelete)
	listOrder += 1

	local item = create("Frame", {
		BackgroundColor3 = COLOR.panel,
		BorderSizePixel = 0,
		LayoutOrder = listOrder,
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
	end)

	return item
end

local function itemLabel()
	return state.mode == "prompt" and "+PROMPT" or "+ITEM"
end

local function setMarking(mode)
	marking = mode

	setToggle(itemBtn, mode == "item")
	itemBtn.Text = mode == "item" and "TAP" or itemLabel()

	setToggle(dropBtn, mode == "drop")
	dropBtn.Text = mode == "drop" and "TAP" or "+DROP"

	setToggle(okBtn, mode == "ok")
	okBtn.Text = mode == "ok" and "TAP" or "+OK"
end

local function setMode(mode)
	state.mode = mode
	setToggle(modeItemBtn, mode == "item")
	setToggle(modePromptBtn, mode == "prompt")

	if marking == "item" then
		setMarking(nil)
	else
		itemBtn.Text = itemLabel()
	end

	if state.collect and hasMarks() then
		task.spawn(scan)
	end
end

modeItemBtn.MouseButton1Click:Connect(function()
	setMode("item")
end)

modePromptBtn.MouseButton1Click:Connect(function()
	setMode("prompt")
end)

setToggle(modeItemBtn, true)
setToggle(modePromptBtn, false)

itemBtn.MouseButton1Click:Connect(function()
	setMarking(marking == "item" and nil or "item")
end)

dropBtn.MouseButton1Click:Connect(function()
	setMarking(marking == "drop" and nil or "drop")
end)

okBtn.MouseButton1Click:Connect(function()
	setMarking(marking == "ok" and nil or "ok")
end)

local function addMark(name)
	if marked[name] then return end

	marked[name] = true

	addListItem("Item: " .. name, function()
		marked[name] = nil
		for part in pairs(candidates) do
			if part.Name == name then
				candidates[part] = nil
			end
		end
		forgetKey("item", name)
	end)

	task.spawn(scan)
end

local function addPromptMark(key)
	if markedPrompts[key] then return end

	markedPrompts[key] = true

	addListItem("Prompt: " .. key, function()
		markedPrompts[key] = nil
		for prompt in pairs(promptCandidates) do
			if promptKey(prompt) == key then
				promptCandidates[prompt] = nil
			end
		end
		forgetKey("prompt", key)
	end)

	task.spawn(scan)
end

local function addOk(name)
	if okNames[name] then return end

	okNames[name] = true

	addListItem("OK: " .. name, function()
		okNames[name] = nil
	end)
end

local function setDrop(prompt, name)
	if dropFrame then
		dropFrame:Destroy()
	end

	dropPrompt = prompt
	promptCandidates[prompt] = nil

	dropFrame = addListItem("Drop: " .. name, function()
		dropPrompt = nil
		dropFrame = nil
	end)
end

track(UserInputService.InputBegan:Connect(function(input, processed)
	if not marking then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end

	if marking == "ok" then
		local objects = playerGui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y)
		for _, obj in ipairs(objects) do
			if not obj:IsDescendantOf(gui) then
				local btn = obj:IsA("GuiButton") and obj or obj:FindFirstAncestorWhichIsA("GuiButton")
				if btn then
					addOk(btn.Name)
					setMarking(nil)
					return
				end
			end
		end
		return
	end

	-- tap langsung di tombol ProximityPrompt (dicek sebelum "processed",
	-- karena tombol prompt itu sendiri nangkap input)
	if (marking == "item" and state.mode == "prompt") or marking == "drop" then
		local tapped = promptAtScreen(input.Position)
		if tapped then
			local key = promptKey(tapped)
			if marking == "drop" then
				setDrop(tapped, key or "Prompt")
			elseif key then
				addPromptMark(key)
			end
			setMarking(nil)
			return
		end
	end

	if processed then return end

	local cam = workspace.CurrentCamera
	local inset = GuiService:GetGuiInset()
	local ray = cam:ViewportPointToRay(input.Position.X + inset.X, input.Position.Y + inset.Y)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }

	local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	local target = result and result.Instance

	if not (target and target:IsA("BasePart") and not target:IsA("Terrain") and not isPlayerPart(target)) then
		return
	end

	if marking == "item" then
		if state.mode == "prompt" then
			local prompt = findPrompt(target)
			local key = prompt and promptKey(prompt)
			if key then
				addPromptMark(key)
				setMarking(nil)
			else
				setMarking(nil)
				itemBtn.Text = "NONE"
				task.delay(1.2, function()
					itemBtn.Text = marking == "item" and "TAP" or itemLabel()
				end)
			end
		else
			addMark(target.Name)
			setMarking(nil)
		end
	elseif marking == "drop" then
		local prompt = findPrompt(target)
		if prompt then
			setDrop(prompt, target.Name)
			setMarking(nil)
		else
			setMarking(nil)
			dropBtn.Text = "NONE"
			task.delay(1.2, function()
				dropBtn.Text = "+DROP"
			end)
		end
	end
end))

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