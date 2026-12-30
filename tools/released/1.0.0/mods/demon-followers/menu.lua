-- The items on the screen of yayoi-mcm. yayoi-mcm is in needs in mod.json, so it is always there.
local ME = "makiyayoi.demon-followers"
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")

-- Item names are in English only, descriptions (help) in 5 languages. A line has up to 72 narrow characters, to fit the narrow window at the left edge.
local ENABLED = { name = "enabled", type = "toggle", default = false, title = "Enabled",
    help = { ja = "ON にすると、パーティの悪魔がフィールドでついて歩く",
             en = "Turn on to have your party's demons follow you on the field",
             ko = "켜면 파티의 악마가 필드에서 따라다닙니다",
             ["zh-Hans"] = "开启后，队伍中的恶魔会在地图上跟随主角",
             ["zh-Hant"] = "開啟後，隊伍中的惡魔會在地圖上跟隨主角" } }
local FORMATION = { name = "formation", type = "choice", default = "fan", title = "Formation", enabled_by = "enabled",
    choices = { { value = "fan", title = "Fan" }, { value = "column", title = "Column" },
                { value = "flank", title = "Flank" }, { value = "vanguard", title = "Vanguard" } },
    help = { ja = "Fan: 後ろに扇形  Column: 縦1列  Flank: 左右と後ろ\nVanguard: 左右の斜め前と後ろ (狭い所では、どれも縦1列)",
             en = "Fan: spread behind. Column: a line. Flank: both sides and behind\nVanguard: two ahead, one behind. In narrow places, always a line",
             ko = "Fan: 뒤로 부채꼴  Column: 일렬  Flank: 좌우와 뒤\nVanguard: 좌우 앞과 뒤 (좁은 곳에서는 모두 일렬)",
             ["zh-Hans"] = "Fan: 后方扇形  Column: 一列纵队  Flank: 左右与后方\nVanguard: 左前、右前与后方 (狭窄处均为一列纵队)",
             ["zh-Hant"] = "Fan: 後方扇形  Column: 一列縱隊  Flank: 左右與後方\nVanguard: 左前、右前與後方 (狹窄處均為一列縱隊)" } }
local SPREAD = { name = "distance", type = "number", default = 100, min = 60, max = 200, step = 10, unit = "%", title = "Follow Distance", enabled_by = "enabled",
    help = { ja = "ついて歩くときの、主人公と悪魔、悪魔どうしの間隔\n陣形の形は変わらず、全体が広がったり縮んだりする",
             en = "Space between you and the demons, and between the demons\nThe shape of the formation stays the same",
             ko = "따라다닐 때 주인공과 악마, 악마끼리의 간격\n진형의 모양은 그대로이며 전체가 넓어지거나 좁아집니다",
             ["zh-Hans"] = "跟随时主角与恶魔、恶魔与恶魔之间的距离\n阵形不变，整体扩大或缩小",
             ["zh-Hant"] = "跟隨時主角與惡魔、惡魔與惡魔之間的距離\n陣形不變，整體擴大或縮小" } }
local LEAVE = { name = "resume", type = "number", default = 4.8, min = 2, max = 10, step = 0.2, unit = " m", title = "Resume Distance", enabled_by = "enabled",
    help = { ja = "立ち止まると悪魔は待つ。止まった所からこれだけ離れると、またついて来る\n長くすると、近くを歩き回っても待っている",
             en = "Demons wait when you stop, and follow again once you are this far\nHigher: you can walk around more while they wait",
             ko = "멈추면 악마는 기다리며, 이만큼 멀어지면 다시 따라옵니다\n길게 하면 주변을 돌아다녀도 기다립니다",
             ["zh-Hans"] = "停下后恶魔会原地等待，离开这么远后再次跟随\n数值越大，在附近走动时越不会跟来",
             ["zh-Hant"] = "停下後惡魔會原地等待，離開這麼遠後再次跟隨\n數值越大，在附近走動時越不會跟來" } }
local TALK_TITLE = { type = "header", title = "Conversation" }
local TALK = { name = "talk", type = "toggle", default = false, title = "Talk to Demons", enabled_by = "enabled",
    help = { ja = "近くで向き合うと「話す」が出て、会話できる\n話の内容は、悪魔や場所、月などで変わる",
             en = "Face a demon up close and press the Talk button to have a chat\nThe talks depend on the demon, the place, the moon and more",
             ko = "가까이에서 마주 보고 대화 버튼을 누르면 이야기할 수 있습니다\n이야기는 악마와 장소, 달 등에 따라 달라집니다",
             ["zh-Hans"] = "在近处面对恶魔并按下交谈键，即可对话\n谈话内容会因恶魔、地点、月相等而不同",
             ["zh-Hant"] = "在近處面對惡魔並按下交談鍵，即可對話\n談話內容會因惡魔、地點、月相等而不同" } }
local PAGE = { name = "sizes", type = "page", title = "Demon Sizes", preview = true, empty = "No demons in the party", enabled_by = "enabled",
    help = { ja = "パーティの悪魔の大きさを、1体ずつ変えるパネルを開く",
             en = "Open a panel to set the size of each demon in your party",
             ko = "파티 악마의 크기를 하나씩 바꾸는 패널을 엽니다",
             ["zh-Hans"] = "打开面板，逐一调整队伍中恶魔的大小",
             ["zh-Hant"] = "開啟面板，逐一調整隊伍中惡魔的大小" } }
local SIZE = { ja = "ついて歩くときの大きさ (ナビの大きさとは別)\n巨大な悪魔は、見やすい大きさを 100% とする",
               en = "Its size while following, separate from your navigator\nFor giant demons, 100% is already a smaller size",
               ko = "따라다닐 때의 크기 (내비게이터의 크기와는 별개)\n거대한 악마는 보기 좋은 크기를 100%로 합니다",
               ["zh-Hans"] = "跟随时的大小 (与作为向导时分开设置)\n巨大的恶魔以便于观看的大小作为 100%",
               ["zh-Hant"] = "跟隨時的大小 (與作為嚮導時分開設定)\n巨大的惡魔以便於觀看的大小作為 100%" }

-- mod = { enable = function(Enabled) end, form = function(formation) end, spread = function(%) end, leave = function(m) end, talk = function(Talk to Demons) end, look = function(whether the page of sizes is open, id of the selected demon) end,
--         party = function that gives the current party as { id =, name = } in order }
-- Gives a function to call every frame, and one that gives the size (%) for a demon id (nil until registered).
return function(mod)
    local party                     -- the demons on the screen in order. nil until registered
    local wait = 0
    local sizes = {}                -- sizes of the registered demons (%) { [demon id] = % }

    -- Registers again for the current party. Values belong to each save. yayoi-mcm also remembers those of demons outside the party.
    local function register(now)
        local items = { ENABLED, FORMATION, SPREAD, LEAVE, PAGE, TALK_TITLE, TALK }
        for _, one in ipairs(now) do
            items[#items + 1] = { name = "size_" .. one.id, type = "number", title = one.name, unit = "%", help = SIZE,
                                  min = 10, max = 500, step = 5, default = 100, page = "sizes" }
        end
        local values = menu.register(ME, { title = "Demon Followers", version = "1.0.0", author = "makiyayoi", items = items })
        party, sizes = now, {}
        for _, one in ipairs(now) do sizes[one.id] = values["size_" .. one.id] end
        mod.enable(values.enabled)
        mod.form(values.formation)
        mod.spread(values.distance)
        mod.leave(values.resume)
        mod.talk(values.talk)
    end

    local function same(now)
        if #party ~= #now then return false end
        for i, one in ipairs(now) do if party[i].id ~= one.id or party[i].name ~= one.name then return false end end
        return true
    end

    -- A value changed. Also comes after loading and right after registering.
    menu.changed.on("post", function(call)
        local id, name, value = table.unpack(call.arguments)
        if id ~= ME or not party then return end
        if name == "enabled" then mod.enable(value)
        elseif name == "formation" then mod.form(value)
        elseif name == "distance" then mod.spread(value)
        elseif name == "resume" then mod.leave(value)
        elseif name == "talk" then mod.talk(value)
        else
            local demon = tonumber(name:match("^size_(%d+)$"))
            if demon then sizes[demon] = value end
        end
    end)

    menu.viewing.on("post", function(call)
        local id, name, page = table.unpack(call.arguments)
        mod.look(id == ME and page == "sizes", tonumber(name:match("^size_(%d+)$")))
    end)

    return function(seconds)
        if not party then register({}) end
        wait = wait + seconds
        if wait < 0.2 then return end
        wait = 0
        local now = mod.party()
        if not same(now) then register(now) end
    end, function(id) return sizes[id] end
end
