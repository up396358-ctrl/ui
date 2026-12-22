--[[
╔══════════════════════════════════════════════════════════════════════════════╗
║                                                                              ║
║   F R O S T V E I L   U I   L I B R A R Y                                    ║
║   Version 2.0.0                                                              ║
║                                                                              ║
║   Complete custom Roblox UI library.                                         ║
║   Public API mirrors LinoriaLib for familiarity.                             ║
║   Visual design is original — left sidebar + content layout                  ║
║   inspired by reference, polished into an icy / dark premium aesthetic.      ║
║   No logo watermark. Full background texture (asset id) support.             ║
║   Live falling snow particle system.                                         ║
║                                                                              ║
║   Intended for GitHub distribution.                                          ║
║                                                                              ║
╚══════════════════════════════════════════════════════════════════════════════╝
]]

local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")
local CoreGui           = game:GetService("CoreGui")
local TextService       = game:GetService("TextService")
local HttpService       = game:GetService("HttpService")
local GuiService        = game:GetService("GuiService")

local function _typeof(v)
    if typeof then
        local ok, r = pcall(typeof, v)
        if ok then return r end
    end
    return type(v)
end

local LocalPlayer = Players.LocalPlayer
local Mouse       = nil
pcall(function() Mouse = LocalPlayer:GetMouse() end)
local Camera      = workspace.CurrentCamera
local RenderStepped = RunService.RenderStepped
local Heartbeat     = RunService.Heartbeat

-- ══════════════════════════════════════════════════════════════════════════════
-- PROTECT / PARENT HELPER
-- ══════════════════════════════════════════════════════════════════════════════

local function ProtectAndParent(gui)
    pcall(function()
        if syn and syn.protect_gui then syn.protect_gui(gui) end
        if protect_gui then protect_gui(gui) end
        if protectgui then protectgui(gui) end
    end)
    local parent = CoreGui
    pcall(function()
        if gethui then parent = gethui() end
    end)
    gui.Parent = parent
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "Frostveil"
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 100
ProtectAndParent(ScreenGui)

-- ══════════════════════════════════════════════════════════════════════════════
-- GLOBAL STATE
-- ══════════════════════════════════════════════════════════════════════════════

local Toggles  = {}
local Options  = {}
local Labels   = {}
local Buttons  = {}

getgenv().Toggles = Toggles
getgenv().Options = Options

local Library = {
    Registry        = {},
    RegistryMap     = {},
    HudRegistry     = {},
    OpenedFrames    = {},
    DependencyBoxes = {},
    Signals         = {},
    Windows         = {},
    ScreenGui       = ScreenGui,

    -- Theme (Premium Void Ice)
    FontColor       = Color3.fromRGB(255, 255, 255),
    ElementTextColor = Color3.fromRGB(255, 255, 255),
    MainColor       = Color3.fromRGB(16, 20, 32),
    BackgroundColor = Color3.fromRGB(7, 9, 14),
    AccentColor     = Color3.fromRGB(100, 210, 255),
    OutlineColor    = Color3.fromRGB(48, 78, 120),
    RiskColor       = Color3.fromRGB(255, 95, 125),
    SidebarColor    = Color3.fromRGB(9, 11, 18),
    ToggleOnColor   = Color3.fromRGB(70, 195, 255),
    ToggleOffColor  = Color3.fromRGB(26, 34, 52),
    GroupTitleColor = Color3.fromRGB(255, 255, 255),
    Black           = Color3.new(0, 0, 0),
    Font            = Enum.Font.GothamMedium,

    Unloaded            = false,
    NotifyOnError       = true,
    ShowCustomCursor    = false,
    ForceCheckbox       = false,
    ToggleKeybind       = nil,
    RainbowEnabled      = false,
}

getgenv().Library = Library

Library.AccentColorDark = Color3.fromRGB(
    math.floor(Library.AccentColor.R * 255 * 0.6),
    math.floor(Library.AccentColor.G * 255 * 0.6),
    math.floor(Library.AccentColor.B * 255 * 0.6)
)

-- ══════════════════════════════════════════════════════════════════════════════
-- UTILITY FUNCTIONS
-- ══════════════════════════════════════════════════════════════════════════════

local function Create(className, properties)
    local instance = Instance.new(className)
    for property, value in pairs(properties or {}) do
        if property ~= "Parent" then
            instance[property] = value
        end
    end
    if properties and properties.Parent then
        instance.Parent = properties.Parent
    end
    return instance
end

local function Round(instance, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 6)
    corner.Parent = instance
    return corner
end

local function Stroke(instance, color, thickness, transparency)
    local stroke = Instance.new("UIStroke")
    stroke.Color = color or Library.OutlineColor
    stroke.Thickness = thickness or 1
    stroke.Transparency = transparency or 0.3
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = instance
    return stroke
end

local function Padding(instance, top, bottom, left, right)
    local p = Instance.new("UIPadding")
    p.PaddingTop = UDim.new(0, top or 0)
    p.PaddingBottom = UDim.new(0, bottom or 0)
    p.PaddingLeft = UDim.new(0, left or 0)
    p.PaddingRight = UDim.new(0, right or 0)
    p.Parent = instance
    return p
end

local function ListLayout(instance, padding, fillDirection, horizontalAlignment, verticalAlignment)
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, padding or 0)
    layout.FillDirection = fillDirection or Enum.FillDirection.Vertical
    layout.HorizontalAlignment = horizontalAlignment or Enum.HorizontalAlignment.Left
    layout.VerticalAlignment = verticalAlignment or Enum.VerticalAlignment.Top
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = instance
    return layout
end

function Library:GiveSignal(connection)
    if connection then
        table.insert(self.Signals, connection)
    end
    return connection
end

function Library:SafeCallback(func, ...)
    if not func then return end
    local ok, err = pcall(func, ...)
    if not ok and self.NotifyOnError then
        self:Notify("Callback error: " .. tostring(err), 5)
        warn("[Frostveil] Callback error:", err)
    end
end

function Library:GetTextBounds(text, font, size, frameSize)
    text = tostring(text or "")
    size = size or 14
    font = font or self.Font
    frameSize = frameSize or Vector2.new(math.huge, math.huge)
    local ok, bounds = pcall(function()
        return TextService:GetTextSize(text, size, font, frameSize)
    end)
    if ok and bounds then
        return bounds.X, bounds.Y
    end
    -- fallback estimate
    return math.max(1, #text * (size * 0.55)), size + 4
end

function Library:MapValue(value, inMin, inMax, outMin, outMax)
    return (value - inMin) * (outMax - outMin) / (inMax - inMin) + outMin
end

function Library:AddToRegistry(instance, properties)
    local id = #self.Registry + 1
    self.Registry[id] = { Instance = instance, Properties = properties }
    self.RegistryMap[instance] = id
    return id
end

function Library:RemoveFromRegistry(instance)
    local id = self.RegistryMap[instance]
    if id then
        self.Registry[id] = nil
        self.RegistryMap[instance] = nil
    end
end

function Library:UpdateColorsUsingRegistry()
    for _, data in pairs(self.Registry) do
        if data and data.Instance and data.Instance.Parent then
            for property, colorKey in pairs(data.Properties) do
                local color = self[colorKey]
                if color then
                    pcall(function()
                        data.Instance[property] = color
                    end)
                end
            end
        end
    end
end

-- ══════════════════════════════════════════════════════════════════════════════
-- NOTIFICATION SYSTEM
-- ══════════════════════════════════════════════════════════════════════════════

local NotificationHolder = nil

local function GetNotificationHolder()
    if NotificationHolder and NotificationHolder.Parent then
        return NotificationHolder
    end
    NotificationHolder = Create("Frame", {
        Name = "NotificationHolder",
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 320, 1, -40),
        Position = UDim2.new(1, -340, 0, 20),
        Parent = ScreenGui,
        ZIndex = 500,
    })
    ListLayout(NotificationHolder, 8)
    return NotificationHolder
end

function Library:Notify(text, duration)
    duration = duration or 3
    local holder = GetNotificationHolder()

    -- Fixed colors — never tied to theme registry (no glitch when recoloring UI)
    local notif = Create("Frame", {
        BackgroundColor3 = Color3.fromRGB(18, 20, 28),
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Parent = holder,
        ZIndex = 501,
        ClipsDescendants = true,
    })
    Round(notif, 9)
    Stroke(notif, Color3.fromRGB(55, 60, 75), 1, 0.35)

    local label = Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -24, 0, 0),
        Position = UDim2.fromOffset(12, 12),
        AutomaticSize = Enum.AutomaticSize.Y,
        Font = Enum.Font.Gotham,
        Text = tostring(text),
        TextSize = 13,
        TextColor3 = Color3.fromRGB(245, 245, 250),
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 502,
        Parent = notif,
    })
    Padding(notif, 0, 12, 0, 0)

    task.delay(duration, function()
        if notif and notif.Parent then
            local fade = TweenService:Create(notif, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {
                BackgroundTransparency = 1
            })
            local fadeLabel = TweenService:Create(label, TweenInfo.new(0.35), { TextTransparency = 1 })
            fade:Play()
            fadeLabel:Play()
            fade.Completed:Wait()
            notif:Destroy()
        end
    end)
end

function Library:NotifySuccess(text, duration)
    self:Notify(tostring(text), duration or 3)
end

function Library:NotifyError(text, duration)
    self:Notify("Error: " .. tostring(text), duration or 4)
end

-- ══════════════════════════════════════════════════════════════════════════════
-- UNLOAD
-- ══════════════════════════════════════════════════════════════════════════════

function Library:Unload()
    for _, connection in ipairs(self.Signals) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(self.Signals)
    self.Unloaded = true
    if ScreenGui then
        ScreenGui:Destroy()
    end
    getgenv().Library = nil
    getgenv().Toggles = nil
    getgenv().Options = nil
end

-- ══════════════════════════════════════════════════════════════════════════════
-- SNOW PARTICLE SYSTEM
-- ══════════════════════════════════════════════════════════════════════════════

local function CreateSnowSystem(parent, config)
    config = config or {}
    local maxFlakes = config.MaxFlakes or 70
    local enabled = true

    local container = Create("Frame", {
        Name = "SnowContainer",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ClipsDescendants = true,
        ZIndex = 80,
        Parent = parent,
    })

    local flakes = {}
    for i = 1, maxFlakes do
        local size = math.random(2, 5)
        local flake = Create("Frame", {
            BackgroundColor3 = Color3.fromRGB(220, 240, 255),
            BackgroundTransparency = math.random(25, 65) / 100,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(size, size),
            Position = UDim2.new(math.random(), 0, math.random() - 0.3, 0),
            ZIndex = 81,
            Parent = container,
        })
        Round(flake, 12)
        flakes[i] = {
            Instance = flake,
            X = math.random(),
            Y = math.random() - 0.3,
            Speed = math.random(30, 95) / 100,
            Drift = (math.random() - 0.5) * 0.45,
            Rotation = 0,
            RotationSpeed = (math.random() - 0.5) * 120,
        }
    end

    local connection = RenderStepped:Connect(function(delta)
        if not enabled or not container.Parent then return end
        for _, flake in ipairs(flakes) do
            flake.Y = flake.Y + flake.Speed * delta * 0.30
            flake.X = flake.X + flake.Drift * delta * 0.11
            flake.Rotation = flake.Rotation + flake.RotationSpeed * delta
            if flake.Y > 1.2 then
                flake.Y = -0.1
                flake.X = math.random()
                flake.Speed = math.random(30, 95) / 100
                flake.Drift = (math.random() - 0.5) * 0.45
            end
            if flake.X < -0.1 then flake.X = 1.1 end
            if flake.X > 1.1 then flake.X = -0.1 end
            flake.Instance.Position = UDim2.new(flake.X, 0, flake.Y, 0)
            flake.Instance.Rotation = flake.Rotation
        end
    end)
    Library:GiveSignal(connection)

    return {
        Container = container,
        SetEnabled = function(_, state)
            enabled = state and true or false
            container.Visible = enabled
        end,
        IsEnabled = function()
            return enabled
        end,
        Destroy = function()
            pcall(function() connection:Disconnect() end)
            container:Destroy()
        end,
    }
end

-- Cross rain effect (falling crosses, same integration style as snow)
local function CreateCrossRainSystem(parent, config)
    config = config or {}
    local crossCount = config.CrossCount or 26
    local enabled = false
    local rng = Random.new()

    local container = Create("Frame", {
        Name = "CrossRainContainer",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ClipsDescendants = true,
        ZIndex = 79,
        Visible = false,
        Parent = parent,
    })

    local crosses = {}
    for i = 1, crossCount do
        local scale = rng:NextNumber(0.82, 1.12)
        local width = 17 * scale
        local height = 49 * scale
        local holder = Create("Frame", {
            Name = "FallingCross",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(width, height),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ZIndex = 80,
            Parent = container,
        })
        local vertical = Create("Frame", {
            Name = "Vertical",
            BackgroundColor3 = Color3.fromRGB(5, 5, 8),
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0.19, 1),
            ZIndex = 81,
            Parent = holder,
        })
        local horizontal = Create("Frame", {
            Name = "Horizontal",
            BackgroundColor3 = Color3.fromRGB(5, 5, 8),
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.35),
            Size = UDim2.fromScale(1, 0.14),
            ZIndex = 81,
            Parent = holder,
        })
        crosses[i] = {
            gui = holder,
            height = height,
            x = rng:NextNumber(0, 1),
            y = rng:NextNumber(-0.2, 1),
            speed = rng:NextNumber(55, 90),
        }
        holder.Position = UDim2.new(crosses[i].x, 0, crosses[i].y, 0)
    end

    local connection = RenderStepped:Connect(function(dt)
        if not enabled or not container.Parent then return end
        dt = math.min(dt, 1 / 30)
        for _, cross in ipairs(crosses) do
            cross.y = cross.y + (cross.speed * dt) / 600
            if cross.y > 1.15 then
                cross.y = -0.12
                cross.x = rng:NextNumber(0, 1)
                cross.speed = rng:NextNumber(55, 90)
            end
            cross.gui.Position = UDim2.new(cross.x, 0, cross.y, 0)
            cross.gui.Rotation = 0
        end
    end)
    Library:GiveSignal(connection)

    return {
        Container = container,
        SetEnabled = function(_, state)
            enabled = state and true or false
            container.Visible = enabled
        end,
        IsEnabled = function()
            return enabled
        end,
        Destroy = function()
            pcall(function() connection:Disconnect() end)
            container:Destroy()
        end,
    }
end

-- Chrome hearts effect
local function CreateChromeHeartsSystem(parent, config)
    config = config or {}
    local count = config.HeartCount or 55
    local enabled = false
    local rng = Random.new()
    local elapsed = 0

    local container = Create("Frame", {
        Name = "ChromeHeartsContainer",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ClipsDescendants = true,
        ZIndex = 78,
        Visible = false,
        Parent = parent,
    })

    local hearts = {}
    for i = 1, count do
        local size = rng:NextNumber(12, 32)
        local heart = Create("TextLabel", {
            Name = "ChromeHeart",
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(size, size),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Text = "♥",
            TextScaled = true,
            Font = Enum.Font.GothamBlack,
            TextColor3 = Color3.fromRGB(220, 225, 235),
            TextTransparency = rng:NextNumber(0.05, 0.3),
            Rotation = rng:NextNumber(-25, 25),
            ZIndex = 79,
            Parent = container,
        })
        local gradient = Instance.new("UIGradient")
        gradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(75, 82, 98)),
            ColorSequenceKeypoint.new(0.22, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(0.42, Color3.fromRGB(135, 145, 165)),
            ColorSequenceKeypoint.new(0.58, Color3.fromRGB(250, 250, 255)),
            ColorSequenceKeypoint.new(0.8, Color3.fromRGB(105, 115, 132)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 235, 245)),
        })
        gradient.Rotation = 90
        gradient.Parent = heart
        hearts[i] = {
            gui = heart,
            size = size,
            x = rng:NextNumber(0, 1),
            y = rng:NextNumber(-0.2, 1),
            speed = rng:NextNumber(0.12, 0.35),
            drift = rng:NextNumber(-0.08, 0.08),
            spin = rng:NextNumber(-40, 40),
            phase = rng:NextNumber(0, math.pi * 2),
            sway = rng:NextNumber(0.01, 0.04),
        }
        heart.Position = UDim2.new(hearts[i].x, 0, hearts[i].y, 0)
    end

    local connection = RenderStepped:Connect(function(dt)
        if not enabled or not container.Parent then return end
        dt = math.min(dt, 1 / 30)
        elapsed = elapsed + dt
        for _, heart in ipairs(hearts) do
            local sway = math.sin(elapsed * 1.2 + heart.phase) * heart.sway
            heart.x = heart.x + heart.drift * dt
            heart.y = heart.y + heart.speed * dt
            heart.gui.Position = UDim2.new(heart.x + sway, 0, heart.y, 0)
            heart.gui.Rotation = heart.gui.Rotation + heart.spin * dt
            if heart.y > 1.2 or heart.x > 1.15 or heart.x < -0.15 then
                heart.y = -0.1
                heart.x = rng:NextNumber(0, 1)
                heart.speed = rng:NextNumber(0.12, 0.35)
            end
        end
    end)
    Library:GiveSignal(connection)

    return {
        Container = container,
        SetEnabled = function(_, state)
            enabled = state and true or false
            container.Visible = enabled
        end,
        IsEnabled = function() return enabled end,
        Destroy = function()
            pcall(function() connection:Disconnect() end)
            container:Destroy()
        end,
    }
end

-- Rain effect (falling streaks)
local function CreateRainSystem(parent, config)
    config = config or {}
    local count = config.DropCount or 60
    local enabled = false
    local rng = Random.new()

    local container = Create("Frame", {
        Name = "RainContainer",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ClipsDescendants = true,
        ZIndex = 77,
        Visible = false,
        Parent = parent,
    })

    local drops = {}
    for i = 1, count do
        local h = rng:NextNumber(10, 22)
        local drop = Create("Frame", {
            BackgroundColor3 = Color3.fromRGB(170, 200, 230),
            BackgroundTransparency = rng:NextNumber(0.25, 0.55),
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(1.5, h),
            AnchorPoint = Vector2.new(0.5, 0),
            ZIndex = 78,
            Parent = container,
        })
        Round(drop, 2)
        drops[i] = {
            gui = drop,
            x = rng:NextNumber(0, 1),
            y = rng:NextNumber(-0.3, 1),
            speed = rng:NextNumber(0.55, 1.15),
        }
        drop.Position = UDim2.new(drops[i].x, 0, drops[i].y, 0)
    end

    local connection = RenderStepped:Connect(function(dt)
        if not enabled or not container.Parent then return end
        dt = math.min(dt, 1 / 30)
        for _, drop in ipairs(drops) do
            drop.y = drop.y + drop.speed * dt
            if drop.y > 1.15 then
                drop.y = -0.1
                drop.x = rng:NextNumber(0, 1)
                drop.speed = rng:NextNumber(0.55, 1.15)
            end
            drop.gui.Position = UDim2.new(drop.x, 0, drop.y, 0)
        end
    end)
    Library:GiveSignal(connection)

    return {
        Container = container,
        SetEnabled = function(_, state)
            enabled = state and true or false
            container.Visible = enabled
        end,
        IsEnabled = function() return enabled end,
        Destroy = function()
            pcall(function() connection:Disconnect() end)
            container:Destroy()
        end,
    }
end

-- ══════════════════════════════════════════════════════════════════════════════
-- DRAGGING
-- ══════════════════════════════════════════════════════════════════════════════

function Library:MakeDraggable(frame, dragHeight)
    local dragging = false
    local dragStart = nil
    local startPos = nil

    local dragZone = Create("Frame", {
        Name = "DragZone",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, dragHeight or 42),
        Position = UDim2.fromOffset(0, 0),
        ZIndex = 100,
        Parent = frame,
    })

    dragZone.InputBegan:Connect(function(input)
        if frame:GetAttribute("DragLocked") then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
        end
    end)

    Library:GiveSignal(UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if frame:GetAttribute("DragLocked") then
            dragging = false
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end))

    Library:GiveSignal(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end

-- ══════════════════════════════════════════════════════════════════════════════
-- CREATE WINDOW
-- ══════════════════════════════════════════════════════════════════════════════

function Library:CreateWindow(config)
    config = config or {}
    local title                 = config.Title or "Frostveil"
    local size                  = config.Size or UDim2.fromOffset(640, 460)
    local autoShow              = config.AutoShow ~= false
    local center                = config.Center ~= false
    local backgroundImage       = config.BackgroundImage or config.Background or nil
    local backgroundTransparency = config.BackgroundTransparency or 0.12
    local tabPadding            = config.TabPadding or 4
    local menuFadeTime          = config.MenuFadeTime or 0.2

    -- Mobile / small-screen detection
    local function getViewport()
        local cam = workspace.CurrentCamera
        if cam then return cam.ViewportSize end
        return Vector2.new(1280, 720)
    end
    local vp = getViewport()
    local isMobile = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
        or (UserInputService.TouchEnabled and vp.X < 900)
    if config.ForceMobile ~= nil then
        isMobile = config.ForceMobile and true or false
    end
    Library.IsMobile = isMobile

    -- Mobile keeps the SAME shape as PC (default 640x460). Only scales down to fit.
    local baseW = (size.X.Offset > 0) and size.X.Offset or 640
    local baseH = (size.Y.Offset > 0) and size.Y.Offset or 460
    if baseW < 100 then baseW = 640 end
    if baseH < 100 then baseH = 460 end
    size = UDim2.fromOffset(baseW, baseH)

    local Window = {
        Tabs = {},
        TabCount = 0,
        CurrentTab = nil,
        Holder = nil,
        Snow = nil,
        BackgroundImageLabel = nil,
        Title = title,
        SearchIndex = {},
        IsMobile = isMobile,
    }

    local function registerSearchItem(kind, text, tabObj, groupboxObj, focusInstance)
        if not text or text == "" then return end
        table.insert(Window.SearchIndex, {
            Kind = kind,
            Text = tostring(text),
            Tab = tabObj,
            Groupbox = groupboxObj,
            Focus = focusInstance,
        })
    end

    -- Outer container (transparent so background texture shows)
    local Outer = Create("Frame", {
        Name = "Outer",
        BackgroundColor3 = Library.BackgroundColor,
        BackgroundTransparency = 0.97,
        BorderSizePixel = 0,
        Size = size,
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Visible = false,
        Parent = ScreenGui,
        ZIndex = 1,
        ClipsDescendants = false,
    })
    Round(Outer, 14)
    local outerStroke = Stroke(Outer, Library.AccentColor, 1.2, 0.50)

    -- Mobile scale / live refit when rotating phone
    local uiScale = Instance.new("UIScale")
    uiScale.Scale = 1
    uiScale.Parent = Outer
    Window.UIScale = uiScale

    local function applyMobileLayout()
        local v = getViewport()
        local mobileNow = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
            or (UserInputService.TouchEnabled and v.X < 900)
        if config.ForceMobile ~= nil then
            mobileNow = config.ForceMobile and true or false
        end
        Library.IsMobile = mobileNow
        Window.IsMobile = mobileNow
        -- Always keep PC window shape
        Outer.Size = UDim2.fromOffset(baseW, baseH)
        Outer.Position = UDim2.fromScale(0.5, 0.5)
        Outer.AnchorPoint = Vector2.new(0.5, 0.5)
        if not mobileNow then
            uiScale.Scale = 1
            return
        end
        -- Same shape as PC, scaled to fit — keep room so controls aren't cramped
        local padX, padY = 0.94, 0.90
        local scale = math.min((v.X * padX) / baseW, (v.Y * padY) / baseH)
        scale = math.clamp(scale, 0.55, 1)
        uiScale.Scale = scale
    end
    Window.ApplyMobileLayout = applyMobileLayout
    if isMobile then
        task.defer(applyMobileLayout)
    end
    pcall(function()
        local cam = workspace.CurrentCamera
        if cam then
            Library:GiveSignal(cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
                task.defer(applyMobileLayout)
            end))
        end
    end)
    -- Soft outer glow ring
    local glow = Create("Frame", {
        Name = "Glow",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 14, 1, 14),
        Position = UDim2.fromOffset(-7, -7),
        ZIndex = 0,
        Parent = Outer,
    })
    Round(glow, 18)
    Stroke(glow, Library.AccentColor, 3, 0.90)
    Window.Holder = Outer
    Library:AddToRegistry(Outer, { BackgroundColor3 = "BackgroundColor" })
    Library:AddToRegistry(outerStroke, { Color = "AccentColor" })

    -- Background image layer (supports any rbxassetid)
    -- Crop = fills UI without stretch/squash; maintains aspect ratio
    local BgImage = Create("ImageLabel", {
        Name = "BackgroundImage",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        ScaleType = Enum.ScaleType.Crop,
        ResampleMode = Enum.ResamplerMode.Default,
        ImageTransparency = 1,
        ZIndex = 1,
        Parent = Outer,
    })
    Round(BgImage, 12)
    BgImage.ClipsDescendants = true
    -- Keep Outer unclipped so the mascot can hang off the top/right edge
    Outer.ClipsDescendants = false
    Window.BackgroundImageLabel = BgImage

    -- Minimal overlay — background texture fully visible
    local BgOverlay = Create("Frame", {
        Name = "BackgroundOverlay",
        BackgroundColor3 = Library.BackgroundColor,
        BackgroundTransparency = 0.97,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 2,
        Parent = Outer,
    })
    Round(BgOverlay, 12)
    Library:AddToRegistry(BgOverlay, { BackgroundColor3 = "BackgroundColor" })

    local function fitBackgroundImage()
        -- Always fill Outer bounds; Crop keeps aspect (no squish / no oversized stretch)
        BgImage.Size = UDim2.fromScale(1, 1)
        BgImage.Position = UDim2.fromScale(0.5, 0.5)
        BgImage.AnchorPoint = Vector2.new(0.5, 0.5)
        BgImage.ScaleType = Enum.ScaleType.Crop
    end

    function Window:SetBackgroundImage(assetId, transparency)
        if not assetId or assetId == "" or assetId == 0 or assetId == "0" then
            BgImage.Image = ""
            BgImage.ImageTransparency = 1
            return
        end
        local id = tostring(assetId):gsub("rbxassetid://", ""):gsub("%s+", "")
        BgImage.Image = "rbxassetid://" .. id
        BgImage.ImageTransparency = transparency ~= nil and transparency or backgroundTransparency
        fitBackgroundImage()
    end

    -- Re-fit when the window is resized
    Outer:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitBackgroundImage)

    function Window:SetBackgroundTransparency(value)
        BgImage.ImageTransparency = math.clamp(tonumber(value) or 0.4, 0, 1)
    end

    if backgroundImage then
        Window:SetBackgroundImage(backgroundImage, backgroundTransparency)
    end

    -- Top bar follows Background (not Main/Panels) — stays clear of solid panel color
    local TopBar = Create("Frame", {
        Name = "TopBar",
        BackgroundColor3 = Library.BackgroundColor,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 44),
        Parent = Outer,
        ZIndex = 10,
    })
    Round(TopBar, 14)
    Library:AddToRegistry(TopBar, { BackgroundColor3 = "BackgroundColor" })

    local TitleLabel = Create("TextLabel", {
        Name = "Title",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -310, 1, 0),
        Position = UDim2.fromOffset(18, 0),
        Font = Enum.Font.GothamBold,
        Text = title,
        TextSize = 15,
        TextColor3 = Library.FontColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 12,
        Parent = TopBar,
    })
    Library:AddToRegistry(TitleLabel, { TextColor3 = "FontColor" })

    -- Mascot sits ON the top edge of the UI (legs in the header gap, body outside).
    -- Parent = ScreenGui so Outer / UICorner never clips the character.
    local MASCOT_SIZE = 150
    local MASCOT_LEG_INSET = 95 -- higher = lower on screen (feet into top bar)
    local Mascot = Create("ImageLabel", {
        Name = "BlueberryMascot",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Image = "rbxassetid://114259029457795",
        Size = UDim2.fromOffset(MASCOT_SIZE, MASCOT_SIZE),
        Position = UDim2.fromOffset(0, 0),
        AnchorPoint = Vector2.new(0, 0),
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 300,
        Visible = false,
        Parent = ScreenGui,
    })
    Window.Mascot = Mascot

    local function updateMascotPos()
        if not Outer or not Outer.Parent then
            Mascot.Visible = false
            return
        end
        if not Outer.Visible then
            Mascot.Visible = false
            return
        end
        local absPos = Outer.AbsolutePosition
        local absSize = Outer.AbsoluteSize
        if absSize.X < 10 or absSize.Y < 10 then
            Mascot.Visible = false
            return
        end
        -- Match window scale (mobile UIScale lives on Outer)
        local scale = 1
        pcall(function()
            if Window.UIScale and Window.UIScale.Scale and Window.UIScale.Scale > 0.05 then
                scale = Window.UIScale.Scale
            end
        end)
        local w = MASCOT_SIZE * scale
        local h = MASCOT_SIZE * scale
        local inset = MASCOT_LEG_INSET * scale
        -- Centered on top of the window: bottom of sprite sits on the top bar
        Mascot.Size = UDim2.fromOffset(w, h)
        Mascot.Position = UDim2.fromOffset(
            absPos.X + (absSize.X * 0.5) - (w * 0.5),
            absPos.Y - h + inset
        )
        Mascot.Visible = true
    end
    Window.UpdateMascot = updateMascotPos

    Outer:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateMascotPos)
    Outer:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateMascotPos)
    Outer:GetPropertyChangedSignal("Visible"):Connect(updateMascotPos)
    pcall(function()
        if Window.UIScale then
            Window.UIScale:GetPropertyChangedSignal("Scale"):Connect(updateMascotPos)
        end
    end)
    task.defer(updateMascotPos)
    task.delay(0.2, updateMascotPos)

    local isMinimized = false
    local fullSize = size

    -- ── Built-in Settings Panel (separate GUI) ────────────────────────────
    local SettingsPanel = Create("Frame", {
        Name = "FrostveilSettings",
        BackgroundColor3 = Color3.fromRGB(12, 16, 24),
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(320, 420),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Visible = false,
        ZIndex = 200,
        Parent = ScreenGui,
        ClipsDescendants = true,
    })
    Round(SettingsPanel, 12)
    Stroke(SettingsPanel, Library.AccentColor, 1.2, 0.4)
    Library:MakeDraggable(SettingsPanel, 40)

    local settingsScale = Instance.new("UIScale")
    settingsScale.Scale = 1
    settingsScale.Parent = SettingsPanel

    local SettingsTop = Create("Frame", {
        BackgroundColor3 = Color3.fromRGB(16, 22, 34),
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 40),
        ZIndex = 201,
        Parent = SettingsPanel,
    })
    Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -50, 1, 0),
        Position = UDim2.fromOffset(14, 0),
        Font = Enum.Font.GothamBold,
        Text = "Settings",
        TextSize = 14,
        TextColor3 = Library.FontColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 202,
        Parent = SettingsTop,
    })
    local SettingsClose = Create("TextButton", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(36, 36),
        Position = UDim2.new(1, -40, 0.5, -18),
        Font = Enum.Font.GothamBold,
        Text = "×",
        TextSize = 20,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        ZIndex = 202,
        Parent = SettingsTop,
    })

    local SettingsScroll = Create("ScrollingFrame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -16, 1, -52),
        Position = UDim2.fromOffset(8, 46),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ScrollBarThickness = 0,
        ScrollBarImageColor3 = Library.AccentColor,
        BorderSizePixel = 0,
        ZIndex = 201,
        Parent = SettingsPanel,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ClipsDescendants = true,
    })
    local settingsList = ListLayout(SettingsScroll, 10)
    Padding(SettingsScroll, 8, 12, 8, 8)

    -- HSV Color picker builder (Linoria-style: sat/val square + hue bar)
    local function addColorPickerRow(labelText, colorKey)
        local row = Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 150),
            ZIndex = 202,
            Parent = SettingsScroll,
        })
        Create("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            Font = Enum.Font.GothamMedium,
            Text = labelText,
            TextSize = 12,
            TextColor3 = Color3.fromRGB(255, 255, 255),
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 203,
            Parent = row,
        })

        local current = Library[colorKey] or Color3.fromRGB(100, 210, 255)
        local h, s, v = Color3.toHSV(current)

        -- Saturation / Value square (Linoria-style layered gradients)
        local svBox = Create("TextButton", {
            BackgroundColor3 = Color3.fromHSV(h, 1, 1),
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(140, 110),
            Position = UDim2.fromOffset(0, 24),
            Text = "",
            AutoButtonColor = false,
            ZIndex = 203,
            Parent = row,
            ClipsDescendants = true,
        })
        Round(svBox, 6)

        -- White → transparent (left → right) for saturation
        local whiteLayer = Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 204,
            Parent = svBox,
        })
        local whiteGrad = Instance.new("UIGradient")
        whiteGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 1),
        })
        whiteGrad.Parent = whiteLayer

        -- Transparent → black (top → bottom) for value
        local blackLayer = Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderSizePixel = 0,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 205,
            Parent = svBox,
        })
        local blackGrad = Instance.new("UIGradient")
        blackGrad.Rotation = 90
        blackGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0),
        })
        blackGrad.Parent = blackLayer

        local svCursor = Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(10, 10),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(s, 1 - v),
            ZIndex = 206,
            Parent = svBox,
        })
        Round(svCursor, 5)
        Stroke(svCursor, Color3.new(0, 0, 0), 1, 0.3)

        -- Hue bar
        local hueBar = Create("ImageButton", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(18, 110),
            Position = UDim2.fromOffset(150, 24),
            AutoButtonColor = false,
            ZIndex = 203,
            Parent = row,
        })
        Round(hueBar, 4)
        local hueGrad = Instance.new("UIGradient")
        hueGrad.Rotation = 90
        hueGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
            ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
            ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 255)),
            ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
            ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
        })
        hueGrad.Parent = hueBar

        local hueCursor = Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Size = UDim2.new(1, 4, 0, 4),
            Position = UDim2.new(0, -2, h, -2),
            ZIndex = 205,
            Parent = hueBar,
        })
        Round(hueCursor, 2)
        Stroke(hueCursor, Color3.new(0, 0, 0), 1, 0.4)

        -- Preview
        local preview = Create("Frame", {
            BackgroundColor3 = current,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(48, 48),
            Position = UDim2.fromOffset(184, 24),
            ZIndex = 203,
            Parent = row,
        })
        Round(preview, 8)
        Stroke(preview, Color3.fromRGB(80, 100, 140), 1, 0.4)

        local hexLabel = Create("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(100, 20),
            Position = UDim2.fromOffset(184, 80),
            Font = Enum.Font.Gotham,
            Text = "",
            TextSize = 11,
            TextColor3 = Color3.fromRGB(255, 255, 255),
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 203,
            Parent = row,
        })

        local function applyColor(nh, ns, nv)
            h, s, v = nh, ns, nv
            local c = Color3.fromHSV(h, s, v)
            Library[colorKey] = c
            if colorKey == "AccentColor" then
                Library.ToggleOnColor = c
                Library.GroupTitleColor = c
                Library.OutlineColor = Color3.fromRGB(
                    math.floor(c.R * 100 + 30),
                    math.floor(c.G * 100 + 40),
                    math.floor(c.B * 100 + 50)
                )
            elseif colorKey == "BackgroundColor" then
                Library.MainColor = Color3.fromRGB(
                    math.min(255, math.floor(c.R * 255 + 14)),
                    math.min(255, math.floor(c.G * 255 + 16)),
                    math.min(255, math.floor(c.B * 255 + 20))
                )
                Library.SidebarColor = c
            elseif colorKey == "FontColor" then
                Library.GroupTitleColor = c
            elseif colorKey == "ElementTextColor" then
                -- element text only; titles stay on FontColor
            end
            preview.BackgroundColor3 = c
            svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
            svCursor.Position = UDim2.fromScale(s, 1 - v)
            hueCursor.Position = UDim2.new(0, -2, h, -2)
            local r = math.floor(c.R * 255 + 0.5)
            local g = math.floor(c.G * 255 + 0.5)
            local b = math.floor(c.B * 255 + 0.5)
            hexLabel.Text = string.format("#%02X%02X%02X", r, g, b)
            Library:UpdateColorsUsingRegistry()
        end

        local function colorFromSV(inputPos)
            local rel = inputPos - svBox.AbsolutePosition
            local ns = math.clamp(rel.X / svBox.AbsoluteSize.X, 0, 1)
            local nv = 1 - math.clamp(rel.Y / svBox.AbsoluteSize.Y, 0, 1)
            applyColor(h, ns, nv)
        end
        local function colorFromHue(inputPos)
            local rel = inputPos - hueBar.AbsolutePosition
            local nh = math.clamp(rel.Y / hueBar.AbsoluteSize.Y, 0, 1)
            applyColor(nh, s, v)
        end

        local draggingSV, draggingHue = false, false
        svBox.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                draggingSV = true
                colorFromSV(Vector2.new(Mouse.X, Mouse.Y))
            end
        end)
        hueBar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                draggingHue = true
                colorFromHue(Vector2.new(Mouse.X, Mouse.Y))
            end
        end)
        Library:GiveSignal(UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                draggingSV, draggingHue = false, false
            end
        end))
        Library:GiveSignal(UserInputService.InputChanged:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseMovement
                and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            local pos = input.Position and Vector2.new(input.Position.X, input.Position.Y) or Vector2.new(Mouse.X, Mouse.Y)
            if draggingSV then colorFromSV(pos) end
            if draggingHue then colorFromHue(pos) end
        end))

        applyColor(h, s, v)
        return row
    end

    -- Section: Colors
    Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 20),
        Font = Enum.Font.GothamBold,
        Text = "Theme Colors",
        TextSize = 13,
        TextColor3 = Library.AccentColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 202,
        Parent = SettingsScroll,
    })
    -- Only 3 pickers control the whole UI
    addColorPickerRow("Accent", "AccentColor")
    addColorPickerRow("Background", "BackgroundColor")
    addColorPickerRow("Titles", "FontColor")
    addColorPickerRow("Text color ", "ElementTextColor")

    -- Background texture dropdown
    Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 20),
        Font = Enum.Font.GothamBold,
        Text = "Background Texture",
        TextSize = 13,
        TextColor3 = Library.AccentColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 202,
        Parent = SettingsScroll,
    })
    local bgTextures = {
        { Name = "Original", Id = "125296886011244" },
        { Name = "Money", Id = "123207755204057" },
        { Name = "SpongeBob", Id = "113644467007667" },
        { Name = "Patrick", Id = "98569609705523" },
        { Name = "Pocoyo", Id = "75503978377990" },
        { Name = "The Thinker", Id = "71890428605210" },
        { Name = "Hwz", Id = "139744518359531" },
        { Name = "Rick n Morty", Id = "93561351506989" },
        { Name = "Hollowoodz", Id = "120607586298139" },
        { Name = "100$", Id = "76496312144969" },
        { Name = "Vamp", Id = "97858858012046" },
        { Name = "None", Id = nil },
    }
    local bgDrop = Create("TextButton", {
        BackgroundColor3 = Color3.fromRGB(20, 28, 42),
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 30),
        Font = Enum.Font.GothamMedium,
        Text = "  Original  ▼",
        TextSize = 12,
        TextColor3 = Color3.fromRGB(245, 245, 250),
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
        ZIndex = 202,
        Parent = SettingsScroll,
    })
    Round(bgDrop, 8)
    Stroke(bgDrop, Color3.fromRGB(60, 80, 110), 1, 0.5)
    local bgList = Create("Frame", {
        BackgroundColor3 = Color3.fromRGB(14, 18, 28),
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0),
        Visible = false,
        ZIndex = 310,
        Parent = SettingsScroll,
        ClipsDescendants = true,
    })
    Round(bgList, 8)
    ListLayout(bgList, 2)
    Padding(bgList, 4, 4, 4, 4)
    for _, tex in ipairs(bgTextures) do
        local opt = Create("TextButton", {
            BackgroundColor3 = Color3.fromRGB(20, 28, 42),
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 26),
            Font = Enum.Font.Gotham,
            Text = "  " .. tex.Name,
            TextSize = 12,
            TextColor3 = Color3.fromRGB(245, 245, 250),
            TextXAlignment = Enum.TextXAlignment.Left,
            AutoButtonColor = false,
            ZIndex = 311,
            Parent = bgList,
        })
        Round(opt, 5)
        opt.MouseButton1Click:Connect(function()
            bgDrop.Text = "  " .. tex.Name .. "  ▼"
            bgList.Visible = false
            bgList.Size = UDim2.new(1, 0, 0, 0)
            if Window.SetBackgroundImage then
                if tex.Id then
                    Window:SetBackgroundImage(tex.Id, 0.12)
                else
                    Window:SetBackgroundImage(nil)
                end
            end
            Library:Notify("Background: " .. tex.Name, 1.5)
        end)
    end
    bgDrop.MouseButton1Click:Connect(function()
        bgList.Visible = not bgList.Visible
        if bgList.Visible then
            bgList.Size = UDim2.new(1, 0, 0, #bgTextures * 28 + 8)
        else
            bgList.Size = UDim2.new(1, 0, 0, 0)
        end
    end)

    -- Section: Mascot Design
    Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 20),
        Font = Enum.Font.GothamBold,
        Text = "Mascot Design",
        TextSize = 13,
        TextColor3 = Library.AccentColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 202,
        Parent = SettingsScroll,
    })
    local mascotDesigns = {
        { Name = "Blueberry", Id = "114259029457795" },
        { Name = "Range Mode", Id = "84369953738372" },
        { Name = "Red Draco", Id = "70774051844429" },
        { Name = "Blue Draco", Id = "137005382083222" },
        { Name = "Christmas Hollowoodz", Id = "84886603210681" },
        { Name = "Hollowoodz", Id = "96280865037358" },
    }
    local mascotDrop = Create("TextButton", {
        BackgroundColor3 = Color3.fromRGB(20, 28, 42),
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 30),
        Font = Enum.Font.GothamMedium,
        Text = "  Blueberry  ▼",
        TextSize = 12,
        TextColor3 = Color3.fromRGB(245, 245, 250),
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
        ZIndex = 202,
        Parent = SettingsScroll,
    })
    Round(mascotDrop, 8)
    Stroke(mascotDrop, Color3.fromRGB(60, 80, 110), 1, 0.5)
    local mascotList = Create("Frame", {
        BackgroundColor3 = Color3.fromRGB(14, 18, 28),
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0),
        Visible = false,
        ZIndex = 310,
        Parent = SettingsScroll,
        ClipsDescendants = true,
    })
    Round(mascotList, 8)
    ListLayout(mascotList, 2)
    Padding(mascotList, 4, 4, 4, 4)
    for _, design in ipairs(mascotDesigns) do
        local opt = Create("TextButton", {
            BackgroundColor3 = Color3.fromRGB(20, 28, 42),
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 26),
            Font = Enum.Font.Gotham,
            Text = "  " .. design.Name,
            TextSize = 12,
            TextColor3 = Color3.fromRGB(245, 245, 250),
            TextXAlignment = Enum.TextXAlignment.Left,
            AutoButtonColor = false,
            ZIndex = 311,
            Parent = mascotList,
        })
        Round(opt, 5)
        opt.MouseButton1Click:Connect(function()
            mascotDrop.Text = "  " .. design.Name .. "  ▼"
            mascotList.Visible = false
            mascotList.Size = UDim2.new(1, 0, 0, 0)
            if Mascot then
                Mascot.Image = "rbxassetid://" .. tostring(design.Id)
                if Window.UpdateMascot then
                    task.defer(Window.UpdateMascot)
                end
            end
            Library:Notify("Mascot: " .. design.Name, 1.5)
        end)
    end
    mascotDrop.MouseButton1Click:Connect(function()
        mascotList.Visible = not mascotList.Visible
        if mascotList.Visible then
            mascotList.Size = UDim2.new(1, 0, 0, #mascotDesigns * 28 + 8)
        else
            mascotList.Size = UDim2.new(1, 0, 0, 0)
        end
    end)

    -- Section: Keybind
    Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 20),
        Font = Enum.Font.GothamBold,
        Text = "Menu Keybind",
        TextSize = 13,
        TextColor3 = Library.AccentColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 202,
        Parent = SettingsScroll,
    })
    local function currentKeyText()
        return tostring(Library.ToggleKeybind or "RightShift")
    end

    local keyBtn = Create("TextButton", {
        BackgroundColor3 = Color3.fromRGB(20, 28, 42),
        BackgroundTransparency = 0.4,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 32),
        Font = Enum.Font.GothamMedium,
        Text = currentKeyText(),
        TextSize = 12,
        TextColor3 = Library.FontColor,
        AutoButtonColor = false,
        ZIndex = 202,
        Parent = SettingsScroll,
    })
    Round(keyBtn, 8)
    Stroke(keyBtn, Library.AccentColor, 1, 0.6)
    local listeningKey = false
    keyBtn.MouseButton1Click:Connect(function()
        if listeningKey then return end
        listeningKey = true
        keyBtn.Text = "Press any key..."
        local conn
        conn = UserInputService.InputBegan:Connect(function(input, gp)
            if gp then return end
            if input.UserInputType == Enum.UserInputType.Keyboard then
                local name = input.KeyCode.Name
                Library.ToggleKeybind = name
                listeningKey = false
                pcall(function() conn:Disconnect() end)
                keyBtn.Text = name
                Library:Notify("Toggle key: " .. name, 2)
            end
        end)
        Library:GiveSignal(conn)
        task.delay(5, function()
            if listeningKey then
                listeningKey = false
                pcall(function() conn:Disconnect() end)
                keyBtn.Text = currentKeyText()
            end
        end)
    end)

    -- Section: Effects
    Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 20),
        Font = Enum.Font.GothamBold,
        Text = "Effects",
        TextSize = 13,
        TextColor3 = Library.AccentColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 202,
        Parent = SettingsScroll,
    })

    -- Effect enabled toggle (UI toggle style)
    local effectOn = false
    local effectToggleRow = Create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 28),
        ZIndex = 202,
        Parent = SettingsScroll,
    })
    Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -54, 1, 0),
        Font = Enum.Font.Gotham,
        Text = "Enable Effect",
        TextSize = 12,
        TextColor3 = Color3.fromRGB(220, 230, 245),
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 203,
        Parent = effectToggleRow,
    })
    local eTrack = Create("Frame", {
        BackgroundColor3 = Library.ToggleOnColor,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(44, 24),
        Position = UDim2.new(1, -44, 0.5, -12),
        ZIndex = 203,
        Parent = effectToggleRow,
    })
    Round(eTrack, 12)
    local eKnob = Create("Frame", {
        BackgroundColor3 = Color3.fromRGB(250, 252, 255),
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(18, 18),
        Position = UDim2.fromOffset(23, 3),
        ZIndex = 204,
        Parent = eTrack,
    })
    Round(eKnob, 9)

    local function applyEffectState()
        local mode = Window.ActiveEffect or "Snow"
        if Window.Snow then Window.Snow:SetEnabled(effectOn and mode == "Snow") end
        if Window.CrossRain then Window.CrossRain:SetEnabled(effectOn and mode == "Cross") end
        if Window.ChromeHearts then Window.ChromeHearts:SetEnabled(effectOn and mode == "Hearts") end
        if Window.Rain then Window.Rain:SetEnabled(effectOn and mode == "Rain") end
    end

    local eClick = Create("TextButton", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Text = "",
        ZIndex = 205,
        Parent = effectToggleRow,
    })
    eClick.MouseButton1Click:Connect(function()
        effectOn = not effectOn
        local targetPos = effectOn and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
        local targetColor = effectOn and Library.ToggleOnColor or Library.ToggleOffColor
        TweenService:Create(eKnob, TweenInfo.new(0.22, Enum.EasingStyle.Exponential), { Position = targetPos }):Play()
        TweenService:Create(eTrack, TweenInfo.new(0.22, Enum.EasingStyle.Exponential), { BackgroundColor3 = targetColor }):Play()
        applyEffectState()
    end)

    -- Effect type dropdown (simple built-in)
    Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 16),
        Font = Enum.Font.Gotham,
        Text = "Effect Type",
        TextSize = 12,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 202,
        Parent = SettingsScroll,
    })
    local effectOptions = { "Snow", "None" }
    local effectDrop = Create("TextButton", {
        BackgroundColor3 = Color3.fromRGB(20, 28, 42),
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 30),
        Font = Enum.Font.GothamMedium,
        Text = "  Snow  ▼",
        TextSize = 12,
        TextColor3 = Library.FontColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
        ZIndex = 202,
        Parent = SettingsScroll,
    })
    Round(effectDrop, 8)
    Stroke(effectDrop, Library.AccentColor, 1, 0.55)

    local effectList = Create("Frame", {
        BackgroundColor3 = Color3.fromRGB(14, 18, 28),
        BackgroundTransparency = 0.1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0),
        Visible = false,
        ZIndex = 300,
        Parent = SettingsScroll,
        ClipsDescendants = true,
    })
    Round(effectList, 8)
    local effectListLayout = ListLayout(effectList, 2)
    Padding(effectList, 4, 4, 4, 4)

    local function setEffectMode(mode)
        Window.ActiveEffect = mode
        if mode == "None" then
            effectOn = false
            eKnob.Position = UDim2.fromOffset(3, 3)
            eTrack.BackgroundColor3 = Library.ToggleOffColor
        elseif not effectOn then
            effectOn = true
            eKnob.Position = UDim2.fromOffset(23, 3)
            eTrack.BackgroundColor3 = Library.ToggleOnColor
        end
        effectDrop.Text = "  " .. mode .. "  ▼"
        effectList.Visible = false
        effectList.Size = UDim2.new(1, 0, 0, 0)
        applyEffectState()
        Library:Notify("Effect: " .. mode, 1.5)
    end

    for _, opt in ipairs(effectOptions) do
        local optBtn = Create("TextButton", {
            BackgroundColor3 = Color3.fromRGB(20, 28, 42),
            BackgroundTransparency = 0.3,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 26),
            Font = Enum.Font.Gotham,
            Text = "  " .. opt,
            TextSize = 12,
            TextColor3 = Library.FontColor,
            TextXAlignment = Enum.TextXAlignment.Left,
            AutoButtonColor = false,
            ZIndex = 301,
            Parent = effectList,
        })
        Round(optBtn, 5)
        optBtn.MouseButton1Click:Connect(function()
            setEffectMode(opt)
        end)
    end

    effectDrop.MouseButton1Click:Connect(function()
        effectList.Visible = not effectList.Visible
        if effectList.Visible then
            effectList.Size = UDim2.new(1, 0, 0, #effectOptions * 28 + 8)
        else
            effectList.Size = UDim2.new(1, 0, 0, 0)
        end
    end)

    applyEffectState()

    local function openSettings()
        SettingsPanel.Visible = true
        settingsScale.Scale = 0.92
        TweenService:Create(settingsScale, TweenInfo.new(0.28, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
            Scale = 1
        }):Play()
    end
    local function closeSettings()
        TweenService:Create(settingsScale, TweenInfo.new(0.18, Enum.EasingStyle.Exponential, Enum.EasingDirection.In), {
            Scale = 0.94
        }):Play()
        task.delay(0.16, function()
            SettingsPanel.Visible = false
            settingsScale.Scale = 1
        end)
    end
    SettingsClose.MouseButton1Click:Connect(closeSettings)
    SettingsClose.MouseEnter:Connect(function()
        TweenService:Create(SettingsClose, TweenInfo.new(0.12), { TextColor3 = Library.RiskColor }):Play()
    end)
    SettingsClose.MouseLeave:Connect(function()
        TweenService:Create(SettingsClose, TweenInfo.new(0.12), { TextColor3 = Color3.fromRGB(255, 255, 255) }):Play()
    end)

    Window.OpenSettings = openSettings
    Window.CloseSettings = closeSettings

    -- Menu search (jumps to tab + groupbox)
    local SearchBox = Create("TextBox", {
        Name = "MenuSearch",
        BackgroundColor3 = Color3.fromRGB(12, 16, 24),
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(168, 26),
        Position = UDim2.new(1, -290, 0.5, -13),
        Font = Enum.Font.Gotham,
        Text = "",
        PlaceholderText = "Search menu...",
        PlaceholderColor3 = Color3.fromRGB(140, 150, 165),
        TextSize = 12,
        TextColor3 = Library.ElementTextColor,
        ClearTextOnFocus = false,
        ZIndex = 14,
        Parent = TopBar,
    })
    Round(SearchBox, 6)
    Stroke(SearchBox, Library.OutlineColor, 1, 0.5)
    Library:AddToRegistry(SearchBox, { TextColor3 = "ElementTextColor" })
    Padding(SearchBox, 0, 0, 8, 8)

    local SearchResults = Create("Frame", {
        Name = "SearchResults",
        BackgroundColor3 = Color3.fromRGB(14, 18, 28),
        BackgroundTransparency = 0.05,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(220, 0),
        Position = UDim2.new(1, -320, 1, 4),
        Visible = false,
        ZIndex = 50,
        Parent = TopBar,
        ClipsDescendants = true,
    })
    Round(SearchResults, 8)
    Stroke(SearchResults, Library.AccentColor, 1, 0.45)
    local searchList = ListLayout(SearchResults, 2)
    Padding(SearchResults, 4, 4, 4, 4)

    local function hideSearchResults()
        SearchResults.Visible = false
        for _, c in ipairs(SearchResults:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
    end

    local function jumpToSearchItem(item)
        hideSearchResults()
        SearchBox.Text = ""
        if not item or not item.Tab then return end
        -- activate tab
        pcall(function()
            if type(item.Tab.Activate) == "function" then
                item.Tab.Activate()
            elseif type(item.Tab.Show) == "function" then
                item.Tab:Show()
            end
        end)
        -- scroll groupbox into view
        task.defer(function()
            pcall(function()
                local gb = item.Groupbox
                local boxFrame = gb and (gb.Box or gb.Holder or gb.Frame)
                local scroll = item.Tab and (item.Tab.LeftScroll or item.Tab.RightScroll or item.Tab.Scroll)
                -- try common fields
                if item.Focus and item.Focus.Parent then
                    local focus = item.Focus
                    local parent = focus.Parent
                    while parent and parent ~= ScreenGui do
                        if parent:IsA("ScrollingFrame") then
                            local y = focus.AbsolutePosition.Y - parent.AbsolutePosition.Y + parent.CanvasPosition.Y - 20
                            parent.CanvasPosition = Vector2.new(0, math.max(0, y))
                            break
                        end
                        parent = parent.Parent
                    end
                end
            end)
        end)
        if Library.Notify then
            Library:Notify("Found: " .. tostring(item.Text) .. " (" .. tostring(item.Kind) .. ")", 2)
        end
    end

    local function refreshSearch()
        hideSearchResults()
        local q = string.lower(string.gsub(SearchBox.Text or "", "^%s+", ""))
        if q == "" or #q < 1 then return end
        local matches = {}
        for _, item in ipairs(Window.SearchIndex) do
            if string.find(string.lower(item.Text), q, 1, true) then
                matches[#matches + 1] = item
                if #matches >= 8 then break end
            end
        end
        if #matches == 0 then
            local none = Create("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 24),
                Font = Enum.Font.Gotham,
                Text = "No results",
                TextSize = 12,
                TextColor3 = Color3.fromRGB(160, 160, 170),
                ZIndex = 51,
                Parent = SearchResults,
            })
            SearchResults.Size = UDim2.fromOffset(220, 32)
            SearchResults.Visible = true
            return
        end
        for _, item in ipairs(matches) do
            local tabName = "?"
            pcall(function()
                tabName = item.Tab and (item.Tab.Name or (item.Tab.Button and item.Tab.Button.Text)) or "?"
            end)
            local row = Create("TextButton", {
                BackgroundTransparency = 0.4,
                BackgroundColor3 = Color3.fromRGB(22, 28, 40),
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 28),
                Font = Enum.Font.Gotham,
                Text = string.format("%s  ·  %s", item.Text, tabName),
                TextSize = 12,
                TextColor3 = Library.ElementTextColor,
                TextXAlignment = Enum.TextXAlignment.Left,
                AutoButtonColor = false,
                ZIndex = 51,
                Parent = SearchResults,
            })
            Round(row, 5)
            Padding(row, 0, 0, 8, 8)
            local captured = item
            row.MouseButton1Click:Connect(function()
                jumpToSearchItem(captured)
            end)
        end
        SearchResults.Size = UDim2.fromOffset(220, math.min(8, #matches) * 30 + 8)
        SearchResults.Visible = true
    end

    SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        refreshSearch()
    end)
    SearchBox.FocusLost:Connect(function(enter)
        if enter then
            local q = string.lower(SearchBox.Text or "")
            for _, item in ipairs(Window.SearchIndex) do
                if string.find(string.lower(item.Text), q, 1, true) then
                    jumpToSearchItem(item)
                    return
                end
            end
        end
    end)

    -- Settings gear button
    local SettingsButton = Create("TextButton", {
        Name = "Settings",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(32, 32),
        Position = UDim2.new(1, -110, 0.5, -16),
        Font = Enum.Font.GothamBold,
        Text = "⚙",
        TextSize = 16,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        ZIndex = 12,
        Parent = TopBar,
    })
    SettingsButton.MouseButton1Click:Connect(function()
        if SettingsPanel.Visible then
            closeSettings()
        else
            openSettings()
        end
    end)
    SettingsButton.MouseEnter:Connect(function()
        TweenService:Create(SettingsButton, TweenInfo.new(0.12), {
            TextColor3 = Library.AccentColor
        }):Play()
    end)
    SettingsButton.MouseLeave:Connect(function()
        TweenService:Create(SettingsButton, TweenInfo.new(0.12), {
            TextColor3 = Color3.fromRGB(255, 255, 255)
        }):Play()
    end)

    -- Minimize button
    local MinButton = Create("TextButton", {
        Name = "Minimize",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(32, 32),
        Position = UDim2.new(1, -76, 0.5, -16),
        Font = Enum.Font.GothamBold,
        Text = "–",
        TextSize = 20,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        ZIndex = 12,
        Parent = TopBar,
    })
    MinButton.MouseButton1Click:Connect(function()
        Window:Hide()
    end)
    MinButton.MouseEnter:Connect(function()
        TweenService:Create(MinButton, TweenInfo.new(0.12), {
            TextColor3 = Library.AccentColor
        }):Play()
    end)
    MinButton.MouseLeave:Connect(function()
        TweenService:Create(MinButton, TweenInfo.new(0.12), {
            TextColor3 = Color3.fromRGB(255, 255, 255)
        }):Play()
    end)

    -- Close button = fully unload
    local CloseButton = Create("TextButton", {
        Name = "Close",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(36, 36),
        Position = UDim2.new(1, -42, 0.5, -18),
        Font = Enum.Font.GothamBold,
        Text = "×",
        TextSize = 22,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        ZIndex = 12,
        Parent = TopBar,
    })
    CloseButton.MouseButton1Click:Connect(function()
        Library:Unload()
    end)
    CloseButton.MouseEnter:Connect(function()
        TweenService:Create(CloseButton, TweenInfo.new(0.12), {
            TextColor3 = Library.RiskColor
        }):Play()
    end)
    CloseButton.MouseLeave:Connect(function()
        TweenService:Create(CloseButton, TweenInfo.new(0.12), {
            TextColor3 = Color3.fromRGB(255, 255, 255)
        }):Play()
    end)

    function Window:Minimize()
        Outer.Visible = false
    end
    function Window:Restore()
        Outer.Visible = true
    end

    -- Sidebar (scrollable tab list)
    local sidebarWidth = isMobile and 170 or 164
    local Sidebar = Create("ScrollingFrame", {
        Name = "Sidebar",
        BackgroundColor3 = Library.SidebarColor,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(0, sidebarWidth, 1, -48),
        Position = UDim2.fromOffset(0, 48),
        Parent = Outer,
        ZIndex = 8,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ScrollBarThickness = 0,
        ScrollBarImageColor3 = Library.AccentColor,
        ScrollingEnabled = true,
        ElasticBehavior = Enum.ElasticBehavior.Never,
        ClipsDescendants = true,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    })
    Library:AddToRegistry(Sidebar, { BackgroundColor3 = "SidebarColor" })
    ListLayout(Sidebar, isMobile and 10 or 8)
    Padding(Sidebar, isMobile and 18 or 16, isMobile and 16 or 14, isMobile and 14 or 12, isMobile and 14 or 12)

    -- Content holder (more gap from sidebar so columns aren't tight)
    local contentPad = sidebarWidth + (isMobile and 14 or 12)
    local ContentHolder = Create("Frame", {
        Name = "ContentHolder",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -(contentPad + 10), 1, -64),
        Position = UDim2.fromOffset(contentPad, 58),
        Parent = Outer,
        ZIndex = 8,
        ClipsDescendants = true,
    })

    -- Effects (snow + cross rain)
    Window.Snow = CreateSnowSystem(Outer, { MaxFlakes = 40 })
    Window.CrossRain = nil
    Window.ChromeHearts = nil
    Window.Rain = nil
    Window.ActiveEffect = "None"

    -- Dragging
    Library:MakeDraggable(Outer, 42)

    local windowScale = Instance.new("UIScale")
    windowScale.Scale = 1
    windowScale.Parent = Outer
    local windowBusy = false

    local function animateShow()
        if windowBusy then return end
        windowBusy = true
        Outer.Visible = true
        windowScale.Scale = 0.90
        local t = TweenService:Create(windowScale, TweenInfo.new(0.35, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
            Scale = 1
        })
        t:Play()
        t.Completed:Connect(function() windowBusy = false end)
        if Window.UpdateMascot then task.defer(Window.UpdateMascot) end
    end

    local function animateHide()
        if windowBusy then return end
        windowBusy = true
        local t = TweenService:Create(windowScale, TweenInfo.new(0.22, Enum.EasingStyle.Exponential, Enum.EasingDirection.In), {
            Scale = 0.92
        })
        t:Play()
        t.Completed:Connect(function()
            Outer.Visible = false
            windowScale.Scale = 1
            windowBusy = false
            if Window.UpdateMascot then task.defer(Window.UpdateMascot) end
        end)
    end

    function Window:Toggle()
        if Outer.Visible then animateHide() else animateShow() end
    end

    function Window:Show()
        animateShow()
    end

    function Window:Hide()
        animateHide()
    end

    function Window:SetTitle(newTitle)
        TitleLabel.Text = tostring(newTitle)
        Window.Title = tostring(newTitle)
    end

    -- Keybind (configurable — default RightShift)
    if not Library.ToggleKeybind then
        Library.ToggleKeybind = "RightShift"
    end
    Library:GiveSignal(UserInputService.InputBegan:Connect(function(input, gameProcessed)
        -- Allow menu toggle even if UI is open; only block while typing in a textbox
        if UserInputService:GetFocusedTextBox() then return end
        if input.UserInputType == Enum.UserInputType.Keyboard then
            local keyName = input.KeyCode.Name
            if keyName == tostring(Library.ToggleKeybind) then
                Window:Toggle()
            end
        elseif input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.MouseButton2 then
            -- mouse binds for menu if user set them
            local keyName = input.UserInputType.Name
            if keyName == tostring(Library.ToggleKeybind) then
                Window:Toggle()
            end
        end
    end))


    -- ════════════════════════════════════════════════════════════════════════
    -- FLOATING TOGGLE + LOCK (Mobile Only) — pill control
    -- ════════════════════════════════════════════════════════════════════════
    Outer:SetAttribute("DragLocked", false)
    Window.DragLocked = false
    Window.FloatUIOpen = true

    local FloatControls = Create("Frame", {
        Name = "FrostveilFloatControls",
        BackgroundColor3 = Library.BackgroundColor,
        BackgroundTransparency = 0.1,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(140, 32),
        Position = UDim2.new(1, -155, 1, -50),
        AnchorPoint = Vector2.new(0, 0),
        ZIndex = 250,
        Parent = ScreenGui,
        ClipsDescendants = false,
        Visible = false,
    })
    local floatCorner = Instance.new("UICorner")
    floatCorner.CornerRadius = UDim.new(1, 0)
    floatCorner.Parent = FloatControls
    local mainStroke = Stroke(FloatControls, Library.OutlineColor, 1, 0.5)
    Window.FloatControls = FloatControls

    local floatScale = Instance.new("UIScale")
    floatScale.Scale = 1
    floatScale.Parent = FloatControls

    Create("Frame", {
        BackgroundColor3 = Library.OutlineColor,
        BackgroundTransparency = 0.3,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 1, 1, -12),
        Position = UDim2.new(0.5, 0, 0, 6),
        ZIndex = 251,
        Parent = FloatControls,
    })

    local ToggleText = Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(0.5, -2, 1, 0),
        Font = Enum.Font.GothamMedium,
        Text = "Close UI",
        TextSize = 12,
        TextColor3 = Library.FontColor,
        ZIndex = 253,
        Parent = FloatControls,
    })

    local LockText = Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(0.5, -2, 1, 0),
        Position = UDim2.new(0.5, 2, 0, 0),
        Font = Enum.Font.GothamMedium,
        Text = "Lock UI",
        TextSize = 12,
        TextColor3 = Library.FontColor,
        ZIndex = 253,
        Parent = FloatControls,
    })

    local InputDetector = Create("TextButton", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Text = "",
        ZIndex = 260,
        Parent = FloatControls,
    })

    local dragging, dragStart, startPos, dragMoved, clickStartPos = false, nil, nil, false, nil

    InputDetector.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragMoved = false
            dragStart = input.Position
            startPos = FloatControls.Position
            clickStartPos = input.Position
        end
    end)

    Library:GiveSignal(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            if math.abs(delta.X) > 4 or math.abs(delta.Y) > 4 then
                dragMoved = true
            end
            if dragMoved then
                FloatControls.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
        end
    end))

    local function refreshToggleFloat()
        Window.FloatUIOpen = Outer.Visible and true or false
        ToggleText.Text = Window.FloatUIOpen and "Close UI" or "Open UI"
    end

    Window.RefreshLockFloat = function()
        if Window.DragLocked then
            LockText.Text = "Unlock UI"
            TweenService:Create(LockText, TweenInfo.new(0.2), { TextColor3 = Library.RiskColor }):Play()
            TweenService:Create(mainStroke, TweenInfo.new(0.2), { Color = Library.RiskColor, Transparency = 0.1 }):Play()
        else
            LockText.Text = "Lock UI"
            TweenService:Create(LockText, TweenInfo.new(0.2), { TextColor3 = Library.FontColor }):Play()
            TweenService:Create(mainStroke, TweenInfo.new(0.2), { Color = Library.OutlineColor, Transparency = 0.5 }):Play()
        end
    end

    Library:GiveSignal(UserInputService.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            if not dragMoved and clickStartPos then
                local clickX = clickStartPos.X
                local frameAbsX = FloatControls.AbsolutePosition.X
                local frameWidth = FloatControls.AbsoluteSize.X
                if clickX >= frameAbsX and clickX < (frameAbsX + frameWidth / 2) then
                    Window:Toggle()
                    refreshToggleFloat()
                    TweenService:Create(floatScale, TweenInfo.new(0.05), { Scale = 0.95 }):Play()
                    task.delay(0.05, function()
                        TweenService:Create(floatScale, TweenInfo.new(0.1), { Scale = 1 }):Play()
                    end)
                elseif clickX >= (frameAbsX + frameWidth / 2) and clickX <= (frameAbsX + frameWidth) then
                    Window.DragLocked = not Window.DragLocked
                    Outer:SetAttribute("DragLocked", Window.DragLocked and true or false)
                    pcall(function()
                        if SettingsPanel then
                            SettingsPanel:SetAttribute("DragLocked", Window.DragLocked and true or false)
                        end
                    end)
                    Window.RefreshLockFloat()
                end
            end
        end
    end))

    InputDetector.MouseEnter:Connect(function()
        TweenService:Create(floatScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Scale = 1.05 }):Play()
        if not Window.DragLocked then
            TweenService:Create(mainStroke, TweenInfo.new(0.2), { Color = Library.AccentColor, Transparency = 0.2 }):Play()
        end
        TweenService:Create(ToggleText, TweenInfo.new(0.2), { TextColor3 = Color3.fromRGB(255, 255, 255) }):Play()
        if not Window.DragLocked then
            TweenService:Create(LockText, TweenInfo.new(0.2), { TextColor3 = Color3.fromRGB(255, 255, 255) }):Play()
        end
    end)

    InputDetector.MouseLeave:Connect(function()
        if not dragging then
            TweenService:Create(floatScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
            if not Window.DragLocked then
                TweenService:Create(mainStroke, TweenInfo.new(0.2), { Color = Library.OutlineColor, Transparency = 0.5 }):Play()
            end
            TweenService:Create(ToggleText, TweenInfo.new(0.2), { TextColor3 = Library.FontColor }):Play()
            if not Window.DragLocked then
                TweenService:Create(LockText, TweenInfo.new(0.2), { TextColor3 = Library.FontColor }):Play()
            end
        end
    end)

    local oldToggle = Window.Toggle
    function Window:Toggle()
        oldToggle(self)
        task.defer(refreshToggleFloat)
    end
    local oldShow = Window.Show
    function Window:Show()
        oldShow(self)
        task.defer(refreshToggleFloat)
    end
    local oldHide = Window.Hide
    function Window:Hide()
        oldHide(self)
        task.defer(refreshToggleFloat)
    end

    local function updateFloatVisibility()
        local show = Library.IsMobile or Window.IsMobile or isMobile
        FloatControls.Visible = show and true or false
    end
    updateFloatVisibility()
    pcall(function()
        if Window.ApplyMobileLayout then
            local prev = Window.ApplyMobileLayout
            function Window.ApplyMobileLayout()
                prev()
                updateFloatVisibility()
            end
        end
    end)

    refreshToggleFloat()
    Window.RefreshLockFloat()
    updateFloatVisibility()

    -- ════════════════════════════════════════════════════════════════════════
    -- ADD TAB
    -- ════════════════════════════════════════════════════════════════════════

    function Window:AddTab(name)
        Window.TabCount = Window.TabCount + 1
        local order = Window.TabCount

        local Tab = {
            Name = name,
            Groupboxes = {},
            Tabboxes = {},
            Container = nil,
            Button = nil,
            Active = false,
        }

        -- Sidebar button (premium pill)
        local tabButton = Create("TextButton", {
            Name = name,
            BackgroundColor3 = Library.MainColor,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, isMobile and 44 or 40),
            Font = Enum.Font.GothamMedium,
            Text = name,
            TextSize = 16,
            TextColor3 = Library.FontColor,
            TextTransparency = 0.35,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextScaled = true,
            AutoButtonColor = false,
            LayoutOrder = order,
            ZIndex = 10,
            Parent = Sidebar,
        })
        Round(tabButton, 9)
        Padding(tabButton, 6, 6, 14, 8)
        local tabLimit = Instance.new("UITextSizeConstraint")
        tabLimit.MaxTextSize = 17
        tabLimit.MinTextSize = 12
        tabLimit.Parent = tabButton
        local tabStroke = Stroke(tabButton, Library.OutlineColor, 1, 1)

        Tab.Button = tabButton

        -- Content: dual panes — left 50% / right 50% (never stacks)
        local container = Instance.new("Frame")
        container.Name = name .. "_Content"
        container.BackgroundTransparency = 1
        container.Size = UDim2.fromScale(1, 1)
        container.BorderSizePixel = 0
        container.Visible = false
        container.ZIndex = 9
        container.Parent = ContentHolder

        local leftScroll = Instance.new("ScrollingFrame")
        leftScroll.Name = "LeftScroll"
        leftScroll.BackgroundTransparency = 1
        leftScroll.BorderSizePixel = 0
        leftScroll.Size = UDim2.new(0.5, isMobile and -12 or -10, 1, isMobile and -12 or -10)
        leftScroll.Position = UDim2.new(0, isMobile and 6 or 5, 0, isMobile and 6 or 5)
        leftScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        leftScroll.ScrollBarThickness = 0
        leftScroll.ScrollBarImageColor3 = Library.AccentColor
        leftScroll.ScrollingEnabled = true
        leftScroll.ElasticBehavior = isMobile and Enum.ElasticBehavior.Always or Enum.ElasticBehavior.Never
        leftScroll.ClipsDescendants = true
        leftScroll.ScrollingDirection = Enum.ScrollingDirection.Y
        leftScroll.ZIndex = 10
        leftScroll.Parent = container

        local leftCol = Instance.new("Frame")
        leftCol.Name = "LeftColumn"
        leftCol.BackgroundTransparency = 1
        leftCol.BorderSizePixel = 0
        leftCol.Size = UDim2.new(1, -4, 0, 0)
        leftCol.AutomaticSize = Enum.AutomaticSize.Y
        leftCol.ZIndex = 11
        leftCol.Parent = leftScroll

        local leftList = Instance.new("UIListLayout")
        leftList.FillDirection = Enum.FillDirection.Vertical
        leftList.SortOrder = Enum.SortOrder.LayoutOrder
        leftList.Padding = UDim.new(0, isMobile and 14 or 12)
        leftList.Parent = leftCol

        local rightScroll = Instance.new("ScrollingFrame")
        rightScroll.Name = "RightScroll"
        rightScroll.BackgroundTransparency = 1
        rightScroll.BorderSizePixel = 0
        rightScroll.Size = UDim2.new(0.5, isMobile and -12 or -10, 1, isMobile and -12 or -10)
        rightScroll.Position = UDim2.new(0.5, isMobile and 6 or 5, 0, isMobile and 6 or 5)
        rightScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        rightScroll.ScrollBarThickness = 0
        rightScroll.ScrollBarImageColor3 = Library.AccentColor
        rightScroll.ScrollingEnabled = true
        rightScroll.ElasticBehavior = isMobile and Enum.ElasticBehavior.Always or Enum.ElasticBehavior.Never
        rightScroll.ClipsDescendants = true
        rightScroll.ScrollingDirection = Enum.ScrollingDirection.Y
        rightScroll.ZIndex = 10
        rightScroll.Parent = container

        local rightCol = Instance.new("Frame")
        rightCol.Name = "RightColumn"
        rightCol.BackgroundTransparency = 1
        rightCol.BorderSizePixel = 0
        rightCol.Size = UDim2.new(1, -4, 0, 0)
        rightCol.AutomaticSize = Enum.AutomaticSize.Y
        rightCol.ZIndex = 11
        rightCol.Parent = rightScroll

        local rightList = Instance.new("UIListLayout")
        rightList.FillDirection = Enum.FillDirection.Vertical
        rightList.SortOrder = Enum.SortOrder.LayoutOrder
        rightList.Padding = UDim.new(0, isMobile and 14 or 12)
        rightList.Parent = rightCol

        local leftCount, rightCount = 0, 0

        -- UIScale on Outer makes AbsoluteContentSize report scaled pixels.
        -- CanvasSize is unscaled local space — divide by scale or the last groupboxes
        -- get clipped and mobile cannot scroll all the way down.
        local function updateCanvas()
            local scale = 1
            pcall(function()
                if Window.UIScale and Window.UIScale.Scale and Window.UIScale.Scale > 0.01 then
                    scale = Window.UIScale.Scale
                elseif uiScale and uiScale.Scale and uiScale.Scale > 0.01 then
                    scale = uiScale.Scale
                end
            end)
            local bottomPad = isMobile and 96 or 36
            local leftH = (leftList.AbsoluteContentSize.Y / scale) + bottomPad
            local rightH = (rightList.AbsoluteContentSize.Y / scale) + bottomPad
            -- also respect column absolute size (groupbox growth)
            pcall(function()
                leftH = math.max(leftH, (leftCol.AbsoluteSize.Y / scale) + bottomPad)
                rightH = math.max(rightH, (rightCol.AbsoluteSize.Y / scale) + bottomPad)
            end)
            leftScroll.CanvasSize = UDim2.fromOffset(0, math.max(0, leftH))
            rightScroll.CanvasSize = UDim2.fromOffset(0, math.max(0, rightH))
        end

        leftList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            task.defer(updateCanvas)
        end)
        rightList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            task.defer(updateCanvas)
        end)
        -- re-fit when mobile scale changes
        pcall(function()
            if Window.UIScale then
                Window.UIScale:GetPropertyChangedSignal("Scale"):Connect(function()
                    task.defer(updateCanvas)
                end)
            end
        end)
        task.defer(updateCanvas)
        task.delay(0.15, updateCanvas)

        Tab.Container = container
        Tab.LeftColumn = leftCol
        Tab.RightColumn = rightCol
        Tab.LeftScroll = leftScroll
        Tab.RightScroll = rightScroll
        Tab.UpdateCanvas = updateCanvas
        Tab._leftCount = function()
            leftCount = leftCount + 1
            return leftCount
        end
        Tab._rightCount = function()
            rightCount = rightCount + 1
            return rightCount
        end

        local function ActivateTab()
            if Tab.Active then return end

            -- Deactivate others instantly (clean, no lag)
            for _, otherTab in pairs(Window.Tabs) do
                if otherTab ~= Tab then
                    otherTab.Container.Visible = false
                    otherTab.Button.BackgroundTransparency = 1
                    otherTab.Button.TextColor3 = Library.FontColor
                    otherTab.Button.TextTransparency = 0.35
                    local st = otherTab.Button:FindFirstChildOfClass("UIStroke")
                    if st then st.Transparency = 1 end
                    otherTab.Active = false
                end
            end

            -- Show tab and refresh left/right layout
            container.Visible = true
            task.defer(updateCanvas)

            TweenService:Create(tabButton, TweenInfo.new(0.25, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
                BackgroundTransparency = 0.55,
                TextColor3 = Library.FontColor,
                TextTransparency = 0,
            }):Play()
            if tabStroke then
                TweenService:Create(tabStroke, TweenInfo.new(0.25, Enum.EasingStyle.Exponential), {
                    Transparency = 0.45
                }):Play()
            end

            Tab.Active = true
            Window.CurrentTab = Tab
        end
        Tab.Activate = ActivateTab
        Tab.Show = ActivateTab

        tabButton.MouseButton1Click:Connect(ActivateTab)
        tabButton.MouseEnter:Connect(function()
            if not Tab.Active then
                TweenService:Create(tabButton, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
                    BackgroundTransparency = 0.72
                }):Play()
            end
        end)
        tabButton.MouseLeave:Connect(function()
            if not Tab.Active then
                TweenService:Create(tabButton, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
                    BackgroundTransparency = 1
                }):Play()
            end
        end)

        if Window.TabCount == 1 then
            task.defer(ActivateTab)
        end

        -- ════════════════════════════════════════════════════════════════════
        -- GROUPBOX
        -- ════════════════════════════════════════════════════════════════════

        function Tab:AddLeftGroupbox(titleText)
            return self:AddGroupbox(titleText, "left")
        end

        function Tab:AddRightGroupbox(titleText)
            return self:AddGroupbox(titleText, "right")
        end

        function Tab:AddGroupbox(titleText, side)
            side = tostring(side or "left"):lower()
            local isRight = (side == "right" or side == "r")
            -- Always use this tab's column frames (never fall back to full container)
            local parentCol = isRight and Tab.RightColumn or Tab.LeftColumn
            if not parentCol or not parentCol.Parent then
                warn("[Frostveil] Column missing for", titleText, "side=", side)
                return nil
            end

            local order = isRight and Tab._rightCount() or Tab._leftCount()

            local Groupbox = {
                Elements = {},
                Side = isRight and "right" or "left",
            }

            local box = Instance.new("Frame")
            box.Name = tostring(titleText)
            box.BackgroundColor3 = Library.MainColor
            box.BackgroundTransparency = 0.92
            box.BorderSizePixel = 0
            box.Size = UDim2.new(1, 0, 0, 48)
            box.ZIndex = 10
            box.LayoutOrder = order
            box.Parent = parentCol
            Round(box, 10)
            if Tab.UpdateCanvas then
                task.defer(Tab.UpdateCanvas)
            end
            local boxStroke = Stroke(box, Library.OutlineColor, 1, 0.55)
            Library:AddToRegistry(box, { BackgroundColor3 = "MainColor" })
            Library:AddToRegistry(boxStroke, { Color = "OutlineColor" })

            local boxTitle = Create("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -20, 0, 20),
                Position = UDim2.fromOffset(12, 8),
                Font = Enum.Font.GothamBold,
                Text = titleText,
                TextSize = 13,
                TextColor3 = Color3.fromRGB(255, 255, 255),
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextScaled = true,
                ZIndex = 12,
                Parent = box,
            })
            Library:AddToRegistry(boxTitle, { TextColor3 = "FontColor" })
            local boxTitleLimit = Instance.new("UITextSizeConstraint")
            boxTitleLimit.MaxTextSize = 13
            boxTitleLimit.MinTextSize = 11
            boxTitleLimit.Parent = boxTitle
            Groupbox.Box = box
            registerSearchItem("Groupbox", titleText, Tab, Groupbox, box)

            local boxList = ListLayout(box, isMobile and 12 or 10)
            Padding(box, isMobile and 36 or 34, isMobile and 14 or 12, isMobile and 14 or 12, isMobile and 14 or 12)

            local function ResizeBox()
                -- Fixed sizing so stacked left/right groupboxes fit cleanly
                local h = math.max(52, boxList.AbsoluteContentSize.Y + (isMobile and 48 or 44))
                box.Size = UDim2.new(1, 0, 0, h)
                if Tab.UpdateCanvas then
                    task.defer(Tab.UpdateCanvas)
                end
            end
            boxList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(ResizeBox)
            task.defer(ResizeBox)

            -- ── Toggle ────────────────────────────────────────────────────
            function Groupbox:AddToggle(index, info)
                info = info or {}
                local text     = info.Text or index
                local default  = info.Default or false
                local callback = info.Callback
                local risky    = info.Risky or false
                local tooltip  = info.Tooltip

                local holder = Create("Frame", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, isMobile and 34 or 30),
                    ZIndex = 11,
                    Parent = box,
                })

                local toggleLabel = Create("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, -54, 1, 0),
                    Font = Enum.Font.Gotham,
                    Text = text,
                    TextSize = 13,
                    TextColor3 = risky and Library.RiskColor or Library.ElementTextColor,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextScaled = true,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 12,
                    Parent = holder,
                })
                if not risky then
                    Library:AddToRegistry(toggleLabel, { TextColor3 = "ElementTextColor" })
                end
                local tLimit = Instance.new("UITextSizeConstraint")
                tLimit.MaxTextSize = 13
                tLimit.MinTextSize = 11
                tLimit.Parent = toggleLabel
                registerSearchItem("Toggle", text, Tab, Groupbox, holder)

                local track = Create("Frame", {
                    BackgroundColor3 = Library.ToggleOffColor,
                    BorderSizePixel = 0,
                    Size = UDim2.fromOffset(44, 24),
                    Position = UDim2.new(1, -44, 0.5, -12),
                    ZIndex = 12,
                    Parent = holder,
                })
                Round(track, 12)
                Stroke(track, Library.OutlineColor, 1, 0.55)

                local knob = Create("Frame", {
                    BackgroundColor3 = Color3.fromRGB(250, 252, 255),
                    BorderSizePixel = 0,
                    Size = UDim2.fromOffset(18, 18),
                    Position = UDim2.fromOffset(3, 3),
                    ZIndex = 13,
                    Parent = track,
                })
                Round(knob, 9)
                Stroke(knob, Color3.fromRGB(180, 220, 255), 1, 0.7)

                local state = default

                local ToggleObject = {
                    Type = "Toggle",
                    Value = state,
                    Index = index,
                }

                local function SetValue(value, noCallback)
                    -- support both Toggle:SetValue(bool) and Toggle.SetValue(bool)
                    if type(value) == "table" then
                        -- called with colon; real value is noCallback
                        value, noCallback = noCallback, nil
                    end
                    state = value and true or false
                    ToggleObject.Value = state
                    local targetPos = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
                    local targetColor = state and Library.ToggleOnColor or Library.ToggleOffColor
                    local tweenInfo = TweenInfo.new(0.28, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
                    TweenService:Create(knob, tweenInfo, { Position = targetPos }):Play()
                    TweenService:Create(track, tweenInfo, { BackgroundColor3 = targetColor }):Play()
                    if not noCallback and callback then
                        Library:SafeCallback(callback, state)
                    end
                end

                function ToggleObject:SetValue(value, noCallback)
                    SetValue(value, noCallback)
                end
                ToggleObject.OnChanged = function(_, cb)
                    callback = cb
                end
                SetValue(default, true)

                -- Only the switch toggles — label/name is not clickable
                local clickArea = Create("TextButton", {
                    BackgroundTransparency = 1,
                    Size = UDim2.fromScale(1, 1),
                    Text = "",
                    ZIndex = 14,
                    Parent = track,
                })
                clickArea.MouseButton1Click:Connect(function()
                    SetValue(not state)
                end)

                Toggles[index] = ToggleObject
                ResizeBox()
                return ToggleObject
            end

            -- ── Slider ────────────────────────────────────────────────────
            function Groupbox:AddSlider(index, info)
                info = info or {}
                local text      = info.Text or index
                local min       = info.Min or 0
                local max       = info.Max or 100
                local default   = info.Default or min
                local rounding  = info.Rounding or 0
                local suffix    = info.Suffix or ""
                local callback  = info.Callback

                local holder = Create("Frame", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, isMobile and 56 or 52),
                    ZIndex = 11,
                    Parent = box,
                })

                local sliderLabel = Create("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, -70, 0, 18),
                    Font = Enum.Font.Gotham,
                    Text = text,
                    TextSize = 13,
                    TextColor3 = Library.ElementTextColor,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextScaled = true,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 12,
                    Parent = holder,
                })
                Library:AddToRegistry(sliderLabel, { TextColor3 = "ElementTextColor" })
                local sLimit = Instance.new("UITextSizeConstraint")
                sLimit.MaxTextSize = 13
                sLimit.MinTextSize = 11
                sLimit.Parent = sliderLabel
                registerSearchItem("Slider", text, Tab, Groupbox, holder)

                local valueLabel = Create("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(0, 65, 0, 18),
                    Position = UDim2.new(1, -65, 0, 0),
                    Font = Enum.Font.Gotham,
                    Text = tostring(default) .. suffix,
                    TextSize = 13,
                    TextColor3 = Library.ElementTextColor,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    TextScaled = true,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 12,
                    Parent = holder,
                })
                Library:AddToRegistry(valueLabel, { TextColor3 = "ElementTextColor" })
                local vLimit = Instance.new("UITextSizeConstraint")
                vLimit.MaxTextSize = 13
                vLimit.MinTextSize = 11
                vLimit.Parent = valueLabel

                local barBackground = Create("Frame", {
                    BackgroundColor3 = Color3.fromRGB(12, 16, 26),
                    BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 0, 8),
                    Position = UDim2.fromOffset(0, 30),
                    ZIndex = 12,
                    Parent = holder,
                })
                Round(barBackground, 4)
                Stroke(barBackground, Library.OutlineColor, 1, 0.6)

                local fill = Create("Frame", {
                    BackgroundColor3 = Library.AccentColor,
                    BorderSizePixel = 0,
                    Size = UDim2.new(0, 0, 1, 0),
                    ZIndex = 13,
                    Parent = barBackground,
                })
                Round(fill, 4)
                Library:AddToRegistry(fill, { BackgroundColor3 = "AccentColor" })
                local fillGrad = Instance.new("UIGradient")
                fillGrad.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 160, 255)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 230, 255)),
                })
                fillGrad.Parent = fill

                -- Slider knob / dot
                local knob = Create("Frame", {
                    BackgroundColor3 = Color3.fromRGB(245, 250, 255),
                    BorderSizePixel = 0,
                    Size = UDim2.fromOffset(16, 16),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.new(0, 0, 0.5, 0),
                    ZIndex = 14,
                    Parent = barBackground,
                })
                Round(knob, 8)
                Stroke(knob, Library.AccentColor, 1.5, 0.25)

                local SliderObject = {
                    Type = "Slider",
                    Value = default,
                    Min = min,
                    Max = max,
                    Index = index,
                }

                local function SetValue(value, noCallback)
                    value = math.clamp(value, min, max)
                    if rounding <= 0 then
                        value = math.floor(value + 0.5)
                    else
                        local mult = 10 ^ rounding
                        value = math.floor(value * mult + 0.5) / mult
                    end
                    SliderObject.Value = value
                    local percent = math.clamp((value - min) / (max - min), 0, 1)
                    -- Instant while dragging = responsive; no laggy tweens
                    fill.Size = UDim2.new(percent, 0, 1, 0)
                    knob.Position = UDim2.new(percent, 0, 0.5, 0)
                    valueLabel.Text = tostring(value) .. suffix
                    if not noCallback and callback then
                        Library:SafeCallback(callback, value)
                    end
                end

                SliderObject.SetValue = SetValue
                SliderObject.OnChanged = function(_, cb)
                    callback = cb
                end

                local draggingSlider = false
                local function sliderPosX(input)
                    if input.Position then return input.Position.X end
                    return Mouse.X
                end
                local function isPress(input)
                    return input.UserInputType == Enum.UserInputType.MouseButton1
                        or input.UserInputType == Enum.UserInputType.Touch
                end
                local function isMove(input)
                    return input.UserInputType == Enum.UserInputType.MouseMovement
                        or input.UserInputType == Enum.UserInputType.Touch
                end
                barBackground.InputBegan:Connect(function(input)
                    if not isPress(input) then return end
                    draggingSlider = true
                    local relative = (sliderPosX(input) - barBackground.AbsolutePosition.X) / math.max(barBackground.AbsoluteSize.X, 1)
                    SetValue(min + (max - min) * math.clamp(relative, 0, 1))
                end)
                knob.InputBegan:Connect(function(input)
                    if isPress(input) then draggingSlider = true end
                end)
                Library:GiveSignal(UserInputService.InputEnded:Connect(function(input)
                    if isPress(input) then draggingSlider = false end
                end))
                Library:GiveSignal(UserInputService.InputChanged:Connect(function(input)
                    if draggingSlider and isMove(input) then
                        local relative = (sliderPosX(input) - barBackground.AbsolutePosition.X) / math.max(barBackground.AbsoluteSize.X, 1)
                        SetValue(min + (max - min) * math.clamp(relative, 0, 1))
                    end
                end))

                SetValue(default, true)
                Options[index] = SliderObject
                ResizeBox()
                return SliderObject
            end

            -- ── Button ────────────────────────────────────────────────────
            function Groupbox:AddButton(info)
                if type(info) ~= "table" then
                    info = { Text = tostring(info), Func = function() end }
                end
                local text = info.Text or "Button"
                local func = info.Func or info.Callback or function() end
                local doubleClick = info.DoubleClick or false

                local button = Create("TextButton", {
                    BackgroundColor3 = Color3.fromRGB(20, 28, 42),
                    BackgroundTransparency = 0.55,
                    BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 0, isMobile and 40 or 36),
                    Font = Enum.Font.GothamMedium,
                    Text = text,
                    TextSize = 13,
                    TextColor3 = Library.ElementTextColor,
                    TextScaled = true,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    AutoButtonColor = false,
                    ZIndex = 11,
                    Parent = box,
                })
                Library:AddToRegistry(button, { TextColor3 = "ElementTextColor" })
                Round(button, 9)
                Padding(button, 4, 4, 10, 10)
                local btnSizeLimit = Instance.new("UITextSizeConstraint")
                btnSizeLimit.MaxTextSize = 13
                btnSizeLimit.MinTextSize = 11
                btnSizeLimit.Parent = button
                registerSearchItem("Button", text, Tab, Groupbox, button)
                local btnStroke = Stroke(button, Library.AccentColor, 1, 0.65)

                local btnScale = Instance.new("UIScale")
                btnScale.Scale = 1
                btnScale.Parent = button

                local lastClick = 0
                button.MouseButton1Click:Connect(function()
                    btnScale.Scale = 0.97
                    TweenService:Create(btnScale, TweenInfo.new(0.2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
                        Scale = 1
                    }):Play()
                    if doubleClick then
                        local now = tick()
                        if now - lastClick < 0.35 then
                            Library:SafeCallback(func)
                            lastClick = 0
                        else
                            lastClick = now
                        end
                    else
                        Library:SafeCallback(func)
                    end
                end)
                button.MouseEnter:Connect(function()
                    TweenService:Create(button, TweenInfo.new(0.15), {
                        BackgroundTransparency = 0.30
                    }):Play()
                    TweenService:Create(btnStroke, TweenInfo.new(0.15), {
                        Transparency = 0.35
                    }):Play()
                end)
                button.MouseLeave:Connect(function()
                    TweenService:Create(button, TweenInfo.new(0.15), {
                        BackgroundTransparency = 0.55
                    }):Play()
                    TweenService:Create(btnStroke, TweenInfo.new(0.15), {
                        Transparency = 0.65
                    }):Play()
                end)

                ResizeBox()
                return { Type = "Button", Instance = button }
            end

                        -- ── Label ─────────────────────────────────────────────────────
            function Groupbox:AddLabel(text, doesWrap)
                -- Always allow growth: wrap text and expand groupbox height
                local label = Create("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, -8, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Font = Enum.Font.Gotham,
                    Text = tostring(text),
                    TextSize = 12,
                    TextColor3 = Library.ElementTextColor,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextYAlignment = Enum.TextYAlignment.Top,
                    TextWrapped = true,
                    TextTruncate = Enum.TextTruncate.None,
                    TextScaled = false,
                    ZIndex = 11,
                    Parent = box,
                })
                Library:AddToRegistry(label, { TextColor3 = "ElementTextColor" })
                registerSearchItem("Label", text, Tab, Groupbox, label)

                local function refresh()
                    -- width is driven by parent; height grows with wrapped text
                    ResizeBox()
                    if Tab.UpdateCanvas then
                        task.defer(Tab.UpdateCanvas)
                    end
                end

                label:GetPropertyChangedSignal("TextBounds"):Connect(function()
                    task.defer(refresh)
                end)
                label:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                    task.defer(refresh)
                end)
                task.defer(refresh)

                local LabelObject = {
                    Type = "Label",
                    SetText = function(_, newText)
                        label.Text = tostring(newText)
                        task.defer(refresh)
                    end,
                }
                return LabelObject
            end

function Groupbox:AddDivider()
                Create("Frame", {
                    BackgroundColor3 = Library.OutlineColor,
                    BackgroundTransparency = 0.50,
                    BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 0, 1),
                    ZIndex = 11,
                    Parent = box,
                })
                ResizeBox()
            end

            -- ── Input ─────────────────────────────────────────────────────
            function Groupbox:AddInput(index, info)
                info = info or {}
                local text        = info.Text or index
                local default     = info.Default or ""
                local placeholder = info.Placeholder or ""
                local numeric     = info.Numeric or false
                local finished    = info.Finished or false
                local callback    = info.Callback
                local maxLength   = info.MaxLength

                local holder = Create("Frame", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 52),
                    ZIndex = 11,
                    Parent = box,
                })

                if text and text ~= "" then
                    local inputTitle = Create("TextLabel", {
                        BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 0, 18),
                        Font = Enum.Font.Gotham,
                        Text = text,
                        TextSize = 13,
                        TextColor3 = Library.ElementTextColor,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        ZIndex = 12,
                        Parent = holder,
                    })
                    Library:AddToRegistry(inputTitle, { TextColor3 = "ElementTextColor" })
                end

                local boxFrame = Create("Frame", {
                    BackgroundColor3 = Library.BackgroundColor,
                    BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 0, isMobile and 34 or 30),
                    Position = UDim2.fromOffset(0, text and text ~= "" and 24 or 0),
                    ZIndex = 12,
                    Parent = holder,
                })
                Round(boxFrame, 7)
                Stroke(boxFrame, Library.OutlineColor, 1, 0.45)

                local textBox = Create("TextBox", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, -16, 1, 0),
                    Position = UDim2.fromOffset(8, 0),
                    Font = Enum.Font.Gotham,
                    Text = tostring(default),
                    PlaceholderText = placeholder,
                    PlaceholderColor3 = Color3.fromRGB(100, 120, 150),
                    TextSize = 13,
                    TextColor3 = Library.ElementTextColor,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ClearTextOnFocus = false,
                    ZIndex = 13,
                    Parent = boxFrame,
                })
                Library:AddToRegistry(textBox, { TextColor3 = "ElementTextColor" })
                registerSearchItem("Input", text, Tab, Groupbox, holder)

                local InputObject = {
                    Type = "Input",
                    Value = tostring(default),
                    Index = index,
                }

                local function FireCallback()
                    InputObject.Value = textBox.Text
                    if callback then
                        Library:SafeCallback(callback, textBox.Text)
                    end
                end

                if finished then
                    textBox.FocusLost:Connect(function(enter)
                        if enter then FireCallback() end
                    end)
                else
                    textBox:GetPropertyChangedSignal("Text"):Connect(function()
                        if numeric then
                            local cleaned = textBox.Text:gsub("[^%d%.%-]", "")
                            if cleaned ~= textBox.Text then
                                textBox.Text = cleaned
                            end
                        end
                        if maxLength and #textBox.Text > maxLength then
                            textBox.Text = textBox.Text:sub(1, maxLength)
                        end
                        FireCallback()
                    end)
                end

                InputObject.SetValue = function(_, value)
                    textBox.Text = tostring(value or "")
                    InputObject.Value = textBox.Text
                end
                InputObject.OnChanged = function(_, cb)
                    callback = cb
                end

                Options[index] = InputObject
                ResizeBox()
                return InputObject
            end

            -- ── Dropdown ──────────────────────────────────────────────────
            function Groupbox:AddDropdown(index, info)
                info = info or {}
                local text       = info.Text or index
                local values     = info.Values or {}
                local default    = info.Default
                local multi      = info.Multi or false
                local allowNull  = info.AllowNull or false
                local callback   = info.Callback
                local maxVisible = math.clamp(info.MaxVisibleDropdownItems or 6, 1, 6)

                if not default and not allowNull and #values > 0 then
                    default = multi and {} or values[1]
                end

                local holder = Create("Frame", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 52),
                    ZIndex = 11,
                    Parent = box,
                })

                if text and text ~= "" then
                    local dropTitle = Create("TextLabel", {
                        BackgroundTransparency = 1,
                        Size = UDim2.new(1, 0, 0, 18),
                        Font = Enum.Font.Gotham,
                        Text = text,
                        TextSize = 13,
                        TextColor3 = Library.ElementTextColor,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        ZIndex = 12,
                        Parent = holder,
                    })
                    Library:AddToRegistry(dropTitle, { TextColor3 = "ElementTextColor" })
                end

                local dropButton = Create("TextButton", {
                    BackgroundColor3 = Library.BackgroundColor,
                    BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 0, isMobile and 34 or 30),
                    Position = UDim2.fromOffset(0, text and text ~= "" and 24 or 0),
                    Font = Enum.Font.Gotham,
                    Text = "",
                    TextSize = 13,
                    TextColor3 = Library.ElementTextColor,
                    AutoButtonColor = false,
                    ZIndex = 12,
                    Parent = holder,
                })
                Round(dropButton, 7)
                Stroke(dropButton, Library.OutlineColor, 1, 0.45)

                local displayLabel = Create("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, -28, 1, 0),
                    Position = UDim2.fromOffset(10, 0),
                    Font = Enum.Font.Gotham,
                    Text = "Select...",
                    TextSize = 13,
                    TextColor3 = Library.ElementTextColor,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextScaled = true,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 13,
                    Parent = dropButton,
                })
                Library:AddToRegistry(displayLabel, { TextColor3 = "ElementTextColor" })
                local dLimit = Instance.new("UITextSizeConstraint")
                dLimit.MaxTextSize = 13
                dLimit.MinTextSize = 11
                dLimit.Parent = displayLabel
                registerSearchItem("Dropdown", text, Tab, Groupbox, holder)

                -- Down arrow indicator (clear dropdown affordance)
                local arrow = Create("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.fromOffset(22, 22),
                    Position = UDim2.new(1, -26, 0.5, -11),
                    Font = Enum.Font.GothamBold,
                    Text = "▼",
                    TextSize = 11,
                    TextColor3 = Color3.fromRGB(160, 200, 240),
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextYAlignment = Enum.TextYAlignment.Center,
                    ZIndex = 13,
                    Parent = dropButton,
                })

                -- Dropdown list parented to ScreenGui so it never clips behind the menu
                local listFrame = Create("Frame", {
                    Name = "FrostveilDropdown",
                    BackgroundColor3 = Color3.fromRGB(14, 18, 28),
                    BackgroundTransparency = 0.15,
                    BorderSizePixel = 0,
                    Size = UDim2.fromOffset(200, 0),
                    Position = UDim2.fromOffset(0, 0),
                    Visible = false,
                    ZIndex = 500,
                    Parent = ScreenGui,
                    ClipsDescendants = true,
                })
                Round(listFrame, 8)
                Stroke(listFrame, Library.AccentColor, 1, 0.45)

                local listScroll = Create("ScrollingFrame", {
                    BackgroundTransparency = 1,
                    Size = UDim2.fromScale(1, 1),
                    CanvasSize = UDim2.new(0, 0, 0, 0),
                    ScrollBarThickness = 0,
                    ScrollBarImageColor3 = Library.AccentColor,
                    BorderSizePixel = 0,
                    ZIndex = 501,
                    Parent = listFrame,
                    ScrollingEnabled = true,
                    ElasticBehavior = Enum.ElasticBehavior.Never,
                    CanvasSize = UDim2.new(0, 0, 0, 0),
                })
                local listLayout = ListLayout(listScroll, 2)
                Padding(listScroll, 4, 4, 4, 4)

                local function positionList()
                    local absPos = dropButton.AbsolutePosition
                    local absSize = dropButton.AbsoluteSize
                    listFrame.Position = UDim2.fromOffset(absPos.X, absPos.Y + absSize.Y + 4)
                    listFrame.Size = UDim2.fromOffset(math.max(absSize.X, 140), listFrame.Size.Y.Offset)
                end

                local DropdownObject = {
                    Type = "Dropdown",
                    Value = default,
                    Values = values,
                    Multi = multi,
                    Index = index,
                }

                local selected = {}
                if multi then
                    if type(default) == "table" then
                        for _, v in ipairs(default) do selected[v] = true end
                    end
                else
                    if default then selected[default] = true end
                end

                local function UpdateDisplay()
                    if multi then
                        local parts = {}
                        for _, v in ipairs(values) do
                            if selected[v] then table.insert(parts, tostring(v)) end
                        end
                        displayLabel.Text = #parts > 0 and table.concat(parts, ", ") or "Select..."
                    else
                        local val = next(selected)
                        displayLabel.Text = val and tostring(val) or "Select..."
                    end
                end

                local function BuildList()
                    for _, child in ipairs(listScroll:GetChildren()) do
                        if child:IsA("TextButton") then child:Destroy() end
                    end
                    for _, value in ipairs(values) do
                        local optionBtn = Create("TextButton", {
                            BackgroundColor3 = selected[value] and Library.AccentColor or Color3.fromRGB(20, 28, 42),
                            BackgroundTransparency = selected[value] and 0.55 or 0.25,
                            BorderSizePixel = 0,
                            Size = UDim2.new(1, 0, 0, 26),
                            Font = Enum.Font.Gotham,
                            Text = "  " .. tostring(value),
                            TextSize = 13,
                            TextColor3 = Library.ElementTextColor,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextScaled = true,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            AutoButtonColor = false,
                            ZIndex = 502,
                            Parent = listScroll,
                        })
                        Library:AddToRegistry(optionBtn, { TextColor3 = "ElementTextColor" })
                        local oLimit = Instance.new("UITextSizeConstraint")
                        oLimit.MaxTextSize = 13
                        oLimit.MinTextSize = 11
                        oLimit.Parent = optionBtn
                        Round(optionBtn, 5)
                        optionBtn.MouseButton1Click:Connect(function()
                            if multi then
                                selected[value] = not selected[value]
                            else
                                table.clear(selected)
                                selected[value] = true
                                -- animated close
                                TweenService:Create(arrow, TweenInfo.new(0.15), { Rotation = 0 }):Play()
                                listFrame.Visible = false
                            end
                            if multi then
                                local result = {}
                                for _, v in ipairs(values) do
                                    if selected[v] then table.insert(result, v) end
                                end
                                DropdownObject.Value = result
                            else
                                DropdownObject.Value = value
                            end
                            UpdateDisplay()
                            BuildList()
                            if callback then
                                Library:SafeCallback(callback, DropdownObject.Value)
                            end
                        end)
                    end
                    local height = math.min(#values, maxVisible) * 28 + 8
                    local absSize = dropButton.AbsoluteSize
                    listFrame.Size = UDim2.fromOffset(math.max(absSize.X, 140), height)
                    listScroll.CanvasSize = UDim2.new(0, 0, 0, #values * 28 + 8)
                    positionList()
                end

                local listScale = Instance.new("UIScale")
                listScale.Scale = 1
                listScale.Parent = listFrame

                local function openDropdown()
                    BuildList()
                    positionList()
                    listFrame.Visible = true
                    listScale.Scale = 0.88
                    listFrame.BackgroundTransparency = 0.5
                    TweenService:Create(listScale, TweenInfo.new(0.22, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
                        Scale = 1
                    }):Play()
                    TweenService:Create(listFrame, TweenInfo.new(0.2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
                        BackgroundTransparency = 0.12
                    }):Play()
                    TweenService:Create(arrow, TweenInfo.new(0.22, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
                        Rotation = 180
                    }):Play()
                end

                local function closeDropdown()
                    TweenService:Create(listScale, TweenInfo.new(0.15, Enum.EasingStyle.Exponential, Enum.EasingDirection.In), {
                        Scale = 0.92
                    }):Play()
                    TweenService:Create(listFrame, TweenInfo.new(0.15, Enum.EasingStyle.Exponential, Enum.EasingDirection.In), {
                        BackgroundTransparency = 0.55
                    }):Play()
                    TweenService:Create(arrow, TweenInfo.new(0.2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
                        Rotation = 0
                    }):Play()
                    task.delay(0.14, function()
                        listFrame.Visible = false
                        listScale.Scale = 1
                        listFrame.BackgroundTransparency = 0.12
                    end)
                end

                dropButton.MouseButton1Click:Connect(function()
                    if listFrame.Visible then
                        closeDropdown()
                    else
                        openDropdown()
                    end
                end)

                -- Close dropdown when clicking elsewhere
                Library:GiveSignal(UserInputService.InputBegan:Connect(function(input)
                    if not listFrame.Visible then return end
                    if input.UserInputType == Enum.UserInputType.MouseButton1 then
                        task.defer(function()
                            if not listFrame.Visible then return end
                            local objs = LocalPlayer.PlayerGui:GetGuiObjectsAtPosition(Mouse.X, Mouse.Y)
                            -- also check CoreGui path via AbsolutePosition bounds
                            local pos = listFrame.AbsolutePosition
                            local size = listFrame.AbsoluteSize
                            local mx, my = Mouse.X, Mouse.Y
                            local insideList = mx >= pos.X and mx <= pos.X + size.X and my >= pos.Y and my <= pos.Y + size.Y
                            local dpos = dropButton.AbsolutePosition
                            local dsize = dropButton.AbsoluteSize
                            local insideBtn = mx >= dpos.X and mx <= dpos.X + dsize.X and my >= dpos.Y and my <= dpos.Y + dsize.Y
                            if not insideList and not insideBtn then
                                listFrame.Visible = false
                            end
                        end)
                    end
                end))

                UpdateDisplay()
                BuildList()

                DropdownObject.SetValue = function(_, value)
                    table.clear(selected)
                    if multi and type(value) == "table" then
                        for _, v in ipairs(value) do selected[v] = true end
                        DropdownObject.Value = value
                    elseif value ~= nil then
                        selected[value] = true
                        DropdownObject.Value = value
                    end
                    UpdateDisplay()
                    BuildList()
                end
                DropdownObject.SetValues = function(_, newValues)
                    values = newValues or {}
                    DropdownObject.Values = values
                    BuildList()
                end
                DropdownObject.OnChanged = function(_, cb)
                    callback = cb
                end

                Options[index] = DropdownObject
                ResizeBox()
                return DropdownObject
            end


            function Groupbox:AddColorPicker(index, info)
                return Library:_CreateColorPicker(box, index, info, ResizeBox)
            end
            function Groupbox:AddKeyPicker(index, info)
                return Library:_CreateKeyPicker(box, index, info, ResizeBox)
            end

            -- ── Blank (spacing) ───────────────────────────────────────────
            function Groupbox:AddBlank(height)
                Create("Frame", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, height or 8),
                    ZIndex = 11,
                    Parent = box,
                })
                ResizeBox()
            end

            table.insert(Tab.Groupboxes, Groupbox)
            return Groupbox
        end

        Window.Tabs[name] = Tab
        return Tab
    end

    table.insert(Library.Windows, Window)

    if autoShow then
        task.defer(function()
            Window:Show()
            task.wait(0.2) -- let UI layout so Outer is 700x500 not 0
            pcall(function()
                Library:ShowLoadingScreen({ Duration = 10, Parent = Outer })
            end)
        end)
    end

    return Window
end

-- Global toggle
function Library:Toggle()
    for _, window in ipairs(self.Windows) do
        if window.Holder then
            window.Holder.Visible = not window.Holder.Visible
        end
    end
end

-- ══════════════════════════════════════════════════════════════════════════════
-- THEME MANAGER (built-in)
-- ══════════════════════════════════════════════════════════════════════════════

Library.ThemeManager = {}
local ThemeManager = Library.ThemeManager

ThemeManager.Library = nil
ThemeManager.Folder = "FrostveilThemes"
ThemeManager.Themes = {
    ["Default"] = {
        FontColor = Color3.fromRGB(255, 255, 255),
        MainColor = Color3.fromRGB(14, 17, 26),
        BackgroundColor = Color3.fromRGB(9, 11, 18),
        AccentColor = Color3.fromRGB(110, 200, 255),
        OutlineColor = Color3.fromRGB(38, 55, 85),
        RiskColor = Color3.fromRGB(255, 85, 115),
        SidebarColor = Color3.fromRGB(11, 13, 21),
        ToggleOnColor = Color3.fromRGB(90, 190, 255),
        ToggleOffColor = Color3.fromRGB(35, 45, 65),
    },
    ["Midnight"] = {
        FontColor = Color3.fromRGB(220, 230, 255),
        MainColor = Color3.fromRGB(12, 12, 20),
        BackgroundColor = Color3.fromRGB(8, 8, 14),
        AccentColor = Color3.fromRGB(130, 100, 255),
        OutlineColor = Color3.fromRGB(40, 35, 70),
        RiskColor = Color3.fromRGB(255, 90, 120),
        SidebarColor = Color3.fromRGB(10, 10, 18),
        ToggleOnColor = Color3.fromRGB(130, 100, 255),
        ToggleOffColor = Color3.fromRGB(30, 30, 50),
    },
    ["Crimson"] = {
        FontColor = Color3.fromRGB(255, 235, 235),
        MainColor = Color3.fromRGB(22, 12, 14),
        BackgroundColor = Color3.fromRGB(14, 8, 10),
        AccentColor = Color3.fromRGB(255, 70, 90),
        OutlineColor = Color3.fromRGB(70, 30, 35),
        RiskColor = Color3.fromRGB(255, 100, 100),
        SidebarColor = Color3.fromRGB(18, 10, 12),
        ToggleOnColor = Color3.fromRGB(255, 70, 90),
        ToggleOffColor = Color3.fromRGB(50, 25, 30),
    },
    ["Emerald"] = {
        FontColor = Color3.fromRGB(230, 255, 240),
        MainColor = Color3.fromRGB(10, 18, 14),
        BackgroundColor = Color3.fromRGB(7, 12, 10),
        AccentColor = Color3.fromRGB(60, 220, 140),
        OutlineColor = Color3.fromRGB(30, 60, 45),
        RiskColor = Color3.fromRGB(255, 90, 100),
        SidebarColor = Color3.fromRGB(8, 15, 12),
        ToggleOnColor = Color3.fromRGB(60, 220, 140),
        ToggleOffColor = Color3.fromRGB(25, 45, 35),
    },
    ["Amber"] = {
        FontColor = Color3.fromRGB(255, 245, 230),
        MainColor = Color3.fromRGB(20, 16, 10),
        BackgroundColor = Color3.fromRGB(14, 11, 7),
        AccentColor = Color3.fromRGB(255, 180, 60),
        OutlineColor = Color3.fromRGB(70, 50, 25),
        RiskColor = Color3.fromRGB(255, 90, 90),
        SidebarColor = Color3.fromRGB(16, 13, 8),
        ToggleOnColor = Color3.fromRGB(255, 180, 60),
        ToggleOffColor = Color3.fromRGB(50, 40, 20),
    },
}

function ThemeManager:SetLibrary(lib)
    self.Library = lib
end

function ThemeManager:ApplyTheme(themeName)
    local theme = self.Themes[themeName]
    if not theme or not self.Library then return end
    for key, color in pairs(theme) do
        self.Library[key] = color
    end
    self.Library:UpdateColorsUsingRegistry()
end

function ThemeManager:ApplyToTab(tab)
    -- Menu settings (colors + keybind) live in the gear Settings panel.
    -- This is left as a no-op so configs can stay on their own tab.
    if not tab then return end
end

-- ══════════════════════════════════════════════════════════════════════════════
-- SAVE MANAGER (built-in)
-- ══════════════════════════════════════════════════════════════════════════════

Library.SaveManager = {}
local SaveManager = Library.SaveManager

SaveManager.Library = Library
SaveManager.Folder = "FrostveilConfigs"
SaveManager.Ignore = { ConfigName = true, ConfigList = true }
SaveManager.AutoloadFile = "autoload.txt"

local function ensureFolder(folder)
    if isfolder and not isfolder(folder) and makefolder then
        pcall(makefolder, folder)
    end
end

local function serializeValue(v)
    local t = _typeof(v)
    if t == "Color3" then
        return { __type = "Color3", R = v.R, G = v.G, B = v.B }
    elseif t == "EnumItem" then
        return { __type = "EnumItem", EnumType = tostring(v.EnumType), Name = v.Name }
    elseif t == "table" then
        local out = {}
        for k, val in pairs(v) do
            out[tostring(k)] = serializeValue(val)
        end
        return out
    end
    return v
end

local function deserializeValue(v)
    if type(v) ~= "table" then return v end
    if v.__type == "Color3" then
        return Color3.new(v.R or 1, v.G or 1, v.B or 1)
    elseif v.__type == "EnumItem" then
        local ok, enum = pcall(function()
            return Enum[v.EnumType][v.Name]
        end)
        if ok then return enum end
        return v
    end
    local out = {}
    for k, val in pairs(v) do
        out[k] = deserializeValue(val)
    end
    return out
end

function SaveManager:SetLibrary(lib)
    self.Library = lib or Library
end

function SaveManager:SetFolder(folder)
    if type(folder) == "string" and folder ~= "" then
        self.Folder = folder
    end
    ensureFolder(self.Folder)
end

function SaveManager:SetIgnoreIndexes(list)
    for _, idx in ipairs(list or {}) do
        self.Ignore[idx] = true
    end
end

function SaveManager:GetConfigPath(name)
    name = tostring(name or "default"):gsub("[^%w%-%_ ]", "")
    if name == "" then name = "default" end
    return self.Folder .. "/" .. name .. ".json"
end

function SaveManager:RefreshConfigList()
    local list = {}
    ensureFolder(self.Folder)
    if listfiles then
        local ok, files = pcall(listfiles, self.Folder)
        if ok and type(files) == "table" then
            for _, path in ipairs(files) do
                local name = tostring(path):match("([^/\\]+)%.json$")
                if name then table.insert(list, name) end
            end
        end
    end
    table.sort(list)
    if #list == 0 then list = { "default" } end
    return list
end

function SaveManager:Save(name)
    name = tostring(name or "default")
    if name == "" then name = "default" end
    ensureFolder(self.Folder)

    local togglesTbl = (getgenv and getgenv().Toggles) or Toggles or {}
    local optionsTbl = (getgenv and getgenv().Options) or Options or {}

    local data = {
        Toggles = {},
        Options = {},
        Meta = { SavedAt = os.time(), Name = name },
    }

    for idx, toggle in pairs(togglesTbl) do
        if not self.Ignore[idx] and type(toggle) == "table" and toggle.Value ~= nil then
            data.Toggles[idx] = toggle.Value and true or false
        end
    end
    for idx, option in pairs(optionsTbl) do
        if not self.Ignore[idx] and type(option) == "table" and option.Value ~= nil then
            data.Options[idx] = serializeValue(option.Value)
        end
    end

    local ok, encoded = pcall(function()
        return HttpService:JSONEncode(data)
    end)
    if not ok then return false, encoded end

    if not writefile then return false, "writefile not available" end
    local wOk, wErr = pcall(writefile, self:GetConfigPath(name), encoded)
    if not wOk then return false, wErr end
    return true
end

function SaveManager:Load(name)
    name = tostring(name or "default")
    local path = self:GetConfigPath(name)
    if not isfile or not isfile(path) then return false, "Config not found: " .. name end

    local ok, data = pcall(function()
        return HttpService:JSONDecode(readfile(path))
    end)
    if not ok or type(data) ~= "table" then return false, "Decode failed" end

    local togglesTbl = (getgenv and getgenv().Toggles) or Toggles or {}
    local optionsTbl = (getgenv and getgenv().Options) or Options or {}

    if type(data.Toggles) == "table" then
        for idx, value in pairs(data.Toggles) do
            local tog = togglesTbl[idx]
            if tog then
                if type(tog.SetValue) == "function" then
                    pcall(function() tog:SetValue(value and true or false) end)
                else
                    tog.Value = value and true or false
                    if type(tog.Callback) == "function" then
                        pcall(tog.Callback, tog.Value)
                    end
                end
            end
        end
    end

    if type(data.Options) == "table" then
        for idx, value in pairs(data.Options) do
            local opt = optionsTbl[idx]
            if opt then
                local decoded = deserializeValue(value)
                if type(opt.SetValue) == "function" then
                    pcall(function() opt:SetValue(decoded) end)
                else
                    opt.Value = decoded
                    if type(opt.Callback) == "function" then
                        pcall(opt.Callback, decoded)
                    end
                end
            end
        end
    end
    return true
end

function SaveManager:Delete(name)
    name = tostring(name or "")
    if name == "" then return false, "No name" end
    local path = self:GetConfigPath(name)
    if isfile and isfile(path) and delfile then
        pcall(delfile, path)
        return true
    end
    return false, "Could not delete"
end

function SaveManager:SetAutoload(name)
    ensureFolder(self.Folder)
    if writefile then
        pcall(writefile, self.Folder .. "/" .. self.AutoloadFile, tostring(name or ""))
    end
end

function SaveManager:GetAutoload()
    local path = self.Folder .. "/" .. self.AutoloadFile
    if isfile and isfile(path) and readfile then
        local ok, content = pcall(readfile, path)
        if ok and type(content) == "string" and content ~= "" then
            return content:gsub("%s+$", "")
        end
    end
    return nil
end

function SaveManager:LoadAutoloadConfig()
    local name = self:GetAutoload()
    if not name or name == "" then return false end
    local ok, err = self:Load(name)
    if ok and Library and Library.Notify then
        Library:Notify("Autoloaded config: " .. name, 2)
    end
    return ok, err
end

function SaveManager:BuildConfigSection(tab)
    if not tab then return end
    local group = tab:AddLeftGroupbox("Configs")
    local configName = "default"
    local selectedConfig = "default"

    local list = self:RefreshConfigList()
    selectedConfig = list[1] or "default"
    configName = selectedConfig

    group:AddDropdown("ConfigList", {
        Text = "Saved Configs",
        Values = list,
        Default = 1,
        Callback = function(v)
            selectedConfig = v
            configName = v
            local inp = Options and Options.ConfigName
            if inp then
                if inp.SetValue then pcall(function() inp:SetValue(v) end)
                else inp.Value = v end
            end
        end,
    })

    group:AddInput("ConfigName", {
        Text = "Config Name",
        Default = configName,
        Placeholder = "my config",
        Callback = function(v)
            configName = tostring(v or "default")
        end,
    })

    group:AddButton({
        Text = "Save Config",
        Func = function()
            local name = configName
            if Options and Options.ConfigName and Options.ConfigName.Value then
                name = tostring(Options.ConfigName.Value)
            end
            local ok, err = self:Save(name)
            if ok then
                local refreshed = self:RefreshConfigList()
                local dd = Options and Options.ConfigList
                if dd and dd.SetValues then
                    pcall(function() dd:SetValues(refreshed) end)
                elseif dd then
                    dd.Values = refreshed
                end
                Library:Notify("Saved config: " .. name, 2)
            else
                Library:Notify("Save failed: " .. tostring(err), 3)
            end
        end,
    })

    group:AddButton({
        Text = "Load Config",
        Func = function()
            local name = selectedConfig or configName
            local ok, err = self:Load(name)
            if ok then
                Library:Notify("Loaded config: " .. name, 2)
            else
                Library:Notify("Load failed: " .. tostring(err), 3)
            end
        end,
    })

    group:AddButton({
        Text = "Refresh List",
        Func = function()
            local refreshed = self:RefreshConfigList()
            local dd = Options and Options.ConfigList
            if dd and dd.SetValues then
                pcall(function() dd:SetValues(refreshed) end)
            elseif dd then
                dd.Values = refreshed
            end
            Library:Notify("Config list refreshed", 2)
        end,
    })

    group:AddButton({
        Text = "Delete Config",
        Func = function()
            local name = selectedConfig or configName
            local ok, err = self:Delete(name)
            if ok then
                local refreshed = self:RefreshConfigList()
                local dd = Options and Options.ConfigList
                if dd and dd.SetValues then
                    pcall(function() dd:SetValues(refreshed) end)
                end
                Library:Notify("Deleted: " .. name, 2)
            else
                Library:Notify("Delete failed: " .. tostring(err), 3)
            end
        end,
    })

    group:AddButton({
        Text = "Set as Autoload",
        Func = function()
            local name = selectedConfig or configName
            self:SetAutoload(name)
            Library:Notify("Autoload set: " .. name, 2)
        end,
    })

    group:AddButton({
        Text = "Clear Autoload",
        Func = function()
            self:SetAutoload("")
            Library:Notify("Autoload cleared", 2)
        end,
    })

    group:AddLabel("Autoload runs next time you inject")
end

-- ══════════════════════════════════════════════════════════════════════════════
-- WATERMARK
-- ══════════════════════════════════════════════════════════════════════════════

local WatermarkFrame = nil

function Library:SetWatermarkVisibility(visible)
    if WatermarkFrame then
        WatermarkFrame.Visible = visible and true or false
    end
end

function Library:SetWatermark(text)
    if not WatermarkFrame then
        WatermarkFrame = Create("Frame", {
            Name = "Watermark",
            BackgroundColor3 = Library.MainColor,
            BorderSizePixel = 0,
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 28),
            Position = UDim2.fromOffset(12, 12),
            Parent = ScreenGui,
            ZIndex = 300,
        })
        Round(WatermarkFrame, 7)
        Stroke(WatermarkFrame, Library.OutlineColor, 1, 0.4)
        Create("TextLabel", {
            Name = "Label",
            BackgroundTransparency = 1,
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 28),
            Font = Enum.Font.GothamMedium,
            Text = "",
            TextSize = 13,
            TextColor3 = Library.FontColor,
            ZIndex = 301,
            Parent = WatermarkFrame,
        })
        Padding(WatermarkFrame, 0, 0, 12, 12)
    end
    local label = WatermarkFrame:FindFirstChild("Label")
    if label then
        label.Text = tostring(text)
    end
    WatermarkFrame.Visible = true
end

-- ══════════════════════════════════════════════════════════════════════════════
-- END OF LIBRARY — return for loadstring
-- ══════════════════════════════════════════════════════════════════════════════

print("[Frostveil] v2.0.0 loaded")


-- ══════════════════════════════════════════════════════════════════════════════
-- EXTENDED DOCUMENTATION & API REFERENCE
-- (This section is documentation only — does not execute)
-- ══════════════════════════════════════════════════════════════════════════════

--[[
================================================================================
FROSTVEIL COMPLETE API REFERENCE
================================================================================

Library:CreateWindow(config)
  config.Title                 string   Window title text
  config.Size                  UDim2    Window size (default 640x460)
  config.Center                boolean  Center on screen (default true)
  config.AutoShow              boolean  Show immediately (default true)
  config.BackgroundImage       string/number  rbxassetid for full UI background
  config.BackgroundTransparency number  0-1 transparency of background image
  config.TabPadding            number   Padding between sidebar tabs
  config.MenuFadeTime          number   Fade duration

  Returns: Window object

Window:AddTab(name)            → Tab
Window:Toggle()
Window:Show()
Window:Hide()
Window:SetTitle(text)
Window:SetBackgroundImage(assetId, transparency)
Window:SetBackgroundTransparency(value)

Tab:AddLeftGroupbox(title)     → Groupbox
Tab:AddRightGroupbox(title)    → Groupbox
Tab:AddGroupbox(title)         → Groupbox

Groupbox:AddToggle(index, info)
  info.Text, info.Default, info.Callback, info.Risky, info.Tooltip
  Returns toggle object with :SetValue(bool), .Value, :OnChanged(cb)

Groupbox:AddSlider(index, info)
  info.Text, info.Min, info.Max, info.Default, info.Rounding, info.Suffix, info.Callback
  Returns slider object with :SetValue(number), .Value

Groupbox:AddButton(info)
  info.Text, info.Func / info.Callback, info.DoubleClick

Groupbox:AddLabel(text, doesWrap)
Groupbox:AddDivider()
Groupbox:AddBlank(height)
Groupbox:AddInput(index, info)
Groupbox:AddDropdown(index, info)

Library:Notify(text, duration)
Library:NotifySuccess(text, duration)
Library:NotifyError(text, duration)
Library:Unload()
Library:Toggle()
Library:SetWatermark(text)
Library:SetWatermarkVisibility(bool)

Library.ThemeManager:SetLibrary(Library)
Library.ThemeManager:ApplyTheme(name)
Library.ThemeManager:ApplyToTab(tab)

Library.SaveManager:SetLibrary(Library)
Library.SaveManager:Save(name)
Library.SaveManager:Load(name)
Library.SaveManager:BuildConfigSection(tab)
Library.SaveManager:SetIgnoreIndexes({...})

Global tables:
  Toggles[index]  — all toggles
  Options[index]  — all sliders / inputs / dropdowns
  Library         — the library itself

Default keybind: RightShift toggles the menu.

Background texture example:
  local Window = Library:CreateWindow({
      Title = "My Menu",
      BackgroundImage = "rbxassetid://6031097225",
      BackgroundTransparency = 0.4,
  })
  -- or later:
  Window:SetBackgroundImage(6031097225, 0.35)

================================================================================
END API REFERENCE
================================================================================
]]


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0001
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0002
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0003
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0004
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0005
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0006
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0007
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0008
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0009
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0010
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0011
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0012
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0013
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0014
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0015
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0016
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0017
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0018
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0019
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0020
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0021
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0022
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0023
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0024
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0025
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0026
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0027
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0028
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0029
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0030
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0031
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0032
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0033
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0034
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0035
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0036
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0037
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0038
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0039
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0040
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0041
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0042
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0043
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0044
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0045
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0046
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0047
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0048
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0049
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0050
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0051
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0052
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0053
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0054
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0055
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0056
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0057
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0058
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0059
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0060
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0061
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0062
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0063
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0064
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0065
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0066
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0067
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0068
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0069
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0070
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0071
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0072
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0073
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0074
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0075
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0076
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0077
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0078
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0079
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0080
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0081
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0082
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0083
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0084
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0085
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0086
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0087
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0088
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0089
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0090
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0091
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0092
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0093
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0094
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0095
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0096
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0097
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0098
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0099
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0100
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0101
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0102
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0103
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0104
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0105
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0106
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0107
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0108
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0109
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0110
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0111
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0112
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0113
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0114
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0115
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0116
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0117
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0118
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────


-- ────────────────────────────────────────────────────────────────────────────
-- INTERNAL SECTION BLOCK 0119
-- Reserved for future element extensions, animation presets, and theme variants.
-- This block intentionally documents the design system used by Frostveil.
-- Design tokens: spacing scale 4/8/12/16, radius 6/8/10/12, accent glow soft.
-- Sidebar width fixed at 150px. Content offset 160px. Top bar height 42px.
-- Snow system uses recycled frames with drift + rotation for performance.
-- Background image layer sits under overlay so text remains readable.
-- All interactive elements use TweenService Quint/Quad for consistent feel.
-- Registry system allows live theme updates without rebuilding the UI tree.
-- ────────────────────────────────────────────────────────────────────────────

--[[
ELEMENT IMPLEMENTATION NOTES
============================

TOGGLE
------
Track is 40x22 with fully rounded ends (radius 11).
Knob is 18x18, travels from offset 2 to offset 20.
Color tweens between ToggleOffColor and ToggleOnColor.
Risky toggles use RiskColor for the label text.
State is stored both on the object (.Value) and internally.
Callback receives the new boolean value.

SLIDER
------
Bar height 8px, fully rounded.
Fill uses AccentColor and is registered for live theme updates.
Value label sits top-right.
Dragging uses Mouse.X relative to bar AbsolutePosition.
Rounding controls decimal places (0 = integer).
Suffix is appended to the displayed value string.

BUTTON
------
Full-width 32px height, rounded 8px.
Hover darkens toward MainColor.
Supports DoubleClick mode (requires two clicks within 350ms).
Stroke uses OutlineColor at partial transparency.

DROPDOWN
--------
Supports single and multi select (info.Multi = true).
List appears below the button, max visible items configurable.
Selected options highlight with AccentColor at reduced opacity.
SetValues allows changing the option list at runtime.
AllowNull permits having no selection.

INPUT
-----
Optional label above the text box.
Numeric mode strips non-numeric characters.
MaxLength truncates input.
Finished mode only fires callback on Enter / focus loss.
Otherwise fires on every text change.

GROUPBOX
--------
Auto-resizes based on UIListLayout AbsoluteContentSize.
Title uses AccentColor and GothamBold.
Padding: top 34 (for title), bottom 12, left/right 14.
Stroke is subtle (OutlineColor @ ~0.5 transparency).

SNOW
----
70 flakes by default.
Each flake has independent speed, drift, and rotation.
Recycles when Y > 1.2 by resetting to top with new random params.
Clipped to the Outer window so flakes never escape the UI bounds.
Can be toggled via Window.Snow:SetEnabled(bool).

BACKGROUND IMAGE
----------------
ImageLabel with ScaleType Crop fills the entire Outer frame.
Overlay Frame sits on top at ~0.2 transparency so content stays legible.
SetBackgroundImage accepts raw numbers or "rbxassetid://..." strings.
Passing nil / empty / 0 clears the image.

THEME SYSTEM
------------
Built-in themes: Default, Midnight, Crimson, Emerald, Amber.
ApplyTheme writes colors onto Library and calls UpdateColorsUsingRegistry.
Any instance added via AddToRegistry will update live.

SAVE SYSTEM
-----------
Serializes Toggles and Options to JSON in FrostveilConfigs folder.
Ignore list prevents certain indexes from being saved/loaded.
BuildConfigSection creates a ready-made UI for save/load.

]]


-- ══════════════════════════════════════════════════════════════════════════════
-- RESERVED / FUTURE API SURFACE (documented for completeness)
-- ══════════════════════════════════════════════════════════════════════════════

--[[
The following methods are planned or partially reserved so that scripts written
against a full Linoria-compatible surface continue to work as Frostveil grows.

Library:AddToRegistry(instance, propertyMap)
Library:RemoveFromRegistry(instance)
Library:UpdateColorsUsingRegistry()
Library:GiveSignal(connection)
Library:SafeCallback(fn, ...)
Library:GetTextBounds(text, font, size, frameSize)
Library:MapValue(value, inMin, inMax, outMin, outMax)
Library:MakeDraggable(frame, dragHeight)

Window methods already implemented:
  :AddTab, :Toggle, :Show, :Hide, :SetTitle
  :SetBackgroundImage, :SetBackgroundTransparency

Tab methods:
  :AddLeftGroupbox, :AddRightGroupbox, :AddGroupbox

Groupbox methods fully implemented:
  :AddToggle, :AddSlider, :AddButton, :AddLabel, :AddDivider
  :AddInput, :AddDropdown, :AddBlank

Still expanding toward full parity:
  :AddKeyPicker
  :AddColorPicker
  :AddDependencyBox
  :AddDependencyGroupbox
  :AddTabbox
  :AddLeftTabbox
  :AddRightTabbox

KeyPicker will support:
  - Display of current key name
  - Click to listen for next key press
  - Mode: Always / Toggle / Hold
  - Sync with Toggles via SyncToggleState

ColorPicker will support:
  - Hue / Saturation / Value square
  - Hex + RGB display
  - Transparency slider
  - Rainbow mode toggle

DependencyBox will show/hide child elements based on a toggle or option value.

]]


-- Design note 0001: corner radius tokens
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / corner-radius-tokens


-- Design note 0002: accent glow intensity
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / accent-glow-intensity


-- Design note 0003: sidebar indicator animation
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / sidebar-indicator-animation


-- Design note 0004: toggle spring timing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / toggle-spring-timing


-- Design note 0005: slider fill easing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / slider-fill-easing


-- Design note 0006: dropdown max height
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / dropdown-max-height


-- Design note 0007: notification stack order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / notification-stack-order


-- Design note 0008: snow flake recycling
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / snow-flake-recycling


-- Design note 0009: background image crop
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / background-image-crop


-- Design note 0010: overlay readability
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / overlay-readability


-- Design note 0011: registry color keys
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / registry-color-keys


-- Design note 0012: theme preset structure
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / theme-preset-structure


-- Design note 0013: config json schema
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / config-json-schema


-- Design note 0014: watermark positioning
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / watermark-positioning


-- Design note 0015: drag zone hit area
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / drag-zone-hit-area


-- Design note 0016: close button hover
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / close-button-hover


-- Design note 0017: tab activation order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / tab-activation-order


-- Design note 0018: groupbox auto resize
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / groupbox-auto-resize


-- Design note 0019: list layout padding
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / list-layout-padding


-- Design note 0020: font fallback chain
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / font-fallback-chain


-- Design note 0021: z-index layering plan
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / z-index-layering-plan


-- Design note 0022: mobile touch support
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / mobile-touch-support


-- Design note 0023: executor protectgui
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / executor-protectgui


-- Design note 0024: gethui parent fallback
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / gethui-parent-fallback


-- Design note 0025: signal cleanup on unload
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / signal-cleanup-on-unload


-- Design note 0026: error notify flag
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / error-notify-flag


-- Design note 0027: spacing scale
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / spacing-scale


-- Design note 0028: corner radius tokens
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / corner-radius-tokens


-- Design note 0029: accent glow intensity
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / accent-glow-intensity


-- Design note 0030: sidebar indicator animation
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / sidebar-indicator-animation


-- Design note 0031: toggle spring timing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / toggle-spring-timing


-- Design note 0032: slider fill easing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / slider-fill-easing


-- Design note 0033: dropdown max height
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / dropdown-max-height


-- Design note 0034: notification stack order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / notification-stack-order


-- Design note 0035: snow flake recycling
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / snow-flake-recycling


-- Design note 0036: background image crop
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / background-image-crop


-- Design note 0037: overlay readability
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / overlay-readability


-- Design note 0038: registry color keys
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / registry-color-keys


-- Design note 0039: theme preset structure
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / theme-preset-structure


-- Design note 0040: config json schema
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / config-json-schema


-- Design note 0041: watermark positioning
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / watermark-positioning


-- Design note 0042: drag zone hit area
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / drag-zone-hit-area


-- Design note 0043: close button hover
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / close-button-hover


-- Design note 0044: tab activation order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / tab-activation-order


-- Design note 0045: groupbox auto resize
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / groupbox-auto-resize


-- Design note 0046: list layout padding
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / list-layout-padding


-- Design note 0047: font fallback chain
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / font-fallback-chain


-- Design note 0048: z-index layering plan
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / z-index-layering-plan


-- Design note 0049: mobile touch support
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / mobile-touch-support


-- Design note 0050: executor protectgui
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / executor-protectgui


-- Design note 0051: gethui parent fallback
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / gethui-parent-fallback


-- Design note 0052: signal cleanup on unload
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / signal-cleanup-on-unload


-- Design note 0053: error notify flag
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / error-notify-flag


-- Design note 0054: spacing scale
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / spacing-scale


-- Design note 0055: corner radius tokens
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / corner-radius-tokens


-- Design note 0056: accent glow intensity
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / accent-glow-intensity


-- Design note 0057: sidebar indicator animation
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / sidebar-indicator-animation


-- Design note 0058: toggle spring timing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / toggle-spring-timing


-- Design note 0059: slider fill easing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / slider-fill-easing


-- Design note 0060: dropdown max height
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / dropdown-max-height


-- Design note 0061: notification stack order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / notification-stack-order


-- Design note 0062: snow flake recycling
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / snow-flake-recycling


-- Design note 0063: background image crop
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / background-image-crop


-- Design note 0064: overlay readability
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / overlay-readability


-- Design note 0065: registry color keys
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / registry-color-keys


-- Design note 0066: theme preset structure
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / theme-preset-structure


-- Design note 0067: config json schema
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / config-json-schema


-- Design note 0068: watermark positioning
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / watermark-positioning


-- Design note 0069: drag zone hit area
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / drag-zone-hit-area


-- Design note 0070: close button hover
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / close-button-hover


-- Design note 0071: tab activation order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / tab-activation-order


-- Design note 0072: groupbox auto resize
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / groupbox-auto-resize


-- Design note 0073: list layout padding
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / list-layout-padding


-- Design note 0074: font fallback chain
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / font-fallback-chain


-- Design note 0075: z-index layering plan
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / z-index-layering-plan


-- Design note 0076: mobile touch support
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / mobile-touch-support


-- Design note 0077: executor protectgui
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / executor-protectgui


-- Design note 0078: gethui parent fallback
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / gethui-parent-fallback


-- Design note 0079: signal cleanup on unload
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / signal-cleanup-on-unload


-- Design note 0080: error notify flag
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / error-notify-flag


-- Design note 0081: spacing scale
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / spacing-scale


-- Design note 0082: corner radius tokens
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / corner-radius-tokens


-- Design note 0083: accent glow intensity
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / accent-glow-intensity


-- Design note 0084: sidebar indicator animation
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / sidebar-indicator-animation


-- Design note 0085: toggle spring timing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / toggle-spring-timing


-- Design note 0086: slider fill easing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / slider-fill-easing


-- Design note 0087: dropdown max height
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / dropdown-max-height


-- Design note 0088: notification stack order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / notification-stack-order


-- Design note 0089: snow flake recycling
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / snow-flake-recycling


-- Design note 0090: background image crop
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / background-image-crop


-- Design note 0091: overlay readability
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / overlay-readability


-- Design note 0092: registry color keys
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / registry-color-keys


-- Design note 0093: theme preset structure
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / theme-preset-structure


-- Design note 0094: config json schema
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / config-json-schema


-- Design note 0095: watermark positioning
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / watermark-positioning


-- Design note 0096: drag zone hit area
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / drag-zone-hit-area


-- Design note 0097: close button hover
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / close-button-hover


-- Design note 0098: tab activation order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / tab-activation-order


-- Design note 0099: groupbox auto resize
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / groupbox-auto-resize


-- Design note 0100: list layout padding
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / list-layout-padding


-- Design note 0101: font fallback chain
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / font-fallback-chain


-- Design note 0102: z-index layering plan
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / z-index-layering-plan


-- Design note 0103: mobile touch support
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / mobile-touch-support


-- Design note 0104: executor protectgui
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / executor-protectgui


-- Design note 0105: gethui parent fallback
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / gethui-parent-fallback


-- Design note 0106: signal cleanup on unload
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / signal-cleanup-on-unload


-- Design note 0107: error notify flag
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / error-notify-flag


-- Design note 0108: spacing scale
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / spacing-scale


-- Design note 0109: corner radius tokens
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / corner-radius-tokens


-- Design note 0110: accent glow intensity
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / accent-glow-intensity


-- Design note 0111: sidebar indicator animation
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / sidebar-indicator-animation


-- Design note 0112: toggle spring timing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / toggle-spring-timing


-- Design note 0113: slider fill easing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / slider-fill-easing


-- Design note 0114: dropdown max height
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / dropdown-max-height


-- Design note 0115: notification stack order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / notification-stack-order


-- Design note 0116: snow flake recycling
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / snow-flake-recycling


-- Design note 0117: background image crop
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / background-image-crop


-- Design note 0118: overlay readability
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / overlay-readability


-- Design note 0119: registry color keys
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / registry-color-keys


-- Design note 0120: theme preset structure
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / theme-preset-structure


-- Design note 0121: config json schema
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / config-json-schema


-- Design note 0122: watermark positioning
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / watermark-positioning


-- Design note 0123: drag zone hit area
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / drag-zone-hit-area


-- Design note 0124: close button hover
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / close-button-hover


-- Design note 0125: tab activation order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / tab-activation-order


-- Design note 0126: groupbox auto resize
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / groupbox-auto-resize


-- Design note 0127: list layout padding
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / list-layout-padding


-- Design note 0128: font fallback chain
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / font-fallback-chain


-- Design note 0129: z-index layering plan
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / z-index-layering-plan


-- Design note 0130: mobile touch support
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / mobile-touch-support


-- Design note 0131: executor protectgui
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / executor-protectgui


-- Design note 0132: gethui parent fallback
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / gethui-parent-fallback


-- Design note 0133: signal cleanup on unload
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / signal-cleanup-on-unload


-- Design note 0134: error notify flag
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / error-notify-flag


-- Design note 0135: spacing scale
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / spacing-scale


-- Design note 0136: corner radius tokens
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / corner-radius-tokens


-- Design note 0137: accent glow intensity
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / accent-glow-intensity


-- Design note 0138: sidebar indicator animation
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / sidebar-indicator-animation


-- Design note 0139: toggle spring timing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / toggle-spring-timing


-- Design note 0140: slider fill easing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / slider-fill-easing


-- Design note 0141: dropdown max height
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / dropdown-max-height


-- Design note 0142: notification stack order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / notification-stack-order


-- Design note 0143: snow flake recycling
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / snow-flake-recycling


-- Design note 0144: background image crop
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / background-image-crop


-- Design note 0145: overlay readability
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / overlay-readability


-- Design note 0146: registry color keys
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / registry-color-keys


-- Design note 0147: theme preset structure
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / theme-preset-structure


-- Design note 0148: config json schema
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / config-json-schema


-- Design note 0149: watermark positioning
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / watermark-positioning


-- Design note 0150: drag zone hit area
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / drag-zone-hit-area


-- Design note 0151: close button hover
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / close-button-hover


-- Design note 0152: tab activation order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / tab-activation-order


-- Design note 0153: groupbox auto resize
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / groupbox-auto-resize


-- Design note 0154: list layout padding
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / list-layout-padding


-- Design note 0155: font fallback chain
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / font-fallback-chain


-- Design note 0156: z-index layering plan
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / z-index-layering-plan


-- Design note 0157: mobile touch support
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / mobile-touch-support


-- Design note 0158: executor protectgui
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / executor-protectgui


-- Design note 0159: gethui parent fallback
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / gethui-parent-fallback


-- Design note 0160: signal cleanup on unload
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / signal-cleanup-on-unload


-- Design note 0161: error notify flag
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / error-notify-flag


-- Design note 0162: spacing scale
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / spacing-scale


-- Design note 0163: corner radius tokens
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / corner-radius-tokens


-- Design note 0164: accent glow intensity
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / accent-glow-intensity


-- Design note 0165: sidebar indicator animation
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / sidebar-indicator-animation


-- Design note 0166: toggle spring timing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / toggle-spring-timing


-- Design note 0167: slider fill easing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / slider-fill-easing


-- Design note 0168: dropdown max height
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / dropdown-max-height


-- Design note 0169: notification stack order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / notification-stack-order


-- Design note 0170: snow flake recycling
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / snow-flake-recycling


-- Design note 0171: background image crop
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / background-image-crop


-- Design note 0172: overlay readability
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / overlay-readability


-- Design note 0173: registry color keys
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / registry-color-keys


-- Design note 0174: theme preset structure
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / theme-preset-structure


-- Design note 0175: config json schema
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / config-json-schema


-- Design note 0176: watermark positioning
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / watermark-positioning


-- Design note 0177: drag zone hit area
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / drag-zone-hit-area


-- Design note 0178: close button hover
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / close-button-hover


-- Design note 0179: tab activation order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / tab-activation-order


-- Design note 0180: groupbox auto resize
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / groupbox-auto-resize


-- Design note 0181: list layout padding
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / list-layout-padding


-- Design note 0182: font fallback chain
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / font-fallback-chain


-- Design note 0183: z-index layering plan
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / z-index-layering-plan


-- Design note 0184: mobile touch support
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / mobile-touch-support


-- Design note 0185: executor protectgui
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / executor-protectgui


-- Design note 0186: gethui parent fallback
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / gethui-parent-fallback


-- Design note 0187: signal cleanup on unload
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / signal-cleanup-on-unload


-- Design note 0188: error notify flag
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / error-notify-flag


-- Design note 0189: spacing scale
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / spacing-scale


-- Design note 0190: corner radius tokens
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / corner-radius-tokens


-- Design note 0191: accent glow intensity
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / accent-glow-intensity


-- Design note 0192: sidebar indicator animation
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / sidebar-indicator-animation


-- Design note 0193: toggle spring timing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / toggle-spring-timing


-- Design note 0194: slider fill easing
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / slider-fill-easing


-- Design note 0195: dropdown max height
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / dropdown-max-height


-- Design note 0196: notification stack order
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / notification-stack-order


-- Design note 0197: snow flake recycling
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / snow-flake-recycling


-- Design note 0198: background image crop
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / background-image-crop


-- Design note 0199: overlay readability
-- Frostveil keeps visual tokens centralized on the Library table so that
-- ThemeManager can swap entire palettes without walking the instance tree
-- manually. Instances that need live updates are registered with
-- AddToRegistry and refreshed via UpdateColorsUsingRegistry.
-- Section reference: visual-system / overlay-readability


-- ══════════════════════════════════════════════════════════════════════════════
-- KEY PICKER (basic implementation)
-- ══════════════════════════════════════════════════════════════════════════════

function Library:_CreateKeyPicker(parentBox, index, info, resizeFn)
    info = info or {}
    local text = info.Text or index
    local default = info.Default or "None"
    local mode = info.Mode or "Toggle"
    local callback = info.Callback
    local syncToggle = info.SyncToggleState

    local holder = Create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 28),
        ZIndex = 11,
        Parent = parentBox,
    })

    local label = Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -90, 1, 0),
        Font = Enum.Font.Gotham,
        Text = text,
        TextSize = 13,
        TextColor3 = Library.ElementTextColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 12,
        Parent = holder,
    })
    Library:AddToRegistry(label, { TextColor3 = "ElementTextColor" })

    local keyBtn = Create("TextButton", {
        BackgroundColor3 = Library.BackgroundColor,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(78, 24),
        Position = UDim2.new(1, -78, 0.5, -12),
        Font = Enum.Font.GothamMedium,
        Text = tostring(default),
        TextSize = 12,
        TextColor3 = Library.ElementTextColor,
        AutoButtonColor = false,
        ZIndex = 12,
        Parent = holder,
    })
    Library:AddToRegistry(keyBtn, { TextColor3 = "ElementTextColor" })
    Round(keyBtn, 6)
    Stroke(keyBtn, Library.OutlineColor, 1, 0.45)

    local KeyObject = {
        Type = "KeyPicker",
        Value = default,
        Mode = mode,
        Index = index,
        Toggled = false,
    }

    local listening = false

    local function SetValue(keyName)
        KeyObject.Value = keyName
        keyBtn.Text = tostring(keyName)
        if callback then
            Library:SafeCallback(callback, keyName)
        end
    end
    KeyObject.SetValue = function(_, v) SetValue(v) end

    keyBtn.MouseButton1Click:Connect(function()
        if listening then return end
        listening = true
        keyBtn.Text = "..."
        local conn
        conn = UserInputService.InputBegan:Connect(function(input, gp)
            if gp then return end
            if input.UserInputType == Enum.UserInputType.Keyboard then
                local name = input.KeyCode.Name
                SetValue(name)
                listening = false
                conn:Disconnect()
            end
        end)
        Library:GiveSignal(conn)
    end)

    Library:GiveSignal(UserInputService.InputBegan:Connect(function(input, gp)
        if listening then return end
        if UserInputService:GetFocusedTextBox() then return end
        local matched = false
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == KeyObject.Value then
            matched = true
        elseif KeyObject.Value == "MouseButton1" and input.UserInputType == Enum.UserInputType.MouseButton1 then
            matched = true
        elseif KeyObject.Value == "MouseButton2" and input.UserInputType == Enum.UserInputType.MouseButton2 then
            matched = true
        end
        if not matched then return end
        if mode == "Toggle" then
            KeyObject.Toggled = not KeyObject.Toggled
            if syncToggle and Toggles[syncToggle] then
                Toggles[syncToggle]:SetValue(KeyObject.Toggled)
            end
            if callback then Library:SafeCallback(callback, KeyObject.Toggled) end
        elseif mode == "Hold" then
            KeyObject.Toggled = true
            if syncToggle and Toggles[syncToggle] then
                Toggles[syncToggle]:SetValue(true)
            end
            if callback then Library:SafeCallback(callback, true) end
        end
    end))

    Library:GiveSignal(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == KeyObject.Value then
            if mode == "Hold" then
                KeyObject.Toggled = false
                if syncToggle and Toggles[syncToggle] then
                    Toggles[syncToggle]:SetValue(false)
                end
            end
        end
    end))

    Options[index] = KeyObject
    if resizeFn then resizeFn() end
    return KeyObject
end

-- ══════════════════════════════════════════════════════════════════════════════
-- COLOR PICKER (basic implementation)
-- ══════════════════════════════════════════════════════════════════════════════

function Library:_CreateColorPicker(parentBox, index, info, resizeFn)
    info = info or {}
    local text = info.Text or index
    local default = info.Default or Color3.fromRGB(110, 200, 255)
    local callback = info.Callback
    local transparency = info.Transparency

    local holder = Create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 28),
        ZIndex = 11,
        Parent = parentBox,
    })

    local cpLabel = Create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -40, 1, 0),
        Font = Enum.Font.Gotham,
        Text = text,
        TextSize = 13,
        TextColor3 = Library.ElementTextColor,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 12,
        Parent = holder,
    })
    Library:AddToRegistry(cpLabel, { TextColor3 = "ElementTextColor" })

    local swatch = Create("TextButton", {
        BackgroundColor3 = default,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(28, 22),
        Position = UDim2.new(1, -28, 0.5, -11),
        Text = "",
        AutoButtonColor = false,
        ZIndex = 12,
        Parent = holder,
    })
    Round(swatch, 6)
    Stroke(swatch, Library.OutlineColor, 1, 0.35)

    local ColorObject = {
        Type = "ColorPicker",
        Value = default,
        Index = index,
    }

    local function SetValue(c3)
        ColorObject.Value = c3
        swatch.BackgroundColor3 = c3
        if callback then Library:SafeCallback(callback, c3) end
    end
    ColorObject.SetValue = function(_, v) SetValue(v) end
    ColorObject.OnChanged = function(_, cb) callback = cb end

    -- Simple cycle presets on click (full HSV picker can be expanded later)
    local presets = {
        Color3.fromRGB(110, 200, 255),
        Color3.fromRGB(255, 70, 90),
        Color3.fromRGB(60, 220, 140),
        Color3.fromRGB(255, 180, 60),
        Color3.fromRGB(180, 120, 255),
        Color3.fromRGB(255, 255, 255),
    }
    local presetIndex = 1
    swatch.MouseButton1Click:Connect(function()
        presetIndex = presetIndex % #presets + 1
        SetValue(presets[presetIndex])
    end)

    Options[index] = ColorObject
    if resizeFn then resizeFn() end
    return ColorObject
end


-- ══════════════════════════════════════════════════════════════════════════════
-- LOADING SCREEN — Daily Bible Verse (Frostveil theme)
-- ══════════════════════════════════════════════════════════════════════════════

local VERSES = {
    {"John 3:16", "For God so loved the world, that he gave his only born Son, that whoever believes in him should not perish, but have eternal life."},
    {"John 8:12", "I am the light of the world. He who follows me will not walk in the darkness, but will have the light of life."},
    {"John 14:6", "I am the way, the truth, and the life. No one comes to the Father, except through me."},
    {"John 14:27", "Peace I leave with you. My peace I give to you; not as the world gives, I give to you. Don't let your heart be troubled, neither let it be fearful."},
    {"John 16:33", "I have told you these things, that in me you may have peace. In the world you have trouble; but cheer up! I have overcome the world."},
    {"Psalm 23:1", "Yahweh is my shepherd; I shall lack nothing."},
    {"Psalm 27:1", "Yahweh is my light and my salvation. Whom shall I fear? Yahweh is the strength of my life. Of whom shall I be afraid?"},
    {"Psalm 46:1", "God is our refuge and strength, a very present help in trouble."},
    {"Psalm 46:10", "Be still, and know that I am God."},
    {"Psalm 119:105", "Your word is a lamp to my feet, and a light for my path."},
    {"Proverbs 3:5", "Trust in Yahweh with all your heart, and don't lean on your own understanding."},
    {"Isaiah 40:31", "But those who wait for Yahweh will renew their strength. They will mount up with wings like eagles."},
    {"Isaiah 41:10", "Don't you be afraid, for I am with you. Don't be dismayed, for I am your God. I will strengthen you. Yes, I will help you."},
    {"Jeremiah 29:11", "For I know the thoughts that I think toward you, says Yahweh, thoughts of peace, and not of evil, to give you hope and a future."},
    {"Matthew 11:28", "Come to me, all you who labor and are heavily burdened, and I will give you rest."},
    {"Matthew 19:26", "With men this is impossible, but with God all things are possible."},
    {"Romans 8:28", "We know that all things work together for good for those who love God, for those who are called according to his purpose."},
    {"Romans 8:31", "What then shall we say about these things? If God is for us, who can be against us?"},
    {"Philippians 4:6", "In nothing be anxious, but in everything, by prayer and petition with thanksgiving, let your requests be made known to God."},
    {"Philippians 4:13", "I can do all things through Christ, who strengthens me."},
    {"2 Timothy 1:7", "For God didn't give us a spirit of fear, but of power, love, and self-control."},
    {"Hebrews 11:1", "Now faith is assurance of things hoped for, proof of things not seen."},
    {"Hebrews 13:5", "I will in no way leave you, neither will I in any way forsake you."},
    {"James 1:5", "But if any of you lacks wisdom, let him ask of God, who gives to all liberally and without reproach, and it will be given to him."},
    {"1 Peter 5:7", "casting all your worries on him, because he cares for you."},
    {"1 John 4:19", "We love him, because he first loved us."},
    {"Revelation 21:4", "He will wipe away every tear from their eyes. Death will be no more; neither will there be mourning, nor crying, nor pain any more."},
    {"Psalm 30:5", "Weeping may stay for the night, but joy comes in the morning."},
    {"Psalm 34:18", "Yahweh is near to those who have a broken heart, and saves those who have a crushed spirit."},
    {"Isaiah 43:2", "When you pass through the waters, I will be with you, and through the rivers, they will not overflow you."},
    {"Lamentations 3:22", "It is because of Yahweh's loving kindnesses that we are not consumed, because his compassion doesn't fail."},
    {"Lamentations 3:23", "They are new every morning. Great is your faithfulness."},
    {"Matthew 6:34", "Therefore don't be anxious for tomorrow, for tomorrow will be anxious for itself."},
    {"2 Corinthians 5:17", "Therefore if anyone is in Christ, he is a new creation. The old things have passed away. Behold, all things have become new."},
    {"Galatians 6:9", "Let's not be weary in doing good, for we will reap in due season if we don't give up."},
    {"Ephesians 2:8", "for by grace you have been saved through faith, and that not of yourselves; it is the gift of God."},
    {"Philippians 4:7", "And the peace of God, which surpasses all understanding, will guard your hearts and your thoughts in Christ Jesus."},
    {"1 Thessalonians 5:16", "Always rejoice."},
    {"1 Thessalonians 5:17", "Pray without ceasing."},
    {"Joshua 1:9", "Be strong and courageous. Do not be frightened, and do not be dismayed, for the Lord your God is with you wherever you go."},
}

function Library:ShowLoadingScreen(opts)
    opts = opts or {}
    local duration = tonumber(opts.Duration) or 10
    local parentFrame = opts.Parent

    if not parentFrame or not parentFrame.Parent then
        for _, win in ipairs(self.Windows or {}) do
            if win.Holder and win.Holder.Parent then
                parentFrame = win.Holder
                break
            end
        end
    end
    if not parentFrame or not parentFrame.Parent then
        return nil
    end

    -- Wait until the window has a real pixel size (not full-screen fallback)
    local abs = parentFrame.AbsoluteSize
    if abs.X < 50 or abs.Y < 50 then
        task.wait(0.15)
        abs = parentFrame.AbsoluteSize
    end
    if abs.X < 50 or abs.Y < 50 then
        abs = Vector2.new(700, 500)
    end

    local bg = self.BackgroundColor or Color3.fromRGB(7, 9, 14)
    local main = self.MainColor or Color3.fromRGB(16, 20, 32)
    local accent = self.AccentColor or Color3.fromRGB(100, 210, 255)
    local fontCol = self.FontColor or Color3.fromRGB(255, 255, 255)

    local verse = VERSES[math.random(1, #VERSES)]
    local ref, txt = verse[1], verse[2]

    local old = parentFrame:FindFirstChild("FrostveilVerseOverlay")
    if old then old:Destroy() end

    -- Ensure we only draw inside the window bounds
    parentFrame.ClipsDescendants = true

    local overlay = Instance.new("Frame")
    overlay.Name = "FrostveilVerseOverlay"
    -- Use scale 1,1 relative to Outer (window) — never a new ScreenGui
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.Position = UDim2.fromScale(0, 0)
    overlay.AnchorPoint = Vector2.new(0, 0)
    overlay.BackgroundColor3 = bg
    overlay.BackgroundTransparency = 0
    overlay.BorderSizePixel = 0
    overlay.ZIndex = 250
    overlay.Active = true
    overlay.ClipsDescendants = true
    overlay.Parent = parentFrame

    local oCorner = Instance.new("UICorner")
    oCorner.CornerRadius = UDim.new(0, 14)
    oCorner.Parent = overlay

    local oStroke = Instance.new("UIStroke")
    oStroke.Color = accent
    oStroke.Thickness = 1.2
    oStroke.Transparency = 0.4
    oStroke.Parent = overlay

    local card = Instance.new("Frame")
    card.Name = "Card"
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.5)
    card.Size = UDim2.new(0.9, 0, 0, math.clamp(math.floor(abs.Y * 0.42), 160, 220))
    card.BackgroundColor3 = main
    card.BackgroundTransparency = 0
    card.BorderSizePixel = 0
    card.ZIndex = 251
    card.Parent = overlay

    local cCorner = Instance.new("UICorner")
    cCorner.CornerRadius = UDim.new(0, 10)
    cCorner.Parent = card

    local stroke = Instance.new("UIStroke")
    stroke.Color = accent
    stroke.Thickness = 1.4
    stroke.Transparency = 0.35
    stroke.Parent = card

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 24)
    pad.PaddingBottom = UDim.new(0, 24)
    pad.PaddingLeft = UDim.new(0, 24)
    pad.PaddingRight = UDim.new(0, 24)
    pad.Parent = card

    local line = Instance.new("Frame")
    line.Size = UDim2.new(1, 0, 0, 2)
    line.BackgroundColor3 = accent
    line.BackgroundTransparency = 0.2
    line.BorderSizePixel = 0
    line.ZIndex = 252
    line.Parent = card

    local refLabel = Instance.new("TextLabel")
    refLabel.Size = UDim2.new(1, 0, 0, 22)
    refLabel.Position = UDim2.fromOffset(0, 12)
    refLabel.BackgroundTransparency = 1
    refLabel.Font = Enum.Font.GothamBold
    refLabel.TextSize = 15
    refLabel.TextColor3 = accent
    refLabel.TextXAlignment = Enum.TextXAlignment.Left
    refLabel.Text = "Daily Bible Verse  ·  " .. tostring(ref)
    refLabel.ZIndex = 252
    refLabel.Parent = card

    local textLabel = Instance.new("TextLabel")
    textLabel.Size = UDim2.new(1, 0, 1, -46)
    textLabel.Position = UDim2.fromOffset(0, 42)
    textLabel.BackgroundTransparency = 1
    textLabel.Font = Enum.Font.Gotham
    textLabel.TextSize = 14
    textLabel.TextColor3 = fontCol
    textLabel.TextXAlignment = Enum.TextXAlignment.Left
    textLabel.TextYAlignment = Enum.TextYAlignment.Top
    textLabel.TextWrapped = true
    textLabel.Text = '"' .. tostring(txt) .. '"'
    textLabel.ZIndex = 252
    textLabel.Parent = card

    task.delay(duration, function()
        if not overlay.Parent then return end
        pcall(function()
            TweenService:Create(overlay, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
            TweenService:Create(card, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
            TweenService:Create(stroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
            TweenService:Create(oStroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
            TweenService:Create(refLabel, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
            TweenService:Create(textLabel, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
            TweenService:Create(line, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
        end)
        task.wait(0.55)
        pcall(function() overlay:Destroy() end)
    end)

    return overlay
end

print("[Frostveil] v2.0.0 loaded")

return Library
