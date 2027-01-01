-- The radial menu on the screen: eight wedges around the middle, which shows what is chosen. What is in it and what it does: main.lua.
-- The wedges are one picture (pictures.lua), turned to each direction. If the pictures do not work, each entry has a plain box.
-- The texts are in the font of the settings screen if skin.lua has it, or else in one borrowed from the screen.
local screen = require "screen"
local notices = require "notices"   -- how wide a text gets, in the borrowed font
local skin = require "skin"
local wheel = {}
local get, call = unreal.object.get, unreal.object.call

local MAP_UI = "/Game/Blueprints/UI/Map/WB_MapUI"
local MIDDLE = { Minimum = { X = 0.5, Y = 0.5 }, Maximum = { X = 0.5, Y = 0.5 } }
local HALF = 330                    -- half the size of the pictures, as in tools/pictures.py
local FAR = 215                     -- from the middle to the texts of an entry
wheel.DISC = 130                    -- half the size of the round part in the middle
local ROOM, WIDE = 146, 216         -- the most room for a text, in a wedge and in the middle
local SIZE, SMALL, BIG = 16, 14, 17 -- 1 is 4/3 pixels. A text that is too long gets smaller, down to LEAST, before it is cut
local LEAST = 11
local BELOW, PLATE = 352, { 250, 36 } -- a line below the wheel: how far from the middle, and the size of the plate behind it
local MARK = -7777                  -- where a new part waits. Its height is its own number, to find it again
local LOOK, TRIES = 0.05, 20
local BRASS, GOLD = { R = 0.604, G = 0.485, B = 0.198, A = 1 }, { R = 1, G = 0.807, B = 0.332, A = 1 }
local LINE, NONE = { R = 0.604, G = 0.485, B = 0.198, A = 0.95 }, { R = 0, G = 0, B = 0, A = 0 }
-- The faces. The pictures are gray, so these look about half as light.
local FACE, EMPTY, DISC = { R = 0.016, G = 0.0145, B = 0.011, A = 0.93 }, { R = 0.012, G = 0.011, B = 0.009, A = 0.5 }, { R = 0.022, G = 0.02, B = 0.015, A = 0.96 }
local CHOSEN, CHOSEN_OFF = { R = 0.42, G = 0.325, B = 0.125, A = 0.97 }, { R = 0.115, G = 0.11, B = 0.1, A = 0.94 }
local PLATE_FACE = { R = 0.0024, G = 0.0024, B = 0.0021, A = 1 }
-- An entry that cannot be used now: on a place as faint as an empty one, and gray instead of yellow when it is chosen
local FAINT, FAINT_CHOSEN = { R = 0.35, G = 0.35, B = 0.35, A = 0.75 }, { R = 0.55, G = 0.55, B = 0.55, A = 1 }
local OFF, REASON = { R = 0.397, G = 0.381, B = 0.342, A = 1 }, { R = 1, G = 0.254, B = 0.188, A = 1 }

local shown                         -- what is to be seen { entries = { [1..8] = { title =, value =, dim = } or nil }, at = the chosen one or nil, middle = { three texts, dim = the third one says why it cannot be used }, below = text or nil }
local parts                         -- the pictures { name, turn, start, definition, widgets }, nil while closed
local texts, stamps = {}, {}
local found, look, tries, painted = false, 0, 0, nil
local plain = false                 -- true: the pictures do not work
local serial = MARK
local textures = {}

local function texture(name)
    local old = textures[name]
    if old then
        local ok, there = pcall(unreal.system.IsValid, old)
        if ok and there then return old end                 -- the game throws a picture away some time after it was last shown
    end
    local bytes = {}
    local data = require("pictures")[name]
    for i = 1, #data // 2 do bytes[i] = tonumber(data:sub(2 * i - 1, 2 * i), 16) end
    local new = unreal.rendering.ImportBufferAsTexture2D(bytes)
    if not new then error("the game made no picture") end
    textures[name] = new
    return new
end

local function place_of(index)
    local angle = math.rad((index - 1) * 45)
    return math.sin(angle) * FAR, -math.cos(angle) * FAR
end

local function remove()
    for _, part in ipairs(parts or {}) do pcall(part.definition.remove, part.definition) end
    for _, text in pairs(texts) do pcall(text.remove, text) end
    parts, texts, stamps, found, painted = nil, {}, {}, false, nil
end

local function image(name, x, y, width, height, color, layer, turn)
    serial = serial - 1
    parts[#parts + 1] = { name = name, turn = turn, start = serial, x = x, y = y, width = width, height = height, layer = layer, color = color }
    local part = parts[#parts]
    part.describe = function(now)
        return { class = "/Script/UMG.Image", parent = { class = MAP_UI },
                 set = { ColorAndOpacity = now, ["RenderTransform.Translation"] = plain and { X = 0, Y = 0 } or { X = MARK, Y = part.start } },
                 slot = { Anchors = MIDDLE, Alignment = { X = 0.5, Y = 0.5 }, Position = { X = x, Y = y }, Size = { X = width, Y = height }, ZOrder = layer } }
    end
    part.definition = unreal.widget(part.describe(color))
end

local function make()
    remove()
    parts, look, tries, found = {}, LOOK, 0, plain
    for index = 1, 8 do
        local x, y = place_of(index)
        if plain then image("box", x, y, 164, 96, EMPTY, 91) else image("wedge", 0, 0, HALF * 2, HALF * 2, EMPTY, 91, (index - 1) * 45) end
    end
    if plain then image("box", 0, 0, 240, 130, FACE, 91)
    else
        image("disc", 0, 0, HALF * 2, HALF * 2, DISC, 92)
        image("lines", 0, 0, HALF * 2, HALF * 2, LINE, 93)
        image("glow", 0, 0, HALF * 2, HALF * 2, LINE, 90)
    end
    if shown.below then
        image("box", 0, BELOW, PLATE[1], PLATE[2], BRASS, 91); parts.edge = parts[#parts]
        image("box", 0, BELOW, PLATE[1] - 2, PLATE[2] - 2, PLATE_FACE, 92); parts.plate = parts[#parts]
    end
end

-- Makes one picture that is not there yet, so that not all of them hold the game in the same frame. false if there was none to make.
local function prepare()
    for _, part in ipairs(parts) do
        local old = textures[part.name]
        local ok, there = pcall(unreal.system.IsValid, old)
        if part.name ~= "box" and not (old and ok and there) then texture(part.name); return true end
    end
    return false
end

local function find()
    local places = {}
    for _, part in ipairs(parts) do part.widgets = {}; places[part.start] = part end
    for _, window in ipairs(unreal.widget.GetAllWidgetsOfClass(MAP_UI .. ".WB_MapUI_C", false)) do
        for _, widget in ipairs(call(get(get(window, "WidgetTree"), "RootWidget"), "GetAllChildren")) do
            local ok, at = pcall(get, widget, "RenderTransform.Translation")
            local part = ok and type(at) == "table" and at.X == MARK and places[math.floor(at.Y + 0.5)]
            if part then part.widgets[#part.widgets + 1] = widget end
        end
    end
    for _, part in ipairs(parts) do if #part.widgets == 0 then return false end end
    for _, part in ipairs(parts) do
        for _, widget in ipairs(part.widgets) do
            if part.name ~= "box" then call(widget, "SetBrushFromTexture", texture(part.name), false) end
            if part.turn then call(widget, "SetRenderTransformAngle", part.turn) end
            call(widget, "SetRenderTranslation", { X = 0, Y = 0 })
        end
    end
    return true
end

local function ready(seconds)
    if found then return true end
    if not plain then
        local ok, more = pcall(prepare)
        if ok and more then return false end
    end
    look = look - seconds
    if look > 0 then return false end
    look, tries = LOOK, tries + 1
    local ok, now = pcall(find)
    if ok and now then found = true; return true end
    if ok and tries < TRIES then return false end
    infinifusion.log("radial menu: plain boxes instead of the pictures" .. (ok and "" or ": " .. tostring(now)))
    plain = true
    make()
    return true
end

local function wide(text, size) return (skin.on and skin.width or notices.wide)(text, size) end

local function small_enough(text, size, room)
    while size > LEAST and wide(text, size) > room do size = size - 1 end
    return size
end

-- A text in one line, smaller if it is long: { text, size, color }.
local function line(text, size, room, color)
    size = small_enough(text, size, room)
    return { (skin.on and skin.fit or notices.fit)(text, size, room), size, color }
end

-- A title in one or two lines of the same size.
local function split(text, size, room, color)
    if wide(text, size) <= room then return { { text, size, color } } end
    local best, least
    for space in text:gmatch("() ") do
        local longer = math.max(wide(text:sub(1, space - 1), size), wide(text:sub(space + 1), size))
        if not least or longer < least then best, least = space, longer end
    end
    if not best then return { line(text, size, room, color) } end
    local first, second = text:sub(1, best - 1), text:sub(best + 1)
    size = math.min(small_enough(first, size, room), small_enough(second, size, room))
    return { line(first, size, room, color), line(second, size, room, color) }
end

local function write(key, x, y, text, size, color)
    local stamp = text .. "|" .. size .. "|" .. y .. "|" .. color.R .. "|" .. color.B .. "|" .. color.A
    if stamps[key] == stamp then return end
    local set
    if skin.on then set = screen.letters(text, size, color, 2)
    else
        set = { Text = text, ["Font.Size"] = size, ColorAndOpacity = { SpecifiedColor = color } }
        local font = screen.font()
        if font then set["Font.FontObject"], set["Font.TypefaceFontName"] = font.object, font.face end
    end
    local description = { class = "/Script/UMG.TextBlock", parent = { class = MAP_UI }, set = set,
                          slot = { Anchors = MIDDLE, Alignment = { X = 0.5, Y = 0.5 }, Position = { X = x, Y = y }, AutoSize = true, ZOrder = 94 } }
    if texts[key] then texts[key]:replace(description) else texts[key] = unreal.widget(description) end
    stamps[key] = stamp
end

-- Lines below each other, together in the middle of a place. lines: { { text, size, color }, ... }, at most five.
local function lines_at(key, x, y, lines, step)
    for i = 1, 5 do
        local line, name = lines[i], key .. " " .. i
        if line then write(name, x, y + (i - (#lines + 1) / 2) * step, line[1], line[2], line[3])
        elseif texts[name] then texts[name]:remove(); texts[name], stamps[name] = nil, nil end
    end
end

local function color(part, now)
    if plain and now.A > 0 then now = { R = now.R / 4, G = now.G / 4, B = now.B / 4, A = now.A } end       -- as the gray of the pictures does
    if plain then part.definition:replace(part.describe(now)); return true end
    local there = false
    for _, widget in ipairs(part.widgets) do there = pcall(call, widget, "SetColorAndOpacity", now) or there end
    return there
end

local function paint()
    for index = 1, 8 do
        local entry, mine = shown.entries[index], shown.at == index
        local back, title, value = mine and CHOSEN or FACE, mine and GOLD or skin.WHITE, mine and GOLD or BRASS
        if entry and entry.dim then
            back, title = mine and CHOSEN_OFF or EMPTY, mine and FAINT_CHOSEN or FAINT
            value = title
        end
        if not color(parts[index], entry and back or EMPTY) then return false end
        local x, y = place_of(index)
        local lines = entry and split(entry.title, SIZE, ROOM, title) or {}
        if entry and entry.value then lines[#lines + 1] = line(entry.value, SMALL, ROOM, value) end
        lines_at("entry " .. index, x, y, lines, 26)
    end
    if plain then color(parts[9], FACE) else color(parts[9], DISC); color(parts[10], LINE); color(parts[11], LINE) end
    local middle, out = shown.middle, {}
    if middle[1] then out[1] = line(middle[1], SMALL, WIDE, BRASS) end
    for _, title in ipairs(middle[2] and split(middle[2], BIG, WIDE, middle.dim and OFF or skin.WHITE) or {}) do out[#out + 1] = title end
    if middle[3] and middle.dim then for _, reason in ipairs(split(middle[3], SMALL, WIDE, REASON)) do out[#out + 1] = reason end
    elseif middle[3] then out[#out + 1] = line(middle[3], SMALL, WIDE, skin.WHITE) end
    lines_at("middle", 0, 0, out, 29)
    if parts.plate then
        color(parts.edge, shown.below and BRASS or NONE)
        color(parts.plate, shown.below and PLATE_FACE or NONE)
    end
    lines_at("below", 0, BELOW, { shown.below and line(shown.below, SMALL, PLATE[1] - 20, BRASS) }, 0)
    return true
end

function wheel.show(what)
    shown, painted = what, false
    if not parts or what.below and not parts.plate then make() end
end

function wheel.hide()
    shown = nil
    remove()
end

-- Every frame while it is open.
function wheel.tick(seconds)
    if not shown or not ready(seconds) or painted then return end
    if not paint() then make(); return end          -- the window of the field was made anew
    painted = true
end

-- The direction of a point counted from the middle, y down: 1 is up, then clockwise. With the one before, it only changes once the point is
-- clearly past the border, so that a trembling stick does not go back and forth.
local BORDER = 6                    -- degrees
function wheel.direction(x, y, before)
    local turn = math.deg(math.atan(x, -y)) % 360
    if before and math.abs((turn - (before - 1) * 45 + 180) % 360 - 180) <= 22.5 + BORDER then return before end
    return math.floor(turn / 45 + 0.5) % 8 + 1
end

return wheel
