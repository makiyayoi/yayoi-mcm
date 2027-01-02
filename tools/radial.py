"""The tests of the radial menu. tools/test.py runs them too. Alone: python tools/radial.py"""
import re
import sys
import tempfile
from pathlib import Path

from model import RIGHT, ROOT, Game

MOD = "author.round"
MAIN = """
_G.SEEN = {}
local menu = infinifusion.mod("makiyayoi.yayoi-mcm")
for _, name in ipairs { "changed", "pressed", "open_screen" } do
    menu[name].on("post", function(call)
        if call.arguments[1] == "author.round" then local SEEN = _G.SEEN; SEEN[#SEEN + 1] = name .. " " .. call.arguments[2] .. " " .. tostring(call.arguments[3]) .. (STOP and " stopped" or "") end
    end)
end
local done
infinifusion.tick.on(function()
    if done then return end
    done = true
    menu.register("author.round", { title = "Round Mod", items = {
        { name = "enabled", type = "toggle", title = "Enabled", default = false },
        { name = "form", type = "choice", title = "Formation", default = "a", choices = { { value = "a", title = "Fan" }, { value = "b", title = "Line" } }, enabled_by = "enabled" },
        { name = "go", type = "button", title = "Go", radial = "Start Now" },
        { name = "long", type = "choice", title = "Lock Next After Defeat", default = "a", choices = { { value = "a", title = "Relics & Macca (More Battles)" } } },
        { name = "ask", type = "button", title = "Forget", confirm = true },
        { name = "call", type = "key", title = "Call Key", default = "F7" },
        { name = "own", type = "screen", title = "Own Screen" },
        { name = "pick", type = "list", title = "Demon", default = "", rows = { "one", "two" } },
        { name = "more", type = "page", title = "More" },
        { name = "deep", type = "toggle", title = "Deep", default = false, page = "more" },
        { name = "secret", type = "button", title = "Secret", radial = false },
        { name = "size", type = "number", title = "Size", default = 1, min = 1, max = 5 },
        { name = "auto", type = "toggle", title = "Lock On Without Any Key At All", default = true },
        { name = "next", type = "toggle", title = "Lock Next", default = false, disabled_by = "auto" },
        { name = "far", type = "page", title = "Far", enabled_by = "enabled" },
        { name = "inner", type = "toggle", title = "Inner", default = false, page = "far" },
    } })
end)
"""
A, B = "Gamepad_FaceButton_Bottom", "Gamepad_FaceButton_Right"
ME = "makiyayoi.yayoi-mcm"


def game(places=None, **about):
    """A game with one mod, and { place: name of its item } in the radial menu."""
    g = Game()
    for name, value in about.items():
        setattr(g.g, name, value)
    g.start(ROOT / "build" / "yayoi-mcm")
    with tempfile.TemporaryDirectory() as folder:
        folder = Path(folder)
        (folder / "main.lua").write_text(MAIN, encoding="utf-8")
        (folder / "mod.json").write_text('{"id": "%s", "needs": {"%s": "1.0.0"}}' % (MOD, ME), encoding="utf-8")
        g.start(folder)
        g.wait()
    own = {f"radial_{i}": v if v in ("none", "menu") else f"{MOD}/{v}" if "/" not in v else v for i, v in (places or {}).items() if i != "key"}
    if places and "key" in places:
        own["radial_key"] = places["key"]
    g.g.load_state(g.lua.table_from({ME: g.lua.table_from({"values": g.lua.table_from({ME: g.lua.table_from(own)})})}))
    g.wait()
    g.lua.execute("SEEN = {}")
    return g


def saved(g):
    return {k: v for k, v in g.g.save_state()[ME]["values"][ME].items() if k.startswith("radial")}


def stick(g, x=0, y=0, side="Left"):
    g.g.STICK = g.lua.table_from({f"Gamepad_{side}X": x, f"Gamepad_{side}Y": y})
    g.tick(dt=0.05)


def cross(g, *ways, seconds=0.016, pad=True):
    """Holds these of the four directions, and nothing else, for one frame."""
    g.g.DOWN = g.lua.table_from({("Gamepad_DPad_" if pad else "") + way: True for way in ways})
    g.tick(dt=seconds)


def seen(g):
    return list(g.g.SEEN.values())


def wedges(g):
    return [p for p in g.g.parts().values() if p.width == 660]


def check():
    g = game()
    g.hold_right()
    yield "Radial: with nothing added, holding D-pad Right opens the settings as before", "MCM Settings" in g.text and "> Round Mod" in g.text
    g.press("F8")
    g.wait()

    g = game({2: "go", 3: "enabled", 5: "form"})
    g.hold_right()
    g.wait()
    yield "Radial: it opens and the controls of the game stop", "Yayoi\nMCM" in g.text or "Yayoi MCM" in g.text and "MCM Settings" not in g.text and g.g.STOP and g.g.ROWS == 0
    yield "Radial: eight wedges and the middle, all with a picture and in place, with the lines and the light", len(wedges(g)) == 11 and all(p.picture and p.x == 0 and p.y == 0 for p in wedges(g)) and sorted(p.turn for p in wedges(g)) == [0, 0, 0] + [i * 45 for i in range(8)]
    yield "Radial: 'Enabled' has the name of its mod, and radial gives another text", "Round Mod" in g.text and "Start Now" in g.text and "Enabled" not in g.text
    yield "Radial: nothing is chosen at first, and the buttons are explained", "A: Select" in g.text and "B: Close" in g.text
    stick(g, 1)
    stick(g)
    golden = [p.turn for p in wedges(g) if 0.4 < p.color["R"] < 0.5]
    yield "Radial: the stick chooses, and the choice stays when it is let go", golden == [90] and g.text.count("Off") == 2 and "A: Select" not in g.text
    g.press(A)
    g.wait(2)
    yield "Radial: on / off changes at once, the mod is told, and it stays open", seen(g) == ["changed enabled true stopped"] and g.text.count("On") >= 2 and g.g.STOP
    stick(g, 0, 1, "Right")         # the game gives the height of the right stick the other way round
    g.press(A)
    g.wait(2)
    yield "Radial: the right stick works too, and a choice goes on to the next", seen(g)[1:] == ["changed form b stopped"] and "Line" in g.text
    stick(g, -1)
    g.press(A)
    g.wait(2)
    yield "Radial: an empty place does nothing", len(seen(g)) == 2 and g.g.STOP and "A: Select" in g.text
    g.tick(B, B)
    held = g.g.STOP
    g.tick(up=B)
    g.g.STICK = None
    g.wait()
    yield "Radial: B closes it when let go, and everything is given back", held and g.text == "" and g.free and not wedges(g)

    g = game({3: "long"})
    g.hold_right()
    stick(g, 1)
    g.wait()
    lines = g.text.split("\n")
    yield "Radial: long texts get smaller and use two lines, titles are not cut", "Round Mod" in lines and lines.count("Lock Next") == 2 and lines.count("After Defeat") == 2

    g = game({2: "go", 5: "form"})
    g.hold_right()
    stick(g, 0, -1)
    g.press(A)
    g.wait(2)
    yield "Radial: an item whose toggle is off cannot be used", seen(g) == [] and g.g.STOP
    back = {p.turn: p.color for p in wedges(g) if p.turn}
    yield "Radial: it is gray instead of gold, and the middle says why", "Needs Enabled: On" in g.text and not any(c["R"] > 0.4 for c in back.values()) and back[180]["R"] > 0.1
    stick(g, 0.7, 0.7)
    back = {p.turn: p.color for p in wedges(g) if p.turn}
    yield "Radial: not pointed at, it is as faint as an empty place, without the reason", back[180]["A"] == back[90]["A"] <= 0.5 and "Needs" not in g.text and back[45]["R"] > 0.4
    for name, texts in (("next", ("Needs Lock On", "Without Any Key At All: Off")), ("inner", ("Needs Enabled: On",))):
        h = game({3: name})
        h.hold_right()
        stick(h, 1)
        h.press(A)
        h.wait()
        yield f"Radial: the reason of '{name}' is complete", all(t in h.text.replace("\n", " ") for t in (" ".join(texts),)) and seen(h) == []
    stick(g, 0.7, 0.7)
    g.tick(A, A)
    for _ in range(4):
        g.tick(hold=A)
    waits = g.g.STOP and seen(g) == []
    g.wait(5)
    yield "Radial: a button closes it once A is let go, and is told when the controls are back", waits and seen(g) == ["pressed go true"] and g.free and g.text == ""

    g = game({3: "enabled", 5: "form", 2: "go"}, ART=True)
    g.hold_right()
    g.wait()
    fonts = {w["d"]["set"]["Font.FontObject"] for w in g.g.LIVE if w["d"]["set"]["Text"]}
    yield "Radial: with the look of the game it has its font, and the same words", len(fonts) == 1 and "RodinCattleya" in next(iter(fonts)) and "Start Now" in g.text and len(wedges(g)) == 11
    stick(g, 1)
    g.press(A)
    stick(g, 0.7, 0.7)
    stick(g, -1)
    stick(g)
    g.press(B)
    g.wait()
    sounds = list(g.g.SOUNDS.values())
    yield "Radial: and its sounds: opened, moved, switched, moved, an empty place, closed", sounds == ["Decide", "Cursor", "Decide", "Cursor", "Cancel"] and g.free and g.text == ""
    # an empty place beside the chosen one: pointed at for a while, it must not count as a new choice in every frame
    g = game({2: "go", 4: "enabled"}, ART=True)
    g.hold_right()
    g.wait(6)
    stick(g, 0.7, 0.7)
    before = len(list(g.g.SOUNDS.values()))
    for _ in range(10):
        stick(g, 1, -0.1)
    quiet = list(g.g.SOUNDS.values())[before:] == [] and "A: Select" in g.text
    stick(g, 0.7, 0.7)
    yield "Radial: an empty place makes no sound, however long the stick points at it", quiet and len(list(g.g.SOUNDS.values())) == before + 1 and g.text.count("Start Now") == 2

    g = game({3: "go", "key": "P"}, ART=True)
    g.press("P")
    g.wait(6)
    g.g.MX, g.g.MY = 960, 540 + 250
    g.tick()
    g.press("LeftMouseButton")
    g.wait()
    yield "Radial: a click on an empty place does nothing, as in 1.1.0", "Start Now" in g.text and not g.free

    for pad in (True, False):
        way = "D-pad" if pad else "arrow keys"
        g = game({2: "go", 3: "enabled", 4: "form", 5: "call", "key": "P"}, ART=True)
        if pad:                     # still held from opening it
            for _ in range(16):
                g.tick("Gamepad_DPad_Right" if _ == 0 else None, "Gamepad_DPad_Right")
            g.tick(hold="Gamepad_DPad_Right")
            still = g.g.STOP and "A: Select" in g.text
            g.tick()
            yield "Radial: the D-pad that opened it chooses nothing until it is let go", still and "A: Select" in g.text
        else:
            g.press("P")
            g.wait(6)
        cross(g, "Right", pad=pad)
        cross(g, pad=pad)
        g.wait()
        yield f"Radial: the {way} choose, and the choice stays", g.text.count("Round Mod") == 2 and g.text.count("Off") == 2
        cross(g, "Up", pad=pad)
        cross(g, "Up", "Right", pad=pad)
        cross(g, "Up", pad=pad)     # the two are never let go at the very same moment
        cross(g, pad=pad)
        g.wait()
        yield f"Radial: both together choose the place between, also when let go one after the other ({way})", g.text.count("Start Now") == 2
        cross(g, "Up", "Right", pad=pad)
        for _ in range(12):
            cross(g, "Right", pad=pad)
        g.wait()
        yield f"Radial: one of the two held on goes there ({way})", g.text.count("Start Now") == 1 and g.text.count("Off") == 2
        before = len(list(g.g.SOUNDS.values()))
        for _ in range(10):
            cross(g, "Left", pad=pad)
        yield f"Radial: an empty place is quiet too ({way})", len(list(g.g.SOUNDS.values())) == before
    g = game({3: "call"})
    g.hold_right()
    g.wait(6)
    cross(g, "Right")
    g.tick(A, A)
    for _ in range(4):
        g.tick()
    waits = g.g.STOP and seen(g) == []
    g.g.DOWN = None
    g.wait(5)
    yield "Radial: it does not give the controls back while the D-pad is held", waits and seen(g) == ["pressed call true"] and g.free

    g = game({3: "enabled", 5: "form"}, ART=True)
    g.hold_right()
    stick(g, 0, -1)
    g.press(A)
    g.wait()
    yield "Radial: what cannot be used sounds like an error", list(g.g.SOUNDS.values())[-1] == "Error" and seen(g) == []

    # the sticks in the settings themselves
    for side, up in ("Left", 1), ("Right", -1):
        g = game()
        g.g.STICK = g.lua.table_from({f"Gamepad_{side}Y": -up})
        g.hold_right()
        g.wait()
        here = lambda: [line[2:] for line in g.text.splitlines() if line.startswith("> ")]
        began = here()
        stick(g, side=side)
        yield f"Settings: a {side.lower()} stick held from before opening does nothing", len(began) == 1 and here() == began
        stick(g, 0, -up, side)
        moved = here()
        for _ in range(5):          # 0.25 seconds, and it trembles
            stick(g, 0.3, -0.5 * up, side)
        once = here()
        stick(g, side=side)
        stick(g, 0, up, side)
        yield f"Settings: the {side.lower()} stick moves once, up and down", moved != began and once == moved and here() == began
        stick(g, side=side)
        stick(g, 0.6, -0.6 * up, side)
        stick(g, 0.4, 0, side)
        slanted = here() == began and "Left / Right" not in g.text
        stick(g, side=side)
        stick(g, 1, 0.2, side)
        stick(g, side=side)
        yield f"Settings: between two directions or a little does nothing, right goes to the settings ({side.lower()})", slanted and len(here()) == 2 and "Left / Right\nChange" in g.text
        stick(g, 1, 0, side)
        on = re.search("> Enabled\n(.*)", g.text)[1]
        stick(g, side=side)
        stick(g, -1, 0, side)
        yield f"Settings: left and right change a value, and the help names no D-pad ({side.lower()})", on == "On" and re.search("> Enabled\n(.*)", g.text)[1] == "Off" and "D-pad" not in g.text
        stick(g, side=side)
        for _ in range(30):
            stick(g, 0, up, side)
        far = here()
        for _ in range(2):
            stick(g, 0, up, side)
        yield f"Settings: held, it goes on like the D-pad ({side.lower()})", far != here()
        stick(g, side=side)
        g.press("F8")
        g.wait(12)
        yield f"Settings: and everything comes back ({side.lower()})", g.free
    g = game({3: "pick"})           # chosen in the radial menu with the stick, which is still held when the list opens
    g.hold_right()
    g.wait(6)
    stick(g, 1)
    g.press(A)
    for _ in range(12):
        stick(g, 1)
    first = re.findall("^> (.*)$", g.text, re.M)[-1]
    stick(g)
    stick(g, 0, -1)
    yield "Settings: opened from the radial menu with a stick, it waits until the stick was let go", "Demon  1 / 2" in g.text.replace("2 / 2", "1 / 2") and first != re.findall("^> (.*)$", g.text, re.M)[-1]
    g = game()
    g.press("F8", "Enter", "Down", "Down", "Down")
    stick(g)
    g.press("Enter")
    asked = re.findall("^> (.*)$", g.text, re.M)[-1]
    stick(g, 0, -1)
    yield "Settings: the sticks work in a question too", asked == "Cancel" and re.findall("^> (.*)$", g.text, re.M)[-1] != "Cancel"

    for name, event in (("call", "pressed call true"), ("own", "open_screen own true")):
        g = game({3: name})
        g.hold_right()
        stick(g, 1)
        g.press(A)
        g.wait(5)
        yield f"Radial: a {'key' if name == 'call' else 'screen'} item works like its own key or row", seen(g) == [event] and g.free
    for name, text in (("pick", "Round Mod - Demon  1 / 2"), ("more", "Round Mod - More"), ("ask", "Are you sure?")):
        g = game({3: name})
        g.hold_right()
        stick(g, 1)
        g.press(A)
        g.wait(3)
        good = text in g.text and g.g.STOP and g.g.ROWS == 0 and g.g.MOUSE == 1 and g.covers == {"Hidden"} and seen(g) == [] and not wedges(g)
        g.press("F8")
        g.wait()
        yield f"Radial: '{name}' opens the settings right there", good and g.free
    g = game({3: "deep"})
    g.hold_right()
    stick(g, 0, 1)
    g.press(A)
    g.wait(3)
    good = "MCM Settings" in g.text and "> Round Mod" in g.text
    g.press("F8")
    g.wait()
    yield "Radial: Yayoi MCM opens the settings from the start", good and g.free

    g = game({i: "go" for i in range(1, 9)})
    g.hold_right()
    g.wait()
    yield "Radial: the settings can always be reached, even if every place is taken", "MCM" in g.text and g.text.count("Start Now") == 7
    full = {i: "go" for i in range(1, 9)}
    g = game({**full, 1: "enabled"})
    g.hold_right()
    g.press("Gamepad_RightShoulder")
    g.wait()
    yield "Radial: with a full first wheel, an item saved at the top goes to the second", "Round Mod" in g.text and "2 / 2" in g.text and "MCM" not in g.text
    for label, places, right in (("an item saved there moves to the first free place", {1: "enabled", 2: "go", 5: "menu"}, "Round Mod"),
                                 ("an empty top does not matter", {1: "none", 3: "enabled"}, "Round Mod")):
        g = game(places)
        g.hold_right()
        stick(g, 0, 1)
        g.wait()
        top = g.text.count("MCM") == 2 and g.text.count(right) == 1
        stick(g, 1)
        g.wait()
        yield f"Radial: Yayoi MCM is always at the top, {label}", top and g.text.count("MCM") == 1 and g.text.count(right) == 2
    g = game({2: "gone.mod/item"})
    g.hold_right()
    kept = g.g.save_state()[ME]["values"][ME]["radial_2"]
    yield "Radial: an item of a mod that is not there counts as empty, and is kept in the save", "MCM Settings" in g.text and kept == "gone.mod/item"

    LB, RB = "Gamepad_LeftShoulder", "Gamepad_RightShoulder"
    g = game({3: "enabled"})
    g.hold_right()
    g.wait()
    alone = "1 / " not in g.text
    g.press(RB)
    g.wait()
    yield "Radial: with one wheel there is no number, and RB does nothing", alone and "Yayoi MCM" in g.text and "1 / " not in g.text
    g = game({3: "enabled", "3_1": "go", "3_3": "form", "9_3": "call"})
    g.hold_right()
    g.wait()
    seen_first = "1 / 3" in g.text and "LB" in g.text and "Yayoi MCM" in g.text and "Start Now" not in g.text
    yield "Radial: with several, the number and the buttons are below on a plate", seen_first and len(wedges(g)) == 11 and [p.y for p in g.g.parts().values() if p.width in (250, 248)] == [352, 352]
    stick(g, 1)
    g.tick(RB, RB)
    g.tick(up=RB)
    g.tick(A, A, dt=0.016)
    g.tick(up=A, dt=0.016)
    early = seen(g) == []
    g.wait()
    yield "Radial: RB goes on to the next one that is not empty, and nothing is chosen by accident", early and "2 / 3" in g.text and "Start Now" in g.text and "MCM" not in g.text and g.text.count("Formation") == 2
    g.press(RB)
    g.wait()
    third = "3 / 3" in g.text and g.text.count("Call Key") == 2
    stick(g)
    g.press(RB)
    g.wait()
    first = "1 / 3" in g.text and "A: Select" in g.text
    g.press(LB)
    g.wait()
    yield "Radial: after the last comes the first, and LB goes back", third and first and "3 / 3" in g.text
    stick(g, 1)
    g.wait()
    g.press(A)
    g.wait(5)
    yield "Radial: an item of another wheel works", seen(g) == ["pressed call true"] and g.free and g.text == ""
    stick(g)
    g.hold_right()
    g.wait()
    yield "Radial: it always opens with the first wheel", "1 / 3" in g.text and "Yayoi MCM" in g.text
    g.tick(LB, LB)
    g.tick(B, LB)
    g.tick(up=B, hold=LB)
    g.tick(hold=LB)
    kept = g.g.STOP and g.text != ""
    g.wait()
    yield "Radial: it waits with closing until LB is let go, as the game uses it too", kept and g.free and g.text == ""
    g = game({"2_5": "go", "key": "P"})
    g.hold_right()
    g.wait()
    yield "Radial: it opens too if only another wheel has something", "MCM Settings" not in g.text and "1 / 2" in g.text
    g.press(B)
    g.wait()
    g.press("P")
    g.wait()
    yield "Radial: opened with its key after a gamepad was used, it shows the mouse", "1 / 2   (Mouse Wheel)" in g.text and "Click: Select" in g.text
    g.press("MouseScrollDown")
    g.wait()
    down = "2 / 2" in g.text and "Mouse Wheel" in g.text and "Start Now" in g.text
    g.press("MouseScrollUp")
    g.wait()
    yield "Radial: the mouse wheel changes it too", down and "1 / 2" in g.text
    g = game({"2_5": "gone.mod/item", 3: "go"})
    g.hold_right()
    g.wait()
    yield "Radial: a wheel with only items of a mod that is not there counts as empty", "1 / " not in g.text and "Start Now" in g.text

    g = game({3: "go", "key": "P"})
    g.press("P")
    g.wait(6)
    opened = "Click: Select" in g.text and "Esc: Close" in g.text
    g.g.MX, g.g.MY = 960 + 200, 540
    g.tick()
    pointed = g.text.count("Start Now") == 2
    g.press("LeftMouseButton")
    g.wait(5)
    yield "Radial: its key opens it, the mouse points and a click chooses", opened and pointed and seen(g) == ["pressed go false"] and g.free
    g.press("P")
    g.g.MX, g.g.MY = 960, 540
    g.press("LeftMouseButton")
    g.wait()
    yield "Radial: a click in the middle closes it", g.text == "" and g.free and len(seen(g)) == 1
    g.press("P", "P")
    g.wait()
    yield "Radial: its key closes it too", g.text == "" and g.free
    g.press("P")
    g.press("Escape")
    g.wait()
    yield "Radial: and Esc", g.text == "" and g.free
    g.press("P")
    g.press("F8")
    g.wait()
    good = "MCM Settings" in g.text
    g.press("F8")
    g.wait()
    yield "Radial: F8 goes on to the settings", good and g.free
    g.press("P")
    g.g.BATTLE = True
    g.wait()
    yield "Radial: a battle closes it", g.text == "" and g.free
    g.g.BATTLE = False
    g.wait()
    g.press("P")
    g.g.load_state(g.g.save_state())
    g.wait()
    yield "Radial: loading closes it", g.text == "" and g.free
    g.g.CAMP = True
    g.press("P")
    g.hold_right()
    yield "Radial: it does not open during the main menu", g.text == "" and g.free
    g.g.CAMP = False
    g.press("P")
    g.wait()
    g.g.new_map()
    g.g.MX = 960 + 200
    g.wait(5)
    yield "Radial: it comes back when the window of the field was made anew", len(wedges(g)) == 11 and all(p.picture for p in wedges(g)) and "Start Now" in g.text

    for about in ({"NO_PICTURE": True}, {"NOT_FOUND": True}):
        g = game({3: "go"}, **about)
        g.hold_right()
        g.wait(25)
        stick(g, 1)
        g.wait()
        good = g.text.count("Start Now") == 2 and "plain boxes" in g.log and not wedges(g)
        g.press(A)
        g.g.STICK = None
        g.wait(5)
        yield f"Radial: without the pictures ({next(iter(about))}) it has plain boxes and works", good and seen(g) == ["pressed go true"] and g.free and not list(g.g.parts().values())

    g = game()                      # the settings: MCM Settings is the last mod, Radial Menu its last page
    g.press("F8", "Down", "Enter", "Down", "Down", "Down", "Enter")
    good = "MCM Settings - Radial Menu" in g.text and "Up Right" in g.text
    fixed = "Yayoi MCM (Fixed)" in g.text
    g.press("Down", "Down")
    yield "Radial: the top is shown as fixed and cannot be selected", fixed and "> Up Right" in g.text
    g.press("Enter")
    listed = "MCM Settings - Up Right" in g.text and "Round Mod  Start Now" in g.text and "Round Mod  Enabled" in g.text and "Secret" not in g.text and "Size" not in g.text and g.text.count("Yayoi MCM") == 2
    g.press("Down", "Down", "Down", "Enter", "BackSpace")
    yield "Radial: a place shows the mod and the item", "Round Mod - Start Now" in g.text
    yield "Radial: places are filled in MCM Settings", good and listed and g.g.save_state()[ME]["values"][ME]["radial_2"] == f"{MOD}/go"
    g.press("F8")
    g.wait()
    g.hold_right()
    g.wait()
    yield "Radial: and it is there the next time", "Start Now" in g.text and "MCM Settings" not in g.text
    g.press(B)
    g.wait()
    g.press("F8", "Up", "Enter", "Down", "Down", "Down", "Enter", "Down", "Right")
    g.wait()
    second = "2 / 9" in g.text and "(Fixed)" not in g.text and "Start Now" not in g.text and "> Wheel" in g.text
    g.press("Down", "Enter", "Down", "Enter", "BackSpace")
    g.wait()
    own = "> Up\n" in g.text and saved(g) == {"radial_2": f"{MOD}/go", "radial_2_1": f"{MOD}/enabled"}
    yield "Radial: the page fills the other wheels too, where the top is free", second and own
    g.press("Up", "Left")
    g.wait()
    yield "Radial: going back to the first wheel shows its places again", "1 / 9" in g.text and "(Fixed)" in g.text and "Start Now" in g.text
    g.press("Left")
    g.wait()
    yield "Radial: there are nine wheels, not fewer than one", "1 / 9" in g.text
    g.press(*["Right"] * 10)
    g.wait()
    yield "Radial: nor more", "9 / 9" in g.text


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    bad = 0
    for label, fine in check():
        print(("OK   " if fine else "NG   ") + label)
        bad += not fine
    sys.exit(1 if bad else 0)
