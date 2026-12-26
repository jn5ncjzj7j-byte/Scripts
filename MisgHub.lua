local source = game:HttpGet("https://cdn.jsdelivr.net/gh/jn5ncjzj7j-byte/Scripts@main/MISG-Loader.lua", true)
local loader, compileError = loadstring(source)
if not loader then
    error(compileError or "MISG loader could not be compiled", 0)
end
loader()
