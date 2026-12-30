-- What is new in 1.1.0, without mcm.lua: disabled_by, radial, needs, version and notify. Do not edit.
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
local ID, settings = "released.direct110", nil

local WRONG = {
    { "nothing in it", {} }, { "title is a number", { title = 5 } }, { "line without a title", { lines = { {} } } },
    { "unknown color", { lines = { { title = "a", color = "pink" } } } }, { "no time", { title = "a", seconds = 0 } },
}
menu.pressed.on("post", function(call)
    local id, name = table.unpack(call.arguments)
    if id ~= ID then return end
    if name == "tell" then
        menu.notify(ID, { title = { en = "Won", ja = "勝利" }, seconds = 3, name = "result", lines = {
            { title = "Pixie", value = "EXP +31" }, { title = "Macca", value = 63, color = "gold" }, "Just a text",
            { title = "b", value = 1.5, color = "blue" }, { title = "g", color = "green" }, { title = "r", color = "red" }, { title = "y", color = "gray" } } })
    elseif name == "again" then menu.notify(ID, { title = "Replaced", name = "result" })
    elseif name == "wrong" then
        for _, case in ipairs(WRONG) do
            local fine, why = pcall(menu.notify, ID, case[2])
            infinifusion.log("notify, " .. case[1] .. ": " .. (fine and "accepted" or "refused"))
            if not fine then infinifusion.log("text: " .. tostring(why)) end
        end
    end
end)
infinifusion.tick.on(function()
    if settings then return end
    infinifusion.log("version is a text: " .. tostring(type(menu.version()) == "string"))
    settings = menu.register(ID, { title = "Newer Mod", needs = "1.1.0", items = {
        { name = "enabled", type = "toggle", title = "Enabled", default = false },
        { name = "auto", type = "toggle", title = "Always", default = false, enabled_by = "enabled" },
        { name = "next", type = "toggle", title = "Sometimes", default = true, enabled_by = "enabled", disabled_by = "auto" },
        { name = "size", type = "number", title = "Size", default = 3, min = 1, max = 5, disabled_by = "auto" },
        { name = "form", type = "choice", title = "Formation", default = "fan", choices = { { value = "fan", title = "Fan" }, { value = "line", title = "Line" } }, radial = "Shape" },
        { name = "tell", type = "button", title = "Tell", radial = { en = "Tell Me", ja = "知らせる" } },
        { name = "again", type = "button", title = "Again" },
        { name = "wrong", type = "button", title = "Wrong", radial = false },
        { name = "ask", type = "button", title = "Ask", confirm = true },
        { name = "call", type = "key", title = "Call Key", default = "F7" },
        { name = "own", type = "screen", title = "Own Screen" },
        { name = "pick", type = "list", title = "Demon", default = "", rows = { "one", "two" } },
        { name = "more", type = "page", title = "More" },
        { name = "inner", type = "toggle", title = "Inner", default = false, page = "more" },
    } })
end)
