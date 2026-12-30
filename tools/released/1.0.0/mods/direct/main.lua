-- Every type of item with every field of 1.0.0, without mcm.lua. Do not edit.
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
local ID, settings = "released.direct", nil
local HELP = { en = "English help", ja = "日本語の説明\n2行目", ko = "한국어", ["zh-Hans"] = "简体", ["zh-Hant"] = "繁體" }
local ROWS = { { value = "a", title = "Ann", group = "X", amount = 100 }, { value = "b", title = "Bob", group = "X", amount = 80 },
               { value = 3, title = { en = "Cid", ja = "シド" }, group = { en = "Y", ja = "ワイ" }, amount = 60 } }

local function values(now)
    local out = {}
    for name, value in pairs(now) do out[#out + 1] = name .. "=" .. tostring(value) end
    table.sort(out)
    return table.concat(out, " ")
end

local function register(more)
    local items = {
        { type = "header", title = "Heading" },
        { name = "named", type = "header", title = { en = "Named Heading", ja = "名前のある見出し" } },
        { name = "on", type = "toggle", title = "Main Switch", default = false, help = HELP },
        { name = "off", type = "toggle", title = "Second Switch", default = true, help = "Plain help", enabled_by = "on" },
        { name = "size", type = "number", title = "Size", default = 100, min = 50, max = 200, step = 5, unit = "%", enabled_by = "on" },
        { name = "plain", type = "number", title = "Plain Number", default = 3, min = 0, max = 10 },
        { name = "fine", type = "number", title = "Fine Number", default = 0.5, min = 0.25, max = 2, step = 0.05, unit = { en = " s", ja = " 秒" }, slider = true },
        { name = "count", type = "number", title = "Count", default = 1, min = 1, max = 5, slider = false },
        { name = "color", type = "choice", title = "Color", default = "white",
          choices = { { value = "white", title = "White" }, { value = "gold", title = { en = "Gold", ja = "金" } }, { value = 7, title = "Seven" } } },
        { name = "word", type = "choice", title = "Short Choice", default = "one", choices = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine" } },
        { name = "call", type = "key", title = "Call Key", default = "F7", enabled_by = "on" },
        { name = "free", type = "key", title = "Free Key", default = "" },
        { name = "screen", type = "screen", title = "Screen" },
        { name = "screen2", type = "screen", title = "Named Screen", value = "Look" },
        { name = "button", type = "button", title = "Button" },
        { name = "ask", type = "button", title = "Ask First", value = "Clear", confirm = true },
        { name = "ask2", type = "button", title = "Ask In Words", confirm = { en = "Really?", ja = "本当に?" } },
        { name = "list", type = "list", title = "Plain List", default = "", rows = { "one", "two", "three" } },
        { name = "list2", type = "list", title = "Full List", default = "a", rows = ROWS, none = "Nobody", start = "b", preview = false, group_title = "Race",
          reset_title = "Restore", note = "A note", amount = { title = "Height", unit = "%", min = 10, max = 500, step = 5, slider = true } },
        { name = "vacant", type = "list", title = "Vacant List", default = "", rows = {} },
        { name = "own_on", type = "toggle", title = "Own Switch", value = true, default = false },
        { name = "own_size", type = "number", title = "Own Number", value = 4, min = 1, max = 9 },
        { name = "own_color", type = "choice", title = "Own Choice", value = "b", choices = { "a", "b" } },
        { name = "own_key", type = "key", title = "Own Key", value = "F11", default = "" },
        { name = "own_list", type = "list", title = "Own List", value = "x", default = "", rows = { "x", "y" }, preview = true },
        { name = "more", type = "page", title = "More", help = "Opens a page", enabled_by = "on" },
        { name = "inner", type = "toggle", title = "Inner Switch", default = true, page = "more" },
        { name = "inner_size", type = "number", title = "Inner Number", default = 10, min = 0, max = 20, page = "more", enabled_by = "inner" },
        { name = "inner_key", type = "key", title = "Inner Key", default = "F12", page = "more" },
        { type = "header", title = "Inner Heading", page = "more" },
        { name = "narrow", type = "page", title = "Narrow Page", preview = true },
        { name = "narrow_size", type = "number", title = "Narrow Number", default = 100, min = 10, max = 500, step = 10, unit = "%", page = "narrow" },
        { name = "empty", type = "page", title = "Empty Page", empty = "Nothing here" },
        { name = "odd", type = "toggle", title = "Odd Fields", default = false, enabeld_by = "on" },
    }
    if more then items[#items + 1] = { name = "late", type = "number", title = "Late Number", default = 2, min = 1, max = 3 } end
    settings = menu.register(ID, { title = { en = "Direct Mod", ja = "直接のMOD" }, version = "3.2.1", author = "Some One", items = items })
    infinifusion.log("registered: " .. values(settings))
end

menu.pressed.on("post", function(call)
    local id, name = table.unpack(call.arguments)
    if id ~= ID then return end
    if name == "button" then menu.show_value(ID, "button", "Shown")
    elseif name == "ask" then menu.show_value(ID, "own_size", 7); menu.show_value(ID, "own_on", false); menu.show_value(ID, "own_list", "y")
    elseif name == "ask2" then register(true) end
end)
menu.open_screen.on("post", function(call)
    if call.arguments[1] == ID then menu.show_value(ID, "screen", "Seen"); menu.show_value(ID, "screen2", nil) end
end)
menu.adjusted.on("post", function(call)
    if call.arguments[1] == ID then menu.show_note(ID, "list2", "Another note") end
end)
menu.message.on("post", function(call)
    local channel, message = table.unpack(call.arguments, 1, 2)
    if channel == ID and message == "hello" then menu.send(ID, { answer = 1, list = { 1, "two", true } }) end
end)
infinifusion.tick.on(function()
    if settings then return end
    register(false)
    menu.send(ID, "hello")
end)
