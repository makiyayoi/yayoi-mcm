-- Sample for yayoi-mcm. Its settings change a text at the top of the screen. mcm.lua is the one from template/ (copied by build.py).
-- SPDX-License-Identifier: MIT
local COLORS = { white = { R = 1, G = 1, B = 1, A = 1 }, gold = { R = 1, G = 0.7, B = 0.1, A = 1 }, green = { R = 0.3, G = 1, B = 0.5, A = 1 } }
local WORDS = { Fruit = { "Apple", "Banana", "Cherry", "Grape", "Lemon", "Melon", "Orange", "Peach" },
                Color = { "Amber", "Blue", "Coral", "Green", "Indigo", "Red", "Violet", "White" } }
local panel = require "panel"
local settings
local line
local count = 0

local words = {}                    -- the rows of the long list. The number of each is this mod's own
for _, group in ipairs { "Fruit", "Color" } do
    for _, word in ipairs(WORDS[group]) do words[#words + 1] = { value = word:lower(), title = word, group = group, amount = 1 } end
end

local function text()
    for _, row in ipairs(words) do if row.value == settings.word then return (row.title .. " "):rep(row.amount) end end
    return "yayoi-mcm sample  "
end

local function show()
    if line then line:remove(); line = nil end
    if not settings.show then return end
    local top = { Minimum = { X = 0.5, Y = 0 }, Maximum = { X = 0.5, Y = 0 } }
    line = unreal.widget { class = "/Script/UMG.TextBlock", parent = { class = "/Game/Blueprints/UI/Map/WB_MapUI" },
        set = { Text = text() .. count, ["Font.Size"] = settings.size, ColorAndOpacity = { SpecifiedColor = COLORS[settings.color] } },
        slot = { Anchors = top, Alignment = { X = 0.5, Y = 0 }, Position = { X = 0, Y = 60 }, AutoSize = true, ZOrder = 50 } }
end

local mcm = require "mcm"
settings = mcm.register {
    id = "makiyayoi.yayoi-mcm-sample",
    title = "Sample Mod",
    items = {
        { type = "header", title = "Text" },
        { name = "show", type = "toggle", title = "Show Text", default = false,
          help = { en = "Shows a sample text at the top of the screen", ja = "画面の上に、見本の文字を出す",
                   ko = "화면 위에 견본 글자를 표시합니다", ["zh-Hans"] = "在画面上方显示示例文字", ["zh-Hant"] = "在畫面上方顯示範例文字" } },
        { name = "size", type = "number", title = "Text Size", default = 30, min = 16, max = 60, step = 2, help = "Size of the sample text" },
        { name = "color", type = "choice", title = "Text Color", default = "white",
          choices = { { value = "white", title = "White" }, { value = "gold", title = "Gold" }, { value = "green", title = "Green" } }, help = "Color of the sample text" },
        { name = "word", type = "list", title = "Word", default = "", preview = true, rows = words, amount = { title = "Repeat", min = 1, max = 5, slider = false },
          help = "Another word for the sample text. Not kept: how often it repeats" },
        { type = "header", title = "Buttons" },
        { name = "add", type = "button", title = "Count Up", help = "Adds one to the number after the sample text" },
        { name = "clear", type = "button", title = "Clear Count", confirm = "Set the number back to 0?", help = "Asks first, then sets the number back to 0" },
        { type = "header", title = "Keys" },
        { name = "add_key", type = "key", title = "Count Up Key", default = "F7", help = "Adds one, like the button. Works on the field" },
        { name = "clear_key", type = "key", title = "Clear Count Key", default = "", help = "Sets the number back to 0 at once" },
        { type = "header", title = "Own Screen" },
        { name = "own", type = "screen", title = "Own Screen", help = "Closes this menu and opens a screen that the mod draws itself (panel.lua)" },
    },
    on_change = show,
    on_open = function(_, _, key, key_text) panel.open(key, key_text) end,
    on_adjust = function(_, value, amount)
        for _, row in ipairs(words) do if row.value == value then row.amount = amount end end
        show()
    end,
    on_press = function(name)
        count = (name == "add" or name == "add_key") and count + 1 or 0
        mcm.menu.show_value("makiyayoi.yayoi-mcm-sample", "add", tostring(count))      -- the text at the right of the button
        show()
    end,
}
