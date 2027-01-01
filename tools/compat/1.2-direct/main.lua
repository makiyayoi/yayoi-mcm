-- The way of writing of 1.2, with menu.open. It calls the functions directly, without mcm.lua. Do not edit.
local menu, ID, settings = infinifusion.mod("makiyayoi.yayoi-mcm"), "compat.direct120", nil
menu.changed.on("post", function(call)
    local id, name, value = table.unpack(call.arguments)
    if id == ID and settings then settings[name] = value; infinifusion.log("change " .. name .. "=" .. tostring(value)) end
end)
menu.open_screen.on("post", function(call)
    local id, name, pad = table.unpack(call.arguments)
    if id == ID then infinifusion.log("open " .. name .. " " .. tostring(pad)); menu.show_value(ID, "list", "Chosen"); menu.open(ID, "list") end
end)
infinifusion.tick.on(function()
    if settings then return end
    settings = menu.register(ID, { title = "Compat", version = "1.0.0", items = {
        { name = "on", type = "toggle", title = "On", default = true, help = { en = "English", ja = "日本語" } },
        { name = "size", type = "number", title = "Size", unit = "%", default = 100, min = 50, max = 200, step = 5, enabled_by = "on" },
        { name = "color", type = "choice", title = "Color", default = "white", choices = { { value = "white", title = "White" }, { value = "gold", title = "Gold" } } },
        { name = "list", type = "screen", title = "List", value = "None" },
        { name = "more", type = "page", title = "More", preview = true, empty = "Nothing" },
        { name = "speed", type = "number", title = "Speed", page = "more", default = 1, min = 1, max = 5 },
        { name = "extra", type = "toggle", title = "Extra", default = true, disabled_by = "on" },
    } })
    infinifusion.log("first size=" .. tostring(settings.size))
end)
