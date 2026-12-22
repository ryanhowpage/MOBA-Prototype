"""Measure every Reactor glyph and write fit_reactor.json: [scale, dx, dy] per id, so
each glyph sits centered in its port and, glow included, never crosses the border.

    python3 tools/ability_icons/reactor.py . /tmp/raw --raw
    node tools/ability_icons/render.js /tmp/raw /tmp/rawpng 192
    python3 tools/ability_icons/fit_reactor.py . /tmp/rawpng
"""
import json
import math
import os
import re
import sys

import numpy as np
from PIL import Image

PORT_ROOM = {"node": 44.0, "module": 40.0, "strain": 43.0}
MAX_SCALE = 0.9


def enclosing_circle(xs, ys):
    """The smallest circle around the points: step toward the farthest one, less each time."""
    cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
    for i in range(1, 400):
        far = int(((xs - cx) ** 2 + (ys - cy) ** 2).argmax())
        cx, cy = cx + (xs[far] - cx) / (i + 1), cy + (ys[far] - cy) / (i + 1)
    return cx, cy, float(np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2).max())


def main():
    root, png = sys.argv[1], sys.argv[2]
    txt = open(os.path.join(root, "data", "reactor_page.tres")).read()
    kinds = {}
    for block in txt.split("[sub_resource")[1:]:
        i = re.search(r'^id = "([^"]+)"', block, re.M)
        k = re.search(r'^kind = "([^"]+)"', block, re.M)
        if i:
            kinds[i.group(1)] = k.group(1) if k else "node"
    fit = {}
    for n, kind in sorted(kinds.items()):
        im = np.asarray(Image.open(os.path.join(png, n + ".png")).convert("RGBA"))
        # Only what shows: the dark gap around a part disappears against the port's glass.
        ys, xs = np.nonzero((im[:, :, 3] > 60) & (im[:, :, :3].max(axis=2) > 70))
        # Canvas px -> glyph units (the raw canvas is 192 px for 192 units, origin at -32).
        xs, ys = xs - 32.0, ys - 32.0
        cx, cy, r = enclosing_circle(xs, ys)
        scale = min(MAX_SCALE, PORT_ROOM[kind] / r)
        fit[n] = [round(scale, 3), round(64 - cx, 1), round(64 - cy, 1)]
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fit_reactor.json")
    open(out, "w").write("{\n" + ",\n".join(f'  "{k}": {json.dumps(v)}' for k, v in sorted(fit.items())) + "\n}\n")
    print(f"wrote {len(fit)} fits to {out}")


if __name__ == "__main__":
    main()
