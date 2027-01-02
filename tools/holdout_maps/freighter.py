"""Draws The Freighter (see layouts.py): a cargo ship boarded at five hatches,
with two bulkheads across it and the Core at the stern.

    python3 tools/holdout_maps/freighter.py
"""
from shapely.affinity import rotate
from shapely.geometry import Point, Polygon, box
from shapely.ops import unary_union

from layouts import coords, rounded, write

CORE = (-44, 0)
BOW = 13  # where the front bulkhead stands
REAR = -24  # and the rear one
HATCHES = [(70, 0), (28, -27), (28, 27), (-6, -27), (-6, 27)]


def container(x, z, turn=0, long=7.5, wide=3.2):
    return rotate(rounded(box(x - long / 2, z - wide / 2, x + long / 2, z + wide / 2), 0.25), turn)


def freighter():
    hull = Polygon([(-60, -13), (-52, -20), (30, -20), (50, -14), (64, -5), (64, 5), (50, 14), (30, 20), (-52, 20), (-60, 13)])
    pads = [Point(HATCHES[0]).buffer(7.5, 16)]
    for x, z in HATCHES[1:]:
        pads.append(box(x - 5.5, min(0, z) - (5 if z < 0 else 0), x + 5.5, max(0, z) + (5 if z > 0 else 0)))
    deck = unary_union([hull] + pads).buffer(1.5, 5).buffer(-1.5, 5).buffer(-1.5, 5).buffer(1.5, 5)
    blocks = []
    for x in (BOW, REAR):
        for a, b in ((-21.5, -5), (5, 21.5)):
            blocks.append((rounded(box(x - 1.3, a, x + 1.3, b), 0.5), "hull"))
    # Each hold has its stacks of containers: aisles to fight in.
    for paint, args in [
        ("ochre", (19.4, -9.5, 0, 5.5)), ("plum", (19.4, 10, 0, 5.5)), ("pale", (19.4, -13.2, 0, 5.5)),
        ("pale", (40, -8)), ("plum", (50, -8.6, 20, 5.5)),
        ("ochre", (-15, -9.5)), ("pale", (-15, -12.8, 0, 5.5)), ("pale", (-14, 9)), ("ochre", (-16, 13, 0, 5.5)),
        ("pale", (-38, -12.5)), ("ochre", (-36, 13)), ("plum", (-50, 13, 90, 5)), ("ochre", (-52, -11, 90, 5)),
    ]:
        blocks.append((container(*args), paint))
    front = [CORE, (REAR, 0), (BOW, 0)]
    rear = [CORE, (REAR, 0), (-17, 0)]
    lanes = [
        front + [HATCHES[0]],
        front + [(20, 0), (28, -9), HATCHES[1]],
        front + [(20, 0), (29.5, 9), HATCHES[2]],
        rear + [(-7, -8), HATCHES[3]],
        rear + [(-7, 8), HATCHES[4]],
    ]
    m = dict(
        cores=[list(CORE)], lanes=[coords(l) for l in lanes], lane_w=7,
        pads=[[HATCHES[0][0], HATCHES[0][1], 0, 0]] + [[x, z, x, 0] for x, z in HATCHES[1:]],
        towers=[[19, -5, 0], [19, 5, 0], [-18, -6, 1], [-18, 6, 1], [44, 0, 0]],
        gates=[[BOW, 0, 20, 0, 0], [REAR, 0, -10, 0, 3]],
        reactors=[[3, -12.5], [3, 12.5], [42, 10]], spawn=[-50, 2],
    )
    at_core = (-40.5, 0)
    write("freighter", deck, blocks, m, [
        ("bow hatch to Core", "e", [], HATCHES[0], at_core),
        ("front side hatch to Core", "e", [], HATCHES[1], at_core),
        ("rear side hatch to Core", "e", [], HATCHES[3], at_core),
        ("Core to rear bulkhead", "v", [], at_core, (-20, 0)),
        ("Core to front bulkhead", "v", [], at_core, (17, 0)),
        ("bulkhead to bulkhead", "v", [], (-20, 0), (17, 0)),
    ])


if __name__ == "__main__":
    freighter()
