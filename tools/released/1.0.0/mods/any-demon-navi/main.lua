-- menu.lua is the one of Any Demon Navi 1.0.0. This stands in for the rest of the mod. Do not edit.
local value, origin, again = "", "Amanozako", true
local log = infinifusion.log
local sizes = { [59] = 100, [355] = 80, [60] = 100 }
local step
step = require "menu" {
    set = function(on, kind) log("set " .. tostring(on) .. " " .. tostring(kind)) end,
    rows = function()
        if not again then return end
        again = false
        return { { value = 59, title = "Pixie", group = "Fairy", amount = sizes[59] }, { value = 60, title = "Silky", group = "Fairy", amount = sizes[60] }, { value = 355, title = "Alice", group = "Fiend", amount = sizes[355] } }
    end,
    start = function() return 60 end, value = function() return value end, origin = function() return origin end,
    pick = function(id) log("pick " .. tostring(id)); value = id end,
    adjust = function(id, percent) log("adjust " .. tostring(id) .. " " .. tostring(percent)); sizes[id] = percent; again = true end,
}
infinifusion.tick.on(function(frame) step(frame.seconds) end)
