--[==[
 _  __    _    __   __ _
| |/ /   / \   \ \ / /| |
| ' /   / _ \   \ V / | |
| . \  / ___ \   | |  | |___
|_|\_\/_/   \_\  |_|  |_____|

 [+] script   : GUI INSPECTOR
 [+] coded by : Kayl
 [+] created  : 2026-12-02
 [+] version  : 1.0.0
]==]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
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
	dim     = Color3.fromRGB(150, 150, 150),
	onBg    = Color3.fromRGB(240, 240, 240),
	onText  = Color3.fromRGB(15, 15, 15),
	good    = Color3.fromRGB(150, 230, 150),
	bad     = Color3.fromRGB(230, 120, 120),
	mark    = Color3.fromRGB(255, 70, 70),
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

local MAX_ROWS = 150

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

for name in pairs(OWN) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local gui = create("ScreenGui", {
	Name = "GuiInspectorGui_SCFYL",
	DisplayOrder = 999999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ResetOnSpawn = false,
}, playerGui)

local hlGui = create("ScreenGui", {
	Name = "GuiInspectorHL_SCFYL",
	DisplayOrder = 999998,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ResetOnSpawn = false,
}, playerGui)

local hl = create("Frame", {
	Active = false,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
}, hlGui)
hl.Parent = hlGui
create("UIStroke", { Color = COLOR.mark, Thickness = 2 }, hl)

local WIDTH = 300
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
	Position = UDim2.new(0.05, 0, 0.18, 0),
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
	Text = "GUI INSPECTOR",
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

local pickBtn = makeButton(body, "PICK", UDim2.new(0, 0, 0, 0), UDim2.new(0, 90, 0, ROW))
local scanBtn = makeButton(body, "SCAN", UDim2.new(0, 95, 0, 0), UDim2.new(0, 90, 0, ROW))
local copyBtn = makeButton(body, "COPY", UDim2.new(0, 190, 0, 0), UDim2.new(0, 90, 0, ROW))

local filterBox = create("TextBox", {
	BackgroundColor3 = COLOR.panel,
	BorderSizePixel = 0,
	ClearTextOnFocus = false,
	Font = Enum.Font.Gotham,
	PlaceholderText = "Filter SCAN (nama / teks / path)...",
	PlaceholderColor3 = COLOR.dim,
	Text = "",
	TextColor3 = COLOR.text,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.new(0, 0, 0, 34),
	Size = UDim2.new(1, 0, 0, ROW),
}, body)
round(filterBox, 6)
create("UIPadding", { PaddingLeft = UDim.new(0, 8) }, filterBox)

local status = create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	Text = "Siap. Tekan PICK atau SCAN",
	TextColor3 = COLOR.dim,
	TextSize = 11,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.new(0, 2, 0, 68),
	Size = UDim2.new(1, 0, 0, 16),
}, body)

local listFrame = create("ScrollingFrame", {
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = COLOR.dim,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	Position = UDim2.new(0, 0, 0, 88),
	Size = UDim2.new(1, 0, 0, 150),
}, body)
create("UIListLayout", {
	Padding = UDim.new(0, 3),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, listFrame)

local detailFrame = create("ScrollingFrame", {
	BackgroundColor3 = COLOR.panel,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = COLOR.dim,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	Position = UDim2.new(0, 0, 0, 244),
	Size = UDim2.new(1, 0, 1, -244),
}, body)
round(detailFrame, 6)

local detailLabel = create("TextLabel", {
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	RichText = true,
	Text = "Belum ada yang dipilih.\nTekan PICK lalu tap UI, atau SCAN.",
	TextColor3 = COLOR.dim,
	TextSize = 11,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	AutomaticSize = Enum.AutomaticSize.Y,
	Position = UDim2.new(0, 8, 0, 6),
	Size = UDim2.new(1, -20, 0, 0),
}, detailFrame)

local INFO = {
	{ "PICK", "Tekan PICK lalu tap satu elemen UI di layar (tulisan tas, tombol Sell All, tombol X). Setelah satu tap, mode PICK mati sendiri. Tap-nya tetap diterusin ke game, jadi tombolnya ikut kepencet. Daftar di bawah nunjukin semua lapisan UI di titik itu, paling atas dulu." },
	{ "SCAN", "Nampilin semua tombol dan label angka x/y yang lagi tampil. Tiga baris paling atas nunjukin apa yang bakal ketemu otomatis oleh script mining: SELL ALL, X BTN, dan BACKPACK. OK = ketemu, NO = belum. Sell All dan X cuma ketemu kalau tokonya lagi kebuka." },
	{ "Filter", "Ketik kata kunci buat nyempitin hasil SCAN, berdasarkan nama, teks, atau path." },
	{ "Daftar", "Tap satu baris buat milih elemennya. Elemen yang dipilih dikasih kotak merah di layar." },
	{ "Detail", "Nama, Class, Teks, dan Path elemen yang dipilih. Path simpan itu daftar nama yang disimpan script mining di file config (bagian marks). Dua baris Ditandai nunjukin elemen mana yang bakal dipilih script mining kalau kamu tap titik yang sama." },
	{ "COPY", "Salin detail elemen yang dipilih ke clipboard." },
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

local minimized = false
local showingInfo = false
local picking = false
local mode = "layers"
local selected = nil
local selectedLayers = nil
local detailPlain = ""
local rows = {}

local function setStatus(text)
	status.Text = text
end

local function isOwn(obj)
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

local function textOf(obj)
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
	while cur and cur ~= playerGui do
		table.insert(names, 1, cur.Name)
		cur = cur.Parent
	end
	if cur ~= playerGui or #names == 0 then
		return nil
	end
	return names
end

local function pathString(obj)
	local names = guiPath(obj)
	if not names then
		return "-"
	end
	return "PlayerGui." .. table.concat(names, ".")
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

local function findCloseButton(root)
	for _, d in ipairs(root:GetDescendants()) do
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

local function guiAtInput(input)
	local inset = GuiService:GetGuiInset()
	local x, y
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		local loc = UserInputService:GetMouseLocation()
		x, y = loc.X, loc.Y - inset.Y
	else
		x, y = input.Position.X, input.Position.Y
	end

	local result = playerGui:GetGuiObjectsAtPosition(x, y)
	if #result == 0 then
		for _, offset in ipairs({ inset.Y, -inset.Y }) do
			result = playerGui:GetGuiObjectsAtPosition(x, y + offset)
			if #result > 0 then
				break
			end
		end
	end
	return result
end

local function esc(s)
	return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function buildDetails(obj)
	local fields = {}
	local function add(label, value)
		table.insert(fields, { label, tostring(value) })
	end

	local names = guiPath(obj)
	local text = textOf(obj)

	add("Nama", obj.Name)
	add("Class", obj.ClassName)
	add("Teks dibaca", text ~= "" and text or "-")
	add("Sig teks", text ~= "" and textSig(text) or "-")
	add("Path", pathString(obj))
	add("Path simpan", names and listLiteral(names) or "-")
	add("Tampil", isShown(obj) and "ya" or "tidak")
	add("Ukuran", string.format("%d x %d", math.floor(obj.AbsoluteSize.X), math.floor(obj.AbsoluteSize.Y)))

	if obj:IsA("GuiButton") then
		add("Tombol", "ya")
	else
		local parent = obj:FindFirstAncestorWhichIsA("GuiButton")
		add("Tombol", parent and ("bukan, tombolnya: " .. parent.Name) or "bukan")
	end

	add("Ketemu otomatis", rolesOf(obj))

	if selectedLayers then
		local pb = pickButtonFrom(selectedLayers)
		local pg = pickBagFrom(selectedLayers)
		add("Ditandai SELL ALL / X BTN", pb and pathString(pb) or "-")
		add("Ditandai BACKPACK", pg and pathString(pg) or "-")
	end

	local rich, plain = {}, {}
	for _, f in ipairs(fields) do
		table.insert(rich, string.format('<b><font color="#EBEBEB">%s</font></b>  %s', esc(f[1]), esc(f[2])))
		table.insert(plain, f[1] .. ": " .. f[2])
	end
	return table.concat(rich, "\n"), table.concat(plain, "\n")
end

local function refreshDetails()
	if selected and selected.Parent then
		local rich, plain = buildDetails(selected)
		detailLabel.Text = rich
		detailPlain = plain
	else
		detailLabel.Text = "Belum ada yang dipilih.\nTekan PICK lalu tap UI, atau SCAN."
		detailPlain = ""
	end
end

local function showHighlight()
	local obj = selected
	if minimized or not obj or not obj.Parent or not obj:IsA("GuiObject") or not isShown(obj) then
		hl.Visible = false
		return
	end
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
		r.btn.BackgroundColor3 = on and COLOR.onBg or COLOR.panel
		r.btn.TextColor3 = on and COLOR.onText or r.color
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
	local b = create("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = COLOR.panel,
		BorderSizePixel = 0,
		Font = Enum.Font.Code,
		Text = text,
		TextColor3 = color or COLOR.text,
		TextSize = 11,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = #rows + 1,
		Size = UDim2.new(1, -6, 0, 22),
	}, listFrame)
	round(b, 4)
	create("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)

	table.insert(rows, { btn = b, obj = obj, color = color or COLOR.text })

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
		local t = textOf(obj)
		addRow(string.format("%d %s | %s%s", i, obj.ClassName, obj.Name, t ~= "" and (" | " .. t) or ""), obj, nil, layers)
	end
	setStatus(string.format("%d lapisan di titik itu (paling atas dulu)", #layers))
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
			addRow("OK " .. label .. " | " .. obj.Name, obj, COLOR.good)
		else
			addRow("NO " .. label .. " | belum ketemu", nil, COLOR.bad)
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
		addRow(f.label, f.obj, f.role and COLOR.good or nil)
	end

	markRows()
	setStatus(string.format("%d tombol / label tampil", #found))
end

local function setPicking(on)
	picking = on
	setToggle(pickBtn, on)
	pickBtn.Text = on and "TAP..." or "PICK"
	if on then
		setStatus("Tap elemen UI di layar")
	end
end

pickBtn.MouseButton1Click:Connect(function()
	setPicking(not picking)
end)

scanBtn.MouseButton1Click:Connect(function()
	setPicking(false)
	mode = "scan"
	runScan()
end)

filterBox:GetPropertyChangedSignal("Text"):Connect(function()
	if mode == "scan" then
		runScan()
	end
end)

copyBtn.MouseButton1Click:Connect(function()
	if detailPlain == "" then
		setStatus("Belum ada yang dipilih")
		return
	end
	if typeof(setclipboard) == "function" then
		pcall(setclipboard, detailPlain)
		setStatus("Detail disalin ke clipboard")
	else
		print(detailPlain)
		setStatus("setclipboard gak ada, detail ditampilin di console")
	end
end)

track(UserInputService.InputBegan:Connect(function(input)
	if not picking then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end

	local hits = guiAtInput(input)
	for _, obj in ipairs(hits) do
		if obj:IsDescendantOf(gui) then
			return
		end
	end

	local layers = {}
	for _, obj in ipairs(hits) do
		if not isOwn(obj) then
			table.insert(layers, obj)
		end
	end

	if #layers == 0 then
		setStatus("Nggak ada UI di titik itu, coba lagi")
		return
	end

	setPicking(false)
	mode = "layers"
	fillLayers(layers)
	selectObj(layers[1], layers)
end))

task.spawn(function()
	while gui.Parent do
		task.wait(0.15)
		showHighlight()
	end
end)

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
	showHighlight()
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
	picking = false
	for _, conn in ipairs(connections) do
		conn:Disconnect()
	end
	hlGui:Destroy()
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
		Name = "GuiInspectorIntro_SCFYL",
		DisplayOrder = 1000000,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)

	local intro = create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "GUI Inspector by Kayl",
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