-- The items on the screen of yayoi-mcm. The list of demons is one of its long lists (list) too. yayoi-mcm is in needs in mod.json, so it is always there.
local ME = "makiyayoi.any-demon-navi"
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")

-- Item Type: the values, and the number that the game has for each (m_ExcavateType). 4 has the finds of 1, but more battles.
local KINDS = { supplies = 2, relics = 1, gems = 3, attack = 5, relics_battles = 4 }

-- navi is a table from main.lua: set (settings changed), rows (rows of the list), start, value, origin, pick (chosen), adjust (size changed).
-- Gives a function to call every frame.
return function(navi)
    local settings                  -- the settings, nil until registered
    local wait = 0
    local rows = {}                 -- the rows in the list
    local shown, note = "", nil     -- the chosen demon and the original navigator, as yayoi-mcm knows them
    local picked = {}               -- what was chosen in the list. Handled together in the next frame, so that yayoi-mcm can be called back

    local function apply() navi.set(settings.enabled, KINDS[settings.item_type] or KINDS.supplies) end

    -- A value changed. Also comes after loading and right after registering.
    menu.changed.on("post", function(call)
        local id, name, value = table.unpack(call.arguments)
        if id ~= ME or not settings then return end
        if name == "list" then picked[#picked + 1] = value; shown = value; return end
        settings[name] = value
        apply()
    end)

    menu.adjusted.on("post", function(call)
        local id, name, demon, percent = table.unpack(call.arguments)
        if id == ME and name == "list" then navi.adjust(demon, percent) end
    end)

    local function register()
        shown, note = #rows > 0 and navi.value() or "", navi.origin()
        settings = menu.register(ME, {
            title = "Any Demon Navi", version = "1.0.0", author = "makiyayoi",
            -- Item names and choices are in English only, descriptions (help) in 5 languages. Items with enabled_by are not selectable while Enabled is off
            items = { { name = "enabled", type = "toggle", default = false, title = "Enabled",
                        help = { ja = "ON の間、好きな悪魔をナビにできる。OFF で元のナビに戻る\nMOD を外す前に、OFF にしてセーブしておくとよい",
                                 en = "Turn on to choose any demon as your navigator. Off brings the original back\nBefore removing the mod, turn this off and save",
                                 ko = "켜면 원하는 악마를 내비게이터로 고를 수 있습니다. 끄면 원래대로 돌아갑니다\nMOD를 제거하기 전에 끄고 저장해 두세요",
                                 ["zh-Hans"] = "开启后可选择任意恶魔作为向导，关闭后恢复原来的向导\n移除 MOD 前，请先关闭并存档",
                                 ["zh-Hant"] = "開啟後可選擇任意惡魔作為嚮導，關閉後恢復原來的嚮導\n移除 MOD 前，請先關閉並存檔" } },
                      { name = "list", type = "list", enabled_by = "enabled", title = "Selected Demon", preview = true,
                        rows = rows, value = shown, default = "", start = navi.start(), note = note, group_title = "Race", reset_title = "Restore Original",
                        amount = { title = "Size", unit = "%", min = 10, max = 500, step = 5 },
                        help = { ja = "この MOD で選んでいる悪魔。選ぶと一覧が開く\n悪魔と大きさは、一覧で変える",
                                 en = "The demon chosen with this mod. Select to open the list\nChange the demon and its size there",
                                 ko = "이 MOD로 고른 악마. 선택하면 목록이 열립니다\n악마와 크기는 목록에서 바꿉니다",
                                 ["zh-Hans"] = "用此 MOD 选择的恶魔。选择后打开列表\n恶魔和大小在列表中更改",
                                 ["zh-Hant"] = "用此 MOD 選擇的惡魔。選擇後開啟列表\n惡魔和大小在列表中更改" } },
                      { name = "item_type", type = "choice", enabled_by = "enabled", title = "Item Type", default = "supplies",
                        choices = { { value = "supplies", title = "Supplies" }, { value = "relics", title = "Relics & Macca" }, { value = "gems", title = "Gems" },
                                    { value = "attack", title = "Attack Items" }, { value = "relics_battles", title = "Relics & Macca (More Battles)" } },
                        help = { ja = "この MOD で選んだナビが見つけやすい物。ほかの物も見つかる\n一度しか拾えない場所の中身は変わらない",
                                 en = "What the chosen navigator mostly finds. Other things turn up too\nPlaces that give something only once stay the same",
                                 ko = "이 MOD로 고른 내비게이터가 주로 찾는 것. 다른 것도 나옵니다\n한 번만 얻을 수 있는 장소의 내용은 바뀌지 않습니다",
                                 ["zh-Hans"] = "用此 MOD 选择的向导容易找到的东西，也会找到其他东西\n只能获得一次的地点，内容不变",
                                 ["zh-Hant"] = "用此 MOD 選擇的嚮導容易找到的東西，也會找到其他東西\n只能獲得一次的地點，內容不變" } } },
        })
        apply()
    end

    return function(seconds)
        if not settings then register() end
        for _, id in ipairs(picked) do navi.pick(id) end
        wait = #picked > 0 and 1 or wait + seconds
        picked = {}
        if wait < 0.2 then return end
        wait = 0
        local now = navi.rows()
        if now then rows = now; register(); return end
        if #rows == 0 then return end
        local value, origin = navi.value(), navi.origin()
        if value ~= shown then menu.show_value(ME, "list", value); shown = value end
        if origin and origin ~= note then menu.show_note(ME, "list", origin); note = origin end
    end
end
