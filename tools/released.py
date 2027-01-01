"""Checks that mods made for a released version still work the same: tools/released/<version>/.

    python tools/build.py
    python tools/released.py                                    compares build/ with every released version (test.py does this too)
    python tools/released.py --record 1.1.0 <folder>            keeps the results of a new release. <folder> is its yayoi-mcm folder
    python tools/released.py --accept 1.0.0 "why"               from now on, also takes the screens of build/ as right

Each folder has mods/ (mods written in the way of that version), scenes.json (what the player does) and expected.json (what came out of
that version itself). None of them is ever edited: --record refuses to overwrite. Two kinds of results are compared:

    PROMISE   what docs/COMPATIBILITY.md promises: what is refused, the values, the events, and what the mods do then
    LOOK      what may change, but not by accident: the texts on the screen with their colors, the wording of mistakes, how values are stored.
              If a change is wanted, --accept writes it to accepted.json beside expected.json

Not seen here, so check it in the game: positions, sizes, boxes and sliders, fonts, texts that do not fit, speed, the real keys and
gamepad, how the controls of the game stop, and the real save data. The model also has only what host.lua imitates of Infinifusion.
"""
import difflib
import json
import re
import sys
from pathlib import Path

from model import ROOT, Game

RELEASED = ROOT / "tools" / "released"
MENU = "makiyayoi.yayoi-mcm"


def plain(value):                       # a Lua table as a dict, with its keys in order
    if not hasattr(value, "items"):
        return value
    return {str(k): plain(v) for k, v in sorted(value.items(), key=lambda pair: str(pair[0]))}


def ageless(text):                      # the version of the menu is another one each time
    return re.sub(r"(you have |the one here is |MCM Settings  v)\d[\d.]*", r"\1(this version)", text)


def table(game, value):
    return game.lua.table_from({k: table(game, v) for k, v in value.items()}) if isinstance(value, dict) else value


def screen(game):                       # one line per text, with its color in front
    lines = []
    for w in game.g.LIVE:
        d = w["d"]
        if d["set"]["Text"]:
            c, at = d["set"]["ColorAndOpacity"]["SpecifiedColor"], d["slot"]["Position"]
            color = "".join(f"{round(c[k] * 255):02x}" for k in "RGB")
            lines.append((at["Y"], at["X"], f"{color} {d['set']['Text']}"))
    return [ageless(text) for _, _, text in sorted(lines)]


def play(menu, folder, scene, saves, art=False):
    """Gives [what the player does, promised results, looks] for each step, and the save at the end."""
    game = Game()
    game.lua.execute("SEND = nil ART = " + ("true" if art else "nil"))
    game.g.LG, game.g.PADUI = scene.get("language", "ja"), scene.get("pad", False)
    if not game.start(menu):
        raise RuntimeError("the menu does not start")

    def load(save):
        game.g.load_state(table(game, saves[save] if isinstance(save, str) else save))
    if "save" in scene:
        load(scene["save"])
    out, seen, before = [], 0, []

    def note(step, more=()):
        nonlocal seen, before
        told, looks = list(more), []
        lines = [ageless(line) for line in game.g.LOG.values()]
        for line in lines[seen:]:
            who, text = line.split(": ", 1)
            unknown = re.search(r'^(.*): unknown field "(.*?)"', text)
            if who == MENU and unknown: # a field that is not known any more has no effect
                told.append(f"unknown field {unknown[2]} of {unknown[1]}")
            elif who == MENU:           # only what is about a mod.
                if re.search(r"released\.|case\.|any-demon-navi|demon-followers|field-free-camera", text):
                    looks.append("log: " + text)
            elif f'("{MENU}"' in text:  # the menu's own settings. Later versions have more of them
                continue
            elif text.startswith(("text: ", "not in the settings menu: ")):
                looks.append(line)
            else:
                told.append(line)
        seen = len(lines)
        now = screen(game)
        if now != before:
            looks += ["screen:"] + now
        before = now
        out.append([step, told, looks])
    for name in scene["mods"]:
        started = game.start(folder / "mods" / name)
        note("start " + name, () if started else ["did not start"])
    for step in scene["steps"]:
        what, _, rest = step.partition(" ")
        more = []
        if what == "wait":
            game.wait(int(rest))
        elif what == "press":
            key, _, times = rest.partition(" ")
            game.press(*[key] * int(times or 1))
            game.wait(2)
        elif what == "hold":
            game.hold_right(int(rest))
        elif what == "go":              # by its title, so that new rows do not matter
            for _ in range(80):
                if re.search(rf"^> {re.escape(rest)}$", game.text, re.M):
                    break
                game.press("Down")
            else:
                more = [f"no row {rest} to go to"]
            game.wait(2)
        elif what == "stick":           # the left one: right and up, -1 to 1. It stays there
            x, y = map(float, rest.split())
            game.g.STICK = game.lua.table_from({"Gamepad_LeftX": x, "Gamepad_LeftY": y})
            game.wait(2)
        elif what == "mouse":
            game.g.MX, game.g.MY = map(int, rest.split())
            game.wait(2)
        elif what == "battle":
            game.g.BATTLE = rest == "on"
            game.wait(2)
        elif what == "send":
            game.g.SEND = rest
            game.wait(2)
        elif what == "load":
            load({} if rest == "{}" else rest)
        else:
            raise ValueError(step)
        note(step, more)
    return out, plain(game.g.save_state())


def run(menu, folder, saves=None, art=False):
    """All scenes. saves has the ones of the release itself; when recording, those of the scenes before."""
    scenes = json.loads((folder / "scenes.json").read_text(encoding="utf-8"))
    out, known = {}, {} if saves is None else saves
    for name, scene in scenes.items():
        try:
            steps, save = play(menu, folder, scene, known, art)
        except Exception as error:      # the menu itself failed
            steps, save = [["error", [str(error)], []]], {}
        out[name] = {"steps": steps, "save": save}
        if saves is None:
            known[name] = save
    return out


def read(path, missing=None):
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else missing


def write(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")


def compare(old, new, looks):
    """The differences of one scene as text lines, or none. Of the first few steps only: later ones often follow from them."""
    out, bad = [], 0
    for i, (step, told, seen) in enumerate(old["steps"]):
        here = new["steps"][i] if i < len(new["steps"]) else ["(nothing)", [], []]
        a, b = (seen, here[2]) if looks else (told, here[1])
        if a != b or step != here[0]:
            bad += 1
            if bad <= 3:
                out.append(f"step {i + 1}, {step}:")
                out += ["  " + line for line in list(difflib.unified_diff(a, b, lineterm="", n=0))[2:] if not line.startswith("@@")] or [f"  got: {here[0]} {here[1]}"]
    if bad > 3:
        out.append(f"and {bad - 3} more steps")
    if looks and old["save"] != new["save"]:
        out += ["how it is saved:", f"  -{json.dumps(old['save'], ensure_ascii=False)}", f"  +{json.dumps(new['save'], ensure_ascii=False)}"]
    return out


def check(menu):
    """Gives (label, fine) for every released version, and prints what is different."""
    for folder in sorted(p for p in RELEASED.iterdir() if p.is_dir()):
        expected = read(folder / "expected.json")
        if expected is None:
            yield f"Released {folder.name}: there are no results yet", False
            continue
        now = run(menu, folder, {name: scene["save"] for name, scene in expected.items()})
        accepted = read(folder / "accepted.json", {"scenes": {}})["scenes"]
        for kind, looks, title in (("PROMISE", False, "mods get the same values and events"), ("LOOK", True, "same texts on the screen and same saved form")):
            wrong = {name: compare(accepted.get(name, scene) if looks else scene, now.get(name, {"steps": [], "save": {}}), looks) for name, scene in expected.items()}
            for name, lines in wrong.items():
                if lines:
                    print(f"     {kind} of {folder.name} changed in \"{name}\" (- is {folder.name}, + is now)")
                    print("\n".join("       " + line for line in lines))
            yield f"Released {folder.name}: {title} ({len(expected)} scenes)", not any(wrong.values())
        # The same with the pictures of the game there. Its texts are not compared, as no release has that look yet.
        now = run(menu, folder, {name: scene["save"] for name, scene in expected.items()}, art=True)
        wrong = {name: compare(scene, now[name], False) + ([] if scene["save"] == now[name]["save"] else ["saved in another form"]) for name, scene in expected.items()}
        for name, lines in wrong.items():
            if lines:
                print(f"     PROMISE of {folder.name} changed in \"{name}\" with the look of the game")
                print("\n".join("       " + line for line in lines))
        yield f"Released {folder.name}: the same values, events and saves with the look of the game ({len(expected)} scenes)", not any(wrong.values())


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    build = ROOT / "build" / "yayoi-mcm"
    if sys.argv[1:2] == ["--record"] and len(sys.argv) == 4:
        folder, menu = RELEASED / sys.argv[2], Path(sys.argv[3])
        version = json.loads((menu / "mod.json").read_text(encoding="utf-8"))["version"]
        if version != folder.name:
            sys.exit(f"{menu} is version {version}, not {folder.name}")
        if (folder / "expected.json").exists():
            sys.exit(f"{folder.name} is recorded already and is never changed")
        results = run(menu, folder)
        failed = [f"{name}: {told}" for name, scene in results.items() for step, told, _ in scene["steps"] if step == "error" or any("to go to" in t or "did not start" in t for t in told)]
        if failed:
            sys.exit("Not recorded:\n" + "\n".join(failed))
        write(folder / "expected.json", results)
        print(f"Recorded {folder.name}: {len(results)} scenes")
    elif sys.argv[1:2] == ["--accept"] and len(sys.argv) == 4:
        folder = RELEASED / sys.argv[2]
        expected = read(folder / "expected.json")
        now = run(build, folder, {name: scene["save"] for name, scene in expected.items()})
        accepted = read(folder / "accepted.json", {"why": [], "scenes": {}})
        changed = [name for name in expected if compare(accepted["scenes"].get(name, expected[name]), now[name], True)]
        if not changed:
            sys.exit("Nothing to accept")
        accepted["why"].append(sys.argv[3])
        accepted["scenes"].update({name: now[name] for name in changed})
        write(folder / "accepted.json", accepted)
        print("Accepted the looks of: " + ", ".join(changed))
    elif len(sys.argv) == 1:
        results = list(check(build))
        for label, fine in results:
            print(("OK   " if fine else "NG   ") + label)
        sys.exit(not all(fine for _, fine in results))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
