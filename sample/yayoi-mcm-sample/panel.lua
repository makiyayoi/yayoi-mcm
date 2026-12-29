-- An own screen, opened from an item of the type "screen". Most mods do not need this: try the items "page" and "list" first.
-- What an own screen has to do itself: stop the controls of the game, draw, read the keys, and give everything back however it ends.
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 makiyayoi
local panel = {}
local SETTINGS, REASON, CURSOR = "/Script/Engine.Default__InputSettings", "MapPause", "YayoiMcmSample"
local MIDDLE = { Minimum = { X = 0.5, Y = 0.5 }, Maximum = { X = 0.5, Y = 0.5 } }
local MAP_UI = { class = "/Game/Blueprints/UI/Map/WB_MapUI" }
local wanted                        -- what panel.open got, until the next frame
local open                          -- while it is open: { player =, key =, text =, count = }
local buttons                       -- { rows =, mark =, back = seconds since closing } until the buttons of the game are back
local widgets = {}

local function try(what, ...)
    local ok, message = pcall(...)
    if not ok then infinifusion.log(what .. ": " .. tostring(message)) end
end

local function rows() return #unreal.object.get(SETTINGS, "ActionMappings") end

local function put(name, description)
    if widgets[name] then widgets[name]:replace(description) else widgets[name] = unreal.widget(description) end
end

local function draw()
    put("back", { class = "/Script/UMG.Image", parent = MAP_UI, set = { ColorAndOpacity = { R = 0, G = 0, B = 0, A = 0.8 } },
                  slot = { Anchors = MIDDLE, Position = { X = -300, Y = -80 }, Size = { X = 600, Y = 160 }, ZOrder = 90 } })
    put("text", { class = "/Script/UMG.TextBlock", parent = MAP_UI,
                  set = { Text = ("Own Screen  %d\n\nUp / Down: Change\nEsc / %s: Close"):format(open.count, open.text), ["Font.Size"] = 13 },
                  slot = { Anchors = MIDDLE, Position = { X = -270, Y = -60 }, AutoSize = true, ZOrder = 91 } })
end

local function close()
    if not open then return end
    local player = open.player
    open = nil
    for _, widget in pairs(widgets) do try("widget", widget.remove, widget) end
    widgets = {}
    if buttons then buttons.back = 0; try("buttons", buttons.mark.remove, buttons.mark) end
    try("controls", unreal.object.call, player, "SetProjectIgnoreAllInput", false, REASON)
    try("cursor", smtvv.show_mouse_cursor.PopShowMouseCursor, CURSOR)
end

local function start(player)
    open = { player = player, key = wanted.key, text = wanted.text, count = 0 }
    -- SetProjectIgnoreAllInput stops walking and the camera, but not the buttons for saving or the map:
    -- the game looks those up in this table itself, so it has to be empty meanwhile.
    try("buttons", function()
        local count = rows()
        if count > 0 then buttons = { rows = count, mark = unreal.object { object = SETTINGS, set = { ActionMappings = {} } } } end
    end)
    try("controls", unreal.object.call, player, "SetProjectIgnoreAllInput", true, REASON)
    try("cursor", smtvv.show_mouse_cursor.PushShowMouseCursor, CURSOR, true)
    draw()
end

local function on_field()
    local map = smtvv.map_data.GetMapID()
    return map >= 60 and map <= 64 and not smtvv.external_reference.BPL_IsBattleExcuting()
end

-- Call this from on_open. The menu is closed and the controls are back by then.
function panel.open(key, key_text) wanted = { key = key, text = key_text } end

infinifusion.save.loaded.on(close)

infinifusion.tick.on(function(frame)
    if buttons and buttons.back then            -- the table comes back a little later; if not, take it from the options
        buttons.back = buttons.back + frame.seconds
        if rows() >= buttons.rows then buttons = nil
        elseif buttons.back >= 1 then buttons = nil; smtvv.key_config.LoadActionAxisMapping(false) end
    end
    local player = unreal.gameplay_statics.GetPlayerController(0)
    if open and (player ~= open.player or not on_field()) then close() end      -- another map, or a battle
    if not player then wanted = nil; return end
    if wanted and not open and not buttons then
        if on_field() then start(player) end
        wanted = nil
        return
    end
    if not open then return end
    local function is(state, key) return unreal.object.call(player, state, key) end
    -- Esc and B also do something in the game, so close when they are let go
    if is("WasInputKeyJustPressed", open.key) or is("WasInputKeyJustReleased", "Escape") or is("WasInputKeyJustReleased", "Gamepad_FaceButton_Right") then close(); return end
    local step = (is("WasInputKeyJustPressed", "Up") or is("WasInputKeyJustPressed", "Gamepad_DPad_Up")) and 1
        or (is("WasInputKeyJustPressed", "Down") or is("WasInputKeyJustPressed", "Gamepad_DPad_Down")) and -1
    if step then open.count = open.count + step; draw() end
end)

return panel
