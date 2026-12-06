-- CURRENCY SETTER (Delta Executor / mobile friendly)
-- Isi angka -> firesignal OnClientEvent("Items", {Currency = {Default = angka}})
-- NOTE: ini cuma nembak event di sisi client (tampilan), bukan ngubah data di server

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local REMOTE_NAME = "0726d4b881236fdf95c2683e54a34ed9"
local DEFAULT_VALUE = 600
local total = 0

local lockConn

local function fireClient(signal, ...)
    if firesignal then
        return firesignal(signal, ...)
    end
    if getconnections then
        for _, c in ipairs(getconnections(signal)) do
            c:Fire(...)
        end
        return
    end
    error("executor nggak support firesignal maupun getconnections")
end

local Event = RS:FindFirstChild(REMOTE_NAME, true)

local function getParent()
    local ok, ui = pcall(function()
        return gethui and gethui()
    end)
    if ok and ui then return ui end
    ok, ui = pcall(function()
        return game:GetService("CoreGui")
    end)
    if ok and ui then return ui end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local old = parent:FindFirstChild("CurrencySetter")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "CurrencySetter"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.Parent = parent

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 240, 0, 160)
frame.Position = UDim2.new(0, 20, 0.5, -80)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
frame.BorderSizePixel = 0
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

-- title bar (area drag)
local bar = Instance.new("Frame")
bar.Size = UDim2.new(1, 0, 0, 32)
bar.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
bar.BorderSizePixel = 0
bar.Parent = frame
Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -50, 1, 0)
title.Position = UDim2.new(0, 12, 0, 0)
title.BackgroundTransparency = 1
title.Text = "CURRENCY"
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = bar

local close = Instance.new("TextButton")
close.Size = UDim2.new(0, 28, 0, 24)
close.Position = UDim2.new(1, -34, 0, 4)
close.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.GothamBold
close.TextSize = 13
close.Parent = bar
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)
close.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

local saldoLabel = Instance.new("TextLabel")
saldoLabel.Size = UDim2.new(0, 100, 0, 34)
saldoLabel.Position = UDim2.new(0, 12, 0, 42)
saldoLabel.BackgroundTransparency = 1
saldoLabel.Text = "Saldo saat ini"
saldoLabel.TextXAlignment = Enum.TextXAlignment.Left
saldoLabel.TextColor3 = Color3.fromRGB(160, 160, 170)
saldoLabel.Font = Enum.Font.Gotham
saldoLabel.TextSize = 12
saldoLabel.Parent = frame

local saldoBox = Instance.new("TextBox")
saldoBox.Size = UDim2.new(0, 110, 0, 34)
saldoBox.Position = UDim2.new(0, 118, 0, 42)
saldoBox.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
saldoBox.Text = "0"
saldoBox.PlaceholderText = "saldo"
saldoBox.TextColor3 = Color3.new(1, 1, 1)
saldoBox.Font = Enum.Font.Gotham
saldoBox.TextSize = 15
saldoBox.ClearTextOnFocus = false
saldoBox.Parent = frame
Instance.new("UICorner", saldoBox).CornerRadius = UDim.new(0, 8)

local box = Instance.new("TextBox")
box.Size = UDim2.new(0, 110, 0, 40)
box.Position = UDim2.new(0, 12, 0, 84)
box.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
box.Text = tostring(DEFAULT_VALUE)
box.PlaceholderText = "jumlah"
box.TextColor3 = Color3.new(1, 1, 1)
box.Font = Enum.Font.Gotham
box.TextSize = 16
box.ClearTextOnFocus = false
box.Parent = frame
Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)

local btn = Instance.new("TextButton")
btn.Size = UDim2.new(0, 94, 0, 40)
btn.Position = UDim2.new(0, 134, 0, 84)
btn.BackgroundColor3 = Color3.fromRGB(79, 140, 255)
btn.Text = "MINTA"
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 15
btn.Parent = frame
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -24, 0, 22)
status.Position = UDim2.new(0, 12, 0, 130)
status.BackgroundTransparency = 1
status.Text = "Isi jumlah, tekan MINTA"
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextColor3 = Color3.fromRGB(160, 160, 170)
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.Parent = frame

-- auto-deteksi remote: skip wave 1x, script nangkep remote yang ngirim "Items"
local conns = {}
local function stopDetect()
    for _, c in ipairs(conns) do
        c:Disconnect()
    end
    conns = {}
end

if not Event then
    status.Text = "Remote nggak ada. Skip wave 1x"
    for _, r in ipairs(RS:GetDescendants()) do
        if r:IsA("RemoteEvent") then
            table.insert(conns, r.OnClientEvent:Connect(function(a, b)
                if a == "Items" and type(b) == "table" and b.Currency then
                    Event = r
                    status.Text = "Remote ketemu: " .. r.Name:sub(1, 8) .. "..."
                    stopDetect()
                end
            end))
        end
    end
end

local function getBank()
    local ok, lbl = pcall(function()
        return Players.LocalPlayer.PlayerGui.GameHUD.BottomFrame.MatchInfoBar.Cash.Bank.Bank
    end)
    if ok and lbl and lbl:IsA("TextLabel") then
        return lbl
    end
end

btn.MouseButton1Click:Connect(function()
    local n = tonumber(box.Text)
    if not n then
        status.Text = "Isi angka dulu"
        return
    end
    Event = Event or RS:FindFirstChild(REMOTE_NAME)
    if not Event then
        status.Text = "Remote nggak ketemu, masuk game dulu"
        return
    end
    local ok, err = pcall(function()
        local base = tonumber(saldoBox.Text) or 0
        saldoBox.Text = tostring(base + n)
        total = n
        local lbl = getBank()
        if lbl then
            local target = tostring(base + n)
            lbl.Text = target
            if lockConn then lockConn:Disconnect() end
            lockConn = lbl:GetPropertyChangedSignal("Text"):Connect(function()
                if lbl.Text ~= target then
                    lbl.Text = target
                end
            end)
        end
        fireClient(Event.OnClientEvent, "Items", {
            Currency = {
                Default = total,
            },
        })
    end)
    status.Text = ok and ("Terkirim: Default = " .. total) or ("Gagal: " .. tostring(err))
end)

-- drag (touch & mouse) lewat title bar
local dragging, dragStart, startPos
bar.InputBegan:Connect(function(input)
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

UIS.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        frame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + d.X,
            startPos.Y.Scale, startPos.Y.Offset + d.Y
        )
    end
end)