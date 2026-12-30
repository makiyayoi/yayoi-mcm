-- Writes down everything that the menu tells. Do not edit.
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
local function text(value)
    if type(value) == "number" then return ("%s %.10g"):format(math.type(value), value) end
    if type(value) ~= "table" then return type(value) == "string" and '"' .. value .. '"' or tostring(value) end
    local names, out = {}, {}
    for name in pairs(value) do names[#names + 1] = name end
    table.sort(names, function(a, b) return tostring(a) < tostring(b) end)
    for i, name in ipairs(names) do out[i] = tostring(name) .. " = " .. text(value[name]) end
    return "{ " .. table.concat(out, ", ") .. " }"
end
-- Only as many values as the event had in 1.0.0: later versions may add more at the end.
for name, count in pairs { changed = 3, open_screen = 5, pressed = 3, adjusted = 4, viewing = 3, message = 2 } do
    menu[name].on("post", function(call)
        local out = {}
        for i = 1, count do out[i] = text(call.arguments[i]) end
        infinifusion.log(name .. "(" .. table.concat(out, ", ") .. ")")
    end)
end
infinifusion.tick.on(function()         -- the test sets SEND to have a message sent
    local channel = _G.SEND
    _G.SEND = nil
    if channel then menu.send(channel, true) end
end)
