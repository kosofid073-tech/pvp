--[[
    KOSOFI HUB  -  Blox Fruits
    aim + esp + movement + teleport + auto v4 + settings
    run once. unload: getgenv().KOSOFI_UNLOAD()
]]

if getgenv and getgenv().KOSOFI_UNLOAD then
    pcall(getgenv().KOSOFI_UNLOAD)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Stats = game:GetService("Stats")

local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")

-- ==================== CONFIG ====================
local Combos = {}
local ComboSeq = {}

local Flags = {
    AimEnabled = false,
    AimKey = Enum.KeyCode.Q,
    AimSmooth = 8,
    AimPart = "HumanoidRootPart",
    AimRange = 400,
    AimFOV = 300,
    FOVCircle = false,
    FOVColor = Color3.fromRGB(232, 45, 55),

    AimButton = false,
    TPButton = false,
    V4Button = false,

    AutoV4 = false,
    V4Key = Enum.KeyCode.V,
    V4Interval = 1,

    ESPEnabled = false,
    ESPColor = Color3.fromRGB(255, 255, 255),
    TeamColors = true,
    ESPHighlight = true,
    NameESP = true,
    HealthESP = true,
    DistanceESP = true,
    BoxESP = true,

    FruitESP = false,
    FullBright = false,
    NoFog = false,
    LowGFX = false,
    HUD = true,
    AutoCombo = true,

    Fly = false,
    FlySpeed = 60,
    Speed = 40,
    SpeedEnabled = false,

    TPDistance = 3,
}

local State = {
    flyActive = false,
    flyBV = nil,
    flyBG = nil,
    flyConn = nil,
    espConn = nil,
    fruitConn = nil,
    speedConn = nil,
    capturing = false,
    captureTarget = nil,
    aimKeyBtn = nil,
    aimPartBtn = nil,
    aimTargetLbl = nil,
    currentTarget = nil,
    aimLock = false,
    selected = nil,
}

local Sync = {}

local C3 = Color3.fromRGB

-- ==================== THEME ====================
local BG      = C3(11, 11, 13)
local PANEL   = C3(19, 19, 22)
local PANEL2  = C3(27, 27, 31)
local PANEL3  = C3(34, 34, 39)
local STROKE  = C3(44, 44, 50)
local TXT     = C3(236, 236, 241)
local DIM     = C3(138, 138, 150)
local ACCENT  = C3(232, 45, 55)
local ACCENTD = C3(126, 22, 29)
local GREEN   = C3(40, 190, 105)

local TEAM_PIRATE = C3(255, 45, 45)
local TEAM_MARINE = C3(45, 130, 255)
local TEAM_NONE = C3(255, 255, 255)

local function teamColor(plr)
    if not Flags.TeamColors then return Flags.ESPColor end
    local team = plr.Team
    local name = team and team.Name:lower() or ""
    if name:find("marine") then return TEAM_MARINE end
    if name:find("pirate") then return TEAM_PIRATE end
    local bc = plr.TeamColor
    if bc then
        local bn = bc.Name:lower()
        if bn:find("blue") then return TEAM_MARINE end
        if bn:find("red") then return TEAM_PIRATE end
    end
    return TEAM_NONE
end

local Gui = Instance.new("ScreenGui")
Gui.Name = "KOSOFI"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 999
Gui.Parent = PlayerGui

local Draws = {}
local hubWindowRef = nil
local editorRef = nil

local function new(class, props, parent)
    local o = Instance.new(class)
    local p = parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then
            if not p then p = v end
        else
            o[k] = v
        end
    end
    o.Parent = p or Gui
    table.insert(Draws, o)
    return o
end

local function corner(o, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 0)
    c.Parent = o
    return c
end

local function stroke(o, col, th)
    local s = Instance.new("UIStroke")
    s.Color = col or STROKE
    s.Thickness = th or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = o
    return s
end

local function tw(o, t, props)
    return TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

-- ==================== FOV RING ====================
local fovFrame = new("Frame", {
    Size = UDim2.fromOffset(Flags.AimFOV * 2, Flags.AimFOV * 2),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Visible = false,
    Active = false,
    ZIndex = 5,
    Parent = Gui
})
local fovCorner = Instance.new("UICorner")
fovCorner.CornerRadius = UDim.new(0.5, 0)
fovCorner.Parent = fovFrame
local fovStroke = stroke(fovFrame, Flags.FOVColor, 1.5)
fovStroke.Transparency = 0.25

local fovDot = new("Frame", {
    Size = UDim2.fromOffset(3, 3),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = ACCENT,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 6,
    Parent = Gui
})
local fovDotCorner = Instance.new("UICorner")
fovDotCorner.CornerRadius = UDim.new(0.5, 0)
fovDotCorner.Parent = fovDot

local function updateFOV()
    local d = Flags.AimFOV * 2
    fovFrame.Size = UDim2.fromOffset(d, d)
    fovFrame.Position = UDim2.fromScale(0.5, 0.5)
    fovStroke.Color = Flags.FOVColor
    fovDot.BackgroundColor3 = Flags.FOVColor
    fovFrame.Visible = Flags.FOVCircle
    fovDot.Visible = Flags.FOVCircle
end

local function setFOVCircle(on)
    Flags.FOVCircle = on
    updateFOV()
end

-- ==================== NOTIFICATIONS ====================
local notifHolder = new("Frame", {
    Size = UDim2.new(0, 250, 1, -120),
    Position = UDim2.new(1, -262, 0, 70),
    BackgroundTransparency = 1,
    Parent = Gui
})
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = notifHolder })
local notifIdx = 0

local function notify(text)
    notifIdx = notifIdx + 1
    local card = new("Frame", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundColor3 = PANEL,
        BorderSizePixel = 0,
        LayoutOrder = notifIdx,
        Parent = notifHolder
    })
    corner(card, 6)
    stroke(card, ACCENT, 1)
    new("Frame", {
        Size = UDim2.new(0, 2, 1, -10),
        Position = UDim2.new(0, 6, 0, 5),
        BackgroundColor3 = ACCENT,
        BorderSizePixel = 0,
        Parent = card
    })
    new("TextLabel", {
        Size = UDim2.new(1, -22, 1, 0),
        Position = UDim2.new(0, 16, 0, 0),
        BackgroundTransparency = 1,
        TextColor3 = TXT,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        Text = tostring(text),
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = card
    })
    tw(card, 0.16, { BackgroundColor3 = PANEL2 })
    task.delay(3, function()
        if card and card.Parent then
            tw(card, 0.3, { BackgroundTransparency = 1 })
            task.wait(0.35)
            if card and card.Parent then card:Destroy() end
        end
    end)
end

-- ==================== WINDOW BUILDER ====================
local function createWindow(title, width, height)
    local win = new("Frame", {
        Size = UDim2.new(0, width, 0, height),
        Position = UDim2.new(0.5, -width / 2, 0.5, -height / 2),
        BackgroundColor3 = BG,
        BorderSizePixel = 0,
        Active = true,
        ClipsDescendants = true,
        Parent = Gui
    })
    corner(win, 9)
    stroke(win, STROKE, 1)

    local tb = new("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = PANEL,
        BorderSizePixel = 0,
        Parent = win
    })
    corner(tb, 9)
    new("Frame", {
        Size = UDim2.new(1, 0, 0, 12),
        Position = UDim2.new(0, 0, 1, -12),
        BackgroundColor3 = PANEL,
        BorderSizePixel = 0,
        Parent = tb
    })
    new("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 1, -1),
        BackgroundColor3 = ACCENT,
        BorderSizePixel = 0,
        Parent = tb
    })
    new("UIGradient", {
        Color = ColorSequence.new(PANEL2, BG),
        Rotation = 90,
        Parent = tb
    })

    new("Frame", {
        Size = UDim2.new(0, 3, 0, 14),
        Position = UDim2.new(0, 10, 0, 10),
        BackgroundColor3 = ACCENT,
        BorderSizePixel = 0,
        Parent = tb
    })

    new("TextLabel", {
        Size = UDim2.new(1, -80, 1, 0),
        Position = UDim2.new(0, 20, 0, 0),
        BackgroundTransparency = 1,
        Text = title,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = TXT,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = tb
    })

    local cb = new("TextButton", {
        Size = UDim2.new(0, 22, 0, 22),
        Position = UDim2.new(1, -28, 0, 6),
        BackgroundColor3 = PANEL2,
        Text = "X",
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = DIM,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Parent = tb
    })
    corner(cb, 6)
    cb.MouseEnter:Connect(function() tw(cb, 0.12, { BackgroundColor3 = ACCENT, TextColor3 = C3(255, 255, 255) }) end)
    cb.MouseLeave:Connect(function() tw(cb, 0.12, { BackgroundColor3 = PANEL2, TextColor3 = DIM }) end)
    cb.MouseButton1Click:Connect(function() win.Visible = false end)

    local body = new("Frame", {
        Size = UDim2.new(1, -16, 1, -46),
        Position = UDim2.new(0, 8, 0, 40),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = win
    })

    local dragging, dragInput, dragStart, startPos
    tb.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = win.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    tb.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)

    return win, tb, cb, body
end

local function sectionLabel(parent, text)
    local holder = new("Frame", {
        Size = UDim2.new(1, -24, 0, 18),
        BackgroundTransparency = 1,
        Parent = parent
    })
    new("Frame", {
        Size = UDim2.new(0, 3, 0, 9),
        Position = UDim2.new(0, 0, 0, 4),
        BackgroundColor3 = ACCENT,
        BorderSizePixel = 0,
        Parent = holder
    })
    return new("TextLabel", {
        Size = UDim2.new(1, -12, 1, 0),
        Position = UDim2.new(0, 9, 0, 0),
        BackgroundTransparency = 1,
        Text = string.upper(text),
        TextColor3 = ACCENT,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = holder
    })
end

local function makeToggle(parent, text, default, callback)
    local on = default
    local btn = new("TextButton", {
        Size = UDim2.new(1, -24, 0, 30),
        BackgroundColor3 = PANEL,
        TextColor3 = TXT,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "",
        Parent = parent
    })
    corner(btn, 6)
    local st = stroke(btn, STROKE, 1)
    new("TextLabel", {
        Size = UDim2.new(1, -60, 1, 0),
        Position = UDim2.new(0, 10, 0, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = TXT,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = btn
    })
    local track = new("Frame", {
        Size = UDim2.new(0, 32, 0, 16),
        Position = UDim2.new(1, -42, 0.5, -8),
        BackgroundColor3 = STROKE,
        BorderSizePixel = 0,
        Parent = btn
    })
    corner(track, 8)
    local knob = new("Frame", {
        Size = UDim2.new(0, 12, 0, 12),
        Position = UDim2.new(0, 2, 0.5, -6),
        BackgroundColor3 = TXT,
        BorderSizePixel = 0,
        Parent = track
    })
    corner(knob, 6)

    local function paint()
        tw(track, 0.14, { BackgroundColor3 = on and ACCENT or STROKE })
        tw(knob, 0.14, { Position = on and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6) })
        st.Color = on and ACCENTD or STROKE
        btn.BackgroundColor3 = on and PANEL2 or PANEL
    end
    paint()
    btn.MouseButton1Click:Connect(function()
        on = not on
        paint()
        if callback then callback(on) end
    end)
    return btn, function(v)
        on = v
        paint()
    end
end

local function registerSetter(key, setter)
    Sync[key] = Sync[key] or {}
    table.insert(Sync[key], setter)
end

local function setterFor(key, v)
    for _, s in ipairs(Sync[key] or {}) do
        pcall(s, v)
    end
end

local function makeNumBox(parent, text, default, callback)
    local box = new("TextBox", {
        Size = UDim2.new(1, -24, 0, 28),
        BackgroundColor3 = PANEL,
        TextColor3 = TXT,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = text .. ": " .. tostring(default),
        Parent = parent
    })
    corner(box, 6)
    stroke(box, STROKE, 1)
    new("UIPadding", { PaddingLeft = UDim.new(0, 8), Parent = box })
    box.FocusLost:Connect(function()
        local n = tonumber(box.Text:match("(%d+%.?%d*)"))
        if n then
            box.Text = text .. ": " .. tostring(n)
            callback(n)
        else
            box.Text = text .. ": " .. tostring(default)
        end
    end)
    return box
end

local function makeKeyBox(parent, text, getKey, setKey)
    local btn = new("TextButton", {
        Size = UDim2.new(1, -24, 0, 28),
        BackgroundColor3 = PANEL,
        Text = text .. ": " .. getKey().Name,
        TextColor3 = TXT,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = parent
    })
    corner(btn, 6)
    stroke(btn, STROKE, 1)
    new("UIPadding", { PaddingLeft = UDim.new(0, 8), Parent = btn })
    btn.MouseButton1Click:Connect(function()
        State.capturing = true
        btn.Text = text .. ": press a key"
        State.captureTarget = function(kc)
            setKey(kc)
            btn.Text = text .. ": " .. kc.Name
        end
    end)
    return btn
end

local function makeAction(parent, text, callback, color)
    local b = new("TextButton", {
        Size = UDim2.new(1, -24, 0, 30),
        BackgroundColor3 = color or ACCENT,
        Text = text,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = C3(255, 255, 255),
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Parent = parent
    })
    corner(b, 6)
    b.MouseEnter:Connect(function() tw(b, 0.12, { BackgroundColor3 = color and PANEL3 or ACCENTD }) end)
    b.MouseLeave:Connect(function() tw(b, 0.12, { BackgroundColor3 = color or ACCENT }) end)
    b.MouseButton1Click:Connect(callback)
    return b
end

-- ==================== EXTERNAL BUTTONS ====================
local extBar = new("Frame", {
    Size = UDim2.new(0, 104, 0, 0),
    Position = UDim2.new(0, 18, 0.5, 44),
    BackgroundTransparency = 1,
    AutomaticSize = Enum.AutomaticSize.Y,
    Parent = Gui
})
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = extBar })

local extGrip = new("TextLabel", {
    Size = UDim2.new(1, 0, 0, 12),
    BackgroundTransparency = 1,
    Text = "QUICK",
    Font = Enum.Font.GothamBold,
    TextSize = 9,
    TextColor3 = DIM,
    Parent = extBar
})

local Ext = {}

local function extMake(key, label, order)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = PANEL,
        Text = label,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = DIM,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Visible = false,
        LayoutOrder = order,
        Parent = extBar
    })
    corner(b, 9)
    local st = stroke(b, STROKE, 1)
    local dot = new("Frame", {
        Size = UDim2.new(0, 6, 0, 6),
        Position = UDim2.new(0, 8, 0.5, -3),
        BackgroundColor3 = STROKE,
        BorderSizePixel = 0,
        Parent = b
    })
    corner(dot, 3)

    local obj = {}
    function obj:Show(v)
        if v then
            if not b.Visible then
                b.Visible = true
                b.BackgroundTransparency = 1
                tw(b, 0.18, { BackgroundTransparency = 0 })
            end
        else
            b.Visible = false
        end
    end
    function obj:Set(on)
        b.TextColor3 = on and C3(255, 255, 255) or DIM
        b.BackgroundColor3 = on and ACCENT or PANEL
        st.Color = on and ACCENT or STROKE
        dot.BackgroundColor3 = on and C3(255, 255, 255) or STROKE
    end
    Ext[key] = obj
    return b, obj
end

local function extSync(key, flag, on)
    local e = Ext[key]
    if not e then return end
    e:Show(flag)
    e:Set(on)
end

-- ==================== AIM ====================
local function screenFOV(part)
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local sp, onScreen = cam:WorldToViewportPoint(part.Position)
    if not onScreen then return nil end
    local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
    if d > Flags.AimFOV then return nil end
    return d
end

local function nearestTarget()
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local origin = cam.CFrame.Position
    local best, bestScreen = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local part = char:FindFirstChild(Flags.AimPart) or char:FindFirstChild("HumanoidRootPart")
                if part then
                    local worldDist = (part.Position - origin).Magnitude
                    if worldDist <= Flags.AimRange then
                        local screenDist = screenFOV(part)
                        if screenDist and screenDist < bestScreen then
                            bestScreen = screenDist
                            best = part
                        end
                    end
                end
            end
        end
    end
    return best
end

local function aimStep(dt)
    local cam = workspace.CurrentCamera
    if not cam then return end
    local part = nearestTarget()
    if not part then
        State.currentTarget = nil
        return
    end
    State.currentTarget = part
    local goal = CFrame.lookAt(cam.CFrame.Position, part.Position)
    local alpha = math.clamp(dt * (30 / math.max(Flags.AimSmooth, 1)), 0, 1)
    cam.CFrame = cam.CFrame:Lerp(goal, alpha)
end

local function setAim(on, lock)
    Flags.AimEnabled = on
    State.aimLock = (lock and on) or false
    setterFor("AimEnabled", on)
    extSync("aim", Flags.AimButton, on)
end

local AIM_BIND = "KOSOFI_AIM"
pcall(function()
    RunService:UnbindFromRenderStep(AIM_BIND)
end)
RunService:BindToRenderStep(AIM_BIND, Enum.RenderPriority.Camera.Value + 1, function(dt)
    if not Flags.AimEnabled then return end
    if UIS:GetFocusedTextBox() then return end
    aimStep(dt)
end)

UIS.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if State.capturing then
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        State.capturing = false
        if State.captureTarget then
            State.captureTarget(input.KeyCode)
            State.captureTarget = nil
        end
        return
    end
    if input.KeyCode == Flags.AimKey and not UIS:GetFocusedTextBox() then
        setAim(true, false)
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.KeyCode == Flags.AimKey and not State.aimLock then
        setAim(false, false)
    end
end)

-- ==================== AUTO V4 ====================
local function v4Press()
    local keyName = Flags.V4Key.Name
    local ok = pcall(function()
        keypress(keyName)
        task.wait(0.08)
        keyrelease(keyName)
    end)
    if not ok then
        pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendKeyEvent(true, Flags.V4Key, false, game)
            task.wait(0.08)
            vim:SendKeyEvent(false, Flags.V4Key, false, game)
        end)
    end
end

local function setV4(on)
    Flags.AutoV4 = on
    setterFor("AutoV4", on)
    extSync("v4", Flags.V4Button, on)
    notify("auto v4 " .. (on and "on" or "off"))
end

task.spawn(function()
    while Gui.Parent do
        task.wait(Flags.V4Interval)
        if Flags.AutoV4 then v4Press() end
    end
end)

-- ==================== ESP ====================
local ESPS = {}
local espHooks = {}

local function espRemove(plr)
    local e = ESPS[plr]
    if not e then return end
    if e.bb then e.bb:Destroy() end
    if e.hl then e.hl:Destroy() end
    ESPS[plr] = nil
end

local function espClearAll()
    for plr in pairs(ESPS) do espRemove(plr) end
end

local function espCreate(plr)
    if plr == LP then return end
    local char = plr.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    espRemove(plr)

    local e = { box = {} }
    local col = teamColor(plr)

    local bb = Instance.new("BillboardGui")
    bb.Name = "KOSOFI_ESP"
    bb.Adornee = hrp
    bb.AlwaysOnTop = true
    bb.LightInfluence = 0
    bb.MaxDistance = 2500
    bb.Size = UDim2.new(0, 50, 0, 80)
    bb.Parent = hrp
    e.bb = bb

    local function bar(name, size, pos)
        local f = Instance.new("Frame")
        f.Name = name
        f.BackgroundColor3 = col
        f.BorderSizePixel = 0
        f.Size = size
        f.Position = pos
        f.Parent = bb
        table.insert(e.box, f)
        return f
    end
    bar("Top", UDim2.new(1, 0, 0, 1), UDim2.new(0, 0, 0, 0))
    bar("Bottom", UDim2.new(1, 0, 0, 1), UDim2.new(0, 0, 1, -1))
    bar("Left", UDim2.new(0, 1, 1, 0), UDim2.new(0, 0, 0, 0))
    bar("Right", UDim2.new(0, 1, 1, 0), UDim2.new(1, -1, 0, 0))

    local hpBg = Instance.new("Frame")
    hpBg.Name = "HPBG"
    hpBg.BackgroundColor3 = C3(0, 0, 0)
    hpBg.BorderSizePixel = 0
    hpBg.Size = UDim2.new(0, 4, 1, 0)
    hpBg.Position = UDim2.new(0, -7, 0, 0)
    hpBg.Parent = bb
    e.hpBg = hpBg

    local hpFg = Instance.new("Frame")
    hpFg.Name = "HPFG"
    hpFg.BackgroundColor3 = C3(0, 220, 90)
    hpFg.BorderSizePixel = 0
    hpFg.AnchorPoint = Vector2.new(0, 1)
    hpFg.Position = UDim2.new(0, -7, 1, 0)
    hpFg.Size = UDim2.new(0, 4, 1, 0)
    hpFg.Parent = bb
    e.hpFg = hpFg

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Size = UDim2.new(1, 40, 0, 14)
    nameLbl.Position = UDim2.new(0.5, 0, 0, -16)
    nameLbl.AnchorPoint = Vector2.new(0.5, 0)
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 12
    nameLbl.TextStrokeTransparency = 0
    nameLbl.Text = plr.Name
    nameLbl.TextColor3 = col
    nameLbl.Parent = bb
    e.name = nameLbl

    local distLbl = Instance.new("TextLabel")
    distLbl.BackgroundTransparency = 1
    distLbl.Size = UDim2.new(1, 40, 0, 12)
    distLbl.Position = UDim2.new(0.5, 0, 1, 2)
    distLbl.AnchorPoint = Vector2.new(0.5, 0)
    distLbl.Font = Enum.Font.Gotham
    distLbl.TextSize = 11
    distLbl.TextStrokeTransparency = 0
    distLbl.Text = ""
    distLbl.TextColor3 = col
    distLbl.Parent = bb
    e.dist = distLbl

    local hl = Instance.new("Highlight")
    hl.Name = "KOSOFI_HL"
    hl.Adornee = char
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.FillTransparency = 0.75
    hl.OutlineTransparency = 0
    hl.FillColor = col
    hl.OutlineColor = col
    hl.Parent = char
    e.hl = hl

    ESPS[plr] = e
end

local function espUpdate()
    local cam = workspace.CurrentCamera
    for plr, e in pairs(ESPS) do
        local char = plr.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hrp and hum and hum.Health > 0 and e.bb then
            local col = teamColor(plr)
            local dist = (hrp.Position - cam.CFrame.Position).Magnitude
            local hPx = math.clamp(900 / math.max(dist, 1), 22, 260)
            e.bb.Size = UDim2.new(0, hPx * 0.62, 0, hPx)
            e.bb.Enabled = true

            e.name.Text = plr.Name
            e.name.TextColor3 = col
            e.name.Visible = Flags.NameESP

            e.dist.Text = math.floor(dist) .. "m"
            e.dist.TextColor3 = col
            e.dist.Visible = Flags.DistanceESP

            local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            e.hpFg.Size = UDim2.new(0, 4, frac, 0)
            e.hpBg.Visible = Flags.HealthESP
            e.hpFg.Visible = Flags.HealthESP

            for _, f in ipairs(e.box) do
                f.BackgroundColor3 = col
                f.Visible = Flags.BoxESP
            end

            if e.hl then
                e.hl.FillColor = col
                e.hl.OutlineColor = col
                e.hl.Enabled = Flags.ESPHighlight
            end
        else
            if e.bb then e.bb.Enabled = false end
            if e.hl then e.hl.Enabled = false end
        end
    end
end

local function espRefreshAll()
    espClearAll()
    for _, plr in ipairs(Players:GetPlayers()) do
        espCreate(plr)
    end
end

local function startESP()
    if State.espConn then return end
    espRefreshAll()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            espHooks[plr] = plr.CharacterAdded:Connect(function()
                task.wait(0.8)
                if Flags.ESPEnabled then espCreate(plr) end
            end)
        end
    end
    State.espConn = RunService.Heartbeat:Connect(espUpdate)
end

local function stopESP()
    if State.espConn then
        State.espConn:Disconnect()
        State.espConn = nil
    end
    for _, c in pairs(espHooks) do
        if c then c:Disconnect() end
    end
    table.clear(espHooks)
    espClearAll()
end

Players.PlayerAdded:Connect(function(plr)
    if Flags.ESPEnabled then
        espHooks[plr] = plr.CharacterAdded:Connect(function()
            task.wait(0.8)
            if Flags.ESPEnabled then espCreate(plr) end
        end)
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    espRemove(plr)
    if State.selected == plr then State.selected = nil end
    if espHooks[plr] then
        espHooks[plr]:Disconnect()
        espHooks[plr] = nil
    end
end)

-- ==================== TELEPORT ====================
local function tpOffset()
    return CFrame.new(0, 0, -Flags.TPDistance)
end

local function teleportTo(plr)
    if not plr or plr == LP then return end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local tchar = plr.Character
    local thrp = tchar and tchar:FindFirstChild("HumanoidRootPart")
    if not hrp or not thrp then
        notify("can't reach " .. (plr and plr.Name or "?"))
        return
    end
    local dest = thrp.CFrame * tpOffset()
    pcall(function() char:PivotTo(dest) end)
    hrp.CFrame = dest
    task.delay(0.15, function()
        local c2 = LP.Character
        local h2 = c2 and c2:FindFirstChild("HumanoidRootPart")
        if h2 and (h2.Position - dest.Position).Magnitude > 4 then
            pcall(function() c2:PivotTo(dest) end)
            h2.CFrame = dest
        end
    end)
    notify("tp -> " .. plr.Name)
end

local function nearestPlayer()
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local best, bestDist = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local pc = plr.Character
            local phrp = pc and pc:FindFirstChild("HumanoidRootPart")
            local phum = pc and pc:FindFirstChildOfClass("Humanoid")
            if phrp and phum and phum.Health > 0 then
                local d = (phrp.Position - hrp.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    best = plr
                end
            end
        end
    end
    if best then
        teleportTo(best)
    else
        notify("no players found")
    end
end

local function tpQuick()
    if State.selected then
        teleportTo(State.selected)
    else
        nearestPlayer()
    end
end

local function setTPButton(on)
    Flags.TPButton = on
    extSync("tp", on, false)
end

-- ==================== FRUIT ====================
local FRUITS = {
    "Rocket", "Spin", "Chop", "Spring", "Bomb", "Smoke", "Spike", "Flame",
    "Falcon", "Ice", "Sand", "Dark", "Diamond", "Light", "Rubber", "Barrier",
    "Ghost", "Magma", "Door", "Quake", "Human", "Bird", "Love", "Spider",
    "Sound", "Phoenix", "Portal", "Rumble", "Pain", "Blizzard", "Gravity",
    "Mammoth", "T-Rex", "Dough", "Shadow", "Venom", "Control", "Spirit",
    "Dragon", "Leopard", "Kitsune", "Yeti", "Gas", "Fruit",
}
local FruitTags = {}

local function fruitCheck(inst)
    if not Flags.FruitESP then return end
    if FruitTags[inst] then return end
    if not inst:IsDescendantOf(Workspace) then return end
    local name = inst.Name
    local hit = false
    for _, f in ipairs(FRUITS) do
        if name:find(f) then hit = true break end
    end
    if not hit then return end
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.new(0, 140, 0, 30)
    bb.AlwaysOnTop = true
    bb.LightInfluence = 0
    bb.StudsOffset = Vector3.new(0, 2, 0)
    bb.Parent = inst
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = name
    lbl.TextColor3 = C3(255, 220, 60)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 13
    lbl.TextStrokeTransparency = 0
    lbl.Parent = bb
    FruitTags[inst] = bb
end

local function fruitStop()
    if State.fruitConn then
        State.fruitConn:Disconnect()
        State.fruitConn = nil
    end
    for inst, bb in pairs(FruitTags) do
        if bb then bb:Destroy() end
    end
    table.clear(FruitTags)
end

local function fruitApply()
    fruitStop()
    if not Flags.FruitESP then return end
    for _, inst in ipairs(Workspace:GetDescendants()) do
        if inst:IsA("Tool") or inst:IsA("Model") then fruitCheck(inst) end
    end
    State.fruitConn = Workspace.DescendantAdded:Connect(function(inst)
        if inst:IsA("Tool") or inst:IsA("Model") then
            task.defer(fruitCheck, inst)
        end
    end)
end

-- ==================== SPEED ====================
local function stopSpeed()
    if State.speedConn then
        State.speedConn:Disconnect()
        State.speedConn = nil
    end
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function() hum.WalkSpeed = 16 end)
    end
end

local function startSpeed()
    if State.speedConn then return end
    State.speedConn = RunService.RenderStepped:Connect(function()
        if not Flags.SpeedEnabled then return end
        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.WalkSpeed ~= Flags.Speed then
            hum.WalkSpeed = Flags.Speed
        end
    end)
end

-- ==================== FLY ====================
local function stopFly()
    State.flyActive = false
    if State.flyConn then
        State.flyConn:Disconnect()
        State.flyConn = nil
    end
    if State.flyBV then State.flyBV:Destroy() State.flyBV = nil end
    if State.flyBG then State.flyBG:Destroy() State.flyBG = nil end
end

local function startFly()
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    stopFly()
    State.flyActive = true
    local bv = Instance.new("BodyVelocity")
    bv.Name = "KOSOFI_FLY"
    bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    bv.Velocity = Vector3.zero
    bv.Parent = hrp
    State.flyBV = bv
    local bg = Instance.new("BodyGyro")
    bg.Name = "KOSOFI_GYRO"
    bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
    bg.P = 1e4
    bg.D = 100
    bg.Parent = hrp
    State.flyBG = bg
    State.flyConn = RunService.RenderStepped:Connect(function()
        if not State.flyActive then return end
        local cam = workspace.CurrentCamera
        local hum = char:FindFirstChildOfClass("Humanoid")
        local dir = hum and hum.MoveDirection or Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir = dir - Vector3.new(0, 1, 0) end
        if dir.Magnitude > 0 then
            bv.Velocity = dir.Unit * Flags.FlySpeed
        else
            bv.Velocity = Vector3.zero
        end
        bg.CFrame = cam.CFrame
    end)
end

LP.CharacterAdded:Connect(function()
    task.wait(1.2)
    if Flags.Fly then startFly() end
    if Flags.SpeedEnabled then startSpeed() end
end)

-- ==================== GRAPHICS ====================
local LG = { conns = {}, props = {} }
local FBOrig = {
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    Brightness = Lighting.Brightness,
}
local FogOrig = { End = Lighting.FogEnd, Start = Lighting.FogStart, Color = Lighting.FogColor }

local function lgRecord(inst, prop, value)
    local t = LG.props[inst]
    if not t then
        t = {}
        LG.props[inst] = t
    end
    if t[prop] == nil then t[prop] = value end
end

local function lgProcess(inst)
    if inst:IsA("BasePart") then
        lgRecord(inst, "Material", inst.Material)
        lgRecord(inst, "Reflectance", inst.Reflectance)
        inst.Material = Enum.Material.SmoothPlastic
        inst.Reflectance = 0
    elseif inst:IsA("Decal") or inst:IsA("Texture") then
        lgRecord(inst, "Transparency", inst.Transparency)
        inst.Transparency = 1
    elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Smoke")
        or inst:IsA("Fire") or inst:IsA("Sparkles") then
        lgRecord(inst, "Enabled", inst.Enabled)
        inst.Enabled = false
    elseif inst:IsA("Atmosphere") or inst:IsA("Clouds") or inst:IsA("Sky")
        or inst:IsA("BloomEffect") or inst:IsA("BlurEffect") or inst:IsA("SunRaysEffect")
        or inst:IsA("DepthOfFieldEffect") then
        lgRecord(inst, "Enabled", inst.Enabled)
        inst.Enabled = false
    elseif inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then
        lgRecord(inst, "Enabled", inst.Enabled)
        inst.Enabled = false
    end
end

local function lgApply()
    if not Flags.LowGFX then return end
    for _, inst in ipairs(Workspace:GetDescendants()) do lgProcess(inst) end
    LG.conns[#LG.conns + 1] = Workspace.DescendantAdded:Connect(lgProcess)
    pcall(function() settings().Rendering.QualityLevel = 1 end)
    pcall(function() Lighting.GlobalShadows = false end)
end

local function lgRestore()
    for _, c in ipairs(LG.conns) do
        if c then c:Disconnect() end
    end
    table.clear(LG.conns)
    for inst, props in pairs(LG.props) do
        if inst and inst.Parent then
            for prop, value in pairs(props) do
                pcall(function() inst[prop] = value end)
            end
        end
    end
    table.clear(LG.props)
    pcall(function() settings().Rendering.QualityLevel = 2 end)
    pcall(function() Lighting.GlobalShadows = true end)
end

local function applyFullbright(on)
    if on then
        Lighting.Ambient = C3(255, 255, 255)
        Lighting.OutdoorAmbient = C3(255, 255, 255)
        Lighting.Brightness = 3
    else
        Lighting.Ambient = FBOrig.Ambient
        Lighting.OutdoorAmbient = FBOrig.OutdoorAmbient
        Lighting.Brightness = FBOrig.Brightness
    end
end

local function applyNoFog(on)
    if on then
        Lighting.FogEnd = 1e5
        Lighting.FogStart = 1e5
    else
        Lighting.FogEnd = FogOrig.End
        Lighting.FogStart = FogOrig.Start
        Lighting.FogColor = FogOrig.Color
    end
end

-- ==================== COMBOS ====================
local comboScroll
local function combosRefresh()
    if not comboScroll then return end
    for _, c in ipairs(comboScroll:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    for i, name in ipairs(Combos) do
        local row = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 26),
            BackgroundColor3 = PANEL2,
            TextColor3 = TXT,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            Text = "  " .. name,
            TextXAlignment = Enum.TextXAlignment.Left,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            LayoutOrder = i,
            Parent = comboScroll
        })
        corner(row, 5)
        row.MouseButton1Click:Connect(function()
            local seq = ComboSeq[name]
            if not seq or seq == "" or not Flags.AutoCombo then return end
            task.spawn(function()
                for token in seq:gmatch("[^,]+") do
                    local key = token:gsub("%s", "")
                    if key ~= "" then
                        pcall(function() keypress(key) end)
                        task.wait(0.12)
                        pcall(function() keyrelease(key) end)
                        task.wait(0.06)
                    end
                end
            end)
        end)
        local edit = new("TextButton", {
            Size = UDim2.new(0, 40, 1, 0),
            Position = UDim2.new(1, -72, 0, 0),
            BackgroundColor3 = ACCENTD,
            Text = "EDIT",
            Font = Enum.Font.GothamBold,
            TextSize = 10,
            TextColor3 = C3(255, 255, 255),
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Parent = row
        })
        corner(edit, 5)
        edit.MouseButton1Click:Connect(function()
            if editorRef then editorRef:Destroy() end
            local win, _, _, b = createWindow("EDIT: " .. name, 300, 150)
            editorRef = win
            local box = new("TextBox", {
                Size = UDim2.new(1, -24, 0, 30),
                BackgroundColor3 = BG,
                TextColor3 = TXT,
                Font = Enum.Font.Gotham,
                TextSize = 12,
                BorderSizePixel = 0,
                Text = ComboSeq[name] or "",
                PlaceholderText = "Z,X,C",
                Parent = b
            })
            corner(box, 5)
            stroke(box, STROKE, 1)
            new("UIPadding", { PaddingLeft = UDim.new(0, 8), Parent = box })
            local save = new("TextButton", {
                Size = UDim2.new(1, -24, 0, 28),
                BackgroundColor3 = ACCENT,
                Text = "SAVE",
                Font = Enum.Font.GothamBold,
                TextSize = 12,
                TextColor3 = C3(255, 255, 255),
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Parent = b
            })
            corner(save, 5)
            save.MouseButton1Click:Connect(function()
                ComboSeq[name] = box.Text
                notify("saved: " .. name)
                win:Destroy()
                editorRef = nil
            end)
        end)
        local del = new("TextButton", {
            Size = UDim2.new(0, 26, 1, 0),
            Position = UDim2.new(1, -28, 0, 0),
            BackgroundColor3 = C3(120, 30, 30),
            Text = "X",
            Font = Enum.Font.GothamBold,
            TextSize = 10,
            TextColor3 = C3(255, 255, 255),
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Parent = row
        })
        corner(del, 5)
        del.MouseButton1Click:Connect(function()
            table.remove(Combos, i)
            ComboSeq[name] = nil
            combosRefresh()
        end)
    end
end

-- ==================== MAIN WINDOW ====================
local window, titleBar, closeBtn, body = createWindow("KOSOFI HUB", 400, 400)
hubWindowRef = window

local tabBar = new("Frame", {
    Size = UDim2.new(1, 0, 0, 26),
    BackgroundTransparency = 1,
    Parent = body
})
new("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 4),
    Parent = tabBar
})

local pageHolder = new("Frame", {
    Size = UDim2.new(1, 0, 1, -32),
    Position = UDim2.new(0, 0, 0, 32),
    BackgroundTransparency = 1,
    Parent = body
})

local pages = {}
local function makePage()
    local p = new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = ACCENT,
        Visible = false,
        Parent = pageHolder
    })
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = p })
    return p
end

local function addTab(name)
    local btn = new("TextButton", {
        Size = UDim2.new(0, 68, 1, 0),
        BackgroundColor3 = PANEL,
        Text = name,
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = DIM,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Parent = tabBar
    })
    corner(btn, 6)
    local page = makePage()
    pages[name] = { btn = btn, page = page }
    btn.MouseButton1Click:Connect(function()
        for n, v in pairs(pages) do
            local active = n == name
            v.page.Visible = active
            v.btn.BackgroundColor3 = active and ACCENT or PANEL
            v.btn.TextColor3 = active and C3(255, 255, 255) or DIM
        end
        if name == "TELEPORT" and tpRefresh then tpRefresh() end
    end)
    return page
end

local homePage = addTab("HOME")
local aimPage = addTab("AIM")
local movePage = addTab("MOVE")
local tpPage = addTab("TELEPORT")
local setPage = addTab("SETTINGS")

-- ---- HOME ----
sectionLabel(homePage, "Quick Toggles")
local _, sAimHome = makeToggle(homePage, "AIMBOT", false, function(on) setAim(on, true) end)
registerSetter("AimEnabled", sAimHome)

makeToggle(homePage, "PLAYER ESP", false, function(on)
    Flags.ESPEnabled = on
    if on then startESP() else stopESP() end
end)
makeToggle(homePage, "FLY", false, function(on)
    Flags.Fly = on
    if on then startFly() else stopFly() end
end)
makeToggle(homePage, "SPEED", false, function(on)
    Flags.SpeedEnabled = on
    if on then startSpeed() else stopSpeed() end
end)
makeToggle(homePage, "SHOW HUD", true, function(on)
    Flags.HUD = on
    if hudWindowRef then hudWindowRef.Visible = on and window.Visible end
end)
sectionLabel(homePage, "Info")
new("TextLabel", {
    Size = UDim2.new(1, -24, 0, 44),
    BackgroundColor3 = PANEL,
    TextColor3 = DIM,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextWrapped = true,
    Text = "  ESP is red for pirates, blue for marines, white for neutral. Quick buttons appear outside the hub when you enable them.",
    TextXAlignment = Enum.TextXAlignment.Left,
    BorderSizePixel = 0,
    Parent = homePage
})

-- ---- AIM ----
sectionLabel(aimPage, "Aimbot")
local _, sAimPage = makeToggle(aimPage, "AIMBOT", false, function(on) setAim(on, true) end)
registerSetter("AimEnabled", sAimPage)

State.aimKeyBtn = makeKeyBox(aimPage, "AIM KEY", function() return Flags.AimKey end, function(kc)
    Flags.AimKey = kc
end)
makeNumBox(aimPage, "SMOOTH", Flags.AimSmooth, function(n) Flags.AimSmooth = n end)
makeNumBox(aimPage, "RANGE", Flags.AimRange, function(n) Flags.AimRange = n end)

sectionLabel(aimPage, "Field Of View")
makeToggle(aimPage, "FOV CIRCLE", Flags.FOVCircle, function(on) setFOVCircle(on) end)
makeNumBox(aimPage, "FOV RADIUS", Flags.AimFOV, function(n)
    Flags.AimFOV = math.clamp(n, 20, 1200)
    updateFOV()
end)
new("TextLabel", {
    Size = UDim2.new(1, -24, 0, 44),
    BackgroundTransparency = 1,
    TextColor3 = DIM,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextWrapped = true,
    Text = "  The ring shows where the aimbot can lock. Only players whose head sits inside the circle get targeted. Circle off = the radius still applies, it is just hidden.",
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = aimPage
})

sectionLabel(aimPage, "Targeting")
State.aimPartBtn = new("TextButton", {
    Size = UDim2.new(1, -24, 0, 28),
    BackgroundColor3 = PANEL,
    Text = "AIM PART: " .. Flags.AimPart,
    TextColor3 = TXT,
    Font = Enum.Font.Gotham,
    TextSize = 12,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = aimPage
})
corner(State.aimPartBtn, 6)
stroke(State.aimPartBtn, STROKE, 1)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), Parent = State.aimPartBtn })
State.aimPartBtn.MouseButton1Click:Connect(function()
    local parts = { "HumanoidRootPart", "Head", "UpperTorso", "LowerTorso" }
    local idx = 1
    for i, v in ipairs(parts) do
        if v == Flags.AimPart then idx = i end
    end
    idx = idx % #parts + 1
    Flags.AimPart = parts[idx]
    State.aimPartBtn.Text = "AIM PART: " .. Flags.AimPart
end)

sectionLabel(aimPage, "Quick Button")
makeToggle(aimPage, "SHOW AIM BUTTON", Flags.AimButton, function(on)
    Flags.AimButton = on
    extSync("aim", on, Flags.AimEnabled)
end)

State.aimTargetLbl = new("TextLabel", {
    Size = UDim2.new(1, -24, 0, 20),
    BackgroundTransparency = 1,
    Text = "TARGET: -",
    TextColor3 = GREEN,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = aimPage
})

-- ---- MOVE ----
sectionLabel(movePage, "Auto V4")
local _, sV4 = makeToggle(movePage, "AUTO USE V4", false, function(on) setV4(on) end)
registerSetter("AutoV4", sV4)
makeKeyBox(movePage, "V4 KEY", function() return Flags.V4Key end, function(kc)
    Flags.V4Key = kc
end)
makeNumBox(movePage, "V4 INTERVAL", Flags.V4Interval, function(n) Flags.V4Interval = n end)
makeToggle(movePage, "SHOW V4 BUTTON", Flags.V4Button, function(on)
    Flags.V4Button = on
    extSync("v4", on, Flags.AutoV4)
end)
new("TextLabel", {
    Size = UDim2.new(1, -24, 0, 44),
    BackgroundTransparency = 1,
    TextColor3 = DIM,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextWrapped = true,
    Text = "  Fires the V4 key on a loop. Set the key to whatever your race ability is bound to, and raise the interval if it overlaps.",
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = movePage
})

sectionLabel(movePage, "Flight")
makeToggle(movePage, "FLY", false, function(on)
    Flags.Fly = on
    if on then startFly() else stopFly() end
end)
makeNumBox(movePage, "FLY SPEED", Flags.FlySpeed, function(n) Flags.FlySpeed = n end)
sectionLabel(movePage, "Speed")
makeToggle(movePage, "SPEED", false, function(on)
    Flags.SpeedEnabled = on
    if on then startSpeed() else stopSpeed() end
end)
makeNumBox(movePage, "WALKSPEED", Flags.Speed, function(n) Flags.Speed = n end)
new("TextLabel", {
    Size = UDim2.new(1, -24, 0, 30),
    BackgroundTransparency = 1,
    TextColor3 = DIM,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextWrapped = true,
    Text = "  16 is vanilla. 40-60 is safe. Above 90 may rubber-band.",
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = movePage
})

-- ---- TELEPORT ----
sectionLabel(tpPage, "Teleport")
makeAction(tpPage, "TELEPORT TO NEAREST PLAYER", nearestPlayer)
makeToggle(tpPage, "SHOW TP BUTTON", Flags.TPButton, function(on) setTPButton(on) end)
makeNumBox(tpPage, "LAND DISTANCE", Flags.TPDistance, function(n) Flags.TPDistance = n end)
sectionLabel(tpPage, "Players In Server")
local tpScroll = new("ScrollingFrame", {
    Size = UDim2.new(1, -24, 0, 190),
    BackgroundColor3 = PANEL,
    BorderSizePixel = 0,
    ScrollBarThickness = 2,
    ScrollBarImageColor3 = ACCENT,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    Parent = tpPage
})
corner(tpScroll, 6)
stroke(tpScroll, STROKE, 1)
new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tpScroll })

function tpRefresh()
    for _, c in ipairs(tpScroll:GetChildren()) do
        if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
    end
    local list = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
            table.insert(list, plr)
        end
    end
    table.sort(list, function(a, b) return a.Name:lower() < b.Name:lower() end)
    if #list == 0 then
        new("TextLabel", {
            Size = UDim2.new(1, 0, 0, 24),
            BackgroundTransparency = 1,
            Text = "  no players",
            TextColor3 = DIM,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = tpScroll
        })
        return
    end
    for i, plr in ipairs(list) do
        local teamName = plr.Team and plr.Team.Name or "none"
        local row = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 26),
            BackgroundColor3 = PANEL2,
            TextColor3 = teamColor(plr),
            Font = Enum.Font.Gotham,
            TextSize = 12,
            Text = "  " .. plr.Name .. "   [" .. teamName .. "]",
            TextXAlignment = Enum.TextXAlignment.Left,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            LayoutOrder = i,
            Parent = tpScroll
        })
        corner(row, 5)
        row.MouseButton1Click:Connect(function()
            State.selected = plr
            teleportTo(plr)
        end)
    end
end

Players.PlayerAdded:Connect(function() task.defer(tpRefresh) end)
Players.PlayerRemoving:Connect(function() task.defer(tpRefresh) end)

-- ---- SETTINGS ----
sectionLabel(setPage, "ESP")
makeToggle(setPage, "PLAYER ESP", false, function(on)
    Flags.ESPEnabled = on
    if on then startESP() else stopESP() end
end)
makeToggle(setPage, "TEAM COLORS", Flags.TeamColors, function(on) Flags.TeamColors = on end)
makeToggle(setPage, "HIGHLIGHT", Flags.ESPHighlight, function(on) Flags.ESPHighlight = on end)
makeToggle(setPage, "BOX", Flags.BoxESP, function(on) Flags.BoxESP = on end)
makeToggle(setPage, "NAME", Flags.NameESP, function(on) Flags.NameESP = on end)
makeToggle(setPage, "HEALTH", Flags.HealthESP, function(on) Flags.HealthESP = on end)
makeToggle(setPage, "DISTANCE", Flags.DistanceESP, function(on) Flags.DistanceESP = on end)

sectionLabel(setPage, "Fruit")
makeToggle(setPage, "FRUIT ESP", false, function(on)
    Flags.FruitESP = on
    fruitApply()
end)

sectionLabel(setPage, "Graphics")
makeToggle(setPage, "FULLBRIGHT", false, function(on)
    Flags.FullBright = on
    applyFullbright(on)
end)
makeToggle(setPage, "NO FOG", false, function(on)
    Flags.NoFog = on
    applyNoFog(on)
end)
makeToggle(setPage, "LOW GFX", false, function(on)
    Flags.LowGFX = on
    if on then lgApply() else lgRestore() end
end)

sectionLabel(setPage, "Combos")
makeToggle(setPage, "AUTO RUN", true, function(on) Flags.AutoCombo = on end)
local comboNameBox = new("TextBox", {
    Size = UDim2.new(1, -24, 0, 30),
    BackgroundColor3 = PANEL,
    TextColor3 = TXT,
    Font = Enum.Font.Gotham,
    TextSize = 12,
    BorderSizePixel = 0,
    Text = "",
    PlaceholderText = "combo name",
    Parent = setPage
})
corner(comboNameBox, 6)
stroke(comboNameBox, STROKE, 1)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), Parent = comboNameBox })
local comboAdd = new("TextButton", {
    Size = UDim2.new(1, -24, 0, 26),
    BackgroundColor3 = PANEL2,
    Text = "+ ADD COMBO",
    Font = Enum.Font.Gotham,
    TextSize = 12,
    TextColor3 = TXT,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Parent = setPage
})
corner(comboAdd, 6)
comboScroll = new("ScrollingFrame", {
    Size = UDim2.new(1, -24, 0, 120),
    BackgroundColor3 = PANEL,
    BorderSizePixel = 0,
    ScrollBarThickness = 2,
    ScrollBarImageColor3 = ACCENT,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    Parent = setPage
})
corner(comboScroll, 6)
stroke(comboScroll, STROKE, 1)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = comboScroll })
comboAdd.MouseButton1Click:Connect(function()
    local name = comboNameBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return end
    table.insert(Combos, name)
    ComboSeq[name] = ""
    comboNameBox.Text = ""
    combosRefresh()
    notify("combo added: " .. name)
end)
combosRefresh()

sectionLabel(setPage, "Hub")
local sizeLarge = false
local sizeBtn = new("TextButton", {
    Size = UDim2.new(1, -24, 0, 28),
    BackgroundColor3 = PANEL,
    Text = "HUB SIZE: SMALL",
    TextColor3 = TXT,
    Font = Enum.Font.Gotham,
    TextSize = 12,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = setPage
})
corner(sizeBtn, 6)
stroke(sizeBtn, STROKE, 1)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), Parent = sizeBtn })
sizeBtn.MouseButton1Click:Connect(function()
    sizeLarge = not sizeLarge
    sizeBtn.Text = "HUB SIZE: " .. (sizeLarge and "LARGE" or "SMALL")
    local target = sizeLarge and UDim2.new(0, 560, 0, 470) or UDim2.new(0, 400, 0, 400)
    tw(window, 0.22, { Size = target })
end)

local cfgRow = new("Frame", { Size = UDim2.new(1, -24, 0, 28), BackgroundTransparency = 1, Parent = setPage })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = cfgRow })
local exportBtn = new("TextButton", {
    Size = UDim2.new(0.5, -3, 1, 0),
    BackgroundColor3 = PANEL2,
    Text = "EXPORT",
    Font = Enum.Font.Gotham,
    TextSize = 12,
    TextColor3 = TXT,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Parent = cfgRow
})
corner(exportBtn, 6)
local importBtn = new("TextButton", {
    Size = UDim2.new(0.5, -3, 1, 0),
    BackgroundColor3 = PANEL2,
    Text = "IMPORT",
    Font = Enum.Font.Gotham,
    TextSize = 12,
    TextColor3 = TXT,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Parent = cfgRow
})
corner(importBtn, 6)
local unloadBtn = new("TextButton", {
    Size = UDim2.new(1, -24, 0, 30),
    BackgroundColor3 = C3(120, 30, 30),
    Text = "UNLOAD",
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = C3(255, 255, 255),
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Parent = setPage
})
corner(unloadBtn, 6)

pages.HOME.page.Visible = true
pages.HOME.btn.BackgroundColor3 = ACCENT
pages.HOME.btn.TextColor3 = C3(255, 255, 255)
tpRefresh()

-- ==================== HUD ====================
local hudWindowRef, hudTitleBar, hudClose
local hudFps, hudPing, hudTime, hudJob, hudPos, hudHp

local function buildHUD()
    local win, tb, cb, hbody = createWindow("INFO", 200, 170)
    hudWindowRef = win
    hudTitleBar = tb
    hudClose = cb
    local offset = 0
    local function hudLine(name)
        local lbl = new("TextLabel", {
            Size = UDim2.new(1, 0, 0, 18),
            Position = UDim2.new(0, 0, 0, offset),
            BackgroundTransparency = 1,
            Text = name .. ": -",
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextColor3 = TXT,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = hbody
        })
        offset = offset + 20
        return lbl
    end
    hudFps = hudLine("FPS")
    hudPing = hudLine("PING")
    hudTime = hudLine("TIME")
    hudJob = hudLine("SERVER")
    hudPos = hudLine("POS")
    hudHp = hudLine("HEALTH")
    cb.MouseButton1Click:Connect(function()
        Flags.HUD = false
        win.Visible = false
    end)
    win.Visible = Flags.HUD and window.Visible
end

buildHUD()

window:GetPropertyChangedSignal("Visible").Connect(function()
    if hudWindowRef then hudWindowRef.Visible = Flags.HUD and window.Visible end
end)

-- ==================== CONFIG IO ====================
local function serialize()
    local out = { "-- KOSOFI CONFIG" }
    for k, v in pairs(Flags) do
        local t = typeof(v)
        if t == "boolean" then
            out[#out + 1] = k .. "=b|" .. tostring(v)
        elseif t == "number" then
            out[#out + 1] = k .. "=n|" .. tostring(v)
        elseif t == "EnumItem" then
            out[#out + 1] = k .. "=e|" .. tostring(v.EnumType):gsub("Enum%.", "") .. "|" .. v.Name
        elseif t == "Color3" then
            out[#out + 1] = k .. "=c|" .. v.R .. "|" .. v.G .. "|" .. v.B
        elseif t == "string" then
            out[#out + 1] = k .. "=s|" .. v
        end
    end
    return table.concat(out, "\n")
end

local function deserialize(text)
    local applied = 0
    for line in text:gmatch("[^\n]+") do
        local k, rest = line:match("^(%w+)=(.*)$")
        if k and Flags[k] ~= nil then
            local parts = {}
            for p in rest:gmatch("[^|]+") do parts[#parts + 1] = p end
            local kind = parts[1]
            local ok = false
            if kind == "b" then
                Flags[k] = parts[2] == "true"
                ok = true
            elseif kind == "n" then
                local n = tonumber(parts[2])
                if n then Flags[k] = n ok = true end
            elseif kind == "e" then
                local enumType, name = Enum[parts[2]], parts[3]
                if enumType and name and enumType[name] then Flags[k] = enumType[name] ok = true end
            elseif kind == "c" then
                local r, g, b = tonumber(parts[2]), tonumber(parts[3]), tonumber(parts[4])
                if r and g and b then Flags[k] = Color3.new(r, g, b) ok = true end
            elseif kind == "s" then
                Flags[k] = parts[2] or ""
                ok = true
            end
            if ok then applied = applied + 1 end
        end
    end
    return applied
end

local function syncAll()
    applyFullbright(Flags.FullBright)
    applyNoFog(Flags.NoFog)
    if Flags.LowGFX then lgApply() else lgRestore() end
    if Flags.Fly then startFly() else stopFly() end
    if Flags.SpeedEnabled then startSpeed() else stopSpeed() end
    if Flags.ESPEnabled then startESP() else stopESP() end
    fruitApply()
    if hudWindowRef then hudWindowRef.Visible = Flags.HUD and window.Visible end
    if State.aimKeyBtn then State.aimKeyBtn.Text = "AIM KEY: " .. Flags.AimKey.Name end
    if State.aimPartBtn then State.aimPartBtn.Text = "AIM PART: " .. Flags.AimPart end
    setterFor("AimEnabled", Flags.AimEnabled)
    setterFor("AutoV4", Flags.AutoV4)
    extSync("aim", Flags.AimButton, Flags.AimEnabled)
    extSync("v4", Flags.V4Button, Flags.AutoV4)
    extSync("tp", Flags.TPButton, false)
    updateFOV()
end

function openExportFn()
    local win, _, _, b = createWindow("EXPORT", 340, 260)
    local box = new("TextBox", {
        Size = UDim2.new(1, -24, 1, -70),
        BackgroundColor3 = BG,
        TextColor3 = C3(200, 200, 200),
        Font = Enum.Font.Code,
        TextSize = 11,
        BorderSizePixel = 0,
        ClearTextOnFocus = false,
        MultiLine = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Text = serialize(),
        Parent = b
    })
    corner(box, 6)
    stroke(box, STROKE, 1)
    new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), Parent = box })
    local copy = new("TextButton", {
        Size = UDim2.new(1, -24, 0, 28),
        BackgroundColor3 = ACCENT,
        Text = "COPY",
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = C3(255, 255, 255),
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Parent = b
    })
    corner(copy, 6)
    copy.MouseButton1Click:Connect(function()
        if setclipboard then
            pcall(function() setclipboard(box.Text) end)
            notify("copied")
        else
            box:CaptureFocus()
        end
        win:Destroy()
    end)
end

function openImportFn()
    local win, _, _, b = createWindow("IMPORT", 340, 240)
    local box = new("TextBox", {
        Size = UDim2.new(1, -24, 1, -70),
        BackgroundColor3 = BG,
        TextColor3 = C3(200, 200, 200),
        Font = Enum.Font.Code,
        TextSize = 11,
        BorderSizePixel = 0,
        ClearTextOnFocus = false,
        MultiLine = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Text = "",
        PlaceholderText = "paste config",
        Parent = b
    })
    corner(box, 6)
    stroke(box, STROKE, 1)
    new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), Parent = box })
    local apply = new("TextButton", {
        Size = UDim2.new(1, -24, 0, 28),
        BackgroundColor3 = ACCENT,
        Text = "APPLY",
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = C3(255, 255, 255),
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Parent = b
    })
    corner(apply, 6)
    apply.MouseButton1Click:Connect(function()
        local n = deserialize(box.Text)
        syncAll()
        notify("applied " .. n)
        win:Destroy()
    end)
end

exportBtn.MouseButton1Click:Connect(function() openExportFn() end)
importBtn.MouseButton1Click:Connect(function() openImportFn() end)

-- ==================== FLOATING BUTTONS ====================
local function makeFloating(label, yPos, textColor, onClick)
    local btn = new("TextButton", {
        Size = UDim2.new(0, 50, 0, 50),
        Position = UDim2.new(0, 18, yPos, 0),
        BackgroundColor3 = PANEL,
        Text = label,
        Font = Enum.Font.GothamBold,
        TextSize = 18,
        TextColor3 = textColor,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Parent = Gui
    })
    corner(btn, 25)
    stroke(btn, textColor, 1.5)

    local dragging, start, base, moved
    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            start = input.Position
            base = btn.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if not moved and onClick then onClick() end
                end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local d = input.Position - start
            if d.Magnitude > 6 then moved = true end
            btn.Position = UDim2.new(base.X.Scale, base.X.Offset + d.X, base.Y.Scale, base.Y.Offset + d.Y)
        end
    end)
    return btn
end

local toggleBtn = makeFloating("K", 0.45, ACCENT, function()
    window.Visible = not window.Visible
    toggleBtn.BackgroundColor3 = window.Visible and ACCENTD or PANEL
    toggleBtn.TextColor3 = window.Visible and C3(255, 255, 255) or ACCENT
end)
toggleBtn.Position = UDim2.new(0, 18, 0.45, -60)

do
    local dragging, start, base
    extGrip.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            start = input.Position
            base = extBar.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local d = input.Position - start
            extBar.Position = UDim2.new(base.X.Scale, base.X.Offset + d.X, base.Y.Scale, base.Y.Offset + d.Y)
        end
    end)
end

local aimExtBtn, aimExt = extMake("aim", "AIM", 1)
aimExtBtn.MouseButton1Click:Connect(function() setAim(not Flags.AimEnabled, true) end)

local tpExtBtn, tpExt = extMake("tp", "TP PLAYER", 2)
tpExtBtn.MouseButton1Click:Connect(tpQuick)

local v4ExtBtn, v4Ext = extMake("v4", "AUTO V4", 3)
v4ExtBtn.MouseButton1Click:Connect(function() setV4(not Flags.AutoV4) end)

local allBtn = makeAction(setPage, "SHOW ALL QUICK BUTTONS", function()
    local on = not (Flags.AimButton and Flags.TPButton and Flags.V4Button)
    Flags.AimButton = on
    Flags.TPButton = on
    Flags.V4Button = on
    extSync("aim", on, Flags.AimEnabled)
    extSync("tp", on, false)
    extSync("v4", on, Flags.AutoV4)
    notify(on and "quick buttons shown" or "quick buttons hidden")
end, PANEL2)

-- ==================== LOOPS ====================
local frames, acc, fpsValue = 0, 0, 60
RunService.RenderStepped:Connect(function(dt)
    frames = frames + 1
    acc = acc + dt
    if acc >= 0.5 then
        fpsValue = math.floor(frames / acc + 0.5)
        frames, acc = 0, 0
    end
    if Flags.FOVCircle then
        fovFrame.Position = UDim2.fromScale(0.5, 0.5)
        fovDot.Position = UDim2.fromScale(0.5, 0.5)
        fovFrame.Visible = true
        fovDot.Visible = true
    else
        fovFrame.Visible = false
        fovDot.Visible = false
    end
end)

local hudAcc = 0
RunService.Heartbeat:Connect(function(dt)
    hudAcc = hudAcc + dt
    if hudAcc < 0.2 then return end
    hudAcc = 0
    if State.aimTargetLbl then
        local t = State.currentTarget
        local plr = t and Players:GetPlayerFromCharacter(t.Parent)
        State.aimTargetLbl.Text = "TARGET: " .. (plr and plr.Name or "-")
    end
    if not hudWindowRef or not hudWindowRef.Visible then return end
    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local ping = 0
    pcall(function()
        ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
    end)
    if hudFps then hudFps.Text = "FPS: " .. fpsValue end
    if hudPing then hudPing.Text = "PING: " .. ping end
    if hudTime then hudTime.Text = "TIME: " .. os.date("%H:%M:%S") end
    if hudJob then hudJob.Text = "SERVER: " .. tostring(game.JobId):sub(1, 8) end
    if hudPos then
        if hrp then
            local p = hrp.Position
            hudPos.Text = string.format("POS: %d, %d, %d", math.floor(p.X), math.floor(p.Y), math.floor(p.Z))
        else
            hudPos.Text = "POS: -"
        end
    end
    if hudHp then
        if hum then
            hudHp.Text = string.format("HEALTH: %d / %d", math.floor(hum.Health), math.floor(hum.MaxHealth))
        else
            hudHp.Text = "HEALTH: -"
        end
    end
end)

UIS.InputBegan:Connect(function(input, gpe)
    if gpe or input.KeyCode ~= Enum.KeyCode.RightShift then return end
    if UIS:GetFocusedTextBox() then return end
    window.Visible = not window.Visible
    toggleBtn.BackgroundColor3 = window.Visible and ACCENTD or PANEL
    toggleBtn.TextColor3 = window.Visible and C3(255, 255, 255) or ACCENT
end)

-- ==================== UNLOAD ====================
local function unload()
    pcall(function() RunService:UnbindFromRenderStep(AIM_BIND) end)
    pcall(fruitStop)
    pcall(stopESP)
    pcall(stopFly)
    pcall(stopSpeed)
    if Flags.LowGFX then pcall(lgRestore) end
    pcall(function() applyFullbright(false) end)
    pcall(function() applyNoFog(false) end)
    for _, o in ipairs(Draws) do
        if o and o.Parent then pcall(function() o:Destroy() end) end
    end
    table.clear(Draws)
    if Gui then Gui:Destroy() end
    if getgenv then getgenv().KOSOFI_LOADED = false end
end

if getgenv then
    getgenv().KOSOFI_LOADED = true
    getgenv().KOSOFI_UNLOAD = unload
else
    _G.KOSOFI_UNLOAD = unload
end

unloadBtn.MouseButton1Click:Connect(unload)

notify("KOSOFI loaded - tap K to open")

extSync("aim", Flags.AimButton, Flags.AimEnabled)
extSync("tp", Flags.TPButton, false)
extSync("v4", Flags.V4Button, Flags.AutoV4)
updateFOV()
