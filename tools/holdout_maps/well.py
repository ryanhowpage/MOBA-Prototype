"""The Well's layout (data/holdout_well.json): a round deck above a black hole,
the Core in the middle and three bridges out to the landings. Run it after
changing a number here, then bake the walking graphs (see layouts.py):

    python3 tools/holdout_maps/well.py

Angles are degrees round the Core, 0 to the right and growing clockwise on the
screen; every distance is meters from the Core.
"""
import math

from shapely.affinity import rotate
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union

from layouts import coords, parts, polar, rounded, write

# The right, lower and upper bridge, in the order they open.
ANGLES = [0, 120, 240]
DISC, PLAZA, BLOCKS = 37, 13, 20
LANE_W, BRIDGE_W, GATE_W = 9, 13, 10
PAD_AT, PAD_R = 63, 9
# The part of a bridge that folds down. The rest of it is fixed to either side.
SPAN = (38.5, 53.5)
GATE, INNER, OUTER = 16.5, 25, 36.2
SWITCH, SLING_CORE, SLING_HEAD, LANDS_AT = (33.0, 6.6), 8.6, (32.4, -6.9), 30.4


def at(r, a, side=0.0):
    """`r` out along angle `a`, `side` across it."""
    x, z = polar(r, math.radians(a))
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    return (x - s * side, z + c * side)


def ray(a, r0, r1, w):
    return LineString([at(r0, a), at(r1, a)]).buffer(w / 2, cap_style=2)


def box(a, r, w, d):
    return rotate(rounded(Polygon([(r - d / 2, -w / 2), (r + d / 2, -w / 2), (r + d / 2, w / 2), (r - d / 2, w / 2)])), a, origin=(0, 0))


def well():
    core = Point(0, 0)
    deck = unary_union([core.buffer(DISC, 24)] + [ray(a, 20, PAD_AT, BRIDGE_W) for a in ANGLES]
                       + [Point(at(PAD_AT, a)).buffer(PAD_R, 12) for a in ANGLES]).buffer(2, 6).buffer(-2, 6).simplify(0.06)
    ring = core.buffer(BLOCKS, 32).difference(core.buffer(PLAZA, 32)).difference(unary_union([ray(a, 0, 40, GATE_W) for a in ANGLES]))
    blocks = [(g, "hull") for g in parts(ring.buffer(-0.9).buffer(0.9, 4))]
    for a in ANGLES:
        blocks += [(box(a + 60 + s * 23.5, 31, 3.2, 5.2), "crate") for s in (-1, 1)]
    # The deck without the folding parts: the disc, then each landing.
    fixed = sorted(parts(deck.difference(unary_union([ray(a, SPAN[0], SPAN[1], 40) for a in ANGLES]))), key=lambda g: -g.area)
    fixed = [fixed[0]] + [next(g for g in fixed[1:] if g.contains(Point(at(PAD_AT, a)))) for a in ANGLES]
    xz = lambda p: coords([p])[0]
    slings = [xz(at(SLING_CORE, a + 27)) + xz(at(LANDS_AT, a)) + [i] for i, a in enumerate(ANGLES)]
    # From a bridge to the one before it, the side its pad is on.
    slings += [xz(at(SLING_HEAD[0], a, SLING_HEAD[1])) + xz(at(LANDS_AT, ANGLES[i - 1])) + [(i - 1) % 3] for i, a in enumerate(ANGLES)]
    m = dict(
        cores=[[0, 0]], lanes=[coords([at(4, a), at(PAD_AT, a)]) for a in ANGLES], lane_w=LANE_W,
        pads=[xz(at(PAD_AT, a)) + xz(at(PAD_AT - 1, a)) for a in ANGLES],
        towers=[xz(at(r, a)) + [t] for a in ANGLES for r, t in ((OUTER, 0), (INNER, 1))],
        gates=[xz(at(GATE, a)) + xz(at(GATE + 5, a)) + [i] for i, a in enumerate(ANGLES)],
        reactors=coords([at(28.5, a + 60) for a in ANGLES]), spawn=[-5.5, 0],
        angles=ANGLES, span=list(SPAN), bridge_w=BRIDGE_W, disc=DISC, plaza=PLAZA,
        switches=[xz(at(SWITCH[0], a, SWITCH[1])) for a in ANGLES], slings=slings,
        pieces=[coords(g.exterior.coords[:-1]) for g in fixed],
    )
    write("well", deck, blocks, m, [
        ("landing to Core", "e", [], at(PAD_AT, 0), (3, 0)),
        ("landing to the outer tower", "e", [], at(PAD_AT, 0), at(OUTER + 2, 0)),
        ("Core to the outer tower", "v", [], (3, 0), at(OUTER - 2, 0)),
        ("one bridge to the next", "v", [], at(OUTER - 2, 0), at(OUTER - 2, 120)),
        ("Core to the Reactor", "v", [], (3, 0), at(28.5, 60)),
        ("outer tower to its switch", "v", [], at(OUTER - 2, 0), at(SWITCH[0] - 1.5, 0, SWITCH[1])),
    ])


if __name__ == "__main__":
    well()
