
-- GOLPE ARGUMENT LOGGER
-- Instrumentasi untuk RemoteEvent milik sendiri

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local golpe = ReplicatedStorage
    :WaitForChild("MinasRemotes")
    :WaitForChild("Golpe")

local gui = Instance.new("ScreenGui")
gui.Name = "GolpeArgumentLogger"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(420, 320)
frame.Position = UDim2.new(0.5, -210, 0.5, -160)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
frame.Parent = gui

local function makeButton(text, x, width)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(width, 30)
    b.Position = UDim2.fromOffset(x, 40)
    b.Text = text
    b.Parent = frame
    return b
end

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 35)
title.Text = "GOLPE ARGUMENT LOGGER"
title.TextColor3 = Color3.new(1, 1, 1)
title.BackgroundTransparency = 1
title.Parent = frame

local output = Instance.new("TextBox")
output.Position = UDim2.fromOffset(10, 80)
output.Size = UDim2.new(1, -20, 1, -90)
output.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
output.TextColor3 = Color3.new(1, 1, 1)
output.TextXAlignment = Enum.TextXAlignment.Left
output.TextYAlignment = Enum.TextYAlignment.Top
output.TextWrapped = false
output.ClearTextOnFocus = false
output.MultiLine = true
output.TextEditable = false
output.Text = "Logger siap.\n"
output.Parent = frame

local start = makeButton("START", 10, 90)
local stop = makeButton("STOP", 105, 90)
local copy = makeButton("COPY", 200, 90)
local clear = makeButton("CLEAR", 295, 110)

local logging = false

local function describe(v)
    local t = typeof(v)
    if t == "string" then
        return string.format("%q", v)
    elseif t == "Instance" then
        return v:GetFullName()
    end
    return tostring(v) .. " [" .. t .. "]"
end

local function logArguments(...)
    if not logging then return end

    local args = table.pack(...)
    local lines = {
        "\n--- GOLPE ---",
        "Argument count: " .. args.n
    }

    for i = 1, args.n do
        table.insert(lines, "[" .. i .. "] " .. describe(args[i]))
    end

    output.Text ..= table.concat(lines, "\n") .. "\n"
end

start.MouseButton1Click:Connect(function()
    logging = true
    output.Text ..= "\n[STARTED]\n"
end)

stop.MouseButton1Click:Connect(function()
    logging = false
    output.Text ..= "\n[STOPPED]\n"
end)

clear.MouseButton1Click:Connect(function()
    output.Text = ""
end)

copy.MouseButton1Click:Connect(function()
    if setclipboard then
        setclipboard(output.Text)
    end
end)

-- Panggil logArguments(...) tepat sebelum
-- golpe:FireServer(...) dalam LocalScript milikmu.

print("Golpe Argument Logger GUI loaded")
