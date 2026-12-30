-- menu.lua is the one of Demon Followers 1.0.0. This stands in for the rest of the mod. Do not edit.
local function log(name) return function(...)
    local out = { name }
    for i = 1, select("#", ...) do out[#out + 1] = tostring((select(i, ...))) end
    infinifusion.log(table.concat(out, " "))
end end
local party, seen = { { id = 59, name = "Pixie" }, { id = 44, name = "Jack Frost" } }, nil
local look = log "look"
local step, size = require "menu" {
    enable = log "enable", form = log "form", spread = log "spread", leave = log "leave", talk = log "talk",
    look = function(open, id) local now = tostring(open) .. tostring(id); if now ~= seen then seen = now; look(open, id) end end,
    party = function() return party end,
}
infinifusion.mod("makiyayoi.yayoi-mcm").message.on("post", function(call)       -- the test asks for another party
    if call.arguments[1] == "test.party" then party = { party[2], { id = 7, name = "Nuwa" } } end
end)
local before
infinifusion.tick.on(function(frame)
    step(frame.seconds)
    local now = "sizes " .. tostring(size(59)) .. " " .. tostring(size(44)) .. " " .. tostring(size(7))
    if now ~= before then infinifusion.log(now); before = now end
end)
