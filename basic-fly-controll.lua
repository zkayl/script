--[==[
 _  __    _    __   __ _     
| |/ /   / \   \ \ / /| |    
| ' /   / _ \   \ V / | |    
| . \  / ___ \   | |  | |___ 
|_|\_\/_/   \_\  |_|  |_____|

 [+] script   : FLY HACK [SIMPLE]
 [+] coded by : Kayl
]==]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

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

for _, name in ipairs({ "FlyGui_SCFYL", "FlyIntro_SCFYL" }) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local gui = create("ScreenGui", {
	Name = "FlyGui_SCFYL",
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ResetOnSpawn = false,
}, playerGui)

local WIDTH = 230
local HEADER = 30
local FULL_SIZE = UDim2.new(0, WIDTH, 0, 160)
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
	Text = "FLY",
	TextColor3 = COLOR.text,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.new(0, 12, 0, 0),
	Size = UDim2.new(0, 100, 0, HEADER),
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

section(0, "FLIGHT")

local flyBtn = makeButton(body, "FLY", UDim2.new(0, 0, 0, 16), UDim2.new(0, 100, 0, ROW))

local minusBtn = makeButton(body, "−", UDim2.new(0, 106, 0, 16), UDim2.new(0, 30, 0, ROW))
minusBtn.TextSize = 15

local speedLabel = create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "1",
	TextColor3 = COLOR.text,
	TextSize = 13,
	Position = UDim2.new(0, 136, 0, 16),
	Size = UDim2.new(0, 44, 0, ROW),
}, body)

local plusBtn = makeButton(body, "+", UDim2.new(0, 180, 0, 16), UDim2.new(0, 30, 0, ROW))
plusBtn.TextSize = 15

section(52, "HEIGHT")

local upBtn   = makeButton(body, "▲ UP", UDim2.new(0, 0, 0, 68), UDim2.new(0, 102, 0, ROW))
local downBtn = makeButton(body, "▼ DOWN", UDim2.new(0, 108, 0, 68), UDim2.new(0, 102, 0, ROW))

local INFO = {
	{ "FLY  [F1]", "Terbang. Karakter ngikutin arah kamera, gerak pakai WASD / joystick. Tekan F1 buat nyala / matiin." },
	{ "− / +", "Kurangin / tambah kecepatan terbang." },
	{ "▲ UP / ▼ DOWN", "Tahan buat naik / turun. Di keyboard: Spasi naik, LCtrl turun (pas lagi fly)." },
	{ "–", "Minimize panel." },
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

local flying = false
local speedLevel = 1
local walkToken = 0

local STATES = {
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Flying,
	Enum.HumanoidStateType.Freefall,
	Enum.HumanoidStateType.GettingUp,
	Enum.HumanoidStateType.Jumping,
	Enum.HumanoidStateType.Landed,
	Enum.HumanoidStateType.Physics,
	Enum.HumanoidStateType.PlatformStanding,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.Running,
	Enum.HumanoidStateType.RunningNoPhysics,
	Enum.HumanoidStateType.Seated,
	Enum.HumanoidStateType.StrafingNoPhysics,
	Enum.HumanoidStateType.Swimming,
}

local function setStates(hum, enabled)
	for _, state in ipairs(STATES) do
		hum:SetStateEnabled(state, enabled)
	end
end

local function getChar()
	local chr = player.Character
	local hum = chr and chr:FindFirstChildOfClass("Humanoid")
	return chr, hum
end

local function setFlyUI(on)
	flyBtn:SetAttribute("On", on)
	flyBtn.Text = "FLY"
	flyBtn.BackgroundColor3 = on and COLOR.onBg or COLOR.button
	flyBtn.TextColor3 = on and COLOR.onText or COLOR.text
end

local function stopWalk()
	walkToken += 1
end

local function startWalk()
	walkToken += 1
	local token = walkToken
	local chr, hum = getChar()
	if not (chr and hum) then return end

	for _ = 1, speedLevel do
		task.spawn(function()
			while walkToken == token and RunService.Heartbeat:Wait() and chr.Parent and hum.Parent do
				if hum.MoveDirection.Magnitude > 0 then
					chr:TranslateBy(hum.MoveDirection)
				end
			end
		end)
	end
end

local function stopFly()
	flying = false
	setFlyUI(false)
	stopWalk()

	local _, hum = getChar()
	if hum then
		setStates(hum, true)
		hum:ChangeState(Enum.HumanoidStateType.RunningNoPhysics)
	end
end

local function startFly()
	local chr, hum = getChar()
	if not hum then return end

	local root = chr:FindFirstChild("UpperTorso") or chr:FindFirstChild("Torso")
	if not root then return end

	flying = true
	setFlyUI(true)
	startWalk()

	local animate = chr:FindFirstChild("Animate")
	if animate then animate.Disabled = true end
	for _, animTrack in ipairs(hum:GetPlayingAnimationTracks()) do
		animTrack:AdjustSpeed(0)
	end

	setStates(hum, false)
	hum:ChangeState(Enum.HumanoidStateType.Swimming)
	hum.PlatformStand = true

	local bg = create("BodyGyro", {
		P = 9e4,
		MaxTorque = Vector3.new(9e9, 9e9, 9e9),
		CFrame = root.CFrame,
	}, root)
	local bv = create("BodyVelocity", {
		Velocity = Vector3.new(0, 0.1, 0),
		MaxForce = Vector3.new(9e9, 9e9, 9e9),
	}, root)

	while flying and hum.Parent do
		RunService.RenderStepped:Wait()
		bv.Velocity = Vector3.zero
		bg.CFrame = workspace.CurrentCamera.CFrame
	end

	bg:Destroy()
	bv:Destroy()
	if hum.Parent then hum.PlatformStand = false end
	if animate then animate.Disabled = false end
	stopWalk()
end

flyBtn.MouseButton1Click:Connect(function()
	if flying then
		stopFly()
	else
		task.spawn(startFly)
	end
end)

local function updateSpeed()
	speedLabel.Text = tostring(speedLevel)
	if flying then startWalk() end
end

plusBtn.MouseButton1Click:Connect(function()
	speedLevel += 1
	updateSpeed()
end)

minusBtn.MouseButton1Click:Connect(function()
	if speedLevel > 1 then
		speedLevel -= 1
		updateSpeed()
	end
end)

local function holdButton(btn, direction)
	local holding = false

	btn.MouseButton1Down:Connect(function()
		holding = true
		while holding do
			local chr = player.Character
			local root = chr and chr:FindFirstChild("HumanoidRootPart")
			if root then
				root.CFrame = root.CFrame * CFrame.new(0, direction, 0)
			end
			task.wait()
		end
	end)

	local function release() holding = false end
	btn.MouseButton1Up:Connect(release)
	btn.MouseLeave:Connect(release)
end

holdButton(upBtn, 1)
holdButton(downBtn, -1)
local keyUp, keyDown = false, false

track(UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.KeyCode == Enum.KeyCode.F1 then
		if flying then
			stopFly()
		else
			task.spawn(startFly)
		end
	elseif input.KeyCode == Enum.KeyCode.Space then
		keyUp = true
	elseif input.KeyCode == Enum.KeyCode.LeftControl then
		keyDown = true
	end
end))

track(UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Space then
		keyUp = false
	elseif input.KeyCode == Enum.KeyCode.LeftControl then
		keyDown = false
	end
end))

track(RunService.Heartbeat:Connect(function()
	if not flying then return end
	local dir = (keyUp and 1 or 0) - (keyDown and 1 or 0)
	if dir == 0 then return end
	local chr = player.Character
	local root = chr and chr:FindFirstChild("HumanoidRootPart")
	if root then
		root.CFrame = root.CFrame * CFrame.new(0, dir, 0)
	end
end))

track(player.CharacterAdded:Connect(function(char)
	flying = false
	setFlyUI(false)
	stopWalk()
	task.wait(0.7)

	local hum = char:FindFirstChildOfClass("Humanoid")
	local animate = char:FindFirstChild("Animate")
	if hum then hum.PlatformStand = false end
	if animate then animate.Disabled = false end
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
	if flying then stopFly() end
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
		Name = "FlyIntro_SCFYL",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)

	local intro = create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "Fly by Kayl",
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