-- Hides the parts of the game's UI that would be drawn over this screen, only while it is open.
-- The screen sits inside WB_MapUI and cannot be drawn above windows outside of it.
-- Hides the outermost container inside a window, not the window: the game switches the windows itself, and touching them gets out of step.
local covers = {}
local WINDOWS = {
    "/Game/Blueprints/UI/PartyPanel/WB_MapCharaPanel.WB_MapCharaPanel_C",                    -- the party on the right
    "/Game/Blueprints/UI/CommonWindow/MagatsuhiGauge/WB_MagatsuhiGauge.WB_MagatsuhiGauge_C",  -- the Magatsuhi gauge above it
}
local EVERY = 0.5                   -- seconds between looks for windows made while the screen is open

local hidden = {}                   -- hidden containers { [path] = visibility before }
local wait = 0
local listed = false                -- whether the windows on the screen have been noted in the log

-- Calls fn(path, visibility now) for each container. Does nothing while a window does not exist yet.
local function each(fn)
    for _, class in ipairs(WINDOWS) do
        local ok, windows = pcall(function() return unreal.widget.GetAllWidgetsOfClass(class, false) end)
        for _, window in ipairs(ok and type(windows) == "table" and windows or {}) do
            pcall(function()
                local root = unreal.object.get(unreal.object.get(window, "WidgetTree"), "RootWidget")
                fn(root, tostring(unreal.object.call(root, "GetVisibility")))
            end)
        end
    end
end

local function is_hidden(now) return now:find("Hidden$") ~= nil end

-- Notes the names of the windows on the screen once per start, to find out about others that overlap.
local function list_windows()
    listed = true
    pcall(function()
        local names = {}
        for _, window in ipairs(unreal.widget.GetAllWidgetsOfClass("/Script/UMG.UserWidget", true)) do
            if unreal.object.call(window, "GetIsVisible") then names[#names + 1] = tostring(window):match("[^.:/]+$") end
        end
        infinifusion.log("windows on the screen: " .. table.concat(names, ", "))
    end)
end

function covers.hide()
    if not listed then list_windows() end
    wait = 0
    each(function(root, now)
        if is_hidden(now) then return end
        unreal.object.call(root, "SetVisibility", "Hidden")
        hidden[root] = now
    end)
end

function covers.keep_hidden(seconds)
    wait = wait + seconds
    if wait >= EVERY then covers.hide() end
end

-- Forgets only what is confirmed to be back, and windows that went away with the map (new ones start out visible).
function covers.show()
    wait = 0
    for root, was in pairs(hidden) do
        pcall(unreal.object.call, root, "SetVisibility", was)
        local there, now = pcall(unreal.object.call, root, "GetVisibility")
        if not there or not is_hidden(tostring(now)) then hidden[root] = nil end
    end
end

-- Called while the screen is closed. Keeps trying until every window is back.
function covers.check(seconds)
    if next(hidden) == nil then return end
    wait = wait + seconds
    if wait >= EVERY then covers.show() end
end

-- Does not leave them hidden when the mod was reloaded with the screen open.
function covers.recover()
    each(function(root, now)
        if not is_hidden(now) then return end
        unreal.object.call(root, "SetVisibility", "SelfHitTestInvisible")
        infinifusion.log("shown again: " .. tostring(root))
    end)
end

return covers
