"""Draws The Garden (Holdout's fourth map) and writes data/holdout_garden.json:

    python3 tools/holdout_maps/garden.py

Then bake the walking graphs, as layouts.py says. The breach is in the middle
and a Core stands at each end, with two paths to each. Lanes, landings (pads),
towers, gates and seed beds all go in the same order: left top, left bottom,
right top, right bottom.
"""
import json
import math
import os

from shapely.affinity import rotate, translate
from shapely.geometry import LineString, Point, Polygon, box

from layouts import OUT, coords, length, parts, rounded, write

CORE = 45
HOLE = 6.5
# How far each path leaves its Core from the straight way to the middle.
TURN = math.radians(38)
SEED_RADIUS = 1.7


def oval(a, b, n=120, flat=0.8):
    bent = lambda v: math.copysign(abs(v) ** flat, v)
    return Polygon([(a * bent(math.cos(t)), b * bent(math.sin(t))) for t in [2 * math.pi * i / n for i in range(n)]])


def garden():
    whole = oval(58, 29)
    deck = whole.difference(Point(0, 0).buffer(HOLE, 20))
    blocks, lanes, towers, gates, beds = [], [], [], [], []
    for s in (-1, 1):
        # `near(r)`: r meters from this side's Core along path v.
        near = lambda r, v: (s * (CORE - r * math.cos(TURN)), v * r * math.sin(TURN))
        ring = Point(CORE * s, 0).buffer(14.5, 24).difference(Point(CORE * s, 0).buffer(11.8, 24))
        ring = ring.intersection(whole.buffer(-0.4))
        for v in (-1, 1):
            ring = ring.difference(LineString([(CORE * s, 0), near(20, v)]).buffer(4.3, cap_style=2))
            lanes.append([(CORE * s, 0), near(13.2, v), near(17.5, v), (21 * s, 13.5 * v), (11 * s, 9.5 * v), (7.2 * s, 4.8 * v)])
            # Beside the path, on the lawn's side, so the wave walks past.
            towers += [[18.5 * s, 16.2 * v, 0], [30.2 * s, 14.1 * v, 1]]
            gates.append([*near(13.2, v), *near(18, v), len(lanes) - 1])
            beds.append([24.3 * s, 19.6 * v])
            blocks.append((Point(beds[-1]).buffer(SEED_RADIUS, 6), "seed"))
            long = rotate(box(-3.6, -1.7, 3.6, 1.7), -10 * v * s, origin=(0, 0))
            blocks.append((rounded(translate(long, 35.2 * s, 20.6 * v)), "bed"))
            blocks.append((rounded(box(-2.7, -1.75, 2.7, 1.75)).buffer(0), "bed"))
            blocks[-1] = (translate(blocks[-1][0], 11.2 * s, 20.2 * v), "bed")
        blocks.append((rounded(ring, 0.6), "wall"))
        blocks.append((rounded(Polygon([(x * 7.5 + 20.5 * s, y * 5.4) for x, y in Point(0, 0).buffer(1, 10).exterior.coords])), "bed"))
    m = dict(
        cores=[[-CORE, 0], [CORE, 0]], lanes=[coords(x) for x in lanes], lane_w=7,
        pads=[coords([x[-1]])[0] for x in lanes], hole=[0, 0, HOLE],
        towers=[[round(c, 2) for c in t] for t in towers], gates=[[round(c, 2) for c in g] for g in gates],
        reactors=[[0, -20], [0, 20], [0, -20]], spawn=[-CORE - 4.5, 0],
        # Where you land at each Core, and its lift.
        homes=[[-CORE - 4.5, 0], [CORE + 4.5, 0]], lifts=[[-CORE - 1, 8.3], [CORE + 1, 8.3]], beds=beds,
    )
    print("each path %.1f m" % length(lanes[0]))
    write("garden", deck, blocks, m, [
        ("breach to Core", "e", [], (8.5, 5), (41.5, 0)),
        ("breach to outer tower", "e", [], (8.5, 5), (17, 11.5)),
        ("Core to Core on foot", "v", [], (-41.5, 0), (41.5, 0)),
        ("Core to outer tower", "v", [], (41.5, 0), (21, 11)),
        ("Core to Reactor", "v", [], (41.5, 0), (0, 20)),
        ("lift to outer tower", "v", [], (46, 8.3), (21, 11)),
    ])
    # The floor in two halves: a deck piece can't have a hole in it.
    path = os.path.join(OUT, "holdout_garden.json")
    d = json.load(open(path))
    whole = Polygon(d["edges"][0], d["edges"][1:])
    d["deck"] = [coords(p.exterior.coords[:-1]) for half in (box(-90, -90, 0, 90), box(0, -90, 90, 90)) for p in parts(whole.intersection(half)) if p.area > 0.5]
    json.dump(d, open(path, "w"), separators=(",", ":"))


if __name__ == "__main__":
    garden()
