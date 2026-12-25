"""Lists the pieces a Voyager's default body is made of, to pick which ones a
higher tier skin drops (Skin.body(drop=[...]) takes the function, "fn@node" or
the number):

    python tools/voyager_meshes/pieces.py /tmp/skin-build/rigs drydock_rubber_duck
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vm  # noqa: E402  (first: it loads Blender)
import skinkit  # noqa: E402


def main():
    rigs, skin = vm.main_args()[:2]
    b = vm.Build(os.path.join(rigs, "skins", skin + ".json"))
    s = skinkit.Skin(b, skin + ".py", 1)
    s.design["hide"] = []
    s.swap = skinkit.Swap({})
    print("number  functions @node  role  color  triangles  middle and size in the node's space")
    for p in s.body():
        co = [p["local"] @ v.co for v in p["bm"].verts]
        lo = [min(c[i] for c in co) for i in range(3)]
        hi = [max(c[i] for c in co) for i in range(3)]
        color = "".join("%02X" % round(x * 255) for x in p["color"](p["bm"].verts[:][0].co)) if p["color"] else "-"
        print("%4d  %s @%s  %s  %s  %d  (%s) %s" % (p["i"], "<".join(p["by"]), p["node"] or "root", p["role"], color,
              sum(len(f.verts) - 2 for f in p["bm"].faces),
              ", ".join("%.2f" % ((a + c) / 2) for a, c in zip(lo, hi)), " x ".join("%.2f" % (c - a) for a, c in zip(lo, hi))))


if __name__ == "__main__":
    main()
