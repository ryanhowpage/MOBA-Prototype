"""Draws the layouts of the Holdout maps (co-op survival) and writes each one
to data/holdout_<id>.json, which map/holdout/holdout_map.gd builds from. All
numbers are meters on the ground (x, z). Needs shapely:

    pip install shapely
    python3 tools/holdout_maps/layouts.py

It prints how far apart the main spots are, for the enemy's walk (`e`, doors
closed) and a Voyager's (`v`, doors open). Bake the walking graphs afterwards:

    godot --headless --path . res://tests/wall_graph_smoke.tscn -- --bake
"""
import heapq
import json
import math
import os
from functools import lru_cache

from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union
from shapely.prepared import prep

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
GRID = 0.5
VOYAGER_SPEED, GRUNT_SPEED = 3.75, 3.2


def polar(r, t):
    return (r * math.cos(t), r * math.sin(t))


def coords(c):
    return [[round(x, 2), round(y, 2)] for x, y in c]


def parts(g):
    return list(g.geoms) if hasattr(g, "geoms") else [g]


def rounded(g, r=0.8):
    return g.buffer(-r).buffer(r, 5)


def length(p):
    return LineString(p).length


def walker(walk):
    """Shortest walk between two points over a grid on `walk`."""
    inside = prep(walk)
    ok = lru_cache(None)(lambda n: inside.contains(Point(n[0] * GRID, n[1] * GRID)))
    steps = [(x, y) for x in range(-2, 3) for y in range(-2, 3) if math.gcd(x, y) == 1]

    def path(p, q):
        key = lambda v: (round(v[0] / GRID), round(v[1] / GRID))
        a, b = key(p), key(q)
        dist, heap = {a: 0}, [(0, a)]
        while heap:
            d, c = heapq.heappop(heap)
            if c == b:
                return d * GRID
            if d > dist[c]:
                continue
            for dx, dy in steps:
                n = (c[0] + dx, c[1] + dy)
                if ok(n) and d + math.hypot(dx, dy) < dist.get(n, 1e9):
                    dist[n] = d + math.hypot(dx, dy)
                    heapq.heappush(heap, (dist[n], n))
        return -1

    return path


def write(name, deck, blocks, m, checks):
    """`blocks`: (shape, paint) each. `m`: the map's own numbers, kept as is."""
    deck = deck.simplify(0.06)
    solid = [(p, k) for g, k in blocks for p in parts(g) if p.area > 1]
    print("== %s, %d square meters" % (name, deck.area))
    for label, who, doors, a, b in checks:
        walk = deck.buffer(-1.2).difference(unary_union([g for g, _ in solid]).buffer(0.45))
        if doors:
            walk = walk.difference(unary_union([LineString(d).buffer(1.0) for d in doors]))
        d = walker(walk)(a, b)
        print("  %-34s%6.1f m %5.1f s" % (label, d, d / (VOYAGER_SPEED if who == "v" else GRUNT_SPEED)))
    m.update(
        id=name,
        deck=[coords(deck.exterior.coords[:-1])],
        edges=[coords(deck.exterior.coords[:-1])] + [coords(r.coords[:-1]) for r in deck.interiors],
        rails=[coords(r.coords[:-1]) for p in parts(deck.buffer(-0.5)) for r in [p.exterior] + list(p.interiors)],
        blocks=[coords(p.simplify(0.04).exterior.coords[:-1]) for p, _ in solid],
        kinds=[k for _, k in solid],
    )
    with open(os.path.join(OUT, "holdout_%s.json" % name), "w") as f:
        json.dump(m, f, separators=(",", ":"))


def shell():
    """One long spiral road round the Core. The wall between its turns has
    twelve places for a door; four of them are open at a time."""
    pi = math.pi
    pitch, r0, end = 12.0, 16.5, 2.5 * pi
    r = lambda t: r0 + pitch * t / (2 * pi)
    steps = lambda a, b, n, f: [f(a + (b - a) * i / n) for i in range(n + 1)]
    tip = end + 0.62
    wall = Polygon(steps(0, tip, 150, lambda t: polar(r(t) - 4.6, t)) + steps(tip, 0, 150, lambda t: polar(r(t) - 7.4, t)))
    body = Polygon(steps(end - 2 * pi, end, 150, lambda t: polar(r(t) + 6.2, t)))
    pad = polar(r(end) + 3.2, end + 0.3)
    deck = unary_union([body.buffer(0), Point(pad).buffer(9, 16)]).buffer(2, 6).buffer(-2, 6)
    # Where doors can stand, in the order they take turns: each set is spread
    # along the whole road, and the next set's doors are all somewhere else.
    sets = [[1.57, 3.14, 4.71, 6.97], [0.9, 2.47, 4.05, 6.05], [2.02, 3.6, 5.3, 7.55]]
    gaps, doors, plugs = [], [], []
    for row in sets:
        for t in row:
            c = polar(r(t) - 6, t)
            n = (math.cos(t), math.sin(t))
            tg = (-n[1], n[0])
            gaps.append(LineString([(c[0] - n[0] * 4, c[1] - n[1] * 4), (c[0] + n[0] * 4, c[1] + n[1] * 4)]).buffer(2.3, cap_style=2))
            doors.append([(c[0] - tg[0] * 2.3, c[1] - tg[1] * 2.3), (c[0] + tg[0] * 2.3, c[1] + tg[1] * 2.3)])
    for g in gaps:
        plugs.append(wall.intersection(g))
    fixed = rounded(wall.difference(unary_union(gaps)), 0.5)
    walls = []
    for i in range(len(sets)):
        open_gaps = unary_union(gaps[i * 4:i * 4 + 4])
        walls.append([coords(p.simplify(0.04).exterior.coords[:-1]) for p in parts(rounded(wall.difference(open_gaps), 0.6)) if p.area > 1])
    road = [(2.6, -1.6)] + steps(-0.5, -0.1, 4, lambda t: polar(r(t) + t * 7, t)) \
        + steps(0.05, end + 0.3, 90, lambda t: polar(r(t) + max(0, (t - end) / 0.3) * 3.2, t))
    half = road[:len(road) * 55 // 100]
    g = 0.35
    m = dict(
        cores=[[0, 0]], lanes=[coords(road)], lane_w=8,
        pads=[[round(pad[0], 2), round(pad[1], 2), round(pad[0] - math.sin(end + 0.27), 2), round(pad[1] + math.cos(end + 0.27), 2)]],
        towers=[coords([polar(r(t) + 3.1, t)])[0] + [0] for t in (1.25, 2.7, 4.15, 5.6, 7.0)],
        gates=[coords([polar(r(g), g)])[0] + coords([polar(r(g + 0.2), g + 0.2)])[0] + [0]],
        reactors=coords([polar(r(t), t) for t in (1.95, 3.45, 4.9)]),
        spawn=[-5, 1], mids=[[0, round(length(half), 1)]],
        doors=[coords(d) for d in doors], door_sets=[[0, 1, 2, 3], [4, 5, 6, 7], [8, 9, 10, 11]],
        plugs=[coords(parts(p)[0].exterior.coords[:-1]) for p in plugs], set_blocks=walls,
    )
    print("road %.1f m, second landing %.1f m from the Core" % (length(road), length(half)))
    core = (3.5, 0)
    shut = [d for d in doors[:4]]
    far = sets[0][3]
    write("shell", deck, [(rounded(wall.difference(unary_union(gaps[:4])), 0.6), "bone")], m, [
        ("landing to Core", "e", shut, pad, core),
        ("Core to the outermost tower", "v", [], core, polar(r(7.0), 7.0)),
        ("Core to the far door", "v", [], core, polar(r(far), far)),
        ("Core to the middle of the road", "v", [], core, polar(r(pi), pi)),
    ])
    # The pieces of wall that never move, for the drawing (blocks is set 1's).
    path = os.path.join(OUT, "holdout_shell.json")
    d = json.load(open(path))
    d["blocks"] = [coords(p.simplify(0.04).exterior.coords[:-1]) for p in parts(fixed) if p.area > 0.3]
    d["kinds"] = ["bone"] * len(d["blocks"])
    json.dump(d, open(path, "w"), separators=(",", ":"))


if __name__ == "__main__":
    shell()
