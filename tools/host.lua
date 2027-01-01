-- A simple model of Infinifusion and the game. Runs several mods, each in its own environment.
if not unreal then                  -- the game. If the model of any-demon-navi is there, that one is used
    MAP, BATTLE, STOP, MOUSE, PC, ROWS, WAIT, RELOADS, CAMP, PADUI, PADKIND, LG = 62, false, nil, 0, "pc", 130, {}, 0, false, false, "E_GAMEPAD_XBOX", "ja"
    MX, MY, LIVE = 0, 0, {}
    smtvv = {
        map_data = { GetMapID = function() return MAP end },
        external_reference = { BPL_IsBattleExcuting = function() return BATTLE end },
        system_data = { GetL10NName = function() return LG end },
        key_config = { LoadActionAxisMapping = function() RELOADS = RELOADS + 1; ROWS = 130 end },
        show_mouse_cursor = { PushShowMouseCursor = function() MOUSE = MOUSE + 1 end, PopShowMouseCursor = function() MOUSE = MOUSE - 1 end },
        camp = { IsCampOpen = function() return CAMP end }, game_data = { IsBootingIconHelp = function() return false end },
        pad = { CheckGamePadUI = function() return PADUI end },
    }
    unreal = {
        gameplay_statics = { GetPlayerController = function() return PC end, IsGamePaused = function() return false end },
        widget_layout = { GetMousePositionScaledByDPI = function() return true, MX, MY end,
                          GetViewportSize = function() return { X = 2560, Y = 1440 } end, GetViewportScale = function() return 1440 / 1080 end },
        widget = function(d)
            local w = { d = d }
            LIVE[w] = true
            function w:replace(x) assert(LIVE[self]); self.d = x end
            function w:remove() LIVE[self] = nil end
            return w
        end,
        object = setmetatable({
            find = function() return { "t" } end,
            get = function(_, k)
                if k == "ActionMappings" then local t = {} for i = 1, ROWS do t[i] = {} end return t end
                return k == "Text" and "日本語" or k
            end,
            call = function(_, f, a, b)
                if f == "SetProjectIgnoreAllInput" then assert(b == "MapPause"); STOP = a
                elseif f == "IsProjectActionInputIgnored" then return STOP == true
                elseif f == "GetConnectedGamepadType_ForSteam" then return PADKIND
                elseif f == "WasInputKeyJustPressed" then return a == KEY
                elseif f == "WasInputKeyJustReleased" then return a == UP
                elseif f == "GetInputAnalogKeyState" then return (STICK or {})[a] or 0
                elseif f == "IsInputKeyDown" then return a == HOLD or DOWN ~= nil and DOWN[a] == true end
                return false
            end,
        }, { __call = function(_, d)
            local old = ROWS
            assert(old > 0, "the table is empty already")
            WAIT[#WAIT + 1] = function() ROWS = 0 end
            return { remove = function() WAIT[#WAIT + 1] = function() ROWS = old end end }
        end }),
    }
end

-- The windows that overlap. WINDOWS = { [window] = { class, visibility of the container } }
WINDOWS = { ["/T.Party_1"] = { "WB_MapCharaPanel_C", "SelfHitTestInvisible" }, ["/T.Gauge_1"] = { "WB_MagatsuhiGauge_C", "Visible" } }
do
    local make, get, call = unreal.widget, unreal.object.get, unreal.object.call
    -- What is inside the window of the field. A part is there one frame after it was made, under a name of its own.
    local inside, count = {}, 0
    PARTY_ON = false                -- whether the game shows the party on the right
    CHANGED = {}                    -- what was changed on a part itself { [path] = { at =, seen =, picture = } }
    unreal.system = unreal.system or {}
    unreal.system.IsValid = unreal.system.IsValid or function() return true end
    unreal.rendering = { ImportBufferAsTexture2D = function(bytes) if NO_PICTURE then error("no picture") end assert(bytes[1] == 0x89 and bytes[#bytes] == 0x82); return "/T.Picture" end }
    function new_map() CHANGED = {}; for w, path in pairs(inside) do count = count + 1; inside[w] = "/T.Part" .. count end end
    function parts()                -- the parts as they are seen { text, x, y, opacity, class, picture, width }
        local out = {}
        for w, path in pairs(inside) do
            if LIVE[w] and w.d.set["RenderTransform.Translation"] then
                local own, at = CHANGED[path] or {}, w.d.set["RenderTransform.Translation"]
                at = own.at or at
                out[#out + 1] = { text = w.d.set.Text or "", x = w.d.slot.Position.X + at.X, y = w.d.slot.Position.Y + at.Y, seen = own.seen or w.d.set.RenderOpacity,
                                  class = w.d.class, picture = own.picture or "", turn = own.turn or 0, color = own.color or w.d.set.ColorAndOpacity, width = w.d.slot.Size and w.d.slot.Size.X or 0, height = w.d.slot.Size and w.d.slot.Size.Y or 0 }
            end
        end
        return out
    end
    unreal.widget = setmetatable({ GetAllWidgetsOfClass = function(class, top)
        if class:find("WB_MapUI_C", 1, true) then return { "/T.Map" } end
        local out = {}
        for path, window in pairs(WINDOWS) do
            if class == "/Script/UMG.UserWidget" or class:match("[^.]+$") == window[1] then out[#out + 1] = path end
        end
        return out
    end }, { __call = function(_, d)
        local w = make(d)
        count = count + 1
        inside[w] = "/T.Part" .. count
        return w
    end })
    local find = unreal.object.find
    unreal.object.find = function(about)
        if about.class:find("MapCharaPanelCtrl", 1, true) then return { "/T.PartyCtrl" } end
        return find(about)
    end
    unreal.object.get = function(path, name)
        if name == "IsDispOn" then assert(path == "/T.PartyCtrl"); return PARTY_ON end
        if name == "RenderTransform.Translation" then
            for w, own in pairs(inside) do
                if own == path then local at = (CHANGED[path] or {}).at or w.d.set[name]; return at and { X = at.X, Y = at.Y } or { X = 0, Y = 0 } end
            end
            error("no such object")
        end
        if name == "WidgetTree" then return path .. ".Tree" end
        if name == "RootWidget" then return path:gsub("%.Tree$", "") .. ".Root" end
        return get(path, name)
    end
    unreal.object.call = function(path, name, ...)
        if name == "GetIsVisible" then return true end
        if name == "GetAllChildren" then
            local out = {}
            for w, own in pairs(inside) do if LIVE[w] then out[#out + 1] = not NOT_FOUND and own or nil else inside[w] = nil end end
            return out
        end
        local field = ({ SetRenderTranslation = "at", SetRenderOpacity = "seen", SetBrushFromTexture = "picture", SetColorAndOpacity = "color", SetRenderTransformAngle = "turn" })[name]
        if field then
            local there
            for w, own in pairs(inside) do there = there or own == path and LIVE[w] end
            if not there then error("no such object") end
            CHANGED[path] = CHANGED[path] or {}
            CHANGED[path][field] = ...
            return
        end
        if name ~= "GetVisibility" and name ~= "SetVisibility" then return call(path, name, ...) end
        local window = assert(WINDOWS[path:match("^(.*)%.Root$")], "no such object")
        if name == "GetVisibility" then return window[2] end
        if STUCK_WINDOW and ... ~= "Hidden" then error("stuck") end
        window[2] = ...
    end
end

-- With ART the pictures, fonts and sounds of the game are there. Without it the menu falls back to its plain look. ART can also be the part
-- of a path that is missing. BAD_PART: parts with a picture cannot be made.
SOUNDS, LOOKS = {}, {}
unreal.system.LoadAsset_Blocking = function(path)
    if not ART then return nil end
    if type(ART) == "string" and path:find(ART, 1, true) then error("no such asset") end
    return path
end
do
    local call, make = unreal.object.call, getmetatable(unreal.widget).__call
    local class = unreal.class
    unreal.class = function(path)
        if path == "/Script/Project.ProjectSoundManager" then return { Get = function() return "/T.Sounds" end } end
        return class(path)
    end
    unreal.object.call = function(path, name, ...)
        if path == "/T.Sounds" then assert(name == "PlaySystemSE"); SOUNDS[#SOUNDS + 1] = ...; return end
        return call(path, name, ...)
    end
    getmetatable(unreal.widget).__call = function(self, d)
        if BAD_PART and d.set["Brush.ResourceObject"] then error("no such property") end
        return make(self, d)
    end
end

local mods, watchers, ticks, onload, saves = {}, {}, {}, {}, {}
LOG = {}
local function copy(v)
    assert(type(v) ~= "function", "a function cannot go across")
    if type(v) ~= "table" then return v end
    local out = {}
    for k, x in pairs(v) do out[k] = copy(x) end
    return out
end

function start(id, file, needs)
    for _, need in ipairs(needs) do if not mods[need] then return false end end
    local allowed, offers, busy, loaded = { [id] = true }, {}, {}, {}
    for _, need in ipairs(needs) do allowed[need] = true end
    mods[id] = offers
    local own = {
        null = "NULL",
        log = function(...)         -- what the menu notes about its own look goes apart
            local line = table.concat({ ... }, " ")
            local into = (line:find("^opened with the ") or line:find("plain boxes", 1, true) and line:find("own look", 1, true)) and LOOKS or LOG
            into[#into + 1] = id .. ": " .. line
        end,
        every = function(span, fn)
            if not EVERY_ON then return end         -- only for the combinations that use it
            local left = span
            ticks[#ticks + 1] = { id, function(f) left = left - f.seconds; if left <= 0 then left = span; fn() end end }
        end, after = function() end,
        tick = { on = function(fn) ticks[#ticks + 1] = { id, fn } end },
        offer = function(name, fn) if name == HIDE then return end assert(not offers[name]); offers[name] = fn end,
        mod = function(other)
            assert(allowed[other], "write it into needs")
            return setmetatable({}, { __index = function(_, name)
                local full = other .. "." .. name
                return setmetatable({ on = function(_, fn)
                    assert(mods[other][name], "no " .. full)
                    watchers[full] = watchers[full] or {}
                    table.insert(watchers[full], fn)
                end }, { __call = function(_, ...)
                    assert(mods[other][name], "no " .. full)
                    assert(not busy[full], "called from inside itself: " .. full)
                    busy[full] = true
                    local args = copy({ ... })
                    local got = table.pack(pcall(mods[other][name], table.unpack(args, 1, select("#", ...))))
                    busy[full] = nil
                    if not got[1] then error(got[2], 0) end
                    for _, fn in ipairs(watchers[full] or {}) do fn { arguments = copy(args), results = {} } end
                    return copy(got[2])
                end })
            end })
        end,
        save = {
            get = function(name) return copy((saves[id] or {})[name]) end,
            set = function(name, value) saves[id] = saves[id] or {}; saves[id][name] = copy(value) end,
            loaded = { on = function(fn) onload[#onload + 1] = fn end },
        },
    }
    local env = setmetatable({ infinifusion = own }, { __index = _G })
    env.require = function(name)
        if loaded[name] == nil then
            local text = file(name:gsub("%.", "/") .. ".lua")
            if not text then error('require: this mod has no file "' .. name .. '"') end
            loaded[name] = assert(load(text, id .. "/" .. name, "t", env))()
        end
        return loaded[name]
    end
    assert(load(file("main.lua"), id .. "/main", "t", env))()
    return true
end

function frame(seconds, backwards)  -- also run in reverse order, to see that the result does not depend on which mod comes first
    for i = 1, #ticks do ticks[backwards and #ticks + 1 - i or i][2] { seconds = seconds } end
    local now = WAIT
    WAIT = {}
    for _, fn in ipairs(now) do fn() end
end
function save_state() return copy(saves) end
function load_state(state) saves = copy(state); for _, fn in ipairs(onload) do fn { start = "load" } end end
-- With ART the rows have a round mark instead of "> ". It is written here as without it, so that the tests can read both.
local ROW_TEXTS = { [-626] = true, [-252] = true, [-894] = true, [235] = true, [-721] = true }      -- where the texts of rows start
function screen_text()
    local t = {}
    for w in pairs(LIVE) do
        local text, at = w.d.set.Text, w.d.slot.Position
        if text then
            if ART and text ~= "" and (ROW_TEXTS[at.X] or w.d.slot.Alignment and at.Y > 80) then
                local red = w.d.set.ColorAndOpacity.SpecifiedColor.R
                text = ((red == 1 or red == 0.965 or at.X == -626 and red == 0.871) and "> " or "   ") .. text
            end
            t[#t + 1] = { at.Y, at.X, text }
        end
    end
    table.sort(t, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
    local s = ""
    for _, x in ipairs(t) do s = s .. x[3] .. "\n" end
    return s
end
