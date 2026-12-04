--[==[
 _  __    _    __   __ _
| |/ /   / \   \ \ / /| |
| ' /   / _ \   \ V / | |
| . \  / ___ \   | |  | |___
|_|\_\/_/   \_\  |_|  |_____|

 [+] script   : AUTO MINING [Grow a Town] [ONE CLICK]
 [+] coded by : Kayl
 [+] created  : 2026-11-30
 [+] version  : 4.0.0 (simple, pilih area)
]==]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local GuiService = game:GetService("GuiService")
local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer

local golpeRemote
do
    local remotes = ReplicatedStorage:FindFirstChild("MinasRemotes")
    golpeRemote = remotes and remotes:FindFirstChild("Golpe")
end

local golpeMode = "ORIGINAL"
local golpeHookReady = false

if golpeRemote
    and typeof(hookmetamethod) == "function"
    and typeof(getnamecallmethod) == "function"
    and typeof(newcclosure) == "function" then

    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        if self == golpeRemote and getnamecallmethod() == "FireServer" and golpeMode == "TRUE" then
            local args = table.pack(...)
            args[2] = true
            return oldNamecall(self, table.unpack(args, 1, args.n))
        end
        return oldNamecall(self, ...)
    end))
    golpeHookReady = true
end

local COLOR = {
	bg      = Color3.fromRGB(16, 16, 16),
	stroke  = Color3.fromRGB(44, 44, 44),
	button  = Color3.fromRGB(34, 34, 34),
	hover   = Color3.fromRGB(50, 50, 50),
	text    = Color3.fromRGB(235, 235, 235),
	dim     = Color3.fromRGB(115, 115, 115),
	onBg    = Color3.fromRGB(240, 240, 240),
	onText  = Color3.fromRGB(15, 15, 15),
}

local AREA_RADIUS = 100

local DETECT_RADIUS = 80

local DEFEND_RADIUS = 25
local DEFEND_TRIGGER = 12
local ATTACK_RANGE = 7
local DEFEND_MAX = 30

local WALK_TIMEOUT = 20
local ARRIVE_DIST = 5
local CLICK_DELAY = 0.15
local MAX_TIME = 12
local SKIP_TIME = 20
local STAND_OFFSET = Vector3.new(3.5, 3, 0)
local CAMERA_OFFSET = Vector3.new(0, 6, 6)

local AREAS = {
	{ name = "Cave",    pos = Vector3.new(0, 3, -75) },
	{ name = "Crystal", pos = Vector3.new(0, 3, -310) },
	{ name = "Magma",   pos = Vector3.new(0, 3, -570) },
}
local areaIndex = 1
local mineStand = CFrame.new(AREAS[areaIndex].pos)

local MARKET_POS = Vector3.new(-62, 3, 75)
local marketStand = CFrame.new(MARKET_POS)
local marketPrompt = nil

local CONFIG_DIR = "KaylMine"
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
	if hasDir then
		CONFIG_FILE = CONFIG_DIR .. "/config_" .. tostring(game.PlaceId) .. ".json"
	else
		CONFIG_FILE = CONFIG_DIR .. "_config_" .. tostring(game.PlaceId) .. ".json"
	end
end

local saveConfig = function() end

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

local playerGui = player:WaitForChild("PlayerGui")
for _, name in ipairs({ "MineGui_MINEYL", "MineIntro_MINEYL" }) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local gui = create("ScreenGui", {
	Name = "MineGui_MINEYL",
	DisplayOrder = 999999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ResetOnSpawn = false,
}, playerGui)

local WIDTH = 200
local HEADER = 30
local FULL_SIZE = UDim2.new(0, WIDTH, 0, HEADER + 260)
local INFO_SIZE = UDim2.new(0, WIDTH, 0, HEADER + 256)
local MINI_SIZE = UDim2.new(0, WIDTH, 0, HEADER + 22)

local frame = create("Frame", {
	Name = "Main",
	Active = true,
	BackgroundColor3 = COLOR.bg,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
	Position = UDim2.new(0.1, 0, 0.4, 0),
	Size = FULL_SIZE,
}, gui)
round(frame, 10)
create("UIStroke", { Color = COLOR.stroke, Thickness = 1 }, frame)

local titleLabel = create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	RichText = true,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Text = 'FULL AUTO MINING\n<font size="9" color="#737373">[Grow a Town]</font>',
	TextColor3 = COLOR.text,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.new(0, 12, 0, 0),
	Size = UDim2.new(0, 116, 0, HEADER),
}, frame)
local TITLE_FULL = titleLabel.Text

local miniStatus = create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	Text = "Idle | Mode: standby",
	TextColor3 = COLOR.dim,
	TextScaled = true,
	TextWrapped = false,
	TextXAlignment = Enum.TextXAlignment.Center,
	Visible = false,
	Position = UDim2.new(0, 12, 0, HEADER + 2),
	Size = UDim2.new(1, -24, 0, 14),
}, frame)
create("UITextSizeConstraint", { MaxTextSize = 10, MinTextSize = 7 }, miniStatus)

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
	Size = UDim2.new(1, -20, 0, 246),
}, frame)

local function sectionLabel(text, y)
	create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextColor3 = COLOR.dim,
		TextSize = 7,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(0, 0, 0, y),
		Size = UDim2.new(1, 0, 0, 12),
	}, body)
end

local function sectionLine(y)
	create("Frame", {
		BackgroundColor3 = COLOR.stroke,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, y),
		Size = UDim2.new(1, 0, 0, 1),
	}, body)
end

sectionLabel("AREA", 0)
local areaBtn = makeButton(body, "CAVE", UDim2.new(0, 0, 0, 14), UDim2.new(1, 0, 0, 26))

local function setArea(i)
	areaIndex = i
	mineStand = CFrame.new(AREAS[i].pos)
	areaBtn.Text = AREAS[i].name:upper()
end
setArea(areaIndex)

sectionLine(48)

sectionLabel("SETTINGS", 54)

local tpBtn = makeButton(body, "TELEPORT", UDim2.new(0, 0, 0, 70), UDim2.new(0, 70, 0, 24))
local walkBtn = makeButton(body, "WALK", UDim2.new(0, 74, 0, 70), UDim2.new(0, 52, 0, 24))
local autoBtn = makeButton(body, "AUTO", UDim2.new(0, 130, 0, 70), UDim2.new(0, 50, 0, 24))
tpBtn.TextSize = 10
walkBtn.TextSize = 10
autoBtn.TextSize = 10

local moveMode = "walk"

local function setMoveMode(mode)
	moveMode = mode
	for btn, m in pairs({ [tpBtn] = "tp", [walkBtn] = "walk", [autoBtn] = "auto" }) do
		local on = (m == mode)
		btn:SetAttribute("On", on)
		btn.BackgroundColor3 = on and COLOR.onBg or COLOR.button
		btn.TextColor3 = on and COLOR.onText or COLOR.text
	end
end

setMoveMode("walk")
tpBtn.MouseButton1Click:Connect(function() setMoveMode("tp"); saveConfig() end)
walkBtn.MouseButton1Click:Connect(function() setMoveMode("walk"); saveConfig() end)
autoBtn.MouseButton1Click:Connect(function() setMoveMode("auto"); saveConfig() end)

local noclipBtn = makeButton(body, "NOCLIP", UDim2.new(0, 0, 0, 100), UDim2.new(0, 88, 0, 24))
noclipBtn.TextSize = 10
local noclip = false

local function setNoclipUI(on)
	noclip = on
	noclipBtn:SetAttribute("On", on)
	noclipBtn.BackgroundColor3 = on and COLOR.onBg or COLOR.button
	noclipBtn.TextColor3 = on and COLOR.onText or COLOR.text
end

local defendBtn = makeButton(body, "DEFEND", UDim2.new(0, 92, 0, 100), UDim2.new(0, 88, 0, 24))
defendBtn.TextSize = 10
local defendOn = false

local function setDefendUI(on)
	defendOn = on
	defendBtn:SetAttribute("On", on)
	defendBtn.BackgroundColor3 = on and COLOR.onBg or COLOR.button
	defendBtn.TextColor3 = on and COLOR.onText or COLOR.text
end
defendBtn.MouseButton1Click:Connect(function()
	setDefendUI(not defendOn)
	saveConfig()
end)

sectionLine(128)

sectionLabel("GOLPE BOOLEAN", 132)
local originalBtn = makeButton(body, "ORIGINAL", UDim2.new(0, 0, 0, 146), UDim2.new(0.49, -3, 0, 24))
local trueBtn = makeButton(body, "TRUE", UDim2.new(0.51, 3, 0, 146), UDim2.new(0.49, -3, 0, 24))
originalBtn.TextSize = 10
trueBtn.TextSize = 10

local function setGolpeMode(mode)
    golpeMode = mode
    for btn, selected in pairs({
        [originalBtn] = mode == "ORIGINAL",
        [trueBtn] = mode == "TRUE",
    }) do
        btn:SetAttribute("On", selected)
        btn.BackgroundColor3 = selected and COLOR.onBg or COLOR.button
        btn.TextColor3 = selected and COLOR.onText or COLOR.text
    end
end

originalBtn.MouseButton1Click:Connect(function()
    setGolpeMode("ORIGINAL")
end)

trueBtn.MouseButton1Click:Connect(function()
    setGolpeMode("TRUE")
end)

setGolpeMode("ORIGINAL")

if not golpeHookReady then
    originalBtn.Text = "ORIGINAL *"
    trueBtn.Text = "TRUE *"
end

sectionLine(178)
local mineBtn = makeButton(body, "START [F1]", UDim2.new(0, 0, 0, 188), UDim2.new(1, 0, 0, 28))

sectionLine(222)

local statusLabel = create("TextLabel", {
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium,
    Text = "Idle | Mode: standby",
    TextColor3 = COLOR.dim,
    TextScaled = true,
    TextWrapped = false,
    TextXAlignment = Enum.TextXAlignment.Center,
    Position = UDim2.new(0, 0, 0, 228),
    Size = UDim2.new(1, 0, 0, 14),
}, body)
create("UITextSizeConstraint", { MaxTextSize = 10, MinTextSize = 7 }, statusLabel)

local INFO = {
	{ "INFO" },
	{ "1", "Info script lain di web sc.kayl.cloud" },
	{ "2", "Tanya - tanya atau kasih masukan add dc why.zy" },
}

local infoView = create("ScrollingFrame", {
	Name = "Info",
	Active = true,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	ScrollBarImageColor3 = COLOR.dim,
	ScrollBarThickness = 3,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	Visible = false,
	Position = UDim2.new(0, 10, 0, HEADER + 8),
	Size = UDim2.new(1, -20, 0, 218),
}, frame)
create("UIListLayout", {
	Padding = UDim.new(0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, infoView)
create("UIPadding", { PaddingRight = UDim.new(0, 8) }, infoView)

for i, entry in ipairs(INFO) do
	create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		RichText = true,
		Text = entry[1] == "" and "" or (entry[2] and string.format('<b><font color="#EBEBEB">%s</font></b>\n%s', entry[1], entry[2]) or string.format('<b><font color="#EBEBEB">%s</font></b>', entry[1])),
		TextColor3 = COLOR.dim,
		TextSize = 11,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = i,
		Size = UDim2.new(1, 0, 0, 0),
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
				if input.UserInputState == Enum.UserInputState.End and dragging then
					dragging = false
					if frame.Position ~= startPos then
						saveConfig()
					end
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

local minimized = false
local running = false
local session = 0
local respawned = false
local respawnConn = player.CharacterAdded:Connect(function()
	respawned = true
end)

local lastHurt = 0
local function watchHealth(chr)
	local hum = chr:WaitForChild("Humanoid", 5)
	if not hum then
		return
	end
	local last = hum.Health
	hum.HealthChanged:Connect(function(h)
		if h < last then
			lastHurt = os.clock()
		end
		last = h
	end)
end
local healthConn = player.CharacterAdded:Connect(function(chr)
	task.spawn(watchHealth, chr)
end)
if player.Character then
	task.spawn(watchHealth, player.Character)
end

local origCollide = setmetatable({}, { __mode = "k" })

local function restoreCollide()
	for part, value in pairs(origCollide) do
		if part.Parent then
			part.CanCollide = value
		end
		origCollide[part] = nil
	end
end

local nextNoclipScan = 0
local function applyNoclip()
	if not (noclip and running) or os.clock() < nextNoclipScan then
		return
	end
	nextNoclipScan = os.clock() + 0.5
	local map = workspace:FindFirstChild("MinasMapa")
	local rocks = map and map:FindFirstChild("Rocas")
	if not rocks then
		return
	end
	for _, d in ipairs(rocks:GetDescendants()) do
		if d:IsA("BasePart") and d.CanCollide then
			if origCollide[d] == nil then
				origCollide[d] = true
			end
			d.CanCollide = false
		end
	end
end

local noclipConn = RunService.Heartbeat:Connect(applyNoclip)

noclipBtn.MouseButton1Click:Connect(function()
	setNoclipUI(not noclip)
	nextNoclipScan = 0
	if not noclip then
		restoreCollide()
	end
	saveConfig()
end)

local skipped = setmetatable({}, { __mode = "k" })

local miniInfo = { status = "Idle", bag = nil, mode = "standby" }

local function refreshMini()
	local parts = { miniInfo.status }
	if miniInfo.bag then
		table.insert(parts, miniInfo.bag)
	end
	table.insert(parts, "Mode: " .. miniInfo.mode)
	local text = table.concat(parts, " | ")
	miniStatus.Text = text
	statusLabel.Text = text
end

local function setStatus(text, fullSuffix)
	miniInfo.status = text
	refreshMini()
end

local function setBagInfo(a, b)
	miniInfo.bag = a and string.format("%d/%d", a, b) or (running and "?/?" or nil)
	refreshMini()
end

local function setModeInfo(text, short)
	miniInfo.mode = short or "standby"
	refreshMini()
end

local function refreshTitle()
	if minimized then
		titleLabel.Size = UDim2.new(0, 132, 0, HEADER)
		titleLabel.Text = running and "RUNNING AUTO MINING" or "AUTO MINING IDLE"
	else
		titleLabel.Size = UDim2.new(0, 116, 0, HEADER)
		titleLabel.Text = TITLE_FULL
	end
end

local function setUI(on)
	refreshTitle()
	mineBtn:SetAttribute("On", on)
	mineBtn.Text = on and "STOP [F1]" or "START [F1]"
	mineBtn.BackgroundColor3 = on and COLOR.onBg or COLOR.button
	mineBtn.TextColor3 = on and COLOR.onText or COLOR.text
end

local function getRoot()
	local chr = player.Character
	return chr and chr:FindFirstChild("HumanoidRootPart")
end

local function getRocksFolder()
	local map = workspace:FindFirstChild("MinasMapa")
	return map and map:FindFirstChild("Rocas")
end

local function rockPosition(rock)
	local center = rock:GetAttribute("Center")
	if typeof(center) == "Vector3" then
		return center
	end
	if rock:IsA("PVInstance") then
		return rock:GetPivot().Position
	end
	return nil
end

local function isDepleted(rock)
	local hp = rock:GetAttribute("Hp")
	return rock.Parent == nil or (hp ~= nil and hp <= 0)
end

local function isTakenByOther(rock)
	local miner = rock:GetAttribute("MinerUserId")
	return miner ~= nil
		and miner ~= player.UserId
		and Players:GetPlayerByUserId(miner) ~= nil
end

local function nextRock()
	local folder = getRocksFolder()
	local root = getRoot()
	if not folder or not root then
		return nil
	end

	local now = os.clock()
	local best, bestDist = nil, math.huge

	for _, rock in ipairs(folder:GetChildren()) do
		local skipUntil = skipped[rock]
		if not isDepleted(rock) and (skipUntil == nil or skipUntil < now) and not isTakenByOther(rock) then
			local pos = rockPosition(rock)
			local inArea = pos ~= nil
				and (mineStand == nil or (pos - mineStand.Position).Magnitude <= AREA_RADIUS)
			if inArea then
				local dist = (pos - root.Position).Magnitude
				if dist < bestDist then
					best, bestDist = rock, dist
				end
			end
		end
	end

	return best
end

local function findTool()
	local chr = player.Character
	local held = chr and chr:FindFirstChildOfClass("Tool")
	if held then
		return held
	end

	local pack = player:FindFirstChildOfClass("Backpack")
	if not pack then
		return nil
	end

	local first
	for _, tool in ipairs(pack:GetChildren()) do
		if tool:IsA("Tool") then
			first = first or tool
			local n = tool.Name:lower()
			if n:find("pick") or n:find("pico") then
				return tool
			end
		end
	end
	return first
end

local SELL_WORDS = { "sell all", "jual semua", "vender todo", "vender tudo", "sell everything" }
local CLOSE_TEXTS = { "x", "×", "✕", "✖", "close", "tutup", "cerrar" }
local CLOSE_NAMES = { "close", "closebutton", "closebtn", "exit", "x" }
local BAG_WORDS = { "bag", "backpack", "inventory", "inventario", "mochila", "capacity", "storage", "carry" }

local autoSell = true
local sellCooldown = 0
local nextBagScan = 0
local bagLabel, sellMark, closeMark

local markPaths = {
	bag = { "MinasHud", "Panel", "Frame", "TextLabel" },
	sell = { "MinasHud", "Frame", "Frame", "Frame", "TextButton" },
	close = { "MinasHud", "Frame", "Frame", "Frame", "Frame", "TextButton" },
}
local markSigs = {
	bag = "# / #",
	sell = "sell all (+#,#)",
	close = "x",
}

local function pathScore(obj, names)
	local score = 0
	local cur = obj
	for i = #names, 1, -1 do
		if not cur or cur == playerGui or cur.Name ~= names[i] then
			return score
		end
		score += 1
		cur = cur.Parent
	end
	if cur == playerGui then
		score += 5
	end
	return score
end

local function cleanText(text)
	text = text:gsub("<[^>]+>", ""):lower()
	return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function textSig(text)
	return (cleanText(text or ""):gsub("%d+", "#"):gsub("%s+", " "))
end

local function parseBag(label)
	if not label or not label.Parent then
		return nil
	end
	local a, b = label.Text:gsub("<[^>]+>", ""):match("(%d+)%s*/%s*(%d+)")
	if a then
		return tonumber(a), tonumber(b)
	end
	return nil
end

local function isShown(obj)
	local cur = obj
	while cur and cur ~= playerGui do
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		if cur:IsA("ScreenGui") and not cur.Enabled then
			return false
		end
		cur = cur.Parent
	end
	return obj:IsA("GuiObject") and obj.AbsoluteSize.X > 0
end

local function buttonText(btn)
	if btn:IsA("TextButton") and btn.Text ~= "" then
		return cleanText(btn.Text)
	end
	for _, d in ipairs(btn:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" then
			return cleanText(d.Text)
		end
	end
	return ""
end

local function looksLikeBag(label)
	local text = cleanText(label.Text)
	local hay = label.Name:lower() .. " " .. text
	local cur = label.Parent
	while cur and cur ~= playerGui do
		hay = hay .. " " .. cur.Name:lower()
		cur = cur.Parent
	end
	if text:find("^tas") then
		return true
	end
	for _, w in ipairs(BAG_WORDS) do
		if hay:find(w, 1, true) then
			return true
		end
	end
	return false
end

local function autoFindBag()
	for _, d in ipairs(playerGui:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton"))
			and not d:IsDescendantOf(gui)
			and parseBag(d)
			and looksLikeBag(d) then
			return d
		end
	end
	return nil
end

local function findMarked(kind)
	local names = markPaths[kind]
	if type(names) ~= "table" or #names == 0 then
		return nil
	end
	local sig = markSigs[kind]
	local best, bestScore = nil, 0
	for _, d in ipairs(playerGui:GetDescendants()) do
		if not d:IsDescendantOf(gui) then
			local valid, dsig
			if kind == "bag" then
				valid = (d:IsA("TextLabel") or d:IsA("TextButton")) and parseBag(d) ~= nil
				dsig = valid and textSig(d.Text)
			else
				valid = d:IsA("GuiButton") and isShown(d)
				dsig = valid and textSig(buttonText(d))
			end
			if valid then
				local s = pathScore(d, names)
				if sig and sig ~= "" and dsig == sig then
					s += 3
				end
				if s > bestScore then
					best, bestScore = d, s
				end
			end
		end
	end

	if bestScore >= 4 then
		return best
	end
	return nil
end

local bagIsMarked = false

local function readBag()
	local a, b = parseBag(bagLabel)
	local wantMark = markPaths.bag ~= nil and not bagIsMarked
	if a and not (wantMark and os.clock() >= nextBagScan) then
		return a, b
	end
	if not a then
		bagLabel, bagIsMarked = nil, false
		if os.clock() < nextBagScan then
			return nil
		end
	end
	nextBagScan = os.clock() + 1.5

	local marked = findMarked("bag")
	if marked then
		bagLabel, bagIsMarked = marked, true
	elseif not bagLabel then
		bagLabel, bagIsMarked = autoFindBag(), false
	end
	return parseBag(bagLabel)
end

local function isBagFull()
	local a, b = readBag()
	return a ~= nil and b > 0 and a >= b
end

local function sellReady()
	return autoSell and marketStand ~= nil and os.clock() >= sellCooldown and isBagFull()
end

local function promptPosition(prompt)
	local parent = prompt.Parent
	if not parent then
		return nil
	end
	if parent:IsA("BasePart") then
		return parent.Position
	end
	if parent:IsA("Attachment") then
		return parent.WorldPosition
	end
	if parent:IsA("Model") then
		return parent:GetPivot().Position
	end
	return nil
end

local function nearestPrompt(pos, range)
	local best, bestDist = nil, range
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and d.Enabled then
			local p = promptPosition(d)
			if p then
				local dist = (p - pos).Magnitude
				if dist <= bestDist then
					best, bestDist = d, dist
				end
			end
		end
	end
	return best
end

local function findSellButton()
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("GuiButton") and not d:IsDescendantOf(gui) and isShown(d) then
			local text = buttonText(d)
			for _, w in ipairs(SELL_WORDS) do
				if text:find(w, 1, true) then
					return d
				end
			end
		end
	end
	return nil
end

local function findCloseButton(root)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("GuiButton") and not d:IsDescendantOf(gui) and isShown(d) then
			if table.find(CLOSE_TEXTS, buttonText(d)) or table.find(CLOSE_NAMES, d.Name:lower()) then
				return d
			end
		end
	end
	return nil
end

local function getSellButton()
	if sellMark and sellMark.Parent and isShown(sellMark) then
		return sellMark
	end
	local found = findMarked("sell")
	if found then
		sellMark = found
		return found
	end
	return findSellButton()
end

local function getCloseButton(sellBtn)
	if not (closeMark and closeMark.Parent and isShown(closeMark)) then
		local found = findMarked("close")
		if found and found ~= sellBtn then
			closeMark = found
		end
	end
	if closeMark and closeMark.Parent and isShown(closeMark) then
		return closeMark
	end
	local root = sellBtn:FindFirstAncestorWhichIsA("ScreenGui") or playerGui
	return findCloseButton(root)
end

local function pressButton(btn)
	local fired = false

	if typeof(getconnections) == "function" then
		for _, signal in ipairs({ btn.MouseButton1Click, btn.Activated }) do
			local ok, conns = pcall(getconnections, signal)
			if ok and conns then
				for _, c in ipairs(conns) do
					if pcall(function() c:Fire() end) then
						fired = true
					end
				end
			end
		end
	end

	if not fired then
		local inset = Vector2.new(0, 0)
		local screen = btn:FindFirstAncestorWhichIsA("ScreenGui")
		if screen and not screen.IgnoreGuiInset then
			inset = GuiService:GetGuiInset()
		end
		local center = btn.AbsolutePosition + btn.AbsoluteSize / 2 + inset
		VirtualInputManager:SendMouseMoveEvent(center.X, center.Y, game)
		VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, 0, true, game, 0)
		task.wait(0.03)
		VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, 0, false, game, 0)
	end
end

local function triggerPrompt(prompt)
	pcall(function() prompt.RequiresLineOfSight = false end)
	if typeof(fireproximityprompt) == "function" then
		fireproximityprompt(prompt)
	else
		prompt:InputHoldBegin()
		task.wait(prompt.HoldDuration + 0.1)
		prompt:InputHoldEnd()
	end
end

local function waitFor(fn, timeout, id)
	local t = os.clock()
	while os.clock() - t < timeout do
		if not running or session ~= id then
			return nil
		end
		local v = fn()
		if v then
			return v
		end
		task.wait(0.15)
	end
	return nil
end

local function aimCamera(pos)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(pos + CAMERA_OFFSET, pos)
end

local function releaseCamera()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	cam.CameraType = Enum.CameraType.Custom
	local chr = player.Character
	local hum = chr and chr:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraSubject = hum
	end
end

local function goMineLocation(id)
	if not mineStand then
		return false
	end
	if not running or session ~= id then
		return false
	end
	local root = getRoot()
	if not root then
		return false
	end
	setStatus("Ke area " .. AREAS[areaIndex].name)
	releaseCamera()
	respawned = false
	root.CFrame = mineStand
	root.AssemblyLinearVelocity = Vector3.zero
	task.wait(0.4)
	return true
end

local function openMarket()
	local root = getRoot()
	if not root or not marketStand then
		return nil
	end
	root.CFrame = marketStand
	task.wait(0.5)
	local prompt = marketPrompt
	if not (prompt and prompt.Parent) then
		prompt = nearestPrompt(marketStand.Position, 25)
		marketPrompt = prompt
	end
	return prompt
end

local function bagCleared()
	local a, b = readBag()
	return a == nil or a < b
end

local function forceCloseUI(sellBtn)
	local screen = sellBtn:FindFirstAncestorWhichIsA("ScreenGui")

	local top = sellBtn
	while top.Parent and top.Parent ~= screen and top.Parent ~= playerGui do
		top = top.Parent
	end

	if top:IsA("GuiObject") then
		top.Visible = false
	end

	if screen and isShown(sellBtn) then
		screen.Enabled = false
	end
end

local function doSell(id)
	setStatus("Tas penuh, ke market")
	releaseCamera()
	local prompt = openMarket()
	if not prompt then
		setStatus("Prompt market tidak ketemu")
		task.wait(1.5)
		return false
	end

	local sellBtn
	for _ = 1, 3 do
		if not running or session ~= id then
			return false
		end
		triggerPrompt(prompt)
		sellBtn = waitFor(getSellButton, 1.8, id)
		if sellBtn then
			break
		end
	end
	if not sellBtn then
		setStatus("Tombol Sell All tidak ketemu")
		task.wait(1.5)
		return false
	end

	setStatus("Jual semua...")
	task.wait(0.2)
	pressButton(sellBtn)
	task.wait(0.6)

	if not waitFor(bagCleared, 2, id) then
		pressButton(sellBtn)
		task.wait(0.6)
	end

	local closeBtn = getCloseButton(sellBtn)
	if closeBtn then
		pressButton(closeBtn)
		task.wait(0.3)
	end

	if isShown(sellBtn) then
		setStatus("Paksa tutup UI")
		forceCloseUI(sellBtn)
		task.wait(0.2)
	end

	return bagCleared()
end

areaBtn.MouseButton1Click:Connect(function()
	if running then
		setStatus("Stop MINE dulu")
		return
	end
	local nextIndex = areaIndex % #AREAS + 1
	setArea(nextIndex)
	saveConfig()
	setStatus("Area: " .. AREAS[nextIndex].name)
end)

saveConfig = function()
	if not canSave then
		return
	end
	local p = frame.Position
	local data = {
		version = 2,
		area = AREAS[areaIndex].name,
		moveMode = moveMode,
		noclip = noclip,
		defend = defendOn,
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

	if type(data.area) == "string" then
		for i, a in ipairs(AREAS) do
			if a.name == data.area then
				setArea(i)
				break
			end
		end
	end

	if data.moveMode == "tp" or data.moveMode == "walk" or data.moveMode == "auto" then
		setMoveMode(data.moveMode)
	end
	if type(data.noclip) == "boolean" then
		setNoclipUI(data.noclip)
	end
	if type(data.defend) == "boolean" then
		setDefendUI(data.defend)
	end

	local panel = data.panel
	if type(panel) == "table" and #panel == 4 then
		frame.Position = UDim2.new(panel[1], panel[2], panel[3], panel[4])
	end

	return true
end

if not canSave then
	setStatus("Executor tidak support simpan")
elseif loadConfig() then
	setStatus("Config Dimuat, SC Siap")
end

local function clickAt(pos)
	local cam = workspace.CurrentCamera
	local point, onScreen = cam:WorldToViewportPoint(pos)
	if not onScreen then
		return false
	end
	VirtualInputManager:SendMouseMoveEvent(point.X, point.Y, game)
	VirtualInputManager:SendMouseButtonEvent(point.X, point.Y, 0, true, game, 0)
	task.wait(0.02)
	VirtualInputManager:SendMouseButtonEvent(point.X, point.Y, 0, false, game, 0)
	return true
end

local function hit(rock, pos)
	local chr = player.Character
	local hum = chr and chr:FindFirstChildOfClass("Humanoid")
	local tool = findTool()
	if hum and tool and tool.Parent ~= chr then
		hum:EquipTool(tool)
	end

	local detector = rock:FindFirstChildWhichIsA("ClickDetector", true)
	if detector and typeof(fireclickdetector) == "function" then
		fireclickdetector(detector)
	else
		clickAt(pos)
	end

	return tool ~= nil
end

local function otherPlayerNearby()
	local root = getRoot()
	if not root then
		return false
	end
	local bestName, bestDist
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			local chr = other.Character
			local oroot = chr and chr:FindFirstChild("HumanoidRootPart")
			if oroot then
				local d = (oroot.Position - root.Position).Magnitude
				if d <= DETECT_RADIUS and (bestDist == nil or d < bestDist) then
					bestName, bestDist = other.Name, d
				end
			end
		end
	end
	return bestName ~= nil, bestName, bestDist
end

local function getEnemiesFolder()
	local map = workspace:FindFirstChild("MinasMapa")
	return map and map:FindFirstChild("Enemigos")
end

local function enemyAlive(enemy)
	if enemy.Parent == nil then
		return false
	end
	local hum = enemy:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health <= 0 then
		return false
	end
	local hp = enemy:GetAttribute("Hp")
	if hp ~= nil and hp <= 0 then
		return false
	end
	return true
end

local function nearestEnemy(range)
	local folder = getEnemiesFolder()
	local root = getRoot()
	if not folder or not root then
		return nil
	end
	local best, bestDist = nil, range
	for _, enemy in ipairs(folder:GetChildren()) do
		if enemy:IsA("PVInstance") and enemyAlive(enemy) then
			local dist = (enemy:GetPivot().Position - root.Position).Magnitude
			if dist <= bestDist then
				best, bestDist = enemy, dist
			end
		end
	end
	return best, bestDist
end

local function underAttack()
	if not defendOn then
		return false
	end
	if os.clock() - lastHurt < 3 and nearestEnemy(DEFEND_RADIUS) then
		return true
	end
	return nearestEnemy(DEFEND_TRIGGER) ~= nil
end

local function defend(id)
	local began = os.clock()
	local lastSeen = os.clock()
	setStatus("Gelut")

	while running and session == id and defendOn and os.clock() - began < DEFEND_MAX do
		local chr = player.Character
		local hum = chr and chr:FindFirstChildOfClass("Humanoid")
		local root = getRoot()
		if not hum or hum.Health <= 0 or not root then
			break
		end

		local enemy, dist = nearestEnemy(DEFEND_RADIUS)
		if not enemy then
			if os.clock() - lastSeen > 0.3 then
				break
			end
			task.wait(0.1)
		else
			lastSeen = os.clock()
			local epos = enemy:GetPivot().Position

			if dist > ATTACK_RANGE then
				hum:MoveTo(epos)
			else
				root.CFrame = CFrame.lookAt(root.Position, Vector3.new(epos.X, root.Position.Y, epos.Z))
			end

			local tool = findTool()
			if tool and tool.Parent ~= chr then
				hum:EquipTool(tool)
			end
			if tool then
				pcall(function() tool:Activate() end)
			end

			aimCamera(epos)
			clickAt(epos)
			task.wait(CLICK_DELAY)
		end
	end
end

local function flatDist(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function walkTo(target, id)
	local chr = player.Character
	local hum = chr and chr:FindFirstChildOfClass("Humanoid")
	local root = getRoot()
	if not hum or not root then
		return false
	end

	local started = os.clock()
	local function alive()
		return running and session == id and os.clock() - started < WALK_TIMEOUT
	end
	local function arrived()
		local r = getRoot()
		return r ~= nil and flatDist(r.Position, target) <= ARRIVE_DIST
	end

	if noclip then
		nextNoclipScan = 0
		applyNoclip()
		local lastMove = 0
		local checkAt = os.clock() + 1.5
		local checkPos = root.Position
		while alive() and not arrived() do
			local r = getRoot()
			if not r or hum.Health <= 0 then
				return false
			end
			if os.clock() - lastMove > 4 then
				hum:MoveTo(target)
				lastMove = os.clock()
			end
			if os.clock() >= checkAt then
				if flatDist(r.Position, checkPos) < 2 then
					break
				end
				checkAt = os.clock() + 1.5
				checkPos = r.Position
			end
			task.wait(0.1)
		end
		if arrived() then
			return true
		end
		if not alive() then
			return false
		end
		root = getRoot()
		if not root then
			return false
		end
	end

	local path = PathfindingService:CreatePath({
		AgentRadius = 2,
		AgentHeight = 5,
		AgentCanJump = true,
	})
	local waypoints = nil
	local okPath = pcall(function()
		path:ComputeAsync(root.Position, target)
	end)
	waypoints = okPath and path.Status == Enum.PathStatus.Success and path:GetWaypoints() or nil

	if waypoints then
		for i, wp in ipairs(waypoints) do
			if not alive() then
				return false
			end
			if i > 1 then
				if wp.Action == Enum.PathWaypointAction.Jump then
					hum.Jump = true
				end
				hum:MoveTo(wp.Position)
				local t = os.clock()
				while alive() and os.clock() - t < 2.5 do
					local r = getRoot()
					if arrived() then
						return true
					end
					if r and flatDist(r.Position, wp.Position) < 3 then
						break
					end
					task.wait(0.05)
				end
			end
		end
	else
		local lastMove = 0
		while alive() and not arrived() do
			if os.clock() - lastMove > 4 then
				hum:MoveTo(target)
				lastMove = os.clock()
			end
			task.wait(0.1)
		end
	end

	return arrived()
end

local function mine(rock, id)
	local started = os.clock()
	local pos = rockPosition(rock)
	local ore = rock:GetAttribute("Ore")
	local label = "Mining"

	while running and session == id and not isDepleted(rock) do
		local chr = player.Character
		local hum = chr and chr:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then
			started = os.clock()
			setStatus("Mati, nunggu respawn")
			task.wait(0.3)
			continue
		end

		if underAttack() then
			defend(id)
			started = os.clock()
			continue
		end

		if isTakenByOther(rock) then
			skipped[rock] = os.clock() + 5
			return false
		end

		if os.clock() - started > MAX_TIME then
			skipped[rock] = os.clock() + SKIP_TIME
			return false
		end

		if sellReady() then
			return false
		end

		pos = rockPosition(rock) or pos
		local stand = pos + STAND_OFFSET
		local root = getRoot()

		if root then
			if respawned then
				respawned = false
				setStatus("Respawn, balik ke batu")
				task.wait(0.5)
				root = getRoot() or root
				root.CFrame = CFrame.lookAt(stand, Vector3.new(pos.X, stand.Y, pos.Z))
				root.AssemblyLinearVelocity = Vector3.zero
				started = os.clock()
			end

			local mode = moveMode
			if mode == "auto" then
				local nearby = otherPlayerNearby()
				mode = nearby and "walk" or "tp"
				if nearby then
					setModeInfo("AUTO: WALK", "Walk")
				else
					setModeInfo("AUTO: TELEPORT", "Teleport")
				end
			else
				setModeInfo("MANUAL: executing " .. (mode == "tp" and "TELEPORT" or "WALK"), mode == "tp" and "teleport" or "walk")
			end

			if mode == "tp" then
				if (root.Position - stand).Magnitude > 6 then
					root.CFrame = CFrame.lookAt(stand, Vector3.new(pos.X, stand.Y, pos.Z))
					root.AssemblyLinearVelocity = Vector3.zero
				end
			elseif flatDist(root.Position, stand) > ARRIVE_DIST + 1 then
				setStatus("Jalan ke batu")
				releaseCamera()
				local ok = walkTo(Vector3.new(stand.X, pos.Y, stand.Z), id)
				if not (running and session == id) then
					return false
				end
				if not ok then
					skipped[rock] = os.clock() + SKIP_TIME
					return false
				end
				started = os.clock()
				root = getRoot()
				if root then
					root.CFrame = CFrame.lookAt(root.Position, Vector3.new(pos.X, root.Position.Y, pos.Z))
				end
			end
			aimCamera(pos)
			local ok = hit(rock, pos)
			local ba, bb = readBag()
			local bagTxt = ba and string.format(" | Tas %d/%d", ba, bb) or " | Tas ?"
			setBagInfo(ba, bb)
			setStatus(ok and label or "Pegang item dulu", bagTxt)
		end

		task.wait(CLICK_DELAY)
	end

	return isDepleted(rock)
end

local function stopMine()
	running = false
	session += 1
	restoreCollide()
	releaseCamera()
	setUI(false)
	setBagInfo(nil)
	setStatus("Idle")
	setModeInfo("Mode: standby")
end

local function startMine()
	running = true
	session += 1
	local id = session
	setUI(true)

	task.spawn(function()
		goMineLocation(id)

		while running and session == id do
			if underAttack() then
				defend(id)
			end

			if sellReady() then
				if not doSell(id) then
					sellCooldown = os.clock() + 20
				end
				goMineLocation(id)
			else
				if respawned then
					task.wait(0.5)
					goMineLocation(id)
				end

				local root = getRoot()
				if root and mineStand and (root.Position - mineStand.Position).Magnitude > AREA_RADIUS + 20 then
					goMineLocation(id)
				end

				local rock = nextRock()
				if rock then
					mine(rock, id)
				else
					setStatus("Tidak ada batu di area")
					task.wait(1)
				end
			end
			task.wait()
		end
	end)
end

local function toggleMine()
	if running then
		stopMine()
		return
	end
	startMine()
end

mineBtn.MouseButton1Click:Connect(toggleMine)

local hotkeyConn = UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode ~= Enum.KeyCode.F1 then
		return
	end
	if UserInputService:GetFocusedTextBox() then
		return
	end
	toggleMine()
end)

gui.Destroying:Connect(function()
	respawnConn:Disconnect()
	healthConn:Disconnect()
	noclipConn:Disconnect()
	hotkeyConn:Disconnect()
	stopMine()
	restoreCollide()
end)

local showingInfo = false

local function refreshView()
	body.Visible = not minimized and not showingInfo
	infoView.Visible = not minimized and showingInfo
	footer.Visible = not minimized and showingInfo
	footerLine.Visible = not minimized and showingInfo
	divider.Visible = not minimized

	if minimized then
		frame.Size = MINI_SIZE
	elseif showingInfo then
		frame.Size = INFO_SIZE
	else
		frame.Size = FULL_SIZE
	end

	infoBtn.Visible = not minimized
	miniStatus.Visible = minimized
	refreshTitle()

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
	stopMine()
	gui:Destroy()
end)

pcall(function()
	StarterGui:SetCore("SendNotification", {
		Title = "AUTO MINING [Grow a Town]",
		Text = "by Kayl",
		Duration = 5,
	})
end)

task.spawn(function()
	local introGui = create("ScreenGui", {
		Name = "MineIntro_MINEYL",
		DisplayOrder = 1000000,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)

	local intro = create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "Mine by Kayl",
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