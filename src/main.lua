-- Yayoi MCM {VERSION}
-- Puts the settings of other mods on one screen. How other mods use it: docs/API.md.
local game = require "game"         -- stops the controls of the game and gives them back
local covers = require "covers"     -- hides the game's UI that overlaps and shows it again
local keymap = require "keys"       -- the keys that can be assigned
local screen = require "screen"     -- draws texts and boxes on the screen
local skin = require "skin"         -- the look of the game's own windows
local notices = require "notices"   -- the notices at the upper right of the field
local wheel = require "wheel"       -- the radial menu

local ME = "makiyayoi.yayoi-mcm"
local KEYS = {                      -- All but menu and pad_menu work only while the screen is open
    menu = { "F8" }, click = { "LeftMouseButton" },
    use = { "Enter", "Gamepad_FaceButton_Bottom" }, back = { "BackSpace" },
    escape = { "Escape" },                          -- closes the screen, or only an open list or question, or goes back from a page. Works when let go
    none = { "Gamepad_FaceButton_Bottom" },         -- only while waiting for a key: no key (escape on the keyboard)
    up = { "Up", "MouseScrollUp", "Gamepad_DPad_Up" }, down = { "Down", "MouseScrollDown", "Gamepad_DPad_Down" },
    left = { "Left", "Gamepad_DPad_Left" }, right = { "Right", "Gamepad_DPad_Right" },
    pad_menu = { "Gamepad_DPad_Right" },            -- held to open the radial menu, or this screen if nothing else is in it
    reset = { "R", "Gamepad_FaceButton_Left" },     -- puts the selected item back to its default
    previous = { "MouseScrollUp", "Gamepad_LeftShoulder" }, next = { "MouseScrollDown", "Gamepad_RightShoulder" },      -- another wheel, in the radial menu
    shoulders = { "Gamepad_LeftShoulder", "Gamepad_RightShoulder" },
    cross = { "Gamepad_DPad_Up", "Gamepad_DPad_Down", "Gamepad_DPad_Left", "Gamepad_DPad_Right" },
    smaller = { "F9", "Gamepad_LeftShoulder" }, bigger = { "F10", "Gamepad_RightShoulder" },      -- the number of a row in a long list (list)
    pad_back = { "Gamepad_FaceButton_Right" },      -- works when let go
}

-- Headings, values and key hints are English in every language. Only the descriptions of items (help) are translated.
local T = { title = "Yayoi MCM", on = "On", off = "Off", open = "Open", back = "Back", nothing = "No settings",
            run = "Run", pressed = "Pressed", done = "Done", sure = "Are you sure?", cancel = "Cancel", select = "Select", close = "Close",
            reset = "Reset All", old = "Needs Yayoi MCM %s (you have %s)", update = "Please update Yayoi MCM.", broken = "Registration Error", why = "This mod could not add its settings. Tell its author:\n",
            no_key = "None", asking = "Press a key...", shared = "  (shared)", anyway = "Use Anyway", the_game = "the game",
            taken = "%s is already used by: %s", also = "Also used by: %s",
            -- The key hints, one { key, action } per line. The third value shows the line only if the selected item can do it. No characters that the font of the English version lacks (arrows, circles, squares)
            mods = { { "Up / Down / Wheel", "Move" }, { "Enter / Right / Click", "Select" }, { "Esc / {menu}", "Close" } },
            items = { { "Up / Down / Wheel", "Move" }, { "Left / Right", "Change", "change" }, { "Enter / Click", "Toggle / Open" },
                      { "R", "Reset to Default", "reset" }, { "Backspace / Esc", "Back / Close", "main" }, { "Backspace / Esc", "Back", "page" } },
            pad_mods = { { "Up / Down", "Move" }, { "Right / {a}", "Select" }, { "{b}", "Close" } },
            pad_items = { { "Up / Down", "Move" }, { "Left / Right", "Change", "change" }, { "{a}", "Toggle / Open" },
                          { "{x}", "Reset to Default", "reset" }, { "{b}", "Back" } },
            drop = { { "Up / Down / Wheel", "Move" }, { "Enter / Click", "Select" }, { "Backspace / Esc", "Cancel" }, { "{menu}", "Close" } },
            pad_drop = { { "Up / Down", "Move" }, { "{a}", "Select" }, { "{b}", "Cancel" } },
            capture = { { "Any other key", "Use this key" }, { "Esc", "No key" }, { "Backspace / Click", "Cancel" } },
            needed = { { "Any other key", "Use this key" }, { "Backspace / Esc", "Cancel" } },     -- items that must have a key
            pad_needed = { { "Keyboard key", "Use this key" }, { "{b}", "Cancel" } },
            pad_capture = { { "Keyboard key", "Use this key" }, { "{a}", "No key" }, { "{b}", "Cancel" } },
            -- long list (list)
            list = { { "Up / Down / Wheel", "Move" }, { "Left / Right", "Change ", "group" }, { "Enter / Click", "Select" },
                     { "R", "Reset to Default", "reset" }, { "F9 / F10", "Smaller / Larger", "amount" }, { "Backspace / Esc", "Back" } },
            pad_list = { { "Up / Down", "Move" }, { "Left / Right", "Change ", "group" }, { "{a}", "Select" },
                         { "{x}", "Reset to Default", "reset" }, { "{lb} / {rb}", "Smaller / Larger", "amount" }, { "{b}", "Back" } },
            group = "Group", nobody = "None", vacant = "Empty",
            drag = " / Drag", requires = "Needs", now = "Current" }
-- The description of the "Reset All" row that this mod adds.
local RESET_HELP = { ja = "この MOD の設定を、ページの中も含めて、すべて初期値に戻す", en = "Puts every setting of this mod back to its default, those on its pages too",
                     ko = "이 MOD의 모든 설정을, 페이지 안의 것까지 기본값으로 되돌립니다",
                     ["zh-Hans"] = "将此 MOD 的所有设置 (包括子页面) 恢复为默认值", ["zh-Hant"] = "將此 MOD 的所有設定 (包括子頁面) 恢復為預設值" }
local language = "en"               -- the language of the game, used to choose the descriptions

local save = infinifusion.save
local mods, order = {}, {}          -- The registered mods { [id] = { id, title, items, all } } and their order. all has every item, also those in pages. broken has the reason if registering failed, old the version that it needs if this one is older
local values = {}                   -- only values that differ from the default { [id] = { [item name] = value } }
local queue = {}                    -- what to tell in the next frame, so that a mod is not called back while it registers

---------------------------------------------------------------- registering and values

-- Empty functions that only tell. Other mods watch them with infinifusion.mod("makiyayoi.yayoi-mcm").changed.on("post", ...).
infinifusion.offer("changed", function(id, name, value) end)
infinifusion.offer("open_screen", function(id, name, pad, key, key_text) end)      -- key is the key that opens this screen now, key_text how it is shown
infinifusion.offer("pressed", function(id, name, pad) end)          -- a button was chosen, or the key of a key item was pressed on the field
infinifusion.offer("adjusted", function(id, name, row, amount) end)       -- the number of a row changed in a long list (list)
-- The mod shown on the right, the selected item and the open page. Empty texts if there is none.
infinifusion.offer("viewing", function(id, name, page) end)

-- Passes a message on to every mod that watches "message". For mods that work together but do not need each other: infinifusion.mod only
-- takes mods named in needs, and all of them have this one there. What the messages mean is up to them. It is told in the next frame,
-- so that the receiver can answer from inside its watcher.
infinifusion.offer("message", function(channel, message) end)
infinifusion.offer("send", function(channel, message)
    if type(channel) ~= "string" or channel == "" then error("send takes a channel (a text, such as the id of the mod it is for), then a message", 0) end
    if message == nil then error("send takes a channel, then a message", 0) end
    queue[#queue + 1] = { "message", channel, message }
end)

local function is_text(value)
    if type(value) == "string" then return value ~= "" end
    if type(value) ~= "table" or next(value) == nil then return false end
    for code, text in pairs(value) do
        if type(code) ~= "string" or type(text) ~= "string" then return false end
    end
    return true
end

-- Chooses the text for the language from a text or { en = "...", ja = "..." }.
-- Shortens the code to look further (zh-Hans-CN, zh-Hans, zh), then takes en, then ja.
local function choose_text(value)
    if type(value) ~= "table" then return value and tostring(value) or "" end
    local code = language
    while code do
        if value[code] then return value[code] end
        code = code:match("^(.+)%-")
    end
    return value.en or value.ja or value[next(value)]
end

-- A text that is not UTF-8, for example from a file saved in another encoding, would keep the whole screen from being drawn.
local function clean(text)
    return utf8.len(text, 1, -1, true) and text or (text:gsub("[\128-\255]", "?"))
end

local function say(value) return clean(choose_text(value)) end

local function possible(item, value)
    if item.type == "toggle" then return type(value) == "boolean" end
    if item.type == "number" then return type(value) == "number" and value >= item.min and value <= item.max end
    if item.type == "choice" then
        for i, choice in ipairs(item.choices) do if choice.value == value then return i end end
    end
    if item.type == "list" then return value == "" or item.places[value] ~= nil end   -- an empty text means "nothing chosen"
    if item.needed then return keymap.known(value) and value ~= "R" end             -- the key that opens this screen. R is used inside it
    if item.type == "key" then return value == "" or keymap.known(value) end      -- an empty text means "no key"
    return false
end

-- The known field names. Others are noted in the log as typing mistakes (not an error).
local FIELDS = {
    all = "name type title help page enabled_by disabled_by radial", mod = "title version author items needs", header = "", toggle = "default value",
    number = "default value min max step unit slider", choice = "default value choices", screen = "value", key = "default value", button = "value confirm", page = "preview empty",
    list = "default value rows none start preview group_title reset_title amount note",
}
local PLAIN = { header = true, screen = true, button = true, page = true }      -- types without a value
local noted = {}                    -- typing mistakes already noted, so that registering again does not repeat them

local function check_fields(from, where, ...)
    local known = " " .. table.concat({ ... }, " ") .. " "
    local odd = {}
    for name in pairs(from) do if not known:find(" " .. tostring(name) .. " ", 1, true) then odd[#odd + 1] = tostring(name) end end
    table.sort(odd)
    for _, name in ipairs(odd) do
        local line = ("%s: unknown field \"%s\" is ignored. Known here:%s"):format(where, name, known:gsub("%s+", " "):gsub(" $", ""))
        if not noted[line] then noted[line] = true; infinifusion.log(line) end
    end
end

local READ
READ = {
    toggle = function() end,
    header = function() end,
    key = function() end,
    button = function(item, from, bad)
        if from.value ~= nil and not is_text(from.value) then bad("value must be a text") end
        if from.confirm ~= nil and type(from.confirm) ~= "boolean" and not is_text(from.confirm) then bad("confirm must be true or a text") end
        item.value, item.confirm = from.value, from.confirm == true and T.sure or from.confirm or nil
    end,
    page = function(item, from) item.preview, item.empty, item.items = from.preview == true, from.empty, {} end,
    screen = function(item, from, bad)
        if from.value ~= nil and not is_text(from.value) then bad("value must be a text") end
        item.value = from.value
    end,
    number = function(item, from, bad)
        item.min, item.max, item.step = from.min, from.max, from.step or 1
        if type(item.min) ~= "number" or type(item.max) ~= "number" or item.min >= item.max then bad("needs min and max") end
        if type(item.step) ~= "number" or item.step <= 0 then bad("step must be more than 0") end
        if from.unit ~= nil and not is_text(from.unit) then bad("unit must be a text") end
        if from.slider ~= nil and type(from.slider) ~= "boolean" then bad("slider must be true or false") end
        item.unit, item.digits, item.slider = from.unit, 0, from.slider ~= false
        while item.digits < 3 and math.abs(item.step * 10 ^ item.digits - math.floor(item.step * 10 ^ item.digits + 0.5)) > 1e-6 do
            item.digits = item.digits + 1
        end
    end,
    list = function(item, from, bad)
        for _, name in ipairs { "none", "group_title", "reset_title", "note" } do
            if from[name] ~= nil and from[name] ~= "" and not is_text(from[name]) then bad(name .. " must be a text") end
            item[name] = from[name]
        end
        if type(from.rows) ~= "table" then bad("needs a list of rows") end
        if from.amount ~= nil then
            if type(from.amount) ~= "table" or not is_text(from.amount.title) then bad("amount needs a title") end
            item.amount = { title = from.amount.title, type = "number" }
            READ.number(item.amount, from.amount, function(why) bad("amount: " .. why) end)
        end
        item.start, item.preview, item.rows, item.places = from.start, from.preview == true, {}, {}
        for i, row in ipairs(from.rows) do
            if type(row) ~= "table" then row = { value = row, title = tostring(row) } end
            if type(row.value) ~= "string" and type(row.value) ~= "number" or row.value == "" or not is_text(row.title) then bad("row " .. i .. " needs a value and a title") end
            if item.places[row.value] then bad("row " .. i .. ": this value is there twice") end
            if row.group ~= nil and not is_text(row.group) then bad("row " .. i .. ": group must be a text") end
            if item.amount and not possible(item.amount, row.amount) then bad("row " .. i .. ": amount is missing or not possible") end
            item.rows[i], item.places[row.value] = { value = row.value, title = row.title, group = row.group, amount = row.amount }, i
            item.grouped = item.grouped or row.group ~= nil
        end
    end,
    choice = function(item, from, bad)
        if type(from.choices) ~= "table" or #from.choices == 0 then bad("needs a list of choices") end
        item.choices = {}
        for i, choice in ipairs(from.choices) do
            if type(choice) ~= "table" then choice = { value = choice, title = tostring(choice) } end
            if type(choice.value) ~= "string" and type(choice.value) ~= "number" or not is_text(choice.title) then
                bad("choice " .. i .. " needs a value and a title")
            end
            item.choices[i] = { value = choice.value, title = choice.title }
        end
    end,
}

local function place_in(list, thing)
    for i, other in ipairs(list) do if other == thing then return i end end
end

-- A mistake is an error on the side of the mod that registers.
local function read(id, about)
    if type(id) ~= "string" or id == "" or type(about) ~= "table" then error("register takes the id of your mod, then a table", 0) end
    if not is_text(about.title) then error(id .. ": title must be a text, or texts by language", 0) end
    if about.version ~= nil and (type(about.version) ~= "string" or about.version == "") then error(id .. ": version must be a text", 0) end
    if about.author ~= nil and (type(about.author) ~= "string" or not about.author:find("%S")) then error(id .. ": author must be a text", 0) end
    local mod, names = { id = id, title = about.title, version = about.version, author = about.author, items = {}, all = {} }, {}
    if about.items ~= nil and type(about.items) ~= "table" then error(id .. ": items must be a list", 0) end
    check_fields(about, id, FIELDS.mod)
    for i, from in ipairs(about.items or {}) do
        local function bad(why) error(("%s: item %d (%s): %s"):format(id, i, type(from) == "table" and tostring(from.name or from.title) or "?", why), 0) end
        if type(from) ~= "table" then bad("must be a table") end
        if (from.name ~= nil or from.type ~= "header") and (type(from.name) ~= "string" or from.name == "") then bad("needs a name") end
        if from.name and names[from.name] then bad("this name is there twice") end
        if not READ[from.type] then bad("type must be toggle, number, choice, list, screen, button, key, header or page") end
        if not is_text(from.title) then bad("needs a title") end
        if from.help ~= nil and not is_text(from.help) then bad("help must be a text") end
        if from.radial ~= nil and type(from.radial) ~= "boolean" and not is_text(from.radial) then bad("radial must be a text, true or false") end
        check_fields(from, ("%s: item %d (%s)"):format(id, i, from.name or tostring(from.title)), FIELDS.all, FIELDS[from.type])
        if from.name then names[from.name] = true end
        local item = { name = from.name, type = from.type, title = from.title, help = from.help, default = from.default, radial = from.radial }
        READ[item.type](item, from, bad)
        item.plain = PLAIN[item.type]
        if item.type == "page" then
            if item.empty ~= nil and not is_text(item.empty) then bad("empty must be a text") end
            if from.page ~= nil then bad("a page cannot be in a page") end
        end
        if not item.plain and from.value ~= nil then      -- the other mod keeps the value, this one does not save it
            if not possible(item, from.value) then bad("value is not possible") end
            item.own, item.value = true, from.value
            if item.default == nil then item.default, item.no_default = from.value, true end      -- the default is not known, so there is nothing to go back to
        end
        if not item.plain and not possible(item, item.default) then bad("default is missing or not possible") end
        if item.type == "key" and from.default == "F8" and id ~= ME then bad("F8 opens this menu, choose another default") end
        item.enabled_by, item.disabled_by = from.enabled_by, from.disabled_by
        mod.all[i] = item
    end
    for i, item in ipairs(mod.all) do               -- an item with page goes into that page
        local name, into = about.items[i].page, mod
        if name ~= nil then
            into = nil
            for _, x in ipairs(mod.all) do if x.type == "page" and x.name == name then into = x end end
            if not into then error(("%s: item %d (%s): page must name a page of this mod"):format(id, i, item.name), 0) end
        end
        item.home = into
        table.insert(into.items, item)
    end
    for _, x in ipairs(mod.all) do                  -- A page ends with a row to go back with the mouse alone. For an empty page, its description is empty
        if x.type == "page" then
            x.items[#x.items + 1] = { name = "", type = "back", plain = true, title = T.back, help = #x.items == 0 and x.empty or nil }
        end
    end
    local count = 0
    for _, item in ipairs(mod.all) do if not item.plain and not item.no_default then count = count + 1 end end
    if count > 1 then mod.items[#mod.items + 1] = { name = "", type = "reset", plain = true, title = T.reset, help = RESET_HELP, confirm = T.sure } end
    for i, item in ipairs(mod.all) do               -- replaces the names with the on / off items themselves
        for _, field in ipairs { "enabled_by", "disabled_by" } do
            if item[field] ~= nil then
                local other
                for _, x in ipairs(item.home.items) do if x.name == item[field] and x.type == "toggle" and x ~= item then other = x end end
                if not other or about.items[place_in(mod.all, other)][field] ~= nil then
                    error(("%s: item %d (%s): %s must name a toggle of the same list that has no %s itself"):format(id, i, item.name, field, field), 0)
                end
                item[field] = other
            end
        end
    end
    return mod
end

local function value_of(id, item)
    if item.own then return item.value end
    local own = values[id] and values[id][item.name]
    if own ~= nil and possible(item, own) then return own end
    return item.default
end

-- Not selectable while the item in enabled_by is off, or the one in disabled_by is on, and never if it is fixed (only in this mod). The value stays.
local function shut(id, item) return item.disabled_by and value_of(id, item.disabled_by) end
local function usable(id, item) return not item.fixed and (not item.enabled_by or value_of(id, item.enabled_by)) and not shut(id, item) end

-- The value to show. A toggle that another one shuts has no effect, so it looks off.
local function seen_value(id, item) return not (item.type == "toggle" and shut(id, item)) and value_of(id, item) end

-- Whether the key of a key item works. Not while its whole page is not selectable.
local function active(id, item) return usable(id, item) and (item.home.type ~= "page" or usable(id, item.home)) end

-- Other items and controls of the game that use this key, or nil.
local function users(key, item)
    if key == "" then return nil end
    local out = {}
    for _, id in ipairs(order) do
        for _, x in ipairs(mods[id].all) do
            if x.type == "key" and x ~= item and value_of(id, x) == key then out[#out + 1] = say(mods[id].title) .. " - " .. say(x.title) end
        end
    end
    local game_use = keymap.by_game(key)
    if game_use then out[#out + 1] = T.the_game .. " (" .. game_use .. ")" end
    return out[1] and table.concat(out, ", ")
end

local function can_reset(item) return not item.plain and not item.no_default end

-- A heading is never selectable.
local function selectable(id, item) return item.type ~= "header" and usable(id, item) end

local function tell_all(id)
    for _, item in ipairs(mods[id].all) do
        if not item.plain and not item.own and not item.quiet then queue[#queue + 1] = { "changed", id, item.name, value_of(id, item) } end
    end
end

local dirty = false                 -- something was registered while the screen is open

local function add(id, about)
    local mod = read(id, about)
    if not mods[id] then
        table.insert(order, order[#order] == ME and #order or #order + 1, id)     -- this mod itself is always last
    end
    mods[id], dirty = mod, true
    tell_all(id)
    local now = {}
    for _, item in ipairs(mod.all) do if not item.plain then now[item.name] = value_of(id, item) end end
    return now
end

-- The version of this menu. 1.0.0 does not have this function.
local VERSION = "{VERSION}"
infinifusion.offer("version", function() return VERSION end)

-- Whether the version a comes before b. Numbers with dots, as in mod.json: 1.10 is newer than 1.9, and 1.2 is 1.2.0.
local function older(a, b)
    local left, right = a:gmatch("%d+"), b:gmatch("%d+")
    while true do
        local x, y = left(), right()
        if not x and not y then return false end
        x, y = tonumber(x or 0), tonumber(y or 0)
        if x ~= y then return x < y end
    end
end

infinifusion.offer("register", function(id, about)
    if id == ME then error("this id is the menu's own", 0) end
    local needs, old = type(about) == "table" and about.needs or nil, nil
    local ok, now = pcall(function()
        if needs ~= nil then        -- before anything else, because a newer menu may know items that are a mistake here
            if type(needs) ~= "string" or not (needs .. "."):find("^[%d.]+$") or not needs:find("^%d") then error(tostring(id) .. ": needs must be a version, such as \"1.1.0\"", 0) end
            if older(VERSION, needs) then old = needs; error(("%s: it needs Yayoi MCM %s or newer, but this one is %s"):format(tostring(id), needs, VERSION), 0) end
        end
        return add(id, about)
    end)
    if not ok then                  -- show it in the list too. An earlier registration stays in use
        if type(id) == "string" and id ~= "" then
            if not mods[id] then
                mods[id] = { id = id, title = type(about) == "table" and is_text(about.title) and about.title or id, items = {}, all = {} }
                table.insert(order, #order, id)
            end
            mods[id].broken, mods[id].old, dirty = tostring(now), old, true
        end
        error(now, 0)
    end
    infinifusion.log("registered " .. id .. ", " .. #mods[id].all .. " items")
    return now
end)

local capture                       -- the item (key) that waits for a key, or nil
local flash                         -- a text shown in the value column for a moment after choosing { item =, text =, left = seconds left }

-- Changes the value of an item whose mod keeps it, or the text of a screen or button. Without a text it is "Open" / "Run" again.
infinifusion.offer("show_value", function(id, name, text)
    for _, x in ipairs(mods[id] and mods[id].all or {}) do
        if x.name == name and x.own then
            if not possible(x, text) then error(id .. ": this value is not possible for " .. name, 0) end
            if x.value ~= text then x.value, dirty = text, true end
            return
        end
    end
    local item
    for _, x in ipairs(mods[id] and mods[id].all or {}) do if x.name == name and (x.type == "screen" or x.type == "button") then item = x end end
    if not item then error(tostring(id) .. ": no screen or button item " .. tostring(name), 0) end
    if text ~= nil and not is_text(text) then error(id .. ": the value must be a text", 0) end
    item.value, dirty = text, true
    if flash and flash.item == item then flash = nil end
end)

-- Changes the line at the bottom of a long list. An empty text or nil removes it.
infinifusion.offer("show_note", function(id, name, text)
    if text ~= nil and text ~= "" and not is_text(text) then error(tostring(id) .. ": the note must be a text", 0) end
    for _, x in ipairs(mods[id] and mods[id].all or {}) do
        if x.name == name and x.type == "list" then
            if x.note ~= text then x.note, dirty = text, true end
            return
        end
    end
    error(tostring(id) .. ": no list item " .. tostring(name), 0)
end)

local NOTIFY = { name = "notices", type = "toggle", default = true, title = "Notifications",
                 help = { ja = "MOD からのお知らせを、フィールドの右上に出す\nOFF にすると、どの MOD のお知らせも出ない", en = "Shows messages from mods at the upper right of the field\nOff: no mod shows any",
                          ko = "MOD의 알림을 필드 오른쪽 위에 표시합니다\n끄면 어떤 MOD의 알림도 나오지 않습니다",
                          ["zh-Hans"] = "在地图右上方显示来自 MOD 的通知\n关闭后，所有 MOD 的通知都不显示", ["zh-Hant"] = "在地圖右上方顯示來自 MOD 的通知\n關閉後，所有 MOD 的通知都不顯示" } }
local LONG = { name = "long_press", type = "number", default = 0.5, min = 0.3, max = 1.5, step = 0.1,
               title = "Hold Time", unit = " s",
               help = { ja = "十字キー右を何秒押し続けると、この画面が開くか", en = "How long to hold D-pad Right to open this screen",
                        ko = "십자 키 오른쪽을 몇 초 동안 누르면 이 화면이 열리는지 정합니다",
                        ["zh-Hans"] = "按住十字键右多少秒后打开此画面", ["zh-Hant"] = "按住十字鍵右多少秒後開啟此畫面" } }
-- The radial menu: a page with its key and nine wheels of eight places. The first place is always this screen itself, so that a gamepad can get back
-- to the settings. What can be put into the others is found out when it is needed (offer_places).
local WHEELS = 9
local PLACES = { "Up", "Up Right", "Right", "Down Right", "Down", "Down Left", "Left", "Up Left" }
local MENU, NOTHING = "menu", "none"        -- in a place: this screen itself (only the first one), or nothing. Others are "id of the mod/name of the item"
local RADIAL = {
    { name = "radial", type = "page", title = "Radial Menu",
      help = { ja = "十字キー右の長押しで開く円いメニューに、よく使う操作を置く\n何も足さなければ、長押しでこの画面が開く", en = "Put what you use often into a round menu, opened by holding D-pad Right\nWith nothing added, holding it opens this screen",
               ko = "십자 키 오른쪽을 길게 눌러 여는 원형 메뉴에 자주 쓰는 조작을 넣습니다\n아무것도 넣지 않으면 길게 눌렀을 때 이 화면이 열립니다",
               ["zh-Hans"] = "将常用操作放入圆形菜单，长按十字键右打开\n若未添加任何操作，长按则打开此画面", ["zh-Hant"] = "將常用操作放入圓形選單，長按十字鍵右開啟\n若未加入任何操作，長按則開啟此畫面" } },
    { name = "radial_key", type = "key", default = "", title = "Keyboard Key", page = "radial",
      help = { ja = "キーボードで円いメニューを開くキー\nマウスの向きで選び、クリックで決定する", en = "The key that opens the round menu on a keyboard\nPoint with the mouse and click",
               ko = "키보드로 원형 메뉴를 여는 키\n마우스 방향으로 고르고 클릭으로 결정합니다", ["zh-Hans"] = "用键盘打开圆形菜单的按键\n用鼠标方向选择，点击确定", ["zh-Hant"] = "用鍵盤開啟圓形選單的按鍵\n用滑鼠方向選擇，點擊確定" } } }
RADIAL[#RADIAL + 1] = { name = "radial_wheel", type = "number", title = "Wheel", page = "radial", value = 1, default = 1, min = 1, max = WHEELS, unit = " / " .. WHEELS, slider = false,
    help = { ja = "下の8つの向きが、どの輪のものか\n輪を開いている間は、LB / RB (L1 / R1) かマウスのホイールで切り替える", en = "Which wheel the eight places below belong to\nWhile it is open, LB / RB (L1 / R1) or the mouse wheel changes it",
             ko = "아래 8개 방향이 어느 원형 메뉴의 것인지 정합니다\n열려 있는 동안 LB / RB (L1 / R1)나 마우스 휠로 바꿉니다",
             ["zh-Hans"] = "下面8个方向属于第几个圆形菜单\n打开时可用 LB / RB (L1 / R1) 或鼠标滚轮切换", ["zh-Hant"] = "下面8個方向屬於第幾個圓形選單\n開啟時可用 LB / RB (L1 / R1) 或滑鼠滾輪切換" } }
RADIAL[#RADIAL + 1] = { name = "radial_1", type = "screen", title = PLACES[1], page = "radial", value = T.title .. " (Fixed)" }
for number = 1, WHEELS do
    for i = number == 1 and 2 or 1, #PLACES do
        RADIAL[#RADIAL + 1] = { name = number == 1 and "radial_" .. i or ("radial_%d_%d"):format(number, i), type = "list", title = PLACES[i], page = "radial",
            default = NOTHING, group_title = "Mod", rows = { { value = NOTHING, title = "Empty" } },
            help = { ja = "この向きに置く操作\n1つ目の輪の真上は、いつも Yayoi MCM", en = "What is in this direction\nThe top of the first wheel is always Yayoi MCM",
                     ko = "이 방향에 넣을 조작\n첫 번째 원형 메뉴의 맨 위는 항상 Yayoi MCM입니다",
                     ["zh-Hans"] = "放在此方向的操作\n第一个圆形菜单的正上方始终是 Yayoi MCM", ["zh-Hant"] = "放在此方向的操作\n第一個圓形選單的正上方始終是 Yayoi MCM" } }
    end
end
add(ME, { title = "MCM Settings", version = "{VERSION}", author = "makiyayoi", items = {
    { name = "open_key", type = "key", default = "F8", title = "Open Key",
      help = { ja = "この画面を開くキー。開いている間に押すと閉じる\nセーブデータごとに覚える", en = "The key that opens this screen, and closes it again\nEach save remembers its own",
               ko = "이 화면을 여는 키. 열려 있을 때 누르면 닫힙니다\n세이브 데이터마다 따로 기억합니다",
               ["zh-Hans"] = "打开此画面的按键，打开时再按则关闭\n每个存档分别记录", ["zh-Hant"] = "開啟此畫面的按鍵，開啟時再按則關閉\n每個存檔分別記錄" } },
    LONG, NOTIFY, table.unpack(RADIAL) } })
local OPEN = mods[ME].all[1]
OPEN.needed = true                  -- without a key the keyboard could not open the screen any more
local WHEEL_KEY, WHEEL, FIXED       -- items of the radial menu: its key, which wheel the page shows, and the place that is always this screen
local SPOTS, WHEEL_PAGE = {}, nil   -- the items that say what is in the other places: { { item =, wheel =, place = }, ... }, and their page
for _, item in ipairs(mods[ME].all) do
    local name = item.name or ""
    local number, place = name:match("^radial_(%d)_(%d)$")
    if not number then number, place = "1", name:match("^radial_(%d)$") end
    if name == "radial" then WHEEL_PAGE = item elseif name == "radial_key" then WHEEL_KEY = item elseif name == "radial_wheel" then WHEEL = item
    elseif name == "radial_1" then item.fixed, FIXED = true, item
    elseif place then item.quiet = true; SPOTS[#SPOTS + 1] = { item = item, wheel = tonumber(number), place = tonumber(place) } end
end
local WHEEL_BACK = WHEEL_PAGE.items[#WHEEL_PAGE.items]

-- Has the page show the places of one wheel only.
local function show_places(number)
    local items = { WHEEL_KEY, WHEEL }
    if number == 1 then items[3] = FIXED end
    for _, spot in ipairs(SPOTS) do if spot.wheel == number then items[#items + 1] = spot.item end end
    items[#items + 1] = WHEEL_BACK
    WHEEL_PAGE.items, WHEEL.value = items, number
end
show_places(1)

local function try(what, ...)
    local ok, message = pcall(...)
    if not ok then infinifusion.log(what .. ": " .. tostring(message)) end
    return ok
end

local function set_value(id, item, value)
    if value == value_of(id, item) then return end
    if item.own then
        item.value = value
        if item == WHEEL then show_places(value) end
        queue[#queue + 1] = { "changed", id, item.name, value }
        return
    end
    values[id] = values[id] or {}
    if value == item.default then values[id][item.name] = nil else values[id][item.name] = value end
    if next(values[id]) == nil then values[id] = nil end
    try("save", save.set, "values", next(values) and values or nil)
    queue[#queue + 1] = { "changed", id, item.name, value }
end

local function reset(id, item)
    if can_reset(item) then set_value(id, item, item.default) end
end

-- Also removes values of items that are not registered now (such as the size of a demon outside the party).
local function reset_all(id)
    for _, item in ipairs(mods[id].all) do reset(id, item) end
    if values[id] then
        values[id] = nil
        try("save", save.set, "values", next(values) and values or nil)
    end
end

-- The number after count steps from min, kept in the range and without rounding errors.
local function number_at(rule, count)
    local new = math.max(rule.min, math.min(rule.max, rule.min + count * rule.step))
    return rule.digits == 0 and math.type(rule.min) == "integer" and math.floor(new + 0.5)
        or tonumber(("%." .. math.max(rule.digits, 3) .. "f"):format(new))
end

-- A number moved by some steps (less than 0 is down). From a value between steps, the first step goes to the next one in that direction.
local function stepped(rule, now, step)
    local count = (now - rule.min) / rule.step
    return number_at(rule, (step > 0 and math.floor(count + 1e-6) or math.ceil(count - 1e-6)) + step)
end

-- The number at a place on a slider, from 0 (min) to 1 (max). max can be reached even if it is not on a step.
local function number_on(rule, part)
    local wanted = rule.min + math.max(0, math.min(1, part)) * (rule.max - rule.min)
    local new = number_at(rule, math.floor((wanted - rule.min) / rule.step + 0.5))
    return rule.max - wanted < math.abs(new - wanted) and rule.max or new
end

-- Moves the value by one with Left / Right.
local function change(id, item, step)
    local now = value_of(id, item)
    if item.type == "toggle" then set_value(id, item, not now)
    elseif item.type == "number" then set_value(id, item, stepped(item, now, step))
    elseif item.type == "choice" then
        set_value(id, item, item.choices[(possible(item, now) - 1 + step) % #item.choices + 1].value)
    end
end

local function number_text(rule, value) return ("%." .. rule.digits .. "f"):format(value) .. say(rule.unit) end

-- A value between two marks. In the game's own look it stands alone, or between two arrows that are drawn.
local function between(left, text, right) return skin.on and text or left .. text .. right end

local function shown_value(id, item)
    if flash and flash.item == item then return flash.text end
    if item.type == "back" or item.type == "reset" or item.type == "header" then return "" end
    if item.plain then return item.value and say(item.value) or item.type == "button" and T.run or T.open end
    if capture == item then return T.asking end
    local now = seen_value(id, item)
    if item.type == "key" then return between("[ ", now == "" and T.no_key or keymap.show(now), " ]") .. (users(now, item) and T.shared or "") end
    if item.type == "toggle" then return now and T.on or T.off end
    if item.type == "list" and id == ME then        -- a place of the radial menu: with the name of the mod, as several have an "Enabled"
        local row = item.rows[item.places[now]]
        return (row.group and row.group .. " - " or "") .. say(row.title)
    end
    if item.type == "list" then return say(now ~= "" and item.rows[item.places[now]].title or item.none or T.nobody) end
    if item.type == "choice" then return between("[ ", say(item.choices[possible(item, now)].title), " ]") end
    return item.bar and number_text(item, now) or between("<  ", number_text(item, now), "  >")
end

---------------------------------------------------------------- what is in the radial menu

local IN_WHEEL = { toggle = true, choice = true, button = true, key = true, list = true, screen = true, page = true }

-- The text of an item there. "Enabled" says nothing without its mod, so that gets the name of the mod.
local function wheel_title(id, item)
    if type(item.radial) ~= "boolean" and item.radial ~= nil then return say(item.radial) end
    local title = say(item.title)
    return title == "Enabled" and say(mods[id].title) or title
end

-- Fills the lists of the places with the items of all mods that are here now.
local function offer_places()
    local rows = { { value = NOTHING, title = "Empty" } }
    for _, id in ipairs(order) do
        for _, item in ipairs(id ~= ME and mods[id].all or {}) do
            if IN_WHEEL[item.type] and item.radial ~= false then
                rows[#rows + 1] = { value = id .. "/" .. item.name, title = type(item.radial) ~= "boolean" and item.radial or item.title, group = say(mods[id].title) }
            end
        end
    end
    local places = {}
    for i, row in ipairs(rows) do places[row.value] = i end
    for _, spot in ipairs(SPOTS) do spot.item.rows, spot.item.places, spot.item.grouped = rows, places, true end
end

-- What is in the wheels now, without the empty ones: { { [1..8] = MENU or { id =, item = } or nil }, ... }, and whether there is more than this screen itself.
local function wheel_entries()
    local all, more = { { MENU } }, false
    for _, spot in ipairs(SPOTS) do
        local value = value_of(ME, spot.item)
        if value ~= NOTHING then
            for _, id in ipairs(order) do
                for _, item in ipairs(mods[id].all) do
                    if item.name and id .. "/" .. item.name == value then
                        all[spot.wheel] = all[spot.wheel] or {}
                        all[spot.wheel][spot.place], more = { id = id, item = item }, true
                    end
                end
            end
        end
    end
    local out = {}
    for number = 1, WHEELS do out[#out + 1] = all[number] end
    return out, more
end

---------------------------------------------------------------- the screen

-- 70% of the width and height of the screen (1344 x 756), in the middle. Positions count from the middle of the screen.
local TOP, HEIGHT = -378, 756
local LIST = { left = -672, width = 380, first = -314, step = 27, rows = 25 }
local PANEL = { first = -314, step = 31, rows = 15 }     -- arrange sets the left edge and the width
local HELP = { first = 166, step = 23, line = 219, keys = 230, action = 230 }    -- heights of the description, the line and the key hints, and where the column of actions starts
-- The shape of a long list (list). amount and note are the heights of the number of the row and of the note.
local ROWS = { first = -314, step = 27, rows = 17, amount = 158, note = 181, line = 211, keys = 222 }
-- The list of choices. left follows the value column. With more than rows, one row less and "number / total" below.
local DROP = { width = 424, step = 27, rows = 7, edge = 6, now = 97 }
-- A slider in the value column: the number, "<", the bar, ">". arrow is the room for "<" and ">", knob the size of the knob.
-- Where the arrows and the bar start, and how long the bar is, depends on the shape (arrange).
local SLIDER = { arrow = 18, knob = 8, tall = 18, middle = 13 }
local MARGIN, TEXT_SIZE = 24, 13
local WHITE, GOLD, GRAY, DIM, KEY, LINE             -- the colors, and the size of the texts in the rows (arrange)
local SIZE = TEXT_SIZE
-- In the game's own look everything keeps the distance GAP from the line around the window, and from the line between the two sides. Plates,
-- headings, descriptions and key hints start at the same place, the texts on a plate INDENT further in. ARROWS: where a value with arrows starts.
local GAP, INDENT, ARROWS = 24, 12, 24
-- There are scroll bars there too, at the right of both sides. They only show if there is more to see, but their room is always kept,
-- so that the rows are equally wide on every page: how wide, the room before them, and how far beside them a click still counts.
local bars = { width = 6, gap = 10, beside = 6, shortest = 30,
               view = {} }          -- where one was moved to { mods =, items =, list = { first = the first row, index = the selected one, key = of what, rows =, count = } }.
                                    -- Without it the selected row is in the middle
-- Heights that are not the same in both looks. In the game's own one there is more room around the title, and a gap instead of the line above
-- the key hints. first is the top of the first plate there.
local HEIGHTS = {
    [false] = { title = 20, list = LIST.first, list_rows = LIST.rows, panel = PANEL.first, step = PANEL.step, help = HELP.first, keys = HELP.keys,
                rows = ROWS.first, row_step = ROWS.step, amount = ROWS.amount, note = ROWS.note, row_keys = ROWS.keys },
    [true] = { title = 28, list = -290, list_rows = 23, panel = -290, step = 30, help = 175, keys = 234,
               rows = -290, row_step = 26, amount = 161, note = 182, row_keys = 211 },
}
local ROOM, LETTERS = 17, 15        -- there, the room above a heading, and how high its letters are

local open = false
local round                         -- the open radial menu { wheel = the number of the wheel, not counting empty ones, rest = seconds until something can be chosen after changing it, at = the chosen place or nil, mouse = { x, y }, after = function for when the buttons are let go }, or nil
local chosen                        -- the selected mod
local pane = "mods"                 -- what is being controlled: the list on the left "mods", or the settings on the right "items"
local page                          -- the item of the open page, or nil
local at = 1                        -- the selected item
local list                          -- the open long list { item = the item, at = number of the selected row }, or nil
local spots = {}                    -- the row last looked at in each long list { ["id of the mod/name of the item"] = value of the row }. Forgotten when loading
local drop                          -- the open list of choices or question, or nil
                                    -- { item = the item, choices = the choices, at = selected number, ask = the question, pick = function that gets the number }
local drag                          -- what the mouse button holds { rail = "mods", "items" or "list", grip = distance from the top of the thumb, to = the first row, wait = seconds until the next step }, or { name = the item, row = value of the row in a long list, grip = distance from the knob, or step = -1 or 1 on an arrow }, or nil
local pad = false                   -- whether a gamepad was used last
local narrow = false                -- whether it is the narrow shape at the left edge

-- The shape of the settings on the right. value is where the value column starts, title and the others are how wide a text may be.
-- While a preview page is open, the list goes away and the panel moves to the left edge, so that the field can be seen.
local function arrange()
    local sheet = list and list.item or page
    narrow = sheet ~= nil and sheet.preview == true
    local shape = narrow and { width = 680, value = 420, title = 44, text = 27, name = 60, help = 72, bar = 96, bar_width = 116 }
        or { left = -284, width = 956, value = 520, title = 55, text = 45, name = 90, help = 104, bar = 138, bar_width = 250 }
    if narrow then shape.left = 20 - screen.half_width() end
    if skin.on then                 -- there is a little less room between the margins
        if narrow then shape.value, shape.bar_width = 398, 101 else shape.bar_width = 212 end
    end
    for key, value in pairs(shape) do PANEL[key] = value end
    local line = 10                 -- from the edge of the window to the inside of the line around it
    PANEL.plate = narrow and PANEL.left + line + GAP or PANEL.left - 4 + GAP
    PANEL.plates = PANEL.left + PANEL.width - line - GAP - PANEL.plate - bars.gap - bars.width
    LIST.plate = LIST.left + line + GAP
    LIST.plates = PANEL.left - 4 - GAP - LIST.plate - bars.gap - bars.width
    DROP.width, DROP.edge = 424, skin.on and 4 or 6
    if skin.on then DROP.width = PANEL.plate + PANEL.plates - (PANEL.left + PANEL.value - 10) end     -- exactly below the value
    DROP.left = (skin.on and PANEL.plate + PANEL.plates or PANEL.left + PANEL.width - MARGIN) - DROP.width
    if skin.on and drop and not drop.ask then       -- or wider, to the left, if a choice needs more room. The room for "Current" is always kept
        local most = 0
        for _, choice in ipairs(drop.choices) do most = math.max(most, skin.width(screen.cut(say(choice.title), 34), TEXT_SIZE)) end
        local wide = math.max(DROP.width, math.min(PANEL.plates, math.ceil(most) + 12 + DROP.now))
        DROP.left, DROP.width = DROP.left + DROP.width - wide, wide
    end
    local from = skin.on and skin or screen
    WHITE, GOLD, DIM, GRAY, KEY, LINE = from.WHITE, from.GOLD, from.DIM, screen.GRAY, skin.on and skin.BRASS or screen.KEY, skin.on and skin.DIM or screen.LINE
    local at_y = HEIGHTS[skin.on]
    PANEL.head, PANEL.first, PANEL.step, LIST.first, LIST.rows = at_y.title, at_y.panel, at_y.step, at_y.list, at_y.list_rows
    HELP.first, HELP.keys, ROWS.first, ROWS.amount, ROWS.note = at_y.help, at_y.keys, at_y.rows, at_y.amount, at_y.note
    ROWS.step, ROWS.keys = at_y.row_step, at_y.row_keys
    SIZE = skin.on and not narrow and 14 or TEXT_SIZE
    SLIDER.left, SLIDER.width = PANEL.left + PANEL.value + PANEL.bar, PANEL.bar_width
end

-- Whether a number is shown as a slider. Not if its mod does not want that, or if the number would not fit before the bar.
local function slides(rule)
    if not rule.slider then return false end
    local room = PANEL.bar - SLIDER.arrow
    return screen.width(number_text(rule, rule.min), TEXT_SIZE) <= room and screen.width(number_text(rule, rule.max), TEXT_SIZE) <= room
end

-- What a mouse at x is on: "bar", or the step of an arrow (-1 or 1), or nil.
local function slider_part(x)
    local from, to = SLIDER.left - SLIDER.arrow // 2, SLIDER.left + SLIDER.width + SLIDER.arrow // 2
    if x >= from and x <= to then return "bar" end
    if x >= from - SLIDER.arrow and x < from then return -1 end
    if x > to and x <= to + SLIDER.arrow then return 1 end
end

-- Whether a value stands between two arrows that are drawn.
local function has_arrows(item)
    return skin.on and not (flash and flash.item == item) and (item.type == "choice" or item.type == "number" and not item.bar)
end

local function part_of(rule, value) return (value - rule.min) / (rule.max - rule.min) end

local function place(id) return place_in(order, id) end

-- The items shown on the right now.
local function shown() return (page or mods[chosen]).items end

local function leave_page()
    local old = page
    page, drop = nil, nil
    at = 1
    for i, item in ipairs(mods[chosen] and mods[chosen].items or {}) do if item.name == old.name then at = i end end
end

local function open_list(item)
    if #item.rows == 0 then flash = { item = item, text = T.vacant, left = 1 }; return end
    local spot = item.places[spots[chosen .. "/" .. item.name]]
    list = { item = item, at = spot or item.start ~= nil and item.places[item.start] or item.places[value_of(chosen, item)] or 1 }
end

-- The number of the first row to show, so that the selected row can be seen.
local function top(index, count, rows) return math.max(1, math.min(index - rows // 2, count - rows + 1)) end

-- What a scroll bar belongs to, so that it does not stay moved for something else.
function bars.key_of(which)
    return which == "mods" and "" or chosen .. "/" .. (which == "list" and list.item.name or pane .. "/" .. (page and page.name or ""))
end

-- The same as top, but where the scroll bar was moved to, until another row is selected.
function bars.first_of(which, index, count, rows)
    local now = bars.view[which]
    if now and now.index == index and now.count == count and now.rows == rows and now.key == bars.key_of(which) then return now.first end
    bars.view[which] = nil
    return top(index, count, rows)
end

-- Another row was selected with a click: it is in sight, so nothing moves.
function bars.keep(which, index)
    if bars.view[which] then bars.view[which].index, bars.view[which].key = index, bars.key_of(which) end
end

-- Makes sure that something that exists is selected, even if the registrations changed.
local function settle()
    if not mods[chosen] then chosen, pane, at, page = order[1], "mods", 1, nil end
    if page then                    -- registered again: use the page of the same name
        local now
        for _, x in ipairs(mods[chosen].items) do if x.type == "page" and x.name == page.name and usable(chosen, x) then now = x end end
        if now then page = now else leave_page() end
    end
    local items = shown()
    if list then                    -- registered again: use the same row of the list of the same name
        local row = list.item.rows[list.at].value
        local now
        for i, x in ipairs(items) do if x.type == "list" and x.name == list.item.name and #x.rows > 0 and usable(chosen, x) then now, at = x, i end end
        list = now and pane == "items" and { item = now, at = now.places[row] or math.min(list.at, #now.rows) } or nil
        if list then spots[chosen .. "/" .. now.name] = now.rows[list.at].value end
    end
    local any = false
    for _, x in ipairs(items) do any = any or selectable(chosen, x) end
    if not any then pane = "mods" end
    at = math.max(1, math.min(at, #items))
    local item = items[at]
    if any and item.type ~= "header" and not usable(chosen, item) then at = place_in(items, shut(chosen, item) and item.disabled_by or item.enabled_by) or at end
    while any and not selectable(chosen, items[at]) do at = at % #items + 1 end
    if drop and (pane ~= "items" or drop.item ~= items[at]) then drop = nil end
    if capture and (pane ~= "items" or capture ~= items[at]) then capture = nil end
end

-- How high the plate of a row is. The rest is the gap to the next one.
local function plate(step) return step - 2 end

-- How much a heading takes in the game's own look: room above it, unless it is the first row, and half as much below.
local function heading(row) return (row > 1 and ROOM or 0) + LETTERS + ROOM // 2 end

-- How many rows of items are shown at once. Every row is as high as on any other page, so there are fewer where the headings take more room.
-- The same number all the way down, so that nothing jumps.
local function row_count(items)
    if not skin.on then return PANEL.rows end
    local whole, count = PANEL.rows * PANEL.step, math.min(#items, PANEL.rows)
    local function fits()
        for first = 1, #items - count + 1 do
            local sum = 0
            for row = 1, count do sum = sum + (items[first + row - 1].type == "header" and heading(row) or PANEL.step) end
            if sum > whole then return false end
        end
        return true
    end
    while count > 1 and not fits() do count = count - 1 end
    return count
end

-- Where the rows of the settings are: { [row] = { y =, text = the height of its texts } }.
local function row_places(items, first)
    local out, y = {}, PANEL.first
    for row = 1, PANEL.rows do
        local item = items[first + row - 1]
        if skin.on and item and item.type == "header" then
            out[row] = { y = y, text = y - 5 + (row > 1 and ROOM or 0) }
            y = y + heading(row)
        else
            out[row] = { y = y, text = skin.on and y + plate(PANEL.step) // 2 - 12 or y }
            y = y + PANEL.step
        end
    end
    return out
end

-- Where the list of choices goes. Below the item, or above it if it does not fit into the rows of the settings.
local function drop_place()
    if drop.ask and skin.on then return skin.ANSWERS end
    local count = #drop.choices
    local rows = count <= DROP.rows and count or DROP.rows - 1
    local height = (rows + (count > rows and 1 or 0)) * DROP.step + 2 * DROP.edge - (skin.on and DROP.step - plate(DROP.step) or 0)
    local row = at - bars.first_of("items", at, #shown(), row_count(shown()))
    local places, step = row_places(shown(), at - row), PANEL.step
    local y = places[row + 1].y + step - (skin.on and 0 or 4)
    if y + height > PANEL.first + PANEL.rows * PANEL.step then y = places[row + 1].y - (skin.on and 2 or 4) - height end
    return { left = DROP.left, width = DROP.width, y = y, height = height, first = y + DROP.edge, step = DROP.step,
             rows = rows, count = count, from = top(drop.at, count, rows) }
end

-- The texts of a row: with "> " if it is selected, in the game's own look without.
local function marked(mine, text) return skin.on and text or (mine and "> " or "   ") .. text end
-- There, as much of a text as there is room for in pixels. In the plain look the limits in characters do that.
local function fitting(text, size, room) return skin.on and skin.fit(text, size, room) or text end
-- There, the size that a number needs to end before the left arrow of its slider, which is drawn 24 to the left of the bar.
local function number_size(text, size, from)
    while skin.on and size > 8 and skin.width(text, size) > SLIDER.left - 28 - from do size = size - 1 end
    return size
end
-- Where the texts of the rows start, and all others.
local function inner() return skin.on and PANEL.plate + INDENT or PANEL.left + MARGIN end
local function edge() return skin.on and PANEL.plate or PANEL.left + MARGIN end

local function draw_drop()
    if skin.on and drop.ask then
        local lines = screen.wrap(say(drop.ask), 50)
        if #lines > 3 then lines = screen.wrap(say(drop.ask), 62) end
        skin.question(say(drop.item.title), lines, { say(drop.choices[1].title), say(drop.choices[2].title) }, drop.at, not narrow)
        return
    end
    local area, now = drop_place(), drop.item.type == "choice" and possible(drop.item, value_of(chosen, drop.item))
    if skin.on then skin.list(area.left, area.y, area.width, area.height)
    else
        screen.box("drop edge", area.left - 1, area.y - 1, area.width + 2, area.height + 2, screen.LINE, 94)
        screen.box("drop back", area.left, area.y, area.width, area.height, screen.DARK, 95)
    end
    local layer = skin.on and 110 or 96
    for row = 1, area.rows do
        local index = area.from + row - 1
        local y, mine = area.first + (row - 1) * area.step, index == drop.at
        if mine and skin.on then skin.focus("drop", area.left + DROP.edge, y, area.width - 2 * DROP.edge, plate(area.step), 107) end
        screen.write("drop" .. row, area.left + 12, y, fitting(marked(mine, say(drop.choices[index].title)), TEXT_SIZE, area.width - 12 - DROP.now), TEXT_SIZE, mine and GOLD or WHITE, 34, layer)
        screen.write("drop now" .. row, area.left + area.width - 89, y, index == now and T.now or "", TEXT_SIZE, KEY, 10, layer)
    end
    if area.count > area.rows then
        screen.write("drop count", area.left + 12, area.first + area.rows * area.step, marked(false, drop.at .. " / " .. area.count), TEXT_SIZE, GRAY, 34, layer)
    end
end

-- The on / off mark. Drawn with boxes, because a character may be missing in a font. Filled only when on.
local CHECK = { size = 16, down = 5, text = 26 }        -- down lines it up with the text of the row, text is where On / Off starts
local function draw_check(row, x, y, on, color)
    y = y + CHECK.down - (skin.on and 1 or 0)
    local up = skin.on and 10 or 0
    screen.box("check edge " .. row, x, y, CHECK.size, CHECK.size, color, 91 + up)
    screen.box("check back " .. row, x + 2, y + 2, CHECK.size - 4, CHECK.size - 4, screen.DARK, 92 + up)
    if on then screen.box("check mark " .. row, x + 4, y + 4, CHECK.size - 8, CHECK.size - 8, color, 93 + up)
    else screen.remove("^check mark " .. row .. "$") end
end

-- The arrows and the bar of a slider. A small mark shows where the default is. usual is the default, nil if there is none.
local function draw_slider(row, y, rule, value, usual, color)
    local left, width, middle = SLIDER.left, SLIDER.width, y + SLIDER.middle
    local at_x = left + math.floor(part_of(rule, value) * width + 0.5)
    if skin.on then
        local arrow, bar = color == GOLD and skin.YELLOW or color == DIM and DIM or skin.ARROW, color == GOLD and skin.GREEN or color
        middle = y + 12
        skin.arrow("slide less " .. row, left - 24, y, false, arrow)
        skin.arrow("slide more " .. row, left + width + 10, y, true, arrow)
        screen.box("slide bar " .. row, left, middle - 2, width, 4, skin.TRACK, 101)
        if at_x > left then screen.box("slide fill " .. row, left, middle - 2, at_x - left, 4, bar, 102) else screen.take("slide fill " .. row) end
        if usual then screen.box("slide usual " .. row, left + math.floor(part_of(rule, usual) * width + 0.5) - 1, middle - 6, 2, 12, color == DIM and DIM or GRAY, 103)
        else screen.take("slide usual " .. row) end
        skin.knob("slide knob " .. row, at_x, middle, bar)
        return
    end
    screen.write("slide less " .. row, left - SLIDER.arrow, y, "<", TEXT_SIZE, color, 1)
    screen.write("slide more " .. row, left + width + SLIDER.arrow - 9, y, ">", TEXT_SIZE, color, 1)
    screen.box("slide bar " .. row, left, middle - 2, width, 4, color == DIM and screen.DARK or screen.LINE, 91)
    if at_x > left then screen.box("slide fill " .. row, left, middle - 2, at_x - left, 4, color, 92) else screen.remove("^slide fill " .. row .. "$") end
    if usual then screen.box("slide usual " .. row, left + math.floor(part_of(rule, usual) * width + 0.5) - 1, middle - 6, 2, 12, color == DIM and DIM or GRAY, 93)
    else screen.remove("^slide usual " .. row .. "$") end
    screen.box("slide knob " .. row, at_x - SLIDER.knob // 2, middle - SLIDER.tall // 2, SLIDER.knob, SLIDER.tall, color, 94)
end

-- The key hints. lines is a table of { key, action }.
local function draw_keys(lines, first, count)
    local names = pad and game.button_names() or { menu = keymap.show(value_of(ME, OPEN)) }
    for i = 1, count do
        local y, text = first + (i - 1) * HELP.step, lines[i] or { "", "" }
        local key = text[1]:gsub("{(%w+)}", names)
        screen.write("key" .. i, edge(), y, key, 12, KEY, 40)
        screen.write("action" .. i, edge() + HELP.action, y, text[2], 12, WHITE, 40)
    end
end

local function amount_text(item, row)
    return say(item.amount.title) .. " " .. number_text(item.amount, row.amount)
end

-- Whether the number of the rows of the open long list has a slider. It is at the right of its text.
local function amount_slides()
    local rule = list.item.amount
    if not rule or not rule.slider then return false end
    local room = PANEL.value + PANEL.bar - SLIDER.arrow - MARGIN
    local function fits(value) return screen.width(say(rule.title) .. " " .. number_text(rule, value), TEXT_SIZE) <= room end
    return fits(rule.min) and fits(rule.max)
end

local function draw_list()
    local item, now = list.item, value_of(chosen, list.item)
    for _, name in ipairs { "^item%d", "^value%d", "^head ", "^check ", "^help%d", "^slide %a+ %d", "^skin %a+ %d" } do screen.remove(name) end
    local first = bars.first_of("list", list.at, #item.rows, ROWS.rows)
    if skin.on then
        skin.no_focus("item")
        skin.focus("long", PANEL.plate, ROWS.first + (list.at - first) * ROWS.step, PANEL.plates, plate(ROWS.step), 95)
    end
    for line = 1, ROWS.rows do
        local index = first + line - 1
        local row, mine = item.rows[index], index == list.at
        local text = row and marked(mine, (row.group and say(row.group) .. "  " or "") .. say(row.title) .. (row.value == now and "  (" .. T.now .. ")" or "")) or ""
        screen.write("row" .. line, inner(), ROWS.first + (line - 1) * ROWS.step, fitting(text, TEXT_SIZE, PANEL.plates - 2 * INDENT), TEXT_SIZE,
            mine and GOLD or row and row.value == now and screen.GREEN or WHITE, narrow and 70 or 104)
    end
    local help = screen.wrap(say(item.help), PANEL.help)
    local above, below = item.amount and amount_text(item, item.rows[list.at]), say(item.note)
    if not above and below == "" then above, below = help[1] or "", help[2] or "" end
    screen.write("amount", edge(), ROWS.amount, above or "", amount_slides() and number_size(above, TEXT_SIZE, edge()) or TEXT_SIZE, item.amount and GOLD or WHITE, 70)
    if amount_slides() then draw_slider("amount", ROWS.amount, item.amount, item.rows[list.at].amount, nil, GOLD) else screen.remove("^slide ") end
    screen.write("note", edge(), ROWS.note, below, TEXT_SIZE, WHITE, 70)
    if not skin.on then screen.box("line", PANEL.left + MARGIN, ROWS.line, PANEL.width - 2 * MARGIN, 1, screen.LINE) end
    local lines = {}
    for _, line in ipairs(T[pad and "pad_list" or "list"]) do
        if line[3] == "group" then if item.grouped then lines[#lines + 1] = { line[1], line[2] .. say(item.group_title or T.group) } end
        elseif line[3] == "reset" then if can_reset(item) then lines[#lines + 1] = { line[1], item.reset_title and say(item.reset_title) or line[2] } end
        elseif line[3] ~= "amount" then lines[#lines + 1] = line
        elseif item.amount then lines[#lines + 1] = not pad and amount_slides() and { line[1] .. T.drag, line[2] } or line end
    end
    draw_keys(lines, ROWS.keys, 6)
end

-- The scroll bars that are shown now: { which =, x =, y =, height =, count =, rows =, index =, first =, and if there is something to scroll from =, long = }
function bars.all()
    local out = {}
    local function add(which, x, y, height, count, rows, index)
        local rail = { which = which, x = x + bars.gap, y = y, height = height, count = count, rows = rows, index = index, first = bars.first_of(which, index, count, rows) }
        if count > rows then
            rail.long = math.max(bars.shortest, height * rows // count)
            rail.from = y + math.floor((height - rail.long) * (rail.first - 1) / (count - rows) + 0.5)
        end
        out[#out + 1] = rail
    end
    if not skin.on then return out end
    if not narrow then add("mods", LIST.plate + LIST.plates, LIST.first, LIST.rows * LIST.step - 2, #order, LIST.rows, place(chosen)) end
    local x = PANEL.plate + PANEL.plates
    if list then add("list", x, ROWS.first, ROWS.rows * ROWS.step - 2, #list.item.rows, ROWS.rows, list.at)
    else add("items", x, PANEL.first, PANEL.rows * PANEL.step - 2, #shown(), row_count(shown()), at) end
    return out
end

function bars.draw()
    for _, name in ipairs { "mods", "items", "list" } do
        local there
        for _, rail in ipairs(bars.all()) do if rail.which == name and rail.from then there = rail end end
        if there then skin.rail(name, there.x, there.y, bars.width, there.height, there.from, there.long, drag and drag.rail == name) else skin.no_rail(name) end
    end
end

-- Moves the rows so that first is the first one. On the right the selection stays in sight, as it does with the keys. The mod on the left does
-- not change, because that would change everything on the right.
function bars.scroll(rail, first)
    local which, index = rail.which, rail.index
    local last = first + rail.rows - 1
    if which == "list" then
        index = math.max(first, math.min(index, last))
        list.at = index
    elseif which == "items" and pane == "items" and (index < first or index > last) then
        local items = shown()
        local from, to, step = first, last, 1
        if index > last then from, to, step = last, first, -1 end
        for i = from, to, step do if selectable(chosen, items[i]) then index = i; break end end
        at = index
    end
    bars.view[which] = { first = first, index = index, key = bars.key_of(which), rows = rail.rows, count = rail.count }
end

-- Which row comes first with the thumb at y.
function bars.row_at(rail, y)
    return math.max(0, math.min(math.floor((y - rail.y) / (rail.height - rail.long) * (rail.count - rail.rows) + 0.5), rail.count - rail.rows)) + 1
end

-- A click at x, y on a scroll bar takes the thumb, beside the thumb it comes there first. nil if there is none.
function bars.take(x, y)
    for _, rail in ipairs(bars.all()) do
        if x >= rail.x - bars.beside and x <= rail.x + bars.width + bars.beside and y >= rail.y and y <= rail.y + rail.height then
            if not rail.from then return nil end
            drag = { rail = rail.which, grip = y - rail.from, wait = 0.08 }
            if y < rail.from or y > rail.from + rail.long then
                drag.grip = rail.long // 2
                bars.scroll(rail, bars.row_at(rail, y - drag.grip))
            end
            return true
        end
    end
end

-- While the thumb is held. y: where the mouse is, or nil if it was let go. Not at every frame, as new texts take a moment to appear.
function bars.pull(y, seconds)
    local rail
    for _, one in ipairs(bars.all()) do if one.which == drag.rail and one.from then rail = one end end
    if not rail then return false end
    if y then drag.to = bars.row_at(rail, y - drag.grip) end
    drag.wait = drag.wait - seconds
    if drag.to and drag.to ~= rail.first and (not y or drag.wait <= 0) then
        bars.scroll(rail, drag.to)
        drag.wait, dirty = 0.08, true
    end
    return y ~= nil
end

local function paint()
    settle()
    arrange()
    local mod, items, first = mods[chosen], shown(), nil
    if narrow then
        for _, name in ipairs { "^list$", "^title$", "^mod%d+$" } do screen.remove(name) end
    else
        if not skin.on then screen.box("list", LIST.left, TOP, LIST.width, HEIGHT) end
        screen.write("title", skin.on and LIST.plate or LIST.left + MARGIN, TOP + PANEL.head, T.title, 14, skin.on and KEY or WHITE, 36)
        first = bars.first_of("mods", place(chosen), #order, LIST.rows)
    end
    if skin.on then
        local left = narrow and PANEL.left or LIST.left
        skin.window(left, TOP, PANEL.left + PANEL.width - left, HEIGHT, not narrow, not narrow and PANEL.left - 4 or nil)
        skin.title(PANEL.plate - 9, TOP + 49, PANEL.plates + bars.gap + bars.width + 18)
        local here = narrow and 0 or place(chosen) - first + 1
        if here < 1 or here > LIST.rows then skin.no_focus("mod") end
        bars.draw()
    else screen.box("panel", PANEL.left, TOP, PANEL.width, HEIGHT) end
    for row = 1, narrow and 0 or LIST.rows do
        local id = order[first + row - 1]
        local mine = id == chosen
        if mine and skin.on then
            skin.focus("mod", LIST.plate, LIST.first + (row - 1) * LIST.step, LIST.plates, plate(LIST.step), 95, pane ~= "mods")
        end
        screen.write("mod" .. row, skin.on and LIST.plate + INDENT or LIST.left + MARGIN, LIST.first + (row - 1) * LIST.step,
            id and fitting(marked(mine, say(mods[id].title)), TEXT_SIZE, LIST.plates - 2 * INDENT) or "", TEXT_SIZE,
            id and mods[id].broken and screen.RED or mine and (pane == "mods" and GOLD or WHITE) or GRAY, 38)
    end
    screen.write("name", edge(), TOP + PANEL.head, (say(mod.title) .. (list and " - " .. say(list.item.title) .. "  " .. list.at .. " / " .. #list.item.rows or page and " - " .. say(page.title) or clean((mod.version and "  v" .. mod.version or "") .. (mod.author and "  by " .. mod.author or "")))):gsub("%s*[\r\n]+%s*", " "), 14, skin.on and GOLD or WHITE, PANEL.name)
    if list then draw_list(); return end
    for _, name in ipairs { "^row%d", "^slide %a+ amount$", "^amount$", "^note$", "^key6$", "^action6$" } do screen.remove(name) end
    if skin.on then
        skin.no_focus("long")
    end
    local count = row_count(items)
    first = bars.first_of("items", at, #items, count)
    local places = row_places(items, first)
    if skin.on and pane == "items" and at >= first and at < first + count then skin.focus("item", PANEL.plate, places[at - first + 1].y, PANEL.plates, plate(PANEL.step), 95) else skin.no_focus("item") end
    for row = 1, PANEL.rows do
        local item = row <= count and items[first + row - 1] or nil
        local mine = item and pane == "items" and first + row - 1 == at
        local y, color = places[row].text, mine and GOLD or item and not usable(chosen, item) and DIM or WHITE
        local empty = row == 1 and #items == 0 and (mod.old and T.old:format(mod.old, VERSION) or mod.broken and T.broken or T.nothing) or ""
        local head = item and item.type == "header"
        if head and color == WHITE then color = KEY end
        if head and not skin.on then screen.box("head " .. row, PANEL.left + MARGIN, y + 25, PANEL.width - 2 * MARGIN, 1, LINE) else screen.remove("^head " .. row .. "$") end
        screen.write("item" .. row, head and edge() or inner(), y, head and say(item.title) or item and fitting(marked(mine, say(item.title)), SIZE, PANEL.left + PANEL.value - 20 - inner()) or empty, SIZE, color, PANEL.title)
        local x, toggle = PANEL.left + PANEL.value, item and item.type == "toggle"
        if item and item.type == "number" then item.bar = slides(item) end
        local arrows = item and has_arrows(item)
        local text = item and fitting(shown_value(chosen, item), SIZE, PANEL.plate + PANEL.plates - INDENT - x - (arrows and 2 * ARROWS or toggle and CHECK.text or 0)) or ""
        if skin.on then
            if item and not head then
                skin.row(row, PANEL.plate, places[row].y, PANEL.plates, plate(PANEL.step), x, color ~= DIM)
            else skin.no_row(row) end
            if arrows then
                local arrow = mine and skin.YELLOW or color == DIM and DIM or skin.ARROW
                skin.arrow("skin less " .. row, x, y, false, arrow)
                skin.arrow("skin more " .. row, x + ARROWS + 10 + math.floor(skin.width(text, SIZE)), y, true, arrow)
            else screen.take("skin less " .. row); screen.take("skin more " .. row) end
        end
        if item and item.bar then draw_slider(row, y, item, value_of(chosen, item), not item.no_default and item.default or nil, color)
        else screen.remove("^slide %a+ " .. row .. "$") end
        if toggle then draw_check(row, x, y, seen_value(chosen, item), color) else screen.remove("^check %a+ " .. row .. "$") end
        screen.write("value" .. row, x + (toggle and CHECK.text or arrows and ARROWS or 0), y, text, item and item.bar and number_size(text, SIZE, x) or SIZE, color, PANEL.text)
    end
    local item = pane == "items" and items[at]
    local help = screen.wrap(drop and drop.ask and (skin.on and "" or say(drop.ask)) or item and say(item.help) or mod.old and T.update or mod.broken and T.why .. clean(mod.broken) or "", PANEL.help)
    local also = item and item.type == "key" and not drop and users(value_of(chosen, item), item)
    if also then help[2] = T.also:format(also) end
    for i = 1, 2 do screen.write("help" .. i, edge(), HELP.first + (i - 1) * HELP.step, help[i] or "", 12, not item and mod.broken and screen.RED or WHITE, PANEL.help + 4) end
    if not skin.on then screen.box("line", PANEL.left + MARGIN, HELP.line, PANEL.width - 2 * MARGIN, 1, screen.LINE) end
    local lines = {}
    for _, line in ipairs(T[(pad and "pad_" or "") .. (capture and (capture.needed and "needed" or "capture") or drop and "drop" or pane)]) do
        local fits = line[3] == nil or line[3] == "reset" and can_reset(item)
            or line[3] == "main" and not page or line[3] == "page" and page ~= nil
            or line[3] == "change" and (item.type == "toggle" or item.type == "number" or item.type == "choice")
        if fits then lines[#lines + 1] = line[3] == "change" and item.bar and not pad and { line[1] .. T.drag, line[2] } or line end
    end
    draw_keys(lines, HELP.keys, 5)
    if drop then draw_drop() else screen.remove("^drop"); skin.no_focus("drop") end
end

-- Draws the screen. If the game's own look fails, it is not used again until the game starts anew.
local broken = false
local function draw()
    if not skin.on then paint(); return end
    local ok, why = pcall(paint)
    if ok and not screen.failed then return end
    infinifusion.log("the game's own look does not work, plain boxes instead: " .. tostring(screen.failed or why))
    broken = true
    skin.off()
    try("clear", screen.clear)
    paint()
end

-- Chooses the look for the screen that opens now.
local function dress()
    if broken then return end
    local ok, why = skin.prepare(language)
    if not ok then infinifusion.log("plain boxes, as the game's own look is not there: " .. tostring(why)) end
end

-- How long opening takes, for the log: the longest frame of the first half second, and the time of each step if there is a clock.
local clock = type(os) == "table" and os.clock or nil
local watch                         -- { text =, left = seconds, most = the longest frame }, or nil
local function watch_time(seconds)
    if not watch then return end
    watch.left, watch.most = watch.left - seconds, math.max(watch.most, seconds)
    if watch.left <= 0 then infinifusion.log(("%s, longest frame %.0f ms"):format(watch.text, watch.most * 1000)); watch = nil end
end

local function translate()
    local ok, now = pcall(smtvv.system_data.GetL10NName)
    now = ok and tostring(now) or "ja"
    if now == "" or now == "None" then now = "ja" end
    if now ~= language then screen.forget_font() end
    language = now
end

-- Shows a notice at the upper right of the field. about: { title =, lines = { "text", { title =, value =, color = } }, seconds =, name = }
local MOST_LINES, LONGEST = 8, 60
infinifusion.offer("notify", function(id, about)
    if type(id) ~= "string" or id == "" or type(about) ~= "table" then error("notify takes the id of your mod, then a table", 0) end
    local function bad(why) error(id .. ": notify: " .. why, 0) end
    if about.title ~= nil and not is_text(about.title) then bad("title must be a text") end
    if about.name ~= nil and (type(about.name) ~= "string" or about.name == "") then bad("name must be a text") end
    if about.lines ~= nil and type(about.lines) ~= "table" then bad("lines must be a list") end
    if about.seconds ~= nil and (type(about.seconds) ~= "number" or not (about.seconds >= 1 and about.seconds <= 30)) then bad("seconds must be 1 to 30") end
    if about.title == nil and #(about.lines or {}) == 0 then bad("needs a title or lines") end
    check_fields(about, id .. ": notify", "title lines seconds name")
    translate()
    local lines = {}
    for i, from in ipairs(about.lines or {}) do
        if type(from) ~= "table" then from = { title = from } end
        if not is_text(from.title) then bad("line " .. i .. " needs a title") end
        local value = from.value
        if math.type(value) == "integer" then value = tostring(value) elseif type(value) == "number" then value = ("%.10g"):format(value) end
        if value ~= nil and not is_text(value) then bad("line " .. i .. ": value must be a text or a number") end
        if from.color ~= nil and not notices.COLORS[from.color] then bad("line " .. i .. ": color must be white, gold, blue, green, red or gray") end
        check_fields(from, id .. ": notify: line " .. i, "title value color")
        if i <= MOST_LINES then
            lines[i] = { title = screen.cut(say(from.title), LONGEST), value = value and screen.cut(say(value), LONGEST // 2), color = notices.COLORS[from.color or "white"] }
        end
    end
    if not value_of(ME, NOTIFY) then return end
    notices.add { key = about.name and id .. "\n" .. about.name, title = about.title and screen.cut(say(about.title), LONGEST), lines = lines, seconds = about.seconds or 5 }
end)

local quiet, ask = true, 0          -- whether notices have to wait, and seconds until this is looked at again
local function show_notices(player, seconds)
    if not value_of(ME, NOTIFY) then notices.clear() end
    ask = ask - seconds
    if notices.any() and ask <= 0 then quiet, ask = not player or game.busy(player) ~= nil, 0.1 end
    notices.tick(seconds, open or round ~= nil or quiet)
end

local function close()
    if not open then return end
    open, drop, flash, capture, list, drag = false, nil, nil, nil, nil, nil
    -- if one of them fails, still give back the rest
    try("clear", screen.clear)
    try("covers", covers.show)
    try("resume", game.resume)
end

local function close_wheel()
    if not round then return end
    round = nil
    try("clear", wheel.hide)
    try("resume", game.resume)
end

-- Test builds of 1.1.0 let the player put something else at the top. It goes to the first free place, and this screen is nowhere else.
local function free_top()
    local own = values[ME]
    if not own then return end
    local top = own.radial_1
    own.radial_1 = nil
    for _, spot in ipairs(SPOTS) do if own[spot.item.name] == MENU then own[spot.item.name] = nil end end
    if top == nil or top == MENU or top == NOTHING then return end
    for _, spot in ipairs(SPOTS) do if not own[spot.item.name] then own[spot.item.name] = top; return end end
end

save.loaded.on(function()
    if open then close() end
    close_wheel()
    values, spots = {}, {}
    for id, own in pairs(save.get("values") or {}) do
        values[id] = {}
        for name, value in pairs(own) do values[id][name] = value end
    end
    free_top()
    show_places(1)
    for _, id in ipairs(order) do tell_all(id) end
end)

---------------------------------------------------------------- controls

local held = {}                     -- keys held down { [name] = seconds until it works again }
local lasting = {}                  -- how long they have been held { [name] = seconds }
local long                          -- how long D-pad Right has been held, in seconds. nil if it is not, or has worked already
local told                          -- the last reason for not opening that was noted
local wanted_at                     -- where another mod wants this screen to open { id =, name =, left = seconds until it is too late }, or nil
local was_stopped = true            -- whether the controls of the game were stopped in the frame before
local leaving                       -- the item whose own screen comes next. This one closes when the key is let go
local pending                       -- what to tell after closing { mod, item, event = "open_screen" or "pressed" }
local game_pad                      -- whether the game thinks that a gamepad was used last
local started = false

-- up: what the stick gives when it is pushed up. The right one counts down in this game, with its camera options at their defaults too.
local STICKS = { { "Gamepad_LeftX", "Gamepad_LeftY", up = 1 }, { "Gamepad_RightX", "Gamepad_RightY", up = -1 } }
local TILT = 0.5                    -- how far a stick must be tilted
-- The sticks work like the D-pad while this screen is open. Each one: { way = "up", "down", "left" or "right", used = it must come back to the middle
-- first }. way: what they point at now, fresh: since this frame
local levers = { ENTER = 0.6, LEAVE = 0.35 }    -- how far a stick must be tilted to count, and how far it goes back until it does not any more

-- After opening: a stick that is still held from before does not count.
function levers.start() levers.way, levers.fresh, levers[1], levers[2] = nil, false, { used = true }, { used = true } end

-- In every frame. Only a clear direction counts, and it does not turn into another one until the stick was in the middle.
function levers.read(player)
    local before = levers.way
    levers.way = nil
    for i, stick in ipairs(STICKS) do
        local one = levers[i]
        local x = tonumber((unreal.object.call(player, "GetInputAnalogKeyState", stick[1]))) or 0
        local y = (tonumber((unreal.object.call(player, "GetInputAnalogKeyState", stick[2]))) or 0) * stick.up
        local wide, high = math.abs(x), math.abs(y)
        if one.way then
            local part = one.way == "up" and y or one.way == "down" and -y or one.way == "right" and x or -x
            if part < levers.LEAVE then one.way, one.used = nil, true end
        end
        if math.max(wide, high) < levers.LEAVE then one.used = false
        elseif not one.way and not one.used and math.max(wide, high) >= levers.ENTER and math.min(wide, high) <= math.max(wide, high) * 0.6 then
            one.way = high > wide and (y > 0 and "up" or "down") or high <= wide and (x > 0 and "right" or "left") or nil
        end
        levers.way = levers.way or one.way
    end
    levers.fresh = levers.way ~= nil and levers.way ~= before
end
levers.start()

-- When a button or Reset All is chosen.
local function press(item)
    if item.type == "reset" then reset_all(chosen) else queue[#queue + 1] = { "pressed", chosen, item.name, pad } end
    flash = { item = item, text = item.type == "reset" and T.done or T.pressed, left = 1 }
end

local function use(item)
    if item.type == "screen" then leaving = item
    elseif item.type == "page" then page, at = item, 1
    elseif item.type == "back" then leave_page()
    elseif item.type == "key" then capture = item
    elseif item.type == "list" then open_list(item)
    elseif item.type == "choice" then
        drop = { item = item, choices = item.choices, at = possible(item, value_of(chosen, item)),
                 pick = function(index) set_value(chosen, item, item.choices[index].value) end }
    elseif item.confirm then        -- "Cancel" is selected at first
        drop = { item = item, choices = { { title = T.cancel }, { title = item.title } }, at = 1, ask = item.confirm,
                 pick = function(index) if index == 2 then press(item) end end }
    elseif item.type == "button" then press(item)
    elseif item.type ~= "number" then change(chosen, item, 1) end
end

-- Choosing in a long list, which stays open.
-- If the mod keeps the value, tell it even for the same row (for uses such as calling something once more).
local function pick_row()
    local item, row = list.item, list.item.rows[list.at]
    if item.own and item.value == row.value then queue[#queue + 1] = { "changed", chosen, item.name, row.value }
    else set_value(chosen, item, row.value) end
end

-- Moves to the start of the next group or of the one before.
local function jump(step)
    local rows, i = list.item.rows, list.at
    local function same(a, b) return say(rows[a].group) == say(rows[b].group) end
    for _ = 1, #rows do
        i = (i - 1 + step) % #rows + 1
        if not same(i, list.at) then break end
    end
    if step < 0 then while i > 1 and same(i - 1, i) do i = i - 1 end end
    list.at = i
end

local function set_amount(new)
    local row = list.item.rows[list.at]
    if new == row.amount then return end
    row.amount = new
    queue[#queue + 1] = { "adjusted", chosen, list.item.name, row.value, new }
end

local function adjust(step) set_amount(stepped(list.item.amount, list.item.rows[list.at].amount, step)) end

-- How many steps a held key moves at once. More than one only after a second, and only in a range of many steps.
local function pace(rule, name)
    if (lasting[name] or 0) < 1 then return 1 end
    return math.max(1, math.ceil((rule.max - rule.min) / rule.step / 40))
end

-- The number that the mouse holds, and a function that sets it. nil if it is gone, for example because its mod registered again.
local function dragged()
    if drag.row ~= nil then
        local row = list and list.item.name == drag.name and list.item.rows[list.at]
        if not row or row.value ~= drag.row or not amount_slides() then return nil end
        return list.item.amount, row.amount, set_amount
    end
    local item = not list and not drop and pane == "items" and shown()[at]
    if not item or item.name ~= drag.name or item.type ~= "number" or not slides(item) then return nil end
    return item, value_of(chosen, item), function(new) set_value(chosen, item, new) end
end

-- When the mouse button goes down on a slider. The knob does not jump if it is taken beside its middle; elsewhere on the bar it comes to the mouse.
local function grab(x, name, row)
    local part = slider_part(x)
    if not part then return false end
    drag = { name = name, row = row, grip = 0, step = part ~= "bar" and part or nil }
    local rule, now, set = dragged()
    if not rule then drag = nil; return false end
    if drag.step then set(stepped(rule, now, drag.step)); return true end
    local off = x - SLIDER.left - part_of(rule, now) * SLIDER.width
    if math.abs(off) <= (skin.on and 13 or SLIDER.knob) then drag.grip = off else set(number_on(rule, (x - SLIDER.left) / SLIDER.width)) end
    return true
end

-- When the awaited key comes. Asks first if something else uses it.
local function assign(key)
    local item = capture
    capture = nil
    local others = key ~= value_of(chosen, item) and users(key, item)
    if not others then set_value(chosen, item, key); return end
    drop = { item = item, choices = { { title = T.cancel }, { title = T.anyway } }, at = 1, ask = T.taken:format(keymap.show(key), others),
             pick = function(index) if index == 2 then set_value(chosen, item, key) end end }
end

-- Tells the mods whose key was pressed on the field. free: the controls of the game are not stopped. Gives true if it was the key of the radial menu.
local function watch_keys(player, free)
    local asked, busy, round_too = {}, nil, false
    for _, id in ipairs(order) do
        for _, item in ipairs(mods[id].all) do
            local key = item.type == "key" and value_of(id, item) or ""
            if key ~= "" and not item.needed and active(id, item) then
                if asked[key] == nil then asked[key] = unreal.object.call(player, "WasInputKeyJustPressed", key) and true or false end
                if asked[key] then
                    if busy == nil then busy = not free or game.busy(player) ~= nil or game.restoring() end
                    if not busy and item == WHEEL_KEY then round_too = true
                    elseif not busy then queue[#queue + 1] = { "pressed", id, item.name, false } end
                end
            end
        end
    end
    return round_too
end

---------------------------------------------------------------- opening, and the radial menu

-- Goes to a mod, and to its item of that name if it has one that can be used. Only selects it.
local function go_to(id, name)
    drop, list, capture, drag, leaving = nil, nil, nil, nil, nil
    chosen, pane, at, page = id, "items", 1, nil
    for _, item in ipairs(mods[id].all) do
        if item.name == name and active(id, item) then
            page = item.home.type == "page" and item.home or nil
            at = place_in(shown(), item) or 1
            break
        end
    end
    settle()
end

-- Opens this screen. With an item it starts there, and a list, a page or a question is opened too. The controls may be stopped already.
-- to: { id =, name = } only selects that.
local function open_menu(player, id, item, to)
    local begun = clock and clock()
    translate()
    dress()
    offer_places()
    open, held, leaving, game_pad, dirty, wanted_at = true, {}, nil, nil, false, nil
    bars.view = {}
    levers.start()
    chosen, pane, at, page = order[1], "mods", 1, nil      -- always starts at the top of the list on the left
    if game.stopped() ~= player then game.stop(player) end
    covers.hide()
    if item then
        chosen, pane, page = id, "items", item.home.type == "page" and item.home or nil
        at = place_in(shown(), item) or 1
        if usable(id, item) then use(item) end
    elseif to then go_to(to.id, to.name) end
    skin.sound("Decide")
    local before = clock and clock()
    draw()
    local after = clock and clock()
    watch = { left = 0.5, most = 0, text = ("opened with the %s look, %d parts"):format(skin.on and "game's own" or "plain", screen.count())
        .. (clock and (", getting ready %.1f ms, drawing %.1f ms"):format((before - begun) * 1000, (after - before) * 1000) or "") }
end

-- For a mod that had a screen of its own open: brings this one back, at the mod and the item. It opens as soon as the player is free, and
-- not at all if that takes more than 2 seconds.
infinifusion.offer("open", function(id, name)
    if not mods[id] then error("open takes the id of a registered mod, then the name of an item if you like", 0) end
    wanted_at = { id = id, name = name, left = 2 }
end)

-- Why an item cannot be used now, such as "Needs Enabled: On", or nil.
local function reason(id, item)
    if usable(id, item) then item = item.home end   -- then it is its page
    if item.type == nil or usable(id, item) then return nil end
    local closed = shut(id, item)
    return ("%s %s: %s"):format(T.requires, say((closed and item.disabled_by or item.enabled_by).title), closed and T.off or T.on)
end

-- The places of the wheel that is shown now, and how many wheels there are.
local function wheel_now()
    local all = wheel_entries()
    if not all[round.wheel] then round.wheel, round.at = 1, nil end
    return all[round.wheel], #all
end

local function show_wheel()
    local entries, count = wheel_now()
    local seen, middle = {}, {}
    for i, entry in pairs(entries) do
        if entry == MENU then seen[i] = { title = T.title }
        else
            local id, item = entry.id, entry.item
            local value = value_of(id, item)
            if item.type == "toggle" then value = seen_value(id, item) and T.on or T.off
            elseif item.type == "choice" then value = say(item.choices[possible(item, value)].title)
            elseif item.type == "list" then value = say(value ~= "" and item.rows[item.places[value]].title or item.none or T.nobody)
            else value = nil end
            seen[i] = { title = wheel_title(id, item), value = value, dim = reason(id, item) }
        end
    end
    if round.at and not entries[round.at] then round.at = nil end
    local now, names = round.at and entries[round.at], game.button_names()
    if now then
        local mod = now ~= MENU and say(mods[now.id].title) or nil
        local it = seen[round.at]
        middle = { mod ~= it.title and mod or nil, it.title, it.dim or it.value, dim = it.dim }
        if not middle[1] then middle = { nil, middle[2], middle[3], dim = middle.dim } end
    else
        middle = { nil, pad and names.a .. ": " .. T.select or "Click: " .. T.select, pad and names.b .. ": " .. T.close or "Esc: " .. T.close }
    end
    local below = count > 1 and ("%d / %d"):format(round.wheel, count) or nil       -- which wheel, and how to change it
    if below then below = pad and ("%s   %s   %s"):format(names.lb, below, names.rb) or below .. "   (Mouse Wheel)" end
    wheel.show { entries = seen, at = round.at, middle = middle, below = below }
end

-- Holding D-pad Right, or the key of the radial menu. Opens this screen if there is nothing else in it.
local function open_wheel(player)
    wanted_at = nil
    translate()
    offer_places()
    local _, more = wheel_entries()
    if not more then open_menu(player); return end
    round, game_pad, dirty = { wheel = 1, rest = 0, opening = true }, nil, false
    dress()
    skin.sound("Decide")
    game.stop(player)
    show_wheel()
end

-- Chooses what is in the direction. On / off and choices change at once and it stays open, the others close it.
local function choose(player)
    local entry = round.at and round.rest <= 0 and wheel_now()[round.at]
    if not entry then return end
    if entry == MENU then
        round.after = function() round = nil; wheel.hide(); open_menu(player) end
        return
    end
    local id, item = entry.id, entry.item
    if not active(id, item) then skin.sound("Error"); return end
    if item.type == "toggle" or item.type == "choice" then skin.sound("Decide"); change(id, item, 1); dirty = true
    elseif item.type == "list" or item.type == "page" or item.confirm then
        round.after = function() round = nil; wheel.hide(); open_menu(player, id, item) end
    else                            -- told once the buttons of the game are back, as the mod may look whether the player is free
        skin.sound("Decide")
        round.after = function() close_wheel(); pending = { id, item.name, event = item.type == "screen" and "open_screen" or "pressed" } end
    end
end

local LET_GO = 0.12                 -- seconds. Of two directions held together, one is always let go a little earlier

-- What the arrow keys (front is "") or the D-pad point at: the direction, or nil. Two together are the one between them.
local function held_way(player, front, seconds)
    local function down(name) return unreal.object.call(player, "IsInputKeyDown", front .. name) and 1 or 0 end
    local x, y = down("Right") - down("Left"), down("Down") - down("Up")
    local two = round.two           -- { front =, x =, y =, left = seconds } after two were held
    if x ~= 0 and y ~= 0 then round.two = { front = front, x = x, y = y, left = LET_GO }
    elseif two and two.front == front then
        two.left = two.left - seconds
        if x == 0 and y == 0 or two.left <= 0 then round.two = nil
        elseif x == two.x or y == two.y then return nil end
    end
    if x == 0 and y == 0 then return nil end
    return wheel.direction(x, y)
end

local function tick_wheel(player, seconds, any)
    if not game.on_field() then close_wheel(); return end
    game.keep_stopped(player)
    if round.after then
        -- not while one of these is held, or the game would act on it once it has its buttons back
        if not any("use", "IsInputKeyDown") and not any("click", "IsInputKeyDown") and not any("shoulders", "IsInputKeyDown") and not any("cross", "IsInputKeyDown") then round.after() else wheel.tick(seconds) end
        return
    end
    if any("pad_back", "WasInputKeyJustReleased") or any("escape", "WasInputKeyJustReleased") then skin.sound("Cancel"); round.after = close_wheel; return end
    if any("menu", "WasInputKeyJustPressed") then round.at = nil; round.after = function() round = nil; wheel.hide(); open_menu(player) end; return end
    local key = value_of(ME, WHEEL_KEY)
    if key ~= "" and unreal.object.call(player, "WasInputKeyJustPressed", key) then skin.sound("Cancel"); close_wheel(); return end

    local was, was_pad = round.at, pad
    round.rest = math.max(0, round.rest - seconds)
    local step = any("next", "WasInputKeyJustPressed") and 1 or any("previous", "WasInputKeyJustPressed") and -1
    if step then
        local _, count = wheel_now()
        if count > 1 then           -- for a moment nothing can be chosen, as another item is in that direction now
            round.wheel, round.at, round.rest, dirty = (round.wheel - 1 + step) % count + 1, nil, 0.15, true
        end
    end
    for _, stick in ipairs(STICKS) do
        local x = tonumber((unreal.object.call(player, "GetInputAnalogKeyState", stick[1]))) or 0
        local y = tonumber((unreal.object.call(player, "GetInputAnalogKeyState", stick[2]))) or 0
        if x * x + y * y >= TILT * TILT then       -- it stays chosen when the stick is let go
            round.at, pad = wheel.direction(x, -y * stick.up), true
        end
    end
    local way = held_way(player, "", seconds)
    if way then round.at, pad = way, false end
    if round.opening then round.opening = any("cross", "IsInputKeyDown")       -- it was opened by holding the D-pad, which is no choice yet
    else
        way = held_way(player, "Gamepad_DPad_", seconds)
        if way then round.at, pad = way, true end
    end
    local mx, my = screen.mouse(player)
    local clicked = any("click", "WasInputKeyJustPressed")
    if mx then
        local old = round.mouse
        round.mouse = { mx, my }
        if clicked or old and math.abs(mx - old[1]) + math.abs(my - old[2]) > 2 then
            pad = false
            round.at = mx * mx + my * my > wheel.DISC * wheel.DISC and wheel.direction(mx, my) or nil
        end
    end
    local empty = round.at and not wheel_now()[round.at]
    if empty then round.at = nil end        -- an empty place is no choice
    if step and dirty or round.at ~= was and round.at then skin.sound("Cursor") end
    if clicked and empty then               -- nothing happens there
    elseif clicked and not round.at then skin.sound("Cancel"); round.after = close_wheel      -- a click in the middle
    elseif clicked or any("use", "WasInputKeyJustPressed") then choose(player) end
    if round.at ~= was or pad ~= was_pad or dirty then dirty = false; show_wheel() end
    wheel.tick(seconds)
end

local function pick()
    local now = drop
    drop, now.picked = nil, true
    now.pick(now.at)
end

local function click(player)
    local x, y = screen.mouse(player)
    if not x then return false end
    local function row(area)
        local line = math.floor((y - area.first) / area.step) + 1
        return x >= area.left and x <= area.left + area.width and line >= 1 and line <= area.rows and line
    end
    if drop then                    -- a click outside only closes it and changes nothing
        local area = drop_place()
        local inside = x >= area.left and x <= area.left + area.width and y >= area.y and y <= area.y + area.height
        if not inside then drop = nil; return true end
        local line = row(area)
        if not line then return false end
        drop.at = area.from + line - 1
        pick()
        return true
    end
    local taken = bars.take(x, y)
    if taken ~= nil then return taken end
    if list then
        local line = x < PANEL.left + PANEL.width and row { left = PANEL.left, width = PANEL.width, first = ROWS.first, step = ROWS.step, rows = ROWS.rows }
        local index = line and bars.first_of("list", list.at, #list.item.rows, ROWS.rows) + line - 1
        if index and list.item.rows[index] then list.at = index; pick_row(); return true end
        if y >= ROWS.amount and y <= ROWS.amount + ROWS.step and amount_slides() then return grab(x, list.item.name, list.item.rows[list.at].value) end
    end
    local line = not narrow and row(LIST)
    if line then
        local id = order[bars.first_of("mods", place(chosen), #order, LIST.rows) + line - 1]
        if not id then return false end
        if id ~= chosen then at = 1 end
        list = nil
        chosen, pane = id, "items"
        bars.keep("mods", place(id))
        return true
    end
    if list then return false end
    local items = shown()
    local count = row_count(items)
    local first = bars.first_of("items", at, #items, count)
    line = nil
    for i, one in ipairs(row_places(items, first)) do
        if x >= PANEL.left and x <= PANEL.left + PANEL.width and i <= count and y >= one.y and y < one.y + PANEL.step then line = i end
    end
    local index = line and first + line - 1
    local item = index and items[index]
    if not item or not selectable(chosen, item) then return false end
    pane, at = "items", index
    bars.keep("items", index)
    local value = x - PANEL.left - PANEL.value
    local wide = has_arrows(item) and 2 * ARROWS + skin.width(shown_value(chosen, item), SIZE) or screen.width(shown_value(chosen, item), TEXT_SIZE)
    if value >= 0 and item.type == "number" and slides(item) then grab(x, item.name)      -- on the number itself, only selects
    elseif value >= 0 and item.type == "number" then     -- less on the left part of the value, more on the right part
        change(chosen, item, value < wide / 2 and -1 or 1)
    else use(item) end
    return true
end

local seen = { "", "", "" }         -- what was told last { mod, item, page }
local function tell_view()
    local mod = open and mods[chosen]
    local item = mod and pane == "items" and shown()[at]
    local id, name, sheet = mod and chosen or "", item and item.name or "", mod and page and page.name or ""
    if id == seen[1] and name == seen[2] and sheet == seen[3] then return end
    seen = { id, name, sheet }
    queue[#queue + 1] = { "viewing", id, name, sheet }
end

local function back()
    if drop then drop = nil elseif list then list = nil elseif page then leave_page() elseif pane == "items" then pane = "mods" else close() end
end

local CHANGES = { toggle = "Cursor", choice = "Cursor", number = "Cursor" }     -- the sound of Left / Right, for the types that they change
local hush = 0                      -- seconds until the next sound of moving

infinifusion.tick.on(function(frame)
    watch_time(frame.seconds)
    game.check(frame.seconds)
    if not open then covers.check(frame.seconds) end
    tell_view()
    local now = queue
    queue = {}
    for _, item in ipairs(now) do
        try("telling " .. item[2], function() infinifusion.mod(ME)[item[1]](table.unpack(item, 2, math.max(4, #item))) end)
    end

    local player = unreal.gameplay_statics.GetPlayerController(0)
    try("notices", show_notices, player, frame.seconds)
    if open and player ~= game.stopped() then close() end       -- another map
    if round and player ~= game.stopped() then close_wheel() end
    if not player then was_stopped, pending, wanted_at = true, nil, nil; return end
    KEYS.menu[1] = value_of(ME, OPEN)
    if not started then
        started = true
        game.recover(player)
        if game.on_field() then covers.recover() end
    end

    local function any(name, state)
        for _, key in ipairs(KEYS[name]) do
            if unreal.object.call(player, state, key) then
                pad = key:find("^Gamepad") ~= nil
                return true
            end
        end
        if open and levers.way == name and (levers.fresh or state == "IsInputKeyDown") then pad = true; return true end
        return false
    end
    local function pressed(name) return any(name, "WasInputKeyJustPressed") end
    local function repeating(name)  -- when held, repeats after 0.4 seconds. A little faster in a long list
        if pressed(name) then held[name], lasting[name] = 0.4, 0; return true end
        if not held[name] then return false end
        if not any(name, "IsInputKeyDown") then held[name] = nil; return false end
        held[name], lasting[name] = held[name] - frame.seconds, lasting[name] + frame.seconds
        if held[name] > 0 then return false end
        -- Drawing everything in every frame makes the next one even slower, so in a slow frame it waits until the game has caught up
        held[name] = frame.seconds > 0.11 and 0.3 or list and 0.05 or 0.08
        return true
    end

    if wanted_at and not open then
        wanted_at.left = wanted_at.left - frame.seconds
        if wanted_at.left < 0 then infinifusion.log("not opened for " .. wanted_at.id .. ": the player is not free"); wanted_at = nil end
    end
    if round then was_stopped = true; tick_wheel(player, frame.seconds, any); return end

    -- To an own screen: let the other mod open it once the buttons of the game are fully back (so that not both stop them at once)
    if pending then
        was_stopped = true
        if game.restoring() then return end
        if game.on_field() then
            if pending.event == "pressed" then queue[#queue + 1] = { "pressed", pending[1], pending[2], pad }
            else queue[#queue + 1] = { "open_screen", pending[1], pending[2], pad, value_of(ME, OPEN), keymap.show(value_of(ME, OPEN)) } end
        end
        pending = nil
        return
    end

    if not open then
        -- looks at the frame before too, so that F8 closing the screen of another mod does not open this one
        local stopped = game.is_stopped(player)
        local free = not stopped and not was_stopped
        was_stopped = stopped
        local by_key = watch_keys(player, free)
        local wanted = pressed("menu")
        if wanted_at and not wanted then
            local to = wanted_at
            if free and not game.busy(player) and not game.restoring() then long, told = nil, nil; open_menu(player, nil, nil, to); return end
        end
        if pressed("pad_menu") then long = 0
        elseif long and not any("pad_menu", "IsInputKeyDown") then long = nil
        elseif long then long = long + frame.seconds end
        if by_key and not wanted then pad = false; open_wheel(player); return end
        if not wanted and not long then return end
        local why = not free and "buttons" or game.busy(player) or game.restoring() and "the buttons are coming back"
        if why then
            if why ~= told then infinifusion.log("not opened: " .. why); told = why end
            long = nil
            return
        end
        if not wanted and long < value_of(ME, LONG) then return end
        long, told = nil, nil
        if wanted then open_menu(player) else open_wheel(player) end
        return
    end

    was_stopped = true
    if not game.on_field() then close(); return end
    if wanted_at then
        go_to(wanted_at.id, wanted_at.name)
        wanted_at, dirty = nil, true
    end
    game.keep_stopped(player)
    covers.keep_hidden(frame.seconds)
    levers.read(player)

    if leaving then
        if any("use", "IsInputKeyDown") or any("click", "IsInputKeyDown") then return end
        pending, leaving = { chosen, leaving.name }, nil
        close()
        return
    end
    -- if the same key changes the numbers of a long list, the numbers come first
    local taken = capture and capture.needed or list and list.item.amount and (KEYS.menu[1] == "F9" or KEYS.menu[1] == "F10")
    if pressed("menu") and not taken then skin.sound("Cancel"); close(); return end

    local was = pad
    local ok, uses = pcall(smtvv.pad.CheckGamePadUI)
    if ok and uses ~= game_pad then
        if game_pad ~= nil then pad = uses end
        game_pad = uses
    end

    if flash then
        flash.left = flash.left - frame.seconds
        if flash.left <= 0 then flash, dirty = nil, true end
    end
    settle()
    if capture then
        if any("pad_back", "WasInputKeyJustReleased") or pressed("back") or pressed("click") then skin.sound("Cancel"); capture, dirty = nil, true
        elseif any("escape", "WasInputKeyJustReleased") or not capture.needed and pressed("none") then
            skin.sound(capture.needed and "Cancel" or "Decide")
            if capture.needed then capture = nil else assign("") end
            dirty = true
        else
            local key = keymap.pressed(player)
            if key and possible(capture, key) then skin.sound("Decide"); assign(key); dirty, pad = true, false end
        end
        if dirty or pad ~= was then dirty = false; draw() end
        return
    end
    if drag and drag.rail then      -- until the mouse button is let go, only the scroll bar moves
        local x, y
        if any("click", "IsInputKeyDown") then x, y = screen.mouse(player) end
        if bars.pull(x and y, frame.seconds) then
            if dirty then dirty = false; draw() end
            return
        end
        drag, dirty = nil, true
    elseif drag then                -- or only the slider
        local rule, now, set = dragged()
        local x = rule and any("click", "IsInputKeyDown") and screen.mouse(player)
        if x and not drag.step then
            set(number_on(rule, (x - drag.grip - SLIDER.left) / SLIDER.width))
        elseif x and repeating("click") then
            if slider_part(x) == drag.step then set(stepped(rule, now, drag.step * pace(rule, "click"))) end
        end
        if x then draw(); return end
        drag, dirty = nil, true
    end
    -- Esc also opens the game's menu, so like B on the gamepad it works when let go
    if any("escape", "WasInputKeyJustReleased") then
        skin.sound("Cancel")
        if drop then drop = nil elseif list then list = nil elseif page then leave_page() else close(); return end
        dirty = true
    end
    local items, moved, noise = shown(), true, "Cursor"
    local step = repeating("down") and 1 or repeating("up") and -1
    if bars.view.items and (pressed("use") or pressed("reset") or pressed("left") or pressed("right")) then     -- nothing happens to a row that is out of sight
        local first = bars.first_of("items", at, #items, row_count(items))
        if at < first or at >= first + row_count(items) then bars.view.items = nil end
    end
    -- closing when pressed would let the same press reach the game, so on the gamepad it works when let go
    if any("pad_back", "WasInputKeyJustReleased") or pressed("back") then noise = "Cancel"; back()
    elseif pressed("click") then
        local asking = drop
        moved, noise = click(player), "Decide"
        if drag then noise = "Cursor" elseif asking and not drop and not asking.picked then noise = "Cancel" end
        if drag then held.click, lasting.click = 0.4, 0 end      -- an arrow repeats while held
    elseif step then
        if drop then drop.at = (drop.at - 1 + step) % #drop.choices + 1
        elseif list then list.at = (list.at - 1 + step) % #list.item.rows + 1
        elseif pane == "items" then
            repeat at = (at - 1 + step) % #items + 1 until selectable(chosen, items[at])     -- this ends, because without a selectable item the list on the left is in use
        else chosen, at = order[(place(chosen) - 1 + step) % #order + 1], 1 end
    elseif drop then
        if pressed("use") then noise = drop.ask and drop.at == 1 and "Cancel" or "Decide"; pick() else moved = false end
    elseif list then
        if pressed("use") then noise = "Decide"; pick_row()
        elseif pressed("reset") then reset(chosen, list.item)
        elseif list.item.grouped and repeating("right") then jump(1)
        elseif list.item.grouped and repeating("left") then jump(-1)
        elseif list.item.amount and repeating("bigger") then adjust(pace(list.item.amount, "bigger"))
        elseif list.item.amount and repeating("smaller") then adjust(-pace(list.item.amount, "smaller"))
        else moved = false end
    elseif pane == "mods" then
        if pressed("use") or pressed("right") then pane, noise = "items", "Decide" else moved = false end
    elseif pressed("use") then noise = items[at].type == "back" and "Cancel" or "Decide"; use(items[at])
    elseif pressed("reset") then reset(chosen, items[at])
    elseif repeating("right") then noise = CHANGES[items[at].type]; change(chosen, items[at], items[at].type == "number" and pace(items[at], "right") or 1)
    elseif repeating("left") then noise = CHANGES[items[at].type]; change(chosen, items[at], items[at].type == "number" and -pace(items[at], "left") or -1)
    else moved = false end
    hush = hush - frame.seconds
    if moved and noise and (noise ~= "Cursor" or hush <= 0) then
        skin.sound(noise)
        hush = 0.07                 -- not at every step while a key is held in a long list
    end
    if open and (moved or dirty or pad ~= was) then dirty = false; draw() end
end)
