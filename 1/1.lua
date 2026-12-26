local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")

local CONFIG = {
    GuiName = "Misg_Hub",
    MapLoaderUrl = "https://github.com/jn5ncjzj7j-byte/Scripts/raw/refs/heads/main/1/map.lua",
    DiscordLink = "https://discord.gg/dZjcYQN9xe",
}

local function create(className, props, children)
    local inst = Instance.new(className)
    for key, value in pairs(props or {}) do
        inst[key] = value
    end
    for _, child in ipairs(children or {}) do
        child.Parent = inst
    end
    return inst
end

local function getProtectedParent()
    local ok, parent = pcall(function()
        return (gethui and gethui()) or (get_hidden_gui and get_hidden_gui())
    end)
    return (ok and parent) or CoreGui
end

local function tween(instance, duration, goal, style)
    local animation = TweenService:Create(
        instance,
        TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        goal
    )
    animation:Play()
    return animation
end

local function round(radius)
    return create("UICorner", { CornerRadius = radius })
end

local function addHover(button, normal, hover)
    button.MouseEnter:Connect(function()
        tween(button, 0.15, { BackgroundColor3 = hover })
    end)
    button.MouseLeave:Connect(function()
        tween(button, 0.15, { BackgroundColor3 = normal })
    end)
end

local parent = getProtectedParent()
if parent:FindFirstChild(CONFIG.GuiName) then
    return
end

local gui = create("ScreenGui", {
    Name = CONFIG.GuiName,
    IgnoreGuiInset = true,
    ResetOnSpawn = false,
    DisplayOrder = 999999,
    ZIndexBehavior = Enum.ZIndexBehavior.Global,
    Enabled = true,
})

local blackScreen = create("Frame", {
    Name = "BlackScreen",
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromScale(0, 0),
    BackgroundColor3 = Color3.fromRGB(4, 5, 8),
    BorderSizePixel = 0,
    Active = true,
    ZIndex = 1,
    Parent = gui,
})

local backgroundGlow = create("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(10, 14, 24),
    BackgroundTransparency = 0.18,
    BorderSizePixel = 0,
    ZIndex = 2,
    Parent = blackScreen,
}, {
    create("UIGradient", {
        Rotation = 35,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(13, 20, 35)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(5, 7, 12)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 12, 28)),
        }),
    }),
})

local panel = create("Frame", {
    Name = "InstallerPanel",
    Size = UDim2.fromScale(0.86, 0.48),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = Color3.fromRGB(15, 18, 25),
    BorderSizePixel = 0,
    ZIndex = 5,
    Parent = blackScreen,
}, {
    round(UDim.new(0, 16)),
    create("UISizeConstraint", {
        MinSize = Vector2.new(280, 250),
        MaxSize = Vector2.new(560, 390),
    }),
    create("UIStroke", {
        Color = Color3.fromRGB(49, 61, 82),
        Thickness = 1.2,
        Transparency = 0.15,
    }),
})

local accent = create("Frame", {
    Size = UDim2.new(1, 0, 0, 3),
    BackgroundColor3 = Color3.fromRGB(105, 170, 255),
    BorderSizePixel = 0,
    ZIndex = 6,
    Parent = panel,
}, {
    create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 145, 255)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(145, 105, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(75, 210, 190)),
        }),
    }),
})

local terminalTag = create("TextLabel", {
    Position = UDim2.new(0, 24, 0, 22),
    Size = UDim2.new(1, -48, 0, 20),
    BackgroundTransparency = 1,
    Text = "MISG  /  SYSTEM INSTALLER",
    TextColor3 = Color3.fromRGB(120, 164, 220),
    TextSize = 11,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 7,
    Parent = panel,
})

local title = create("TextLabel", {
    Position = UDim2.new(0, 24, 0, 51),
    Size = UDim2.new(1, -48, 0, 38),
    BackgroundTransparency = 1,
    Text = "Preparing your experience",
    TextColor3 = Color3.fromRGB(240, 243, 250),
    TextSize = 22,
    TextScaled = true,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 7,
    Parent = panel,
}, {
    create("UITextSizeConstraint", { MinTextSize = 16, MaxTextSize = 22 }),
})

local subtitle = create("TextLabel", {
    Position = UDim2.new(0, 24, 0, 94),
    Size = UDim2.new(1, -48, 0, 25),
    BackgroundTransparency = 1,
    Text = "Initializing MISG components...",
    TextColor3 = Color3.fromRGB(151, 161, 180),
    TextSize = 13,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 7,
    Parent = panel,
})

local terminal = create("TextLabel", {
    Position = UDim2.new(0, 24, 0, 135),
    Size = UDim2.new(1, -48, 0, 76),
    BackgroundColor3 = Color3.fromRGB(8, 11, 17),
    BorderSizePixel = 0,
    Text = "> boot sequence started\n> checking game environment...\n> preparing interface",
    TextColor3 = Color3.fromRGB(130, 194, 164),
    TextSize = 12,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    ZIndex = 7,
    Parent = panel,
}, {
    round(UDim.new(0, 8)),
    create("UIPadding", {
        PaddingLeft = UDim.new(0, 12),
        PaddingTop = UDim.new(0, 10),
    }),
})

local progressTrack = create("Frame", {
    Position = UDim2.new(0, 24, 1, -57),
    Size = UDim2.new(1, -48, 0, 7),
    BackgroundColor3 = Color3.fromRGB(38, 45, 58),
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 7,
    Parent = panel,
}, { round(UDim.new(1, 0)) })

local progressFill = create("Frame", {
    Size = UDim2.new(0, 0, 1, 0),
    BackgroundColor3 = Color3.fromRGB(105, 170, 255),
    BorderSizePixel = 0,
    ZIndex = 8,
    Parent = progressTrack,
}, {
    round(UDim.new(1, 0)),
    create("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(80, 145, 255), Color3.fromRGB(110, 220, 190)),
    }),
})

local status = create("TextLabel", {
    Position = UDim2.new(0, 24, 1, -39),
    Size = UDim2.new(1, -48, 0, 18),
    BackgroundTransparency = 1,
    Text = "STARTING",
    TextColor3 = Color3.fromRGB(145, 158, 180),
    TextSize = 10,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 7,
    Parent = panel,
})

local percent = create("TextLabel", {
    Position = UDim2.new(1, -72, 1, -39),
    Size = UDim2.new(0, 48, 0, 18),
    BackgroundTransparency = 1,
    Text = "0%",
    TextColor3 = Color3.fromRGB(205, 216, 235),
    TextSize = 11,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Right,
    ZIndex = 7,
    Parent = panel,
})

gui.Parent = parent

local function setProgress(value, message, state)
    value = math.clamp(value, 0, 1)
    progressFill.Size = UDim2.new(value, 0, 1, 0)
    percent.Text = tostring(math.floor(value * 100)) .. "%"
    subtitle.Text = message
    status.Text = state
end

local function showError(err)
    panel:Destroy()

    local card = create("Frame", {
        Size = UDim2.fromScale(0.86, 0.42),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.fromRGB(17, 20, 28),
        BorderSizePixel = 0,
        ZIndex = 20,
        Parent = blackScreen,
    }, {
        round(UDim.new(0, 14)),
        create("UISizeConstraint", {
            MinSize = Vector2.new(280, 220),
            MaxSize = Vector2.new(500, 300),
        }),
        create("UIStroke", {
            Color = Color3.fromRGB(65, 72, 91),
            Thickness = 1.2,
        }),
    })

    create("Frame", {
        Size = UDim2.new(1, 0, 0, 3),
        BackgroundColor3 = Color3.fromRGB(235, 95, 105),
        BorderSizePixel = 0,
        ZIndex = 21,
        Parent = card,
    })

    create("TextLabel", {
        Position = UDim2.new(0, 20, 0, 22),
        Size = UDim2.new(1, -40, 0, 30),
        BackgroundTransparency = 1,
        Text = "INITIALIZATION FAILED",
        TextColor3 = Color3.fromRGB(255, 130, 140),
        TextSize = 17,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 21,
        Parent = card,
    })

    create("TextLabel", {
        Position = UDim2.new(0, 20, 0, 61),
        Size = UDim2.new(1, -40, 0, 48),
        BackgroundTransparency = 1,
        Text = "This experience could not be initialized. You can report the issue in the MISG Discord.",
        TextColor3 = Color3.fromRGB(166, 175, 192),
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Font = Enum.Font.Gotham,
        ZIndex = 21,
        Parent = card,
    })

    create("TextLabel", {
        Position = UDim2.new(0, 20, 0, 119),
        Size = UDim2.new(1, -40, 0, 24),
        BackgroundTransparency = 1,
        Text = "PLACE ID  /  " .. tostring(game.PlaceId),
        TextColor3 = Color3.fromRGB(130, 153, 190),
        TextSize = 11,
        Font = Enum.Font.Code,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 21,
        Parent = card,
    })

    local discordColor = Color3.fromRGB(75, 105, 220)
    local copyBtn = create("TextButton", {
        Position = UDim2.new(0, 20, 1, -57),
        Size = UDim2.new(1, -40, 0, 38),
        BackgroundColor3 = discordColor,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "Copy Discord Link",
        TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        ZIndex = 21,
        Parent = card,
    }, { round(UDim.new(0, 9)) })

    addHover(copyBtn, discordColor, Color3.fromRGB(96, 126, 240))

    local closeBtn = create("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -12, 0, 12),
        Size = UDim2.fromOffset(28, 28),
        BackgroundColor3 = Color3.fromRGB(42, 47, 59),
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "X",
        TextColor3 = Color3.fromRGB(220, 225, 235),
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        ZIndex = 22,
        Parent = card,
    }, { round(UDim.new(0, 8)) })

    closeBtn.MouseButton1Click:Connect(function()
        tween(card, 0.2, { BackgroundTransparency = 1 })
        task.wait(0.2)
        gui:Destroy()
    end)

    local copying = false
    copyBtn.MouseButton1Click:Connect(function()
        if copying then
            return
        end
        if not setclipboard then
            copyBtn.Text = "Clipboard not supported"
            return
        end
        copying = true
        setclipboard(CONFIG.DiscordLink)
        copyBtn.Text = "Copied!"
        task.delay(2, function()
            if copyBtn.Parent then
                copyBtn.Text = "Copy Discord Link"
            end
            copying = false
        end)
    end)

    warn("MISG Loader Error: " .. tostring(err))
end

local function loadMap()
    local source = game:HttpGet(CONFIG.MapLoaderUrl, true)
    local fn, compileErr = loadstring(source)
    if not fn then
        error(compileErr or "Failed to compile map script", 0)
    end
    fn()
end

setProgress(0.08, "Waiting for the game environment...", "BOOT")
terminal.Text = "> boot sequence started\n> loading game environment...\n> preparing MISG installer"

if not game:IsLoaded() then
    game.Loaded:Wait()
end

setProgress(0.24, "Game environment ready. Loading MISG modules...", "ENVIRONMENT READY")
terminal.Text = "> game environment detected [OK]\n> initializing interface [OK]\n> preparing map modules..."

local resultEvent = Instance.new("BindableEvent")
local loadFinished = false
local loadSucceeded = false
local loadError = nil

task.spawn(function()
    local ok, err = pcall(loadMap)
    loadSucceeded = ok
    loadError = err
    loadFinished = true
    resultEvent:Fire()
end)

local progressValue = 0.24
local startedAt = os.clock()
while not loadFinished do
    local elapsed = os.clock() - startedAt
    progressValue = math.min(0.9, 0.24 + elapsed * 0.055)
    setProgress(progressValue, "Installing and preparing map components...", "LOADING MODULES")
    if elapsed > 1.2 then
        terminal.Text = "> game environment detected [OK]\n> interface initialized [OK]\n> loading map components..."
    end
    task.wait(0.08)
end

resultEvent:Destroy()

if not loadSucceeded then
    showError(loadError)
    return
end

terminal.Text = "> game environment detected [OK]\n> map modules loaded [OK]\n> initialization complete"
setProgress(1, "Everything is ready. Enjoy your experience.", "COMPLETE")
task.wait(0.35)

tween(panel, 0.35, { BackgroundTransparency = 1 })
tween(backgroundGlow, 0.35, { BackgroundTransparency = 1 })
tween(blackScreen, 0.45, { BackgroundTransparency = 1 })

for _, descendant in ipairs(gui:GetDescendants()) do
    if descendant:IsA("TextLabel") then
        tween(descendant, 0.25, { TextTransparency = 1 })
    elseif descendant:IsA("Frame") then
        if descendant ~= blackScreen and descendant ~= backgroundGlow then
            tween(descendant, 0.25, { BackgroundTransparency = 1 })
        end
    elseif descendant:IsA("UIStroke") then
        tween(descendant, 0.25, { Transparency = 1 })
    end
end

task.wait(0.5)
gui:Destroy()
