-- mcm.lua: a small helper for yayoi-mcm (Yayoi MCM) 1.0.0 or newer.
-- Copy this file into the folder of your mod. You do not have to change it. How to use it: main.lua beside it.
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 makiyayoi
local mcm = { menu = infinifusion.mod("makiyayoi.yayoi-mcm") }      -- the functions of the menu itself, for what this file does not cover

local CALLED = { on_change = true, on_open = true, on_press = true, on_adjust = true }
local VALUED = { toggle = true, number = true, choice = true, key = true, list = true }

-- about: what the menu's register takes, and also
--   id                      the id in your mod.json
--   on_change(name, value)  a setting is now another one: the player changed it, or loaded a save.
--                           For a "list" that has a value of your own, also when the player chooses the same row again
--   on_open(name, pad, key, key_text)  the player chose an item of the type "screen". key opens the menu, close your screen with it too
--   on_press(name, pad)     the player chose an item of the type "button", or pressed the key of one of the type "key"
--   on_adjust(name, row, amount)  the player changed the number of a row, in an item of the type "list"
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
            if call.arguments[1] == id then fn(table.unpack(call.arguments, 2, 5)) end
        end)
    end
    pass(menu.open_screen, about.on_open)
    pass(menu.pressed, about.on_press)
    pass(menu.adjusted, about.on_adjust)
    local tried = false
    infinifusion.tick.on(function()
        if tried then return end
        tried = true
        local fine, now = pcall(menu.register, id, sent)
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
