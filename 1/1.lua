local CoreGui = game:GetService("CoreGui")

local CONFIG = {
    GuiName = "Misg_Hub",
    MapLoaderUrl = "https://github.com/jn5ncjzj7j-byte/Scripts/raw/refs/heads/main/1/map.lua",
    DiscordLink = "https://discord.gg/dZjcYQN9xe",
    MinimumLoadingDuration = 5,
    MaximumLoadingDuration = 15,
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
local markerName = "Misg_Hub_LoadState"
local stateKey = "__MISG_HUB_LOAD_STATE"
local stateContainers = {}

local function addStateContainer(value)
    if type(value) == "table" then
        for _, item in ipairs(stateContainers) do
            if item == value then
                return
            end
        end
        table.insert(stateContainers, value)
    end
end

pcall(function()
    addStateContainer(getgenv())
end)

pcall(function()
    addStateContainer(shared)
end)

addStateContainer(_G)

local existingState
for _, container in ipairs(stateContainers) do
    if container[stateKey] == "LOADING" or container[stateKey] == "LOADED" then
        existingState = container[stateKey]
        break
    end
end

local markerParents = {parent, CoreGui}
pcall(function()
    addStateContainer(gethui())
    table.insert(markerParents, gethui())
end)
pcall(function()
    table.insert(markerParents, get_hidden_gui())
end)

local existingMarker
for _, markerParent in ipairs(markerParents) do
    if typeof(markerParent) == "Instance" then
        local found = markerParent:FindFirstChild(markerName)
        if found then
            existingMarker = found
            break
        end
    end
end

if existingState or existingMarker then
    local noticeGui = create("ScreenGui", {
        Name = "Misg_Hub_DuplicateNotice",
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 2147483647,
        ZIndexBehavior = Enum.ZIndexBehavior.Global,
        Parent = parent,
    })

    local noticeScreen = create("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        Parent = noticeGui,
    })

    task.wait(1)

    local state = existingState or (existingMarker and existingMarker.Value) or "LOADED"
    create("TextLabel", {
        Name = "ErrorMessage",
        Position = UDim2.fromOffset(14, 14),
        Size = UDim2.new(1, -28, 0, 24),
        BackgroundTransparency = 1,
        Text = "[ERROR] MISG Hub is already " .. (state == "LOADING" and "starting" or "loaded") .. ". Duplicate launch cancelled.",
        TextColor3 = Color3.fromRGB(255, 75, 75),
        TextSize = 14,
        Font = Enum.Font.Code,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        Parent = noticeScreen,
    })

    local countdown = create("TextLabel", {
        Name = "ClosingCountdown",
        Position = UDim2.fromOffset(14, 40),
        Size = UDim2.new(1, -28, 0, 24),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = Color3.fromRGB(225, 225, 225),
        TextSize = 14,
        Font = Enum.Font.Code,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = noticeScreen,
    })

    for seconds = 2, 1, -1 do
        countdown.Text = "Closing in " .. tostring(seconds) .. "..."
        task.wait(1)
    end

    noticeGui:Destroy()
    return
end

for _, container in ipairs(stateContainers) do
    pcall(function()
        container[stateKey] = "LOADING"
    end)
end

local loadMarker = create("StringValue", {
    Name = markerName,
    Value = "LOADING",
    Parent = parent,
})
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
    TextWrapped = true,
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
    local tag = "VALID"
    if kind == "WARNING" then
        color = YELLOW
        tag = "WARNING"
    elseif kind == "ERROR" then
        color = RED
        tag = "ERROR"
    end

    table.insert(lines, '<font color="' .. color .. '">[' .. tag .. ']</font> <font color="' .. WHITE .. '">' .. escapeRichText(message) .. '</font>')
    while #lines > 40 do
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

    if type(source) ~= "string" or source == "" then
        error("Map loader returned an empty response", 0)
    end

    local fn, compileErr = loadstring(source)
    if not fn then
        error(compileErr or "Failed to compile map script", 0)
    end

    fn()
end
log("VALID", "MISG HUB BOOT TERMINAL")
log("VALID", "Build channel: MAIN")
log("VALID", "Initializing startup environment")
log("VALID", "Preparing Roblox runtime")
log("WARNING", "Establishing connection to MISG source")
log("VALID", "Target PlaceId: " .. tostring(game.PlaceId))
log("VALID", "Target JobId: " .. tostring(game.JobId))
log("VALID", "Loading interface session")
setProgress(0, "STARTING")

local stages = {
    {at = 0.25, kind = "VALID", text = "Terminal session is active"},
    {at = 0.5, kind = "VALID", text = "Checking game session information"},
    {at = 0.75, kind = "VALID", text = "Preparing startup environment"},
    {at = 1.0, kind = "WARNING", text = "Map execution is paused until loading completes"},
    {at = 1.25, kind = "VALID", text = "Checking Lua execution environment"},
    {at = 1.5, kind = "VALID", text = "Preparing map manager request"},
    {at = 1.75, kind = "VALID", text = "Checking source configuration"},
    {at = 2.0, kind = "VALID", text = "Preparing runtime modules"},
    {at = 2.25, kind = "VALID", text = "Verifying startup parameters"},
    {at = 2.5, kind = "WARNING", text = "Remote map code has not started yet"},
    {at = 2.75, kind = "VALID", text = "Preparing terminal output"},
    {at = 3.0, kind = "VALID", text = "Checking game session state"},
    {at = 3.25, kind = "VALID", text = "Preparing map loader handoff"},
    {at = 3.5, kind = "VALID", text = "Maintaining startup session"},
    {at = 3.75, kind = "VALID", text = "Checking initialization settings"},
    {at = 4.0, kind = "VALID", text = "Preparing final startup checks"},
    {at = 4.25, kind = "VALID", text = "Verifying loader configuration"},
    {at = 4.5, kind = "VALID", text = "Preparing completion report"},
    {at = 4.75, kind = "VALID", text = "Ready to start map loader"},
}

local startTime = os.clock()
local nextStage = 1
local lastProgressUpdate = 0

while true do
    local elapsed = os.clock() - startTime

    while nextStage <= #stages and elapsed >= stages[nextStage].at do
        log(stages[nextStage].kind, stages[nextStage].text)
        nextStage += 1
    end

    if elapsed - lastProgressUpdate >= 0.05 then
        local percent = math.clamp(elapsed / CONFIG.MinimumLoadingDuration, 0, 1)
        setProgress(percent, "PREPARING  " .. tostring(math.floor(percent * 100)) .. "%  " .. string.format("%.1f", elapsed) .. "s / 5.0s")
        lastProgressUpdate = elapsed
    end

    if elapsed >= CONFIG.MinimumLoadingDuration or elapsed >= CONFIG.MaximumLoadingDuration then
        break
    end

    task.wait(0.03)
end

log("VALID", "Loading screen reached 100 percent")
log("VALID", "Closing terminal before map execution")
setProgress(1, "COMPLETE  100%")
task.wait(0.35)
gui:Destroy()

local ok, err = pcall(loadMap)
if ok then
    for _, container in ipairs(stateContainers) do
        pcall(function()
            container[stateKey] = "LOADED"
        end)
    end
    loadMarker.Value = "LOADED"
else
    for _, container in ipairs(stateContainers) do
        pcall(function()
            container[stateKey] = nil
        end)
    end
    loadMarker:Destroy()
    warn("MISG Loader Error: " .. tostring(err))
end
