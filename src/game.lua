-- Stops the controls of the game while the screen is open. The same way as any-demon-navi, where it was confirmed in the game.
-- SetProjectIgnoreAllInput stops walking and the camera, but not buttons such as saving or the map: every frame the game
-- looks them up itself in the table in the engine's settings (ActionMappings). So the table is empty while the screen is open.
local keymap = require "keys"
local game = {}
local SETTINGS, TABLE = "/Script/Engine.Default__InputSettings", "ActionMappings"
local REASON, CURSOR = "MapPause", "SmtvvMcm"

local player_stopped                -- whose controls are stopped
local keys                          -- { size = rows before, mark = the definition that empties it, back = seconds since closing }
local help                          -- the button help has to be looked up again once the table is back. Seconds until that is given up
local icons                         -- the gamepad buttons in it while the controls are stopped { all = { { icon =, paint = its material } }, spots = { [button] = place in the picture }, pad =, kind =, again = frames, next = }
local estoma                        -- the definition that keeps the game from drawing it when Estoma Sword ends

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

-- The button help at the bottom of the screen. The game looks each button up in the table when it draws it, and it also does so while the
-- controls are stopped: when a gamepad is used after the keyboard, and when Estoma Sword ends. With the empty table every button becomes B.
-- So the place of each button in the picture is remembered before, and put back. The names have a typing error in the game itself.
local ICONS = "/Game/Blueprints/UI/ButtonHelp/NewBtnHelp/WB_BtnIcon2.WB_BtnIcon2_C"
local HELPS = "/Game/Blueprints/UI/ButtonHelp/NewBtnHelp/WB_BtnHelp2.WB_BtnHelp2_C"
local SPOT, LOOK_UP = "NumPos", "UpdatePlatfrormTexture"
local get, call = unreal.object.get, unreal.object.call

local function widgets_of(class)
    local ok, all = pcall(function() return unreal.widget.GetAllWidgetsOfClass(class, false) end)
    return ok and type(all) == "table" and all or {}
end

local function paint_of(icon) return (call(get(icon, "Image_Btn"), "GetDynamicMaterial")) end

-- Whether a gamepad was used last, and which kind. The game looks the buttons up again when one of them changes.
local function used_last()
    local _, pad = pcall(smtvv.pad.CheckGamePadUI)
    local _, kind = pcall(call, player_stopped, "GetConnectedGamepadType_ForSteam")
    return tostring(pad), tostring(kind)
end

local function remember_icons()
    icons = { all = {}, spots = {}, again = 0, next = 0 }
    icons.pad, icons.kind = used_last()
    local why
    for _, icon in ipairs(widgets_of(ICONS)) do
        local ok, message = pcall(function()
            call(icon, LOOK_UP)
            local paint, button = paint_of(icon), tostring(get(icon, "BtnIconType"))
            local at = call(paint, "K2_GetVectorParameterValue", SPOT)
            icons.spots[button] = { R = at.R, G = at.G, B = 0, A = 1 }
            icons.all[#icons.all + 1] = { icon = icon, paint = paint, button = button }
        end)
        if not ok then why = message end
    end
    if why then infinifusion.log("button help: cannot remember a button: " .. tostring(why)) end
end

local function put_icons_back()
    for _, one in ipairs(icons.all) do
        pcall(function()
            call(one.icon, LOOK_UP)         -- now the game has noticed the gamepad and does not look them up again by itself
            one.paint, one.button = paint_of(one.icon), tostring(get(one.icon, "BtnIconType"))
            if icons.spots[one.button] then call(one.paint, "SetVectorParameterValue", SPOT, icons.spots[one.button]) end
        end)
    end
end

-- In every frame while the table is empty. Besides the changes it looks at one button after the other, for what else may draw them.
local function keep_icons()
    if #icons.all == 0 then return end
    local pad, kind = used_last()
    if pad ~= icons.pad or kind ~= icons.kind then icons.pad, icons.kind, icons.again = pad, kind, 3 end
    if icons.again == 0 then
        icons.next = icons.next % #icons.all + 1
        local one = icons.all[icons.next]
        local there, at = pcall(call, one.paint, "K2_GetVectorParameterValue", SPOT)
        local spot = icons.spots[one.button]
        if there and at and spot and math.abs(at.R - spot.R) + math.abs(at.G - spot.G) > 0.001 then
            icons.again = 1
            if not icons.told then icons.told = true; infinifusion.log("button help: the game drew it again while the buttons were stopped") end
        end
    end
    if icons.again > 0 then icons.again = icons.again - 1; put_icons_back() end
end

local function hold_estoma()
    if estoma then return end
    pcall(function()
        local map = smtvv.common.GetMapCommon()
        if get(map, "EstomaButtonHelpView") == true then estoma = unreal.object { object = map, set = { EstomaButtonHelpView = false } } end
    end)
end

-- The table is back: everything is looked up once more, and the game may draw it by itself again.
local function repair_help()
    help = nil
    for _, icon in ipairs(widgets_of(ICONS)) do pcall(call, icon, LOOK_UP) end
    for _, one in ipairs(widgets_of(HELPS)) do pcall(call, one, "ReloadKeyboardText") end
    if estoma then pcall(estoma.remove, estoma); estoma = nil end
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
        help = nil
        remember_icons()
        hold_estoma()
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
        help, icons = 3, nil
        try("buttons", keys.mark.remove, keys.mark)
    end
    try("resume", unreal.object.call, player_stopped, "SetProjectIgnoreAllInput", false, REASON)
    try("cursor", smtvv.show_mouse_cursor.PopShowMouseCursor, CURSOR)
    player_stopped = nil
end

-- The table comes back a little after the definition is removed. If not within 1 second, read it from the options.
function game.check(seconds)
    if help and not keys then       -- a frame after the table was seen to be back
        help = help - seconds
        if (table_size() or 0) > 0 or help <= 0 then repair_help() end
    end
    if icons then keep_icons() end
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
