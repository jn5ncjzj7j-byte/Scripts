local CONFIG = {
    ApiUrl = "https://script.google.com/macros/s/AKfycbzrYDugLBx_-btbOOn9QC0sn69mZdLy36ciwA0Zm-qVy6fImTE9Qltd-HEXMAY8wuo_/exec",
    HubUrl = "https://cdn.jsdelivr.net/gh/jn5ncjzj7j-byte/Scripts@main/1/MisgHubCore.lua"
}

local function stop(message)
    error("[MISG KEY] " .. tostring(message), 0)
end

local key = ""
pcall(function()
    key = tostring(getgenv().Key or "")
end)

if key == "" or key == "nil" then
    stop("Key is missing. Set getgenv().Key before running the loader.")
end

local player = game:GetService("Players").LocalPlayer
if not player then
    stop("Roblox player is not ready.")
end

local httpRequest = request or http_request
if not httpRequest and syn and type(syn.request) == "function" then
    httpRequest = syn.request
end
if not httpRequest and http and type(http.request) == "function" then
    httpRequest = http.request
end
if type(httpRequest) ~= "function" then
    stop("This executor does not provide an HTTP request function.")
end

local deviceHwid = nil
local hwidFunctions = {}
if type(gethwid) == "function" then
    table.insert(hwidFunctions, gethwid)
end
if type(get_hwid) == "function" then
    table.insert(hwidFunctions, get_hwid)
end
for _, getHwid in ipairs(hwidFunctions) do
    local hwidOk, value = pcall(getHwid)
    if hwidOk and value ~= nil and tostring(value) ~= "" then
        deviceHwid = tostring(value)
        break
    end
end

if not deviceHwid then
    stop("This executor does not expose gethwid() or get_hwid(). Use an executor that provides a device HWID.")
end

local httpService = game:GetService("HttpService")
local ok, response = pcall(function()
    return httpRequest({
        Url = CONFIG.ApiUrl,
        Method = "POST",
        Headers = {
            ["Content-Type"] = "application/json"
        },
        Body = httpService:JSONEncode({
            action = "validate",
            key = key,
            hwid = deviceHwid
        })
    })
end)

if not ok or type(response) ~= "table" then
    stop("Could not contact the MISG key server.")
end

local statusCode = tonumber(response.StatusCode or response.Status or response.status_code or response.status or 0)
local body
local decoded, result = pcall(function()
    return httpService:JSONDecode(response.Body or response.body or "")
end)
if decoded then
    body = result
end

if statusCode < 200 or statusCode >= 300 or type(body) ~= "table" or body.ok ~= true then
    stop(type(body) == "table" and body.error or ("Key verification failed. HTTP status: " .. tostring(statusCode)))
end

local loaded, loadError = pcall(function()
    local source = game:HttpGet(CONFIG.HubUrl, true)
    local chunk, compileError = loadstring(source)
    if not chunk then
        error(compileError or "Hub compilation failed")
    end
    chunk()
end)

if not loaded then
    stop(loadError)
end