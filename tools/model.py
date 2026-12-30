"""The simple model of the game for the tests: host.lua, and a player who presses keys and reads the screen."""
import json
import re
import sys
from pathlib import Path

try:
    from lupa.lua54 import LuaRuntime       # the same Lua 5.4 as Infinifusion
except ImportError:
    sys.exit("lupa is needed: pip install lupa")

ROOT = Path(__file__).resolve().parent.parent
RIGHT = "Gamepad_DPad_Right"


class Game:
    def __init__(self, backwards=False, before=""):
        self.lua = LuaRuntime()
        self.g = self.lua.globals()
        self.backwards = backwards
        if before:
            self.lua.execute(before)
        self.lua.execute((ROOT / "tools" / "host.lua").read_text(encoding="utf-8"))

    def start(self, folder):
        info = json.loads((folder / "mod.json").read_text(encoding="utf-8"))

        def file(name):
            path = folder / name
            return path.read_text(encoding="utf-8") if path.is_file() else None
        return self.g.start(info["id"], file, self.lua.table(*info.get("needs", {})))

    def tick(self, key=None, hold=None, up=None, dt=0.1):
        g = self.g
        g.KEY, g.HOLD, g.UP = key, hold, up
        g.frame(dt, self.backwards)
        g.KEY = g.HOLD = g.UP = None

    def press(self, *keys):
        for key in keys:
            self.tick(key, key, dt=0.016)
            self.tick(up=key, dt=0.016)

    def wait(self, n=3):
        for _ in range(n):
            self.tick()

    def hold_right(self, n=7):
        self.tick(RIGHT, RIGHT)
        for _ in range(n):
            self.tick(hold=RIGHT)
        self.tick()

    @property
    def text(self):
        return self.g.screen_text()

    @property
    def covers(self):               # visibility of the game's windows that overlap
        return {w[2] for w in self.g.WINDOWS.values()}

    @property
    def free(self):                 # whether all controls of the game are back
        return self.covers == {"SelfHitTestInvisible", "Visible"} and self.g.ROWS == 130 and not self.g.STOP and self.g.MOUSE == 0 and self.g.RELOADS == 0

    @property
    def log(self):
        return "\n".join(self.g.LOG.values())


def row(text, label):
    """Finds the row of an item and gives its value. The selected row has a >."""
    m = re.search(rf"^(> |   ){re.escape(label)}\n(.*)$", text, re.M)
    return m and (m[1] == "> ", m[2].strip("<> "))
