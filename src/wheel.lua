-- The radial menu on the screen: eight wedges around the middle, which shows what is chosen. What is in it and what it does: main.lua.
-- The wedges are one picture (pictures.lua), turned to each direction. If the pictures do not work, each entry has a plain box.
local screen = require "screen"
local notices = require "notices"   -- how wide a text gets
local wheel = {}
local get, call = unreal.object.get, unreal.object.call

local MAP_UI = "/Game/Blueprints/UI/Map/WB_MapUI"
local MIDDLE = { Minimum = { X = 0.5, Y = 0.5 }, Maximum = { X = 0.5, Y = 0.5 } }
local HALF = 304                    -- half the size of the pictures, as in tools/pictures.py
local FAR = 222                     -- from the middle to the texts of an entry
wheel.DISC = 128                    -- half the size of the round part in the middle
local ROOM, WIDE = 146, 216         -- the most room for a text, in a wedge and in the middle
local SIZE, SMALL, BIG = 16, 14, 17 -- 1 is 4/3 pixels. A text that is too long gets smaller, down to LEAST, before it is cut
local LEAST = 11
local BELOW, PLATE = 334, { 250, 36 } -- a line below the wheel: how far from the middle, and the size of the plate behind it
local MARK = -7777                  -- where a new part waits. Its height is its own number, to find it again
local LOOK, TRIES = 0.05, 20
local GOLD, LINE = { R = 0.807, G = 0.604, B = 0.275, A = 0.96 }, { R = 0.624, G = 0.423, B = 0.138, A = 0.7 }
local DARK, EMPTY = { R = 0.004, G = 0.004, B = 0.003, A = 0.86 }, { R = 0.004, G = 0.004, B = 0.003, A = 0.42 }
local NONE = { R = 0, G = 0, B = 0, A = 0 }
local INK, INK_VALUE, VALUE = { R = 0.014, G = 0.008, B = 0.002, A = 1 }, { R = 0.069, G = 0.036, B = 0.003, A = 1 }, { R = 0.807, G = 0.604, B = 0.275, A = 1 }
-- An entry that cannot be used now: as faint as an empty place, and gray instead of gold when it is chosen
local FAINT, CHOSEN, CHOSEN_INK = { R = 0.539, G = 0.539, B = 0.539, A = 0.5 }, { R = 0.266, G = 0.254, B = 0.223, A = 0.75 }, { R = 0.012, G = 0.011, B = 0.009, A = 0.85 }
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
    for pair in require("pictures")[name]:gmatch("%x%x") do bytes[#bytes + 1] = tonumber(pair, 16) end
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
        if plain then image("box", x, y, 164, 96, EMPTY, 90) else image("wedge", 0, 0, HALF * 2, HALF * 2, EMPTY, 90, (index - 1) * 45) end
    end
    if plain then image("box", 0, 0, 240, 130, DARK, 90)
    else
        image("disc", 0, 0, HALF * 2, HALF * 2, DARK, 90)
        image("line", 0, 0, HALF * 2, HALF * 2, LINE, 91)
    end
    if shown.below then image("box", 0, BELOW, PLATE[1], PLATE[2], DARK, 90); parts.plate = parts[#parts] end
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

local function small_enough(text, size, room)
    while size > LEAST and notices.wide(text, size) > room do size = size - 1 end
    return size
end

-- A text in one line, smaller if it is long: { text, size, color }.
local function line(text, size, room, color)
    size = small_enough(text, size, room)
    return { notices.fit(text, size, room), size, color }
end

-- A title in one or two lines of the same size.
local function split(text, size, room, color)
    if notices.wide(text, size) <= room then return { { text, size, color } } end
    local best, least
    for space in text:gmatch("() ") do
        local longer = math.max(notices.wide(text:sub(1, space - 1), size), notices.wide(text:sub(space + 1), size))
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
    local set, font = { Text = text, ["Font.Size"] = size, ColorAndOpacity = { SpecifiedColor = color } }, screen.font()
    if font then set["Font.FontObject"], set["Font.TypefaceFontName"] = font.object, font.face end
    local description = { class = "/Script/UMG.TextBlock", parent = { class = MAP_UI }, set = set,
                          slot = { Anchors = MIDDLE, Alignment = { X = 0.5, Y = 0.5 }, Position = { X = x, Y = y }, AutoSize = true, ZOrder = 92 } }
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
    if plain then part.definition:replace(part.describe(now)); return true end
    local there = false
    for _, widget in ipairs(part.widgets) do there = pcall(call, widget, "SetColorAndOpacity", now) or there end
    return there
end

local function paint()
    for index = 1, 8 do
        local entry, mine = shown.entries[index], shown.at == index
        local back, title, value = mine and GOLD or DARK, mine and INK or screen.WHITE, mine and INK_VALUE or VALUE
        if entry and entry.dim then
            back, title = mine and CHOSEN or EMPTY, mine and CHOSEN_INK or FAINT
            value = title
        end
        if not color(parts[index], entry and back or EMPTY) then return false end
        local x, y = place_of(index)
        local lines = entry and split(entry.title, SIZE, ROOM, title) or {}
        if entry and entry.value then lines[#lines + 1] = line(entry.value, SMALL, ROOM, value) end
        lines_at("entry " .. index, x, y, lines, 26)
    end
    if not plain then color(parts[9], DARK); color(parts[10], LINE) end
    local middle, out = shown.middle, {}
    if middle[1] then out[1] = line(middle[1], SMALL, WIDE, VALUE) end
    for _, title in ipairs(middle[2] and split(middle[2], BIG, WIDE, middle.dim and OFF or screen.WHITE) or {}) do out[#out + 1] = title end
    if middle[3] and middle.dim then for _, reason in ipairs(split(middle[3], SMALL, WIDE, REASON)) do out[#out + 1] = reason end
    elseif middle[3] then out[#out + 1] = line(middle[3], SMALL, WIDE, screen.WHITE) end
    lines_at("middle", 0, 0, out, 29)
    if parts.plate then color(parts.plate, shown.below and DARK or NONE) end
    lines_at("below", 0, BELOW, { shown.below and line(shown.below, SMALL, PLATE[1] - 20, VALUE) }, 0)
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

-- The direction of a point counted from the middle, y down: 1 is up, then clockwise.
function wheel.direction(x, y)
    return math.floor((math.deg(math.atan(x, -y)) % 360) / 45 + 0.5) % 8 + 1
end

return wheel
