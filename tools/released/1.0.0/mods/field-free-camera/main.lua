-- settings.lua and mcm.lua are the ones of Field Free Camera 1.0.0. This stands in for the rest of the mod. Do not edit.
local settings = require "settings"
local before
infinifusion.tick.on(function()
    local now = ("key %s speed %s distance %s stop %s"):format(settings.key, settings.speed, settings.distance, settings.stop)
    if now ~= before then infinifusion.log(now); before = now end
end)
