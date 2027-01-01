-- Stops the controls of the game while the screen is open. The same way as any-demon-navi, where it was confirmed in the game.
-- SetProjectIgnoreAllInput stops walking and the camera, but not buttons such as saving or the map: every frame the game
-- looks them up itself in the table in the engine's settings (ActionMappings). So the table is empty while the screen is open.
local keymap = require "keys"
local button_help = require "button_help"
local game = {}
local SETTINGS, TABLE = "/Script/Engine.Default__InputSettings", "ActionMappings"
local REASON, CURSOR = "MapPause", "SmtvvMcm"

local player_stopped                -- whose controls are stopped
local keys                          -- { size = rows before, mark = the definition that empties it, back = seconds since closing }

local function try(what, ...)
    local ok, message = pcall(...)
    if not ok then infinifusion.log(what .. ": " .. tostring(message)) end
end

local function table_size()
    local ok, rows = pcall(unreal.object.get, SETTINGS, TABLE)
    return ok and type(rows) == "table" and #rows or nil
end

-- Reads the key assignments from the options again, with the same call that the game makes when it starts.
local function reload_keys(why)
    infinifusion.log("buttons: " .. why .. ", taking them from the options")
    try("buttons", smtvv.key_config.LoadActionAxisMapping, false)
end

function game.stopped() return player_stopped end
function game.restoring() return keys ~= nil end

function game.on_field()
    local map = smtvv.map_data.GetMapID()
    return map >= 60 and map <= 64 and not smtvv.external_reference.BPL_IsBattleExcuting()
end

function game.stop(player)
    player_stopped = player
    try("buttons", function()
        local size = table_size()
        if size == 0 then           -- an earlier restore failed, so repair it here
            reload_keys("the table was empty")
            size = table_size()
        end
        if not size or size == 0 then infinifusion.log("buttons: cannot read the table"); return end
        keymap.remember(SETTINGS)
        button_help.before(player, true)
        keys = { size = size, mark = unreal.object { object = SETTINGS, set = { [TABLE] = {} } } }
    end)
    try("stop", unreal.object.call, player, "SetProjectIgnoreAllInput", true, REASON)
    try("cursor", smtvv.show_mouse_cursor.PushShowMouseCursor, CURSOR, true)
end

function game.is_stopped(player)
    local ok, yes = pcall(unreal.object.call, player, "IsProjectActionInputIgnored")
    return ok and yes
end

-- Stops the controls again if the game gave them back.
function game.keep_stopped(player)
    if not game.is_stopped(player) then
        try("stop", unreal.object.call, player, "SetProjectIgnoreAllInput", true, REASON)
    end
end

function game.resume()
    if keys and not keys.back then
        keys.back = 0
        button_help.ended()
        try("buttons", keys.mark.remove, keys.mark)
    end
    try("resume", unreal.object.call, player_stopped, "SetProjectIgnoreAllInput", false, REASON)
    try("cursor", smtvv.show_mouse_cursor.PopShowMouseCursor, CURSOR)
    player_stopped = nil
end

-- The table comes back a little after the definition is removed. If not within 1 second, read it from the options.
function game.check(seconds)
    if not keys then button_help.check(seconds) else button_help.keep() end
    if not keys or not keys.back then return end
    local size = table_size()
    if size and size >= keys.size then keys = nil; return end
    keys.back = keys.back + seconds
    if keys.back >= 1 then
        keys = nil
        reload_keys(tostring(size) .. " rows came back")
    end
end

-- Does not leave the controls stopped when the mod was reloaded with the screen open.
function game.recover(player)
    pcall(unreal.object.call, player, "SetProjectIgnoreAllInput", false, REASON)
    if game.on_field() and table_size() == 0 then reload_keys("the table was empty") end
end

local BUSY = {
    { "walking", function(player) return unreal.object.call(player, "IsProjectMoveInputIgnored") end },
    { "camera", function(player) return unreal.object.call(player, "IsProjectLookInputIgnored") end },
    { "pause", function() return unreal.gameplay_statics.IsGamePaused() end },
    { "menu", function() return smtvv.camp.IsCampOpen() end },
    { "icon help", function() return smtvv.game_data.IsBootingIconHelp() end },
}

-- nil while the player controls the character on the field, otherwise the reason (menu, conversation, battle and so on).
function game.busy(player)
    if not game.on_field() then return "not on the field" end
    for _, check in ipairs(BUSY) do
        local ok, yes = pcall(check[2], player)
        if not ok then infinifusion.log("cannot ask " .. check[1] .. ": " .. tostring(yes)) end
        if ok and yes then return check[1] end
    end
end

-- What the gamepad buttons are called. a is the bottom one, b the right one, x the left one.
local XBOX, PLAYSTATION = { a = "A", b = "B", x = "X", lb = "LB", rb = "RB" }, { a = "Cross", b = "Circle", x = "Square", lb = "L1", rb = "R1" }
local BUTTONS = { E_GAMEPAD_PS4 = PLAYSTATION, E_GAMEPAD_PS5 = PLAYSTATION, E_GAMEPAD_SWITCH = { a = "B", b = "A", x = "Y", lb = "L", rb = "R" } }

function game.button_names()
    local ok, kind = pcall(function()
        return unreal.object.call(unreal.gameplay_statics.GetPlayerController(0), "GetConnectedGamepadType_ForSteam")
    end)
    return ok and BUTTONS[tostring(kind)] or XBOX
end

return game
