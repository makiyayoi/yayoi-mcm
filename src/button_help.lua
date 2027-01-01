-- Keeps the button help of the game at the bottom of the screen right while the table of the buttons (ActionMappings) is empty.
-- The same file is in Yayoi MCM, Demon Nicknames and Field Free Camera.
-- The game looks each button up in that table when it draws it, and it also does so while the controls are stopped: when a gamepad is used
-- after the keyboard, and when Estoma Sword ends. With the empty table every button becomes B.
-- So the place of each button in the picture is remembered before, and put back. The names have a typing error in the game itself.
local button_help = {}
local SETTINGS, TABLE = "/Script/Engine.Default__InputSettings", "ActionMappings"
local ICONS = "/Game/Blueprints/UI/ButtonHelp/NewBtnHelp/WB_BtnIcon2.WB_BtnIcon2_C"
local HELPS = "/Game/Blueprints/UI/ButtonHelp/NewBtnHelp/WB_BtnHelp2.WB_BtnHelp2_C"
local SPOT, LOOK_UP = "NumPos", "UpdatePlatfrormTexture"
local get, call = unreal.object.get, unreal.object.call

local icons                         -- while the table is empty { all = { { icon =, paint = its material, button = } }, spots = { [button] = place in the picture }, player =, pad =, kind =, again = frames, next = }
local estoma                        -- the definition that keeps the game from drawing it when Estoma Sword ends
local left                          -- seconds until looking everything up again is given up, or nil
local told = false

local function widgets_of(class)
    local ok, all = pcall(function() return unreal.widget.GetAllWidgetsOfClass(class, false) end)
    return ok and type(all) == "table" and all or {}
end

local function paint_of(icon)
    local image = get(icon, "Image_Btn")
    local ok, paint = pcall(call, image, "GetDynamicMaterial")
    return ok and paint or get(image, "Brush.ResourceObject") or error("no material", 0)
end

-- Whether a gamepad was used last, and which kind. The game looks the buttons up again when one of them changes.
local function used_last(player)
    local _, pad = pcall(function() return smtvv.pad.CheckGamePadUI() end)
    local _, kind = pcall(call, player, "GetConnectedGamepadType_ForSteam")
    return tostring(pad), tostring(kind)
end

-- Right before the table is emptied. hold: also keep the end of Estoma Sword from drawing it.
function button_help.before(player, hold)
    left = nil
    icons = { all = {}, spots = {}, player = player, again = 0, next = 0 }
    icons.pad, icons.kind = used_last(player)
    local all, why = widgets_of(ICONS), nil
    for _, icon in ipairs(all) do
        local ok, message = pcall(function()
            call(icon, LOOK_UP)             -- so that the game has noticed what is used now. Often this alone is enough
            local paint, button = paint_of(icon), tostring(get(icon, "BtnIconType"))
            local at = call(paint, "K2_GetVectorParameterValue", SPOT)
            icons.spots[button] = { R = at.R, G = at.G, B = 0, A = 1 }
            icons.all[#icons.all + 1] = { icon = icon, paint = paint, button = button }
        end)
        if not ok then why = message end
    end
    if why and not told then
        told = true
        infinifusion.log(("button help: remembered %d of %d buttons: %s"):format(#icons.all, #all, tostring(why)))
    end
    if hold and not estoma then
        pcall(function()
            local map = smtvv.common.GetMapCommon()
            if get(map, "EstomaButtonHelpView") == true then estoma = unreal.object { object = map, set = { EstomaButtonHelpView = false } } end
        end)
    end
end

local function put_back()
    for _, one in ipairs(icons.all) do
        pcall(function()
            call(one.icon, LOOK_UP)         -- now the game has noticed the gamepad and does not look them up again by itself
            one.paint, one.button = paint_of(one.icon), tostring(get(one.icon, "BtnIconType"))
            if icons.spots[one.button] then call(one.paint, "SetVectorParameterValue", SPOT, icons.spots[one.button]) end
        end)
    end
end

-- In every frame while the table is empty. Besides the changes it looks at one button after the other, for what else may draw them.
function button_help.keep()
    if not icons or #icons.all == 0 then return end
    local pad, kind = used_last(icons.player)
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
    if icons.again > 0 then icons.again = icons.again - 1; put_back() end
end

-- The table is being given back. From now on check() waits for it.
function button_help.ended() icons, left = nil, 3 end

local function let_go()
    left = nil
    if estoma then pcall(estoma.remove, estoma); estoma = nil end       -- the game may draw it by itself again
end

-- In every frame afterwards. Once the table is there, everything is looked up once more. If it does not come, another mod has emptied it
-- in the meantime, and that one looks after the button help.
function button_help.check(seconds)
    if not left then return end
    local ok, rows = pcall(get, SETTINGS, TABLE)
    if ok and type(rows) == "table" and #rows > 0 then
        for _, icon in ipairs(widgets_of(ICONS)) do pcall(call, icon, LOOK_UP) end
        for _, one in ipairs(widgets_of(HELPS)) do pcall(call, one, "ReloadKeyboardText") end
        let_go()
        return
    end
    left = left - seconds
    if left <= 0 then let_go() end
end

return button_help
