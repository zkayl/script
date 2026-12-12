--[==[
 _  __    _    __   __ _
| |/ /   / \   \ \ / /| |
| ' /   / _ \   \ V / | |
| . \  / ___ \   | |  | |___
|_|\_\/_/   \_\  |_|  |_____|

 [+] script   : AUTO COLLECT SC MILKXP
 [+] coded by : Kayl
 [+] version  : 1.0.6
]==]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local META = {
	title = "AUTO COLLECT MILK-XP",
	version = "v1.0.6",
	author = "Kayl",
	guiName = "AutoCollectPromptGui_SCFYL",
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

local DROP_POS = Vector3.new(17, 6, 2)
local ITEM_ROOT = "ItemSpawns"
local ITEM_PARENT = "Item"
local ITEM_NAME = "Outline"

local SETTLE_TIME = 0.05
local PROMPT_TIMEOUT = 0.8
local TRIGGER_GAP = 0.15
local PROMPT_NEAR = 12
local SCENE_DELAY = 0.15
local DROP_WAIT = 0.3
local DONE_TIME = 3
local RETRY_TIME = 5
local IDLE_DROP = 2
local JUMP_MIN, JUMP_MAX = 45, 120
local HOTKEY = Enum.KeyCode.F1
local DROP_WORDS = { "drop", "deposit", "sell", "setor", "submit", "deliver", "turn in", "open", "box", "cash" }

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
	for _, name in ipairs({ META.guiName, "AutoCollectPromptIntro_SCFYL" }) do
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

local connections = {}
local function track(conn)
	table.insert(connections, conn)
	return conn
end

local function log(text)
	if statusLbl.Text ~= text then
		statusLbl.Text = text
		print("[AutoCollect] " .. text)
	end
end

local token = 0
local skipped = setmetatable({}, { __mode = "k" })
local dropPrompt = nil

local function getChar()
	local chr = player.Character
	local hum = chr and chr:FindFirstChildOfClass("Humanoid")
	local hrp = chr and chr:FindFirstChild("HumanoidRootPart")
	return chr, hum, hrp
end

local function alive(myToken)
	return running and token == myToken and gui.Parent ~= nil
end

local function teleport(hrp, pos)
	local _, hum = getChar()
	if hum and hum.SeatPart then
		hum.Sit = false
		task.wait(0.1)
	end
	hrp.Anchored = false
	hrp.CFrame = CFrame.new(pos)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
end

local function promptPos(prompt)
	local p = prompt.Parent
	if p and p:IsA("BasePart") then
		return p.Position
	end
	if p and p:IsA("Attachment") then
		return p.WorldPosition
	end
	if p and p:IsA("Model") then
		return p:GetPivot().Position
	end
	return nil
end

local function triggerPrompt(prompt)
	pcall(function()
		prompt.RequiresLineOfSight = false
		prompt.HoldDuration = 0
	end)
	if typeof(fireproximityprompt) == "function" then
		pcall(fireproximityprompt, prompt)
	else
		pcall(function()
			prompt:InputHoldBegin()
			task.wait(0.05)
			prompt:InputHoldEnd()
		end)
	end
end

local function findItems(folder)
	local list = {}
	for _, d in ipairs(folder:GetDescendants()) do
		if d.Name == ITEM_NAME and d:IsA("BasePart") and d.Parent.Name == ITEM_PARENT then
			table.insert(list, d)
		end
	end
	return list
end

local function itemPrompt(part)
	local item = part.Parent
	for _, holder in ipairs({ item, item.Parent }) do
		local best, bestDist, bestOn = nil, math.huge, false
		for _, d in ipairs(holder:GetDescendants()) do
			if d:IsA("ProximityPrompt") then
				local pos = promptPos(d)
				local dist = pos and (pos - part.Position).Magnitude
				if dist and dist <= PROMPT_NEAR
					and ((d.Enabled and not bestOn) or (d.Enabled == bestOn and dist < bestDist)) then
					best, bestDist, bestOn = d, dist, d.Enabled
				end
			end
		end
		if best then
			return best
		end
	end
	return nil
end

local function nearestItem(hrp)
	local folder = workspace:FindFirstChild(ITEM_ROOT)
	if not folder then
		return nil, nil, "No ItemSpawns"
	end

	local items = findItems(folder)
	local now = os.clock()
	local best, bestPrompt, bestScore = nil, nil, math.huge
	local noPrompt, cooling = false, false
	for _, part in ipairs(items) do
		if skipped[part] and skipped[part] > now then
			cooling = true
		else
			local prompt = itemPrompt(part)
			if not prompt then
				noPrompt = true
			else
				local score = (part.Position - hrp.Position).Magnitude + (prompt.Enabled and 0 or 1e6)
				if score < bestScore then
					best, bestPrompt, bestScore = part, prompt, score
				end
			end
		end
	end

	if best then
		return best, bestPrompt
	end
	local note = (noPrompt and "No prompt")
		or (cooling and "Cooldown")
		or "Waiting items"
	return nil, nil, note
end

local function collect(part, prompt, myToken)
	local _, _, hrp = getChar()
	if not hrp then
		return false
	end

	local parent = part.Parent
	local origin = part.Position
	local visible = part.Transparency < 0.99
	local wasOn = prompt.Enabled

	local function taken()
		if prompt.Enabled then
			wasOn = true
		end
		return part.Parent ~= parent
			or not part:IsDescendantOf(workspace)
			or (visible and part.Transparency >= 0.99)
			or (part.Position - origin).Magnitude > 6
			or not prompt:IsDescendantOf(workspace)
			or (wasOn and not prompt.Enabled)
	end

	teleport(hrp, (promptPos(prompt) or origin) + Vector3.new(0, 1.5, 0))
	task.wait(SETTLE_TIME)

	local started = os.clock()
	local lastFire = 0
	while os.clock() - started < PROMPT_TIMEOUT do
		if not alive(myToken) then
			return false
		end
		if taken() then
			return true
		end
		if os.clock() - lastFire >= TRIGGER_GAP then
			lastFire = os.clock()
			triggerPrompt(prompt)
		end
		task.wait()
	end

	if taken() then
		return true
	end
	return wasOn and false or "off"
end

local function findDropPrompt()
	if dropPrompt and dropPrompt:IsDescendantOf(workspace) then
		return dropPrompt
	end
	dropPrompt = nil

	local items = workspace:FindFirstChild(ITEM_ROOT)
	local bestScore, bestDist = -1, math.huge
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and not (items and d:IsDescendantOf(items)) then
			local pos = promptPos(d)
			local dist = pos and (pos - DROP_POS).Magnitude
			if dist and dist <= d.MaxActivationDistance + 2 then
				local text = (d.ActionText .. " " .. d.ObjectText .. " " .. d.Name .. " " .. d.Parent.Name):lower()
				local score = 0
				for i, word in ipairs(DROP_WORDS) do
					if text:find(word, 1, true) then
						score = math.max(score, #DROP_WORDS - i + 1)
					end
				end
				if score > bestScore or (score == bestScore and dist < bestDist) then
					dropPrompt, bestScore, bestDist = d, score, dist
				end
			end
		end
	end
	return dropPrompt
end

local function skipScene()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = remotes and remotes:FindFirstChild("OpenBox")
	if remote then
		pcall(function()
			remote:FireServer(nil)
		end)
	end

	local cam = workspace.CurrentCamera
	local _, hum = getChar()
	if cam and cam.CameraType == Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Custom
		if hum then
			cam.CameraSubject = hum
		end
	end
end

local function sell()
	local _, _, hrp = getChar()
	if not hrp then
		return false
	end
	log("Selling")
	teleport(hrp, DROP_POS)
	task.wait(SETTLE_TIME)

	local prompt = findDropPrompt()
	local waited = 0
	while not prompt and waited < 1.5 do
		task.wait(0.1)
		waited += 0.1
		prompt = findDropPrompt()
	end
	if not prompt then
		log("No drop prompt")
		return false
	end

	triggerPrompt(prompt)
	task.wait(SCENE_DELAY)
	skipScene()
	log("Sold")
	task.wait(DROP_WAIT)
	return true
end

local function collectLoop(myToken)
	local holding = false
	local idleSince = nil

	local function step()
		local _, hum, hrp = getChar()
		if not hrp or not hum or hum.Health <= 0 then
			log("No character")
			task.wait(0.5)
			return
		end

		local part, prompt, note = nearestItem(hrp)
		if part then
			idleSince = nil
			log("Working")
			local result = collect(part, prompt, myToken)
			if not alive(myToken) then
				return
			end
			if result == true then
				skipped[part] = os.clock() + DONE_TIME
				log("Collected")
				holding = not sell()
			else
				skipped[part] = os.clock() + RETRY_TIME
				if result == "off" then
					log("Prompt off")
				else
					holding = true
					log("Retry")
				end
			end
			task.wait()
			return
		end

		log(note)
		idleSince = idleSince or os.clock()
		if holding and os.clock() - idleSince >= IDLE_DROP then
			holding = not sell()
			idleSince = nil
		end
		task.wait(0.5)
	end

	while alive(myToken) do
		local ok, err = pcall(step)
		if not ok then
			warn("[AutoCollect] " .. tostring(err))
			log("Error: see F9")
			task.wait(1)
		end
	end
end

local function antiAfk(myToken)
	local nextJump = os.clock() + math.random(JUMP_MIN, JUMP_MAX)
	while alive(myToken) do
		if os.clock() >= nextJump then
			nextJump = os.clock() + math.random(JUMP_MIN, JUMP_MAX)
			local _, hum = getChar()
			if hum and hum.Health > 0 and not hum.SeatPart then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end
		task.wait(1)
	end
end

local function setRunning(on)
	running = on
	token += 1
	paintMain()
	if on then
		table.clear(skipped)
		log("Working")
		task.spawn(collectLoop, token)
		task.spawn(antiAfk, token)
	else
		log("Idle")
	end
end

local function toggleRun()
	setRunning(not running)
end

mainBtn.MouseButton1Click:Connect(toggleRun)
miniRun.MouseButton1Click:Connect(toggleRun)

track(UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == HOTKEY and not UserInputService:GetFocusedTextBox() then
		toggleRun()
	end
end))

track(player.Idled:Connect(function()
	if not running then
		return
	end
	pcall(function()
		local virtualUser = game:GetService("VirtualUser")
		virtualUser:CaptureController()
		virtualUser:ClickButton2(Vector2.new(0, 0))
	end)
end))

local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

paintMain()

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
	versionLbl.Size = body.Visible and UDim2.new(1, -34, 1, 0) or UDim2.new(1, -80, 1, 0)
end)

closeBtn.MouseButton1Click:Connect(function()
	setRunning(false)
	for _, conn in ipairs(connections) do
		conn:Disconnect()
	end
	gui:Destroy()
end)

pcall(function()
	StarterGui:SetCore("SendNotification", {
		Title = META.title,
		Text = "by " .. META.author,
		Duration = 4,
	})
end)

task.spawn(function()
	local introGui = newScreenGui("AutoCollectPromptIntro_SCFYL", { IgnoreGuiInset = true })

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