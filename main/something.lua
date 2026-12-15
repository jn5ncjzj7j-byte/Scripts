if game.PlaceId == 16389398622 then
  loadstring(game:HttpGet("https://raw.githubusercontent.com/xxqLgnd/Utilities/main/Desert", true))()
elseif game.PlaceId == 17527914941 then
  loadstring(game:HttpGet("https://raw.githubusercontent.com/xxqLgnd/Utilities/main/ThePlains", true))()
elseif game.PlaceId == 16389395869 then
  loadstring(game:HttpGet("https://pastefy.app/KjkK9dk3/raw", true))()
elseif game.PlaceId == 17584310335 then
  loadstring(game:HttpGet("https://raw.githubusercontent.com/xxqLgnd/Utilities/main/Classic", true))()
elseif game.PlaceId == 100786491362796 then
  loadstring(game:HttpGet("https://raw.githubusercontent.com/xxqLgnd/Utilities/main/TheDunes", true))()
elseif game.PlaceId == 72639813364968 then
  loadstring(game:HttpGet("https://raw.githubusercontent.com/xxqLgnd/Utilities/main/Gifting", true))()
elseif game.PlaceId == 98422814745197 then
  loadstring(game:HttpGet("https://raw.githubusercontent.com/xxqLgnd/Utilities/main/TheHunt", true))()
else
  loadstring(game:HttpGet("https://raw.githubusercontent.com/BocusLuke/UI/main/STX/Client.Lua"))():Notify({
    Title = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name,
    Description = "This game impossible to support, join in 'a dusty trip'."
  }, {
    OutlineColor = Color3.fromRGB(0, 0, 255),
    Time = 3,
    Type = "image"
  }, {
    Image = "http://www.roblox.com/asset/?id=17860774372",
    ImageColor = Color3.fromRGB(255, 255, 255)
  })
end
