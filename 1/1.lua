local CoreGui = game:GetService("CoreGui")

local CONFIG = {
    GuiName = "Misg_Hub",
    MapLoaderUrl = "https://github.com/jn5ncjzj7j-byte/Scripts/raw/refs/heads/main/1/map.lua",
    DiscordLink = "https://discord.gg/dZjcYQN9xe",
    MinimumLoadTime = 5,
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

local parent = getProtectedParent()
if parent:FindFirstChild(CONFIG.GuiName) then
    return
end

local startedAt = os.clock()

local gui = create("ScreenGui", {
    Name = CONFIG.GuiName,
    IgnoreGuiInset = true,
    ResetOnSpawn = false,
    DisplayOrder = 999999,
    ZIndexBehavior = Enum.ZIndexBehavior.Global,
    Enabled = true,
})

local blackScreen = create("Frame", {
    Name = "TerminalBackground",
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromScale(0, 0),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BorderSizePixel = 0,
    Active = true,
    ZIndex = 1,
    Parent = gui,
})

local output = create("TextLabel", {
    Name = "TerminalOutput",
    Position = UDim2.fromScale(0.035, 0.055),
    Size = UDim2.fromScale(0.93, 0.82),
    BackgroundTransparency = 1,
    Text = "",
    TextColor3 = Color3.fromRGB(190, 210, 190),
    TextSize = 14,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = true,
    RichText = false,
    ZIndex = 2,
    Parent = blackScreen,
})

local footer = create("TextLabel", {
    Name = "TerminalFooter",
    Position = UDim2.fromScale(0.035, 0.91),
    Size = UDim2.fromScale(0.93, 0.045),
    BackgroundTransparency = 1,
    Text = "[                    ]  0%",
    TextColor3 = Color3.fromRGB(125, 175, 135),
    TextSize = 13,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
    ZIndex = 2,
    Parent = blackScreen,
})

local errorCopy = create("TextButton", {
    Name = "CopyDiscord",
    Position = UDim2.fromScale(0.035, 0.955),
    Size = UDim2.fromScale(0.93, 0.035),
    BackgroundTransparency = 1,
    Text = "",
    TextColor3 = Color3.fromRGB(125, 175, 135),
    TextSize = 13,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    Visible = false,
    ZIndex = 3,
    Parent = blackScreen,
})

gui.Parent = parent

local lines = {
    "MISG HUB [boot loader]",
    "Copyright (c) MISG",
    "",
    "Starting initialization...",
}

local function render()
    output.Text = table.concat(lines, "\n")
end

local function log(message)
    table.insert(lines, "[  OK  ] " .. message)
    while #lines > 24 do
        table.remove(lines, 1)
    end
    render()
end

local function setProgress(value, message)
    value = math.clamp(value, 0, 1)
    local total = 20
    local filled = math.floor(total * value)
    footer.Text = "[" .. string.rep("#", filled) .. string.rep(" ", total - filled) .. "] " .. tostring(math.floor(value * 100)) .. "%"
    if message then
        footer.Text = footer.Text .. "  " .. message
    end
end

local function showError(err)
    log("ERROR: initialization failed")
    table.insert(lines, tostring(err))
    table.insert(lines, "")
    table.insert(lines, "If you need help, join the MISG Discord:")
    table.insert(lines, CONFIG.DiscordLink)
    render()
    footer.Text = "FAILED"
    footer.TextColor3 = Color3.fromRGB(220, 105, 105)
    errorCopy.Text = "> Copy Discord invite"
    errorCopy.Visible = true
    errorCopy.MouseButton1Click:Connect(function()
        if setclipboard then
            setclipboard(CONFIG.DiscordLink)
            errorCopy.Text = "> Discord invite copied"
        else
            errorCopy.Text = "> Clipboard is not supported"
        end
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

render()
setProgress(0.04, "BOOT")

log("Preparing runtime environment")
task.wait(0.35)

log("Waiting for game services")
if not game:IsLoaded() then
    game.Loaded:Wait()
end
setProgress(0.18, "ENVIRONMENT")

log("Game services are ready")
task.wait(0.35)

log("Checking MISG module source")
setProgress(0.28, "CHECK")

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

local messages = {
    {time = 1.0, text = "Downloading map loader source"},
    {time = 1.8, text = "Compiling map loader"},
    {time = 2.6, text = "Initializing map components"},
    {time = 3.4, text = "Applying interface modules"},
    {time = 4.2, text = "Finishing startup tasks"},
}

local nextMessage = 1
local progressValue = 0.32

while not loadFinished do
    local elapsed = os.clock() - startedAt
    progressValue = math.min(0.88, 0.32 + elapsed * 0.105)
    setProgress(progressValue, "LOADING")
    if nextMessage <= #messages and elapsed >= messages[nextMessage].time then
        log(messages[nextMessage].text)
        nextMessage += 1
    end
    task.wait(0.08)
end

resultEvent:Destroy()

if not loadSucceeded then
    showError(loadError)
    return
end

local elapsed = os.clock() - startedAt
while elapsed < CONFIG.MinimumLoadTime do
    if nextMessage <= #messages then
        log(messages[nextMessage].text)
        nextMessage += 1
    else
        log("Verifying startup state")
    end
    setProgress(math.min(0.96, 0.88 + (elapsed / CONFIG.MinimumLoadTime) * 0.08), "FINALIZING")
    task.wait(0.45)
    elapsed = os.clock() - startedAt
end

log("MISG initialized successfully")
setProgress(1, "DONE")
task.wait(0.45)

gui:Destroy()
