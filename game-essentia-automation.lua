--[[
    script    : ESSENTIA AUTOMATION
    coded by  : Kayl
    created   : 2026-12-10
    version   : 2.3.2
]]

local DEFAULT_TYCOON = 5
local EXCLUDE = {"^Button_P_Upgrade_Machine_"}
local DROPPER_PATH = {"P_Coindropper_1", "HouseCoinDropper", "Coin Dropper Base"}
local MONEY_PATH = {"HUD", "LeftContainer", "Currencies", "Coins", "Amount"}
local REBIRTH_PATH = {"HUD", "RightContainer", "Rebirth"}
local PROGRESS_PATH = {"Windows", "Rebirth", "Container", "MainFrame", "ProgressBG", "ProgressLabel"}
local CLAIM_PATH = {"Windows", "Rebirth", "Container", "MainFrame", "Claim"}

local TRY_BACKUP = true
local BACKUP_SKIP = 120
local MAX_FAILS = 2
local SKIP_TIME = 30
local MOVE_RADIUS = 4
local MOVE_DELAY = 0.5
local HOTKEY = Enum.KeyCode.F1
local POS_FILE = "EssentiaAutomation_pos.json"
local SETTINGS_FILE = "EssentiaAutomation_settings.json"
local AUTO_START = false
local STUCK_TIME = 20
local REBIRTH_PEEK = false
local REBIRTH_CHECK = 120
local REBIRTH_STALE = 600
local HARVEST_BUTTON_PATH = {"PetGui", "PetsIndexFrame", "Container", "MainFrame", "SideButtons", "ToggleHarvestButton"}
local HARVEST_EVENT_PATH = {"RemoteEvents", "ToggleHarvestEvent"}
local REPLANT_DELAY = 180
local HOTBAR_PATH = {"Custom Inventory", "hotBar"}
local SEED_SLOTS = {3, 4, 5, 6}
local SEED_KEYS = {[3] = Enum.KeyCode.Three, [4] = Enum.KeyCode.Four, [5] = Enum.KeyCode.Five, [6] = Enum.KeyCode.Six}
local PLANT_INTERVAL = 15
local PLANT_WAIT = 0.35
local ANTI_AFK = true
local ANTI_AFK_INTERVAL = 55

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local vimOk, VIM = pcall(function() return game:GetService("VirtualInputManager") end)
local vuOk, VU = pcall(function() return game:GetService("VirtualUser") end)

local env = (getgenv and getgenv()) or _G
if env.KaylAutoTycoonStop then pcall(env.KaylAutoTycoonStop) end

local META = {title = "ESSENTIA AUTOMATION", version = "v2.3.2", author = "Kayl", guiName = "KaylAutoTycoon"}

local rgb = Color3.fromRGB
local C = {
    bg = rgb(14, 14, 16), panel = rgb(22, 22, 25), pill = rgb(44, 44, 50),
    pillHover = rgb(60, 60, 68), stroke = rgb(50, 50, 57), strokeHover = rgb(100, 100, 110),
    text = rgb(236, 236, 240), muted = rgb(140, 140, 150), white = rgb(240, 240, 244),
    whiteHover = rgb(255, 255, 255), dark = rgb(16, 16, 18), stop = rgb(64, 64, 70),
    stopHover = rgb(80, 80, 88), ok = rgb(74, 222, 128), black = rgb(0, 0, 0),
}

local alive, running = true, false
local runId = 0
local tycoonNum = DEFAULT_TYCOON
local rebirthOn = true
local fails, skipUntil = {}, {}
local nextMove, moveIndex = nil, 0
local nextRebirthTry, nextRebirthCheck = 0, 0
local connections = {}
local screenGui
local lastTick = 0
local plantOn = true
local plantQueue, plantTotal, plantHits, nextPlantRound = {}, 0, 0, 0
local shownPrompts = {}
local seedTool, noSeed = nil, false
local usedSlot = nil
local petFarmOn, harvestSent, harvestBusy = true, false, false
local planted = {}
local seenPlots, urgent = {}, 0

local function saveSettings()
    if not writefile then return end
    pcall(function()
        writefile(SETTINGS_FILE, HttpService:JSONEncode({rebirthOn = rebirthOn, petFarmOn = petFarmOn}))
    end)
end

local function loadSettings()
    if not (readfile and isfile) then return end
    local ok, data = pcall(function()
        if not isfile(SETTINGS_FILE) then return nil end
        return HttpService:JSONDecode(readfile(SETTINGS_FILE))
    end)
    if not ok or type(data) ~= "table" then return end
    if type(data.rebirthOn) == "boolean" then rebirthOn = data.rebirthOn end
    if type(data.petFarmOn) == "boolean" then petFarmOn = data.petFarmOn end
end

loadSettings()

local function find(root, path)
    local node = root
    for _, name in ipairs(path) do
        if not node then return nil end
        node = node:FindFirstChild(name)
    end
    return node
end

local MULT = {[""] = 1, K = 1e3, M = 1e6, B = 1e9, T = 1e12, QA = 1e15, QI = 1e18}

local function parseNumber(text)
    if not text then return nil end
    if text:find("R%$") or text:find(utf8.char(0xE002)) then return nil end
    local s = (text:upper():gsub("[,%s%$]", ""))
    if s:find("FREE") then return 0 end
    local num, suffix = s:match("([%d%.]+)(%a*)")
    if not num or not tonumber(num) or not MULT[suffix] then return nil end
    return tonumber(num) * MULT[suffix]
end

local function short(n)
    if n >= 1e9 then return string.format("%.1fB", n / 1e9) end
    if n >= 1e6 then return string.format("%.1fM", n / 1e6) end
    if n >= 1e3 then return string.format("%.1fK", n / 1e3) end
    return tostring(math.floor(n))
end

local function readMoney()
    local label = find(playerGui, MONEY_PATH)
    return label and parseNumber(label.Text)
end

local function readProgress()
    local label = find(playerGui, PROGRESS_PATH)
    return label and tonumber(label.Text:match("([%d%.]+)%%"))
end

local function getTycoon()
    return workspace:FindFirstChild("Tycoon" .. tycoonNum)
end

local function isExcluded(name)
    for _, pattern in ipairs(EXCLUDE) do
        if name:find(pattern) then return true end
    end
    return false
end

local function isRobux(model)
    for _, obj in ipairs(model:GetDescendants()) do
        if obj:IsA("TextLabel") then
            local text = obj.Text
            if text:find("R%$") or text:find(utf8.char(0xE002)) or text:lower():find("robux") then return true end
        end
    end
    return false
end

local function readPad(model)
    if not model.Name:find("^Button_") then return nil end
    if isExcluded(model.Name) then return nil, "Robux (dikecualikan)" end
    local pad = model:FindFirstChild("Pad")
    if not (pad and pad:IsA("BasePart")) then return nil, "tidak ada Pad" end
    if isRobux(model) then return nil, "harga Robux" end

    local label = find(model, {"TitleGui", "Cost", "Amount"}) or model:FindFirstChild("Amount", true)
    local price = label and label:IsA("TextLabel") and parseNumber(label.Text) or nil
    local gui = model:FindFirstChild("TitleGui")
    local hidden = pad.Transparency >= 1 or (gui ~= nil and gui:IsA("LayerCollector") and not gui.Enabled)

    return {
        model = model, pad = pad,
        price = price or 0, known = price ~= nil,
        backup = hidden or price == nil,
    }
end

local function cheapestPad()
    local tycoon = getTycoon()
    if not tycoon then return nil end
    local money = readMoney() or 0
    local best, backup, count, waiting = nil, nil, 0, false
    for _, model in ipairs(tycoon:GetChildren()) do
        if (skipUntil[model] or 0) <= os.clock() then
            local info = readPad(model)
            if info and not info.backup then
                count = count + 1
                if not best or info.price < best.price then best = info end
            elseif info and TRY_BACKUP then
                if money >= info.price then
                    if not backup or info.price < backup.price then backup = info end
                else
                    waiting = true
                end
            end
        end
    end
    return best or backup, count, waiting
end

local function readHarvest()
    local btn = find(playerGui, HARVEST_BUTTON_PATH)
    if not btn then return nil end
    local list = btn:GetDescendants()
    table.insert(list, 1, btn)
    for _, obj in ipairs(list) do
        if obj:IsA("TextLabel") or obj:IsA("TextButton") then
            local state = obj.Text:gsub("<.->", ""):lower():match("harvest%s*:%s*(%a+)")
            if state == "on" or state == "off" then return state end
        end
    end
    return nil
end

local function waitHarvest(want)
    for _ = 1, 10 do
        task.wait(0.1)
        if (readHarvest() == "on") == want then return true end
    end
    return false
end

local function switchHarvest(want)
    local btn = find(playerGui, HARVEST_BUTTON_PATH)
    if btn and getconnections then
        for _, signalName in ipairs({"Activated", "MouseButton1Click", "MouseButton1Down"}) do
            local ok, list = pcall(function() return getconnections(btn[signalName]) end)
            if ok and list and #list > 0 then
                print("[AutoTycoon] harvest: jalankan " .. signalName .. " (" .. #list .. ")")
                for _, conn in ipairs(list) do
                    task.spawn(function() pcall(function() conn:Fire() end) end)
                end
                if waitHarvest(want) then return true end
            end
        end
    end
    local event = find(game:GetService("ReplicatedStorage"), HARVEST_EVENT_PATH)
    if not event then
        warn("[AutoTycoon] ToggleHarvestEvent tidak ketemu")
        return false
    end
    print("[AutoTycoon] harvest: FireServer")
    event:FireServer()
    return waitHarvest(want)
end

local function setHarvest(want, manual)
    if harvestBusy then return end
    if manual then harvestSent = false end
    local state = readHarvest()
    if not state then
        warn("[AutoTycoon] tombol harvest tidak terbaca")
        return
    end
    if (state == "on") == want or harvestSent then return end
    harvestBusy = true
    local ok, done = pcall(switchHarvest, want)
    harvestBusy = false
    harvestSent = not (ok and done)
    if harvestSent then warn("[AutoTycoon] harvest: tombol game masih " .. tostring(readHarvest())) end
end

local function seedSlot()
    local bar = find(playerGui, HOTBAR_PATH)
    if not bar then return nil end
    for _, number in ipairs(SEED_SLOTS) do
        local btn = bar:FindFirstChild(tostring(number))
        if btn and btn:IsA("GuiButton") and btn.Visible then return number, btn end
    end
    return nil
end

local function getRoot()
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil end
    return char:FindFirstChild("HumanoidRootPart"), char
end

local function above(part)
    return part.Position + Vector3.new(0, part.Size.Y / 2 + 3, 0)
end

local function teleport(part)
    local hrp, char = getRoot()
    if not hrp then return end
    char:PivotTo(CFrame.new(above(part)))
    hrp.AssemblyLinearVelocity = Vector3.zero
end

local LIMBS = {"HumanoidRootPart", "LeftFoot", "RightFoot", "Left Leg", "Right Leg"}

local function touch(part)
    local hrp, char = getRoot()
    if not hrp or not firetouchinterest then return end
    local function fire(state)
        for _, name in ipairs(LIMBS) do
            local limb = char:FindFirstChild(name)
            if limb then pcall(firetouchinterest, limb, part, state) end
        end
    end
    fire(0)
    task.wait()
    fire(1)
end

local function clickButton(btn, safe)
    if not btn then return false end
    if getconnections then
        local signals = safe and {"Activated", "MouseButton1Click"} or {"Activated", "MouseButton1Click", "MouseButton1Down"}
        for _, signalName in ipairs(signals) do
            local ok, list = pcall(function() return getconnections(btn[signalName]) end)
            if ok and list and #list > 0 then
                for _, conn in ipairs(list) do
                    task.spawn(function() pcall(function() conn:Fire() end) end)
                end
                return true
            end
        end
    end
    if safe then return false end
    if not vimOk then return false end
    local pos = btn.AbsolutePosition + btn.AbsoluteSize / 2
    local screen = btn:FindFirstAncestorOfClass("ScreenGui")
    if screen and not screen.IgnoreGuiInset then pos = pos + (GuiService:GetGuiInset()) end
    screenGui.Enabled = false
    task.wait()
    pcall(function()
        VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
        task.wait(0.05)
        VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
    end)
    task.wait()
    screenGui.Enabled = true
    return true
end

local function isShown(obj)
    while obj and obj ~= playerGui do
        if obj:IsA("GuiObject") and not obj.Visible then return false end
        if obj:IsA("ScreenGui") and not obj.Enabled then return false end
        obj = obj.Parent
    end
    return obj ~= nil
end

local function mk(class, props, parent)
    local obj = Instance.new(class)
    for key, value in pairs(props) do obj[key] = value end
    obj.Parent = parent
    return obj
end

local function corner(obj, r) return mk("UICorner", {CornerRadius = UDim.new(0, r)}, obj) end

local function stroke(obj, color, thickness)
    return mk("UIStroke", {
        Color = color or C.stroke, Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, obj)
end

local function tw(obj, t, props, style, dir)
    local tween = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    tween:Play()
    return tween
end

local function hover(obj, enter, leave)
    obj.MouseEnter:Connect(enter)
    obj.MouseLeave:Connect(leave)
end

local function textProps(text, size, color, font)
    return {Text = text, TextSize = size, TextColor3 = color, Font = font or Enum.Font.Gotham, BackgroundTransparency = 1}
end

local function label(parent, text, size, color, font, props)
    local base = textProps(text, size, color, font)
    for k, v in pairs(props or {}) do base[k] = v end
    return mk("TextLabel", base, parent)
end

local function button(parent, text, size, color, props)
    local base = textProps(text, size, color, Enum.Font.GothamBold)
    base.AutoButtonColor = false
    base.BorderSizePixel = 0
    for k, v in pairs(props or {}) do base[k] = v end
    return mk("TextButton", base, parent)
end

screenGui = mk("ScreenGui", {
    Name = META.guiName, ResetOnSpawn = false, DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, nil)

local parented = pcall(function() screenGui.Parent = gethui() end)
if not parented then parented = pcall(function() screenGui.Parent = game:GetService("CoreGui") end) end
if not parented then screenGui.Parent = playerGui end

local PANEL_WIDTH = 220

local root = mk("CanvasGroup", {
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 32),
    Size = UDim2.fromOffset(PANEL_WIDTH, 0), AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundColor3 = C.bg, BorderSizePixel = 0, GroupTransparency = 1, Visible = false,
}, screenGui)
corner(root, 10)
local rootStroke = stroke(root)
mk("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, root)
mk("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, root)

local header = mk("Frame", {Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Active = true, LayoutOrder = 1}, root)
label(header, META.version, 10, C.muted, Enum.Font.GothamMedium, {Size = UDim2.new(1, -34, 1, 0), TextXAlignment = Enum.TextXAlignment.Left})

local function headBtn(text, offset)
    local btn = button(header, text, 12, C.muted, {Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, offset, 0, 0)})
    hover(btn, function() btn.TextColor3 = C.text end, function() btn.TextColor3 = C.muted end)
    return btn
end
local minBtn = headBtn("-", -34)
local closeBtn = headBtn("x", -16)

local body = mk("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2}, root)
mk("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, body)

local statusBox = mk("Frame", {Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = C.panel, BorderSizePixel = 0, LayoutOrder = 1}, body)
corner(statusBox, 6)
stroke(statusBox)
local statusDot = mk("Frame", {Size = UDim2.fromOffset(6, 6), Position = UDim2.new(0, 8, 0.5, -3), BackgroundColor3 = C.muted, BorderSizePixel = 0}, statusBox)
corner(statusDot, 3)
local statusLbl = label(statusBox, "Idle", 10, C.text, nil, {
    Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -24, 1, 0),
    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
})
local function setStatus(text) statusLbl.Text = text end

local mainBtn = button(body, "START [F1]", 11, C.dark, {Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = C.white, BackgroundTransparency = 0, LayoutOrder = 2})
corner(mainBtn, 6)

local grid = mk("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 3}, body)
mk("UIGridLayout", {
    CellSize = UDim2.new(0.5, -3, 0, 41), CellPadding = UDim2.fromOffset(6, 0),
    SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Horizontal,
}, grid)

local function field(title, order, clickable)
    local holder = mk("Frame", {Size = UDim2.new(1, 0, 0, 41), BackgroundTransparency = 1, LayoutOrder = order}, grid)
    local props = {Position = UDim2.fromOffset(0, 7), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}
    local box
    if clickable then
        box = button(holder, "", 10, C.text, props)
    else
        box = mk("Frame", props, holder)
    end
    corner(box, 6)
    local boxStroke = stroke(box)
    local title_ = label(holder, title, 10, C.muted, Enum.Font.GothamMedium, {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0),
        Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 0, BackgroundColor3 = C.bg, BorderSizePixel = 0, ZIndex = 3,
    })
    mk("UIPadding", {PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5)}, title_)
    return box, boxStroke
end

local function toggleField(title, order)
    local box, boxStroke = field(title, order, true)
    local pill = label(box, "OFF", 10, C.muted, Enum.Font.GothamBold, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 3),
        Size = UDim2.new(1, -12, 0, 20), BackgroundTransparency = 0, BackgroundColor3 = C.pill,
    })
    corner(pill, 5)
    hover(box, function()
        boxStroke.Color = C.strokeHover
        pill.BackgroundColor3 = C.pillHover
    end, function()
        boxStroke.Color = C.stroke
        pill.BackgroundColor3 = C.pill
    end)
    return box, pill
end

local detectBox, detectVal = toggleField("Tycoon", 1)
detectVal.Text, detectVal.TextColor3 = "Check", C.text
local autoBox, autoVal = toggleField("Auto Rebirth", 2)
local plantBox, plantVal = toggleField("Auto Plant", 3)
local petBox, petVal = toggleField("Pet Farm", 4)

local mainHover = false
local function paintMain()
    mainBtn.Text = running and "STOP [F1]" or "START [F1]"
    mainBtn.TextColor3 = running and C.text or C.dark
    if running then
        mainBtn.BackgroundColor3 = mainHover and C.stopHover or C.stop
    else
        mainBtn.BackgroundColor3 = mainHover and C.whiteHover or C.white
    end
    statusDot.BackgroundColor3 = running and C.ok or C.muted
end

local function paintAuto()
    if rebirthOn then
        local p = readProgress()
        autoVal.Text = p and ("ON  " .. p .. "%") or "ON"
        autoVal.TextColor3 = C.ok
    else
        autoVal.Text, autoVal.TextColor3 = "OFF", C.muted
    end
end

local function paintPet()
    local state = readHarvest()
    petVal.Text = state and state:upper() or "--"
    petVal.TextColor3 = state == "on" and C.ok or C.muted
end

local function paintPlant()
    if plantOn then
        local slot = seedSlot()
        plantVal.Text, plantVal.TextColor3 = slot and ("Slot " .. slot) or "--", C.ok
    else
        plantVal.Text, plantVal.TextColor3 = "OFF", C.muted
    end
end

local function isMe(value)
    return value == player or value == player.Name or value == player.UserId
        or value == tostring(player.UserId) or value == player.DisplayName
end

local function ownedByValue(model)
    for key, value in pairs(model:GetAttributes()) do
        if key:lower():find("owner") and isMe(value) then return true end
    end
    for _, obj in ipairs(model:GetDescendants()) do
        if obj:IsA("ValueBase") and obj.Name:lower():find("owner") and isMe(obj.Value) then return true end
        for key, value in pairs(obj:GetAttributes()) do
            if key:lower():find("owner") and isMe(value) then return true end
        end
    end
    return false
end

local function ownedByText(model)
    for _, obj in ipairs(model:GetDescendants()) do
        if obj:IsA("TextLabel") and (obj.Text:find(player.Name, 1, true) or obj.Text:find(player.DisplayName, 1, true)) then
            return true
        end
    end
    return false
end

local function findMyTycoon()
    local list = {}
    for _, child in ipairs(workspace:GetChildren()) do
        local num = tonumber(child.Name:match("^Tycoon(%d+)$"))
        if num then table.insert(list, {num = num, model = child}) end
    end
    for _, t in ipairs(list) do
        if ownedByValue(t.model) then return t.num, "owner" end
    end
    for _, t in ipairs(list) do
        if ownedByText(t.model) then return t.num, "name" end
    end
    local hrp = getRoot()
    if not hrp then return nil end
    local bestNum, bestDist = nil, math.huge
    for _, t in ipairs(list) do
        for _, obj in ipairs(t.model:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Name == "Pad" then
                local dist = (obj.Position - hrp.Position).Magnitude
                if dist < bestDist then bestNum, bestDist = t.num, dist end
            end
        end
    end
    return bestNum, "nearest"
end

local function notify(title, text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {Title = title, Text = text, Duration = 7})
    end)
end

local function detectTycoon()
    local num, method = findMyTycoon()
    if not num then
        detectVal.Text, detectVal.TextColor3 = "--", C.muted
        notify("Tycoon not found", "Stand inside your tycoon, then check again")
        return
    end
    tycoonNum = num
    fails, skipUntil = {}, {}
    nextMove = nil
    plantQueue, nextPlantRound, seenPlots, urgent = {}, 0, {}, 0
    detectVal.Text, detectVal.TextColor3 = "No. " .. num, C.ok

    local info, count = cheapestPad()
    local money = readMoney()
    local progress = readProgress()
    local nextText = info and (info.model.Name:gsub("^Button_", "") .. " (" .. short(info.price) .. ")") or "-"
    notify("Tycoon " .. num .. " (by " .. method .. ")",
        "Money " .. (money and short(money) or "--") .. " | Pads " .. (count or 0)
        .. " | Rebirth " .. (progress and (progress .. "%") or "--") .. "\nNext: " .. nextText)

    print("[AutoTycoon] daftar pad Tycoon" .. num)
    for _, model in ipairs(getTycoon():GetChildren()) do
        if model.Name:find("^Button_") then
            local pad, reason = readPad(model)
            local status = reason
            if pad then
                status = (pad.known and short(pad.price) or "tanpa harga") .. (pad.backup and " (cadangan)" or "")
            end
            print("  " .. model.Name .. " -> " .. tostring(status))
        end
    end
end

local function padBought(info, moneyBefore)
    if not info.model.Parent or not info.pad.Parent then return true end
    local now = readPad(info.model)
    if not now then return true end
    if info.known and now.price ~= info.price then return true end
    if now.backup and not info.backup then return true end
    local money = readMoney()
    if not money then return false end
    local spent = moneyBefore - money
    if info.known then return info.price > 0 and spent >= info.price * 0.5 end
    return spent > 0
end

local function touchParts(info)
    local parts = {info.pad}
    for _, obj in ipairs(info.model:GetDescendants()) do
        if obj:IsA("TouchTransmitter") and obj.Parent ~= info.pad then
            table.insert(parts, obj.Parent)
        end
    end
    return parts
end

local function standHeight(hrp, hum)
    if hum.RigType == Enum.HumanoidRigType.R15 then return hum.HipHeight + hrp.Size.Y / 2 end
    return 3
end

local APPROACH = {
    Vector3.new(0, 0, 0),
    Vector3.new(1, 0, 0), Vector3.new(0, 0, 1),
    Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1),
}

local function buy(info, money, id)
    nextMove = nil
    setStatus(info.known and ("Buying [" .. short(info.price) .. "]") or "Trying pad")

    for _, dir in ipairs(APPROACH) do
        if runId ~= id then return end
        local hrp, char = getRoot()
        if not hrp then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        local center = info.pad.Position + Vector3.new(0, info.pad.Size.Y / 2 + standHeight(hrp, hum), 0)
        local drop = dir.Magnitude == 0

        char:PivotTo(CFrame.new(drop and (center + Vector3.new(0, 2.5, 0)) or (center + dir * 4)))
        hrp.AssemblyLinearVelocity = Vector3.zero
        task.wait(0.15)
        if drop then hum.Jump = true else hum:MoveTo(center - dir * 2) end

        local started = os.clock()
        repeat
            for _, part in ipairs(touchParts(info)) do touch(part) end
            if padBought(info, money) then
                fails[info.model] = nil
                return
            end
            task.wait(0.1)
        until os.clock() - started >= 0.7 or runId ~= id
    end

    if runId ~= id then return end
    warn("[AutoTycoon] gagal beli " .. info.model.Name .. " | harga " .. short(info.price) .. " | uang " .. short(money))
    fails[info.model] = (fails[info.model] or 0) + 1
    if info.backup or fails[info.model] >= MAX_FAILS then
        fails[info.model] = nil
        skipUntil[info.model] = os.clock() + (info.backup and BACKUP_SKIP or SKIP_TIME)
    end
end

local OFFSETS = {Vector3.new(1, 0, 0), Vector3.new(0, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 0)}

local function farm(statusText)
    setStatus(statusText)
    local tycoon = getTycoon()
    local base = tycoon and find(tycoon, DROPPER_PATH)
    if not base then setStatus("Error: dropper") return end
    local hrp, char = getRoot()
    if not hrp then return end

    local target = above(base)
    if not nextMove or (hrp.Position - target).Magnitude > MOVE_RADIUS + 6 then
        teleport(base)
        nextMove = os.clock() + 0.3
    end
    if os.clock() >= nextMove then
        moveIndex = moveIndex % #OFFSETS + 1
        char:FindFirstChildOfClass("Humanoid"):MoveTo(target + OFFSETS[moveIndex] * MOVE_RADIUS)
        nextMove = os.clock() + MOVE_DELAY
    end
    touch(base)

    for _, obj in ipairs(base.Parent:GetDescendants()) do
        if obj:IsA("ProximityPrompt") and fireproximityprompt then
            pcall(fireproximityprompt, obj)
        elseif obj:IsA("ClickDetector") and fireclickdetector then
            pcall(fireclickdetector, obj)
        end
    end
end

local function plotOwned(tycoon, plot)
    local btn = tycoon:FindFirstChild("Button_" .. plot.Name)
    if not btn then return true end
    local info = readPad(btn)
    return not info or info.backup
end

local function plotCells(plot)
    local cells = {}
    local grid = find(plot, {"ConveyField", "GridOverlay"})
    if not grid then return cells end
    for _, cell in ipairs(grid:GetChildren()) do
        if cell.Name == "GridCell" and cell:IsA("BasePart") then
            table.insert(cells, {plot = plot, cell = cell})
        end
    end
    table.sort(cells, function(a, b)
        local pa, pb = a.cell.Position, b.cell.Position
        if math.abs(pa.X - pb.X) > 1 then return pa.X < pb.X end
        return pa.Z < pb.Z
    end)
    return cells
end

local function ownedPlots()
    local plots, tycoon = {}, getTycoon()
    if not tycoon then return plots end
    for _, plot in ipairs(tycoon:GetChildren()) do
        if plot.Name:find("^P_Plot_%d+$") and plotOwned(tycoon, plot) then
            table.insert(plots, plot)
        end
    end
    table.sort(plots, function(a, b) return a.Name < b.Name end)
    return plots
end

local function occupied(cell)
    local ignore = {cell.Parent}
    if player.Character then table.insert(ignore, player.Character) end
    local params = OverlapParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignore
    local center = cell.Position + Vector3.new(0, cell.Size.Y / 2 + 2.2, 0)
    for _, part in ipairs(workspace:GetPartBoundsInBox(CFrame.new(center), Vector3.new(3, 4, 3), params)) do
        local model = part:FindFirstAncestorOfClass("Model")
        local alive_ = model and model:FindFirstChildOfClass("Humanoid")
        if part.Transparency < 1 and math.max(part.Size.X, part.Size.Z) <= 8 and not alive_ then return true end
    end
    return false
end

local function needsPlant(cell)
    if not cell.Parent then return false end
    local memory = planted[cell]
    if occupied(cell) then
        if memory then memory.seen = true end
        return false
    end
    if not memory then return true end
    if memory.seen then
        planted[cell] = nil
        return true
    end
    return os.clock() - memory.time >= REPLANT_DELAY
end

local function emptyCells(plot)
    local cells = {}
    for _, item in ipairs(plotCells(plot)) do
        if needsPlant(item.cell) then table.insert(cells, item) end
    end
    return cells
end

local function scanNewPlots()
    for _, plot in ipairs(ownedPlots()) do
        local cells = not seenPlots[plot] and #plotCells(plot) > 0 and emptyCells(plot)
        if cells then
            seenPlots[plot] = true
            if #plantQueue == 0 then plantTotal, plantHits = 0, 0 end
            for i, item in ipairs(cells) do table.insert(plantQueue, urgent + i, item) end
            urgent = urgent + #cells
            plantTotal = plantTotal + #cells
        end
    end
end

local function promptPosition(prompt)
    local parent = prompt.Parent
    if not parent then return nil end
    if parent:IsA("Attachment") then return parent.WorldPosition end
    if parent:IsA("BasePart") then return parent.Position end
    if parent:IsA("Model") then return parent:GetPivot().Position end
    return nil
end

local function isPlantPrompt(prompt)
    local text = (prompt.ActionText .. " " .. prompt.ObjectText .. " " .. prompt.Name):lower()
    if text:find("plant") or text:find("tanam") or text:find("seed") then return true end
    local tycoon = getTycoon()
    if not tycoon then return false end
    for _, plot in ipairs(tycoon:GetChildren()) do
        if plot.Name:find("^P_Plot_%d+$") and prompt:IsDescendantOf(plot) then return true end
    end
    return false
end

local function instantPrompt(prompt)
    pcall(function()
        prompt.HoldDuration = 0
        prompt.RequiresLineOfSight = false
    end)
end

local function findPlantPrompt(plot, cell)
    local best, bestDist = nil, 8
    local function consider(prompt)
        local pos = prompt.Enabled and promptPosition(prompt)
        if not pos then return end
        local dist = Vector3.new(pos.X - cell.Position.X, 0, pos.Z - cell.Position.Z).Magnitude
        if dist < bestDist then best, bestDist = prompt, dist end
    end
    for _, obj in ipairs(plot:GetDescendants()) do
        if obj:IsA("ProximityPrompt") then consider(obj) end
    end
    if best then return best end
    for prompt in pairs(shownPrompts) do
        if prompt.Parent and isPlantPrompt(prompt) then return prompt end
    end
    return nil
end

local function firePrompt(prompt)
    instantPrompt(prompt)
    if fireproximityprompt then
        pcall(fireproximityprompt, prompt)
    else
        pcall(function()
            prompt:InputHoldBegin()
            task.wait(0.05)
            prompt:InputHoldEnd()
        end)
    end
end

local function pressKey(key)
    if UserInputService:GetFocusedTextBox() then return end
    pcall(function()
        if vimOk then
            VIM:SendKeyEvent(true, key, false, game)
            task.wait(0.05)
            VIM:SendKeyEvent(false, key, false, game)
        elseif keypress then
            keypress(key.Value)
            task.wait(0.05)
            keyrelease(key.Value)
        end
    end)
end

local function equipSeed(hum, char)
    local slot, btn = seedSlot()
    if not slot then return nil end
    local held = char:FindFirstChildOfClass("Tool")
    if held and held == seedTool and slot == usedSlot then return held end
    if held then
        hum:UnequipTools()
        task.wait(0.15)
    end
    for attempt = 1, 4 do
        if attempt % 2 == 1 then pressKey(SEED_KEYS[slot]) else clickButton(btn, true) end
        task.wait(0.3)
        local tool = char:FindFirstChildOfClass("Tool")
        if tool then
            seedTool, usedSlot = tool, slot
            return tool
        end
    end
    warn("[AutoTycoon] slot " .. slot .. " sudah ditekan, tapi tidak ada Tool di karakter")
    return nil
end

local function plantStep()
    local hrp, char = getRoot()
    if not hrp then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")

    if #plantQueue == 0 then
        if os.clock() < nextPlantRound then return false end
        for _, plot in ipairs(ownedPlots()) do
            for _, cell in ipairs(emptyCells(plot)) do table.insert(plantQueue, cell) end
        end
        plantTotal, plantHits = #plantQueue, 0
        if plantTotal == 0 then
            nextPlantRound = os.clock() + PLANT_INTERVAL
            return false
        end
    end

    noSeed = equipSeed(hum, char) == nil
    if noSeed then
        plantQueue, urgent = {}, 0
        nextPlantRound = os.clock() + PLANT_INTERVAL
        return false
    end

    local item = table.remove(plantQueue, 1)
    if urgent > 0 then urgent = urgent - 1 end
    if not needsPlant(item.cell) then
        if #plantQueue == 0 then
            nextPlantRound = os.clock() + PLANT_INTERVAL
            hum:UnequipTools()
        end
        return true
    end
    setStatus("Plant [" .. (plantTotal - #plantQueue) .. "/" .. plantTotal .. "]")
    nextMove = nil

    if item.cell.Parent then
        local up = item.cell.Size.Y / 2 + standHeight(hrp, hum)
        char:PivotTo(CFrame.new(item.cell.Position + Vector3.new(0, up, 0)))
        hrp.AssemblyLinearVelocity = Vector3.zero
        task.wait(PLANT_WAIT)
        local prompt = findPlantPrompt(item.plot, item.cell)
        if prompt then
            plantHits = plantHits + 1
            firePrompt(prompt)
            task.wait(0.5)
        end
        planted[item.cell] = {time = os.clock(), seen = occupied(item.cell)}
    end

    if #plantQueue == 0 then
        nextPlantRound = os.clock() + PLANT_INTERVAL
        hum:UnequipTools()
        if plantHits == 0 then warn("[AutoTycoon] prompt tanam tidak ketemu di semua petak") end
    end
    return true
end

local function doRebirth()
    task.wait(1)
    if (readProgress() or 0) < 100 then return end
    setStatus("Rebirth")
    nextMove = nil
    local claim = find(playerGui, CLAIM_PATH)
    local btn = find(playerGui, REBIRTH_PATH)
    local opened = false
    if claim and not isShown(claim) then
        print("[AutoTycoon] buka rebirth, progress terbaca " .. tostring(readProgress()))
        clickButton(btn)
        opened = true
        task.wait(1.2)
    end
    if (readProgress() or 0) < 100 then
        if opened then clickButton(btn) end
        nextRebirthTry = os.clock() + 60
        return
    end
    clickButton(claim)
    task.wait(3)
    fails, skipUntil = {}, {}
    plantQueue, nextPlantRound, seenPlots, urgent = {}, 0, {}, 0
    nextRebirthTry = os.clock() + 60
    planted, harvestSent = {}, false
    task.delay(3, function()
        if alive and running and petFarmOn then setHarvest(true) end
    end)
end

local lastProgress, lastProgressAt = nil, os.clock()

local function trackProgress()
    local p = readProgress()
    if p ~= lastProgress then lastProgress, lastProgressAt = p, os.clock() end
end

local function needPeek()
    if not REBIRTH_PEEK then return false end
    trackProgress()
    if lastProgress == nil then return true end
    return os.clock() - lastProgressAt >= REBIRTH_STALE
end

local function peekRebirth()
    nextRebirthCheck = os.clock() + REBIRTH_CHECK
    lastProgressAt = os.clock()
    local claim = find(playerGui, CLAIM_PATH)
    if claim and isShown(claim) then return end
    local btn = find(playerGui, REBIRTH_PATH)
    clickButton(btn)
    task.wait(0.8)
    if (readProgress() or 0) < 100 then clickButton(btn) end
end

local function step(id)
    if not getTycoon() then setStatus("Error: tycoon") return end
    if not getRoot() then setStatus("Respawning") return end

    if rebirthOn and (readProgress() or 0) >= 100 and os.clock() >= nextRebirthTry then
        doRebirth()
        return
    end

    local money = readMoney()
    if not money then setStatus("Error: money") return end

    if plantOn then
        scanNewPlots()
        if urgent > 0 and plantStep() then return end
    end

    local info, _, waiting = cheapestPad()
    if info and money >= info.price then
        buy(info, money, id)
    elseif plantOn and plantStep() then
        return
    elseif info then
        farm("Wait [" .. short(money) .. "/" .. short(info.price) .. "]")
    else
        if rebirthOn and os.clock() >= nextRebirthCheck and needPeek() then peekRebirth() end
        farm(waiting and "Ngumpulin duit" or "No pads")
    end
end

local function startLoop()
    runId = runId + 1
    nextMove = nil
    lastTick = os.clock()
    local id = runId
    task.spawn(function()
        while alive and running and runId == id do
            lastTick = os.clock()
            local ok, err = pcall(step, id)
            if not ok then
                setStatus("Error: script")
                warn("[AutoTycoon] " .. tostring(err))
                task.wait(1)
            end
            task.wait(0.3)
        end
    end)
end

local function setRunning(state)
    running = state
    paintMain()
    if state then
        startLoop()
        if petFarmOn then task.spawn(setHarvest, true) end
    else
        runId = runId + 1
        nextMove = nil
        setStatus("Idle")
    end
end

local function stopScript()
    alive, running = false, false
    runId = runId + 1
    for _, conn in ipairs(connections) do conn:Disconnect() end
    screenGui:Destroy()
end
env.KaylAutoTycoonStop = stopScript

mainBtn.MouseButton1Click:Connect(function() setRunning(not running) end)
hover(mainBtn, function() mainHover = true paintMain() end, function() mainHover = false paintMain() end)
closeBtn.MouseButton1Click:Connect(stopScript)
minBtn.MouseButton1Click:Connect(function() body.Visible = not body.Visible end)
autoBox.MouseButton1Click:Connect(function()
    rebirthOn = not rebirthOn
    saveSettings()
    paintAuto()
end)
detectBox.MouseButton1Click:Connect(detectTycoon)
plantBox.MouseButton1Click:Connect(function()
    plantOn = not plantOn
    plantQueue, nextPlantRound, seenPlots, urgent = {}, 0, {}, 0
    noSeed = false
    paintPlant()
end)
petBox.MouseButton1Click:Connect(function()
    petFarmOn = readHarvest() ~= "on"
    setHarvest(petFarmOn, true)
    saveSettings()
    paintPet()
end)
local PromptService = game:GetService("ProximityPromptService")
table.insert(connections, PromptService.PromptShown:Connect(function(prompt)
    shownPrompts[prompt] = true
    if plantOn and isPlantPrompt(prompt) then instantPrompt(prompt) end
end))
table.insert(connections, PromptService.PromptHidden:Connect(function(prompt) shownPrompts[prompt] = nil end))
table.insert(connections, UserInputService.InputBegan:Connect(function(input)
    if input.KeyCode == HOTKEY and not UserInputService:GetFocusedTextBox() then
        setRunning(not running)
    end
end))

local function pingAfk()
    if not (vuOk and VU) then return end
    pcall(function()
        VU:CaptureController()
        VU:ClickButton2(Vector2.new(0, 0))
    end)
end

if ANTI_AFK then
    table.insert(connections, player.Idled:Connect(pingAfk))
    task.spawn(function()
        while alive do
            task.wait(ANTI_AFK_INTERVAL)
            if alive then pingAfk() end
        end
    end)
end

local function savePosition()
    if not writefile then return end
    local pos = root.Position
    pcall(function()
        writefile(POS_FILE, HttpService:JSONEncode({pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset}))
    end)
end

local function loadPosition()
    if not (readfile and isfile) then return nil end
    local ok, data = pcall(function()
        if not isfile(POS_FILE) then return nil end
        return HttpService:JSONDecode(readfile(POS_FILE))
    end)
    if not ok or type(data) ~= "table" or #data ~= 4 then return nil end
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local x = math.clamp(data[1] * vp.X + data[2], PANEL_WIDTH + 8, vp.X)
    local y = math.clamp(data[3] * vp.Y + data[4], 0, math.max(vp.Y - 60, 0))
    return UDim2.fromOffset(x, y)
end

local dragging, dragStart, startPos = false, nil, nil
local function isPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
header.InputBegan:Connect(function(input)
    if isPress(input) then dragging, dragStart, startPos = true, input.Position, root.Position end
end)
table.insert(connections, UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        root.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end))
table.insert(connections, UserInputService.InputEnded:Connect(function(input)
    if isPress(input) then
        if dragging then savePosition() end
        dragging = false
    end
end))

local function intro()
    local holder = mk("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, screenGui)
    local function introText(text, size, y)
        local lbl = label(holder, text, size, C.text, Enum.Font.GothamBold, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.4, y), Size = UDim2.new(1, 0, 0, size + 8),
        })
        local s = mk("UIStroke", {Color = C.black, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual}, lbl)
        return lbl, s
    end

    local title, titleStroke = introText(META.title, 28, 0)
    local sub, subStroke = introText(META.version, 20, 34)
    sub.TextTransparency, subStroke.Transparency = 1, 1

    title.MaxVisibleGraphemes = 0
    for i = 1, #META.title do
        title.MaxVisibleGraphemes = i
        task.wait(0.07)
    end
    tw(sub, 0.4, {TextTransparency = 0, Position = UDim2.new(0.5, 0, 0.4, 30)})
    tw(subStroke, 0.4, {Transparency = 0})
    task.wait(1.5)
    for _, obj in ipairs({title, sub}) do tw(obj, 0.3, {TextTransparency = 1}) end
    for _, obj in ipairs({titleStroke, subStroke}) do tw(obj, 0.3, {Transparency = 1}) end
    task.wait(0.3)
    holder:Destroy()
end

pcall(function()
    StarterGui:SetCore("SendNotification", {Title = META.title, Text = "by " .. META.author, Duration = 4})
end)

paintMain()
paintAuto()
paintPlant()
paintPet()
intro()

if alive then
    root.Visible = true
    rootStroke.Transparency = 1
    tw(rootStroke, 0.4, {Transparency = 0})
    local home = loadPosition() or UDim2.new(1, -16, 0, 16)
    root.Position = home + UDim2.fromOffset(0, 16)
    tw(root, 0.4, {GroupTransparency = 0, Position = home}, Enum.EasingStyle.Back)
    task.spawn(function()
        detectTycoon()
        if AUTO_START and alive and not running then setRunning(true) end
    end)
end

while alive do
    trackProgress()
    paintAuto()
    paintPlant()
    paintPet()
    if running and os.clock() - lastTick > STUCK_TIME then
        warn("[AutoTycoon] loop macet (status: " .. statusLbl.Text .. "), dijalankan ulang")
        startLoop()
    end
    task.wait(0.5)
end