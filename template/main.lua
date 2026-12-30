-- The smallest mod with a setting. Change the id (here and in mod.json), the title and the items.
local mcm = require "mcm"
local settings = mcm.register {
    id = "author.my-mod",
    -- needs = "1.1.0",         -- the lowest version of Yayoi MCM that will do, if 1.0.0 is not enough. Leave mod.json at "1.0.0"
    title = "My Mod", version = "1.0.0", author = "Your Name",
    items = {
        { name = "enabled", type = "toggle", title = "Enabled", default = true, help = "Turns the mod on or off" },
    },
}

infinifusion.every(1, function()
    if mcm.too_old or not settings.enabled then return end
    -- what your mod does
end)
