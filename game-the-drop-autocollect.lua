--[==[
 _  __    _    __   __ _
| |/ /   / \   \ \ / /| |
| ' /   / _ \   \ V / | |
| . \  / ___ \   | |  | |___
|_|\_\/_/   \_\  |_|  |_____|

 [+] script   : AUTO COLLECT SC (tanpa prompt)
 [+] coded by : Kayl
 [+] version  : 2.13.9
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
	version = "v2.13.9",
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

local ITEM_NAME = "coin"
local SETTLE_TIME = 0.1
local PICK_TIMEOUT = 0.5
local DONE_TIME = 3
local RETRY_TIME = 5
local IDLE_RESET = 2
local SAFE_DEPTH = 15
local HAZARD_GAP = 3
local AVOID_RADIUS = 6
local MAX_DOWN = 30
local MAX_UP = 60
local HOTKEY = Enum.KeyCode.F1
local CLICK_MIN, CLICK_MAX = 30, 90
local JUMP_MIN, JUMP_MAX = 45, 120
local RESCAN_TIME = 3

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

local candidates = {}
local skipped = setmetatable({}, { __mode = "k" })
local seenVisible = setmetatable({}, { __mode = "k" })

local collectToken = 0
local statusText = "Idle"
local flashUntil = 0
local saveConfig = function() end
local hazards = {}
local avoids = {}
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

local function baseOf(name)
	return (name:gsub("[%s_%-%.]*%d+$", ""))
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

local function coinTarget(inst)
	if not (inst:IsA("BasePart") or inst:IsA("Model")) or baseOf(inst.Name):lower() ~= ITEM_NAME then
		return nil
	end
	local part = inst
	if inst:IsA("Model") then
		local transmitter = inst:FindFirstChildWhichIsA("TouchTransmitter", true)
		part = (transmitter and transmitter.Parent)
			or inst.PrimaryPart
			or inst:FindFirstChildWhichIsA("BasePart", true)
	end
	if not part or isPlayerPart(part) or part:FindFirstAncestorOfClass("Tool") then
		return nil
	end
	return part
end

local function addCandidate(inst)
	local part = coinTarget(inst)
	if part then
		candidates[part] = true
		if part.Transparency < 0.99 then
			seenVisible[part] = true
		end
	end
	return part
end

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

local AVOID_WORDS = { "counter" }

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

local function sensibleHeight(y)
	if y <= workspace.FallenPartsDestroyHeight + 20 then
		return false
	end
	local low = startPos and startPos.Y
	if not low then
		return true
	end
	return y >= low - MAX_DOWN and y <= low + MAX_UP
end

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

local scanning = false

local function scan()
	if scanning then
		return
	end
	scanning = true
	tagAvoidPaths()
	for i, inst in ipairs(workspace:GetDescendants()) do
		local coin = addCandidate(inst)
		if inst:IsA("BasePart") then
			if isHazard(inst) then
				hazards[inst] = true
			end
			if coin ~= inst then
				tagAvoid(inst)
			end
		end
		if i % 3000 == 0 then
			task.wait()
		end
	end
	scanning = false
end

track(workspace.DescendantAdded:Connect(function(inst)
	task.defer(function()
		local coin = addCandidate(inst)
		if inst:IsA("BasePart") then
			if isHazard(inst) then
				hazards[inst] = true
			end
			if coin ~= inst then
				tagAvoid(inst)
			end
		end
	end)
end))

local function isGone(part)
	if not part:IsDescendantOf(workspace) then
		return true
	end
	if part.Transparency < 0.99 then
		seenVisible[part] = true
		return false
	end
	return seenVisible[part] == true
end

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
	local best, bestDist = nil, math.huge
	local reason = nil
	for part in pairs(candidates) do
		if not part:IsDescendantOf(workspace) then
			candidates[part] = nil
		elseif not isGone(part) and (skipped[part] == nil or skipped[part] < now) then
			local d = (part.Position - hrp.Position).Magnitude
			if d < bestDist then
				local why = unsafeReason(part)
				if why then
					reason = why
				else
					best, bestDist = part, d
				end
			end
		end
	end
	return best, reason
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

local function goSafe(hrp)
	if hrp and startPos then
		teleport(hrp, startPos)
	end
end

local function collectItem(part, token)
	local _, hum, hrp = getChar()
	if not hrp or not hum then
		return false
	end

	local origin = part.Position
	local hadTouch = part:FindFirstChildOfClass("TouchTransmitter") ~= nil
	local couldTouch = part.CanTouch

	local function taken()
		return isGone(part)
			or (hadTouch and part:FindFirstChildOfClass("TouchTransmitter") == nil)
			or (couldTouch and not part.CanTouch)
			or (part.Position - origin).Magnitude > 6
	end

	local goal = origin + Vector3.new(0, 1.5, 0)
	local floorY = floorBelow(part) or (origin.Y - 10)

	local function falling()
		local _, _, r = getChar()
		if r and r.Position.Y < floorY - 3 then
			goSafe(r)
			return true
		end
		return false
	end

	teleport(hrp, goal)
	hum:MoveTo(origin)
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

local function collectLoop(token)
	local lastScan = 0
	local idleSince = nil

	local function step()
		local _, hum, hrp = getChar()
		if not hrp or not hum or hum.Health <= 0 then
			setStatus("No character")
			task.wait(0.5)
			return
		end

		local part, reason = nearestItem(hrp)
		if part then
			idleSince = nil
			setStatus("Working")
			local result = collectItem(part, token)
			if result == true then
				skipped[part] = os.clock() + DONE_TIME
			elseif alive(token) then
				skipped[part] = os.clock() + RETRY_TIME
				if result == "danger" then
					flashStatus("Skip: unsafe")
					task.wait(0.5)
				end
			end
			RunService.Heartbeat:Wait()
			return
		end

		setStatus(reason and ("Unsafe: " .. reason) or "Waiting items")
		idleSince = idleSince or os.clock()
		if os.clock() - idleSince >= IDLE_RESET then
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
		local ok, err = pcall(step)
		if not ok then
			warn("[AutoCollect] " .. tostring(err))
			setStatus("Error: see F9")
			scanning = false
			task.wait(1)
		end
	end
end

local okVU, VirtualUser = pcall(game.GetService, game, "VirtualUser")
local okCore, CoreGui = pcall(game.GetService, game, "CoreGui")

local function overButton(x, y)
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

local function freeSpot(size)
	for _ = 1, 15 do
		local x = math.random(math.floor(size.X * 0.3), math.floor(size.X * 0.7))
		local y = math.random(math.floor(size.Y * 0.3), math.floor(size.Y * 0.65))
		if not overButton(x, y) and not overButton(x, y - 58) then
			return Vector2.new(x, y)
		end
	end
	return Vector2.new(0, 0)
end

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

local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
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
	CONFIG_FILE = (hasDir and (CONFIG_DIR .. "/coin_config_") or (CONFIG_DIR .. "_coin_config_"))
		.. tostring(game.PlaceId) .. ".json"
end

saveConfig = function()
	if not canSave then
		return
	end
	local p = root.Position
	local data = {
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

	local panel = data.panel
	if type(panel) == "table" and #panel == 4 then
		root.Position = UDim2.new(panel[1], panel[2], panel[3], panel[4])
	end
end

loadConfig()
task.spawn(scan)
paintMain()
setStatus(canSave and "Idle" or "Error: no save")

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