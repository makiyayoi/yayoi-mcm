-- Every mistake that 1.0.0 refuses, and what it lets pass. Do not edit.
-- What 1.0.0 accepts must stay accepted. Lines that start with "text:" may change: the wording, and a later version may take more.
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
local function item(more)
    local out = { name = "x", type = "toggle", title = "X", default = true }
    for name, value in pairs(more) do if value == "NONE" then out[name] = nil else out[name] = value end end
    return { title = "T", items = { out } }
end
local function number(more)
    local out = { type = "number", default = 1, min = 0, max = 5 }
    for name, value in pairs(more) do out[name] = value end
    return item(out)
end
local function list(more, rows)
    local out = { type = "list", default = "", rows = rows or { "a" } }
    for name, value in pairs(more) do out[name] = value end
    return item(out)
end
local ON, PAGE = { name = "on", type = "toggle", title = "On", default = true }, { name = "p", type = "page", title = "P" }
local CASES = {
    { "no table", nil }, { "no title", {} }, { "empty title", { title = "" } }, { "title with a number", { title = { en = 1 } } },
    { "version is a number", { title = "T", version = 1 } }, { "author is blank", { title = "T", author = " " } }, { "items is a text", { title = "T", items = "x" } },
    { "no items", { title = "T" } }, { "item is a text", { title = "T", items = { "x" } } },
    { "no name", item { name = "NONE" } }, { "no type", item { type = "NONE" } }, { "unknown type", item { type = "slider" } }, { "item without title", item { title = "NONE" } },
    { "help is a number", item { help = 5 } }, { "same name twice", { title = "T", items = { ON, ON } } },
    { "toggle without default", item { default = "NONE" } }, { "toggle with a text", item { default = "yes" } }, { "own value of the wrong kind", item { value = 1 } },
    { "number without min", number { min = "NONE" } }, { "number with min over max", number { min = 9 } }, { "number out of range", number { default = 9 } }, { "step 0", number { step = 0 } },
    { "unit is a number", number { unit = 1 } }, { "slider is a text", number { slider = "no" } }, { "default between steps", number { default = 1.5 } },
    { "choice without choices", item { type = "choice", default = "a" } }, { "choice with none", item { type = "choice", default = "a", choices = {} } },
    { "choice without a title", item { type = "choice", default = "a", choices = { { value = "a" } } } }, { "choice not there", item { type = "choice", default = "b", choices = { "a" } } },
    { "unknown key", item { type = "key", default = "Mouse" } }, { "key F8", item { type = "key", default = "F8" } }, { "key F6", item { type = "key", default = "F6" } }, { "key R", item { type = "key", default = "R" } },
    { "screen value is a number", item { type = "screen", default = "NONE", value = 1 } }, { "button value is a number", item { type = "button", default = "NONE", value = 1 } },
    { "confirm is a number", item { type = "button", default = "NONE", confirm = 1 } },
    { "list without rows", item { type = "list", default = "" } }, { "row twice", list({}, { "a", "a" }) }, { "row without title", list({}, { { value = "a" } }) },
    { "row without amount", list { amount = { title = "A", min = 1, max = 2 } } }, { "amount without title", list { amount = { min = 1, max = 2 } } }, { "amount without min", list { amount = { title = "A" } } },
    { "group is a number", list({}, { { value = "a", title = "A", group = 1 } }) }, { "note is a number", list { note = 1 } }, { "list default not there", list { default = "z" } },
    { "enabled_by nothing", item { enabled_by = "y" } }, { "enabled_by itself", item { enabled_by = "x" } },
    { "enabled_by a number item", { title = "T", items = { { name = "n", type = "number", title = "N", default = 1, min = 0, max = 2 }, { name = "x", type = "toggle", title = "X", default = true, enabled_by = "n" } } } },
    { "enabled_by in a chain", { title = "T", items = { ON, { name = "b", type = "toggle", title = "B", default = true, enabled_by = "on" }, { name = "c", type = "toggle", title = "C", default = true, enabled_by = "b" } } } },
    { "enabled_by across pages", { title = "T", items = { ON, PAGE, { name = "c", type = "toggle", title = "C", default = true, enabled_by = "on", page = "p" } } } },
    { "enabled_by before its toggle", { title = "T", items = { { name = "c", type = "toggle", title = "C", default = true, enabled_by = "on" }, ON } } },
    { "unknown page", item { page = "q" } }, { "page in a page", { title = "T", items = { PAGE, { name = "q", type = "page", title = "Q", page = "p" } } } },
    { "empty is a number", item { type = "page", default = "NONE", empty = 1 } }, { "unknown fields", { title = "T", odd = 1, items = { { name = "x", type = "toggle", title = "X", default = true, odd = 1, min = 3 } } } },
}
local FINE = { ["no items"] = true, ["default between steps"] = true, ["key R"] = true, ["enabled_by before its toggle"] = true, ["unknown fields"] = true, ["note is removed"] = true }
local function try(what, fn, ...)
    local fine, message = pcall(fn, ...)
    if FINE[what] then infinifusion.log(what .. ": " .. (fine and "accepted" or "refused")); if fine then return end end
    infinifusion.log("text: " .. what .. ": " .. (fine and "accepted" or tostring(message)))
end
local done = false
infinifusion.tick.on(function()
    if done then return end
    done = true
    for i, case in ipairs(CASES) do try(case[1], menu.register, "case." .. i, case[2]) end
    try("no id", menu.register, nil, { title = "T" })
    try("the id of the menu", menu.register, "makiyayoi.yayoi-mcm", { title = "T" })
    menu.register("released.mistakes", { title = "Mistakes", items = { ON, { name = "n", type = "number", title = "Own", value = 1, min = 0, max = 5 }, { name = "s", type = "screen", title = "S" }, { name = "l", type = "list", title = "L", default = "", rows = { "a" } } } })
    try("again with a mistake", menu.register, "released.mistakes", { title = "Broken", items = { { type = "toggle" } } })
    try("value out of range", menu.show_value, "released.mistakes", "n", 9)
    try("value of a kept item", menu.show_value, "released.mistakes", "on", false)
    try("value of no item", menu.show_value, "released.mistakes", "zz", "a")
    try("value of no mod", menu.show_value, "nobody", "zz", "a")
    try("screen value is a number", menu.show_value, "released.mistakes", "s", 5)
    try("note of no list", menu.show_note, "released.mistakes", "on", "a")
    try("note is a number", menu.show_note, "released.mistakes", "l", 5)
    try("note is removed", menu.show_note, "released.mistakes", "l", nil)
    try("send without a channel", menu.send, "", 1)
    try("send without a message", menu.send, "a")
end)
