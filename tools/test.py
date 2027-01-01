"""Runs the mod in a simple model instead of the game (the game is not needed).

    pip install lupa
    python tools/build.py
    python tools/test.py

With a folder any-demon-navi beside this one, the two are tested together (run the build.py of any-demon-navi first).
How it looks and really behaves cannot be tested here. Check that in the game.
"""
import json
import re
import sys

import radial
import released
from model import RIGHT, ROOT, Game, row

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
NAVI = ROOT.parent / "any-demon-navi"
FOLLOW = ROOT.parent / "demon-followers"
failed = 0


def ok(label, value):
    global failed
    print(("OK   " if value else "NG   ") + label)
    failed += not value


sample = ROOT / "build" / "yayoi-mcm-sample"
MENU = "Yayoi MCM"

a = Game()
ok("A mod that needs the menu does not start without it", not a.start(sample))
a.start(ROOT / "build" / "yayoi-mcm")
a.start(sample)
a.wait()
ok("It registers", "registered makiyayoi.yayoi-mcm-sample, 13 items" in a.log)
a.press("Enter", "Down", "BackSpace")
ok("While closed, only F8 does anything", a.text == "" and a.free)
a.press("F8")
ok("F8 opens it, and the controls of the game stop", MENU in a.text and a.g.ROWS == 0 and a.g.STOP and a.g.MOUSE == 1)
ok("While it is open, the party and the gauge in front of it are hidden. The windows on the screen are logged", a.covers == {"Hidden"} and "windows on the screen: " in a.log)
a.lua.execute('WINDOWS["/T.Party_2"] = { "WB_MapCharaPanel_C", "SelfHitTestInvisible" }')
a.wait(6)
ok("Windows made while it is open are hidden too", a.covers == {"Hidden"})
ok("The sample has no unknown names", "unknown" not in a.log)
ok("The mods are on the left, the settings of the first one on the right", "> Sample Mod" in a.text and "MCM Settings" in a.text and row(a.text, "Show Text") == (False, "Off"))
a.press("Enter")
def checks(game):                   # the drawn checkboxes from the top, as (height, filled)
    sizes = [(w["d"]["slot"]["Position"]["Y"], w["d"]["slot"]["Size"]["Y"]) for w in game.g.LIVE if w["d"]["slot"]["Size"]]
    return [(y, (y + 4, 8) in sizes) for y, size in sorted(sizes) if size == 16]


ok("Only an item that is off has an empty box", checks(a) == [(-278, False)])
ok("Enter goes to the settings on the right", row(a.text, "Show Text") == (True, "Off") and "見本の文字を出す" in a.text)
a.press("Enter")
ok("Turned on, the box is filled", checks(a) == [(-278, True)])
ok("Turning on or off reaches the mod at once", row(a.text, "Show Text")[1] == "On" and "yayoi-mcm sample" in a.text)
a.press("Down", "Right", "Right", "Left")
ok("Left and Right change a number", row(a.text, "Text Size") == (True, "32"))
for _ in range(20):
    a.press("Right")
ok("A number stops at its limit", row(a.text, "Text Size")[1] == "60")
a.press("Down", "Left")
ok("Left and Right go around at the ends of a choice", row(a.text, "Text Color") == (True, "[ Green ]"))
a.press("BackSpace", "Down", "Enter", "Down", "Right")
ok("The boxes of the mod before go away, only the one of Notifications is there", len(checks(a)) == 1 and checks(a)[0][0] != -278)
ok("Decimals change in clean steps too", row(a.text, "Hold Time") == (True, "0.6 s"))
version = json.loads((ROOT / "src" / "mod.json").read_text(encoding="utf-8"))["version"]
ok("The version comes after the name. A mod without one has only its name", f"\nMCM Settings  v{version}  by makiyayoi\n" in a.text and "Sample Mod  v" not in a.text)
a.press("F8")
a.wait()
ok("F8 closes it, and the controls of the game come back", MENU not in a.text and a.free)
saved = a.g.save_state()
ok("Only values other than the defaults are in the save", {k: dict(v) for k, v in saved["makiyayoi.yayoi-mcm"]["values"].items()} ==
   {"makiyayoi.yayoi-mcm": {"long_press": 0.6}, "makiyayoi.yayoi-mcm-sample": {"show": True, "size": 60, "color": "green"}})
a.press("F8")
ok("Opened again, it starts at the top of the list on the left", "> Sample Mod" in a.text and row(a.text, "Show Text") == (False, "On"))
a.press("Down", "Enter", "Down", "Left", "BackSpace", "Up", "Enter", "Enter")
ok("A value set back to its default leaves the save", "makiyayoi.yayoi-mcm" not in a.g.save_state()["makiyayoi.yayoi-mcm"]["values"]
   and a.g.save_state()["makiyayoi.yayoi-mcm"]["values"]["makiyayoi.yayoi-mcm-sample"]["show"] is None)
a.g.load_state(saved)
a.wait()
ok("Loading closes it, brings back the values of that save, and tells the mod", MENU not in a.text and a.free and "yayoi-mcm sample" in a.text)

# mouse
a.press("F8")


def point(game, x, y, width=1920):      # puts the mouse at a position counted from the middle of the screen
    game.g.MX, game.g.MY = width / 2 + x, 540 + y


BOXES = [w["d"]["slot"] for w in a.g.LIVE if w["d"]["slot"]["Size"] and w["d"]["slot"]["Size"]["Y"] > 100]
left = min(b["Position"]["X"] for b in BOXES)
right = max(b["Position"]["X"] + b["Size"]["X"] for b in BOXES)
ok("The window takes about 70% of the screen and is in the middle", left == -right and abs((right - left) / 1920 - 0.7) < 0.01
   and all(b["Position"]["Y"] == -b["Size"]["Y"] / 2 and b["Size"]["Y"] == 756 and b["Anchors"]["Minimum"]["X"] == 0.5 for b in BOXES))
def keys_fit(game, count):          # the key hints have two columns, and touch neither the rows of the settings nor the bottom edge
    keys = sorted((d["slot"]["Position"]["Y"], d["slot"]["Position"]["X"], d["set"]["Text"]) for d in (w["d"] for w in game.g.LIVE)
                  if d["set"]["Text"] and d["set"]["Font.Size"] == 12 and d["slot"]["Position"]["Y"] > 219)
    return len(keys) == count * 2 and {x for _, x, _ in keys} == {-260, -30} and all(t.isascii() and len(t) * 10 <= 230 for *_, t in keys) \
        and 378 - (keys[-1][0] + 18) >= 22


ok("The key hints of the list are in two columns", keys_fit(a, 3))
a.press("Enter")
ok("The key hints of the settings are in two columns, with space below", keys_fit(a, 5))
a.press("BackSpace")
point(a, -600, -314 + 5)
a.press("LeftMouseButton")
ok("A row of the list can be clicked", row(a.text, "Show Text") == (True, "On"))
point(a, -240, -314 + 31 + 5)
a.press("LeftMouseButton")
point(a, -284 + 520 + 138 - 15, -314 + 31 * 2 + 5)          # the "<" of the slider
a.press("LeftMouseButton")
ok("A setting can be changed by clicking", row(a.text, "Show Text")[1] == "Off" and row(a.text, "Text Size") == (True, "58"))
a.g.MX = 960 + 700
a.press("LeftMouseButton")
ok("A click outside the window changes nothing", row(a.text, "Text Size") == (True, "58"))
a.lua.execute("unreal.widget_layout.GetViewportSize = function() return { X = 3440, Y = 1440 } end")
point(a, -284 + 520 + 138 + 250 + 15, -314 + 31 * 2 + 5, 2580)      # the ">"
a.press("LeftMouseButton")
ok("Clicks hit the right place on a wide screen too", row(a.text, "Text Size") == (True, "60"))
a.press("Left")
a.g.BATTLE = True
a.wait()
ok("A battle closes it, and the controls come back", MENU not in a.text and a.free)
a.g.BATTLE = False
a.wait()

# gamepad (the hold time is set to 0.6 seconds)
a.hold_right(3)
ok("A short press of D-pad Right does not open it", MENU not in a.text)
a.g.CAMP = True
a.hold_right(9)
a.press("F8")
ok("It does not open during the main menu", MENU not in a.text and a.free)
a.g.CAMP = False
a.hold_right(9)
ok("Holding opens it with gamepad hints. The Right still held does not move anything", MENU in a.text and "D-pad Right / A\nSelect\n" in a.text and row(a.text, "Show Text") == (False, "Off"))
a.press("Gamepad_FaceButton_Bottom", "Gamepad_DPad_Down")
a.tick("Gamepad_FaceButton_Right", "Gamepad_FaceButton_Right")
still = "> Text Size" in a.text
a.tick(up="Gamepad_FaceButton_Right")
listed = MENU in a.text and "> Text Size" not in a.text
a.press("Gamepad_FaceButton_Right")
a.wait()
ok("B goes back to the list on release. Once more closes it", still and listed and MENU not in a.text and a.free)
HELP = {"en": "How long to hold", "ko": "십자 키 오른쪽을", "zh-Hans": "按住十字键右", "zh-Hant": "按住十字鍵右", "zh-Hans-CN": "按住十字键右", "fr": "How long to hold", "ja": "十字キー右を"}
for code, about in HELP.items():
    a.g.LG = code
    a.wait()
    a.press("F8", "Up", "Enter", "Down")
    ok(f"{code}: only the help texts are in that language, the rest is in English", about in a.text and row(a.text, "Hold Time") == (True, "0.6 s")
       and all(line.isascii() for line in a.text.split("\n") if about not in line))
    a.press("F8")


# list of choices
CHOICES = """
infinifusion.tick.on(function()
    if done then return end
    done = true
    local menu, items = infinifusion.mod("makiyayoi.yayoi-mcm"), {}
    for i = 1, 25 do items[i] = { name = "n" .. i, type = "choice", title = "Item " .. i, default = "c2", choices = {} } end
    for i, item in ipairs(items) do for k = 1, i == 2 and 12 or i == 3 and 1 or 5 do item.choices[k] = { value = "c" .. (i == 3 and 2 or k), title = "Choice " .. k } end end
    menu.changed.on("post", function(call) if call.arguments[1] == "drop" then infinifusion.log("told " .. call.arguments[2] .. "=" .. tostring(call.arguments[3])) end end)
    again = function() menu.register("drop", { title = "Drop", items = items }) end
    again()
end)"""


def dropped(game):
    """Gives the open list as (selected row, rows of the current value, number of rows, top, bottom), or None if closed."""
    all_ = [w["d"] for w in game.g.LIVE]
    back = [d["slot"] for d in all_ if d["slot"]["ZOrder"] == 95]
    if not back:
        return None
    texts = [(d["slot"]["Position"]["Y"], d["slot"]["Position"]["X"], d["set"]["Text"]) for d in all_ if d["slot"]["ZOrder"] == 96]
    rows = sorted(t for t in texts if "Choice" in t[2])
    now = [t[0] for t in texts if t[2] == "Current"]
    top_, height = back[0]["Position"]["Y"], back[0]["Size"]["Y"]
    assert len(back) == 1 and all(top_ <= t[0] and t[0] + 24 <= top_ + height for t in texts)
    return next(t[2][2:] for t in rows if t[2][0] == ">"), [t[2].strip("> ") for t in rows if t[0] in now], len(rows), top_, top_ + height


e = Game()
e.start(ROOT / "build" / "yayoi-mcm")
e.g.start("drop", lambda file: CHOICES if file == "main.lua" else None, e.lua.table("makiyayoi.yayoi-mcm"))
e.wait()
e.press("F8", "Enter", "Enter")
ok("Enter opens the choices below the item, with a mark at the present value", dropped(e)[:3] == ("Choice 2", ["Choice 2"], 5) and dropped(e)[3] > -314 + 20
   and "Backspace / Esc\nCancel\n" in e.text and "F8\nClose\n" in e.text and "Toggle / Open" not in e.text and keys_fit(e, 4))
e.press("Down", "Left", "Right")
ok("Up and Down move without changing the value. Left and Right do nothing", dropped(e)[:2] == ("Choice 3", ["Choice 2"]) and row(e.text, "Item 1") == (True, "[ Choice 2 ]"))
e.press("BackSpace")
ok("Backspace closes them without a change", dropped(e) is None and row(e.text, "Item 1") == (True, "[ Choice 2 ]") and "Toggle / Open" in e.text)
e.press("Enter", "MouseScrollDown", "MouseScrollDown", "Enter")
e.wait()
ok("The wheel moves, Enter chooses", dropped(e) is None and row(e.text, "Item 1") == (True, "[ Choice 4 ]") and e.log.endswith("n1=c4"))
e.press("Right")
ok("Left and Right change it without opening", row(e.text, "Item 1") == (True, "[ Choice 5 ]"))
e.press("Enter", "Down")
ok("The ends of the choices are connected", dropped(e)[0] == "Choice 1")
e.press("Up", "Up", "BackSpace", "Down", "Enter")
short = dropped(e)[2] == 6 and "2 / 12" in e.text
e.press(*["Down"] * 8)
ok("Many choices scroll", short and dropped(e)[0] == "Choice 10" and dropped(e)[2] == 6 and "10 / 12" in e.text)
e.press("Enter", "Down", "Enter", "Down", "Enter")
ok("A single choice is no problem", dropped(e) is None and row(e.text, "Item 2")[1] == "[ Choice 10 ]" and row(e.text, "Item 3") == (True, "[ Choice 1 ]"))
e.press(*["Up"] * 2)

inside = True
for i in range(1, 26):                  # opened from any row, it stays within the rows of the settings and does not cover its own row
    e.press("Enter")
    line = next(w["d"]["slot"]["Position"]["Y"] for w in e.g.LIVE if (w["d"]["set"]["Text"] or "").startswith(f"> Item {i}"))
    _, _, _, high, low = dropped(e)
    inside = inside and -345 <= high and low <= 151 + 1 and (high >= line + 20 or low <= line + 2)
    e.press("BackSpace", "Down")
ok("In every row they open below or above, wherever there is room", inside and "> Reset All" in e.text)
e.press("Down")

point(e, 224 + 30, -314 + 5)
e.press("LeftMouseButton")
opened = dropped(e)
point(e, 224 + 30, opened[3] + 6 + 27 * 2 + 5)
e.press("LeftMouseButton")
ok("A click opens them, and a click on a choice chooses it", opened[0] == "Choice 5" and dropped(e) is None and row(e.text, "Item 1") == (True, "[ Choice 3 ]"))
e.press("Enter")
point(e, -600, -314 + 27 + 5)
e.press("LeftMouseButton")
ok("A click outside only closes them without a change", dropped(e) is None and row(e.text, "Item 1") == (True, "[ Choice 3 ]"))
e.press("Gamepad_FaceButton_Bottom", "Gamepad_DPad_Down")
helped = "B\nCancel\n" in e.text and "A\nSelect\n" in e.text
e.tick("Gamepad_FaceButton_Right", "Gamepad_FaceButton_Right")
e.tick(up="Gamepad_FaceButton_Right")
cancelled = dropped(e) is None and row(e.text, "Item 1") == (True, "[ Choice 3 ]")
e.press("Gamepad_FaceButton_Bottom", "Gamepad_DPad_Down", "Gamepad_FaceButton_Bottom")
ok("Opening, cancelling and choosing work on a gamepad, with hints", helped and cancelled and dropped(e) is None and row(e.text, "Item 1") == (True, "[ Choice 4 ]"))

for how in ("F8", "a battle", "loading", "registering again"):
    e.press("Enter", "Down")
    was = dropped(e) is not None
    if how == "F8":
        e.press("F8")
    elif how == "a battle":
        e.g.BATTLE = True
        e.wait()
        e.g.BATTLE = False
    elif how == "loading":
        e.g.load_state(e.g.save_state())
    else:
        e.g.start("again", lambda file: 'infinifusion.tick.on(function() if d then return end d = true infinifusion.mod("makiyayoi.yayoi-mcm").register("drop", { title = "Drop", items = { { name = "n1", type = "choice", title = "Item 1", default = "c1", choices = { "c1", "c4" } } } }) end)' if file == "main.lua" else None, e.lua.table("makiyayoi.yayoi-mcm"))
    e.wait(12)
    gone = dropped(e) is None and (how == "registering again" or (e.text == "" and e.free))
    if how != "registering again":
        e.press("F8")
        gone = gone and dropped(e) is None and "> Drop" in e.text
        e.press("Enter")
    ok(f"With {how} while the choices are open, they do not stay", was and gone and row(e.text, "Item 1")[1].strip("[] ") in ("Choice 4", "c4"))
ok("No errors logged for the choices", not re.search(r'"\]:\d+:|cannot', e.log))

# sliders
SLIDE = """
infinifusion.tick.on(function()
    if AGAIN == nil then return end
    if AGAIN then
        _G.AGAIN = nil
        local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
        if not seen then
            seen = true
            menu.changed.on("post", function(call) if call.arguments[1] == "slide" then infinifusion.log("told " .. call.arguments[2] .. "=" .. tostring(call.arguments[3])) end end)
            menu.adjusted.on("post", function(call) infinifusion.log("adjusted " .. call.arguments[3] .. "=" .. call.arguments[4]) end)
        end
        menu.register("slide", { title = "Slide", items = {
            { name = "size", type = "number", title = "Size", default = 100, min = 10, max = 500, step = 5, unit = "%" },
            { name = "far", type = "number", title = "Far", default = 4.8, min = 2, max = 10, step = 0.2, unit = " m" },
            { name = "odd", type = "number", title = "Odd", default = 0, min = 0, max = 10, step = 4 },
            { name = "old", type = "number", title = "Old", default = 5, min = 0, max = 9, slider = false },
            { name = "long", type = "number", title = "Long", default = 5, min = 0, max = 9, unit = " kilometers per hour" },
            { name = "own", type = "number", title = "Own", value = 5, min = 0, max = 10 },
            { name = "flag", type = "toggle", title = "Flag", default = false },
            { name = "gone", type = "number", title = "Gone", default = 5, min = 0, max = 10, enabled_by = "flag" },
            { name = "page", type = "page", title = "Page", preview = true },
            { name = "in", type = "number", title = "Inside", default = 100, min = 10, max = 500, step = 5, unit = "%", page = "page" },
            { name = "list", type = "list", title = "List", default = "", rows = { { value = "a", title = "Ann", amount = 100 }, { value = "b", title = "Bob", amount = 50 } },
              amount = { title = "Tall", unit = "%", min = 10, max = 500, step = 5 } },
            { name = "plain", type = "list", title = "Plain", default = "", rows = { { value = "a", title = "Ann", amount = 1 } }, amount = { title = "Tall", min = 0, max = 5, slider = false } },
        } })
    end
end)"""
MOUSE = "LeftMouseButton"
BAR, SMALL = (-284 + 520 + 138, 250), (-940 + 420 + 96, 116)        # left edge and length of the bar


def knobs(game):                    # { height of the row: middle of the knob }
    slots = [w["d"]["slot"] for w in game.g.LIVE if w["d"]["slot"]["Size"]]
    return {int(b["Position"]["Y"]) - 4: b["Position"]["X"] + 4 for b in slots if b["Size"]["Y"] == 18}


def grab(game, x, y):
    point(game, x, y + 10)
    game.tick(MOUSE, MOUSE, dt=0.016)


def move(game, x, y=0, dt=0.016):
    point(game, x, y)
    game.tick(hold=MOUSE, dt=dt)


def drop(game):
    game.tick(up=MOUSE, dt=0.016)


def line_of(n):
    return -314 + 31 * n


s = Game()
s.g.AGAIN = True
s.start(ROOT / "build" / "yayoi-mcm")
s.g.start("slide", lambda file: SLIDE if file == "main.lua" else None, s.lua.table("makiyayoi.yayoi-mcm"))
s.wait()
s.press("F8", "Enter")
at_ = knobs(s)
ok("A number has a knob that shows where it is in its range", set(at_) == {line_of(n) for n in (0, 1, 2, 5, 7)} and abs(at_[line_of(0)] - (BAR[0] + 250 * 90 / 490)) <= 1
   and at_[line_of(2)] == BAR[0] and at_[line_of(5)] == BAR[0] + 125)
ok("slider = false and items with too long numbers have the look with < >", "<  5  >" in s.text and "<  5 kilometers per hour  >" in s.text and row(s.text, "Size") == (True, "100%"))
ok("The hints for a number mention dragging too, and fit in the window", "Left / Right / Drag\nChange\n" in s.text and keys_fit(s, 5))
grab(s, BAR[0] + 125, line_of(0))
s.wait(1)
jumped = row(s.text, "Size")
ok("A press on the bar gives the value of that place", jumped == (True, "255%") and "told size=255" in s.log)
drop(s)
move_ = [grab(s, BAR[0] + 125 + 4, line_of(0)), row(s.text, "Size")[1]][1]
move(s, BAR[0] + 4 + 25, 300)
half = row(s.text, "Size")[1]
move(s, 900, -500)
most = row(s.text, "Size")[1]
move(s, -900, 0)
least = row(s.text, "Size")[1]
drop(s)
point(s, BAR[0] + 200, 0)
s.tick()
ok("Grabbing the knob does not jump. It moves even off the bar, stops at the ends and ends on release", (move_, half, most, least, row(s.text, "Size")[1]) == ("255%", "60%", "500%", "10%", "10%"))
s.press("R")
ok("R brings back the default", row(s.text, "Size") == (True, "100%"))
grab(s, BAR[0] - 15, line_of(0))
one = row(s.text, "Size")[1]
for _ in range(6):
    move(s, BAR[0] - 15, dt=0.1)
several = row(s.text, "Size")[1]
move(s, 0, dt=0.1)
stays = row(s.text, "Size")[1]
drop(s)
ok("< takes one step down and goes on while held. It stops when the pointer leaves", one == "95%" and 60 <= int(several[:-1]) <= 90 and stays == several)
s.press("R")
grab(s, BAR[0] + 250 + 15, line_of(0))
drop(s)
ok("> takes one step up", row(s.text, "Size")[1] == "105%")
point(s, -284 + 520 + 10, line_of(1) + 10)
s.press(MOUSE)
ok("A click on the number only selects", row(s.text, "Far") == (True, "4.8 m"))
grab(s, BAR[0] + 101, line_of(1))
drop(s)
ok("Decimals fit the steps too", row(s.text, "Far")[1] == "5.2 m" and "told far=5.2" in s.log.splitlines()[-1] or s.wait(1) or "told far=5.2" in s.log)
grab(s, BAR[0] + 250, line_of(2))
end = row(s.text, "Odd")[1]
move(s, BAR[0] + 205)
drop(s)
ok("The right end reaches a maximum that does not fit the steps", end == "10" and row(s.text, "Odd")[1] == "8")
point(s, -284 + 520 + 5, line_of(3) + 10)
s.press(MOUSE)
ok("The < > of the look without a slider can be clicked", row(s.text, "Old") == (True, "4"))
grab(s, BAR[0] + 200, line_of(5))
drop(s)
s.wait(1)
ok("A value kept by the other mod can be moved too", row(s.text, "Own")[1] == "8" and "told own=8" in s.log)
grab(s, BAR[0] + 200, line_of(7))
drop(s)
ok("The knob of an item that cannot be selected does not move", row(s.text, "Gone") == (False, "5"))

s.press(*["Up"] * 5)
s.press("R")
s.tick("Right", "Right", dt=0.016)
first = row(s.text, "Size")[1]
for _ in range(10):
    s.tick(hold="Right")
slow = int(row(s.text, "Size")[1][:-1])
for _ in range(10):
    s.tick(hold="Right")
fast = int(row(s.text, "Size")[1][:-1])
s.tick()
ok("Left and Right take one step. Held long they get faster and stay on the steps", first == "105%" and 120 <= slow <= 145 and fast - slow >= 100 and fast % 5 == 0)
s.press("Down", "R", "Up", "R")
s.tick("Gamepad_DPad_Left", "Gamepad_DPad_Left", dt=0.016)
s.tick()
ok("On a gamepad it moves in single steps too, with the same hints", row(s.text, "Size") == (True, "95%") and "D-pad Left / Right\nChange\n" in s.text)

for how in ("F8", "a battle", "loading"):
    grab(s, BAR[0] + 125, line_of(0))
    if how == "F8":
        s.tick("F8", MOUSE)
    elif how == "a battle":
        s.g.BATTLE = True
        move(s, BAR[0])
        s.g.BATTLE = False
    else:
        s.g.load_state(s.g.save_state())
    kept = dict(s.g.save_state()["makiyayoi.yayoi-mcm"]["values"]["slide"])["size"]
    closed = s.text == ""
    s.tick()
    s.wait(12)
    done = s.free
    s.press("F8", "Enter")
    move(s, BAR[0] + 10)
    ok(f"With {how} while it is moved, the knob is not held on", closed and done and kept == 255 and row(s.text, "Size") == (True, "255%"))
    drop(s)
grab(s, BAR[0] + 125, line_of(0))
s.g.AGAIN = True
move(s, BAR[0] + 125)
move(s, BAR[0] + 125)
move(s, BAR[0] + 250)
ok("Registering again while it moves does not interrupt it", row(s.text, "Size") == (True, "500%"))
drop(s)

while not row(s.text, "Page")[0]:
    s.press("Down")
s.press("Enter")
grab(s, SMALL[0] + 58, line_of(0))
drop(s)
ok("In the narrow window at the left edge it fits the frame and can be moved", list(knobs(s).values()) == [SMALL[0] + 58] and SMALL[0] + SMALL[1] + 18 <= -940 + 680 - 24 and row(s.text, "Inside")[1] == "255%")
reach = set()
grab(s, SMALL[0], line_of(0))
for x in range(SMALL[1] + 1):
    move(s, SMALL[0] + x)
    reach.add(row(s.text, "Inside")[1])
drop(s)
ok("In the narrow window, 10 to 500% can still be set in single steps around 100%", {"90%", "95%", "100%", "105%", "110%"} <= reach)
s.press("BackSpace", "Down", "Enter")
ok("The number of a row in a long list has a knob too", len(knobs(s)) == 1 and "Tall 100%" in s.text and "F9 / F10 / Drag\nSmaller / Larger" in s.text)
grab(s, BAR[0] + 125, 158)
drop(s)
s.wait(1)
ok("Moving it changes the number of the selected row and tells the mod", "Tall 255%" in s.text and "adjusted a=255" in s.log)
s.press("Down")
ok("Another row moves the knob too", "Tall 50%" in s.text and abs(list(knobs(s).values())[0] - (BAR[0] + 250 * 40 / 490)) <= 1)
s.press("BackSpace", "Down", "Enter")
ok("With slider = false the number in the list has the other look", knobs(s) == {} and "F9 / F10\nSmaller" in s.text)
s.press("BackSpace")
ok("Closing the list goes back to the knobs of the settings", len(knobs(s)) == 5)
s.press("BackSpace", "Down", "Down")
s.press("F8")
s.wait(12)
ok("After closing nothing stays, and no errors are logged", s.text == "" and s.free and len(s.g.LIVE) == 0 and not re.search(r'"\]:\d+:|cannot|unknown|attempt', s.log))

# wrong registrations, many registrations, long texts
def client(game, name, code):
    game.g.start(name, lambda file: code if file == "main.lua" else None, game.lua.table("makiyayoi.yayoi-mcm"))


b = Game()
b.start(ROOT / "build" / "yayoi-mcm")
client(b, "bad", """
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
local base = { name = "x", type = "toggle", title = "x", default = true }
local function with(t) for k, v in pairs(base) do if t[k] == nil then t[k] = v end end return { title = "t", items = { t } } end
infinifusion.tick.on(function()
    if done then return end
    done = true
    for i, about in ipairs { {}, { title = "" }, with { type = "slider" }, with { default = 3 }, with { type = "number", default = 1 },
            with { type = "number", default = 9, min = 1, max = 5 }, with { type = "choice", default = "a", choices = {} },
            with { type = "choice", default = "a", choices = { "b" } }, with { type = "number", default = 1, min = 0, max = 5, step = 0 },
            { title = "t", items = { base, base } }, { title = "t", version = 2 }, { title = "t", author = 2 }, { title = "t", author = " " }, with { enabled_by = "x" }, with { enabled_by = "none" }, with { disabled_by = "x" }, with { disabled_by = "none" }, with { disabled_by = true },
            with { enabled_by = true }, { title = "t", items = { { name = "n", type = "number", title = "n", default = 1, min = 0, max = 5 }, with { enabled_by = "n" }.items[1] } },
            { title = "t", items = { base, { name = "y", type = "toggle", title = "y", default = true, enabled_by = "x" }, { name = "z", type = "screen", title = "z", enabled_by = "y" } } } } do
        local ok, why = pcall(menu.register, "bad", about)
        infinifusion.log(ok and "TAKEN " .. i or "refused: " .. tostring(why))
    end
end)""")
client(b, "many", """
infinifusion.tick.on(function()
    if done then return end
    done = true
    for i = 1, 30 do
        local items = {}
        for k = 1, 25 do items[k] = { name = "n" .. k, type = "toggle", title = i .. "-" .. k .. " とても長い名前の項目がここに入ります。まだまだ続くので、途中で切れます", default = false } end
        infinifusion.mod("makiyayoi.yayoi-mcm").register("mod" .. i, { title = "MOD" .. i, items = i ~= 2 and items or nil })
    end
end)""")
b.wait()
ok("A wrong registration is refused with a reason", b.log.count("refused: ") == 21 and "TAKEN" not in b.log and "bad: item 1 (x): type must be" in b.log)
b.press("F8", "Up", "Up")
ok("The selected row is visible in a long list", "> MOD30" in b.text and "MCM Settings" in b.text and "MOD1\n" not in b.text)
b.press("Enter", "Up", "Up")
ok("The selected row is visible among many settings. Long names are cut", re.search(r"> 30-25 .*\.\.\.", b.text) and "30-1 " not in b.text)
b.press("BackSpace", *["Down"] * 4, "Enter", "Enter", "Right", "Left")
ok("Selecting a mod without settings is no problem", "> MOD2" in b.text and "No settings" in b.text)

# not selectable while the item it depends on is off
GATED = """
infinifusion.tick.on(function()
    if done then return end
    done = true
    local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
    menu.changed.on("post", function(call) if call.arguments[1] == "gated" then infinifusion.log("told " .. call.arguments[2] .. "=" .. tostring(call.arguments[3])) end end)
    menu.open_screen.on("post", function() infinifusion.log("told open") end)
    menu.register("gated", { title = "Gated", items = {
        { name = "size", type = "number", title = "Size", default = 3, min = 0, max = 9, enabled_by = "on" },
        { name = "on", type = "toggle", title = "Enabled", default = true },
        { name = "list", type = "screen", title = "List", enabled_by = "on" },
        { name = "pick", type = "choice", title = "Pick", default = "a", choices = { "a", "b", "c" }, enabled_by = "on" },
        { name = "flag", type = "toggle", title = "Flag", default = true, enabled_by = "on" },
        { name = "free", type = "toggle", title = "Free", default = false } } })
end)"""


def dim(game):                      # texts in the dim color
    return {w["d"]["set"]["Text"].strip() for w in game.g.LIVE if w["d"]["set"]["Text"] and w["d"]["set"]["ColorAndOpacity"]["SpecifiedColor"]["R"] == 0.15}


f = Game()
f.start(ROOT / "build" / "yayoi-mcm")
client(f, "gated", GATED)
f.wait()
f.press("F8", "Enter")
ok("While it is on, every item can be selected", row(f.text, "Size") == (True, "3") and dim(f) == set())
f.press("Right", "Down", "Down", "Down", "Right", "Up", "Up", "Enter")
f.wait()
FAINT = {"Size", "4", "<", ">", "List", "Open", "Pick", "[ b ]", "Flag", "On"}
ok("Turned off, the items below it are dimmed and keep their values", dim(f) == FAINT and row(f.text, "Enabled") == (True, "Off") and row(f.text, "Pick") == (False, "[ b ]"))
box = [w["d"]["set"]["ColorAndOpacity"]["R"] for w in f.g.LIVE if w["d"]["slot"]["Size"] and w["d"]["slot"]["Size"]["Y"] == 16 and w["d"]["slot"]["Position"]["Y"] == -314 + 31 * 4 + 5]
ok("The box is dimmed too", box == [0.15])
f.press("Down")
skipped = row(f.text, "Free")[0]
f.press("Down", "Down")
skipped = skipped and row(f.text, "Enabled")[0]
f.press("MouseScrollUp", "MouseScrollUp")
skipped = skipped and row(f.text, "Free")[0]
f.press("Gamepad_DPad_Up")
ok("Up, Down and the wheel skip items that cannot be selected", skipped and row(f.text, "Enabled")[0])


def state(game):                    # (selected, value) of each item
    return [row(game.text, name) for name in ("Size", "Enabled", "List", "Pick", "Flag", "Free")]


before, told = state(f), f.log.count("told ")
for line in (0, 2, 3, 4):
    for x in (-240, -284 + 520 + 5, -284 + 520 + 60):
        point(f, x, -314 + 31 * line + 5)
        f.press("LeftMouseButton")
f.wait()
f.press("F8")
f.wait()
f.press("F8", "Enter")
ok("Clicking such an item does nothing. Even at the top, it starts at one that can be selected", before == state(f) and f.log.count("told ") == told)
off = f.g.save_state()
f.press("Enter", "Up", "Left")
f.wait()
ok("Turned on again, they can be changed", dim(f) == set() and row(f.text, "Size") == (True, "3") and row(f.text, "Pick")[1] == "[ b ]")
f.press("Down", "Down", "Down", "Enter")
f.g.load_state(off)
f.wait()
f.press("F8")
ok("A save that is off loads with dimmed items", dim(f) == FAINT and f.g.save_state()["makiyayoi.yayoi-mcm"]["values"]["gated"]["pick"] == "b")
f.press("F8")
f.wait()
ok("No errors logged (while off)", f.free and not re.search(r'"\]:\d+:|cannot', f.log))
f.lua.execute('for _, w in pairs(WINDOWS) do w[2] = "Hidden" end')
f.start(ROOT / "build" / "yayoi-mcm")
ok("Reloaded while open, the party does not stay hidden", (f.wait(), f.covers)[1] == {"SelfHitTestInvisible"})
f.press("F8")

# not selectable while another item is on
SHUT = """
infinifusion.tick.on(function()
    if done then return end
    done = true
    local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
    menu.changed.on("post", function(call) if call.arguments[1] == "shut" then infinifusion.log("told " .. call.arguments[2] .. "=" .. tostring(call.arguments[3])) end end)
    menu.pressed.on("post", function() infinifusion.log("told pressed") end)
    local now = menu.register("shut", { title = "Shut", items = {
        { name = "on", type = "toggle", title = "Enabled", default = true },
        { name = "auto", type = "toggle", title = "Auto", default = false, enabled_by = "on" },
        { name = "next", type = "toggle", title = "Next", default = false, enabled_by = "on", disabled_by = "auto" },
        { name = "size", type = "number", title = "Size", default = 3, min = 0, max = 9, disabled_by = "auto" },
        { name = "key", type = "key", title = "Key", default = "K", disabled_by = "auto" },
        { name = "last", type = "toggle", title = "Last", default = false } } })
    infinifusion.log("first " .. tostring(now.next))
end)"""


def rows_of(game):
    return [row(game.text, name) for name in ("Enabled", "Auto", "Next", "Size", "Last")]


f = Game()
f.start(ROOT / "build" / "yayoi-mcm")
client(f, "shut", SHUT)
f.wait()
f.press("F8", "Enter", "Down", "Down", "Enter", "Up")
f.wait()
ok("disabled_by: while the other one is off, all can be changed", rows_of(f) == [(False, "On"), (True, "Off"), (False, "On"), (False, "3"), (False, "Off")] and dim(f) == set() and "told next=true" in f.log)
n = f.log.count("told next")
f.press("Enter")
f.wait()
ok("disabled_by: turned on, they are dimmed, and a toggle looks off", rows_of(f) == [(False, "On"), (True, "On"), (False, "Off"), (False, "3"), (False, "Off")] and dim(f) == {"Next", "Off", "Size", "3", "<", ">", "Key", "[ K ]"})
point(f, -284 + 520 + 5, -314 + 31 * 2 + 5)
f.press("LeftMouseButton")
f.wait()
ok("disabled_by: its value is kept, and a click changes nothing", f.log.count("told next") == n and f.g.save_state()["makiyayoi.yayoi-mcm"]["values"]["shut"]["next"] is True)
f.press("Down")
ok("disabled_by: Down skips them", row(f.text, "Last")[0])
state_on = f.g.save_state()
f.press("F8")
f.wait(12)
f.press("K")
f.wait()
ok("disabled_by: a key does not work meanwhile", "told pressed" not in f.log)
f.press("F8", "Enter", "Down", "Enter")
f.wait()
ok("disabled_by: turned off again, the value from before is back", rows_of(f)[1:3] == [(True, "Off"), (False, "On")] and dim(f) == set())
f.press("Enter", "Up", "Enter")
f.wait()
ok("disabled_by: together with enabled_by", rows_of(f)[:3] == [(True, "Off"), (False, "On"), (False, "Off")] and {"Auto", "Next", "Size"} <= dim(f))
f.press("Enter", "Down", "Enter", "Down")
was = row(f.text, "Next")[0]
f.g.load_state(state_on)
f.wait()
f.press("F8", "Enter")
f.wait()
ok("disabled_by: a save in which it is on, loaded while such an item is selected", was and not row(f.text, "Next")[0] and row(f.text, "Next")[1] == "Off")
ok("disabled_by: no errors logged", not re.search(r'"\]:\d+:|cannot|unknown', f.log))
f.lua.execute("WINDOWS = {}")
f.press("F8")
f.wait()
ok("If the windows disappear while it is open, it still closes and the controls come back", f.text == "" and f.g.ROWS == 130 and not f.g.STOP)

# failed restores after a battle started
r = Game()
r.start(ROOT / "build" / "yayoi-mcm")
r.wait()
r.press("F8")
r.lua.execute('for w in pairs(LIVE) do w.remove = function() error("gone") end end')
r.g.STUCK_WINDOW, r.g.BATTLE = True, True
r.wait()
ok("If removing texts and windows fails when a battle begins, controls and cursor still come back", r.g.ROWS == 130 and not r.g.STOP and r.g.MOUSE == 0 and r.covers == {"Hidden"})
r.g.STUCK_WINDOW = False
r.wait(6)
ok("A party left hidden comes back by itself during the battle", r.free)
r.lua.execute("LIVE = {}")
r.g.BATTLE, r.g.STUCK_WINDOW = False, True
r.wait()
r.press("F8", "F8")
r.press("F8")
r.g.STUCK_WINDOW = False
r.press("F8")
ok("Opened again before that, it comes back at the next closing", r.free)
r.wait()
r.g.ROWS = 0
r.press("F8", "F8")
r.wait(12)
ok("If the buttons are still empty, they are read again at the next opening", r.g.ROWS == 130 and r.g.RELOADS == 1 and not r.g.STOP)

# the text of an item with an own screen
h = Game()
h.start(ROOT / "build" / "yayoi-mcm")
client(h, "shown", """
local menu, step = infinifusion.mod("makiyayoi.yayoi-mcm"), 0
infinifusion.tick.on(function()
    if step == NEXT then return end
    step = NEXT
    if step == 1 then menu.register("shown", { title = "Shown", items = { { name = "a", type = "screen", title = "Plain" },
        { name = "b", type = "screen", title = "Named", value = "First" }, { name = "c", type = "toggle", title = "c", default = true } } })
    elseif step == 2 then menu.show_value("shown", "b", { en = "Second", ja = "二番目" })
    elseif step == 3 then menu.show_value("shown", "b", nil)
    elseif step == 4 then
        for _, x in ipairs { { "shown", "c", "x" }, { "none", "b", "x" }, { "shown", "b", 5 }, { "shown", "b", "" } } do
            infinifusion.log(pcall(menu.show_value, x[1], x[2], x[3]) and "TAKEN" or "refused")
        end
    end
end)""")
seen = []
for h.g.NEXT in (1, 2, 3, 4):
    h.wait()
    if h.g.NEXT == 1:
        h.press("F8")
    seen.append(row(h.text, "Named")[1])
ok("The text of a screen item can be changed while the menu is open. Without one it says Open", seen == ["First", "二番目", "Open", "Open"] and row(h.text, "Plain")[1] == "Open")
ok("Items that are not screens and values that are not texts are refused", h.log.count("refused") == 4 and "TAKEN" not in h.log)

# items whose mod keeps the value, and telling what is being looked at
o = Game()
o.start(ROOT / "build" / "yayoi-mcm")
client(o, "own", """
local menu, step = infinifusion.mod("makiyayoi.yayoi-mcm"), 0
menu.changed.on("post", function(call) infinifusion.log("changed " .. call.arguments[2] .. "=" .. tostring(call.arguments[3])) end)
menu.viewing.on("post", function(call) infinifusion.log("view [" .. call.arguments[1] .. "][" .. call.arguments[2] .. "][" .. call.arguments[3] .. "]") end)
local function items(name, value) return { title = "Own", items = { { name = "on", type = "toggle", title = "On", default = true },
    { name = name, type = "number", title = "Size " .. name, min = 10, max = 500, step = 5, default = 100, value = value, page = "p" },
    { name = "p", type = "page", title = "Page", preview = true, enabled_by = "on", empty = "Nobody" } } } end
infinifusion.tick.on(function()
    if step == NEXT then return end
    step = NEXT
    if step == 1 then for k, v in pairs(menu.register("own", items("a", 70))) do infinifusion.log("got " .. k .. "=" .. tostring(v)) end
    elseif step == 2 then menu.show_value("own", "a", 85); infinifusion.log(pcall(menu.show_value, "own", "a", 9999) and "TAKEN" or "refused")
    elseif step == 3 then menu.register("own", items("b", 200))
    elseif step == 4 then infinifusion.log(pcall(menu.register, "own", items("c", 5)) and "TAKEN" or "refused")
    elseif step == 5 then local x = items("a", 70); table.remove(x.items, 2); menu.register("own", x)
    elseif step == 6 then local x = items("a", 70); table.remove(x.items, 3); infinifusion.log(select(2, pcall(menu.register, "own", x)))
    elseif step == 7 then menu.register("own", { title = "Own", items = { items("a", 70).items[1] } }) end
end)""")
def boxes(game):                    # (left edge, width) of the drawn windows
    return sorted((w["d"]["slot"]["Position"]["X"], w["d"]["slot"]["Size"]["X"]) for w in game.g.LIVE if w["d"]["slot"]["Size"] and w["d"]["slot"]["Size"]["Y"] > 500)


o.g.NEXT = 1
o.wait()
ok("An item with a value of its own sends no changed when it registers", "got a=70" in o.log and "changed a" not in o.log and "changed on=true" in o.log)
o.press("F8")
wide = boxes(o)
at_list = "view [own][][]" in o.log
o.press("Enter")
ok("Items inside a page are not on the right panel", row(o.text, "Page") == (False, "Open") and row(o.text, "Size a") is None and boxes(o) == wide)
o.press("Enter", "Down", "Down")
ok("A page cannot be selected while it is off", row(o.text, "On") == (True, "Off"))
o.press("Enter", "Down", "Right")
on_main = boxes(o) == wide and row(o.text, "Page") == (True, "Open")
o.press("Enter", "Right")
o.wait(1)
ok("A change in the menu changes the value and tells the mod", row(o.text, "Size a") == (True, "75"))
ok("The change reaches the other mod", "changed a=75" in o.log)
ok("The mod and item in view are told", at_list and "view [own][on][]" in o.log and "view [own][p][]" in o.log and "view [own][a][p]" in o.log)
ok("A page with preview hides the list and becomes a narrow window at the left edge", on_main and "Own - Page" in o.text and len(wide) == 2 and boxes(o) == [(-940, 680)] and "Yayoi MCM" not in o.text)
o.g.NEXT = 2
o.wait()
ok("The other mod can change the value. Outside the range it is refused", row(o.text, "Size a")[1] == "85" and "refused" in o.log and "TAKEN" not in o.log)
o.g.NEXT = 3
o.wait()
ok("The screen keeps up when items change while it is open", row(o.text, "Size b")[1] == "200" and row(o.text, "Size a") is None)
o.g.NEXT = 4
o.wait()
ok("A value of its own outside the range refuses the registration", o.log.count("refused") == 2 and "TAKEN" not in o.log)
o.press("Escape")
ok("Esc goes back one step to the wide window, with the page item selected", boxes(o) == wide and "Yayoi MCM" in o.text and row(o.text, "Page")[0])
def mouse(game, x, y):
    game.g.MX, game.g.MY = 960 + x, 540 + y
    game.press("LeftMouseButton")


mouse(o, -200, -314 + 31 + 10)
opened = boxes(o) == [(-940, 680)]
mouse(o, -940 + 420 + 96 + 116 + 15, -314 + 10)
clicked = row(o.text, "Size b")
ok("A page can be opened and values changed with the mouse", opened and clicked == (True, "205"))
mouse(o, 300, 0)
ok("A click outside the page does nothing", boxes(o) == [(-940, 680)])
mouse(o, -900, -314 + 31 + 10)
ok("Back works with the mouse alone", boxes(o) == wide and row(o.text, "Page")[0])
o.press("Enter", "Up", "Enter")
back = boxes(o) == wide and row(o.text, "Page")[0]
o.press("Gamepad_FaceButton_Bottom", "Gamepad_DPad_Down", "Gamepad_FaceButton_Bottom")
ok("Back can be selected with keyboard and gamepad too", back and boxes(o) == wide and row(o.text, "Page")[0])
o.press("Gamepad_FaceButton_Bottom")
opened = boxes(o) == [(-940, 680)]
o.press("Gamepad_DPad_Left")
changed = row(o.text, "Size b")
o.tick("Gamepad_FaceButton_Right", "Gamepad_FaceButton_Right")
o.tick(up="Gamepad_FaceButton_Right")
ok("Opening, changing and going back work on a gamepad", opened and changed == (True, "200") and row(o.text, "Page")[0])
o.g.NEXT = 5
o.wait()
o.press("Enter")
ok("An empty page shows its text, and no key breaks it", "Nobody" in o.text and boxes(o) == [(-940, 680)])
o.press("Down", "Up", "Left", "Right")
ok("Going back from an empty page works", "Nobody" in o.text and (o.press("BackSpace") or row(o.text, "Page")[0]))
o.g.NEXT = 6
o.wait()
ok("An item that names a missing page is refused", "page must name a page of this mod" in o.log)
o.press("Enter")
o.g.NEXT = 7
o.wait()
ok("If the open page disappears, it goes back to the right panel", boxes(o) == wide and row(o.text, "On")[0])
o.press("BackSpace", "F8")
o.wait(1)
ok("After closing, nothing is in view", o.log.endswith("view [][][]") and o.free)
ok("Values kept by the other mod are not in the save data of the menu", not (o.g.save_state()["makiyayoi.yayoi-mcm"] or {"values": None})["values"])

# headings, buttons, back to the default
BUTTONS = """
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
for _, what in ipairs { "changed", "pressed" } do
    menu[what].on("post", function(call) infinifusion.log(what .. " " .. call.arguments[2] .. "=" .. tostring(call.arguments[3])) end)
end
infinifusion.tick.on(function()
    if NEXT == 2 then NEXT = 3; menu.show_value("press", "go", "7") end
    if done then return end
    done = true
    menu.register("press", { title = "Press", items = {
        { type = "header", title = "First" },
        { name = "a", type = "number", title = "A", default = 3, min = 0, max = 9 },
        { name = "on", type = "toggle", title = "On", default = true },
        { type = "header", title = "Second" }, { name = "h", type = "header", title = "Third" },
        { name = "go", type = "button", title = "Go" },
        { name = "ask", type = "button", title = "Ask", confirm = "Really?", enabled_by = "on" },
        { name = "sub", type = "page", title = "Sub" },
        { type = "header", title = "Inside", page = "sub" },
        { name = "c", type = "choice", title = "C", default = "x", choices = { "x", "y" }, page = "sub" },
        { name = "mine", type = "number", title = "Mine", value = 5, min = 0, max = 9 },
        { name = "both", type = "number", title = "Both", value = 5, default = 2, min = 0, max = 9 } } })
    menu.register("heads", { title = "Heads", items = { { type = "header", title = "Alone" } } })
    menu.register("one", { title = "One", items = { { name = "a", type = "toggle", title = "A", default = true } } })
end)"""
p = Game()
p.start(ROOT / "build" / "yayoi-mcm")
client(p, "press", BUTTONS)
p.g.load_state(p.lua.eval('{ ["makiyayoi.yayoi-mcm"] = { values = { press = { a = 5, c = "y", gone = 8 }, other = { z = 1 } } } }'))
p.wait()


def news():                         # what was told since the last look
    found = re.findall(r"^press: (.*)$", p.log, re.M)
    fresh = found[news.seen:]
    news.seen = len(found)
    return fresh


news.seen = 0


def at():
    found = re.findall(r"^> (.*)$", p.text, re.M)
    return found[-1]


p.press("F8", "Enter")
ok("Headings are not indented and cannot be selected", "\nFirst\n" in p.text and at() == "A")
walk = []
for _ in range(8):
    walk.append(at())
    p.press("Down")
ok("Up and Down skip headings. Reset All comes last", walk == ["A", "On", "Go", "Ask", "Sub", "Mine", "Both", "Reset All"] and at() == "A")
point(p, -200, -314 + 5)
p.press("LeftMouseButton")
ok("A click on a heading does nothing", at() == "A")
p.press("Down", "Down")
news()
p.press("Left", "Right")
idle = news() == []
p.press("Enter")
ok("A button tells the mod while the menu stays open, and shows that it was pressed", idle and MENU in p.text and row(p.text, "Go") == (True, "Pressed") and news() == ["pressed go=false"])
p.wait(12)
ok("The mark disappears after about a second", row(p.text, "Go") == (True, "Run"))
p.press("Enter")
p.g.NEXT = 2
p.wait(2)
ok("The other mod can change the text of a button. It shows at once", row(p.text, "Go") == (True, "7") and news() == ["pressed go=false"])
p.press("Down", "Enter")
ok("A button with confirm asks first, starting at Cancel", "Really?" in p.text and "> Cancel" in p.text and news() == [])
p.press("Enter")
no = news() == [] and "Cancel\n" not in p.text
p.press("Enter", "Down", "BackSpace")
no = no and news() == [] and at() == "Ask"
p.press("Enter", "Down", "Enter")
p.wait(1)
ok("Cancelling does nothing, choosing tells the mod", no and news() == ["pressed ask=false"])
p.press("Gamepad_FaceButton_Bottom", "Gamepad_DPad_Down", "Gamepad_FaceButton_Bottom")
p.wait(1)
ok("Confirming works on a gamepad too", news() == ["pressed ask=true"])
p.press("Up", "Up", "Up", "R")
p.wait(1)
ok("R sets only the selected item back to its default", row(p.text, "A") == (True, "3") and news() == ["changed a=3"])
p.press("Right", "Gamepad_FaceButton_Left")
p.wait(1)
ok("X does it on a gamepad, with a hint", row(p.text, "A") == (True, "3") and "X\nReset to Default\n" in p.text and keys_fit(p, 5))
p.press("R", "Down", "Down", "R", *["Down"] * 3, "R")
news()
ok("With nothing to reset, nothing happens. A value without a known default stays", row(p.text, "Mine") == (True, "5"))
p.press("Down", "Down", "Enter")
sure = "Are you sure?" in p.text and "> Cancel" in p.text
p.press("Enter")
p.wait(1)
sure = sure and news() == [] and row(p.text, "Both") == (False, "5")
p.press("Enter", "Up", "LeftMouseButton")
p.press("Enter", "Up", "Enter")
p.wait(1)
ok("Reset All asks first, and resets the items inside pages too", sure and row(p.text, "Reset All") == (True, "Done") and sorted(news()) == ["changed both=2", "changed c=x"])
ok("Reset All also clears items no longer registered, and keeps the values of other mods", {k: dict(v) for k, v in p.g.save_state()["makiyayoi.yayoi-mcm"]["values"].items()} == {"other": {"z": 1}})
p.press("BackSpace", "Down", "Enter", "Enter", "R")
heads = "Alone" in p.text and "> Heads" in p.text
p.press("Down", "Enter")
ok("A mod with headings only is no problem. With a single value there is no Reset All", heads and "> One" in p.text and row(p.text, "A") == (True, "On") and "Reset All" not in p.text)
p.press("F8")
p.wait()
ok("After closing all is as before (buttons)", p.free and p.text == "" and not re.search(r'"\]:\d+:|cannot', p.log))

# only the key hints that work
v = Game()
v.start(ROOT / "build" / "yayoi-mcm")
client(v, "press", BUTTONS)
v.wait()
v.press("F8", "Enter")
hints = lambda: ("Reset to Default" in v.text, "\nChange\n" in v.text)
seen = [hints()]
for _ in range(6):
    v.press("Down")
    seen.append(hints())
ok("The hints for R and Left / Right are shown only for items where they work", seen == [(True, True), (True, True), (False, False), (False, False), (False, False), (False, True), (True, True)])
v.press("Down", "Gamepad_DPad_Up", "Gamepad_DPad_Down")
ok("The hints for a gamepad do the same (Reset All)", hints() == (False, False) and "D-pad Up / Down" in v.text and keys_fit(v, 3))

# assigning keys
KEYED = """
local ME = "%s"
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
for _, what in ipairs { "changed", "pressed" } do
    menu[what].on("post", function(call) if call.arguments[1] == ME then infinifusion.log(what .. " " .. call.arguments[2] .. "=" .. tostring(call.arguments[3])) end end)
end
infinifusion.tick.on(function()
    if done then return end
    done = true
    for _, wrong in ipairs { "F8", "F6", "Gamepad_FaceButton_Top", "f7", 5 } do
        infinifusion.log(pcall(menu.register, ME, { title = "x", items = { { name = "a", type = "key", title = "A", default = wrong } } }) and "TAKEN" or "refused")
    end
    menu.register(ME, { title = "Mod " .. ME, items = { { name = "a", type = "key", title = "Key A", default = "F7" },
        { name = "b", type = "key", title = "Key B", default = "" },
        { name = "on", type = "toggle", title = "On", default = true },
        { name = "c", type = "key", title = "Key C", default = "K", enabled_by = "on" },
        { name = "sub", type = "page", title = "Sub", enabled_by = "on" },
        { name = "d", type = "key", title = "Key D", default = "L", page = "sub" } } })
end)"""
GAME_KEYS = """
local get = unreal.object.get
unreal.object.get = function(o, k)
    if k == "ActionMappings" and ROWS > 0 then
        local t = { { ActionName = "Map_AutoHeal", Key = "Three" }, { ActionName = "Utl_Action", Key = "G" }, { ActionName = "Map_Dash", Key = { KeyName = "J" } } }
        for i = 4, ROWS do t[i] = {} end
        return t
    elseif k == "AxisMappings" then return { { AxisName = "MoveForward", Key = "W" }, { AxisName = "LookUp", Key = "I" } } end
    return get(o, k)
end"""
k = Game()
k.lua.execute(GAME_KEYS)
k.start(ROOT / "build" / "yayoi-mcm")
client(k, "one", KEYED % "one")
client(k, "two", KEYED % "two")
k.g.load_state(k.lua.eval('{ ["makiyayoi.yayoi-mcm"] = { values = { two = { a = "P", c = "O", d = "Gone" } } } }'))
k.wait()


def heard(who="one"):               # what was told since the last look
    found = re.findall(rf"^{who}: ((?:changed|pressed) .*)$", k.log, re.M)
    fresh = found[heard.seen.get(who, 0):]
    heard.seen[who] = len(found)
    return fresh


heard.seen = {}
ok("A default key that cannot be used refuses the registration", k.log.count("refused") == 10 and "TAKEN" not in k.log)
ok("Registering gives the remembered key. An unknown key goes back to the default", {"changed a=P", "changed c=O", "changed d=L"} <= set(heard("two")) and "changed a=F7" in heard())
k.press("F7", "K", "L", "G")
k.wait()
ok("A press on the field reaches only the mod with that key", heard() == ["pressed a=false", "pressed c=false", "pressed d=false"] and heard("two") == ["pressed d=false"])
for name, on, off in (("Menu", "CAMP = true", "CAMP = false"), ("a battle", "BATTLE = true", "BATTLE = false"), ("Another screen", "STOP = true", "STOP = false")):
    k.lua.execute(on)
    k.wait()
    k.press("F7")
    k.lua.execute(off)
    k.wait()
    ok(f"{name}: a press is not passed on", heard() == [])
k.press("F8", "Enter", "K")
k.wait()
ok("Nothing arrives while the menu is open. The name of the key is shown", heard() == [] and row(k.text, "Key A") == (True, "[ F7 ]") and row(k.text, "Key B")[1] == "[ None ]")
k.press("Left", "Right")
ok("Left and Right do not change it", heard() == [] and row(k.text, "Key A")[1] == "[ F7 ]")
k.press("Enter")
ok("Enter waits for a key, and the hints change", row(k.text, "Key A") == (True, "Press a key...") and "Any other key\nUse this key\n" in k.text and "Reset to Default" not in k.text and keys_fit(k, 3))
k.press("Up", "Enter", "F6", "Gamepad_FaceButton_Top", "LeftShift")
waits = row(k.text, "Key A") == (True, "Press a key...")
k.press("BackSpace")
ok("Keys that cannot be used do nothing, and Backspace cancels", waits and row(k.text, "Key A") == (True, "[ F7 ]"))
k.press("Enter", "R")
k.wait()
ok("A free key is set at once. R, which the menu uses, is possible too", row(k.text, "Key A") == (True, "[ R ]") and heard() == ["changed a=R"])
k.press("R")
k.wait()
ok("R resets to the default when not waiting", row(k.text, "Key A") == (True, "[ F7 ]") and heard() == ["changed a=F7"])
k.press("Enter", "P")
ok("If another mod uses the key, its name is shown and it asks", "P is already used by: Mod two - Key A" in k.text and "> Cancel" in k.text and row(k.text, "Key A")[1] == "[ F7 ]")
k.press("Enter")
no = row(k.text, "Key A") == (True, "[ F7 ]")
k.press("Enter", "P", "Down", "Enter")
k.wait()
ok("You can cancel or use it anyway", no and row(k.text, "Key A") == (True, "[ P ]  (shared)") and "Also used by: Mod two - Key A" in k.text and heard() == ["changed a=P"])
k.press("Down", "Enter", "Three")
heal = "3 is already used by: the game (Auto Heal)" in k.text
k.press("BackSpace", "Enter", "J")
dash = "the game (Dash)" in k.text
k.press("BackSpace", "Enter", "W")
move = "the game (Move)" in k.text
k.press("BackSpace", "Enter", "K")
same = "Mod one - Key C" in k.text
k.press("BackSpace", "Enter", "G")
k.wait()
ok("It asks for keys of the game and of the same mod too. Keys used only in menus do not count", heal and dash and move and same and row(k.text, "Key B") == (True, "[ G ]") and heard() == ["changed b=G"])
k.press("Enter")
k.tick("Escape", "Escape")
stay = row(k.text, "Key B") == (True, "Press a key...")
k.tick(up="Escape")
k.wait()
ok("Releasing Esc removes the key. The menu stays open", stay and row(k.text, "Key B") == (True, "[ None ]") and heard() == ["changed b="])
k.press("Gamepad_FaceButton_Bottom")
pads = "Keyboard key\n" in k.text and "B\nCancel\n" in k.text
k.tick("Gamepad_FaceButton_Right", "Gamepad_FaceButton_Right")
k.tick(up="Gamepad_FaceButton_Right")
ok("Waiting and cancelling work on a gamepad", pads and row(k.text, "Key B") == (True, "[ None ]"))
k.press("Enter", "P")
asked = "already used" in k.text
k.press("Escape")
ok("Esc closes only the question", asked and "already used" not in k.text and row(k.text, "Key B") == (True, "[ None ]"))
k.tick("Escape", "Escape")
stay = MENU in k.text and not k.free
k.tick(up="Escape")
k.wait(12)
ok("Releasing Esc closes the menu from the settings too, and the controls come back", stay and k.text == "" and k.free and heard() == [])
k.press("F8", "Escape")
k.wait(12)
ok("Esc closes it from the list on the left too", k.text == "" and k.free)
k.press("Escape")
k.wait()
ok("Esc does nothing while the menu is closed", k.text == "" and k.free)
k.press("F8", "Enter", "Down")
point(k, -284 + 520 + 20, -314 + 5)
k.press("LeftMouseButton")
mouse_in = row(k.text, "Key A") == (True, "Press a key...")
k.press("LeftMouseButton")
ok("A click waits, another one cancels", mouse_in and row(k.text, "Key A")[1].startswith("[ P ]"))
k.press("Enter", "F8")
k.wait(12)
closed = k.text == "" and k.free
k.press("P")
k.wait()
ok("Closing with F8 while waiting leaves all as before. A shared key reaches both", closed and "pressed a=false" in heard() and "pressed a=false" in heard("two"))
k.press("F8", "Enter", "Enter")
k.g.load_state(k.g.save_state())
k.wait(12)
ok("Loading while waiting leaves all as before", k.text == "" and k.free)
k.press("F8", "Enter", "Down", "Down", "Enter", "F8")
k.wait(12)
heard()
k.press("K", "L")
k.wait()
ok("While Enabled is off, the keys of items below it and inside pages do nothing", heard() == [])
# author
n = Game()
n.start(ROOT / "build" / "yayoi-mcm")
for name, more in (("n1", 'author = "Someone"'), ("n2", 'version = "1.0.0"'), ("n3", ""), ("n4", 'version = "1.0.0", author = "' + "Long Name " * 30 + '"'), ("n5", 'author = "Two\\nLines"')):
    client(n, name, 'infinifusion.tick.on(function() if done then return end done = true infinifusion.mod("makiyayoi.yayoi-mcm").register("%s", { title = "Mod %s", items = {}, %s }) end)' % (name, name, more))
n.wait()
n.press("F8")
heads = []
for _ in range(5):
    heads.append([d["set"]["Text"] for d in (w["d"] for w in n.g.LIVE) if d["set"]["Text"] and d["set"]["Font.Size"] == 14 and d["set"]["Text"].startswith("Mod n")])
    n.press("Down")
ok("The author is to the right of the version. A missing, too long or multi-line version or author is no problem", [h[:1] for h in heads[:3]] == [["Mod n1  by Someone"], ["Mod n2  v1.0.0"], ["Mod n3"]]
   and heads[3][0].startswith("Mod n4  v1.0.0  by Long Name") and heads[3][0].endswith("...") and len(heads[3][0]) <= 90 and heads[4] == ["Mod n5  by Two Lines"])

# the key that opens this screen
k.press("F8")
k.press("Up", "Enter")
ok("MCM Settings has Open Key", row(k.text, "Open Key") == (True, "[ F8 ]") and "Esc / F8" not in k.text)
k.press("Enter")
waiting = row(k.text, "Open Key") == (True, "Press a key...") and "No key" not in k.text and keys_fit(k, 2)
k.press("Enter", "R", "Gamepad_FaceButton_Bottom")
none = row(k.text, "Open Key") == (True, "Press a key...")
k.press("Escape")
ok("It cannot be empty or R, and Esc cancels", waiting and none and row(k.text, "Open Key") == (True, "[ F8 ]"))
k.press("Enter", "F8")
ok("Pressing the present key keeps it, without closing", row(k.text, "Open Key") == (True, "[ F8 ]"))
k.press("Enter", "Three")
ok("It asks if the game uses the key", "the game (Auto Heal)" in k.text)
k.press("Escape", "Enter", "PageDown", "F8")
ok("After the change, F8 no longer closes it", row(k.text, "Open Key") == (True, "[ Page Down ]"))
k.press("BackSpace")
ok("The hints show the new key", "Esc / Page Down\nClose\n" in k.text and keys_fit(k, 3))
k.press("PageDown")
k.wait(12)
shut = k.text == "" and k.free
k.press("F8")
k.wait()
still = k.text == ""
k.press("PageDown")
ok("The new key opens and closes it, and F8 does not open it", shut and still and MENU in k.text)
k.press("Enter", "Enter", "F8")
k.wait()
ok("F8 is free for other items", row(k.text, "Key A") == (True, "[ F8 ]"))
k.press("Enter", "Z", "Up", "BackSpace", "PageDown")
k.wait(12)
kept = k.g.save_state()
k.g.load_state(k.lua.eval("{}"))
k.wait()
k.press("PageDown")
k.wait()
old = k.text == ""
k.press("F8")
ok("In another save it is F8 again", old and MENU in k.text)
k.press("F8")
k.wait(12)
k.g.load_state(kept)
k.wait()
k.press("PageDown", "Up", "Enter", "R")
k.wait()
ok("In the first save the new key opens it, and R brings back F8", row(k.text, "Open Key") == (True, "[ F8 ]"))
k.press("F8")
k.wait(12)
ok("F8 closes it again", k.text == "" and k.free)
k.g.load_state(k.lua.eval('{ ["makiyayoi.yayoi-mcm"] = { values = { ["makiyayoi.yayoi-mcm"] = { open_key = "" } } } }'))
k.wait()
k.press("F8")
ok("F8 opens it even if the saved key is wrong", MENU in k.text)
k.press("F8")
k.wait(12)
ok("No errors logged (keys)", not re.search(r'"\]:\d+:|cannot', k.log))

# typing mistakes and failed registrations
w = Game()
w.start(ROOT / "build" / "yayoi-mcm")
w.start(ROOT / "build" / "yayoi-mcm-wrong-sample")
client(w, "typo", """
infinifusion.tick.on(function()
    if step == NEXT then return end
    step = NEXT
    local about = { title = "Typo", colour = 1, items = { { name = "a", type = "toggle", title = "A", default = true, enabeld_by = "b", min = 1 } } }
    if step == 3 then about.items[1].default = 5 end
    if step == 4 then about.title = "Fixed" end
    infinifusion.log(select(2, pcall(infinifusion.mod("makiyayoi.yayoi-mcm").register, "typo", about)))
end)""".replace("infinifusion.log(select(2, pcall(", "infinifusion.log(tostring(select(2, pcall(").replace('"typo", about)))', '"typo", about))))'))
for w.g.NEXT in (1, 2):
    w.wait()
ok("Unknown names are only logged, once, and the mod registers", all(w.log.count(f'unknown field "{x}"') == 1 for x in ("colour", "enabeld_by", "min", "hlep"))
   and "registered typo, 1 items" in w.log and 'typo: item 1 (a): unknown field "min" is ignored. Known here: name type title' in w.log)
w.press("F8")
ok("A mod that could not register is in the list too, with the reason", "> Wrong Sample" in w.text and "Registration Error" in w.text and "item 2 (size): needs min and max" in w.text and "..." not in w.text)
w.press("Enter", "Enter", "R")
ok("Selecting such a mod is no problem", MENU in w.text and "Registration Error" in w.text)
w.press("Down")
fine = "default is missing" not in w.text
w.g.NEXT = 3
w.wait()
broke = "default is missing" in w.text and row(w.text, "A") == (False, "On")
w.press("Enter", "Enter")
broke = broke and row(w.text, "A") == (True, "Off")
w.g.NEXT = 4
w.wait()
w.press("BackSpace")
ok("If registering again fails, the earlier items stay and the reason is shown. It disappears when corrected", fine and broke and "> Fixed" in w.text and "default is missing" not in w.text and row(w.text, "A") == (False, "Off"))
w.press("F8")
w.wait()
ok("After closing all is as before (failed registrations)", w.free and w.text == "")

# long list
LIST = """
infinifusion.tick.on(function()
    if step == NEXT then return end
    step = NEXT
    local menu, rows = infinifusion.mod("makiyayoi.yayoi-mcm"), {}
    for i = 1, step == 2 and 30 or 40 do rows[i] = { value = "r" .. i, title = "Row " .. i, group = "G" .. (i + 9) // 10, amount = 1 } end
    if step == 1 then for _, event in ipairs { "changed", "adjusted" } do
        menu[event].on("post", function(call) if call.arguments[1] == "long" then infinifusion.log(event .. " " .. table.concat({ tostring(call.arguments[2]), tostring(call.arguments[3]), tostring(call.arguments[4]) }, " ")) end end)
    end end
    menu.register("long", { title = "Long", items = {
        { name = "kept", type = "list", title = "Kept", default = "r2", rows = rows, help = "First line\\nSecond line" },
        { name = "own", type = "list", title = "Own", value = "", default = "", none = "Nobody", start = "r5", preview = true, rows = rows, amount = { title = "Count", unit = " x", min = 1, max = 3 }, note = "Here" },
        { name = "bare", type = "list", title = "Bare", default = "", rows = {} },
        { name = "plain", type = "list", title = "Plain", default = "one", rows = { "one", "two" } } } })
end)"""
l = Game()
l.start(ROOT / "build" / "yayoi-mcm")
l.g.NEXT = 1
client(l, "long", LIST)
l.wait()
here = lambda: re.findall(r"^> (.*)$", l.text, re.M)[-1]
l.press("F8", "Enter")
ok("The item of a long list shows the title of the chosen row", [row(l.text, n)[1] for n in ("Kept", "Own", "Bare", "Plain")] == ["Row 2", "Nobody", "None", "one"])
l.press("Enter")
ok("Enter opens the list at the present row", "Long - Kept  2 / 40" in l.text and here() == "G1  Row 2  (Current)" and "First line" in l.text and "Second line" in l.text and MENU in l.text and "Smaller" not in l.text)
l.press("Up", "Up")
wraps = here() == "G4  Row 40"
l.press("Left")
head = here()
l.press("Left")
ok("The ends are connected. Left goes to the start of the group before", wraps and head == "G3  Row 21" and here() == "G2  Row 11")
l.press("Right", "Right", "Right")
ok("Right goes to the start of the next group, around the end", here() == "G1  Row 1")
l.press("F10", "Enter")
l.wait()
ok("Choosing keeps it open, changes the value and tells the mod. F10 does nothing in a list without numbers", here() == "G1  Row 1  (Current)" and l.log.endswith("changed kept r1 nil") and "adjusted" not in l.log)
said = l.log.count("changed kept r1")
l.press("Enter")
l.wait()
ok("If the menu keeps the value, choosing the same row again tells nothing", l.log.count("changed kept r1") == said)
l.press("R", "BackSpace")
ok("R brings back the default, and Backspace goes back to the item", row(l.text, "Kept") == (True, "Row 2"))
l.press("Down", "Enter")
ok("It starts at the row of start, and preview makes it the window at the left edge", here() == "G1  Row 5" and MENU not in l.text and "Count 1 x" in l.text and "\nHere\n" in l.text)
l.press("F10", "F10", "F10", "Down", "Enter", "Enter")
l.wait()
ok("The number of a row stops at its limit, and only a change is told", l.log.count("adjusted own r5") == 2 and "adjusted own r5 3" in l.log and "Count 1 x" in l.text)
ok("If the mod keeps the value, choosing the same row again is told", l.log.count("changed own r6") == 2)
l.press("End", *["Up"] * 7)
at_end = here()
l.g.NEXT = 2
l.wait()
ok("If rows disappear while it is open, it stays inside the list", at_end == "G4  Row 39" and here() == "G3  Row 30" and "30 / 30" in l.text)
l.press("BackSpace", "Down", "Enter")
ok("A list without rows does not open and says Empty", row(l.text, "Bare") == (True, "Empty"))
l.press("Down", "Enter", "Down", "Right", "Enter")
ok("Rows can be plain texts. Without groups, there is no hint for Left / Right", here() == "two  (Current)" and "Left / Right" not in l.text)
l.press("BackSpace", *["Up"] * 2, "Enter", "Down")
l.g.BATTLE = True
l.wait(12)
l.g.BATTLE = False
fine = l.text == "" and l.free
l.press("F8", "Enter", "Down", "Enter", "F8")
l.wait(12)
fine = fine and l.text == "" and l.free
l.press("F8", "Enter", "Down", "Enter")
l.g.load_state(l.g.save_state())
l.wait(12)
fine = fine and l.text == "" and l.free
l.press("F8", "Enter", "Down", "Enter")
ok("A battle, F8 or loading closes an open list and all is as before. After loading it begins at start", fine and here() == "G1  Row 5")
l.press("F8", "F8", "Up", "Enter", "Enter", "F10")
l.wait()
l.press("F10")
l.wait(12)
l.press("F10", "Enter", "Down", "Enter", "F10")
l.wait()
kept = "Count 2 x" in l.text
l.press("Escape", "F10")
l.wait(12)
ok("Even with F10 as the open key, it changes the number in a list with numbers", kept and l.text == "" and l.free)
ok("No errors logged (lists)", not re.search(r'"\]:\d+:|cannot|unknown', l.log))
for what, why in (('rows = { { value = "a", title = "A" }, { value = "a", title = "B" } }', "row 2: this value is there twice"), ('rows = { { title = "A" } }', "row 1 needs a value and a title"),
                  ('', "needs a list of rows"), ('rows = { "a" }, amount = { title = "N", min = 1, max = 2 }', "row 1: amount is missing or not possible"), ('rows = { "a" }, amount = { title = "N", min = 1 }', "amount: needs min and max"),
                  ('rows = { "a" }, value = "b"', "value is not possible")):
    y = Game()
    y.start(ROOT / "build" / "yayoi-mcm")
    client(y, "bad", 'infinifusion.tick.on(function() if d then return end d = true infinifusion.log(tostring(select(2, pcall(infinifusion.mod("makiyayoi.yayoi-mcm").register, "bad", { title = "Bad", items = { { name = "l", type = "list", title = "L", default = "", %s } } })))) end)' % what)
    y.wait()
    ok(f"A mistake in a list is reported: {why}", why in y.log)

# The own screen of the sample (drawn by the mod itself). No other mod uses this now, so it is tested here
for backwards in (False, True):
    way = " (other order)" if backwards else ""
    o = Game(backwards)
    o.start(ROOT / "build" / "yayoi-mcm")
    o.start(sample)
    o.wait()

    def own():
        o.press("F8", "Enter", "Up", "Up")
        o.press("Enter")
        o.wait()
    own()
    ok("Screen: the menu closes and the screen of the mod opens. The controls of the game stay stopped" + way, "Own Screen  0" in o.text and MENU not in o.text and o.g.STOP and o.g.ROWS == 0 and o.g.MOUSE == 1 and o.covers != {"Hidden"})
    o.press("Up", "Up", "Down")
    ok("Screen: the mod can read keys itself" + way, "Own Screen  1" in o.text)
    o.press("F8")
    o.wait(12)
    ok("Screen: the key of the menu closes it, and the same press does not open the menu" + way, o.text == "" and o.free)
    for how in ("Esc", "B", "a battle", "loading", "the map"):
        own()
        was = "Own Screen" in o.text
        if how == "Esc":
            o.press("Escape")
        elif how == "B":
            o.press("Gamepad_FaceButton_Right")
        elif how == "loading":
            o.g.load_state(o.g.save_state())
        elif how == "a battle":
            o.g.BATTLE = True
        else:
            o.g.PC = "pc2"
        o.wait(12)
        o.g.BATTLE = False
        o.wait()
        ok(f"Screen: {how} closes it and all is as before" + way, was and o.text == "" and o.free)
    o.press("F8", "Up", "Enter", "Enter", "PageDown", "PageDown")
    o.wait(12)
    o.press("PageDown", "Enter", "Up", "Up", "Enter")
    o.wait()
    both = "Esc / Page Down: Close" in o.text
    o.press("PageDown")
    o.wait(12)
    ok("Screen: a changed open key is passed on" + way, both and o.text == "" and o.free)
    ok("Screen: no errors logged" + way, not re.search(r'"\]:\d+:|cannot|unknown', o.log))

# mods written in the ways of earlier versions keep working (docs/COMPATIBILITY.md)
for folder in sorted((ROOT / "tools" / "compat").iterdir()):
    z, me = Game(), json.loads((folder / "mod.json").read_text(encoding="utf-8"))["id"]
    z.start(ROOT / "build" / "yayoi-mcm")
    z.g.load_state(z.lua.eval('{ ["makiyayoi.yayoi-mcm"] = { values = { ["%s"] = { size = 150, speed = 4 } } } }' % me))
    z.start(folder)
    z.wait()

    def told(what):
        return bool(re.search(rf"^{re.escape(me)}: {re.escape(what)}$", z.log, re.M))
    z.press("F8", "Enter")
    fine = [row(z.text, "On") == (True, "On"), row(z.text, "Size") == (False, "150%"), row(z.text, "Color")[1] == "[ White ]", row(z.text, "List")[1] == "None"]
    if "110" in me or "120" in me:
        fine += [row(z.text, "Extra") == (False, "Off")]
    z.press("Down", "Right", "Down", "Right", "Down", "Down", "Enter")
    z.wait()
    fine += [told("change size=155"), told("change color=gold"), row(z.text, "Speed") == (True, "4")]
    z.press("Right", "BackSpace", "Up", "Enter")
    z.wait(12)
    if "120" in me:                 # it has the menu come back at its item
        fine += [row(z.text, "List") == (True, "Chosen")]
        z.press("F8")
        z.wait(12)
    fine += [told("change speed=5"), told("open list false"), z.text == "" and z.free]
    newer = "button" in (folder / "main.lua").read_text(encoding="utf-8")
    keyed = "call_key" in (folder / "main.lua").read_text(encoding="utf-8")
    if keyed:
        z.press("F7")
        z.wait()
        fine += [told("press call_key false")]
    z.press("F8", "Enter")
    fine += [row(z.text, "List")[1] == "Chosen"]
    if newer:
        z.press(*["Down"] * 5, "Enter", "Down", "Enter")
        z.wait()
        fine += [told("press clear false")]
    z.g.load_state(z.lua.eval("{}"))
    z.wait()
    fine += [told("change size=100"), "unknown" not in z.log, "refused" not in z.log and "not in the settings menu" not in z.log]
    if "helper100" in me:
        fine += [z.log.count("got hello 1") == 1, z.log.count("got answer 2") == 1, "not mine" not in z.log, told("no channel: false, no message: false")]
    if "helper100" in me:
        z.press("F8", "Enter", "Up", "Up", "Up", "Enter")
        z.wait()
        fine += ["Compat - Demon  1 / 2" in z.text, "Bob  (Current)" in z.text, "Restore" in z.text, "Change Race" in z.text]
        z.press("F10", "Enter", "Enter")
        z.wait()
        fine += [told("adjust demon a 105"), told("change demon=a"), z.log.count("change demon=a") == 2, "Noted" in z.text]
        z.press("R", "BackSpace")
        z.wait()
        fine += [told("change demon="), row(z.text, "Demon") == (True, "Nobody"), row(z.text, "Word") == (False, "one")]
    ok(f"The earlier ways work: {folder.name}", all(fine))
    if not all(fine):
        print("     ", fine)

# the template
t = Game()
t.start(ROOT / "build" / "yayoi-mcm")
t.start(ROOT / "template")
t.wait()
t.press("F8", "Enter")
ok("The template works as it is", "registered author.my-mod, 1 items" in t.log and row(t.text, "Enabled") == (True, "On"))


def newest(x):
    x.start(ROOT / "build" / "yayoi-mcm")


def without(x):                         # like 1.0.0, which cannot tell its version
    x.g.HIDE = "version"
    newest(x)


def helper(items, more="", menu=newest):
    text = (ROOT / "template" / "mcm.lua").read_text(encoding="utf-8")
    code = """settings = require("mcm").register { id = "help", title = "Help", items = %s, %s
        on_change = function(name, value) infinifusion.log("change " .. name .. "=" .. tostring(value) .. "/" .. tostring(settings[name])) end,
        on_open = function(name, pad) infinifusion.log("open " .. name .. " " .. tostring(pad)) end,
        on_press = function(name, pad) infinifusion.log("press " .. name .. " " .. tostring(pad)) end, on_chnage = function() end }
        infinifusion.log("first " .. tostring(settings.a))
        infinifusion.tick.on(function() _G.TOO_OLD = require("mcm").too_old end)""" % (items, more)
    x = Game()
    menu(x)
    x.g.start("help", lambda file: {"main.lua": code, "mcm.lua": text}.get(file), x.lua.table("makiyayoi.yayoi-mcm"))
    return x


ITEMS = '{ { name = "a", type = "number", title = "A", default = 3, min = 0, max = 9 }, { name = "b", type = "toggle", title = "B", default = false }, { name = "c", type = "screen", title = "C" }, { type = "header", title = "H" }, { name = "d", type = "button", title = "D" }, { name = "e", type = "key", title = "E", default = "F7" } }'
x = helper(ITEMS)
x.g.load_state(x.lua.eval('{ ["makiyayoi.yayoi-mcm"] = { values = { help = { a = 5 } } } }'))
x.wait()
lines = [l[6:] for l in x.log.split("\n") if l.startswith("help: ")]
ok("mcm.lua: it has the defaults at first and the saved values after registering, and tells only changed items", lines == ['mcm.lua: unknown function "on_chnage" is ignored', "first 3", "change a=5/5"])
x.press("F8", "Enter", "Right", "Down", "Enter", "Down", "Down", "Enter", "Up", "Enter")
x.wait()
x.press("F7")
x.wait()
ok("mcm.lua: changes in the menu and opened screens arrive", [l[6:] for l in x.log.split("\n") if l.startswith("help: ")][3:] == ["change a=6/6", "change b=true/true", "press d false", "open c false", "press e false"])
x.g.load_state(x.lua.eval("{}"))
x.wait()
ok("mcm.lua: items changed by loading arrive too", x.log.count("change a=3/3") == 1 and x.log.count("change b=false/false") == 1)
x = helper('{ { name = "a", type = "number", title = "A", default = 3 } }')
x.wait(30)
ok("mcm.lua: if refused, it logs the reason once and goes on with the defaults", x.log.count("not in the settings menu") == 1 and "help: item 1 (a): needs min and max" in x.log)

# the look of the game's own windows (src/skin.lua)
def skinned(before="ART = true", language="ja"):
    x = Game(before=before)
    x.g.LG = language
    x.start(ROOT / "build" / "yayoi-mcm")
    x.start(ROOT / "build" / "yayoi-mcm-sample")
    x.wait()
    x.press("F8")
    x.wait(8)
    return x


def pictures(x):
    return sum(1 for w in x.g.LIVE if w["d"]["set"]["Brush.ResourceObject"])


def said(x):
    return "\n".join(x.g.LOOKS.values())


k = skinned()
ok("Look: with the pictures of the game there, they are used, and the log says how long opening took",
   pictures(k) > 20 and re.search(r"opened with the game's own look, \d+ parts.*longest frame \d+ ms", said(k)) and "plain boxes" not in said(k))
k.press("Enter", "Down", "Right")
ok("Look: the same controls. The selected row, the value and the slider", row(k.text, "Text Size") == (True, "32"))
k.press("Up", "Up", "Enter")
k.wait(3)
ok("Look: a question is in the middle, with Cancel selected", "> Cancel\n" in k.text and "   Reset All\n" in k.text[k.text.index("> Cancel"):])
k.g.MX, k.g.MY = 960 + 400, 540 + 120
k.press("LeftMouseButton")
ok("Look: a click beside the answers closes it and changes nothing", "> Cancel\n" not in k.text and row(k.text, "Text Size")[1] == "32")
k.press("Enter")
k.wait(3)
k.g.MX, k.g.MY = 960, 540 + 186
k.press("LeftMouseButton")
k.wait()
ok("Look: a click on the second answer chooses it", "> Cancel\n" not in k.text and row(k.text, "Text Size")[1] == "30")
ok("Look: the sounds of the game", {"Cursor", "Decide", "Cancel"} <= set(k.g.SOUNDS.values()))


def plates(x):
    """Every widget of the look but those of the rows' texts: how many there are at each place."""
    return sorted((w.d.slot.Position.X, w.d.slot.Position.Y, w.d.slot.Size.X, w.d.slot.Size.Y) for w in x.g.LIVE if w.d.slot.Size)


x = skinned()           # a new one, in which no question was open yet
x.press("Enter")
while not row(x.text, "Reset All")[0]:
    x.press("Down")
x.wait()
before = plates(x)
for answers in ("Enter", "BackSpace"), ("Enter", "Down", "Up", "BackSpace"), ("Enter", "Enter"):
    x.press(*answers)
    x.wait()
    ok(f"Look: a question leaves nothing behind ({', '.join(answers)})", plates(x) == before)
k.press("F8")
k.wait()
ok("Look: after closing nothing stays", sum(1 for _ in k.g.LIVE) == 0 and k.free and not re.search(r'"\]:\d+:|attempt', k.log))
for missing in ("options1", "common_window_01", "RodinCattleya"):
    k = skinned(f'ART = "{missing}"')
    ok(f"Look: without {missing} it is the plain one", pictures(k) == 0 and "> Sample Mod\n" in k.text.replace("   Sample Mod", "> Sample Mod") and "plain boxes" in said(k))
k = skinned("ART = true BAD_PART = true")
k.press("F8")
k.wait(8)
k.press("F8")
k.wait(8)
ok("Look: if the pictures cannot be drawn it is the plain one, and stays so", pictures(k) == 0 and said(k).count("does not work") == 1 and sum(1 for _ in k.g.LIVE) > 20)
for code in ("en", "ko", "zh-Hans", "zh-Hant"):
    k = skinned(language=code)
    ok(f"Look: also in {code}", pictures(k) > 20 and "plain boxes" not in said(k))

# together with demon-followers
if (FOLLOW / "build" / "demon-followers").is_dir():
    game_side = re.search(r"L\.execute\(r'''(.*?)'''\)", (FOLLOW / "tools" / "test.py").read_text(encoding="utf-8"), re.S)[1]
    join = """
    local U, S1, wait, log, step = unreal, smtvv, WAIT, LOG, frame
    MOCK()
    WAIT, LOG, EVERY_ON, frame = wait, log, true, step
    local D, S2 = unreal, smtvv
    local function both(first, second) return setmetatable({}, { __index = function(_, k)
        local a, b = first[k], second[k]
        if type(a) == "table" and type(b) == "table" and not getmetatable(a) then return both_(a, b) end
        if a ~= nil then return a end return b end }) end
    both_ = both
    local dget, dcall, uget, ucall = D.object.get, D.object.call, U.object.get, U.object.call
    local dnew, unew = getmetatable(D.object).__call, getmetatable(U.object).__call
    unreal = both(D, U)
    rawset(unreal, "widget", U.widget)
    local system = both(D.system or {}, U.system)
    rawset(unreal, "system", setmetatable({ LoadAsset_Blocking = function(path)     -- the plain look here
        if path:find("/Design/", 1, true) then return nil end
        return system.LoadAsset_Blocking(path)
    end }, { __index = system }))
    rawset(unreal, "object", setmetatable({ find = U.object.find,
        get = function(o, k) if o == "set" or o:find("^a%d+$") or o == "pawn" or o:find("^mesh:") or o == "asset" or o:find("^cap:") then return dget(o, k) end return uget(o, k) end,
        call = function(o, f, ...) if f:find("Ignored") or f:find("Key") or f:find("^SetProject") or f:find("Visib") or f:find("Gamepad") then return ucall(o, f, ...) end return dcall(o, f, ...) end },
        { __call = function(m, d) if d.object == "set" or d.set.Tags then return dnew(m, d) end return unew(m, d) end }))
    smtvv = both(S2, S1)
    """
    folders = [ROOT / "build" / "yayoi-mcm", FOLLOW / "build" / "demon-followers"]

    def together(backwards=False, language="ja"):
        x = Game(backwards)
        x.lua.execute("function MOCK() " + game_side + " end")
        x.lua.execute(join)
        x.lua.execute("PARTY = {8,6,5} LG = '" + language + "'")
        for folder in folders:
            assert x.start(folder)
        x.wait(20)
        return x

    def nth(x, number):
        return x.lua.eval(f"nth({number})")

    def go(x, label):               # moves to an item by its name, so that new items of that mod do not matter
        for _ in range(20):
            if row(x.text, label) and row(x.text, label)[0]:
                return
            x.press("Down")
        raise AssertionError(label)
    for backwards in (False, True):
        way = " (other order)" if backwards else ""
        x = together(backwards)
        x.press("F8", "Enter")
        x.wait(3)
        names = re.findall(r"^(?:> |   )(\S.*)$", x.text, re.M)
        ok("Enabled, Formation and Demon Sizes are on the right panel" + way, {"Enabled", "Formation", "Demon Sizes", "Reset All"} <= set(names) and "N75" not in x.text)
        ok("It is off at first, and no demons appear" + way, row(x.text, "Enabled") == (True, "Off") and nth(x, 75) is None)
        x.press("Down", "Down")
        ok("While it is off, the items below cannot be selected" + way, row(x.text, "Enabled")[0])
        x.press("Enter")
        x.wait(40)
        ok("On the right panel, no demon is shown and the window does not move" + way, all(not nth(x, n) or nth(x, n)["hidden"] for n in (75, 44, 58)) and MENU in x.text)
        go(x, "Demon Sizes")
        x.press("Enter")
        x.wait(20)
        names = re.findall(r"^(?:> |   )(\S.*)$", x.text, re.M)
        ok("Demon Sizes moves it to the left edge, with the 3 demons of the party in order" + way, names == ["N75", "N44", "N58", "Back"] and MENU not in x.text and nth(x, 75) and not nth(x, 75)["hidden"])
        x.press("Down", "Right", "Right")
        x.wait(4)
        ok("Only the size of the second demon changes, and only that demon is visible" + way, row(x.text, "N44") == (True, "110%") and abs(nth(x, 44)["scale"] - 1.1) < 1e-6 and nth(x, 75)["scale"] == 1
           and not nth(x, 44)["hidden"] and nth(x, 75)["hidden"])
        x.press("BackSpace")
        x.wait(4)
        ok("Going back shows the right panel, and the demon is hidden" + way, row(x.text, "Demon Sizes") == (True, "Open") and MENU in x.text and all(nth(x, n)["hidden"] for n in (75, 44, 58)))
        go(x, "Formation")
        x.press("Right", "Right")
        x.wait(4)
        ok("Formation can be changed" + way, "Flank" in row(x.text, "Formation")[1] and nth(x, 75)["hidden"])
        x.press("BackSpace", "F8")
        x.wait(40)
        ok("After closing they line up in the chosen formation. The controls are as before" + way, x.free and nth(x, 75)["at"]["Y"] < -80 and nth(x, 44)["at"]["Y"] > 80 and abs(nth(x, 58)["at"]["Y"]) < 3)
        ok("The sizes are kept in the save" + way, x.g.save_state()["makiyayoi.yayoi-mcm"]["values"]["makiyayoi.demon-followers"]["size_44"] == 110)
        kept = x.g.save_state()
        x.lua.execute("PARTY = {7,5,255}")
        x.wait(25)
        x.press("F8", "Enter")
        go(x, "Demon Sizes")
        x.press("Enter")
        x.wait(3)
        ok("When the party changes, the items are different at the next opening" + way, re.findall(r"^(?:> |   )(N\d+)$", x.text, re.M) == ["N1042", "N58"])
        x.press("F8")
        x.lua.execute("PARTY = {8,6,5}")
        x.g.load_state(x.lua.table())
        x.wait(40)
        ok("In a save without settings it is off again" + way, nth(x, 75) is None)
        x.g.load_state(kept)
        x.wait(60)
        ok("Back in the save before, on, formation and sizes come back" + way, nth(x, 75) and nth(x, 75)["at"]["Y"] < -80 and abs(nth(x, 44)["scale"] - 1.1) < 1e-6)
        ok("No errors logged" + way, not re.search(r"error \d|cannot|attempt|refused|unknown field", x.log) or print(x.log[-1500:]))
    ok("Demon Followers does not start without the menu", Game().start(FOLLOW / "build" / "demon-followers") is False)
    for code in ("en", "ja", "ko", "zh-Hans", "zh-Hant"):
        x = together(language=code)
        x.press("F8", "Enter", "Enter")
        size = lambda t: sum(1 if ord(c) < 0x1100 else 2 for c in t)
        shown = []
        for _ in range(3):
            shown.append(x.text)
            x.press("Down")
        fine = all("Enabled" in t and "Formation" in t and "Demon Sizes" in t and "..." not in t for t in shown)
        go(x, "Demon Sizes")
        x.press("Enter")
        x.wait(10)
        ok(f"{code}: item names are in English, and the help texts fit both windows", fine and "N75" in x.text and "..." not in x.text)
else:
    print("     skipped the tests together with demon-followers (no folder or no build/)")

# together with any-demon-navi
if (NAVI / "build" / "any-demon-navi").is_dir():
    mock = re.search(r"GAME = r'''(.*?)'''", (NAVI / "tools" / "test.py").read_text(encoding="utf-8"), re.S)[1]

    def listed(text):               # the heading of the list of demons (a number follows)
        return re.search(r"Any Demon Navi - Selected Demon  \d+ / \d+\n", text) is not None
    for backwards in (False, True):
        way = " (other order)" if backwards else ""
        c = Game(backwards, mock)
        started = [c.start(ROOT / "build" / "yayoi-mcm"), c.start(NAVI / "build" / "any-demon-navi")]
        c.wait()
        c.press("F8")
        ok("F8 opens only the menu" + way, all(started) and MENU in c.text and not listed(c.text))
        ok("Name and version are shown" + way, re.search(r"> Any Demon Navi\n", c.text) and re.search(r"^Any Demon Navi  v\d+\.\d+\.\d+  by makiyayoi$", c.text, re.M))
        c.press("Enter", "Down", "Down")
        ok("Any Demon Navi is off at first, and the items below cannot be selected" + way, row(c.text, "Enabled") == (True, "Off"))
        ALICE, PIXIE = "E_NAVI_DEVIL_DEV355_ALICE", "E_NAVI_DEVIL_DEV059_PIXIE"
        c.press("Enter", "Down", "Enter")
        c.wait()
        place = lambda: int(re.search(r"Selected Demon  (\d+) /", c.text)[1])
        total = int(re.search(r"Selected Demon  \d+ / (\d+)", c.text)[1])
        ok("Enter shows the list of demons at the left edge, added demons too" + way, listed(c.text) and MENU not in c.text and total > 275 and c.g.ROWS == 0 and c.g.MOUSE == 1
           and "Original: jaN355" in c.text and "Size 100%" in c.text and re.search(r"^> jaR  jaN59$", c.text, re.M))
        helps = [w for w in ("Change Race", "Restore Original", "Smaller / Larger", "Backspace / Esc\nBack\n") if w not in c.text]
        ok("The hints use the words of this list" + way, not helps)
        at = place()
        c.press("Down", "MouseScrollDown", "Up")
        ok("Up, Down and the wheel move" + way, place() == at + 1)
        c.press("Enter")
        c.wait()
        first = c.g.id
        ok("Enter calls the demon at once, and the list stays open" + way, listed(c.text) and c.g.cur == PIXIE and re.search(rf"^> jaR  jaN{first}  \(Current\)$", c.text, re.M))
        c.press("F10", "F10", "F9")
        c.wait()
        ok("F9 / F10 change the size, and the navigator at once" + way, "Size 105%" in c.text and abs(c.g.SC[c.g.pw] / c.g.P["Scale"] - 1.05) < 1e-6)
        point(c, -900, -314 + 27 * 10 + 10)          # two below the middle (the 9th row)
        at = place()
        c.press("LeftMouseButton")
        c.wait()
        ok("A click calls the demon of that row" + way, place() == at + 2 and c.g.id != first and "(Current)" in c.text)
        point(c, 300, -314 + 27 * 10 + 10)
        c.press("LeftMouseButton")
        ok("A click outside the list changes nothing" + way, place() == at + 2)
        c.press("R")
        c.wait()
        ok("R brings back the original navigator. The list stays open" + way, c.g.cur == ALICE and listed(c.text) and "(Current)" not in c.text)
        at = place()
        c.press("BackSpace")
        up = MENU in c.text and row(c.text, "Selected Demon") == (True, "None")
        c.press("Enter")
        same = place() == at
        c.press("Escape")
        ok("Backspace and Esc go back one step to the settings. Opened again, it is at the same row" + way, up and same and MENU in c.text and row(c.text, "Selected Demon")[0])
        c.press("Enter", "F8")
        c.wait(12)
        ok("F8 closes everything, from the list too" + way, c.text == "" and c.free)
        c.hold_right()
        c.press("Gamepad_FaceButton_Bottom", "Gamepad_DPad_Down", "Gamepad_FaceButton_Bottom", "Gamepad_DPad_Down")
        padded = listed(c.text) and "LB / RB\nSmaller / Larger\n" in c.text and "X\nRestore Original\n" in c.text
        c.press("Gamepad_FaceButton_Bottom", "Gamepad_RightShoulder")
        c.wait()
        padded = padded and "(Current)" in c.text and "Size 105%" in c.text and c.g.cur == PIXIE
        c.press("Gamepad_FaceButton_Left")
        c.wait()
        padded = padded and c.g.cur == ALICE
        c.press("Gamepad_FaceButton_Right")
        ok("Choosing, sizes, restoring and going back work on a gamepad" + way, padded and MENU in c.text)
        c.press("Enter", "Enter")
        c.wait()
        picked = c.g.id
        c.press("F8")
        c.wait(12)
        c.press("F8")
        name = row(c.text, "Selected Demon")[1]
        ok("The name of the chosen demon is shown in the language of the game" + way, name.startswith(f"jaN{picked}"))
        c.press("Enter")
        c.press("Enter")
        c.wait()
        ok("With Enabled off, the name stays, dimmed" + way, {"Selected Demon", name} <= dim(c) and row(c.text, "Selected Demon") == (False, name))
        c.press("F8")
        c.wait(30)
        c.press("F8")
        still = row(c.text, "Selected Demon")[1] == name and c.g.cur != "E_NAVI_DEVIL_DEV059_PIXIE"
        c.press("Enter", "Enter", "F8")
        c.wait(30)
        back = c.g.cur == PIXIE
        c.press("F8", "Enter", "Down", "Enter", "R", "F8")
        c.wait(12)
        c.press("F8")
        ok("After going back to the original the name stays, and restoring in the list makes it None" + way, still and back and row(c.text, "Selected Demon")[1] == "None")
        c.press("Enter", "Down", "Enter", "Enter", "BackSpace", "Up", "Up", "Enter", "Up", "Enter")
        c.wait(12)
        ok("Reset All also brings back the original navigator and turns it off" + way, row(c.text, "Enabled")[1] == "Off" and row(c.text, "Selected Demon")[1] == "None" and c.g.cur == ALICE)
        c.press("F8")
        c.wait(12)
        ok("No errors logged" + way, not [
            line for line in c.log.splitlines()
            if re.search(r'"\]:\d+:|cannot ask|unknown field', line) and ": watch " not in line])      # watch is a part of the game that the model does not have
    for code, about in (("en", "The demon chosen"), ("ja", "選んでいる悪魔"), ("ko", "고른 악마"), ("zh-Hans", "选择的恶魔"), ("zh-Hant", "選擇的惡魔")):
        c = Game(before=mock)
        for folder in (ROOT / "build" / "yayoi-mcm", NAVI / "build" / "any-demon-navi"):
            c.start(folder)
        c.g.LG = code
        c.wait()
        c.press("F8", "Enter")
        fits = "..." not in c.text
        c.press("Enter", "Down")
        ok(f"{code}: items are in English, help texts in the language of the game", fits and all(x in c.text for x in ("Enabled", "Selected Demon", about)))
    # a save without a record of ON that had a demon called
    c = Game(before=mock)
    c.lua.execute("EVERY_ON = true")
    for folder in (ROOT / "build" / "yayoi-mcm", NAVI / "build" / "any-demon-navi"):
        c.start(folder)
    c.wait()
    c.g.cur = "E_NAVI_DEVIL_DEV059_PIXIE"
    c.g.load_state(c.lua.eval('{ ["makiyayoi.any-demon-navi"] = { chosen = 60, last = 60, previous = "E_NAVI_DEVIL_DEV355_ALICE" } }'))
    c.wait(60)
    ok("A save without a record of on goes back to the original navigator and remembers the demon", c.g.cur == "E_NAVI_DEVIL_DEV355_ALICE" and c.g.save_state()["makiyayoi.any-demon-navi"]["resting"] == 60)
    c.press("F8", "Enter", "Enter", "F8")
    c.wait(40)
    kept = c.g.save_state()
    ok("Turning it on brings back the demon. On is kept in the save", c.g.cur == "E_NAVI_DEVIL_DEV059_PIXIE" and kept["makiyayoi.any-demon-navi"]["chosen"] == 60
       and kept["makiyayoi.yayoi-mcm"]["values"]["makiyayoi.any-demon-navi"]["enabled"] is True)
    c.g.load_state(kept)
    c.wait(60)
    ok("After loading again, on and the demon are the same", c.g.cur == "E_NAVI_DEVIL_DEV059_PIXIE" and c.g.save_state()["makiyayoi.any-demon-navi"]["chosen"] == 60)
    d = Game(before=mock)
    started = d.start(NAVI / "build" / "any-demon-navi")
    d.wait()
    d.press("F8")
    d.hold_right()
    ok("Without the menu, Any Demon Navi does not start, and neither F8 nor holding opens anything", started is False and d.text == "" and d.free)
else:
    print("     skipped the tests together with any-demon-navi (no folder or no build/)")

# a mod that needs a newer menu
HAVE = json.loads((ROOT / "build" / "yayoi-mcm" / "mod.json").read_text(encoding="utf-8"))["version"]
NEW = '{ { name = "a", type = "toggle", title = "A", default = true }, { name = "z", type = "hologram", title = "Z" } }'
PLAIN = '{ { name = "a", type = "toggle", title = "A", default = true } }'


def after(x):
    x.wait()
    x.press("F8")
    return x.g.TOO_OLD


for needs, fits in ((HAVE, True), ("1.0.0", True), ("1", True), ("1.0", True), (HAVE + ".1", False), ("1.10.0", False), ("2", False)):
    x = helper(PLAIN, f'needs = "{needs}",')
    old = after(x)
    ok(f"needs {needs}: " + ("fits" if fits else "too old"), old == (not fits) and ("registered help" in x.log) == fits and (f"Needs Yayoi MCM {needs}" in x.text) != fits)
x = helper(NEW, 'needs = "9.0.0",')
after(x)
ok("Too old: the menu says so in the place of the mistake, in red", f"Needs Yayoi MCM 9.0.0 (you have {HAVE})\n" in x.text and "Please update Yayoi MCM.\n" in x.text and "Registration Error" not in x.text
   and "Tell its author" not in x.text and "but the one here is " + HAVE in x.log)
x = helper(PLAIN)
ok("Without needs any menu will do", after(x) is False and "registered help" in x.log)
x = helper(PLAIN, 'needs = "new",')
after(x)
ok("needs must be a version", "Registration Error" in x.text and "needs must be a version" in x.text)
x = helper(NEW, 'needs = "1.1.0",', menu=without)
old = after(x)
ok("In 1.0.0 two headings say so, and nothing looks like a button", old is True and "Needs Yayoi MCM 1.1.0 (you have 1.0.0)\n" in x.text and "Please update Yayoi MCM.\n" in x.text
   and "Run" not in x.text and "Registration Error" not in x.text)
x.press("Enter", "Right", "Up", "Down", "Enter", "R")
x.wait()
ok("They cannot be selected or pressed, and the menu still closes", "> Needs" not in x.text and "press" not in x.log and "ERROR" not in x.log and "Yayoi MCM" in x.text)
x.press("F8")
ok("The menu closes after that", x.text == "")
x = helper(PLAIN, 'needs = "1.0.0",', menu=without)
ok("In 1.0.0 a mod that needs 1.0.0 has its settings", after(x) is False and row(x.text, "A") and "unknown field" not in x.log)

# notices
NOTICE = """
local mcm = require "mcm"
mcm.register { id = "author.notice", title = "Notice", items = { { name = "on", type = "toggle", title = "On", default = true } } }
infinifusion.tick.on(function()
    if not _G.SAY then return end
    for _, about in ipairs(_G.SAY) do _G.TOOK = mcm.notify(about) end
    _G.SAY = nil
end)
"""


def notifier(menu=ROOT / "build" / "yayoi-mcm", **more):
    n = Game()
    for name, value in more.items():
        n.g[name] = value
    n.start(menu)
    files = {"main.lua": NOTICE, "mcm.lua": (ROOT / "template" / "mcm.lua").read_text(encoding="utf-8")}
    n.g.start("author.notice", files.get, n.lua.table("makiyayoi.yayoi-mcm"))
    n.wait(5)
    return n


def say(n, *notices):
    n.lua.execute("SAY = {" + ",".join(notices) + "}")
    for _ in range(40):
        n.tick(dt=0.016)


def seen(n):                            # the texts that can be seen, from the top: (text, right or left edge, height)
    return sorted(((round(p.y), round(p.x), p.text) for p in n.g.parts().values() if p.text and p.seen == 1), key=lambda t: (t[0], t[1]))


def words(n):
    return [text for _, _, text in seen(n)]


KILL = '{ title = "Defeated", lines = { { title = "Lilith", value = "EXP +31" }, { title = "Macca", value = 63, color = "gold" }, "Plain" }, seconds = 5 }'
n = notifier()
say(n, KILL)
bands = [p for p in n.g.parts().values() if p.picture]
ok("A notice comes to the upper right, heading and lines from the top, with the fading band", words(n) == ["Defeated", "Lilith", "EXP +31", "Macca", "63", "Plain"] and len(bands) == 2
   and all(p.x == 0 and p.width == 400 for p in bands) and min(p.y for p in bands) == 232 and all(x == -42 for _, x, text in seen(n) if text in ("EXP +31", "63")))
ok("It is taken, and nothing is wrong in the log", n.g.TOOK is not False and not re.search("no notice|not found|cannot|attempt|unknown field", n.log))
n = notifier()                          # seen in the game: "ストック 3体" is 121 wide and the value 195, and they overlapped
say(n, '{ title = "Defeated", lines = { { title = "ストック 3体", value = "EXP +5715-23034" } } }')
left, right = (next(x for _, x, text in seen(n) if text.startswith(start)) for start in ("ストック", "EXP"))
ok("A long value does not reach the text at its left", left + 121 + 20 <= right - 195 and min(p.x - p.width for p in n.g.parts().values() if p.picture) < left - 100)
n = notifier()
say(n, '{ title = ("T"):rep(60), lines = { { title = ("W"):rep(60), value = ("9"):rep(30) }, { title = "Short", value = 1 }, ("経"):rep(40) } }')
texts = words(n)
ok("Texts that are too long together: the left one is cut, the value stays", any(re.fullmatch(r"W+\.\.\.", t) for t in texts) and "9" * 30 in texts and "Short" in texts and max(p.width for p in n.g.parts().values() if p.picture) <= 1172
   and min(x for _, x, _ in seen(n)) >= -1042 and "attempt" not in n.log)
n = notifier()
say(n, KILL)
n.wait(50)
ok("It goes away by itself and leaves nothing", len(list(n.g.parts().values())) == 0)
say(n, *(f'{{ lines = {{ "{i}" }}, seconds = 8 }}' for i in range(1, 4)))
three = seen(n)
say(n, '{ lines = { "4" } }')
ok("Three are below each other. With a fourth the oldest goes and the others move up", [t for *_, t in three] == ["1", "2", "3"] and words(n) == ["2", "3", "4"] and [y for y, *_ in seen(n)] == [y for y, *_ in three]
   and three[2][0] - three[0][0] == 100)
n = notifier()
say(n, '{ name = "a", title = "One", seconds = 5 }', '{ title = "Two", seconds = 9 }')
n.wait(30)
say(n, '{ name = "a", title = "New", seconds = 5 }')
ok("The same name replaces the texts in the same place", words(n) == ["New", "Two"])
n.wait(30)
ok("and its time starts again", words(n) == ["New", "Two"])
n.g.PARTY_ON = True
n.wait(12)
moved = seen(n)
n.g.PARTY_ON = False
n.wait(12)
ok("While the game shows the party on the right, they stand left of it", len(moved) > 0 and all(b[1] - a[1] == 375 for a, b in zip(moved, seen(n))))
n = notifier()
say(n, KILL)
n.g.BATTLE = True
n.wait(100)
hidden = words(n)
n.g.BATTLE = False
n.wait(10)
ok("In a battle they are hidden and their time does not run", hidden == [] and "Lilith" in words(n))
n.press("F8")
n.wait(5)
in_menu = words(n)
n.press("F8")
n.wait(8)
ok("The same while the menu is open", "Lilith" not in in_menu and "Lilith" in words(n))
n.g.new_map()
n.wait(8)
ok("They come back when the window of the field was made anew", "Lilith" in words(n))
n.g.BATTLE = True
say(n, '{ title = "Later" }')
early = words(n)
n.g.BATTLE = False
n.wait(10)
ok("One that is sent in a battle waits for its end", early == [] and "Later" in words(n))
n = notifier(NOT_FOUND=True)
say(n, KILL)
n.wait(20)
still = words(n)
n.wait(60)
ok("If the parts cannot be found, it is shown without moving, and goes away too", "Lilith" in still and "shown without moving" in n.log and len(list(n.g.parts().values())) == 0)
n = notifier(NO_PICTURE=True)
say(n, KILL)
ok("Without the picture the band is plain", "Lilith" in words(n) and not [p for p in n.g.parts().values() if p.picture])
n = notifier(LG="ko")
say(n, '{ title = { en = "Hello", ko = "안녕" }, lines = { { title = { en = "Only" } } } }')
ok("Texts can be translated", words(n) == ["안녕", "Only"])
say(n, "{ title = \"T\", lines = {" + ",".join(f'"{i}"' for i in range(12)) + "} }", "{ title = \"T\", lines = {" + ",".join(f'"b{i}"' for i in range(8)) + "} }", "{ title = \"T\", lines = {" + ",".join(f'"c{i}"' for i in range(8)) + "} }")
ok("At most 8 lines. If all are too high together, the oldest go earlier", words(n) == ["T"] + [f"b{i}" for i in range(8)] + ["T"] + [f"c{i}" for i in range(8)])
for wrong, why in (("{}", "needs a title or lines"), ("{ title = 5 }", "title must be"), ('{ lines = "x" }', "lines must be"), ("{ lines = { {} } }", "line 1 needs a title"), ('{ title = "a", seconds = 0 }', "seconds must be"),
                   ('{ lines = { { title = "a", color = "pink" } } }', "color must be"), ('{ lines = { { title = "a", value = true } } }', "value must be"), ('{ title = "a", name = 1 }', "name must be")):
    n = notifier()
    say(n, wrong)
    ok(f"Refused with a reason: {why}", why in n.log and n.g.TOOK is False and words(n) == [])
n = notifier()
say(n, '{ title = "a", titel = "b" }')
ok("An unknown field is only noted", 'unknown field "titel" is ignored' in n.log and words(n) == ["a"])
n.press("F8", "Down", "Enter", "Down", "Down", "Enter", "F8")
n.wait(5)
say(n, KILL)
ok("Off in MCM Settings, nothing is shown", words(n) == [] and n.g.TOOK is True)
n = notifier(HIDE="notify")            # like 1.0.0
say(n, KILL)
say(n, KILL)
ok("With a menu that has no notices, nothing happens. The log says so once", n.g.TOOK is False and n.log.count("no notice: ") == 1 and "author.notice, 1 items" in n.log)

# back to the menu from a screen of another mod (menu.open)
OPENER = """
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
infinifusion.tick.on(function()
    if not DONE then DONE = true; menu.register("opener", { title = "Opener", items = { { name = "on", type = "toggle", title = "First", default = true },
        { name = "mine", type = "screen", title = "Mine", enabled_by = "on" }, { name = "sheet", type = "page", title = "Sheet" }, { name = "deep", page = "sheet", type = "toggle", title = "Deep", default = true } } }) end
    if GO ~= LAST then LAST = GO; local to = GO; local fine, why = pcall(function() menu.open(to[1], to[2]) end); if not fine then infinifusion.log("opener: " .. tostring(why)) end end
end)
"""
k = Game()
k.start(ROOT / "build" / "yayoi-mcm")
client(k, "first", """local menu = infinifusion.mod("makiyayoi.yayoi-mcm") local d
infinifusion.tick.on(function() if not d then d = true menu.register("first", { title = "First Mod", items = { { name = "x", type = "toggle", title = "Other", default = true } } }) end end)""")
client(k, "opener", OPENER)
k.wait()


def opened(*to):
    k.g.GO = k.lua.table(*to)
    k.wait(6)
    return k.g.screen_text()


ok("menu.open opens the menu at that item, and does not use it", row(opened("opener", "mine"), "Mine") == (True, "Open") and k.g.STOP is True)
ok("While it is open, it only goes there, to a page too", (row(opened("opener", "deep"), "Deep") or [0])[0])
k.press("F8")
k.wait()
ok("Everything is given back", k.free)
ok("An item that is not there: the top of that mod", (row(opened("opener", "gone"), "First") or [0])[0])
k.press("F8")
k.wait()
k.lua.execute("BATTLE = true")
opened("opener", "mine")
k.wait(40)
k.lua.execute("BATTLE = false")
k.wait()
ok("Not in a battle, and not long after it either", k.free and "Mine" not in k.g.screen_text())
k.lua.execute("STOP = true")
opened("opener", "mine")
k.lua.execute("STOP = false")
k.wait(6)
ok("It waits a moment for the controls", (row(k.g.screen_text(), "Mine") or [0])[0])
k.press("F8")
k.wait()
opened("nobody")
ok("A mod that is not registered is an error", "open takes the id of a registered mod" in k.log and k.free)

# a page with many rows and headings, beside a short one
LONG = [("header", f"Group {i // 9}") if i % 9 == 2 else ("button", f"Row {i}") for i in range(30)]
SHORT = [("button", "One"), ("button", "Two")]
k = Game(before="ART = true")
k.start(ROOT / "build" / "yayoi-mcm")
for id, rows in ("x.long", LONG), ("x.short", SHORT):
    items = ",".join("{ type = '%s', title = '%s'%s }" % (kind, title, "" if kind == "header" else f", name = '{title}'") for kind, title in rows)
    code = f"local done infinifusion.tick.on(function() if not done then done = true infinifusion.mod('makiyayoi.yayoi-mcm').register('{id}', {{ title = '{id}', items = {{ {items} }} }}) end end)"
    k.g.start(id, lambda name, code=code: code if name == "main.lua" else None, k.lua.table("makiyayoi.yayoi-mcm"))
k.wait()
k.press("F8")
k.wait()


def heights(x):
    """The heights of the row plates on the right, and where the lowest one ends."""
    found = [p for p in plates(x) if p[0] == -264 and p[2] == 886]
    return {p[3] for p in found}, max(p[1] + p[3] for p in found)


seen, tall, low = set(), set(), 0
k.press("Enter")
for _ in range(len(LONG)):
    high, end = heights(k)
    tall, low = tall | high, max(low, end)
    seen |= {title for _, title in LONG if re.search(rf"^(> |   )?{title}$", k.text, re.M)}
    k.press("Down")
k.press("BackSpace", "Down")
k.wait()
ok("Look: the rows are as high on every page", tall == heights(k)[0] == {28})
ok("Look: a page with many headings stays above the description, and all of it can be reached", low <= 158 and seen == {title for _, title in LONG})

# the scroll bars, on the same page
def thumbs(x):
    """The scroll bars: { left edge: (top, height) of the thumb }"""
    bars = [p for p in plates(x) if p[2] == 6]
    found = {}
    for left, top, _, high in sorted(bars, key=lambda p: -p[3]):
        found[left] = (top, high) if left in found else None
    return found


def mouse(x, left, top, frames=1):
    x.g.MX, x.g.MY = 960 + left, 540 + top
    for _ in range(frames):
        x.tick(hold="LeftMouseButton")


LEFT, RIGHT = -318, 632
ok("Look: no scroll bar where everything can be seen", thumbs(k) == {})
ends = {p[0] + p[2] for p in plates(k) if p[3] == 28 and p[2] > 300 and p[0] in (-264, 226)}
k.press("Up", "Enter")
k.wait()
top, high = thumbs(k)[RIGHT]
ok("Look: the thumb starts at the top", LEFT not in thumbs(k) and top == -290 and 30 <= high < 448)
k.g.MX, k.g.MY = 960 + RIGHT + 3, 540 + top + 5
k.tick("LeftMouseButton", "LeftMouseButton")
ok("Look: taking the thumb moves nothing", thumbs(k)[RIGHT] == (top, high) and row(k.text, "Row 0")[0])
mouse(k, RIGHT + 3, 400, 6)
ok("Look: pulled down, the last row can be seen, and the selection comes along", thumbs(k)[RIGHT][0] + high == 158 and "Row 28" in k.text and "Row 0\n" not in k.text and "> Row" in k.text)
mouse(k, RIGHT + 200, 540, 6)
ok("Look: beside the bar it is still held", thumbs(k)[RIGHT][0] + high == 158)
mouse(k, RIGHT + 3, -400, 6)
k.wait()
ok("Look: and back up", thumbs(k)[RIGHT] == (top, high) and "Row 0\n" in k.text)
k.g.MX, k.g.MY = 960 + RIGHT, 540 + 150
k.press("LeftMouseButton")
k.wait()
ok("Look: a click on the rail goes there, and chooses nothing", thumbs(k)[RIGHT][0] + high == 158 and "pressed x.long" not in k.log)
selected = next(t for _, t in LONG if row(k.text, t) and row(k.text, t)[0])
k.press("Up")
ok("Look: then the keys go on from the selected row", not row(k.text, selected) or not row(k.text, selected)[0])
k.g.MX = 960 + LEFT + 3
text = k.text
k.press("LeftMouseButton")
ok("Look: a click where no scroll bar is does nothing", k.text == text)
ok("Look: the rows are as wide with a scroll bar as without", ends and ends == {p[0] + p[2] for p in plates(k) if p[3] == 28 and p[2] > 300 and p[0] in (-264, 226)})

# the choices below an item
def choices(items):
    """The line around the open choices, and the plate of the selected one"""
    x = Game(before="ART = true")
    x.start(ROOT / "build" / "yayoi-mcm")
    code = f"local done infinifusion.tick.on(function() if not done then done = true infinifusion.mod('makiyayoi.yayoi-mcm').register('x.drop', {{ title = 'Drop', items = {{ {items} }} }}) end end)"
    x.g.start("x.drop", lambda name: code if name == "main.lua" else None, x.lua.table("makiyayoi.yayoi-mcm"))
    x.wait()
    x.press("F8", "Enter", "Enter")
    x.wait()
    found = plates(x)
    outer = next(p for p in found if (p[0] + 1, p[1] + 1, p[2] - 2, p[3] - 2) in found and p[0] > 0)
    inner = [p for p in found if p[3] == 25 and p[0] >= outer[0]]
    return outer, (min(p[0] for p in inner), inner[0][1], max(p[0] + p[2] for p in inner)), found


for last in (False, True):
    default = "c" if last else "a"
    outer, plate, found = choices("{ type = 'choice', name = 'c', title = 'Look', default = '%s', choices = { 'a', 'b', 'c' } }" % default)
    ok(f"Look: the choices are exactly as wide as the value ({default})", any((p[0], p[0] + p[2]) == (outer[0], outer[0] + outer[2]) and p[3] == 28 for p in found))
    room = (plate[0] - outer[0], outer[0] + outer[2] - plate[2], outer[1] + outer[3] - plate[1] - 25 if last else plate[1] - outer[1])
    ok(f"Look: the same room on every side ({default})", room == (4, 4, 4))

# the narrow window of a long list, and a page where nothing else can be selected
x = skinned()
x.press("Enter", "Down", "Down", "Down", "Enter")
x.wait()
ok("Look: nor in a long list with few rows", thumbs(x) == {})
OFF = "{ type = 'toggle', name = 'on', title = 'Enabled', default = false }," + ",".join(f"{{ type = 'button', name = 'b{i}', title = 'Row {i}', enabled_by = 'on' }}" for i in range(30))
x = Game(before="ART = true")
x.start(ROOT / "build" / "yayoi-mcm")
code = f"local done infinifusion.tick.on(function() if not done then done = true infinifusion.mod('makiyayoi.yayoi-mcm').register('x.off', {{ title = 'Off', items = {{ {OFF} }} }}) end end)"
x.g.start("x.off", lambda name: code if name == "main.lua" else None, x.lua.table("makiyayoi.yayoi-mcm"))
x.wait()
x.press("F8", "Enter")
x.wait()
x.g.MX, x.g.MY = 960 + RIGHT + 3, 540 + 150
x.press("LeftMouseButton")
x.wait()
ok("Look: rows that cannot be selected can be looked at too", "Row 29" in x.text and "Enabled" not in x.text)
x.press("Enter")
x.wait()
ok("Look: and a key first goes back to the selected row", row(x.text, "Enabled") == (True, "On") and "error" not in x.log)

# the button help of the game, which looks the buttons up in the table when it is drawn
HELP = """
local all, call, get, make = unreal.widget.GetAllWidgetsOfClass, unreal.object.call, unreal.object.get, getmetatable(unreal.object).__call
VIEW, ICON, KEYTEXT, LOOKUPS, GAMEPAD, SEEN, FLASH = true, "X", "H", 0, false, false, 0
local function look_up() LOOKUPS = LOOKUPS + 1; ICON, SEEN = ROWS > 0 and "X" or "B", GAMEPAD end
function draw_help() look_up(); KEYTEXT = ROWS > 0 and "H" or "" end
smtvv.pad = { CheckGamePadUI = function() return GAMEPAD end }
unreal.widget.GetAllWidgetsOfClass = function(class, top)
    if class:find("WB_BtnIcon2_C", 1, true) then return { "/T.Icon" } end
    if class:find("WB_BtnHelp2_C", 1, true) then return { "/T.Help" } end
    return all(class, top)
end
unreal.object.call = function(path, name, ...)
    if name == "UpdatePlatfrormTexture" then assert(path == "/T.Icon"); look_up(); return end
    if name == "GetDynamicMaterial" then assert(path == "/T.Image"); return "/T.Paint" end
    if name == "K2_GetVectorParameterValue" then assert(path == "/T.Paint" and ... == "NumPos"); return { R = ICON == "X" and 3 or 0, G = 1, B = 0, A = 1 } end
    if name == "SetVectorParameterValue" then local _, to = ...; ICON = to.R == 3 and "X" or "B"; return end
    if name == "ReloadKeyboardText" then KEYTEXT = ROWS > 0 and "H" or ""; return end
    return call(path, name, ...)
end
unreal.object.get = function(path, name)
    if name == "Image_Btn" then return "/T.Image" end
    if name == "BtnIconType" then return "Jump" end
    if name == "EstomaButtonHelpView" then return VIEW end
    return get(path, name)
end
getmetatable(unreal.object).__call = function(self, d)
    if d.object ~= "/T.MapCommon" then return make(self, d) end
    VIEW = d.set.EstomaButtonHelpView
    return { remove = function() VIEW = true end }
end
smtvv.common = { GetMapCommon = function() return "/T.MapCommon" end }
function other_device(pad)          -- the game notices it after the mods had their turn
    GAMEPAD = pad
end
function widgets_tick() if GAMEPAD and SEEN ~= GAMEPAD then look_up() end; if ICON == "B" then FLASH = FLASH + 1 end end"""


def with_help():
    x = Game()
    x.lua.execute(HELP)
    x.start(ROOT / "build" / "yayoi-mcm")
    x.start(ROOT / "build" / "yayoi-mcm-sample")
    x.wait()
    return x


def helped(x, frames=6):
    for _ in range(frames):
        x.wait(1)
        x.g.widgets_tick()
    return x.g.ICON


k = with_help()
k.press("F8")
helped(k)
ok("Button help: opened with the keyboard, the buttons are as before", k.g.ROWS == 0 and k.g.ICON == "X")
k.g.other_device(True)
ok("Button help: a gamepad used while the menu is open does not turn them into B, not even for a frame", helped(k) == "X" and k.g.FLASH == 0)
k.g.other_device(False)
helped(k)
k.g.other_device(True)
ok("Button help: nor when it changes more than once", helped(k) == "X" and k.g.FLASH == 0)
ok("Button help: the end of Estoma Sword does not draw it while the menu is open", k.g.VIEW is False)
k.lua.execute("ICON = 'B'")
ok("Button help: drawn by anything else, it is put back, with a line in the log", helped(k) == "X" and "button help: the game drew it again" in k.log)
k.press("F8")
helped(k, 12)
ok("Button help: after closing it is looked up again, and the game draws it by itself as before", (k.g.ICON, k.g.KEYTEXT, k.g.VIEW) == ("X", "H", True) and k.free)
before = k.g.LOOKUPS
helped(k, 60)
ok("Button help: and only once", k.g.LOOKUPS == before)
k = with_help()
k.lua.execute("other_device(true); draw_help()")
k.press("F8")
helped(k)
k.g.other_device(False)
helped(k)
k.g.other_device(True)
ok("Button help: opened with a gamepad, then the keyboard, then the gamepad again", helped(k) == "X" and k.g.FLASH == 0 and "cannot remember" not in k.log)
k = with_help()
k.hold_right()
k.g.other_device(True)
ok("Button help: the same with the radial menu", helped(k) == "X" and k.g.FLASH == 0 and k.g.ROWS == 0)

# texts that another mod gave in a wrong encoding, and texts that are longer than usual in the narrow window
ODD = """
local done
infinifusion.tick.on(function()
    if done then return end
    done = true
    infinifusion.mod("makiyayoi.yayoi-mcm").register("odd", { title = "Odd \\131e", author = "\\130", items = { { name = "p", type = "page", title = "Page", preview = true },
        { name = "c", type = "choice", title = "Choice", page = "p", default = 1, choices = { { value = 1, title = "Everything But The Enemies" }, { value = 2, title = "Relics & Macca (More Battles)" } } },
        { name = "n", type = "number", title = "Number", page = "p", default = 10000, min = 0, max = 10000, unit = " m/s" } } })
end)"""
for art in ("ART = true", ""):
    x = Game(before=art)
    x.start(ROOT / "build" / "yayoi-mcm")
    client(x, "odd", ODD)
    x.wait()
    x.press("F8")
    x.wait()
    ok(f"A text that is not UTF-8 is shown with question marks ({art or 'plain'})", "Odd ?e" in x.text and "by ?" in x.text and "does not work" not in x.log)
    x.press("F8")
    x.wait()
    ok(f"and the controls come back ({art or 'plain'})", x.free)


def text_part(g, text):
    return next(w["d"] for w in g.g.LIVE if w["d"]["set"]["Text"] == text)


x = Game(before="ART = true")
x.start(ROOT / "build" / "yayoi-mcm")
client(x, "odd", ODD)
x.wait()
x.press("F8", "Enter", "Enter", "Enter")
x.wait()
first, now = text_part(x, "Relics & Macca (More Battles)")["slot"], text_part(x, "Current")["slot"]
ok("In the narrow window the open choices are wide enough for their texts", now["Position"]["X"] - first["Position"]["X"] > 200 and now["Position"]["X"] < -940 + 680 - 80)
x.press("BackSpace")
x.wait()
sizes = {name: text_part(x, name)["set"]["Font.Size"] for name in ("Number", "10000 m/s")}
ok("A long number beside its slider is written smaller, so that it ends before the arrow", sizes["10000 m/s"] < sizes["Number"] == 13)

# the radial menu
for label, fine in radial.check():
    ok(label, fine)

# the mods and the results kept from every released version
for label, fine in released.check(ROOT / "build" / "yayoi-mcm"):
    ok(label, fine)

print("\n" + ("All fine" if not failed else f"{failed} problems"))
sys.exit(1 if failed else 0)
