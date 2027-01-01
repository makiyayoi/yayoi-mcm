"""Draws the parts of the radial menu and writes them to src/pictures.lua, as PNG files in hexadecimal. Only needed after a change of the look.

Needs numpy and Pillow. All are gray or white, the game colours them. The wedge points up, and the game turns it to the eight directions.
Everything is drawn here, and nothing is taken from the game: the lines of the faces only follow the style of its windows."""
import io
from pathlib import Path

import numpy as np
from PIL import Image

HALF = 330                          # the pictures show the wheel this far from its middle. src/wheel.lua has the same number
SIZE, FINE = 660, 3                 # pixels, and how many times larger it is drawn, for smooth edges
DISC, OUTER = 130, 300              # where the wedges start and end. The disc fills the middle
LEVELS = 7                          # shades. Fewer make a much smaller file, but the light needs more

n = SIZE * FINE
y, x = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 * HALF - HALF
far = np.hypot(x, y)
side = np.radians(22.5)
# How far a point is inside the two straight edges of the wedge that points up.
inside = np.minimum(-y * np.sin(side) - x * np.cos(side), -y * np.sin(side) + x * np.cos(side))


def within(distance):
    return np.clip(distance / 0.7 + 0.5, 0, 1)


def hills(seed, step):              # a small random picture, made large and smooth
    some = np.random.default_rng(seed).random((int(2 * HALF / step) + 4,) * 2)
    return np.asarray(Image.fromarray(some.astype("float32")).resize((n, n), Image.BICUBIC))


def pattern():                      # lines of equal height like on a map, all equally wide, and some ripples
    height = (hills(5, 70) + hills(6, 34) * 0.45 + hills(7, 15) * 0.1) * 7
    down, right = np.gradient(height, 2 * HALF / n)
    seen = np.clip(1.15 - abs(height - np.round(height)) / (np.hypot(right, down) + 0.007), 0, 1) * 0.8
    ripples = ((48, -262, (9, 14, 17, 25)), (-62, -196, (7, 12, 21)), (18, -168, (4, 7, 13)),
               (-20, -60, (10, 16, 19, 30)), (70, 62, (8, 12, 22, 26)), (-78, 40, (6, 10, 17)))
    for left, top, rings in ripples:
        away = np.hypot(x - left, y - top)
        seen = np.where(away < rings[-1] + 2, seen * 0.15, seen)
        for ring in rings:
            seen = np.maximum(seen, np.clip(1.1 - abs(away - ring), 0, 1) * 0.9)
    return seen


def png(seen, shade=None, levels=LEVELS):
    def small(values):
        picture = Image.fromarray((np.clip(values, 0, 1) * 255).astype("uint8")).resize((SIZE, SIZE), Image.BOX)
        return picture.point(lambda v: round(round(v / 255 * levels) * 255 / levels))
    alpha = small(seen)
    gray = small(np.ones_like(seen) if shade is None else shade)
    gray = Image.composite(gray, Image.new("L", gray.size, 255), alpha.point(lambda v: 255 if v else 0))       # nothing to store where nothing is seen
    out = io.BytesIO()
    Image.merge("LA", (gray, alpha)).convert("RGBA").save(out, "PNG", optimize=True)
    return out.getvalue().hex()


lines = pattern()
face = 0.5 + 0.14 * np.clip((far - DISC) / (OUTER - DISC), 0, 1)
spokes = np.zeros_like(far)
for turn in np.radians(22.5 + 45 * np.arange(8)):
    spokes = np.maximum(spokes, within(0.6 - abs(x * np.cos(turn) + y * np.sin(turn))) * (x * np.sin(turn) < y * np.cos(turn)))
rings = np.maximum(np.maximum(within(0.8 - abs(far - (OUTER - 7))), within(0.8 - abs(far - DISC + 1))), within(0.6 - abs(far - (DISC - 5))) * 0.55)
pictures = {
    "wedge": png(within(far - DISC) * within(OUTER - far) * within(inside), face + (1 - face) * lines * 0.8),
    "disc": png(within(DISC - far), 0.4 + 0.4 * lines),
    "glow": png(np.exp(-(np.maximum(far - OUTER, 0) / 11) ** 1.25) * 0.95 * within(far - OUTER), levels=51),
    "lines": png(np.maximum(rings, spokes * within(far - DISC) * within(OUTER - 7 - far) * 0.55)),
}
text = "-- The parts of the radial menu, as PNG files in hexadecimal. Made by tools/pictures.py, do not edit.\nreturn {\n"
text += "".join(f'    {name} = "{data}",\n' for name, data in pictures.items()) + "}\n"
(Path(__file__).resolve().parent.parent / "src" / "pictures.lua").write_text(text, encoding="utf-8", newline="\n")
print({name: len(data) // 2 for name, data in pictures.items()})
