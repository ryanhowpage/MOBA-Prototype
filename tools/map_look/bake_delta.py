"""Bakes the distance picture The Delta's floor and roofs read
(map/looks/delta.gd), from what dump_delta.gd wrote:

  python3 -I tools/map_look/bake_delta.py /tmp/delta.json art/map

delta_field.png holds the same four distances as prime_field.png (see
bake_prime.py). The map is the same in all six of its wedges, so only one is
stored: the half of blue's bottom lane side from the middle line (x = 0) to the
corner, `wide` by `deep` meters. The shaders fold the ground onto it.
delta_field.json keeps the key of the layout the picture was baked from
(tests/delta_props_smoke checks it). Needs numpy and Pillow.
"""
import importlib.util
import json
import os
import sys

import numpy as np
from PIL import Image

SIZE = (512, 320)


def main():
    src, dest = sys.argv[1], sys.argv[2]
    here = os.path.dirname(os.path.abspath(__file__))
    spec = importlib.util.spec_from_file_location("bake_prime", os.path.join(here, "bake_prime.py"))
    prime = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(prime)
    with open(src) as f:
        d = json.load(f)
    xs = (np.arange(SIZE[0]) + 0.5) / SIZE[0] * d["wide"]
    ys = (np.arange(SIZE[1]) + 0.5) / SIZE[1] * d["deep"]
    Image.fromarray(prime.field(d, xs, ys), "RGBA").save(dest + "/delta_field.png")
    with open(dest + "/delta_field.json", "w") as f:
        json.dump({"key": d["key"], "wide": d["wide"], "deep": d["deep"]}, f)
        f.write("\n")


main()
