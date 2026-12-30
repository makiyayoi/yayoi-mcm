-- The mcm.lua of 1.0.0 with all of its functions. Do not edit.
local mcm = require "mcm"
local settings
local function now()
    local out = {}
    for name, value in pairs(settings) do out[#out + 1] = name .. "=" .. tostring(value) end
    table.sort(out)
    return table.concat(out, " ")
end
settings = mcm.register {
    id = "released.helper", title = "Helper Mod",
    items = {
        { name = "on", type = "toggle", title = "On", default = true },
        { name = "size", type = "number", title = "Size", default = 10, min = 0, max = 100, step = 10, enabled_by = "on" },
        { name = "color", type = "choice", title = "Color", default = "red", choices = { "red", "blue" } },
        { name = "key", type = "key", title = "Key", default = "F9" },
        { name = "screen", type = "screen", title = "Screen" },
        { name = "button", type = "button", title = "Button" },
        { name = "list", type = "list", title = "List", value = "a", default = "", rows = { { value = "a", title = "Ann", amount = 1 }, { value = "b", title = "Bob", amount = 2 } },
          amount = { title = "Times", min = 1, max = 5, slider = false } },
    },
    on_change = function(name, value) infinifusion.log("on_change " .. name .. " " .. tostring(value) .. " | " .. now()) end,
    on_open = function(name, pad, key, key_text) infinifusion.log(("on_open %s %s %s %s"):format(name, pad, key, key_text)) end,
    on_press = function(name, pad) infinifusion.log(("on_press %s %s"):format(name, pad)) end,
    on_adjust = function(name, row, amount) infinifusion.log(("on_adjust %s %s %s"):format(name, row, amount)) end,
}
infinifusion.log("at first: " .. now())
