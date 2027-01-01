# Using the menu from your mod

The easiest way to start is to copy `template/`. Its three files, `mod.json`, `main.lua` and `mcm.lua`, work as they are.
`sample/yayoi-mcm-sample/` shows more kinds of items. `template/` and `sample/` are MIT, so you can put them in a mod with any license.

## The basic form
Name this mod and its version (1.0.0 or newer) in `needs` in your `mod.json`.

```json
{
  "id": "author.my-mod",
  "name": "My Mod",
  "version": "1.0.0",
  "needs": { "makiyayoi.yayoi-mcm": "1.0.0" }
}
```

If the menu is missing or too old, Infinifusion does not start your mod. It only writes `left out: it needs makiyayoi.yayoi-mcm 1.0.0 or newer, which is not here` to `infinifusion.log`;
as far as its documentation says, nothing shows on the screen. **Say in your README and on your download page that the menu is required.**
If your mod uses something newer than 1.0.0, see "Asking for a newer menu": then the player can read it in the menu instead.

Copy `template/mcm.lua` into the folder of your mod and register in `main.lua`.

```lua
local settings
settings = require("mcm").register {
    id = "author.my-mod",           -- the id in your mod.json
    title = "My Mod", version = "1.0.0", author = "Your Name",
    items = {
        { name = "enabled", type = "toggle", title = "Enabled", default = true, help = "Turns the mod on or off" },
    },
    on_change = function(name, value) end,      -- a value changed: on the screen, or because a save was loaded. Optional
    on_open = function(name, pad, key, key_text) end,   -- a "screen" item was chosen. Optional
    on_press = function(name, pad) end,         -- a "button" was chosen, or the key of a "key" item was pressed. Optional
    on_adjust = function(name, value, amount) end,      -- the number of a row in a "list" changed. Optional
}
```

- Read the current value at any time, as in `settings.enabled`. It starts as the default and becomes the remembered value on the next frame
- Call `register` once. To replace items later, use the functions under "Without mcm.lua" through `require("mcm").menu`
- If registering fails, your mod keeps running with the defaults. "Finding mistakes" tells how to see why

## Asking for a newer menu
From 1.1.0. If your mod uses something that 1.0.0 doesn't have, leave `"1.0.0"` in `mod.json`, and give `register` the version that you need.

```lua
local mcm = require "mcm"
local settings = mcm.register { id = "author.my-mod", needs = "1.1.0", title = "My Mod", items = { … } }

infinifusion.tick.on(function()
    if mcm.too_old then return end          -- the menu is too old, so your mod should do nothing
    -- what your mod does
end)
```

- If the menu is too old, your mod is in its list with `Needs Yayoi MCM 1.1.0` instead of the settings. This also works in 1.0.0, because `mcm.lua` takes care of it there
- Your mod still runs then, with the defaults. So look at `mcm.too_old` before you do anything. It is set in the first frame
- Without `needs`, 1.0.0 or newer is enough. Mods made for 1.0.0 don't have to change
- You need the `mcm.lua` of 1.1.0. Without `mcm.lua`, give `needs` to `menu.register` too: a menu that is too old gives an error, but 1.0.0 only ignores the field. `menu.version()` gives the version as a text, and is an error in 1.0.0
- If the menu isn't installed at all, nothing shows on the screen, as before

## Finding mistakes
- **Mistakes that stop the registration** (no `min`, a `default` out of range and so on): the name of your mod is red in the menu, and selecting it shows the reason. It is in `infinifusion.log` too.
  If an earlier registration worked, that one stays in use
- **Unknown names** (such as `enabeld_by` for `enabled_by`): the name is ignored and the rest is registered. `infinifusion.log` says `unknown field "enabeld_by" is ignored` once, with the names you can use

`sample/yayoi-mcm-wrong-sample/` shows what both look like.

## How values are kept
Values are kept in the save data. They stay when the player saves, and loading an old save brings back the values of that time. A new game starts with the defaults.
There is no way to share values between saves: the save data is the only place where Infinifusion lets a mod write.
Choose defaults that a player can live with without setting them again.

## Without mcm.lua
Use `infinifusion.offer` / `infinifusion.mod` directly.

```lua
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
local ID, settings = "author.my-mod", nil

menu.changed.on("post", function(call)          -- a value changed, of any mod. Also comes after loading a save and right after registering
    local id, name, value = table.unpack(call.arguments)
    if id == ID and settings then settings[name] = value end
end)

infinifusion.tick.on(function()
    if settings then return end
    settings = menu.register(ID, { title = "My Mod", items = { … } })      -- gives a table with the current values
end)
```

Infinifusion only allows registering inside a callback. A wrong registration is an error that tells the reason.

## Items
Every item needs `name` (what its value is saved under, so never change it), `type` and `title`. Only `header` can do without `name`. `help` is an optional description of up to two lines.
The `title` of the mod is its name in the list. Lua cannot read `name` in `mod.json`, so write it here again.
`version` is a text shown after the name in the right panel, and `author` a text shown after that as `by …`. Both are optional.

**English is enough. You only need to translate if you want to.** Keep short labels (`title`, the `title` of choices, `unit`) in English, like the rest of the menu.
If you translate, `help` is enough. A text is either a string or `{ en = "…", ja = "…", ko = "…", ["zh-Hans"] = "…", ["zh-Hant"] = "…" }`, and languages may be missing.
A long code such as `zh-Hans-CN` is looked up as `zh-Hans`, then `zh`. After that comes `en`, then `ja`.

| type | Also takes | Value |
|---|---|---|
| `toggle` | `default` | `true` / `false` |
| `number` | `default` `min` `max`, `step` (1 if missing), `unit` `slider` (both optional) | a number |
| `choice` | `default`, `choices` = `{ { value = "a", title = "…" }, … }` or `{ "a", "b" }` | the chosen `value` |
| `key` | `default` (the name of a key, `""` for none) | the name of the key |
| `list` | `default` (`""` for "nothing chosen"), `rows`. More below | the `value` of the chosen row |
| `screen` | `value` (optional, the text in the value column) | none. Choosing it sends `open_screen` |
| `button` | `value` (the text in the value column, `Run` if missing), `confirm` (both optional) | none. Choosing it sends `pressed`, and the menu stays open |
| `header` | nothing | none. A heading that cannot be selected |
| `page` | `preview`, `empty` (both optional) | none. Choosing it opens another panel (see below) |

A `choice` opens a list, which scrolls when there are more than seven. The `title` of a choice can have 34 characters; the rest is cut to `...`.

### Numbers and sliders
```lua
{ name = "size", type = "number", title = "Size", default = 100, min = 10, max = 500, step = 5, unit = "%" },
{ name = "count", type = "number", title = "Count", default = 1, min = 1, max = 5, slider = false },
```

- A `number` is shown as a slider without writing anything. Drag the knob, click the bar, click `<` or `>` at its ends (one step), or use Left / Right. The small mark is where `default` is
- Write `slider = false` for the look `<  5  >`. Use it for a few values, where a bar says nothing.
- If `min` or `max` with its `unit` is too long, the earlier look is used. Up to 9 narrow characters also fit in the narrow window at the left edge
- `changed` comes each time the value changes while dragging, which can be dozens of times a second. Do heavy work once the value has settled

### Headings and buttons
```lua
{ type = "header", title = "Records" },
{ name = "clear", type = "button", title = "Clear Records", confirm = true, help = "Forgets every record" },
```

- `header` is a heading with a line under it. Moving up and down skips it. It can have `page` too
- `button` sends `pressed` and leaves the menu open. `call.arguments` is `{ id of the mod, name of the item, chosen with a gamepad }`. With `mcm.lua` it is `on_press`
- `confirm = true` asks "Are you sure?" first and sends `pressed` only if the player agrees. Write a text (it can be translated) instead of `true` to ask something else. Use it for what cannot be undone
- The value column shows `Pressed` for about a second. Show a result with `menu.show_value(ID, "name of the item", "text")`. The game takes no input while the menu is open, so use `screen` for long work or a screen of your own

### Keys
```lua
{ name = "call_key", type = "key", title = "Call Key", default = "F7", help = "Calls the demon" },
```

- Choosing it waits for a key and takes the next one pressed. Esc sets no key, Backspace cancels. Keyboard only: no mouse or gamepad buttons
- The menu watches the key and sends `pressed` (`on_press` in `mcm.lua`), so you do not have to check keys yourself. It comes once per press and does not repeat while the key is held
- It is sent only while the player controls the character on the field, not in menus, conversations, battles or this menu. Items whose `enabled_by` is off or whose `disabled_by` is on, and items on a page that cannot be opened, send nothing
- When a `key` of another mod, or a control of the game on the field, uses the same key, the menu names it and asks. The player can use the key anyway, and then both happen.
  If the defaults already clash, the value shows `(shared)`. **Keys that a mod checks itself, without this menu, cannot be found**
- Names you can use (the key names of Unreal): `A` to `Z`, `Zero` to `Nine`, `NumPadZero` to `NumPadNine`, `F1` to `F12` (not F6 and F8), `Add` `Subtract` `Multiply` `Divide` `Decimal` (on the number pad),
  `Semicolon` `Equals` `Comma` `Hyphen` `Period` `Slash` `Tilde` `LeftBracket` `RightBracket` `Backslash` `Apostrophe`, `SpaceBar` `Tab` `Insert` `Home` `End` `PageUp` `PageDown`.
  F6 reloads mods in Infinifusion and cannot be used. F8 opens this menu at first, so it cannot be a `default`; the player can set it once they gave the menu another key
- Free in the original controls of the game: `F1` to `F12`, the number pad, `B` `P` `U` `X` `Y` `Z`, `Five` to `Zero` and others. Choose your default from these, or `""`

### Back to the defaults
You do not have to do anything. R (X on a gamepad) puts the selected item back to its `default`. A mod with two or more values gets a "Reset All" row at the end, which asks first and then
resets everything, on pages too, and also values of items that are not registered right now. Each item that changes sends the same `changed` as a change by hand.
Values that your mod keeps itself (`value`) are reset only if you also wrote `default`. What you store without the menu is not reset.
A `button` has no default, so R and "Reset All" do nothing to it. If a button counts something, add another button that clears it.

### Not selectable while something is off
With `enabled_by = "enabled"`, an item is dimmed and cannot be selected or changed while the `toggle` of that `name` is off. Optional.

```lua
{ name = "enabled", type = "toggle", title = "Enabled", default = true },
{ name = "size", type = "number", title = "Size", default = 100, min = 50, max = 200, enabled_by = "enabled" },
```

- The value is kept, and `register` and `changed` give the same value as when it is on. What your mod does while it is off is up to you: look at the `toggle`
- It must name a `toggle` of the same mod, in any order. That `toggle` cannot have `enabled_by` itself

### Not selectable while something is on
From 1.1.0 on. `disabled_by = "auto"` is the other way round: the item is dimmed while the `toggle` of that `name` is on. For an item that has no use then. Optional, also together with `enabled_by`.

```lua
{ name = "auto", type = "toggle", title = "Always", default = false, enabled_by = "enabled" },
{ name = "next", type = "toggle", title = "Sometimes", default = false, enabled_by = "enabled", disabled_by = "auto" },
```

- A `toggle` shows `Off` while it is dimmed in this way. Its value is kept, `register` and `changed` still give it, and it is shown again afterwards. So look at both: `settings.next and not settings.auto`
- It must name a `toggle` of the same panel. That `toggle` can have `enabled_by`, but not `disabled_by`
- 1.0.0 ignores it, so [ask for 1.1.0](#asking-for-a-newer-menu)

### Values that your mod keeps
Write `value = the current value` on a `toggle`, `number`, `choice`, `key` or `list`, and the menu only shows it and does not save it. For values that your mod keeps itself.

- A change on the screen sends `changed`, and your mod has to remember it. No `changed` comes after registering or loading
- To change it from your side, call `menu.show_value(ID, "name of the item", value)`. A value out of range is an error. `default` is optional
- To replace the items, call `register` again, even while the menu is open. Items without `value` keep theirs

### Another panel for some items
An item of `type = "page"` opens another panel. Items with `page = "name of the page"` go in there.

```lua
{ name = "sizes", type = "page", title = "Sizes", preview = true, empty = "Nothing here", enabled_by = "enabled" },
{ name = "size_1", type = "number", title = "First", page = "sizes", default = 100, min = 10, max = 500 },
```

- The menu adds "Back" as the last row. It, or the back button, returns to the same item in the first panel. A page cannot be in a page
- `enabled_by` can only name a `toggle` of the same panel. To close off a whole page, write it on the page
- `empty` is shown in the place of the help when the page has no items. Optional
- With `preview = true` the list goes away and the page is a narrow window at the left edge, so the field can be seen. Keep the lines of `help` in it to 72 characters
- `menu.viewing.on("post", fn)` tells what the player looks at. `call.arguments` is `{ id of the mod, name of the item, name of the page }`, with empty texts for what there is not, and all empty when the menu closes

The game takes no input while the menu is open. Use `viewing` to show things that would be hidden then. `src/menu.lua` of demon-followers does this.

### A long list
A list to choose from, which may have hundreds of rows. Unlike a `choice` it opens on a sheet of its own, and stays open after choosing.

```lua
{ name = "demon", type = "list", title = "Demon", preview = true, value = "a", default = "", none = "Nobody",
  rows = { { value = "a", title = "Pixie", group = "Fairy", amount = 100 }, { value = "b", title = "Angel", group = "Divine", amount = 80 } },
  amount = { title = "Size", unit = "%", min = 10, max = 500, step = 5 }, group_title = "Race", reset_title = "Restore Original" },
```

- `rows` is a list of `{ value =, title =, group =, amount = }`. `value` is a text or a number, and no two may be the same. Plain texts work too (`{ "one", "two" }`)
- Choosing sends `changed` (`on_change` in `mcm.lua`). Going back to `default` (R / X) works here too. With `default = ""` that means "nothing chosen", shown as `none` (`None` if missing)
- If you write `value` and keep the value yourself (see "Values that your mod keeps"), `changed` also comes when the same row is chosen again, for uses such as calling something once more
- `group` is shown at the start of the row, and Left / Right jump to the start of a group. `group_title` is its name in the key hints (`Group` if missing). Keep the rows of a group together
- With `amount` in the item (`title` `min` `max`, and optionally `step`, `unit` and `slider`), F9 / F10 (LB / RB) or a slider change a number for each row. Every row then needs an `amount` too.
  **The menu does not save this number.** A change sends `adjusted` (`on_adjust` in `mcm.lua`), and `call.arguments` is `{ id of the mod, name of the item, value of the row, new number }`.
  Remember it, and hand it over the next time you register. "Reset All" does not reset it either
- `note` is a line below the list. Change it later with `menu.show_note(ID, "name of the item", "text")`. Without `amount` and `note`, `help` is shown there
- The list starts at the row looked at last, or else the `value` in `start`, or else the chosen row
- `reset_title` replaces "Reset to Default" in the key hints
- `preview = true` makes it a narrow window at the left edge so that the field can be seen, as for a `page`. A row then has room for 70 narrow characters
- To replace the rows, `register` again, even while the list is open. The selected row stays selected. Without rows it does not open and shows `Empty`

See "Selected Demon" of any-demon-navi (`src/menu.lua`).

## The radial menu
From 1.1.0. Holding D-pad Right opens a round menu, once the player has put something there in MCM Settings. It has nine wheels of eight places. The top of the first one is always Yayoi MCM. There is nothing to call: the items you register can be put there as they are, those of mods for 1.0.0 too.

| type | What choosing it there does |
|---|---|
| `toggle`, `choice` | goes on to the next value and sends `changed`, while the round menu stays open |
| `button`, `key` | closes it, gives the controls back, then sends `pressed` |
| `screen` | the same with `open_screen` |
| `list`, `page`, a `button` with `confirm` | opens the settings right there |

```lua
{ name = "call_key", type = "key", title = "Call Key", default = "F7", radial = "Call Demon" },
```

- `radial` is an optional text for the round menu, for a `title` that is unclear or long there. About 12 narrow characters fit in a line, and it breaks into two lines at a space. It can be translated. An item with the title `Enabled` shows the name of the mod without it
- `radial = false` keeps an item out of the round menu
- `number` and `header` cannot be put there. An item that `enabled_by` or `disabled_by` shuts is faint there and does nothing. When it is pointed at, the middle says what it needs, such as `Needs Enabled: On`
- For a `key`, react to `pressed` (`on_press` in `mcm.lua`). If your mod checks the key itself, choosing it in the round menu does nothing
- 1.0.0 only notes `radial` in the log as unknown, so you do not have to ask for a newer menu

## Notices
From 1.1.0. A short notice at the upper right of the field, for a result or something that just happened. The menu places the notices of all mods below each other and takes them away.

```lua
local mcm = require "mcm"                       -- after mcm.register, from inside a callback
mcm.notify {
    title = "Defeated",
    lines = { { title = "Pixie", value = "EXP +31" }, { title = "Macca", value = 63, color = "gold" }, "Just a text" },
    seconds = 5,
}
```

- `title` is a small heading. `lines` is a list of texts, or of `{ title =, value =, color = }` with the `value` at the right. One of the two is enough: a notice with one line is a thin band
- `color` is `white` (if missing), `gold`, `blue`, `green`, `red` or `gray`. Texts can be translated, inside `title` and `value`. At most 8 lines are shown
- `seconds` is 1 to 30, or 5 if missing
- `name` is optional. A notice with the same `name` from the same mod replaces the one that is still shown, and its time starts again. Without it, each one is a notice of its own
- At most three are shown. When a fourth comes, the oldest goes
- In battles, conversations and menus they are hidden and their time does not run. One sent then is shown afterwards
- The player can turn all notices off in MCM Settings. So do not use one for what the player must know
- With a menu older than 1.1.0, `mcm.notify` does nothing and gives `false`. You need the `mcm.lua` of 1.1.0. Without `mcm.lua`, call `menu.notify(ID, { … })`; there a mistake is an error

## Opening a screen of your own
`page` and `list` above are enough for most mods. This is for a screen that they cannot do and that you draw yourself.
When a `screen` item is chosen, the menu closes, gives the controls back to the game, and then sends `open_screen`.
`call.arguments` is `{ id of the mod, name of the item, chosen with a gamepad, the key that opens the menu, how that key is shown }`. The player can change that key, so use the fourth value if the key should close your screen too.

The value column shows `Open` (`Run` for a `button`, which works the same way). Write `value = "…"` to show another text, and change it later with
`menu.show_value(ID, "name of the item", "text")`, which shows at once even while the menu is open. `nil` brings `Open` back. Registering again uses the `value` given then.
The text then no longer says that a screen opens, so say it in `help`.
`sample/yayoi-mcm-sample/panel.lua` (MIT) shows all of it: stopping the controls, drawing, and giving everything back however it ends.
To go back to the menu when your screen closes, call `menu.open(ID, "name of the item")` from inside a callback, after you have given the controls back. The menu opens at your mod with that item selected, or at the top of your items without a name. It waits for up to 2 seconds until the player is free, and does not open in a battle. It came after 1.1.0 and is an error in older menus, so use `pcall(function() menu.open(ID, name) end)` if your mod works without it too.
Stop the controls with `SetProjectIgnoreAllInput` while your screen is open. The menu sees that and does not open when its key is pressed.

## Messages between mods
`infinifusion.mod` only takes mods named in `needs`, and naming one makes it required. Mods that work together when both are there can send messages through the menu, which both need anyway.

```lua
local menu = require("mcm").menu
menu.send("author.my-mod", { event = "opened" })                -- send, from inside a callback

menu.message.on("post", function(call)                          -- receive
    local channel, message = table.unpack(call.arguments, 1, 2)
    if channel ~= "author.my-mod" then return end
end)
```

- `channel` is a text that is not empty: the id of the mod that defines what the messages mean. `message` is a number, a text, `true` or `false`, or a table. Functions cannot be sent
- It arrives in the next frame, in the order sent, at every mod that watches `message`, the sender too. Ignore channels that are not yours
- Nobody there is not an error: nothing happens. Messages are not kept for mods that start later. Whether the other mod is there shows by its answer
- The menu does not look into messages and does not say who sent them. Put your id into the message if that matters
- Do not send every frame, only when something changed

## Working without the menu
I don't recommend this. A mod does not start without what its `needs` names, and cannot call what `needs` does not name. You would have to add a third mod, a bridge that needs both, in a folder of its own.
That is more to install and more to test.
