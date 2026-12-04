--[==[
 _  __    _    __   __ _
| |/ /   / \   \ \ / /| |
| ' /   / _ \   \ V / | |
| . \  / ___ \   | |  | |___
|_|\_\/_/   \_\  |_|  |_____|

 [+] script   : UTILITY SC AIO
 [+] coded by : Kayl
]==]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer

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

local FLY_STEP = 25
local RUN_STEP = 12
local MAX_LEVEL = 20

local state = { fly = false, run = false, noclip = false, jump = false, collect = false, instant = false, unfreeze = false }
local levels = { fly = 1, run = 1, batch = 1 }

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

local playerGui = player:WaitForChild("PlayerGui")
for _, name in ipairs({ "UtilGui_SCFYL", "UtilIntro_SCFYL" }) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local gui = create("ScreenGui", {
	Name = "UtilGui_SCFYL",
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ResetOnSpawn = false,
}, playerGui)

local WIDTH = 230
local HEADER = 30
local FULL_SIZE = UDim2.new(0, WIDTH, 0, 356)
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

create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "UTILITY AIO",
	TextColor3 = COLOR.text,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.new(0, 12, 0, 0),
	Size = UDim2.new(0, 100, 0, HEADER),
}, frame)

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
	}, frame)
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

local function makeRow(y, text, key)
	local toggle = makeButton(body, text, UDim2.new(0, 0, 0, y), UDim2.new(0, 100, 0, ROW))

	local minus = makeButton(body, "−", UDim2.new(0, 106, 0, y), UDim2.new(0, 30, 0, ROW))
	minus.TextSize = 15

	local label = create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "1",
		TextColor3 = COLOR.text,
		TextSize = 13,
		Position = UDim2.new(0, 136, 0, y),
		Size = UDim2.new(0, 44, 0, ROW),
	}, body)

	local plus = makeButton(body, "+", UDim2.new(0, 180, 0, y), UDim2.new(0, 30, 0, ROW))
	plus.TextSize = 15

	minus.MouseButton1Click:Connect(function()
		if levels[key] > 1 then
			levels[key] -= 1
			label.Text = tostring(levels[key])
		end
	end)
	plus.MouseButton1Click:Connect(function()
		if levels[key] < (key == "batch" and 99 or MAX_LEVEL) then
			levels[key] += 1
			label.Text = tostring(levels[key])
		end
	end)

	return toggle
end

local function makePair(y, leftText, rightText)
	local left = makeButton(body, leftText, UDim2.new(0, 0, 0, y), UDim2.new(0, 102, 0, ROW))
	local right = makeButton(body, rightText, UDim2.new(0, 108, 0, y), UDim2.new(0, 102, 0, ROW))
	return left, right
end

local function makeSmall(text, x, y)
	local b = makeButton(body, text, UDim2.new(0, x, 0, y), UDim2.new(0, 48, 0, ROW))
	b.TextSize = 10
	return b
end

section(0, "MOVEMENT")
local flyBtn = makeRow(16, "FLY", "fly")
local runBtn = makeRow(50, "RUN", "run")
local noclipBtn, jumpBtn = makePair(84, "NOCLIP", "INF JUMP")

section(122, "FARM")
local pointBtn = makeSmall("+POINT", 0, 138)
local itemBtn  = makeSmall("+ITEM", 54, 138)
local dropBtn  = makeSmall("+DROP", 108, 138)
local okBtn    = makeSmall("+OK", 162, 138)

local collectBtn = makeRow(172, "AUTO", "batch")
local instantBtn, freezeBtn = makePair(206, "INSTANT", "NO FREEZE")

local list = create("ScrollingFrame", {
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = COLOR.dim,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	Position = UDim2.new(0, 0, 0, 244),
	Size = UDim2.new(1, 0, 0, 64),
}, body)
create("UIListLayout", {
	Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, list)

local INFO = {
	{ "FLY", "Terbang. WASD gerak, Space/E naik, Shift/Q turun. Angka = kecepatan." },
	{ "RUN", "Lari cepat. Angka = kecepatan." },
	{ "NOCLIP", "Tembus dinding dan objek." },
	{ "INF JUMP", "Bisa lompat terus di udara." },
	{ "+POINT", "Simpan posisi sekarang. Tekan TP di list buat balik ke situ." },
	{ "+ITEM", "Tekan, lalu tap item di map. Semua item dengan nama sama ikut ditandai." },
	{ "+DROP", "Tekan, lalu tap tempat setor (yang ada prompt-nya)." },
	{ "+OK", "Tekan, lalu tap tombol dialog game yang gak ketutup otomatis." },
	{ "AUTO", "Ambil item otomatis lalu setor. Angka = jumlah item sebelum setor." },
	{ "INSTANT", "Prompt \"tahan tombol\" langsung selesai tanpa nunggu." },
	{ "NO FREEZE", "Karakter gak bisa dibekukan pas dialog / cutscene." },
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

do
	local dragging, dragStart, startPos

	frame.InputBegan:Connect(function(input)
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

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)
end

local connections = {}
local function track(conn)
	table.insert(connections, conn)
	return conn
end

local flyConn, flyGyro, flyVel
local upHeld, downHeld = false, false

local function stopFly()
	state.fly = false
	setToggle(flyBtn, false)

	if flyConn then
		flyConn:Disconnect()
		flyConn = nil
	end
	if flyGyro then flyGyro:Destroy() flyGyro = nil end
	if flyVel then flyVel:Destroy() flyVel = nil end

	local _, hum = getChar()
	if hum then hum.PlatformStand = false end
end

local function startFly()
	local _, hum, root = getChar()
	if not (hum and root) then return end

	state.fly = true
	setToggle(flyBtn, true)

	flyGyro = create("BodyGyro", {
		P = 9e4,
		MaxTorque = Vector3.new(9e9, 9e9, 9e9),
		CFrame = root.CFrame,
	}, root)
	flyVel = create("BodyVelocity", {
		Velocity = Vector3.zero,
		MaxForce = Vector3.new(9e9, 9e9, 9e9),
	}, root)
	hum.PlatformStand = true

	flyConn = RunService.RenderStepped:Connect(function()
		if not (root.Parent and hum.Parent) then
			stopFly()
			return
		end

		local cam = workspace.CurrentCamera
		local look = cam.CFrame.LookVector
		local move = hum.MoveDirection
		local speed = FLY_STEP * levels.fly
		local velocity = Vector3.zero

		if move.Magnitude > 0 then
			local flat = Vector3.new(look.X, 0, look.Z)
			local forward = flat.Magnitude > 0 and move:Dot(flat.Unit) or 0
			velocity = move * speed + Vector3.new(0, look.Y * forward * speed, 0)
		end

		if upHeld then velocity += Vector3.new(0, speed, 0) end
		if downHeld then velocity -= Vector3.new(0, speed, 0) end

		flyVel.Velocity = velocity
		flyGyro.CFrame = cam.CFrame
	end)
end

track(UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E then
		upHeld = true
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.Q then
		downHeld = true
	end
end))

track(UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E then
		upHeld = false
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.Q then
		downHeld = false
	end
end))

track(RunService.Heartbeat:Connect(function(dt)
	if not state.run or state.fly then return end

	local chr, hum = getChar()
	if hum and hum.Health > 0 and hum.MoveDirection.Magnitude > 0 then
		chr:TranslateBy(hum.MoveDirection * levels.run * RUN_STEP * dt)
	end
end))

local collided = {}

local function restoreCollision()
	for part in pairs(collided) do
		if part.Parent then
			part.CanCollide = true
		end
	end
	collided = {}
end

local function applyNoclip()
	if not state.noclip then return end

	local chr = getChar()
	if not chr then return end

	for _, part in ipairs(chr:GetDescendants()) do
		if part:IsA("BasePart") and part.CanCollide then
			collided[part] = true
			part.CanCollide = false
		end
	end
end

track(RunService.Stepped:Connect(applyNoclip))
track(RunService.Heartbeat:Connect(applyNoclip))

track(UserInputService.JumpRequest:Connect(function()
	if not state.jump then return end

	local _, hum = getChar()
	if hum then
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end))

local marked = {}
local candidates = {}
local marking = nil
local collectToken = 0
local dropPrompt = nil
local dropFrame = nil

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

local okNames = {}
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
		if not state.fly then hum.PlatformStand = false end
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

local function collectLoop(token)
	scan()

	while state.collect and collectToken == token do
		local _, _, root = getChar()
		if root then
			local origin = root.CFrame
			local queue = {}

			for part in pairs(candidates) do
				if part.Parent then
					table.insert(queue, part)
				else
					candidates[part] = nil
				end
			end

			local carried = 0
			local moved = false

			for _, part in ipairs(queue) do
				if not (state.collect and collectToken == token) then break end

				if part.Parent and collectPart(part) then
					moved = true
					carried += 1
					if dropPrompt and carried >= levels.batch then
						deliver()
						carried = 0
					end
				end
				task.wait(0.1)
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

	if next(marked) == nil then
		collectBtn.Text = "MARK ITEM"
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

local function addListItem(order, text, withTeleport, onDelete, onTeleport)
	local item = create("Frame", {
		BackgroundColor3 = COLOR.panel,
		BorderSizePixel = 0,
		LayoutOrder = order,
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
		Size = UDim2.new(1, withTeleport and -100 or -50, 1, 0),
	}, item)

	if withTeleport then
		local tpBtn = makeButton(item, "TP", UDim2.new(1, -90, 0, 3), UDim2.new(0, 40, 0, 20))
		tpBtn.TextSize = 11
		tpBtn.MouseButton1Click:Connect(onTeleport)
	end

	local delBtn = makeButton(item, "×", UDim2.new(1, -46, 0, 3), UDim2.new(0, 40, 0, 20))
	delBtn.TextSize = 14
	delBtn.MouseButton1Click:Connect(function()
		onDelete()
		item:Destroy()
	end)

	return item
end

local listOrder = 0
local usedPoints = {}

local function nextPointNumber()
	local n = 1
	while usedPoints[n] do
		n += 1
	end
	return n
end

pointBtn.MouseButton1Click:Connect(function()
	local _, _, root = getChar()
	if not root then return end

	listOrder += 1
	local cframe = root.CFrame
	local number = nextPointNumber()
	usedPoints[number] = true

	addListItem(listOrder, "Point " .. number, true, function()
		usedPoints[number] = nil
	end, function()
		local _, _, currentRoot = getChar()
		if currentRoot then
			currentRoot.CFrame = cframe + Vector3.new(0, 3, 0)
			currentRoot.AssemblyLinearVelocity = Vector3.zero
		end
	end)
end)

local function setMarking(mode)
	marking = mode

	setToggle(itemBtn, mode == "item")
	itemBtn.Text = mode == "item" and "TAP" or "+ITEM"

	setToggle(dropBtn, mode == "drop")
	dropBtn.Text = mode == "drop" and "TAP" or "+DROP"

	setToggle(okBtn, mode == "ok")
	okBtn.Text = mode == "ok" and "TAP" or "+OK"
end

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
	listOrder += 1

	addListItem(listOrder, "Item: " .. name, false, function()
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

local function addOk(name)
	if okNames[name] then return end

	okNames[name] = true
	listOrder += 1

	addListItem(listOrder, "OK: " .. name, false, function()
		okNames[name] = nil
	end)
end

local function setDrop(prompt, name)
	if dropFrame then
		dropFrame:Destroy()
	end

	dropPrompt = prompt
	listOrder += 1

	dropFrame = addListItem(listOrder, "Drop: " .. name, false, function()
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
		addMark(target.Name)
		setMarking(nil)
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

flyBtn.MouseButton1Click:Connect(function()
	if state.fly then
		stopFly()
	else
		startFly()
	end
end)

runBtn.MouseButton1Click:Connect(function()
	state.run = not state.run
	setToggle(runBtn, state.run)
end)

noclipBtn.MouseButton1Click:Connect(function()
	state.noclip = not state.noclip
	setToggle(noclipBtn, state.noclip)
	if not state.noclip then
		restoreCollision()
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

jumpBtn.MouseButton1Click:Connect(function()
	state.jump = not state.jump
	setToggle(jumpBtn, state.jump)
end)

track(player.CharacterAdded:Connect(function()
	stopFly()
	collided = {}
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
	stopFly()
	stopCollect()
	setMarking(nil)
	state.run = false
	state.noclip = false
	state.jump = false
	restoreCollision()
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
		Name = "UtilIntro_SCFYL",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)

	local intro = create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "Utility by Kayl",
		TextColor3 = COLOR.onBg,
		TextSize = 36,
		TextTransparency = 1,
		TextStrokeColor3 = Color3.new(0, 0, 0),
		TextStrokeTransparency = 1,
		Position = UDim2.new(0.5, 0, 0.45, 0),
		Size = UDim2.new(0, 400, 0, 60),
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