--[==[
 _  __    _    __   __ _
| |/ /   / \   \ \ / /| |
| ' /   / _ \   \ V / | |
| . \  / ___ \   | |  | |___
|_|\_\/_/   \_\  |_|  |_____|

 [+] script   : MARK KOORDINAT (cuma lihat koordinat)
 [+] coded by : Kayl
 [+] version  : 1.0.0
]==]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")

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
		TextSize = 11,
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

local function flashText(btn, text, normal)
	btn.Text = text
	task.delay(1.2, function()
		btn.Text = normal
	end)
end

for _, name in ipairs({ "MarkKoordinat_KAYL" }) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local gui = create("ScreenGui", {
	Name = "MarkKoordinat_KAYL",
	DisplayOrder = 999999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ResetOnSpawn = false,
}, playerGui)

local WIDTH = 240
local HEADER = 30
local FULL_SIZE = UDim2.new(0, WIDTH, 0, 290)
local MINI_SIZE = UDim2.new(0, WIDTH, 0, HEADER + 22)

local frame = create("Frame", {
	Name = "Main",
	Active = true,
	BackgroundColor3 = COLOR.bg,
	BorderSizePixel = 0,
	ClipsDescendants = true,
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
	Text = "MARK KOORDINAT",
	TextColor3 = COLOR.text,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.new(0, 12, 0, 0),
	Size = UDim2.new(0, 130, 0, HEADER),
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
	b.MouseLeave:Connect(function() b.TextColor3 = COLOR.dim end)
	return b
end

local closeBtn = headerButton("×", -28, 17)
local miniBtn  = headerButton("–", -50)

local divider = create("Frame", {
	BackgroundColor3 = COLOR.stroke,
	BorderSizePixel = 0,
	Position = UDim2.new(0, 0, 0, HEADER),
	Size = UDim2.new(1, 0, 0, 1),
}, frame)

local miniStatus = create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	Text = "0, 0, 0",
	TextColor3 = COLOR.dim,
	TextSize = 10,
	Visible = false,
	Position = UDim2.new(0, 12, 0, HEADER + 2),
	Size = UDim2.new(1, -24, 0, 14),
}, frame)

local body = create("Frame", {
	Name = "Body",
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 10, 0, HEADER + 8),
	Size = UDim2.new(1, -20, 1, -(HEADER + 16)),
}, frame)

-- posisi karakter (live)
local liveLabel = create("TextLabel", {
	BackgroundColor3 = COLOR.panel,
	BorderSizePixel = 0,
	Font = Enum.Font.GothamMedium,
	Text = "Posisi: -",
	TextColor3 = COLOR.text,
	TextSize = 11,
	Position = UDim2.new(0, 0, 0, 0),
	Size = UDim2.new(1, 0, 0, 24),
}, body)
round(liveLabel, 6)

local markBtn = makeButton(body, "+MARK (TAP MAP)", UDim2.new(0, 0, 0, 30), UDim2.new(0.62, -3, 0, 28))
local hereBtn = makeButton(body, "+POSISI", UDim2.new(0.62, 3, 0, 30), UDim2.new(0.38, -3, 0, 28))

create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "LIST",
	TextColor3 = COLOR.dim,
	TextSize = 8,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.new(0, 2, 0, 64),
	Size = UDim2.new(1, 0, 0, 12),
}, body)

local list = create("ScrollingFrame", {
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = COLOR.dim,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	Position = UDim2.new(0, 0, 0, 78),
	Size = UDim2.new(1, 0, 1, -78),
}, body)
create("UIListLayout", {
	Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, list)

-- drag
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

-- ===== LOGIKA =====
local function fmt(v)
	return string.format("%.1f, %.1f, %.1f", v.X, v.Y, v.Z)
end

local function fmtVector(v)
	return string.format("Vector3.new(%.1f, %.1f, %.1f)", v.X, v.Y, v.Z)
end

local function getRoot()
	local chr = player.Character
	return chr and chr:FindFirstChild("HumanoidRootPart")
end

track(RunService.Heartbeat:Connect(function()
	local root = getRoot()
	local text = root and fmt(root.Position) or "-"
	liveLabel.Text = "Posisi: " .. text
	miniStatus.Text = text
end))

local listOrder = 0
local markCount = 0

local function addEntry(pos, label)
	listOrder += 1
	markCount += 1

	local item = create("Frame", {
		BackgroundColor3 = COLOR.panel,
		BorderSizePixel = 0,
		LayoutOrder = listOrder,
		Size = UDim2.new(1, -6, 0, 38),
	}, list)
	round(item, 6)

	create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = string.format("#%d  %s", markCount, label),
		TextColor3 = COLOR.dim,
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.new(0, 8, 0, 3),
		Size = UDim2.new(1, -90, 0, 12),
	}, item)

	create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = fmt(pos),
		TextColor3 = COLOR.text,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 8, 0, 17),
		Size = UDim2.new(1, -90, 0, 16),
	}, item)

	local copyBtn = makeButton(item, "COPY", UDim2.new(1, -78, 0, 7), UDim2.new(0, 44, 0, 24))
	copyBtn.TextSize = 9
	copyBtn.MouseButton1Click:Connect(function()
		if typeof(setclipboard) == "function" then
			pcall(setclipboard, fmtVector(pos))
			flashText(copyBtn, "OK", "COPY")
		else
			flashText(copyBtn, "GAK BISA", "COPY")
		end
	end)

	local delBtn = makeButton(item, "×", UDim2.new(1, -30, 0, 7), UDim2.new(0, 24, 0, 24))
	delBtn.TextSize = 14
	delBtn.MouseButton1Click:Connect(function()
		item:Destroy()
	end)
end

local marking = false

local function setMarking(on)
	marking = on
	setToggle(markBtn, on)
	markBtn.Text = on and "TAP MAP..." or "+MARK (TAP MAP)"
end

markBtn.MouseButton1Click:Connect(function()
	setMarking(not marking)
end)

hereBtn.MouseButton1Click:Connect(function()
	local root = getRoot()
	if root then
		addEntry(root.Position, "Posisi karakter")
	else
		flashText(hereBtn, "NO CHAR", "+POSISI")
	end
end)

track(UserInputService.InputBegan:Connect(function(input, processed)
	if not marking or processed then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end

	local cam = workspace.CurrentCamera
	local inset = GuiService:GetGuiInset()
	local ray = cam:ViewportPointToRay(input.Position.X + inset.X, input.Position.Y + inset.Y)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }

	local result = workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
	if not result then
		return
	end

	local target = result.Instance
	local name = (target and not target:IsA("Terrain")) and target.Name or "Tanah"
	addEntry(result.Position, name)
	setMarking(false)
end))

-- tampilan
local minimized = false
miniBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	divider.Visible = not minimized
	miniStatus.Visible = minimized
	frame.Size = minimized and MINI_SIZE or FULL_SIZE
	miniBtn.Text = minimized and "+" or "–"
end)

closeBtn.MouseButton1Click:Connect(function()
	for _, conn in ipairs(connections) do
		conn:Disconnect()
	end
	gui:Destroy()
end)

pcall(function()
	StarterGui:SetCore("SendNotification", {
		Title = "MARK KOORDINAT",
		Text = "by Kayl",
		Duration = 4,
	})
end)