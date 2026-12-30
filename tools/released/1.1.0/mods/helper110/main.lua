-- The mcm.lua of 1.1.0: needs, too_old and notify. Do not edit.
local mcm = require "mcm"
local settings = mcm.register {
    id = "released.helper110", title = "Helper Mod", needs = "1.1.0",
    items = {
        { name = "on", type = "toggle", title = "Enabled", default = true },
        { name = "key", type = "key", title = "Key", default = "F9", radial = "Notice" },
    },
    on_change = function(name, value) infinifusion.log("on_change " .. name .. " " .. tostring(value)) end,
    on_press = function(name, pad)
        infinifusion.log(("on_press %s %s"):format(name, pad))
        infinifusion.log("notice: " .. tostring(mcm.notify { title = "Hello", lines = { { title = "Key", value = "F9" } } }))
    end,
}
local told
infinifusion.tick.on(function()
    if told then return end
    told = true
    infinifusion.log(("too old: %s, on: %s"):format(tostring(mcm.too_old), tostring(settings.on)))
end)
