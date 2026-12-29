-- The smallest mod with a setting. Change the id (here and in mod.json), the title and the items.
local settings = require("mcm").register {
    id = "author.my-mod",
    title = "My Mod", version = "1.0.0", author = "Your Name",
    items = {
        { name = "enabled", type = "toggle", title = "Enabled", default = true, help = "Turns the mod on or off" },
    },
}

infinifusion.every(1, function()
    if not settings.enabled then return end
    -- what your mod does
end)
