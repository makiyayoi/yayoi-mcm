# Versions and compatibility

From 1.0.0 on, versions work like this: in `1.2.3`, 1 is the way you write your settings, 2 is new features and 3 is fixes.

- **No update under the same id will break a registration that works.** If I ever have to break something, I'll release it as a mod with another id, because `needs` can only say "this version or newer" and has no upper limit
- Will not change: the types and field names of items, what the defaults mean, the names and the order of arguments of the functions and events (`register` `show_value` `show_note` `changed` `adjusted` `open_screen` `pressed` `viewing` `send` `message`), and how saved values are read
- May change: how the menu looks, where rows are, its controls, its English texts, the texts in the log, and where and how values are stored
- Events may get more values at the end. Read as many as you need from the front
- Unknown field names are reported in the log and are never an error
- To use a newer feature, name the version that brought it in `needs`
- `tools/compat/` has mods written in every earlier way, and the tests run all of them
