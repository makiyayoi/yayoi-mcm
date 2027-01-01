-- The look of the game's own windows for the settings screen: its pictures, fonts and sounds, loaded from the game while it runs.
-- Only how things look is here. Where the rows are and what they do: main.lua. If anything cannot be had, main.lua draws its plain boxes.
local screen = require "screen"
local skin = { on = false }         -- on: everything was there when the screen was opened, and nothing failed since

local function rgb(r, g, b, a) return { R = r, G = g, B = b, A = a or 1 } end
-- The colors of the game's options screen and questions
skin.GOLD, skin.YELLOW, skin.BRASS = rgb(1, 0.807, 0.332), rgb(0.965, 0.638, 0.0296), rgb(0.604, 0.485, 0.198)
skin.WHITE, skin.DIM, skin.GREEN = rgb(0.871, 0.871, 0.871), rgb(0.198, 0.198, 0.198), rgb(0.314, 0.991, 0.013)
skin.ASK, skin.TRACK, skin.ARROW = rgb(0.965, 0.638, 0.0296), rgb(0.198, 0.198, 0.198), rgb(0.578, 0.578, 0.578)
local PLATE, PLATE_DIM = rgb(0.156, 0.144, 0.117, 0.33), rgb(0.061, 0.061, 0.061, 0.33)
local PLATE_MINE, PLATE_LEFT = rgb(1, 0.807, 0.332, 0.6), rgb(1, 0.807, 0.332, 0.24)      -- what is selected: where the keys go now, and on the other side

local PICTURES = {                  -- { path, width, height }
    options = { "/Game/Design/UI/Option/SSProjects/options/options1.options1", 1720, 512 },
    window = { "/Game/Design/UI/CommonWindow/SSProjects/common_w_01/common_window_01.common_window_01", 2048, 2048 },
}
local CELLS = {                     -- where each part is in its picture { picture, x, y, width, height }
    row = { "options", 21, 118, 1677, 72 },       -- without its soft edges, so that it fills its place
    knob = { "options", 570, 312, 40, 40 }, arrow = { "options", 10, 396, 48, 68 }, window = { "window", 748, 1148, 1296, 896 },
    title = { "window", 870, 564, 988, 64 }, question = { "window", 608, 782, 1436, 356 }, choice = { "window", 4, 520, 856, 108 },
    inside = { "window", 872, 1272, 1048, 644 },        -- the middle of window, without the light along its edges
    ring = { "window", 1848, 130, 152, 152 }, mark = { "window", 1660, 266, 84, 84 },
}
local FONT = "/Game/Design/Font/FOT-RodinCattleyaPro-DB_Font.FOT-RodinCattleyaPro-DB_Font"      -- another one in some languages, under the same name
-- The widths of the characters from space to "~" (each "0" + n is n / 40 of the size)
local WIDTHS = {
    ja = [[>@DLLXM>@@DL>C>@LLLLLLLLLL@@LLLLSLLMOKIOO<BKHUOPLPMKIOKVJIK@@@LD@HIGJH=II;;F;SIIIJ?F>IEOEFE@>@D]],
    en = [[;:AFFXI;::>H;@;=FFFFFFFFFF;;HHHFPJKMLHGNM:EKFSMNJNKJGMHUHJH:=:HD9EHEHE<GF99E9RFGHH=D=FDNEDC=9=H]],
}

local pictures, kind = {}, "ja"

local function load(path)
    local ok, got = pcall(unreal.system.LoadAsset_Blocking, path)
    if ok and got then return got end
    error("cannot load " .. path .. (ok and "" or ": " .. tostring(got)), 0)
end

-- Before the screen opens. Gives whether the look can be used, and why not.
function skin.prepare(language)
    kind = language:find("^ja") and "ja" or language:find("^ko") and "ko"
        or language:find("^zh") and ((language:find("Hant") or language:find("TW") or language:find("HK")) and "hant" or "hans") or "en"
    local ok, why = pcall(function()
        for name, about in pairs(PICTURES) do pictures[name] = load(about[1]) end
        -- Korean and Chinese borrow a font from the screen, which has their letters for sure. The others need not look for one.
        local font = (kind == "ko" or kind == "hans" or kind == "hant") and screen.font() or { object = load(FONT), face = "Default" }
        screen.dress { font = font }
    end)
    skin.on = ok
    if not ok then screen.dress(nil) end
    return ok, why
end

function skin.off()
    skin.on = false
    screen.dress(nil)
end

-- which: "Cursor", "Decide", "Cancel" or "Error"
function skin.sound(which)
    if not skin.on then return end
    pcall(function() unreal.object.call(unreal.class("/Script/Project.ProjectSoundManager").Get(), "PlaySystemSE", which) end)
end

-- How wide a text gets, in pixels.
function skin.width(text, size)
    local sum, widths = 0, WIDTHS[kind] or WIDTHS.ja
    for _, code in utf8.codes(text, true) do
        sum = sum + (code >= 32 and code < 127 and (widths:byte(code - 31) - 48) / 40 or code < 0x370 and 0.7 or 1)
    end
    return sum * size * 4 / 3
end

-- The text, or as much of it as there is room for.
function skin.fit(text, size, room)
    if skin.width(text, size) <= room then return text end
    local last = 1
    for next in utf8.codes(text, true) do
        if skin.width(text:sub(1, next - 1) .. "...", size) > room then break end
        last = next
    end
    return text:sub(1, last - 1) .. "..."
end

---------------------------------------------------------------- parts. x and y are the upper left corner, as in screen.lua

-- A part of a picture, stretched. from and to cut it further, from 0 to 1 of its width.
local function art(key, cell, x, y, width, height, color, layer, flipped, from, to)
    cell = CELLS[cell]
    local about = PICTURES[cell[1]]
    local left, right = cell[2] + cell[4] * (from or 0), cell[2] + cell[4] * (to or 1)
    screen.picture(key, x, y, width, height, {
        ["Brush.ResourceObject"] = pictures[cell[1]], ["Brush.ImageSize"] = { X = right - left, Y = cell[5] }, ColorAndOpacity = color,
        ["Brush.UVRegion"] = { Min = { X = left / about[2], Y = cell[3] / about[3] }, Max = { X = right / about[2], Y = (cell[3] + cell[5]) / about[3] }, bIsValid = 1 },
        ["RenderTransform.Scale"] = { X = flipped and -1 or 1, Y = 1 } }, layer, color.R .. "," .. color.B .. "," .. color.A)
end

-- The same in three parts, so that only the middle is stretched. ends: how wide each end is in the picture.
local function long_art(key, cell, x, y, width, height, color, layer, ends)
    local part, side = ends / CELLS[cell][4], math.floor(ends * height / CELLS[cell][5] + 0.5)
    art(key .. " left", cell, x, y, side, height, color, layer, false, 0, part)
    art(key .. " middle", cell, x + side, y, width - 2 * side, height, color, layer, false, part, 1 - part)
    art(key .. " right", cell, x + width - side, y, side, height, color, layer, false, 1 - part, 1)
end

local function seen(color, part) return rgb(color.R, color.G, color.B, color.A * part) end
local INSIDE, EDGE = rgb(0.002, 0.002, 0.002, 1), rgb(skin.BRASS.R * 0.6, skin.BRASS.G * 0.6, skin.BRASS.B * 0.6)

-- Nothing here comes or goes bit by bit: parts that are replaced in every frame are gone for some frames before the last one shows.

-- Everything behind the texts. curtain: darken the field. divide: where the list on the left ends, or nil.
-- The picture of the window is lit along its edges, outside and inside. Only the light outside is wanted, so everything up to the edge is
-- covered, and gets a line a little further in and the middle of the picture instead.
function skin.window(left, top, width, height, curtain, divide)
    if curtain then screen.box("skin curtain", -3000, -1500, 6000, 3000, rgb(0, 0, 0, 0.45), 89) else screen.take("skin curtain") end
    art("skin window", "window", left - width * 0.04, top - height * 0.06, width * 1.08, height * 1.12, seen(skin.BRASS, 0.9), 90)
    screen.box("skin back", left, top, width, height, INSIDE, 91)
    screen.box("skin line", left + 9, top + 9, width - 18, height - 18, EDGE, 92)
    art("skin inside", "inside", left + 10, top + 10, width - 20, height - 20, rgb(skin.BRASS.R * 0.75, skin.BRASS.G * 0.75, skin.BRASS.B * 0.75), 93)
    if divide then screen.box("skin divide", divide, top + 88, 1, height - 122, seen(skin.BRASS, 0.45), 94) else screen.take("skin divide") end
end

function skin.title(left, y, width) long_art("skin title", "title", left, y, width, 30, seen(skin.BRASS, 0.9), 94, 60) end

-- The plate of a row of the settings. value: where the value column starts. usable: can be selected.
function skin.row(row, left, y, width, height, value, usable)
    art("skin row " .. row, "row", left, y, width, height, usable and PLATE or PLATE_DIM, 94)
    screen.box("skin value " .. row, value - 10, y, left + width - value + 10, height, rgb(0, 0, 0, 0.38), 96)
end
function skin.no_row(row)
    for _, name in ipairs { "skin row ", "skin value " } do screen.take(name .. row) end
end

-- The yellow plate of the selected row, as large as the plates of the others. name is for more than one at a time.
function skin.focus(name, left, y, width, height, layer, other)
    long_art("skin focus " .. name, "row", left, y, width, height, other and PLATE_LEFT or PLATE_MINE, layer, 140)
end
function skin.no_focus(name)
    for _, side in ipairs { " left", " middle", " right" } do screen.take("skin focus " .. name .. side) end
end

-- A scroll bar. The rail is always there, the thumb (from, long) only if there is something to scroll.
function skin.rail(name, x, y, width, height, from, long, held)
    screen.box("skin rail " .. name, x, y, width, height, seen(skin.TRACK, 0.35), 94)
    if from then screen.box("skin thumb " .. name, x, from, width, long, held and skin.YELLOW or skin.BRASS, 95) else screen.take("skin thumb " .. name) end
end
function skin.no_rail(name) screen.take("skin rail " .. name); screen.take("skin thumb " .. name) end

function skin.arrow(key, x, y, right, color, layer) art(key, "arrow", x, y + 2, 14, 20, color, layer or 101, not right) end
function skin.knob(key, x, y, color) art(key, "knob", x - 13, y - 13, 26, 26, color, 104) end

-- The frame of the list of choices, around it.
function skin.list(left, y, width, height)
    art("drop window", "window", left - 16, y - 6, width + 32, height + 12, skin.BRASS, 105)
    screen.box("drop back", left + 5, y + 2, width - 10, height - 4, screen.DARK, 106)
end

-- A question in the middle of the screen, as the game asks. chosen: 1 or 2. The answers stand in the area that skin.ANSWERS gives.
skin.ANSWERS = { left = -300, width = 600, y = 92, height = 120, first = 92, step = 60, rows = 2, count = 2, from = 1 }
function skin.question(title, lines, answers, chosen, curtain)
    if curtain then screen.box("drop curtain", -3000, -1500, 6000, 3000, rgb(0, 0, 0, 0.5), 110) end
    art("drop question", "question", -488, -170, 976, 242, seen(skin.YELLOW, 0.95), 112)
    art("drop ring", "ring", -440, -101, 104, 104, skin.YELLOW, 113)
    art("drop mark", "mark", -417, -78, 58, 58, skin.YELLOW, 113)
    local size = #lines > 3 and 14 or 17
    local step = size * 1.6
    local y = -49 - (#lines * step + 8) / 2
    screen.middle("drop title", 0, y, skin.fit(title, 21, 640), 21, skin.ASK, 114)
    for i = 1, 5 do screen.middle("drop line" .. i, 0, y + 10 + i * step, lines[i] or "", size, skin.WHITE, 114) end
    for i = 1, 2 do                 -- both look the same but for their color
        local middle, mine = skin.ANSWERS.first + (i - 0.5) * skin.ANSWERS.step, i == chosen
        -- at three quarters of its size the black inside of the picture starts at whole pixels, 21 from each side, and the plate fills just that
        art("drop answer " .. i, "choice", -321, middle - 41, 642, 81, rgb(1, 1, 1, 0.7), 113)
        if mine then long_art("drop plate", "row", -300, middle - 20, 600, 39, PLATE_MINE, 114, 140) end       -- "drop": goes away with the rest
        screen.middle("drop" .. i, 0, middle, skin.fit(answers[i], 18, 500), 18, mine and skin.GOLD or skin.WHITE, 115)
    end
end

return skin
