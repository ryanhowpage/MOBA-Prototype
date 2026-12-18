"""Auto-fit v2 glyphs: render each without its frame, measure the drawn box and write
fit_v2.json (dx, dy, scale) so every glyph is centered and about the same size.

    python3 tools/item_icons/fit_v2.py [ids...]
Needs node + playwright (render.js). Glyphs listed in gen_v2.NUDGE keep their hand fit.
"""
import json, os, re, subprocess, sys, tempfile

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
TARGET = 96   # longest side of the glyph, px (frame line sits at 8..120)
MAX_UP = 1.2

ns = {"__file__": os.path.join(HERE, "gen_v2.py")}
exec(open(os.path.join(HERE, "gen_v2.py")).read().rsplit("\nif __name__", 1)[0], ns)
fit_path = os.path.join(HERE, "fit_v2.json")
fit = json.load(open(fit_path)) if os.path.exists(fit_path) else {}
ids = sys.argv[1:] or [k for k in ns["GLYPHS"] if k not in ns["NUDGE"]]
with tempfile.TemporaryDirectory() as t:
    for k in ids:
        ns["FIT"].pop(k, None)
        s = ns["svg"](k)
        s = re.sub(r"</defs>.*?<g transform", "</defs>\n<g transform", s, flags=re.S)
        open(f"{t}/{k}.svg", "w").write(s)
    subprocess.run(["node", os.path.join(HERE, "render.js"), t, f"{t}/png", "128"], check=True)
    for k in ids:
        a = np.array(Image.open(f"{t}/png/{k}.png"))[:, :, 3]
        ys, xs = np.where(a > 60)
        x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
        m = max(x1 - x0, y1 - y0)
        sc = min(TARGET / m, MAX_UP)
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        fit[k] = [round(-(cx - 64) * sc, 1), round(-(cy - 64) * sc + 1, 1), round(sc, 3)]
json.dump(dict(sorted(fit.items())), open(fit_path, "w"), indent=0)
print(len(ids), "fitted")
