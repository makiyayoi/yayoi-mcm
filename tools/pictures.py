"""Draws the parts of the radial menu and writes them to src/pictures.lua, as PNG files in hexadecimal. Only needed after a change of the look.

Needs numpy and Pillow. All are white, the game colours them. The wedge points up, and the game turns it to the eight directions."""
import io
from pathlib import Path

import numpy as np
from PIL import Image

HALF = 304                          # the pictures show the wheel this far from its middle. src/wheel.lua has the same number
SIZE, FINE = 912, 3                 # pixels, and how many times larger it is drawn, for smooth edges
INNER, OUTER, GAP = 138, 300, 3     # of a wedge. GAP is half of the room between two of them
DISC, LINE = 128, 1.5

n = SIZE * FINE
y, x = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 * HALF - HALF
far = np.hypot(x, y)
side = np.radians(22.5)
# How far a point is inside the two straight edges of the wedge that points up.
inside = np.minimum(-y * np.sin(side) - x * np.cos(side), -y * np.sin(side) + x * np.cos(side))


def png(seen):
    small = Image.fromarray((seen * 255).astype("uint8")).resize((SIZE, SIZE), Image.BOX)
    small = small.point(lambda v: round(v / 17) * 17)       # fewer steps make a much smaller file
    white = Image.new("L", small.size, 255)
    out = io.BytesIO()
    Image.merge("LA", (white, small)).convert("RGBA").save(out, "PNG", optimize=True)
    return out.getvalue().hex()


pictures = {
    "wedge": png((far >= INNER) & (far <= OUTER) & (inside >= GAP)),
    "disc": png(far <= DISC),
    "line": png(abs(far - DISC) <= LINE / 2),
}
text = "-- The parts of the radial menu, as PNG files in hexadecimal. Made by tools/pictures.py, do not edit.\nreturn {\n"
text += "".join(f'    {name} = "{data}",\n' for name, data in pictures.items()) + "}\n"
(Path(__file__).resolve().parent.parent / "src" / "pictures.lua").write_text(text, encoding="utf-8", newline="\n")
print({name: len(data) // 2 for name, data in pictures.items()})
