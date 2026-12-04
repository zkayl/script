local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer

-- Bersihin versi lama kalau di-execute ulang
if getgenv().ItemTPCleanup then pcall(getgenv().ItemTPCleanup) end

local S = {
    tandai = false,      -- lagi mode nandain
    sig = nil,           -- tanda pengenal item
    abaikanWarna = true, -- true = warna beda tetap dianggap sama
    items = {},          -- hasil scan
    idx = 0,
}

-- ===== UI =====
local parent
pcall(function() parent = gethui and gethui() end)
if not parent then pcall(function() parent = game:GetService("CoreGui") end) end
if not parent then parent = LP:WaitForChild("PlayerGui") end

local function mk(class, props, par)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = par
    return o
end

local Gui = mk("ScreenGui", {Name = "ItemTPUI", ResetOnSpawn = false}, parent)
local HlFolder = mk("Folder", {Name = "HL"}, Gui)

local Main = mk("Frame", {
    Size = UDim2.new(0, 230, 0, 214),
    Position = UDim2.new(0, 20, 0.5, -107),
    BackgroundColor3 = Color3.fromRGB(25, 25, 30),
    BorderSizePixel = 0,
}, Gui)
mk("UICorner", {CornerRadius = UDim.new(0, 8)}, Main)

local Title = mk("TextLabel", {
    Size = UDim2.new(1, -40, 0, 28), Position = UDim2.new(0, 10, 0, 0),
    BackgroundTransparency = 1, Text = "ITEM HIGHLIGHT + TP",
    TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Main)

local BtnClose = mk("TextButton", {
    Size = UDim2.new(0, 26, 0, 22), Position = UDim2.new(1, -32, 0, 3),
    BackgroundColor3 = Color3.fromRGB(170, 50, 50), Text = "X",
    TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 13, BorderSizePixel = 0,
}, Main)
mk("UICorner", {CornerRadius = UDim.new(0, 5)}, BtnClose)

local Status = mk("TextLabel", {
    Size = UDim2.new(1, -20, 0, 34), Position = UDim2.new(0, 10, 0, 30),
    BackgroundTransparency = 1, Text = "Belum ada item ditandai",
    TextColor3 = Color3.fromRGB(200, 200, 200), Font = Enum.Font.Gotham, TextSize = 12,
    TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
}, Main)

local function btn(text, y, color, h)
    local b = mk("TextButton", {
        Size = UDim2.new(1, -20, 0, h or 30), Position = UDim2.new(0, 10, 0, y),
        BackgroundColor3 = color, Text = text, TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamBold, TextSize = 13, BorderSizePixel = 0,
    }, Main)
    mk("UICorner", {CornerRadius = UDim.new(0, 6)}, b)
    return b
end

local BtnTandai = btn("TANDAI ITEM", 68, Color3.fromRGB(40, 110, 190))
local BtnTP     = btn("TP NEXT", 102, Color3.fromRGB(40, 150, 80))
local BtnScan   = btn("SCAN ULANG", 136, Color3.fromRGB(70, 70, 80))
local BtnWarna  = btn("Warna: DIABAIKAN", 170, Color3.fromRGB(70, 70, 80), 30)

local function setStatus(t) Status.Text = t end

-- ===== LOGIKA =====
local function isChar(d)
    local m = d:FindFirstAncestorOfClass("Model")
    while m do
        if Players:GetPlayerFromCharacter(m) then return true end
        m = m:FindFirstAncestorOfClass("Model")
    end
    return false
end

local function r(n) return math.floor(n * 2 + 0.5) / 2 end -- bulatin ke 0.5

local function sigOf(p)
    local mesh = p:IsA("MeshPart") and p.MeshId or ""
    local s = string.format("%s|%s|%.1f,%.1f,%.1f", p.ClassName, mesh, r(p.Size.X), r(p.Size.Y), r(p.Size.Z))
    if not S.abaikanWarna then
        s = s .. "|" .. p.Color:ToHex() .. "|" .. tostring(p.Material)
    end
    return s
end

local function targetOf(p)
    local m = p:FindFirstAncestorOfClass("Model")
    if m and m ~= workspace and not Players:GetPlayerFromCharacter(m) then
        local ok, size = pcall(function() return m:GetExtentsSize() end)
        if ok and size.Magnitude <= 60 then return m end
    end
    return p
end

local function posOf(t)
    if t:IsA("Model") then return t:GetPivot().Position end
    return t.Position
end

local function hrp()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function clearHL()
    HlFolder:ClearAllChildren()
end

local function refreshHL()
    clearHL()
    local root = hrp()
    local list = {}
    for _, t in ipairs(S.items) do
        if t.Parent then list[#list + 1] = t end
    end
    if root then
        table.sort(list, function(a, b)
            return (posOf(a) - root.Position).Magnitude < (posOf(b) - root.Position).Magnitude
        end)
    end
    -- Roblox cuma nampilin maksimal ~31 Highlight sekaligus, jadi ambil 30 terdekat
    for i = 1, math.min(30, #list) do
        mk("Highlight", {
            Adornee = list[i],
            FillColor = Color3.fromRGB(255, 220, 0),
            OutlineColor = Color3.new(1, 1, 1),
            FillTransparency = 0.5,
            DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
        }, HlFolder)
    end
end

local function scan()
    S.items, S.idx = {}, 0
    if not S.sig then return end
    local seen = {}
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("BasePart") and d.Size.Magnitude < 200 and sigOf(d) == S.sig and not isChar(d) then
            local t = targetOf(d)
            if not seen[t] then
                seen[t] = true
                S.items[#S.items + 1] = t
            end
        end
    end
    -- urut dari yang terdekat
    local root = hrp()
    if root then
        table.sort(S.items, function(a, b)
            return (posOf(a) - root.Position).Magnitude < (posOf(b) - root.Position).Magnitude
        end)
    end
    refreshHL()
    setStatus("Ketemu " .. #S.items .. " item mirip. Tekan TP NEXT.")
end

local function tpNext()
    local valid = {}
    for _, t in ipairs(S.items) do
        if t.Parent then valid[#valid + 1] = t end
    end
    S.items = valid
    if #valid == 0 then
        setStatus("Nggak ada item. Tandai dulu / scan ulang.")
        return
    end
    local root = hrp()
    if not root then return end
    S.idx = S.idx % #valid + 1
    local t = valid[S.idx]
    root.CFrame = CFrame.new(posOf(t) + Vector3.new(0, 4, 0))
    setStatus("TP ke item " .. S.idx .. " / " .. #valid)
end

-- ===== TOMBOL =====
BtnTandai.MouseButton1Click:Connect(function()
    S.tandai = not S.tandai
    if S.tandai then
        BtnTandai.Text = "TAP ITEM-NYA... (batal)"
        BtnTandai.BackgroundColor3 = Color3.fromRGB(200, 140, 30)
        setStatus("Tap item yang mau ditandai di layar")
    else
        BtnTandai.Text = "TANDAI ITEM"
        BtnTandai.BackgroundColor3 = Color3.fromRGB(40, 110, 190)
    end
end)

BtnTP.MouseButton1Click:Connect(tpNext)
BtnScan.MouseButton1Click:Connect(scan)

BtnWarna.MouseButton1Click:Connect(function()
    S.abaikanWarna = not S.abaikanWarna
    BtnWarna.Text = S.abaikanWarna and "Warna: DIABAIKAN" or "Warna: IKUT DICOCOKKAN"
    setStatus("Tandai ulang item biar pengaturan baru kepakai")
end)

-- ===== NANDAIN ITEM (tap di layar) =====
local conns = {}
conns[#conns + 1] = UIS.InputBegan:Connect(function(i, gp)
    if gp or not S.tandai then return end
    if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end

    local cam = workspace.CurrentCamera
    local ray = cam:ScreenPointToRay(i.Position.X, i.Position.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {LP.Character}
    local res = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)

    if res and res.Instance:IsA("BasePart") then
        S.sig = sigOf(res.Instance)
        S.tandai = false
        BtnTandai.Text = "TANDAI ITEM"
        BtnTandai.BackgroundColor3 = Color3.fromRGB(40, 110, 190)
        setStatus("Ditandai: " .. res.Instance.Name .. ". Scanning...")
        scan()
    else
        setStatus("Nggak kena apa-apa, tap lagi")
    end
end)

-- Refresh highlight tiap 1 detik biar yang terdekat tetap kena highlight
local acc = 0
conns[#conns + 1] = RunService.Heartbeat:Connect(function(dt)
    acc += dt
    if acc >= 1 then
        acc = 0
        if #S.items > 0 then refreshHL() end
    end
end)

-- ===== DRAG =====
do
    local dragging, dragStart, startPos
    Title.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, i.Position, Main.Position
        end
    end)
    conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - dragStart
            Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    conns[#conns + 1] = UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

-- ===== CLEANUP =====
local function cleanup()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() Gui:Destroy() end)
end
getgenv().ItemTPCleanup = cleanup
BtnClose.MouseButton1Click:Connect(cleanup)