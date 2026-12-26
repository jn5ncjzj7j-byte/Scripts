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
    Name = "BlackScreen",
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromScale(0, 0),
    BackgroundColor3 = Color3.new(0, 0, 0),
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
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 14,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = true,
    RichText = false,
    ZIndex = 2,
    Parent = blackScreen,
})

local progressText = create("TextLabel", {
    Name = "TerminalProgress",
    Position = UDim2.fromScale(0.035, 0.91),
    Size = UDim2.fromScale(0.93, 0.045),
    BackgroundTransparency = 1,
    Text = "[                    ] 0%",
    TextColor3 = Color3.new(1, 1, 1),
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
    TextColor3 = Color3.new(1, 1, 1),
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
    "",
    "Starting initialization...",
}

local function render()
    output.Text = table.concat(lines, "\n")
end

local function log(message)
    table.insert(lines, "[ OK ] " .. message)
    while #lines > 24 do
        table.remove(lines, 1)
    end
    render()
end

local function setProgress(value)
    value = math.clamp(value, 0, 1)
    local total = 20
    local filled = math.floor(total * value)
    progressText.Text = "[" .. string.rep("#", filled) .. string.rep(" ", total - filled) .. "] " .. tostring(math.floor(value * 100)) .. "%"
end

local function showError(err)
    log("ERROR: initialization failed")
    table.insert(lines, tostring(err))
    table.insert(lines, "")
    table.insert(lines, "MISG Discord: " .. CONFIG.DiscordLink)
    render()
    progressText.Text = "FAILED"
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
setProgress(0)

log("Preparing runtime environment")
task.wait(0.5)

log("Waiting for game services")
if not game:IsLoaded() then
    game.Loaded:Wait()
end

log("Game services are ready")
log("Checking MISG module source")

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
    {time = 1.0, text = "Fetching map loader"},
    {time = 1.8, text = "Compiling map loader"},
    {time = 2.6, text = "Initializing map components"},
    {time = 3.4, text = "Loading interface modules"},
    {time = 4.2, text = "Finishing startup"},
}

local nextMessage = 1
while true do
    local elapsed = os.clock() - startedAt
    setProgress(math.min(elapsed / CONFIG.MinimumLoadTime, 1))

    while nextMessage <= #messages and elapsed >= messages[nextMessage].time do
        log(messages[nextMessage].text)
        nextMessage += 1
    end

    if elapsed >= CONFIG.MinimumLoadTime and loadFinished then
        break
    end

    task.wait(0.05)
end

resultEvent:Destroy()

if not loadSucceeded then
    showError(loadError)
    return
end

log("MISG initialized successfully")
setProgress(1)
task.wait(0.15)
gui:Destroy()
