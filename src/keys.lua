-- The keys that can be assigned (keyboard only), and the game's own assignments.
-- The names are Unreal's. Left out: F6 (Infinifusion's reload), Esc and Backspace (used while assigning),
-- the arrows and Enter (used in the menu), Shift, Ctrl and Alt (held with other keys), Delete (did not work in any-demon-navi).
local keys = { list = {} }

local names = {}                    -- { [name] = text on the screen }
local function add(name, text) keys.list[#keys.list + 1] = name; names[name] = text or name end

for code = 65, 90 do add(string.char(code)) end
for i, name in ipairs { "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" } do
    add(name, tostring(i - 1))
    add("NumPad" .. name, "Num " .. i - 1)
end
for i = 1, 12 do if i ~= 6 then add("F" .. i) end end
for name, text in pairs { Add = "Num +", Subtract = "Num -", Multiply = "Num *", Divide = "Num /", Decimal = "Num ." , Semicolon = ";", Equals = "=",
                          Comma = ",", Hyphen = "-", Period = ".", Slash = "/", Tilde = "`", LeftBracket = "[", RightBracket = "]", Backslash = "\\",
                          Apostrophe = "'", SpaceBar = "Space", Tab = "Tab", Insert = "Insert", Home = "Home", End = "End",
                          PageUp = "Page Up", PageDown = "Page Down" } do add(name, text) end

function keys.known(name) return names[name] ~= nil end
function keys.show(name) return names[name] end

-- The key pressed just now, or nil.
function keys.pressed(player)
    for _, name in ipairs(keys.list) do
        if unreal.object.call(player, "WasInputKeyJustPressed", name) then return name end
    end
end

---------------------------------------------------------------- the game's own controls

local used = {}                     -- { [key] = list of what it does on the field }
local AXES = { MoveForward = "Move", MoveRight = "Move", LookUp = "Look", LookRight = "Look" }

-- On the field only the actions named Map_..., walking and the camera count. Sharing a key with Utl_ (menus) or Btl_ (battle) does no harm.
local function read(rows, field, name_of)
    for _, row in ipairs(type(rows) == "table" and rows or {}) do
        local key = row.Key
        if type(key) == "table" then key = key.KeyName end
        local what = name_of(tostring(row[field] or ""))
        if key and what then
            key = tostring(key)
            used[key] = used[key] or {}
            local there = false
            for _, other in ipairs(used[key]) do there = there or other == what end
            if not there then table.insert(used[key], what) end
        end
    end
end

-- Copies the assignments right before the screen opens. They cannot be read while it is open, because the table is empty then.
function keys.remember(settings)
    local before = used
    used = {}
    local ok, why = pcall(function()
        read(unreal.object.get(settings, "ActionMappings"), "ActionName", function(name)
            local what = name:match("^Map_(.+)$")
            return what and what:gsub("(%l)(%u)", "%1 %2")
        end)
        read(unreal.object.get(settings, "AxisMappings"), "AxisName", function(name) return AXES[name] end)
    end)
    if not ok then infinifusion.log("the keys of the game: " .. tostring(why)) end
    if next(used) == nil then used = before end
    local count = 0
    for name in pairs(used) do if names[name] then count = count + 1 end end
    if count ~= keys.count then infinifusion.log("the game uses " .. count .. " of the keys that can be set"); keys.count = count end
end

function keys.by_game(name) return used[name] and table.concat(used[name], ", ") end

return keys
