-- A sample of wrong registrations for yayoi-mcm, to see how mistakes look on the screen and in the log. Do not copy it.
-- SPDX-License-Identifier: MIT
require("mcm").register {
    id = "makiyayoi.yayoi-mcm-wrong-sample",
    title = "Wrong Sample",
    items = {
        { name = "enabled", type = "toggle", title = "Enabled", default = true, hlep = "a typo" },      -- only noted in the log, the item is still registered
        { name = "size", type = "number", title = "Size", default = 3 },                                -- without min and max it cannot be registered
    },
}
