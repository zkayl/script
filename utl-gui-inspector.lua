--[==[
 _  __    _    __   __ _
| |/ /   / \   \ \ / /| |
| ' /   / _ \   \ V / | |
| . \  / ___ \   | |  | |___
|_|\_\/_/   \_\  |_|  |_____|

 [+] script   : GUI INSPECTOR
 [+] coded by : Kayl
 [+] created  : 2026-12-02
 [+] version  : 2.0.0
]==]

if _G.GuiInspectorCleanup then pcall(_G.GuiInspectorCleanup) end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local TITLE = "GUI INSPECTOR"
local VERSION = "v2.0.0"

local C = {
	bg = Color3.fromRGB(14, 14, 16),
	panel = Color3.fromRGB(22, 22, 25),
	btn = Color3.fromRGB(28, 28, 32),
	btnHover = Color3.fromRGB(38, 38, 43),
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

local SELL_WORDS = { "sell all", "jual semua", "vender todo", "vender tudo", "sell everything" }
local CLOSE_TEXTS = { "x", "×", "✕", "✖", "close", "tutup", "cerrar" }
local CLOSE_NAMES = { "close", "closebutton", "closebtn", "exit", "x" }
local BAG_WORDS = { "bag", "backpack", "inventory", "inventario", "mochila", "capacity", "storage", "carry" }

local OWN = {
	GuiInspectorGui_SCFYL = true,
	GuiInspectorHL_SCFYL = true,
	GuiInspectorIntro_SCFYL = true,
}

local WORLD_HL = "GuiInspectorWorldHL_SCFYL"
local PART_HL = "GuiInspectorPartHL_SCFYL"

local MAX_ROWS = 150
local MAX_LAYERS = 12
local FLOAT_RANGE = 150
local PROMPT_RADIUS = 60
local NEAR_RANGE = 60
local NEAR_MAX_PARTS = 600

local ROOT_WIDTH = 300
local ROOT_POS = UDim2.new(1, -16, 0, 16)
local LABEL_H = 14

local function mk(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do
		obj[k] = v
	end
	obj.Parent = parent
	return obj
end

local function corner(o, r)
	mk("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

local function stroke(o)
	return mk("UIStroke", { Color = C.stroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

local function pad(o, v)
	mk("UIPadding", {
		PaddingTop = UDim.new(0, v), PaddingBottom = UDim.new(0, v),
		PaddingLeft = UDim.new(0, v), PaddingRight = UDim.new(0, v),
	}, o)
end

local function hover(o, onEnter, onLeave)
	o.MouseEnter:Connect(onEnter)
	o.MouseLeave:Connect(onLeave)
end

local function tw(o, t, props, style, dir)
	local tween = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tween:Play()
	return tween
end

local order = 0
local function nextOrder()
	order = order + 1
	return order
end

local function purge(name)
	for _, root in ipairs({ playerGui, workspace }) do
		local old = root:FindFirstChild(name, true)
		while old do
			old:Destroy()
			old = root:FindFirstChild(name, true)
		end
	end
end

for name in pairs(OWN) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end
purge(WORLD_HL)
purge(PART_HL)

local function parentGui(g)
	local ok = pcall(function()
		g.Parent = (gethui and gethui()) or game:GetService("CoreGui")
	end)
	if not ok or not g.Parent then
		g.Parent = playerGui
	end
end

local sg = mk("ScreenGui", {
	Name = "GuiInspectorGui_SCFYL",
	DisplayOrder = 999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ResetOnSpawn = false,
})
parentGui(sg)

local hlGui = mk("ScreenGui", {
	Name = "GuiInspectorHL_SCFYL",
	DisplayOrder = 998,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ResetOnSpawn = false,
})
parentGui(hlGui)

local hl = mk("Frame", {
	Active = false,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
}, hlGui)
mk("UIStroke", { Color = C.ok, Thickness = 2 }, hl)

local root = mk("CanvasGroup", {
	Size = UDim2.fromOffset(ROOT_WIDTH, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 32),
	BackgroundColor3 = C.bg,
	BorderSizePixel = 0,
	Active = true,
	GroupTransparency = 1,
	Visible = false,
}, sg)
corner(root, 10)
stroke(root)
pad(root, 8)
mk("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, root)

local header = mk("Frame", {
	Size = UDim2.new(1, 0, 0, 16),
	BackgroundTransparency = 1,
	Active = true,
	LayoutOrder = nextOrder(),
}, root)

mk("TextLabel", {
	Size = UDim2.new(1, -56, 1, 0),
	BackgroundTransparency = 1,
	Text = TITLE .. "  " .. VERSION,
	TextColor3 = C.muted,
	Font = Enum.Font.GothamMedium,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local function headBtn(text, x)
	local b = mk("TextButton", {
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(1, x, 0, 0),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = C.muted,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		BorderSizePixel = 0,
	}, header)
	hover(b,
		function() b.TextColor3 = C.text end,
		function() b.TextColor3 = b:GetAttribute("On") and C.text or C.muted end)
	return b
end

local infoBtn = headBtn("i", -52)
local minBtn = headBtn("-", -34)
local closeBtn = headBtn("x", -16)

local statusBox = mk("Frame", {
	Size = UDim2.new(1, 0, 0, 24),
	BackgroundColor3 = C.panel,
	BorderSizePixel = 0,
	LayoutOrder = nextOrder(),
}, root)
corner(statusBox, 6)
stroke(statusBox)

local statusDot = mk("Frame", {
	Size = UDim2.fromOffset(6, 6),
	Position = UDim2.new(0, 8, 0.5, -3),
	BackgroundColor3 = C.muted,
	BorderSizePixel = 0,
}, statusBox)
corner(statusDot, 3)

local statusLabel = mk("TextLabel", {
	Size = UDim2.new(1, -24, 1, 0),
	Position = UDim2.fromOffset(20, 0),
	BackgroundTransparency = 1,
	Text = "Ready",
	TextColor3 = C.text,
	Font = Enum.Font.Gotham,
	TextSize = 10,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
}, statusBox)

local body = mk("Frame", {
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	LayoutOrder = nextOrder(),
}, root)
mk("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)

local function field(parent, labelText, boxHeight, boxClass)
	local holder = mk("Frame", {
		Size = UDim2.new(1, 0, 0, boxHeight + LABEL_H / 2),
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
	}, parent)

	local props = {
		Position = UDim2.fromOffset(0, LABEL_H / 2),
		Size = UDim2.new(1, 0, 1, -LABEL_H / 2),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	}
	if boxClass == "TextButton" then
		props.Text = ""
		props.AutoButtonColor = false
	end
	local box = mk(boxClass or "Frame", props, holder)
	corner(box, 6)
	local st = stroke(box)

	local lbl = mk("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.fromOffset(0, LABEL_H),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.bg,
		BorderSizePixel = 0,
		Text = labelText,
		TextColor3 = C.muted,
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		ZIndex = 3,
	}, holder)
	mk("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }, lbl)

	return holder, box, st, lbl
end

local function scroller(parent)
	return mk("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = C.muted,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		Position = UDim2.fromOffset(6, 9),
		Size = UDim2.new(1, -12, 1, -15),
	}, parent)
end

local toolbar = mk("Frame", {
	Size = UDim2.new(1, 0, 0, 52),
	BackgroundTransparency = 1,
	LayoutOrder = nextOrder(),
}, body)
mk("UIGridLayout", {
	CellSize = UDim2.new(1 / 3, -3, 0, 24),
	CellPadding = UDim2.fromOffset(4, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, toolbar)

local function setToggle(btn, on)
	btn:SetAttribute("On", on)
	btn.BackgroundColor3 = on and C.white or C.pill
	btn.TextColor3 = on and C.dark or C.text
end

local function toolBtn(text)
	local b = mk("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = C.pill,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextColor3 = C.text,
		TextSize = 10,
		LayoutOrder = nextOrder(),
	}, toolbar)
	corner(b, 5)
	hover(b,
		function() if not b:GetAttribute("On") then b.BackgroundColor3 = C.pillHover end end,
		function() if not b:GetAttribute("On") then b.BackgroundColor3 = C.pill end end)
	return b
end

local pickBtn = toolBtn("PICK")
local partBtn = toolBtn("PART")
local nearBtn = toolBtn("NEAR")
local scanBtn = toolBtn("SCAN")
local floatBtn = toolBtn("FLOAT")
local copyBtn = toolBtn("COPY")

local _, filterField = field(body, "Filter", 34)
local filterBox = mk("TextBox", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 3),
	Size = UDim2.new(1, -16, 0, 20),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ClearTextOnFocus = false,
	ClipsDescendants = true,
	Font = Enum.Font.Gotham,
	PlaceholderText = "name / text / path",
	PlaceholderColor3 = C.muted,
	Text = "",
	TextColor3 = C.text,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
}, filterField)

local _, resultsBox = field(body, "Results", 126)
local listFrame = scroller(resultsBox)
mk("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, listFrame)

local _, detailBox = field(body, "Detail", 150)
local detailFrame = scroller(detailBox)

local EMPTY_DETAIL = "Nothing selected.\nPress PICK or PART and tap, or use SCAN / FLOAT / NEAR."

local detailLabel = mk("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	RichText = true,
	Text = EMPTY_DETAIL,
	TextColor3 = C.muted,
	TextSize = 10,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	AutomaticSize = Enum.AutomaticSize.Y,
	Size = UDim2.new(1, -6, 0, 0),
}, detailFrame)

local INFO = {
	{ "PICK", "Press PICK then tap any UI element, including floating UI. PICK turns off after one tap. The tap still goes through to the game, so the button gets pressed too. The list shows screen UI first, then floating UI nearest first." },
	{ "PART", "Press PART then tap anything in the 3D world. Every part under your finger is listed front to back, so you can see its name, full path, position, size and more. PART turns off after one tap." },
	{ "NEAR", string.format("Lists the parts around you (within %d studs), nearest first. Use Filter to search by name or path.", NEAR_RANGE) },
	{ "SCAN", "Shows every button and x/y number label currently visible in PlayerGui. The top three rows show what a mining script would find on its own: SELL ALL, X BTN and BACKPACK. OK = found, NO = not yet." },
	{ "FLOAT", "Shows floating UI in the world: BillboardGui, SurfaceGui and ProximityPrompt, nearest first. Easiest when PICK misses." },
	{ "Filter", "Type a keyword to narrow SCAN, FLOAT or NEAR results by name, text or path." },
	{ "List", "Tap a row to select it. The selected item gets a green highlight." },
	{ "Detail", "Name, kind, class, text and path of the selected item. Parts also show position, size, material, color and more. Save root says whether the save path counts from PlayerGui or Workspace. Workspace often has many objects with the same name, so a path can point to a different one." },
	{ "COPY", "Copies the selected item's details to the clipboard." },
}

local infoHolder, infoBox = field(root, "Info", 380)
infoHolder.Visible = false
local infoView = scroller(infoBox)
mk("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, infoView)

for i, entry in ipairs(INFO) do
	mk("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		RichText = true,
		Text = string.format('<b><font color="#ECECF0">%s</font></b>\n%s', entry[1], entry[2]),
		TextColor3 = C.muted,
		TextSize = 10,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = i,
		Size = UDim2.new(1, -6, 0, 0),
	}, infoView)
end

mk("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	Text = "Script by Kayl",
	TextColor3 = C.muted,
	TextSize = 10,
	LayoutOrder = #INFO + 1,
	Size = UDim2.new(1, -6, 0, 16),
}, infoView)

local connections = {}
local function track(conn)
	table.insert(connections, conn)
	return conn
end

do
	local dragging, dragStart, startPos

	track(header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = root.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end))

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

local minimized = false
local showingInfo = false
local picking = false
local partPicking = false
local mode = "layers"
local selected = nil
local selectedLayers = nil
local detailPlain = ""
local rows = {}
local worldHL = nil
local partHL = nil

local function setStatus(text)
	statusLabel.Text = text
end

local function syncDot()
	statusDot.BackgroundColor3 = (picking or partPicking) and C.ok or C.muted
end

local function isOwn(obj)
	if obj.Name == WORLD_HL or obj.Name == PART_HL then
		return true
	end
	local screen = obj:FindFirstAncestorWhichIsA("ScreenGui")
	return screen ~= nil and OWN[screen.Name] == true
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

local function worldContainer(obj)
	return obj:FindFirstAncestorWhichIsA("BillboardGui")
		or obj:FindFirstAncestorWhichIsA("SurfaceGui")
end

local function isShown(obj)
	local cur = obj
	while cur and cur ~= playerGui and cur ~= workspace do
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		if cur:IsA("LayerCollector") and not cur.Enabled then
			return false
		end
		cur = cur.Parent
	end
	return cur ~= nil and obj:IsA("GuiObject") and obj.AbsoluteSize.X > 0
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

local function textOf(obj)
	if obj:IsA("ProximityPrompt") then
		return cleanText(obj.ActionText .. " " .. obj.ObjectText)
	end
	if obj:IsA("GuiButton") then
		return buttonText(obj)
	end
	if obj:IsA("TextLabel") or obj:IsA("TextBox") then
		return cleanText(obj.Text)
	end
	return ""
end

local function guiPath(obj)
	local names = {}
	local cur = obj
	while cur and cur ~= playerGui and cur ~= workspace do
		table.insert(names, 1, cur.Name)
		cur = cur.Parent
	end
	if not cur or #names == 0 then
		return nil
	end
	return names, (cur == playerGui) and "PlayerGui" or "Workspace"
end

local function pathString(obj)
	local names, rootName = guiPath(obj)
	if not names then
		return "-"
	end
	return rootName .. "." .. table.concat(names, ".")
end

local function listLiteral(names)
	local parts = {}
	for _, n in ipairs(names) do
		table.insert(parts, string.format("%q", n))
	end
	return "{" .. table.concat(parts, ", ") .. "}"
end

local function looksLikeBag(label)
	local text = cleanText(label.Text)
	local hay = label.Name:lower() .. " " .. text
	local cur = label.Parent
	while cur and cur ~= playerGui and cur ~= workspace do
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
			and not isOwn(d)
			and parseBag(d)
			and looksLikeBag(d) then
			return d
		end
	end
	return nil
end

local function findSellButton()
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("GuiButton") and not isOwn(d) and isShown(d) then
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

local function findCloseButton(rootObj)
	for _, d in ipairs(rootObj:GetDescendants()) do
		if d:IsA("GuiButton") and not isOwn(d) and isShown(d) then
			if table.find(CLOSE_TEXTS, buttonText(d)) or table.find(CLOSE_NAMES, d.Name:lower()) then
				return d
			end
		end
	end
	return nil
end

local function rolesOf(obj)
	local roles = {}
	if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and parseBag(obj) then
		if looksLikeBag(obj) then
			table.insert(roles, "BACKPACK (ketemu otomatis)")
		else
			table.insert(roles, "angka x/y (bisa ditandai BACKPACK)")
		end
	end
	if obj:IsA("GuiButton") then
		local text = buttonText(obj)
		for _, w in ipairs(SELL_WORDS) do
			if text:find(w, 1, true) then
				table.insert(roles, "SELL ALL (ketemu otomatis)")
				break
			end
		end
		if table.find(CLOSE_TEXTS, text) or table.find(CLOSE_NAMES, obj.Name:lower()) then
			table.insert(roles, "X BTN (ketemu otomatis)")
		end
	end
	if #roles == 0 then
		return "-"
	end
	return table.concat(roles, ", ")
end

local function adorneeOf(container)
	if container:IsA("ProximityPrompt") then
		return container.Parent
	end
	return container.Adornee or container.Parent
end

local function worldPos(a)
	if not a then
		return nil
	end
	if a:IsA("BasePart") then
		return a.Position
	elseif a:IsA("Attachment") then
		return a.WorldPosition
	elseif a:IsA("Model") then
		return a:GetPivot().Position
	end
	return nil
end

local function floatingContainers()
	local camPos = workspace.CurrentCamera.CFrame.Position
	local list = {}
	for _, r in ipairs({ playerGui, workspace }) do
		for _, d in ipairs(r:GetDescendants()) do
			local isPrompt = d:IsA("ProximityPrompt")
			if (isPrompt or d:IsA("BillboardGui") or d:IsA("SurfaceGui")) and d.Enabled then
				local a = adorneeOf(d)
				local pos = worldPos(a)
				if pos and a:IsDescendantOf(workspace) then
					local dist = (pos - camPos).Magnitude
					local limit = FLOAT_RANGE
					if not isPrompt and d.MaxDistance > 0 then
						limit = math.min(limit, d.MaxDistance)
					end
					if dist <= limit then
						table.insert(list, { obj = d, pos = pos, dist = dist })
					end
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return a.dist < b.dist
	end)
	return list
end

local function billboardTopLeft(bb, pos)
	local cam = workspace.CurrentCamera
	local cf = cam.CFrame
	local offset = bb.StudsOffset
	local a = adorneeOf(bb)

	pos = pos + bb.StudsOffsetWorldSpace
		+ cf.RightVector * offset.X
		+ cf.UpVector * offset.Y
		- cf.LookVector * offset.Z
	if a:IsA("BasePart") then
		pos = pos + bb.ExtentsOffsetWorldSpace * a.Size / 2
	end

	local v = cam:WorldToViewportPoint(pos)
	local size = bb.AbsoluteSize
	if v.Z <= 0 or size.X <= 0 then
		return nil
	end
	return Vector2.new(
		v.X - size.X / 2 + bb.SizeOffset.X * size.X,
		v.Y - size.Y / 2 - bb.SizeOffset.Y * size.Y
	)
end

local function surfaceHit(sgui, ray)
	local part = adorneeOf(sgui)
	if not part:IsA("BasePart") then
		return false
	end
	local normal = Vector3.FromNormalId(sgui.Face)
	local origin = part.CFrame:PointToObjectSpace(ray.Origin)
	local dir = part.CFrame:VectorToObjectSpace(ray.Direction)
	local half = part.Size / 2
	local denom = dir:Dot(normal)
	if denom >= 0 then
		return false
	end
	local t = (math.abs(normal:Dot(half)) - origin:Dot(normal)) / denom
	if t <= 0 then
		return false
	end
	local p = origin + dir * t
	return math.abs(p.X) <= half.X + 0.05
		and math.abs(p.Y) <= half.Y + 0.05
		and math.abs(p.Z) <= half.Z + 0.05
end

local function area(obj)
	return obj.AbsoluteSize.X * obj.AbsoluteSize.Y
end

local function floatingAt(vx, vy)
	local cam = workspace.CurrentCamera
	local ray = cam:ViewportPointToRay(vx, vy)
	local point = Vector2.new(vx, vy)
	local hits = {}

	for _, f in ipairs(floatingContainers()) do
		local c = f.obj
		if c:IsA("ProximityPrompt") then
			local v = cam:WorldToViewportPoint(f.pos)
			if v.Z > 0 and (Vector2.new(v.X, v.Y) - point).Magnitude <= PROMPT_RADIUS then
				table.insert(hits, c)
			end
		else
			local topLeft, onSurface
			if c:IsA("BillboardGui") then
				topLeft = billboardTopLeft(c, f.pos)
			else
				onSurface = surfaceHit(c, ray)
			end

			if topLeft or onSurface then
				local found = {}
				for _, d in ipairs(c:GetDescendants()) do
					if d:IsA("GuiObject") and not isOwn(d) and isShown(d) then
						local inside = onSurface
						if topLeft then
							local p = point - topLeft - d.AbsolutePosition
							inside = p.X >= 0 and p.Y >= 0
								and p.X <= d.AbsoluteSize.X and p.Y <= d.AbsoluteSize.Y
						end
						if inside then
							table.insert(found, d)
						end
					end
				end
				table.sort(found, function(a, b)
					return area(a) < area(b)
				end)
				for _, d in ipairs(found) do
					table.insert(hits, d)
				end
			end
		end
	end
	return hits
end

local function partsAt(vx, vy)
	local cam = workspace.CurrentCamera
	local ray = cam:ViewportPointToRay(vx, vy)
	local ignore = {}
	if player.Character then
		table.insert(ignore, player.Character)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	local list = {}
	for _ = 1, MAX_LAYERS do
		params.FilterDescendantsInstances = ignore
		local res = workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
		if not res or not res.Instance then
			break
		end
		table.insert(list, res.Instance)
		table.insert(ignore, res.Instance)
	end
	return list
end

local function pickButtonFrom(list)
	for _, obj in ipairs(list) do
		if obj:IsA("GuiButton") then
			return obj
		end
		local parent = obj:FindFirstAncestorWhichIsA("GuiButton")
		if parent then
			return parent
		end
	end
	return nil
end

local function pickBagFrom(list)
	for _, obj in ipairs(list) do
		if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and parseBag(obj) then
			return obj
		end
	end
	for _, obj in ipairs(list) do
		for _, d in ipairs(obj:GetDescendants()) do
			if d:IsA("TextLabel") and parseBag(d) then
				return d
			end
		end
	end
	return nil
end

local function guiAtPoint(x, y)
	local list = {}
	for _, obj in ipairs(playerGui:GetGuiObjectsAtPosition(x, y)) do
		if obj:FindFirstAncestorWhichIsA("ScreenGui") and not worldContainer(obj) then
			table.insert(list, obj)
		end
	end
	return list
end

local function inputPoint(input)
	local inset = GuiService:GetGuiInset()
	local x, y
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		local loc = UserInputService:GetMouseLocation()
		x, y = loc.X, loc.Y - inset.Y
	else
		x, y = input.Position.X, input.Position.Y
	end
	return x, y, inset
end

local function guiAtInput(x, y, inset)
	local screenHits = guiAtPoint(x, y)
	local floatHits = floatingAt(x + inset.X, y + inset.Y)

	if #screenHits == 0 and #floatHits == 0 then
		for _, offset in ipairs({ inset.Y, -inset.Y }) do
			screenHits = guiAtPoint(x, y + offset)
			if #screenHits > 0 then
				break
			end
		end
	end
	return screenHits, floatHits
end

local function insideRoot(x, y)
	if not root.Visible then
		return false
	end
	local p, s = root.AbsolutePosition, root.AbsoluteSize
	return x >= p.X and x <= p.X + s.X and y >= p.Y and y <= p.Y + s.Y
end

local function esc(s)
	return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function num(v)
	return tostring(math.floor(v * 10 + 0.5) / 10)
end

local function vec(v)
	return string.format("Vector3.new(%s, %s, %s)", num(v.X), num(v.Y), num(v.Z))
end

local function rgb(c)
	return string.format("Color3.fromRGB(%d, %d, %d)",
		math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function kindOf(obj)
	if obj:IsA("ProximityPrompt") then
		return "Floating (ProximityPrompt)"
	end
	if obj:IsA("Terrain") then
		return "Terrain (Workspace)"
	end
	if obj:IsA("BasePart") then
		return "Part (Workspace)"
	end
	local c = worldContainer(obj)
	if c then
		return "Floating (" .. c.ClassName .. ")"
	end
	return "UI layar"
end

local function render(fields)
	local rich, plain = {}, {}
	for _, f in ipairs(fields) do
		table.insert(rich, string.format('<b><font color="#ECECF0">%s</font></b>  %s', esc(f[1]), esc(f[2])))
		table.insert(plain, f[1] .. ": " .. f[2])
	end
	return table.concat(rich, "\n"), table.concat(plain, "\n")
end

local function buildPartDetails(part)
	local fields = {}
	local function add(label, value)
		table.insert(fields, { label, tostring(value) })
	end

	local names, rootName = guiPath(part)
	add("Nama", part.Name)
	add("Jenis", kindOf(part))
	add("Class", part.ClassName)
	add("Path", pathString(part))
	add("Path simpan", names and listLiteral(names) or "-")
	add("Akar simpan", rootName or "-")
	add("Induk", part.Parent and pathString(part.Parent) or "-")

	local model = part:FindFirstAncestorWhichIsA("Model")
	add("Model", model and pathString(model) or "-")

	add("Posisi", vec(part.Position))
	add("Ukuran", vec(part.Size))
	add("Material", part.Material.Name)
	add("Warna", rgb(part.Color))
	add("Transparan", num(part.Transparency))
	add("Anchored", part.Anchored and "ya" or "tidak")
	add("CanCollide", part.CanCollide and "ya" or "tidak")
	add("Jumlah anak", #part:GetChildren())

	local prompts, clicks = {}, 0
	for _, d in ipairs(part:GetDescendants()) do
		if d:IsA("ProximityPrompt") and #prompts < 3 then
			table.insert(prompts, string.format("%s | %s", d.ActionText, d.ObjectText))
		elseif d:IsA("ClickDetector") then
			clicks = clicks + 1
		end
	end
	add("Prompt", #prompts > 0 and table.concat(prompts, "; ") or "-")
	add("ClickDetector", clicks > 0 and (clicks .. " buah") or "-")

	local cam = workspace.CurrentCamera
	if cam then
		add("Jarak", string.format("%d studs", math.floor((part.Position - cam.CFrame.Position).Magnitude)))
	end

	return render(fields)
end

local function buildDetails(obj)
	if obj:IsA("BasePart") then
		return buildPartDetails(obj)
	end

	local fields = {}
	local function add(label, value)
		table.insert(fields, { label, tostring(value) })
	end

	local names, rootName = guiPath(obj)
	local text = textOf(obj)
	local isPrompt = obj:IsA("ProximityPrompt")
	local container = (not isPrompt) and worldContainer(obj) or nil

	add("Nama", obj.Name)
	add("Jenis", kindOf(obj))
	add("Class", obj.ClassName)
	add("Teks dibaca", text ~= "" and text or "-")
	add("Sig teks", text ~= "" and textSig(text) or "-")
	add("Path", pathString(obj))
	add("Path simpan", names and listLiteral(names) or "-")
	add("Akar simpan", rootName or "-")

	if isPrompt or container then
		local a = adorneeOf(isPrompt and obj or container)
		add("Nempel di", a and pathString(a) or "-")
	end

	if isPrompt then
		add("Tampil", obj.Enabled and "ya" or "tidak")
		add("Tombol keyboard", obj.KeyboardKeyCode.Name)
		add("Tahan", string.format("%.1f detik", obj.HoldDuration))
		add("Jarak aktif", string.format("%d studs", math.floor(obj.MaxActivationDistance)))
	else
		add("Tampil", isShown(obj) and "ya" or "tidak")
		add("Ukuran", string.format("%d x %d", math.floor(obj.AbsoluteSize.X), math.floor(obj.AbsoluteSize.Y)))

		if obj:IsA("GuiButton") then
			add("Tombol", "ya")
		else
			local parent = obj:FindFirstAncestorWhichIsA("GuiButton")
			add("Tombol", parent and ("bukan, tombolnya: " .. parent.Name) or "bukan")
		end

		if rootName == "Workspace" then
			add("Ketemu otomatis", "- (ada di Workspace, di luar jangkauan SCAN otomatis)")
		else
			add("Ketemu otomatis", rolesOf(obj))
		end

		if selectedLayers then
			local pb = pickButtonFrom(selectedLayers)
			local pg = pickBagFrom(selectedLayers)
			add("Ditandai SELL ALL / X BTN", pb and pathString(pb) or "-")
			add("Ditandai BACKPACK", pg and pathString(pg) or "-")
		end
	end

	return render(fields)
end

local function refreshDetails()
	if selected and selected.Parent then
		local rich, plain = buildDetails(selected)
		detailLabel.Text = rich
		detailPlain = plain
	else
		detailLabel.Text = EMPTY_DETAIL
		detailPlain = ""
	end
end

local function hideWorldHL()
	if worldHL then
		worldHL:Destroy()
		worldHL = nil
	end
end

local function hidePartHL()
	if partHL then
		partHL:Destroy()
		partHL = nil
	end
end

local function showWorldHL(container, obj)
	if not worldHL or worldHL.Parent ~= container then
		hideWorldHL()
		worldHL = mk("Frame", {
			Name = WORLD_HL,
			Active = false,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 10000,
		}, container)
		mk("UIStroke", { Color = C.ok, Thickness = 3 }, worldHL)
	end
	local pos = obj.AbsolutePosition
	local size = obj.AbsoluteSize
	worldHL.Position = UDim2.fromOffset(pos.X + 3, pos.Y + 3)
	worldHL.Size = UDim2.fromOffset(math.max(size.X - 6, 2), math.max(size.Y - 6, 2))
end

local function showPartHL(part)
	if not partHL or not partHL.Parent then
		partHL = mk("SelectionBox", {
			Name = PART_HL,
			Color3 = C.ok,
			SurfaceColor3 = C.ok,
			SurfaceTransparency = 0.85,
			LineThickness = 0.04,
		}, workspace)
	end
	pcall(function()
		partHL.Adornee = part
	end)
end

local function showHighlight()
	local obj = selected
	if minimized or not obj or not obj.Parent then
		hl.Visible = false
		hideWorldHL()
		hidePartHL()
		return
	end

	if obj:IsA("BasePart") then
		hl.Visible = false
		hideWorldHL()
		showPartHL(obj)
		return
	end
	hidePartHL()

	if obj:IsA("ProximityPrompt") then
		hideWorldHL()
		local pos = worldPos(obj.Parent)
		local v = pos and workspace.CurrentCamera:WorldToViewportPoint(pos)
		if v and v.Z > 0 and obj.Enabled then
			hl.Position = UDim2.fromOffset(v.X - 30, v.Y - 30)
			hl.Size = UDim2.fromOffset(60, 60)
			hl.Visible = true
		else
			hl.Visible = false
		end
		return
	end

	if not obj:IsA("GuiObject") or not isShown(obj) then
		hl.Visible = false
		hideWorldHL()
		return
	end

	local container = worldContainer(obj)
	if container then
		hl.Visible = false
		showWorldHL(container, obj)
		return
	end

	hideWorldHL()
	local screen = obj:FindFirstAncestorWhichIsA("ScreenGui")
	local inset = Vector2.new(0, 0)
	if screen and not screen.IgnoreGuiInset then
		inset = GuiService:GetGuiInset()
	end
	local pos = obj.AbsolutePosition + inset
	hl.Position = UDim2.fromOffset(pos.X, pos.Y)
	hl.Size = UDim2.fromOffset(obj.AbsoluteSize.X, obj.AbsoluteSize.Y)
	hl.Visible = true
end

local function markRows()
	for _, r in ipairs(rows) do
		local on = r.obj ~= nil and r.obj == selected
		r.btn.BackgroundColor3 = on and C.white or C.panel
		r.btn.TextColor3 = on and C.dark or r.color
	end
end

local selectObj

local function clearRows()
	for _, r in ipairs(rows) do
		r.btn:Destroy()
	end
	rows = {}
end

local function addRow(text, obj, color, layers)
	local b = mk("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		Font = Enum.Font.Gotham,
		Text = text,
		TextColor3 = color or C.text,
		TextSize = 10,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = #rows + 1,
		Size = UDim2.new(1, -6, 0, 22),
	}, listFrame)
	corner(b, 4)
	mk("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)

	table.insert(rows, { btn = b, obj = obj, color = color or C.text })

	b.MouseButton1Click:Connect(function()
		if obj then
			selectObj(obj, layers)
		end
	end)
end

selectObj = function(obj, layers)
	selected = obj
	selectedLayers = layers
	refreshDetails()
	markRows()
	showHighlight()
end

local function fillLayers(layers)
	clearRows()
	for i, obj in ipairs(layers) do
		if i > MAX_ROWS then
			break
		end
		local t = textOf(obj)
		local tag = (obj:IsA("ProximityPrompt") or worldContainer(obj)) and "~" or ""
		addRow(string.format("%d %s%s | %s%s", i, tag, obj.ClassName, obj.Name, t ~= "" and (" | " .. t) or ""), obj, nil, layers)
	end
	setStatus(string.format("%d layers at that point (~ = floating)", #layers))
end

local function runScan()
	clearRows()
	local filter = string.lower(filterBox.Text)

	local sell = findSellButton()
	local sellScreen = sell and sell:FindFirstAncestorWhichIsA("ScreenGui")
	local close = findCloseButton(sellScreen or playerGui)
	local bag = autoFindBag()

	local function auto(label, obj)
		if obj then
			addRow("OK " .. label .. " | " .. obj.Name, obj, C.ok)
		else
			addRow("NO " .. label .. " | not found", nil, C.muted)
		end
	end
	auto("SELL ALL", sell)
	auto("X BTN", close)
	auto("BACKPACK", bag)

	local found = {}
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("GuiObject") and not isOwn(d) and isShown(d) then
			local kind
			if d:IsA("GuiButton") then
				kind = "BTN"
			elseif d:IsA("TextLabel") and parseBag(d) then
				kind = "BAG"
			end
			if kind then
				local t = textOf(d)
				local label = string.format("[%s] %s%s", kind, d.Name, t ~= "" and (" | " .. t) or "")
				local hay = string.lower(label .. " " .. pathString(d))
				if filter == "" or string.find(hay, filter, 1, true) then
					table.insert(found, { label = label, obj = d, role = rolesOf(d) ~= "-" })
				end
			end
		end
	end

	for i, f in ipairs(found) do
		f.idx = i
	end
	table.sort(found, function(a, b)
		if a.role ~= b.role then
			return a.role
		end
		return a.idx < b.idx
	end)

	for i, f in ipairs(found) do
		if i > MAX_ROWS then
			break
		end
		addRow(f.label, f.obj, f.role and C.ok or nil)
	end

	markRows()
	setStatus(string.format("%d buttons / labels shown", #found))
end

local function runFloat()
	clearRows()
	local filter = string.lower(filterBox.Text)
	local total = 0

	local function consider(obj, kind, dist)
		local t = textOf(obj)
		local label = string.format("[%s %dm] %s%s", kind, math.floor(dist), obj.Name, t ~= "" and (" | " .. t) or "")
		local hay = string.lower(label .. " " .. pathString(obj))
		if filter == "" or string.find(hay, filter, 1, true) then
			total = total + 1
			if total <= MAX_ROWS then
				local isBag = obj:IsA("TextLabel") and parseBag(obj)
				addRow(label, obj, isBag and C.ok or nil)
			end
		end
	end

	for _, f in ipairs(floatingContainers()) do
		local c = f.obj
		if c:IsA("ProximityPrompt") then
			consider(c, "PROMPT", f.dist)
		else
			local kind = c:IsA("BillboardGui") and "BILL" or "SURF"
			for _, d in ipairs(c:GetDescendants()) do
				if d:IsA("GuiObject") and not isOwn(d) and isShown(d)
					and (d:IsA("GuiButton") or d:IsA("ImageLabel") or textOf(d) ~= "") then
					consider(d, kind, f.dist)
				end
			end
		end
	end

	markRows()
	setStatus(string.format("%d floating UI (distance in studs)", total))
end

local function runNear()
	clearRows()
	local filter = string.lower(filterBox.Text)

	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local center = r and r.Position or workspace.CurrentCamera.CFrame.Position

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = player.Character and { player.Character } or {}
	params.MaxParts = NEAR_MAX_PARTS

	local found = {}
	for _, p in ipairs(workspace:GetPartBoundsInRadius(center, NEAR_RANGE, params)) do
		local d = (p.Position - center).Magnitude
		local label = string.format("[%dm] %s | %s", math.floor(d), p.Name, p.Parent and p.Parent.Name or "")
		local hay = string.lower(label .. " " .. pathString(p))
		if filter == "" or string.find(hay, filter, 1, true) then
			table.insert(found, { label = label, obj = p, dist = d })
		end
	end

	table.sort(found, function(a, b)
		return a.dist < b.dist
	end)

	for i, f in ipairs(found) do
		if i > MAX_ROWS then
			break
		end
		addRow(f.label, f.obj)
	end

	markRows()
	setStatus(string.format("%d parts within %d studs", #found, NEAR_RANGE))
end

local function setPickMode(kind)
	picking = kind == "ui"
	partPicking = kind == "part"

	setToggle(pickBtn, picking)
	pickBtn.Text = picking and "TAP..." or "PICK"
	setToggle(partBtn, partPicking)
	partBtn.Text = partPicking and "TAP..." or "PART"
	syncDot()

	if picking then
		setStatus("Tap a UI element")
	elseif partPicking then
		setStatus("Tap a part in the world")
	end
end

pickBtn.MouseButton1Click:Connect(function()
	setPickMode(not picking and "ui" or nil)
end)

partBtn.MouseButton1Click:Connect(function()
	setPickMode(not partPicking and "part" or nil)
end)

scanBtn.MouseButton1Click:Connect(function()
	setPickMode(nil)
	mode = "scan"
	runScan()
end)

floatBtn.MouseButton1Click:Connect(function()
	setPickMode(nil)
	mode = "float"
	runFloat()
end)

nearBtn.MouseButton1Click:Connect(function()
	setPickMode(nil)
	mode = "near"
	runNear()
end)

filterBox:GetPropertyChangedSignal("Text"):Connect(function()
	if mode == "scan" then
		runScan()
	elseif mode == "float" then
		runFloat()
	elseif mode == "near" then
		runNear()
	end
end)

copyBtn.MouseButton1Click:Connect(function()
	if detailPlain == "" then
		setStatus("Nothing selected")
		return
	end
	if typeof(setclipboard) == "function" then
		pcall(setclipboard, detailPlain)
		setStatus("Details copied")
	else
		print(detailPlain)
		setStatus("No setclipboard, printed to console")
	end
end)

track(UserInputService.InputBegan:Connect(function(input)
	if not picking and not partPicking then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end

	local x, y, inset = inputPoint(input)
	if insideRoot(x, y) then
		return
	end

	if partPicking then
		local parts = partsAt(x + inset.X, y + inset.Y)
		if #parts == 0 then
			setStatus("No part there, try NEAR")
			return
		end
		setPickMode(nil)
		mode = "layers"
		fillLayers(parts)
		setStatus(string.format("%d parts at that point", #parts))
		selectObj(parts[1], parts)
		return
	end

	local screenHits, floatHits = guiAtInput(x, y, inset)
	for _, obj in ipairs(screenHits) do
		if obj:IsDescendantOf(sg) then
			return
		end
	end

	local layers = {}
	for _, obj in ipairs(screenHits) do
		if not isOwn(obj) then
			table.insert(layers, obj)
		end
	end
	for _, obj in ipairs(floatHits) do
		table.insert(layers, obj)
	end

	if #layers == 0 then
		setStatus("No UI there, try FLOAT")
		return
	end

	setPickMode(nil)
	mode = "layers"
	fillLayers(layers)
	selectObj(layers[1], layers)
end))

task.spawn(function()
	while sg.Parent do
		task.wait(0.15)
		if not sg.Parent then
			break
		end
		showHighlight()
	end
	hideWorldHL()
	hidePartHL()
end)

local function refreshView()
	body.Visible = not minimized and not showingInfo
	infoHolder.Visible = not minimized and showingInfo

	infoBtn:SetAttribute("On", showingInfo)
	infoBtn.TextColor3 = showingInfo and C.text or C.muted
	minBtn.Text = minimized and "+" or "-"
	showHighlight()
end

infoBtn.MouseButton1Click:Connect(function()
	showingInfo = not showingInfo
	minimized = false
	refreshView()
end)

minBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	refreshView()
end)

local function cleanup()
	picking = false
	partPicking = false
	selected = nil
	for _, conn in ipairs(connections) do
		pcall(function() conn:Disconnect() end)
	end
	hideWorldHL()
	hidePartHL()
	pcall(function() hlGui:Destroy() end)
	pcall(function() sg:Destroy() end)
	_G.GuiInspectorCleanup = nil
end
_G.GuiInspectorCleanup = cleanup

closeBtn.MouseButton1Click:Connect(cleanup)

pcall(function()
	StarterGui:SetCore("SendNotification", {
		Title = TITLE,
		Text = "by Kayl",
		Duration = 4,
	})
end)

task.spawn(function()
	pcall(function()
		local intro = mk("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.4, 0),
			Size = UDim2.fromOffset(300, 72),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		}, sg)

		local title = mk("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 0),
			Size = UDim2.new(1, 0, 0, 34),
			BackgroundTransparency = 1,
			Text = TITLE,
			MaxVisibleGraphemes = 0,
			TextColor3 = C.text,
			Font = Enum.Font.GothamBold,
			TextSize = 28,
		}, intro)
		local titleStroke = mk("UIStroke", {
			Color = C.introOutline,
			Thickness = 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		}, title)

		local sub = mk("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 44),
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundTransparency = 1,
			Text = VERSION,
			TextColor3 = C.text,
			TextTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextSize = 20,
			ZIndex = 2,
		}, intro)
		local subStroke = mk("UIStroke", {
			Color = C.introOutline,
			Thickness = 2,
			Transparency = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		}, sub)

		for i = 1, #TITLE do
			title.MaxVisibleGraphemes = i
			task.wait(0.07)
		end
		task.wait(0.1)
		tw(sub, 0.4, { TextTransparency = 0, Position = UDim2.new(0.5, 0, 0, 40) })
		tw(subStroke, 0.4, { Transparency = 0 })
		task.wait(1.1)

		tw(title, 0.3, { TextTransparency = 1 })
		tw(titleStroke, 0.3, { Transparency = 1 })
		tw(sub, 0.3, { TextTransparency = 1 })
		tw(subStroke, 0.3, { Transparency = 1 })
		task.wait(0.35)
		intro:Destroy()

		root.Visible = true
		tw(root, 0.4, { GroupTransparency = 0, Position = ROOT_POS }, Enum.EasingStyle.Back)
	end)
	if sg.Parent and not root.Visible then
		root.Visible = true
		root.GroupTransparency = 0
		root.Position = ROOT_POS
	end
end)