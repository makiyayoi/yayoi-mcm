-- mcm.lua: a small helper for yayoi-mcm (Yayoi MCM) 1.0.0 or newer. This is the one of 1.1.0.
-- Copy this file into the folder of your mod. You do not have to change it. How to use it: main.lua beside it.
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 makiyayoi
local mcm = { menu = infinifusion.mod("makiyayoi.yayoi-mcm") }      -- the functions of the menu itself, for what this file does not cover

local CALLED = { on_change = true, on_open = true, on_press = true, on_adjust = true }
local VALUED = { toggle = true, number = true, choice = true, key = true, list = true }

-- about: what the menu's register takes, and also
--   id                      the id in your mod.json
--   needs                   optional: the lowest version of the menu that will do, such as "1.1.0". With an older one the player sees that in
--                           the menu, nothing is registered, and mcm.too_old is true from the first frame on: then your mod should do nothing
--   on_change(name, value)  a setting is now another one: the player changed it, or loaded a save.
--                           For a "list" that has a value of your own, also when the player chooses the same row again
--   on_open(name, pad, key, key_text)  the player chose an item of the type "screen". key opens the menu, close your screen with it too
--   on_press(name, pad)     the player chose an item of the type "button", or pressed the key of one of the type "key"
--   on_adjust(name, row, amount)  the player changed the number of a row, in an item of the type "list"
local OLD_HELP = { ja = "この MOD には Yayoi MCM %s 以上が必要 (いまは %s)\nYayoi MCM を新しくすると使える", en = "This mod needs Yayoi MCM %s or newer. You have %s\nUpdate Yayoi MCM to use it",
                   ko = "이 MOD에는 Yayoi MCM %s 이상이 필요합니다 (현재 %s)\nYayoi MCM을 업데이트하면 사용할 수 있습니다",
                   ["zh-Hans"] = "此 MOD 需要 Yayoi MCM %s 或更新版本 (当前为 %s)\n请更新 Yayoi MCM", ["zh-Hant"] = "此 MOD 需要 Yayoi MCM %s 或更新版本 (目前為 %s)\n請更新 Yayoi MCM" }

-- Whether the version a comes before b: numbers with dots, 1.10 is newer than 1.9.
local function older(a, b)
    local left, right = a:gmatch("%d+"), b:gmatch("%d+")
    while true do
        local x, y = left(), right()
        if not x and not y then return false end
        x, y = tonumber(x or 0), tonumber(y or 0)
        if x ~= y then return x < y end
    end
end

-- The menu 1.0.0 knows nothing about needs, so it gets one row that tells it instead of the settings.
local function only_a_row(about, have)
    local help = {}
    for language, text in pairs(OLD_HELP) do help[language] = text:format(about.needs, have) end
    return { title = about.title, version = about.version, author = about.author,
             items = { { name = "mcm_too_old", type = "button", title = "Needs Yayoi MCM " .. about.needs, help = help } } }
end

-- Gives a table with the settings by name. It has the defaults at first, and always what counts now. Call this once.
function mcm.register(about)
    local menu, id = mcm.menu, about.id
    mcm.id = id
    local settings, sent, again = {}, {}, {}
    for key, value in pairs(about) do                               -- a function cannot go to another mod
        if type(value) ~= "function" then
            if key ~= "id" then sent[key] = value end
        elseif not CALLED[key] then infinifusion.log("mcm.lua: unknown function \"" .. tostring(key) .. "\" is ignored") end
    end
    for _, item in ipairs(type(about.items) == "table" and about.items or {}) do
        if type(item) == "table" and item.name ~= nil and VALUED[item.type] then       -- the menu tells what is wrong with the others
            local value = item.value
            if value == nil then value = item.default end
            settings[item.name] = value
            again[item.name] = item.type == "list" and item.value ~= nil
        end
    end

    local function take(now, chosen)
        local changed = {}
        for name, value in pairs(now) do
            if settings[name] ~= value or chosen and again[name] then settings[name] = value; changed[#changed + 1] = name end
        end
        table.sort(changed)
        if about.on_change then
            for _, name in ipairs(changed) do about.on_change(name, settings[name]) end
        end
    end

    local registered = false
    menu.changed.on("post", function(call)
        local who, name, value = table.unpack(call.arguments, 1, 3)
        if registered and who == id then take({ [name] = value }, true) end
    end)
    local function pass(event, fn)
        if not fn then return end
        event.on("post", function(call)
            if call.arguments[1] == id and not mcm.too_old then fn(table.unpack(call.arguments, 2, 5)) end
        end)
    end
    pass(menu.open_screen, about.on_open)
    pass(menu.pressed, about.on_press)
    pass(menu.adjusted, about.on_adjust)
    local tried = false
    infinifusion.tick.on(function()
        if tried then return end
        tried = true
        local knows, have = pcall(function() return menu.version() end)     -- 1.0.0 cannot tell its version
        if not knows or type(have) ~= "string" then knows, have = false, "1.0.0" end
        mcm.too_old = type(about.needs) == "string" and older(have, about.needs)
        if not knows then sent.needs = nil end
        local fine, now = pcall(menu.register, id, mcm.too_old and not knows and only_a_row(about, have) or sent)
        if mcm.too_old then infinifusion.log("this needs Yayoi MCM " .. about.needs .. " or newer, but the one here is " .. have); return end
        if not fine then infinifusion.log("not in the settings menu: " .. tostring(now)); return end
        registered = true
        take(now)
    end)
    return settings
end

-- Shows a notice at the upper right of the field. Call it after register, from inside a callback. More in docs/API.md, "Notices".
--   title    a short heading, optional
--   lines    a list of texts, or of { title =, value =, color = }
--   seconds  how long it stays, 5 if missing
--   name     optional: a notice with the same name replaces the one that is still there
-- Gives true if the menu took it. A menu older than 1.1.0 has no notices: then nothing happens.
local told = false
function mcm.notify(about)
    local fine, why = pcall(function() mcm.menu.notify(mcm.id, about) end)
    if not fine and not told then told = true; infinifusion.log("no notice: " .. tostring(why)) end
    return fine
end

return mcm
