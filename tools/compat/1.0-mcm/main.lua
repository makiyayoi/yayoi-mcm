-- The way of writing of 1.0, with the mcm.lua of that time. Do not edit.
local mcm = require "mcm"
local settings
settings = mcm.register {
    id = "compat.helper100", title = "Compat", version = "1.0.0", author = "Someone",
    items = {
        { name = "on", type = "toggle", title = "On", default = true, help = { en = "English", ja = "日本語" } },
        { name = "size", type = "number", title = "Size", unit = "%", default = 100, min = 50, max = 200, step = 5, enabled_by = "on" },
        { name = "color", type = "choice", title = "Color", default = "white", choices = { { value = "white", title = "White" }, { value = "gold", title = "Gold" } } },
        { name = "list", type = "screen", title = "List", value = "None" },
        { name = "more", type = "page", title = "More", preview = true, empty = "Nothing" },
        { name = "speed", type = "number", title = "Speed", page = "more", default = 1, min = 1, max = 5, slider = false },
        { type = "header", title = "Buttons" },
        { name = "clear", type = "button", title = "Clear", confirm = true },
        { name = "call_key", type = "key", title = "Call Key", default = "F7" },
        { name = "demon", type = "list", title = "Demon", value = "b", default = "", none = "Nobody", start = "a", preview = true, group_title = "Race", reset_title = "Restore", note = "Note",
          rows = { { value = "a", title = "Ann", group = "X", amount = 100 }, { value = "b", title = "Bob", group = "Y", amount = 50 } }, amount = { title = "Size", unit = "%", min = 10, max = 500, step = 5, slider = true } },
        { name = "word", type = "list", title = "Word", default = "one", rows = { "one", "two" } },
    },
    on_change = function(name, value) infinifusion.log("change " .. name .. "=" .. tostring(value)) end,
    on_open = function(name, pad) infinifusion.log("open " .. name .. " " .. tostring(pad)); mcm.menu.show_value("compat.helper100", "list", "Chosen") end,
    on_adjust = function(name, row, amount) infinifusion.log("adjust " .. name .. " " .. row .. " " .. amount); mcm.menu.show_note("compat.helper100", "demon", "Noted") end,
    on_press = function(name, pad) infinifusion.log("press " .. name .. " " .. tostring(pad)) end,
}
infinifusion.log("first size=" .. tostring(settings.size))

-- Messages. Answers a greeting from inside the watcher.
mcm.menu.message.on("post", function(call)
    local channel, message = table.unpack(call.arguments, 1, 2)
    if channel ~= "compat.helper100" then return end
    infinifusion.log("got " .. tostring(message.event) .. " " .. tostring(message.number))
    if message.event == "hello" then mcm.menu.send(channel, { event = "answer", number = message.number + 1 }) end
end)
local greeted = false
infinifusion.tick.on(function()
    if greeted then return end
    greeted = true
    mcm.menu.send("compat.helper100", { event = "hello", number = 1 })
    mcm.menu.send("someone.else", { event = "not mine", number = 0 })
    infinifusion.log("no channel: " .. tostring(pcall(mcm.menu.send, "", 1)) .. ", no message: " .. tostring(pcall(mcm.menu.send, "a")))
end)
