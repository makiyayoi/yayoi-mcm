-- Puts boxes and texts on the screen of the field (WB_MapUI).
-- Positions count from the middle of the screen, so other aspect ratios stay centered. A whole 16:9 screen is 1920 x 1080.
local screen = {
    WHITE = { R = 0.85, G = 0.85, B = 0.85, A = 1 },
    GOLD = { R = 1, G = 0.7, B = 0.1, A = 1 },
    KEY = { R = 0.8, G = 0.6, B = 0.25, A = 1 },         -- the keys in the key hints
    LINE = { R = 0.3, G = 0.3, B = 0.3, A = 1 },         -- lines
    DARK = { R = 0.01, G = 0.01, B = 0.01, A = 1 },      -- background of the list of choices, covers the texts behind it
    GREEN = { R = 0.3, G = 1, B = 0.5, A = 1 },          -- the chosen row in a long list
    DIM = { R = 0.15, G = 0.15, B = 0.15, A = 1 },      -- items that cannot be selected
    RED = { R = 1, G = 0.25, B = 0.2, A = 1 },          -- mistakes in a registration
    GRAY = { R = 0.55, G = 0.55, B = 0.55, A = 1 },
}
local MIDDLE = { Minimum = { X = 0.5, Y = 0.5 }, Maximum = { X = 0.5, Y = 0.5 } }
local MAP_UI = { class = "/Game/Blueprints/UI/Map/WB_MapUI" }

local widgets, shown = {}, {}
local font                          -- a font of the game that has Japanese. nil before looking for it

local dressed                       -- the font of the game's own look { font =, above = how far its letters reach above the line }, or nil for the plain look
screen.failed = nil                 -- why a part with a picture could not be made

function screen.forget_font() font = nil end
function screen.dress(how) dressed, screen.failed = how, nil end

-- Looks for a Japanese text on the screen and borrows its font. The standard one if there is none.
local function find_font()
    font = false
    local ok, texts = pcall(unreal.object.find, { class = "/Script/UMG.TextBlock" })
    if not ok then return end
    for i = 1, math.min(#texts, 300) do
        local got, text = pcall(unreal.object.get, texts[i], "Text")
        if got and type(text) == "table" then text = text.value or text.source end
        if got and type(text) == "string" and text:find("[\227-\237]") then
            local a, object = pcall(unreal.object.get, texts[i], "Font.FontObject")
            local b, face = pcall(unreal.object.get, texts[i], "Font.TypefaceFontName")
            if a and object then font = { object = object, face = b and face or nil }; return end
        end
    end
end

-- The font to write with, { object =, face = } or false for the standard one. Looks again if the game has thrown it away.
function screen.font()
    if font then
        local ok, there = pcall(unreal.system.IsValid, font.object)
        if ok and not there then font = nil end
    end
    if font == nil then find_font() end
    return font
end

local function put(key, description, stamp)
    if shown[key] == stamp then return end
    if widgets[key] then widgets[key]:replace(description) else widgets[key] = unreal.widget(description) end
    shown[key] = stamp
end

-- Cuts text to limit, counting narrow characters as 1 and wide ones as 2. Gives the rest too.
function screen.cut(text, limit)
    local width = 0
    for place, code in utf8.codes(text, true) do
        width = width + (code < 0x2000 and 1 or 2)
        if width > limit then return text:sub(1, place - 1), text:sub(place) end
    end
    return text, ""
end

local cut = screen.cut

-- Gives the lines of text wrapped at limit. English and the like break between words.
function screen.wrap(text, limit)
    local lines = {}
    for whole in (text .. "\n"):gmatch("(.-)\n") do
        local line = whole
        while line ~= "" do
            local head, rest = cut(line, limit)
            local space = rest ~= "" and not rest:find("^ ") and head:match("^.*() ")
            if space and space > #head // 2 then head, rest = head:sub(1, space - 1), head:sub(space + 1) .. rest end
            lines[#lines + 1] = head
            line = rest:gsub("^ +", "")
        end
    end
    return lines
end

-- layer is the stacking order, larger is in front.
function screen.box(key, x, y, width, height, color, layer)
    put(key, { class = "/Script/UMG.Image", parent = MAP_UI,
               set = { ColorAndOpacity = color or { R = 0, G = 0, B = 0, A = 0.8 } },
               slot = { Anchors = MIDDLE, Position = { X = x, Y = y }, Size = { X = width, Y = height }, ZOrder = layer or (color and 91 or 90) + (dressed and 10 or 0) } },
        x .. "|" .. y .. "|" .. width .. "|" .. height .. (color and "|" .. color.R .. color.B .. (color.A or 1) or ""))
end

function screen.write(key, x, y, text, size, color, limit, layer)
    if text == "" and not widgets[key] then return end
    local head, rest = cut(text, limit)
    if rest ~= "" then text = cut(text, limit - 3) .. "..." end
    if dressed then
        put(key, { class = "/Script/UMG.TextBlock", parent = MAP_UI, set = screen.letters(text, size, color, color.R == 1 and 2 or 1),
                   slot = { Anchors = MIDDLE, Position = { X = x, Y = y + math.floor((1 - dressed.above) * size * 4 / 3 + 0.5) }, AutoSize = true, ZOrder = layer or 101 } },
            text .. "|" .. size .. "|" .. color.R .. color.B .. "|" .. x .. "|" .. y)
        return
    end
    if font == nil then find_font() end
    local set = { Text = text, ["Font.Size"] = size, ColorAndOpacity = { SpecifiedColor = color } }
    if font then
        set["Font.FontObject"] = font.object
        if font.face then set["Font.TypefaceFontName"] = font.face end
    end
    put(key, { class = "/Script/UMG.TextBlock", parent = MAP_UI, set = set,
               slot = { Anchors = MIDDLE, Position = { X = x, Y = y }, AutoSize = true, ZOrder = layer or 91 } },
        text .. "|" .. color.R .. color.B .. "|" .. x .. "|" .. y)
end

-- What a text of the game's own look gets.
function screen.letters(text, size, color, outline)
    return { Text = text, ["Font.Size"] = size, ["Font.FontObject"] = dressed.font.object, ["Font.TypefaceFontName"] = dressed.font.face,
             ["Font.OutlineSettings.OutlineSize"] = outline, ColorAndOpacity = { SpecifiedColor = color } }
end

-- A text around a point, only in the game's own look.
function screen.middle(key, x, y, text, size, color, layer)
    if text == "" and not widgets[key] then return end
    y = y + math.floor((0.88 - dressed.above) * size * 4 / 3 + 0.5)
    put(key, { class = "/Script/UMG.TextBlock", parent = MAP_UI, set = screen.letters(text, size, color, 2),
               slot = { Anchors = MIDDLE, Alignment = { X = 0.5, Y = 0.5 }, Position = { X = x, Y = y }, AutoSize = true, ZOrder = layer } },
        text .. "|" .. size .. "|" .. color.R .. color.B .. "|" .. x .. "|" .. y)
end

-- A part with a picture of the game. set is what it gets, stamp what tells it from another one at the same place.
function screen.picture(key, x, y, width, height, set, layer, stamp)
    local ok, why = pcall(put, key, { class = "/Script/UMG.Image", parent = MAP_UI, set = set,
        slot = { Anchors = MIDDLE, Position = { X = x, Y = y }, Size = { X = width, Y = height }, ZOrder = layer } },
        x .. "|" .. y .. "|" .. width .. "|" .. height .. "|" .. stamp)
    if not ok then screen.failed = key .. ": " .. tostring(why) end
end

-- Removes the one of this name.
function screen.take(key)
    if widgets[key] then widgets[key]:remove(); widgets[key], shown[key] = nil, nil end
end

function screen.count()
    local count = 0
    for _ in pairs(widgets) do count = count + 1 end
    return count
end

-- Removes what has a name that matches pattern.
function screen.remove(pattern)
    for key, widget in pairs(widgets) do
        if key:find(pattern) then widget:remove(); widgets[key], shown[key] = nil, nil end
    end
end

function screen.clear()
    local old = widgets
    widgets, shown = {}, {}
    for _, widget in pairs(old) do pcall(widget.remove, widget) end
end

-- Roughly how wide a text is. Size 1 is 4/3 pixels, and a narrow character is half as wide.
function screen.width(text, size)
    local count = 0
    for _, code in utf8.codes(text, true) do count = count + (code < 0x2000 and 1 or 2) end
    return count * size * 2 / 3
end

-- Half the width of the screen. 960 on 16:9.
function screen.half_width()
    local ok, half = pcall(function() return unreal.widget_layout.GetViewportSize().X / unreal.widget_layout.GetViewportScale() / 2 end)
    return ok and half > 0 and half or 960
end

-- Where the mouse is, counted from the middle of the screen.
function screen.mouse(player)
    local ok, x, y = unreal.widget_layout.GetMousePositionScaledByDPI(player)
    if not ok then return nil end
    local size, scale = unreal.widget_layout.GetViewportSize(), unreal.widget_layout.GetViewportScale()
    return x - size.X / scale / 2, y - size.Y / scale / 2
end

return screen
