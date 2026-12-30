-- Short notices at the upper right of the field, for all mods: at most three below each other, each goes away by itself.
-- How a mod sends one: docs/API.md, "Notices". Here is only what is on the screen, main.lua reads what the mods give.
local screen = require "screen"
local notices = {}
local get, call = unreal.object.get, unreal.object.call

local MAP_UI = "/Game/Blueprints/UI/Map/WB_MapUI"
local PARTY = "/Game/Blueprints/UI/PartyPanel/BP_MapCharaPanelCtrl.BP_MapCharaPanelCtrl_C"
local MOST = 3
local TOP, BOTTOM = 232, 990        -- below the Magatsuhi gauge, above the key hints
local EDGE, GAP, FADE = 42, 30, 130 -- room at the right, between the two columns, and at the left where the band fades
local LEAST, LONGEST = 400, 1000    -- width of a band, and the most room for its texts
local HEAD, STEP, ROOM, BETWEEN = 23, 26, 8, 8     -- height of the heading and of a line, room above and below, room between two notices
local SIZE, HEAD_SIZE = 15, 12
local ASIDE = 375                   -- how far they move to the left while the party is shown there. It is in a window in front of this one
local SECONDS, COME = 0.2, 36       -- how long a notice takes to come or go, and from how far
local MARK = -8888                  -- where a new part waits. Its height is its own number, to find it again
local LOOK, TRIES = 0.05, 20
local TITLE, SHADOW = { R = 0.807, G = 0.604, B = 0.275, A = 1 }, { R = 0, G = 0, B = 0, A = 0.8 }
local BAND, LINE = { R = 0.004, G = 0.004, B = 0.003, A = 0.88 }, { R = 0.624, G = 0.423, B = 0.138, A = 0.66 }
local PLAIN_BAND = { R = 0.004, G = 0.004, B = 0.003, A = 0.7 }
notices.COLORS = { white = screen.WHITE, gold = { R = 1, G = 0.716, B = 0.223, A = 1 }, blue = { R = 0.423, G = 0.791, B = 1, A = 1 },
                   green = screen.GREEN, red = screen.RED, gray = screen.GRAY }
-- A PNG file in hexadecimal: white, 64 x 4, clear at the left and full at the right. Stretched over the band.
local FADING = "89504e470d0a1a0a0000000d49484452000000400000000408060000003ea039a40000009c4944415478daedd02d6b42610080d1ab43860c048360585831582c168bc56431994c26d3d2d292c9643299964c2b4b4b168bc96231580c068341100411641faf27dc7fe17de0fc81270a2144b114691ec8f048962772e42950e499174a94a950a5469d064d5ab4e9d0a5c72b6fbcd367c09011633e98f0c917df4c993167c192156b366cd9b1e7c09113672e5cf9e1973ffe435c940c4806dcf7801be8837cea859cca100000000049454e44ae426082"

local list = {}                     -- from the top: { key, title, lines, seconds, left, parts, found, height, y, seen = 0..1, going }
local serial = MARK
local moving = true                 -- false: the parts cannot be found, so they are just put where they belong
local fading                        -- the picture, false if the game makes none
local aside, party, wait = 0, nil, 0
local slow                          -- { left, most }: the longest frame after a notice was made, for the log

local function picture()
    if fading == false then return nil end
    if fading then
        local ok, there = pcall(unreal.system.IsValid, fading)
        if ok and there then return fading end
    end
    local ok, new = pcall(function()
        local bytes = {}
        for pair in FADING:gmatch("%x%x") do bytes[#bytes + 1] = tonumber(pair, 16) end
        return unreal.rendering.ImportBufferAsTexture2D(bytes)
    end)
    if not ok or not new then infinifusion.log("notices: no picture for the band: " .. tostring(new)); fading = false; return nil end
    fading = new
    return new
end

-- How wide a text gets, in pixels. By the widest of the game's fonts for all languages, so that the two columns never touch.
local function wide(text, size)
    local sum = 0
    for _, code in utf8.codes(text, true) do
        local char = code < 128 and string.char(code)
        sum = sum + (not char and (code < 0x370 and 0.8 or 1) or char:find("[ijl]") and 0.35 or char:find("[ !'(),.:;I%[%]f]") and 0.45
            or char:find("[ACGKNRUVX]") and 0.85 or char:find("[#&DHOQw]") and 0.95 or char:find("[%%@MWm]") and 1.1 or 0.72)
    end
    return sum * size * 4 / 3
end

-- The text, or as much of it as there is room for.
local function fit(text, size, room)
    if wide(text, size) <= room then return text end
    local place = 1
    for next in utf8.codes(text, true) do
        if wide(text:sub(1, next - 1) .. "...", size) > room then break end
        place = next
    end
    return text:sub(1, place - 1) .. "..."
end

notices.wide, notices.fit = wide, fit      -- for the radial menu too

-- The parts of a notice, placed from its upper right corner.
local function parts_of(one)
    local out, labels, whole, values = {}, 0, 0, 0
    for _, line in ipairs(one.lines) do
        if line.value then values = math.max(values, wide(line.value, SIZE)) end
    end
    for _, line in ipairs(one.lines) do
        line.title = fit(line.title, SIZE, line.value and LONGEST - GAP - values or LONGEST)
        local width = wide(line.title, SIZE)
        if line.value then labels = math.max(labels, width) else whole = math.max(whole, width) end
    end
    if one.title then one.title = fit(one.title, HEAD_SIZE, LONGEST) end
    local inner = math.max(whole, labels + (values > 0 and GAP or 0) + values, one.title and wide(one.title, HEAD_SIZE) or 0)
    local width = math.max(LEAST, FADE + inner + EDGE)
    inner = width - FADE - EDGE
    one.height = ROOM * 2 + (one.title and HEAD or 0) + STEP * #one.lines
    local function text(what, x, y, size, color, right)
        out[#out + 1] = { class = "/Script/UMG.TextBlock", x = x, y = y, to = { X = right and 1 or 0, Y = 0.5 },
                          set = { Text = what, ["Font.Size"] = size, ColorAndOpacity = { SpecifiedColor = color }, ShadowOffset = { X = 1.5, Y = 1.5 }, ShadowColorAndOpacity = SHADOW } }
    end
    local image = moving and picture()          -- it can only be given to a part that is found
    out[1] = { class = "/Script/UMG.Image", x = 0, y = 0, to = { X = 1, Y = 0 }, size = { X = width, Y = one.height }, set = { ColorAndOpacity = image and BAND or PLAIN_BAND }, picture = image }
    out[2] = { class = "/Script/UMG.Image", x = 0, y = one.height - 2, to = { X = 1, Y = 0 }, size = { X = width, Y = 2 }, set = { ColorAndOpacity = LINE }, picture = image }
    local y = ROOM
    if one.title then text(one.title, -EDGE - inner, y + HEAD / 2 - 1, HEAD_SIZE, TITLE); y = y + HEAD end
    for _, line in ipairs(one.lines) do
        text(line.title, -EDGE - inner, y + STEP / 2, SIZE, line.color)
        if line.value then text(line.value, -EDGE, y + STEP / 2, SIZE, line.color, true) end
        y = y + STEP
    end
    return out
end

local function describe(part, at, seen)
    local set = {}
    for name, value in pairs(part.set) do set[name] = value end
    if part.class:find("TextBlock") then
        local font = screen.font()
        if font then set["Font.FontObject"], set["Font.TypefaceFontName"] = font.object, font.face end
    end
    set["RenderTransform.Translation"], set.RenderOpacity = at, seen
    return { class = part.class, parent = { class = MAP_UI }, set = set,
             slot = { Anchors = { Minimum = { X = 1, Y = 0 }, Maximum = { X = 1, Y = 0 } }, Alignment = part.to, Position = { X = part.x, Y = TOP + part.y },
                      Size = part.size, AutoSize = not part.size, ZOrder = part.size and 80 or 81 } }
end

local function remove(parts)
    for _, part in ipairs(parts or {}) do pcall(part.definition.remove, part.definition) end
end

local function make(one)
    remove(one.parts)
    one.parts, one.found, one.tries, one.look, one.drawn = parts_of(one), not moving, 0, LOOK, nil
    for _, part in ipairs(one.parts) do
        serial = serial - 1
        part.start = serial
        part.definition = unreal.widget(describe(part, moving and { X = MARK, Y = serial } or { X = -aside, Y = one.y }, moving and 0 or 1))
    end
    slow = slow or { left = 0.5, most = 0 }
end

local function find(one)
    local places = {}
    for _, part in ipairs(one.parts) do part.widgets = {}; places[part.start] = part end
    for _, window in ipairs(unreal.widget.GetAllWidgetsOfClass(MAP_UI .. ".WB_MapUI_C", false)) do
        for _, widget in ipairs(call(get(get(window, "WidgetTree"), "RootWidget"), "GetAllChildren")) do
            local ok, at = pcall(get, widget, "RenderTransform.Translation")
            local part = ok and type(at) == "table" and at.X == MARK and places[math.floor(at.Y + 0.5)]
            if part then part.widgets[#part.widgets + 1] = widget end
        end
    end
    for _, part in ipairs(one.parts) do if #part.widgets == 0 then return false end end
    for _, part in ipairs(one.parts) do
        for _, widget in ipairs(part.picture and part.widgets or {}) do call(widget, "SetBrushFromTexture", part.picture, false) end
    end
    return true
end

-- The parts are there a moment after they are made.
local function ready(one, seconds)
    if one.found then return true end
    one.look = one.look - seconds
    if one.look > 0 then return false end
    one.look, one.tries = LOOK, one.tries + 1
    local ok, now = pcall(find, one)
    if ok and now then
        one.found = true
        remove(one.old)
        one.old = nil
        return true
    end
    if ok and one.tries < TRIES then return false end
    infinifusion.log("notices: the parts are not found, shown without moving" .. (ok and "" or ": " .. tostring(now)))
    moving = false
    for _, other in ipairs(list) do make(other); remove(other.old); other.old = nil end
    return true
end

local function draw(one)
    local x, y, seen = COME * (1 - one.seen) - aside, one.y, one.seen
    if not moving then x, seen = -aside, seen > 0.5 and 1 or 0 end
    local stamp = ("%.1f %.1f %.2f %d"):format(x, y, seen, moving and one.left * 2 // 1 or 0)     -- now and then also without a change, to see whether it is still there
    if one.drawn == stamp then return end
    one.drawn = stamp
    if not moving then
        for _, part in ipairs(one.parts) do part.definition:replace(describe(part, { X = x, Y = y }, seen)) end
        return
    end
    local there = false
    for _, part in ipairs(one.parts) do
        for _, widget in ipairs(part.widgets) do
            if pcall(call, widget, "SetRenderTranslation", { X = x, Y = y }) then there = true; pcall(call, widget, "SetRenderOpacity", seen) end
        end
    end
    if not there then make(one) end                 -- the window of the field was made anew
end

-- Whether the game shows the party on the right. It does so 0.3 seconds after the player stops, or always, as set in the options.
local function party_shown()
    local ok, shown = pcall(function()
        if party then
            local fine, now = pcall(get, party, "IsDispOn")
            if fine then return now == true end
            party = nil
        end
        for _, path in ipairs(unreal.object.find { class = PARTY }) do party = path end
        return party ~= nil and get(party, "IsDispOn") == true
    end)
    return ok and shown
end

-- one: { key = who sent it and its name, or nil, title = , lines = { { title =, value =, color = }, ... }, seconds = }
function notices.add(one)
    one.left, one.seen = one.seconds, 0
    if one.key then
        for i, other in ipairs(list) do
            if other.key == one.key and not other.going then           -- the same one with other texts
                one.y, one.seen = other.y, other.seen
                one.old = other.parts or {}
                for _, part in ipairs(other.old or {}) do table.insert(one.old, part) end
                list[i] = one
                return
            end
        end
    end
    list[#list + 1] = one
end

function notices.clear()
    for _, one in ipairs(list) do remove(one.parts); remove(one.old) end
    list = {}
end

function notices.any() return #list > 0 end

-- Every frame. hold: the player does something else now, so they are not shown and their time does not run.
function notices.tick(seconds, hold)
    if slow then
        slow.left, slow.most = slow.left - seconds, math.max(slow.most, seconds)
        if slow.left <= 0 then infinifusion.log(("notices: longest frame %.0f ms"):format(slow.most * 1000)); slow = nil end
    end
    if #list == 0 then aside = 0; return end
    if not hold then
        wait = wait - seconds
        if wait <= 0 then
            wait = 0.1
            notices.away = party_shown() and ASIDE or 0
        end
    end
    local part = math.min(1, seconds * 14)
    aside = not moving and (notices.away or 0) or aside + ((notices.away or 0) - aside) * part
    if math.abs(aside - (notices.away or 0)) < 1 then aside = notices.away or 0 end

    -- too many, or too high together: the oldest one goes
    local count, height = 0, 0
    for i = #list, 1, -1 do
        local one = list[i]
        if not one.going then
            count, height = count + 1, height + ROOM * 2 + (one.title and HEAD or 0) + STEP * #one.lines + BETWEEN
            if count > MOST or count > 1 and TOP + height > BOTTOM then one.going = true end
        end
    end
    local y = 0
    for _, one in ipairs(list) do
        if not one.y then one.y = y end
        one.y = moving and math.abs(one.y - y) > 1 and one.y + (y - one.y) * part or y
        if not one.going then y = y + ROOM * 2 + (one.title and HEAD or 0) + STEP * #one.lines + BETWEEN end
    end
    local kept = {}
    for _, one in ipairs(list) do
        if not one.parts and not hold and not one.going then make(one) end
        local step = seconds / SECONDS
        if one.parts and (hold or one.going) then one.seen = math.max(0, one.seen - step)
        elseif one.parts and ready(one, seconds) then
            one.seen, one.left = math.min(1, one.seen + step), one.left - seconds
            if one.left <= 0 then one.going = true end
        end
        if one.parts and one.found then draw(one) end
        if one.going and (one.seen == 0 or not one.found) then remove(one.parts); remove(one.old) else kept[#kept + 1] = one end
    end
    list = kept
end

return notices
