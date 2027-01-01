# Versions and compatibility

From 1.0.0 on, versions work like this: in `1.2.3`, 1 is the way you write your settings, 2 is new features and 3 is fixes.

- **No update under the same id will break a registration that works.** If I ever have to break something, I'll release it as a mod with another id, because `needs` can only say "this version or newer" and has no upper limit
- Will not change: the types and field names of items, what the defaults mean, the names and the order of arguments of the functions and events (`register` `show_value` `show_note` `changed` `adjusted` `open_screen` `pressed` `viewing` `send` `message` `notify` `version` `open`), and how saved values are read
- May change: how the menu looks, where rows are, its controls, its English texts, the texts in the log, and where and how values are stored
- Events may get more values at the end. Read as many as you need from the front
- Unknown field names are reported in the log and are never an error
- To use a newer feature, give `register` the version that brought it in `needs` ([how](API.md#asking-for-a-newer-menu)). A mod without it is taken as one for 1.0.0
- `tools/compat/` has mods written in every earlier way, and the tests run all of them
- `tools/released/` has, for every released version, mods written for it, what a player does with them, and what that version did. The tests do the same with the new version and show every difference.
  The settings of Any Demon Navi, Demon Followers and Field Free Camera are in there too. Those files are never edited, a new release only adds a folder
