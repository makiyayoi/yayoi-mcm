-- Asks for a version of the menu that will not come. Do not edit.
local mcm = require "mcm"
mcm.register { id = "released.newer", title = "From the Future", needs = "999.0.0", items = { { name = "on", type = "toggle", title = "Enabled", default = true } } }
local told
infinifusion.tick.on(function()
    if told then return end
    told = true
    infinifusion.log("too old: " .. tostring(mcm.too_old))
end)
