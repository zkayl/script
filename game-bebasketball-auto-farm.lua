--[[
    script    : AUTO TAPES
    coded by  : Kayl
    created   : 2026-12-09
    version   : 2.5.3 FINAL
]]

if _G.AutoTapesCleanup then pcall(_G.AutoTapesCleanup) end

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local VIM
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local player = Players.LocalPlayer
local COLLECT_TEXT = "collect tapes"
local COMPUTER_TEXT = "computer"
local LOCK_RADIUS = 8

local BUTTONS = {
    shoot = {"Record", "Shoot"},
    add = {"Screen", "Upload", "Add"},
    exit = {"Computer", "Exit"},
}

local SLOTS = {
    {key = "p1"},
    {key = "p2", pos = Vector3.new(122.0, 3.3, -20.7)},
    {key = "p3", pos = Vector3.new(133.0, 3.4, -46.8)},
}

local running = false
local noclip = true
local noSit = true
local rounds = 0
local minRounds = 1
local clickMode = 2
local conns = {}
local statusLabel
local barHidden = false
local useRemote = true
local FIRE_PER_ROUND = true
local FIRE_DELAY = 0.15
local computerDelay = 1

local OBBY_POS1 = Vector3.new(72, 4, -311)
local OBBY_POS2 = Vector3.new(68, 9, -443)
local OBBY_WAIT1 = 1
local OBBY_WAIT2 = 1
local OBBY_COOLDOWN = 20
local OBBY_STALE = 2.5

local COLLECT_REMOTE = nil

local cfg = {}

local prompts = {}
local function track(o)
    if o:IsA("ProximityPrompt") then prompts[o] = true end
end
for _, o in ipairs(workspace:GetDescendants()) do track(o) end
table.insert(conns, workspace.DescendantAdded:Connect(track))
table.insert(conns, workspace.DescendantRemoving:Connect(function(o) prompts[o] = nil end))

local function promptPos(p)
    local par = p.Parent
    if not par then return nil end
    if par:IsA("BasePart") then return par.Position end
    if par:IsA("Attachment") then return par.WorldPosition end
    if par:IsA("Model") then return par:GetPivot().Position end
    local part = par:FindFirstAncestorWhichIsA("BasePart")
    if part then return part.Position end
    return nil
end

local function chainScore(p)
    local m = cfg.rec
    local chain = m.chain or {}
    local cur = p.Parent
    local sc = 0
    for i = 1, #chain do
        if not cur then break end
        if cur.Name == chain[i] then sc = sc + 1 end
        cur = cur.Parent
    end
    return sc
end

local function findMarked()
    local m = cfg.rec
    if not m then return nil end
    local ref = SLOTS[1].pos
    local best, bs
    for p in pairs(prompts) do
        if p.Enabled and p.Parent and p.ActionText == m.action and p.ObjectText == m.object then
            local pos = promptPos(p)
            local d = (pos and ref) and (pos - ref).Magnitude or 0
            if not ref or d <= LOCK_RADIUS then
                local score = chainScore(p) * 10000 - d
                if not bs or score > bs then best, bs = p, score end
            end
        end
    end
    return best
end

local function norm(t)
    t = string.lower(tostring(t or ""))
    t = t:gsub("<[^>]+>", "")
    t = t:gsub("%s+", " ")
    t = t:gsub("^%s+", ""):gsub("%s+$", "")
    return t
end

local function slotMatch(slot, p)
    local act = string.lower(p.ActionText or "")
    if slot.key == "p2" then
        return norm(p.ActionText):find("collect", 1, true) ~= nil
            or norm(p.ObjectText):find("collect", 1, true) ~= nil
    end
    if slot.key == "p3" then
        local obj = string.lower(p.ObjectText or "")
        return act:find(COMPUTER_TEXT, 1, true) ~= nil or obj:find(COMPUTER_TEXT, 1, true) ~= nil
    end
    return false
end

local function findPrompt(slot)
    if slot.key == "p1" then
        local mp = findMarked()
        if mp and not slot.pos then slot.pos = promptPos(mp) end
        return mp
    end
    local best, bs
    for p in pairs(prompts) do
        if p.Enabled and p.Parent and slotMatch(slot, p) then
            local pos = promptPos(p)
            local d = (pos and slot.pos) and (pos - slot.pos).Magnitude or 0
            if not bs or d < bs then best, bs = p, d end
        end
    end
    if best then
        slot.pos = promptPos(best) or slot.pos
        return best
    end
    if slot.pos then
        for p in pairs(prompts) do
            if p.Enabled and p.Parent then
                local pos = promptPos(p)
                if pos then
                    local d = (pos - slot.pos).Magnitude
                    if d <= 25 and (not bs or d < bs) then best, bs = p, d end
                end
            end
        end
    end
    return best
end

local function hrp()
    local ch = player.Character
    return ch and ch:FindFirstChild("HumanoidRootPart")
end

local function tp(pos)
    local r = hrp()
    if not r then return false end
    r.AssemblyLinearVelocity = Vector3.zero
    r.CFrame = CFrame.new(pos)
    return true
end

local function ensureNear(p)
    local r, pos = hrp(), promptPos(p)
    if not (r and pos) then return end
    local limit = math.max((p.MaxActivationDistance or 10) - 3, 2)
    if (r.Position - pos).Magnitude > limit then
        tp(pos)
        task.wait(0.05)
    end
end

local function interact(p)
    pcall(function()
        p.RequiresLineOfSight = false
        p.HoldDuration = 0
    end)
    if fireproximityprompt then
        local ok = pcall(fireproximityprompt, p)
        if ok then return end
    end
    pcall(function()
        p:InputHoldBegin()
        task.wait(0.05)
        p:InputHoldEnd()
    end)
end

local function unsit()
    if not noSit then return end
    local ch = player.Character
    local h = ch and ch:FindFirstChildOfClass("Humanoid")
    if not h then return end
    if h.Sit or h.SeatPart then
        pcall(function()
            local r = hrp()
            local seat = h.SeatPart
            if seat then
                local w = seat:FindFirstChild("SeatWeld")
                if w then w:Destroy() end
            end
            if r then
                local w2 = r:FindFirstChild("SeatWeld")
                if w2 then w2:Destroy() end
            end
            h.Sit = false
            h.Jump = true
        end)
        task.wait(0.1)
    end
end

local function setBar(hidden)
    if hidden == barHidden then return end
    barHidden = hidden
    pcall(function()
        StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, not hidden)
    end)
end

local function pg()
    return player:FindFirstChild("PlayerGui")
end

local function byPath(path)
    local o = pg()
    for _, n in ipairs(path) do
        if not o then return nil end
        o = o:FindFirstChild(n)
    end
    return o
end

local function findBtn(path)
    local o = byPath(path)
    if o then return o end
    local g = pg()
    if g then
        local name = path[#path]
        for _, d in ipairs(g:GetDescendants()) do
            if d.Name == name and d:IsA("GuiButton") then return d end
        end
    end
    return nil
end

local function shown(o)
    if not o then return false end
    local cur = o
    while cur and cur ~= game do
        if cur:IsA("GuiObject") and not cur.Visible then return false end
        if cur:IsA("ScreenGui") and not cur.Enabled then return false end
        cur = cur.Parent
    end
    return true
end

local function shownBtn(path)
    local b = findBtn(path)
    if b and shown(b) then return b end
    return nil
end

local detected = {}
local lastScan = {}

local function clean(t)
    t = string.lower(tostring(t or ""))
    t = t:gsub("<[^>]+>", "")
    t = t:gsub("^%s+", ""):gsub("%s+$", "")
    return t
end

local function textScore(key, t)
    t = clean(t)
    if t == "" then return 0 end
    if key == "exit" then return t == "exit" and 2 or 0 end
    if t == "upload tapes" then return 3 end
    if t:find("upload", 1, true) then return 1 end
    return 0
end

local function scan(key)
    local g = pg()
    if not g then return nil end
    local best, bs = nil, -1
    for _, d in ipairs(g:GetDescendants()) do
        if d:IsA("TextButton") or d:IsA("TextLabel") then
            local sc = textScore(key, d.Text)
            if sc > 0 and not d:FindFirstAncestor("AutoTapesGui") and not d:FindFirstAncestor("ProximityPrompts") then
                local target = d:IsA("GuiButton") and d or d:FindFirstAncestorWhichIsA("GuiButton") or d
                local s2 = sc + ((shown(target) and shown(d)) and 10 or 0) + (target:IsA("GuiButton") and 5 or 0)
                if s2 > bs then best, bs = target, s2 end
            end
        end
    end
    return best
end

local function detect(key)
    local g = pg()
    local d = detected[key]
    if d and g and d:IsDescendantOf(g) and shown(d) then return d end
    local now = os.clock()
    if not lastScan[key] or now - lastScan[key] > 0.3 then
        lastScan[key] = now
        local f = scan(key)
        if f then
            detected[key] = f
            return f
        end
    end
    if d and g and d:IsDescendantOf(g) then return d end
    return nil
end

local function resolve(key)
    local b = detect(key)
    if b then return b end
    return findBtn(BUTTONS[key])
end

local function signalClick(b)
    if not b:IsA("GuiButton") then return end
    local sigs = {b.MouseButton1Down, b.MouseButton1Click, b.MouseButton1Up, b.Activated}
    local fired = false
    if getconnections then
        for _, sig in ipairs(sigs) do
            pcall(function()
                for _, c in ipairs(getconnections(sig)) do
                    pcall(function() c:Fire() end)
                    fired = true
                end
            end)
        end
    end
    if not fired and firesignal then
        for _, sig in ipairs(sigs) do
            pcall(function() firesignal(sig) end)
        end
    end
end

local function centerOf(b)
    local sgui = b:FindFirstAncestorOfClass("ScreenGui")
    local inset = (sgui and sgui.IgnoreGuiInset) and Vector2.zero or GuiService:GetGuiInset()
    return b.AbsolutePosition + b.AbsoluteSize / 2 + inset
end

local function realClickPoint(c)
    if not VIM then return end
    pcall(function()
        VIM:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 0)
        VIM:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 0)
    end)
    if UIS.TouchEnabled then
        pcall(function()
            VIM:SendTouchEvent(1, 0, c.X, c.Y)
            VIM:SendTouchEvent(1, 2, c.X, c.Y)
        end)
    end
end

local function softClick(c)
    if not VIM then return end
    pcall(function() VIM:SendMouseMoveEvent(c.X, c.Y, game) end)
    task.wait(0.08)
    pcall(function() VIM:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 0) end)
    task.wait(0.06)
    pcall(function() VIM:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 0) end)
    if UIS.TouchEnabled then
        pcall(function() VIM:SendTouchEvent(1, 0, c.X, c.Y) end)
        task.wait(0.06)
        pcall(function() VIM:SendTouchEvent(1, 2, c.X, c.Y) end)
    end
end

local function clickBtn(b)
    if not VIM then return end
    local c = centerOf(b)
    for _ = 1, 3 do
        pcall(function() VIM:SendMouseMoveEvent(c.X, c.Y, game) end)
        task.wait(0.08)
        local n = centerOf(b)
        if (n - c).Magnitude < 2 then break end
        c = n
    end
    pcall(function() VIM:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 0) end)
    task.wait(0.06)
    pcall(function() VIM:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 0) end)
    if UIS.TouchEnabled then
        pcall(function() VIM:SendTouchEvent(1, 0, c.X, c.Y) end)
        task.wait(0.06)
        pcall(function() VIM:SendTouchEvent(1, 2, c.X, c.Y) end)
    end
end

local function click(b)
    if not b then return end
    if clickMode == 1 or clickMode == 3 then signalClick(b) end
    if clickMode == 2 or clickMode == 3 then realClickPoint(centerOf(b)) end
end

local function roundTag()
    if minRounds > 1 then
        return " [" .. rounds .. "/" .. minRounds .. "]"
    end
    return ""
end

local function setStatus(t)
    if statusLabel then statusLabel.Text = t end
end

local function waitFor(fn, timeout)
    local t0 = os.clock()
    while running do
        local r = fn()
        if r then return r end
        if timeout and os.clock() - t0 > timeout then return nil end
        task.wait(0.05)
    end
    return nil
end

local function sleep(t)
    local t0 = os.clock()
    while running and os.clock() - t0 < t do task.wait(0.05) end
    return running
end

local function calibrate(key, timeout)
    local t0 = os.clock()
    local last, since
    while running and os.clock() - t0 < (timeout or 4) do
        local b = resolve(key)
        if b and b:IsA("GuiObject") and shown(b) then
            local c = centerOf(b)
            if last and (c - last).Magnitude < 1 then
                if os.clock() - since >= 0.25 then return b, c end
            else
                since = os.clock()
            end
            last = c
        else
            last, since = nil, nil
        end
        task.wait(0.05)
    end
    local b = resolve(key)
    if running and b and b:IsA("GuiObject") and shown(b) then
        return b, centerOf(b)
    end
    return nil
end

local function manualPoint(key)
    local c = cfg[key]
    if c and c.x then return Vector2.new(c.x, c.y) + GuiService:GetGuiInset() end
    return nil
end

local function pressAdd()
    local pt = manualPoint("add")
    local b = calibrate("add", pt and 1.5 or 4)
    if b and (clickMode == 1 or clickMode == 3) then signalClick(b) end
    if clickMode ~= 1 or not b then
        if pt then softClick(pt) elseif b then clickBtn(b) end
    end
    return b ~= nil or pt ~= nil
end

local function pressExit()
    local pt = manualPoint("exit")
    local b = calibrate("exit", pt and 1.5 or 4)
    if b then
        signalClick(b)
        task.wait(0.25)
        if not shown(b) then return true end
        clickBtn(b)
        task.wait(0.4)
        return not shown(b)
    end
    if pt then
        softClick(pt)
        task.wait(0.4)
    end
    return true
end

local function exitFallback()
    local b = resolve("exit") or findBtn(BUTTONS.exit)
    if b then signalClick(b) end
    task.wait(0.2)
    unsit()
end

local function goInteract(slot, ready)
    unsit()
    findPrompt(slot)
    if slot.pos then
        tp(slot.pos)
        task.wait(0.05)
    end
    local t0 = os.clock()
    local lastTp = os.clock()
    while running and os.clock() - t0 < 12 do
        local p = findPrompt(slot)
        if p then
            ensureNear(p)
            interact(p)
            if not ready then
                task.wait(0.15)
                if p.Parent and p.Enabled then
                    ensureNear(p)
                    interact(p)
                    task.wait(0.05)
                end
                return true
            end
            local t1 = os.clock()
            while running and os.clock() - t1 < 0.8 do
                if ready() then return true end
                task.wait(0.05)
            end
        else
            if ready and ready() then return true end
            if os.clock() - lastTp > 1 then
                unsit()
                if slot.pos then
                    tp(slot.pos)
                    task.wait(0.05)
                end
                lastTp = os.clock()
            end
            task.wait(0.05)
        end
    end
    return false
end

local function collectUiShown()
    local g = pg()
    local f = g and g:FindFirstChild("ProximityPrompts")
    if not f then return false end
    for _, d in ipairs(f:GetDescendants()) do
        if d:IsA("TextLabel") and d.Name == "ActionText" and norm(d.Text):find("collect", 1, true) ~= nil and shown(d) then
            return true
        end
    end
    return false
end

local function collectReady()
    return findPrompt(SLOTS[2]) ~= nil or collectUiShown()
end

local function collectTapes()
    setStatus("Collect")

    if COLLECT_REMOTE then
        local obj = ReplicatedStorage
        for _, n in ipairs(COLLECT_REMOTE.path or {}) do
            obj = obj and obj:FindFirstChild(n)
        end
        if obj and obj ~= ReplicatedStorage then
            local ok = pcall(function()
                if obj:IsA("RemoteFunction") then
                    obj:InvokeServer(table.unpack(COLLECT_REMOTE.args or {}))
                else
                    obj:FireServer(table.unpack(COLLECT_REMOTE.args or {}))
                end
            end)
            if ok then
                task.wait(0.1)
                return true
            end
        end
    end

    local p = findPrompt(SLOTS[2])
    if p and fireproximityprompt then
        setStatus("Collect")
        interact(p)
        task.wait(0.15)
        if p.Parent and p.Enabled then
            interact(p)
            task.wait(0.05)
        end
        return true
    end

    if p and not fireproximityprompt then
        setStatus("Collect (walk)")
    else
        setStatus("Collect (walk)")
    end

    return goInteract(SLOTS[2])
end

local function recordRound()
    if not cfg.rec then
        setStatus("Mark Record first")
        task.wait(0.5)
        return false
    end
    setStatus("Record" .. roundTag())
    local ready = function() return shownBtn(BUTTONS.shoot) ~= nil end
    if not goInteract(SLOTS[1], ready) then
        if running then setStatus("Record not found") end
        return false
    end

    setStatus("Shoot" .. roundTag())
    local t0 = os.clock()
    local lastSeen = os.clock()
    local n = 0
    while running and os.clock() - t0 < 180 do
        local b = shownBtn(BUTTONS.shoot)
        if b then
            lastSeen = os.clock()
            click(b)
            n = n + 1
        elseif os.clock() - lastSeen > 0.4 then
            break
        end
        task.wait(0.03)
    end
    if not running then return false end
    rounds = rounds + 1
    setStatus("Shoot" .. roundTag())
    return true
end

local function uploadRoundInner(skipCollect)
    if not skipCollect then
        if not collectTapes() then return false end
    end

    setStatus("Computer")
    local blind = cfg.add ~= nil and resolve("add") == nil
    local readyAdd = function()
        local b = resolve("add")
        return b ~= nil and shown(b)
    end
    if not goInteract(SLOTS[3], (not blind) and readyAdd or nil) then return false end

    setStatus("Upload")
    if not sleep(computerDelay) then return false end

    local ab = calibrate("add", cfg.add and 1.5 or 6)
    if not ab and not cfg.add then
        setStatus("Upload not found")
        task.wait(1)
        return false
    end

    for i = 1, 2 do
        if not running then return false end
        setStatus("Upload")
        pressAdd()
        task.wait(0.6)
    end

    setStatus("Exit")
    if not sleep(computerDelay) then return false end

    setStatus("Exit")
    calibrate("exit", cfg.exit and 4 or 12)
    if not running then return false end
    task.wait(0.2)

    for i = 1, 6 do
        if not running then return false end
        setStatus("Exit")
        if pressExit() then break end
        task.wait(0.4)
    end

    local eb, ab2 = resolve("exit"), resolve("add")
    if (eb and shown(eb)) or (ab2 and shown(ab2)) then
        setStatus("Exit")
        exitFallback()
    end

    unsit()
    rounds = 0
    task.wait(0.3)
    return true
end

local function getDeskEvent()
    local ev = ReplicatedStorage:FindFirstChild("Events")
    return ev and ev:FindFirstChild("Desk")
end

local function uploadRemote()
    if not collectTapes() then return false end

    local ev = getDeskEvent()
    if not ev then
        warn("[AutoTapes] ReplicatedStorage.Events.Desk not found")
        return nil
    end

    if not sleep(FIRE_DELAY) then return false end
    local count = FIRE_PER_ROUND and math.max(rounds, 1) or 1
    for i = 1, count do
        if not running then return false end
        setStatus("Upload")
        local ok, err = pcall(function()
            ev:FireServer({
                "AddQueue"
            })
        end)
        if not ok then
            warn("[AutoTapes] FireServer failed: " .. tostring(err))
            if i == 1 then return nil end
            break
        end
        task.wait(0.05)
    end

    task.wait(0.05)
    rounds = 0
    return true
end

local function uploadRound()
    local skipCollect = false
    if useRemote then
        local ok, res = pcall(uploadRemote)
        if not ok then error(res) end
        if res ~= nil then return res end
        setStatus("No remote, using computer")
        skipCollect = true
    end

    setBar(true)
    local ok, res = pcall(uploadRoundInner, skipCollect)
    setBar(false)
    if not ok then error(res) end
    return res
end

local alive = true
local obbyOn = false
local obbyPending = false
local obbyArmed = true
local obbyLastTrip = 0

local function readTimer()
    local o = workspace
    for _, n in ipairs({"Obby", "Easy", "Start", "Timer", "Label"}) do
        o = o and o:FindFirstChild(n)
    end
    if o and o:IsA("TextLabel") then return clean(o.Text) end
    return nil
end

local function parseSecs(t)
    if not t then return nil end
    local h = t:match("(%d+)%s*h")
    local m = t:match("(%d+)%s*m")
    local sc = t:match("(%d+)%s*s")
    if not (h or m or sc) then return nil end
    return (tonumber(h) or 0) * 3600 + (tonumber(m) or 0) * 60 + (tonumber(sc) or 0)
end

local function notifVisible()
    local g = pg()
    local n = g and g:FindFirstChild("Notif")
    if not n then return false end
    for _, d in ipairs(n:GetDescendants()) do
        if d:IsA("TextLabel") then
            local t = norm(d.Text)
            if t:find("[easy]", 1, true) and t:find("reload time is finished", 1, true)
                and shown(d) and d.TextTransparency < 0.95 then
                return true
            end
        end
    end
    return false
end

local function wander(center, dur)
    local ch = player.Character
    local h = ch and ch:FindFirstChildOfClass("Humanoid")
    local t0 = os.clock()
    while running and os.clock() - t0 < dur do
        if h and h.Parent then
            local a = math.random() * math.pi * 2
            local r = math.random(3, 8)
            h:MoveTo(center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
            if math.random() < 0.3 then h.Jump = true end
        end
        local t1 = os.clock()
        while running and os.clock() - t1 < 0.9 and os.clock() - t0 < dur do
            task.wait(0.05)
        end
    end
    local r = hrp()
    if h and h.Parent and r then pcall(function() h:MoveTo(r.Position) end) end
    return running
end

local function obbyTrip()
    obbyPending = false
    obbyArmed = false
    obbyLastTrip = os.clock()
    unsit()
    setStatus("Obby 1")
    tp(OBBY_POS1)
    if not wander(OBBY_POS1, OBBY_WAIT1) then return end
    unsit()
    setStatus("Obby 2")
    tp(OBBY_POS2)
    if not sleep(OBBY_WAIT2) then return end
    obbyLastTrip = os.clock()
end

local function cycle()
    if not running then return end
    if obbyOn and obbyPending then
        obbyTrip()
        if not running then return end
    end
    if not recordRound() then return end
    if not running then return end
    if rounds >= minRounds and collectReady() then
        uploadRound()
    else
        setStatus("Shoot" .. roundTag())
    end
end

local function markRecord()
    local r = hrp()
    if not r then
        setStatus("No character")
        return false
    end
    local best, bd
    for p in pairs(prompts) do
        local pos = p.Parent and promptPos(p)
        if pos then
            local d = (pos - r.Position).Magnitude
            if not bd or d < bd then best, bd = p, d end
        end
    end
    if not best or bd > 20 then
        setStatus("Get closer to Record")
        return false
    end
    if string.lower(best.ActionText or "") == COLLECT_TEXT then
        setStatus("That is the Collect prompt")
        return false
    end
    local chain = {}
    local cur = best.Parent
    for _ = 1, 3 do
        if not cur or cur == workspace then break end
        table.insert(chain, cur.Name)
        cur = cur.Parent
    end
    local pos = promptPos(best)
    cfg.rec = {
        action = best.ActionText,
        object = best.ObjectText,
        chain = chain,
        pos = pos and {pos.X, pos.Y, pos.Z} or nil,
    }
    SLOTS[1].pos = pos
    setStatus("Record saved")
    return true
end

local VERSION = "v2.5.3 FINAL"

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
}

local startBtn, statusDot
local startHover = false

local function paintStart()
    if not startBtn then return end
    if running then
        startBtn.BackgroundColor3 = startHover and C.stopHover or C.stop
        startBtn.TextColor3 = C.text
    else
        startBtn.BackgroundColor3 = startHover and C.whiteHover or C.white
        startBtn.TextColor3 = C.dark
    end
end

local function setRunning(v)
    running = v
    if startBtn then
        startBtn.Text = v and "STOP  [F1]" or "START  [F1]"
        paintStart()
    end
    if statusDot then statusDot.BackgroundColor3 = v and C.ok or C.muted end
    local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if h then pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Seated, true) end) end
    if not v then setBar(false) setStatus("Idle") end
end

local function start()
    if running then return end
    if not cfg.rec then
        setStatus("Mark Record first")
        return
    end
    rounds = 0
    setRunning(true)
    task.spawn(function()
        while running do
            local ok, err = pcall(cycle)
            if not ok then
                setStatus("Error: " .. tostring(err))
                task.wait(1)
            end
            task.wait(0.03)
        end
        setStatus("Idle")
    end)
end

table.insert(conns, RunService.Stepped:Connect(function()
    if not running or not noclip then return end
    local ch = player.Character
    if not ch then return end
    for _, p in ipairs(ch:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
    end
end))

local function mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local sg = Instance.new("ScreenGui")
sg.Name = "AutoTapesGui"
sg.ResetOnSpawn = false
sg.DisplayOrder = 999
local okParent = pcall(function() sg.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not okParent or not sg.Parent then sg.Parent = player:WaitForChild("PlayerGui") end

local function corner(o, r)
    mk("UICorner", {CornerRadius = UDim.new(0, r)}, o)
end

local function stroke(o)
    return mk("UIStroke", {Color = C.stroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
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

local order = 0
local function nextOrder()
    order = order + 1
    return order
end

local ROOT_POS = UDim2.new(1, -16, 0, 16)

local root = mk("CanvasGroup", {
    Size = UDim2.fromOffset(132, 0),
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
mk("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, root)

local header = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 16),
    BackgroundTransparency = 1,
    Active = true,
    LayoutOrder = nextOrder(),
}, root)

mk("TextLabel", {
    Size = UDim2.new(1, -36, 1, 0),
    BackgroundTransparency = 1,
    Text = VERSION,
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
    hover(b, function() b.TextColor3 = C.text end, function() b.TextColor3 = C.muted end)
    return b
end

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

statusDot = mk("Frame", {
    Size = UDim2.fromOffset(6, 6),
    Position = UDim2.new(0, 8, 0.5, -3),
    BackgroundColor3 = C.muted,
    BorderSizePixel = 0,
}, statusBox)
corner(statusDot, 3)

statusLabel = mk("TextLabel", {
    Size = UDim2.new(1, -24, 1, 0),
    Position = UDim2.fromOffset(20, 0),
    BackgroundTransparency = 1,
    Text = "Idle",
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
mk("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, body)

startBtn = mk("TextButton", {
    Size = UDim2.new(1, 0, 0, 28),
    BackgroundColor3 = C.white,
    Text = "START  [F1]",
    TextColor3 = C.dark,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    AutoButtonColor = false,
    BorderSizePixel = 0,
    LayoutOrder = nextOrder(),
}, body)
corner(startBtn, 6)
hover(startBtn,
    function() startHover = true paintStart() end,
    function() startHover = false paintStart() end)
paintStart()

local LABEL_H = 14
local function field(labelText, boxHeight, boxClass)
    local holder = mk("Frame", {
        Size = UDim2.new(1, 0, 0, boxHeight + LABEL_H / 2),
        BackgroundTransparency = 1,
        LayoutOrder = nextOrder(),
    }, body)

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
    mk("UIPadding", {PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5)}, lbl)

    return holder, box, st, lbl
end

local roundSteps = {1, 2, 3, 5, 10, 15, 20}
local roundIdx = 1
for i, v in ipairs(roundSteps) do
    if v == minRounds then roundIdx = i end
end

local _, roundBox = field("Round", 34)

local function stepBtn(text, anchorX, x)
    local b = mk("TextButton", {
        AnchorPoint = Vector2.new(anchorX, 0.5),
        Position = UDim2.new(anchorX, x, 0.5, 3),
        Size = UDim2.fromOffset(20, 20),
        BackgroundColor3 = C.pill,
        Text = text,
        TextColor3 = C.text,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        AutoButtonColor = false,
        BorderSizePixel = 0,
    }, roundBox)
    corner(b, 5)
    hover(b,
        function() b.BackgroundColor3 = C.pillHover end,
        function() b.BackgroundColor3 = C.pill end)
    return b
end

local minusBtn = stepBtn("-", 0, 6)
local plusBtn = stepBtn("+", 1, -6)
local roundVal = mk("TextLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 3),
    Size = UDim2.fromOffset(36, 20),
    BackgroundTransparency = 1,
    Text = "",
    TextColor3 = C.text,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
}, roundBox)

local function refreshRounds()
    minRounds = roundSteps[roundIdx]
    roundVal.Text = minRounds .. "x"
    minusBtn.TextColor3 = roundIdx <= 1 and C.muted or C.text
    plusBtn.TextColor3 = roundIdx >= #roundSteps and C.muted or C.text
end

plusBtn.MouseButton1Click:Connect(function()
    roundIdx = math.min(roundIdx + 1, #roundSteps)
    refreshRounds()
end)
minusBtn.MouseButton1Click:Connect(function()
    roundIdx = math.max(roundIdx - 1, 1)
    refreshRounds()
end)
refreshRounds()

local _, markBox, markStroke = field("Record", 34, "TextButton")
hover(markBox,
    function() markStroke.Color = C.strokeHover end,
    function() markStroke.Color = C.stroke end)

local markVal = mk("TextLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 3),
    Size = UDim2.new(1, -12, 0, 20),
    BackgroundColor3 = C.pill,
    BorderSizePixel = 0,
    Text = "",
    Font = Enum.Font.GothamBold,
    TextSize = 10,
}, markBox)
corner(markVal, 5)
hover(markBox,
    function() markVal.BackgroundColor3 = C.pillHover end,
    function() markVal.BackgroundColor3 = C.pill end)

local function refreshMark()
    markVal.Text = cfg.rec and "MARKED" or "MARK"
    markVal.TextColor3 = cfg.rec and C.ok or C.text
end

markBox.MouseButton1Click:Connect(function()
    markRecord()
    refreshMark()
end)
refreshMark()

local _, obbyBox, obbyStroke, obbyLbl = field("OBBY X2 CASH", 34, "TextButton")

local obbyVal = mk("TextLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 3),
    Size = UDim2.new(1, -12, 0, 20),
    BackgroundColor3 = C.pill,
    BorderSizePixel = 0,
    Text = "OFF",
    TextColor3 = C.muted,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, obbyBox)
corner(obbyVal, 5)

local obbyHover = false
local function paintObby()
    obbyStroke.Color = obbyHover and C.strokeHover or C.stroke
    obbyLbl.TextColor3 = C.muted
    obbyVal.BackgroundColor3 = obbyHover and C.pillHover or C.pill
    obbyVal.TextColor3 = obbyOn and C.ok or C.muted
    if not obbyOn then obbyVal.Text = "OFF" end
end

hover(obbyBox,
    function() obbyHover = true paintObby() end,
    function() obbyHover = false paintObby() end)

obbyBox.MouseButton1Click:Connect(function()
    obbyOn = not obbyOn
    obbyPending = false
    obbyArmed = true
    paintObby()
end)
paintObby()

task.spawn(function()
    local notifPrev = false
    local lastTxt
    local lastChange = os.clock()
    while alive do
        if obbyOn then
            local txt = readTimer()
            local secs = parseSecs(txt)
            local now = os.clock()

            if txt ~= lastTxt then
                lastTxt = txt
                lastChange = now
            end

            local trig = false
            if txt == nil then
                obbyVal.Text = "--"
            else
                local ready = (secs == nil or secs <= 0) or (now - lastChange >= OBBY_STALE)
                if ready then
                    obbyVal.Text = "READY"
                    if obbyArmed then trig = true end
                else
                    obbyVal.Text = txt
                    obbyArmed = true
                end
            end

            local nv = notifVisible()
            if nv and not notifPrev then trig = true end
            notifPrev = nv

            if trig and running and now - obbyLastTrip > OBBY_COOLDOWN then
                obbyPending = true
            end
        else
            lastTxt = nil
            lastChange = os.clock()
            notifPrev = notifVisible()
        end
        if not running then obbyPending = false end
        task.wait(0.25)
    end
end)

startBtn.MouseButton1Click:Connect(function()
    if running then setRunning(false) else start() end
end)

minBtn.MouseButton1Click:Connect(function()
    body.Visible = not body.Visible
    minBtn.Text = body.Visible and "-" or "+"
end)

local function cleanup()
    alive = false
    running = false
    setBar(false)
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() sg:Destroy() end)
    _G.AutoTapesCleanup = nil
end
_G.AutoTapesCleanup = cleanup

closeBtn.MouseButton1Click:Connect(cleanup)

table.insert(conns, UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.KeyCode == Enum.KeyCode.F1 then
        if running then setRunning(false) else start() end
    end
end))

local dragging, ds, sp
table.insert(conns, header.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        ds = i.Position
        sp = root.Position
        i.Changed:Connect(function()
            if i.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end))
table.insert(conns, UIS.InputChanged:Connect(function(i)
    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - ds
        root.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
    end
end))

local executorMsg
do
    local missing = {}
    if not fireproximityprompt then table.insert(missing, "fireproximityprompt") end
    if not (getconnections or firesignal) then table.insert(missing, "getconnections/firesignal") end
    if not VIM then table.insert(missing, "VirtualInputManager") end
    if #missing > 0 then
        executorMsg = "missing: " .. table.concat(missing, ", ")
        warn("[AutoTapes] executor " .. executorMsg)
    end
end

local function tw(o, t, props, style, dir)
    local tween = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    tween:Play()
    return tween
end

pcall(function()
    StarterGui:SetCore("SendNotification", {
        Title = "AUTO FARM",
        Text = "by Kayl",
        Duration = 4,
    })
end)

task.spawn(function()
    pcall(function()
        local TITLE = "AUTO FARM"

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
            Color = Color3.fromRGB(0, 0, 0),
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
            Color = Color3.fromRGB(0, 0, 0),
            Thickness = 2,
            Transparency = 1,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
        }, sub)

        for i = 1, #TITLE do
            title.MaxVisibleGraphemes = i
            task.wait(0.07)
        end
        task.wait(0.1)
        tw(sub, 0.4, {TextTransparency = 0, Position = UDim2.new(0.5, 0, 0, 40)})
        tw(subStroke, 0.4, {Transparency = 0})
        task.wait(1.1)

        tw(title, 0.3, {TextTransparency = 1})
        tw(titleStroke, 0.3, {Transparency = 1})
        tw(sub, 0.3, {TextTransparency = 1})
        tw(subStroke, 0.3, {Transparency = 1})
        task.wait(0.35)
        intro:Destroy()

        root.Visible = true
        tw(root, 0.4, {GroupTransparency = 0, Position = ROOT_POS}, Enum.EasingStyle.Back)

        if executorMsg then setStatus(executorMsg) end
    end)
    if sg.Parent and not root.Visible then
        root.Visible = true
        root.GroupTransparency = 0
        root.Position = ROOT_POS
        if executorMsg then setStatus(executorMsg) end
    end
end)