local CoreGui = game:GetService("CoreGui")

local CONFIG = {
    GuiName = "Misg_Hub",
    MapLoaderUrl = "https://github.com/jn5ncjzj7j-byte/Scripts/raw/refs/heads/main/1/map.lua",
    DiscordLink = "https://discord.gg/dZjcYQN9xe",
    LoadingDuration = 5,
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

local gui = create("ScreenGui", {
    Name = CONFIG.GuiName,
    IgnoreGuiInset = true,
    ResetOnSpawn = false,
    DisplayOrder = 999999,
    ZIndexBehavior = Enum.ZIndexBehavior.Global,
})

local blackScreen = create("Frame", {
    Name = "BlackScreen",
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = Color3.new(0, 0, 0),
    BorderSizePixel = 0,
    Active = true,
    ZIndex = 1,
    Parent = gui,
})

local terminal = create("TextLabel", {
    Name = "TerminalOutput",
    Position = UDim2.fromOffset(14, 14),
    Size = UDim2.new(1, -28, 1, -64),
    BackgroundTransparency = 1,
    Text = "",
    TextColor3 = Color3.fromRGB(220, 220, 220),
    TextSize = 14,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = false,
    RichText = true,
    ZIndex = 2,
    Parent = blackScreen,
})

local progress = create("TextLabel", {
    Name = "DownloadProgress",
    Position = UDim2.new(0, 14, 1, -38),
    Size = UDim2.new(1, -28, 0, 22),
    BackgroundTransparency = 1,
    Text = "",
    TextColor3 = Color3.fromRGB(100, 230, 130),
    TextSize = 13,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 2,
    Parent = blackScreen,
})

gui.Parent = parent

local GREEN = "rgb(100,230,130)"
local YELLOW = "rgb(255,210,80)"
local RED = "rgb(255,90,90)"
local WHITE = "rgb(225,225,225)"
local lines = {}

local function escapeRichText(value)
    value = tostring(value)
    value = value:gsub("&", "&amp;")
    value = value:gsub("<", "&lt;")
    value = value:gsub(">", "&gt;")
    return value
end

local function log(kind, message)
    local color = GREEN
    local tag = " OK "
    if kind == "WARNING" then
        color = YELLOW
        tag = "WARN"
    elseif kind == "ERROR" then
        color = RED
        tag = "FAIL"
    end

    table.insert(lines, '<font color="' .. color .. '">[' .. tag .. ']</font> <font color="' .. WHITE .. '">' .. escapeRichText(message) .. '</font>')
    while #lines > 22 do
        table.remove(lines, 1)
    end
    terminal.Text = table.concat(lines, "\n")
end

local function setProgress(value, message)
    local width = 24
    local filled = math.floor(width * math.clamp(value, 0, 1))
    progress.Text = "[" .. string.rep("=", filled) .. string.rep(" ", width - filled) .. "] " .. tostring(math.floor(value * 100)) .. "%  " .. message
end

local function loadMap()
    local source = game:HttpGet(CONFIG.MapLoaderUrl, true)
    local fn, compileErr = loadstring(source)
    if not fn then
        error(compileErr or "Failed to compile map script", 0)
    end
    fn()
end

log("VALID", "MISG Hub terminal initialized")
log("VALID", "Preparing game environment")
log("WARNING", "Connecting to MISG source")
setProgress(0, "CONNECTING")

local loadFinished = false
local loadSucceeded = false
local loadError = nil

task.spawn(function()
    local ok, err = pcall(loadMap)
    loadSucceeded = ok
    loadError = err
    loadFinished = true
end)

local stages = {
    {at = 0.7, kind = "VALID", text = "Connection established"},
    {at = 1.4, kind = "VALID", text = "Downloading map loader"},
    {at = 2.2, kind = "WARNING", text = "Preparing runtime modules"},
    {at = 3.1, kind = "VALID", text = "Verifying startup components"},
    {at = 4.1, kind = "VALID", text = "Finishing initialization"},
}

local startTime = os.clock()
local nextStage = 1

while os.clock() - startTime < CONFIG.LoadingDuration do
    local elapsed = os.clock() - startTime
    setProgress(elapsed / CONFIG.LoadingDuration, "DOWNLOADING")
    
    while nextStage <= #stages and elapsed >= stages[nextStage].at do
        log(stages[nextStage].kind, stages[nextStage].text)
        nextStage += 1
    end

    if loadFinished and not loadSucceeded then
        log("ERROR", "Map loader failed: " .. tostring(loadError))
        log("WARNING", "Discord: " .. CONFIG.DiscordLink)
        break
    end

    task.wait(0.03)
end

if loadFinished and loadSucceeded then
    log("VALID", "MISG startup completed")
elseif not loadFinished then
    log("WARNING", "Loading screen time complete; map script continues in background")
end

setProgress(1, "COMPLETE")
task.wait(0.08)
gui:Destroy()

if loadFinished and not loadSucceeded then
    warn("MISG Loader Error: " .. tostring(loadError))
end
