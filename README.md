# Yayoi MCM

An in-game settings menu for *Shin Megami Tensei V: Vengeance* mods. All mods that support it show up on one screen.

I made this for my own mods, but feel free to use it in yours. [Any Demon Navi](https://github.com/makiyayoi/any-demon-navi), [Demon Followers](https://github.com/makiyayoi/demon-followers) and [Field Free Camera](https://github.com/makiyayoi/field-free-camera) all need it.

This is a fan-made mod and has nothing to do with the makers of the game.

## Features

- Works with keyboard, mouse and gamepad
- Switches, sliders, choices, long lists, buttons and key settings
- Warns you when two mods, or a mod and the game, use the same key
- A radial menu for the gamepad: hold one button and pick what you use often, from all mods
- Settings are saved in your save data

## Requirements

- Shin Megami Tensei V: Vengeance (Steam, version 1.0.3a)
- [Infinifusion](https://github.com/mugenrei/infinifusion/releases) (tested with 2026.0453)

## Installation

1. Install [Infinifusion](https://github.com/mugenrei/infinifusion/releases) (see its own instructions)
2. Put the `yayoi-mcm` folder into `Project\Content\Paks\~mods\Infinifusion` in the game folder
3. Restart the game

Press F8 on the field (Da'at). If the menu opens, it's working.

## How to use

1. On the field, press F8 or hold D-pad Right. If you use the [radial menu](#radial-menu), select Yayoi MCM at the top of the first wheel
2. Select a mod on the left, then change its settings on the right
3. Save your game to keep the changes

The menu only lists mods that support it. You can change the F8 key in **MCM Settings**.

### Controls

| | Keyboard and mouse | Gamepad (Xbox names) |
|---|---|---|
| Move | Up / Down, wheel | D-pad or either stick, up / down |
| Go to the settings | Enter, Right, click | A, D-pad or stick right |
| Change a value | Left / Right (hold to go faster), drag the knob, click the arrows | D-pad or stick, left / right |
| Turn on or off, open, choose | Enter, click | A |
| Back | Backspace, Esc | B |
| Next group in a long list | Left / Right | D-pad or stick, left / right |
| Change the number of a row in a long list | F9 / F10 | LB / RB |
| Reset the selected item | R | X |
| Close | F8, or Esc in the settings or the list | B in the list |

To set a key, press Enter on the item and then the key. Esc removes the key, Backspace cancels.

### Radial menu

Hold D-pad Right for a round menu. There are nine wheels with eight places each. At first only Yayoi MCM is in it, so the settings open right away. To add more:

1. Open **MCM Settings** and select **Radial Menu**
2. If you want to fill another wheel, change **Wheel**
3. Select a direction and choose what goes there, such as the formation of Demon Followers. The top of the first wheel is always Yayoi MCM

| | Gamepad (Xbox names) | Keyboard and mouse |
|---|---|---|
| Open | Hold D-pad Right | The key you set as **Keyboard Key** (none at first) |
| Point | D-pad or either stick | Mouse or arrow keys |
| Select | A | Click, Enter |
| Next / previous wheel | RB / LB | Mouse wheel |
| Close | B | Esc, or click the middle |

It always opens with the first wheel and skips the empty ones. Switches and choices change right away and the menu stays open. An entry that looks faint cannot be used now, point at it to see why. F8 still opens the settings.

## Updating

Close the game, delete the old `yayoi-mcm` folder and put the new one there. Your settings are in your save data, so you won't lose them.

## Uninstalling

Close the game and delete the `yayoi-mcm` folder from `Project\Content\Paks\~mods\Infinifusion`. Mods that need Yayoi MCM won't start without it. If you use Any Demon Navi, follow the uninstall steps in its readme first.

## Good to know

- **Reset All** puts all settings of that mod back to their defaults. If a mod is off by default, this turns it off
- You can't change dimmed items. Most of them need another item to be on, such as **Enabled**. Some have no use while another item is on
- Mods can show short notices at the upper right of the field. To turn them all off, use **Notifications** in **MCM Settings**
- If a mod's name is red, its settings couldn't be added. Select it to see why, and let the author of that mod know
- `(shared)` next to a key means something else uses it too
- The menu opens only on the field, not in menus or conversations
- The game takes no input while the menu is open, but it isn't paused: enemies still move

## For mod authors

- How to use the menu in your mod: [docs/API.md](docs/API.md)
- What stays the same in later versions: [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md)
- A template to start from: [template/](template/) (MIT)

## License

[GPL-3.0-only](LICENSE). The folders `template/` and `sample/` are MIT. Copyright (c) 2026 makiyayoi

The game and everything in it belong to their owners.
