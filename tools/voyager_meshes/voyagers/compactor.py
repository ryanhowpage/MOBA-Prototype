"""Compactor, Tank (Kestrel): the trash compactor from Dock Three at Anvil.

Made by Opus 5.6 (Dec 2026): a tall, dented steel hopper in worn yellow-green
paint. The front is two doors with interlocking steel teeth on real hinges;
behind them is an airtight bay with a press plate that slides on four rods. A
brow of five work lamps looks out under a flared funnel with a cube of pressed
scrap in it. Hydraulic arms carry flat pressing plates, short piston legs end
in wide steel-toed feet. On its side is the plate with six strokes, one for
each worker it shut inside when the dock lost its air, and at its back hangs
the can of lamp oil it buys with its wages.
"""

import math
import random

import bmesh
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

INKED, PLAIN = "rgb:FFFFFF+ink", "rgb:FFFFFF"
METAL, METAL_I = "rgb:FFFFFF+metal", "rgb:FFFFFF+metal+ink"
HULL = "hull+ink"

DARK, BLACK, IRON = "3A3C33", "17181A", "5E635F"
STEEL, BRIGHT, CREAM = "9BA0A4", "C4C9CC", "E8E4D2"
BRASS, RUST = "BE8F3E", "7A4A2A"
CORE = "565A53"
DOOR = "CFBF3C"
SCRAP = ("8B5A3C", "5B7280", "A8A49A", "9BA0A4", "74503A", "6C7F78")
C = (0.0, .53, 0.0)  # the middle of the hopper, in the torso's space


def tone(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def grime(low, high, dark=.74, axis=1, base=None):
    """Paint worn dull below `low`, clean above `high`, with a ragged edge."""
    c = k.srgb(base) if base else k.np.ones(3)
    mud = k.np.array([.80, .70, .55])

    def fn(co):
        rag = .04 * math.sin(co.x * 37 + co.z * 21) + .025 * math.sin(co.z * 61 - co.x * 29 + co.y * 13)
        w = smoothstep(low, high, co[axis] + rag)
        return tuple(c * (dark * mud + (1 - dark * mud) * w))
    return fn


class Pen:
    """Adds painted pieces to one bone, in the space of one node."""

    def __init__(self, b, at, bone=None):
        self.b, self.at = b, at
        self.bone = b.bone(at) if bone is None else bone

    def __call__(self, bm, color, local=None, role=PLAIN, flat=True, ao=True):
        color = tone(color) if isinstance(color, str) else color
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=ao, flat=flat, color=color)

    def own(self, bm, local=None, flat=True, color=None, role=HULL, ao=False):
        """Hull paint. Big sheets have no vertices away from their edges, so
        baked shade would darken them whole: they carry painted grime instead."""
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=ao, flat=flat, color=color)

    def lit(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=False, flat=flat)

    def bolts(self, spots, r=.013, color=STEEL, local=None):
        self(vm.merge(*[vm.moved(vm.ellipsoid(r, r, r, 5, 3), tr(*p)) for p in spots]), color, local, METAL, False)


def rod(r, h, segs=12, bevel=0.0):
    """A plain round bar along +Y from 0 to h, with cut rims if `bevel`."""
    c = bevel
    return vm.lathe([(r - c, 0), (r, c), (r, h - c), (r - c, h)] if c else [(r, 0), (r, h)], segs)


def across(r, h, segs=16, bevel=.008):
    """A round pin along X, centered."""
    return vm.moved(rod(r, h, segs, bevel), rot(z=90) @ tr(0, -h * .5, 0))


def prism(poly, t):
    bm = bmesh.new()
    a = [bm.verts.new((x, y, t)) for x, y in poly]
    c = [bm.verts.new((x, y, 0)) for x, y in poly]
    bm.faces.new(a)
    for i in range(len(poly)):
        j = (i + 1) % len(poly)
        bm.faces.new((a[i], c[i], c[j], a[j]))
    return bm


def slants(w, h, n, lean=.45, t=.004, duty=.5):
    """n slanted warning stripes across a w x h strip, facing +Z."""
    p, out = w / n, []
    for i in range(n):
        x = -w / 2 + p * (i + .5 - duty / 2) - lean * h / 2
        pts = [(x, -h / 2), (x + p * duty, -h / 2), (x + p * duty + lean * h, h / 2), (x + lean * h, h / 2)]
        out.append(prism([(min(max(a, -w / 2), w / 2), y) for a, y in pts], t))
    return vm.merge(*out)


def chips(spots, seed, t=.0025):
    """Bare metal where paint has chipped: ragged flat patches, facing +Z.
    `spots` is (x, y, width, height)."""
    rnd, out = random.Random(seed), []
    for x, y, w, h in spots:
        n = 7
        pts = [(x + w * .5 * math.cos(2 * math.pi * i / n) * rnd.uniform(.6, 1.1), y + h * .5 * math.sin(2 * math.pi * i / n) * rnd.uniform(.6, 1.1)) for i in range(n)]
        out.append(prism(pts, t))
    return vm.merge(*out)


def panel(w, h, thick, dents, nx=8, ny=9):
    """A sheet w x h facing +Z with shallow dents (x, y, radius, depth)."""
    rows = []
    for i in range(nx + 1):
        col = []
        for j in range(ny + 1):
            x, y = lerp(-w / 2, w / 2, i / nx), lerp(-h / 2, h / 2, j / ny)
            z = -sum(d * math.exp(-((x - cx) ** 2 + (y - cy) ** 2) / (r * r)) for cx, cy, r, d in dents)
            col.append((x, y, z))
        rows.append(col)
    a, c = k.shell(rows, thick)
    return a


def scrap_cube(size, seed=3, bits=30):
    """Pressed scrap: [(mesh, color)], centered. Blocks shoved flush into a
    cube, each its own metal, with two steel straps round it."""
    rnd = random.Random(seed)
    groups = {}
    groups[CORE] = [k.block(size * .86, size * .86, size * .86, size * .04)]
    for i in range(bits):
        f = i % 3
        side = 1 if (i // 3) % 2 else -1
        u, v = [((i // 6) % 3 - 1) * .30 + rnd.uniform(-.05, .05), ((i // 18) - .5) * .5 + rnd.uniform(-.10, .10)]
        d = [rnd.uniform(.30, .44), rnd.uniform(.30, .50)]
        p, s = [0, 0, 0], [0, 0, 0]
        a, c = [q for q in range(3) if q != f]
        s[f], s[a], s[c] = rnd.uniform(.14, .22), d[0], d[1]
        p[f] = side * (.5 - s[f] / 2 + rnd.uniform(-.02, .03))
        for q, val in ((a, u), (c, v)):
            p[q] = max(-.5 + s[q] / 2, min(.5 - s[q] / 2, val))
        bm = k.block(*[x * size for x in s], size * .022)
        vm.moved(bm, tr(*[x * size for x in p]) @ rot(rnd.uniform(-6, 6), rnd.uniform(-6, 6), rnd.uniform(-6, 6)))
        groups.setdefault(SCRAP[rnd.randrange(len(SCRAP))], []).append(bm)
    return [(vm.merge(*v), c) for c, v in groups.items()]


def straps(size):
    r = size * .515
    ring = [(r, 0, -r), (r, 0, r), (-r, 0, r), (-r, 0, -r)]
    out = []
    for m in (tr(), rot(z=90)):
        for a, c in zip(ring, ring[1:] + ring[:1]):
            mid = (Vector(a) + Vector(c)) / 2
            long_x = abs(a[0] - c[0]) > .01
            out.append(vm.moved(k.block(2 * r + .008 if long_x else .010, size * .09, .010 if long_x else 2 * r + .008, .002), m @ tr(*mid)))
    return vm.merge(*out)


# ---------------------------------------------------------------- hopper

def hopper(b):
    p = Pen(b, "torso")
    dirty = grime(.02, .42)
    # Four walls, a floor and a roof, so the mouth is a real opening.
    p.own(k.block(.96, 1.0, .09, .016), tr(0, .53, -.355), color=grime(-.52, -.10))
    for s in (-1, 1):
        p.own(k.block(.06, 1.0, .72, .014), tr(.450 * s, .53, 0), color=grime(-.52, -.10))
        # The dented side sheet, in a dark frame.
        dents = [(-.10, .22, .10, .022), (.16, -.18, .13, .028), (.02, .02, .07, .012)] if s > 0 else [(.12, .14, .13, .026), (-.14, -.24, .09, .022)]
        m = tr(.500 * s, .53, 0) @ rot(y=90 * s)
        p.own(panel(.66, .94, .022, dents), m, False, grime(-.50, -.05), "hull+ink")
        p(chips([(.27, .40, .07, .05), (-.28, -.38, .08, .10), (.16, -.18, .09, .05), (-.24, .41, .10, .03), (.05, -.44, .16, .03), (.29, -.12, .035, .14)] if s > 0 else
                [(-.28, .38, .06, .09), (.26, -.40, .12, .06), (.12, .14, .07, .05), (-.05, .44, .14, .03), (-.29, -.10, .03, .12)], 5 + s), IRON, m @ tr(0, 0, .001 if s else 0), METAL)
    p.own(k.block(1.02, .15, .78, .018), tr(0, .055, 0), color=grime(-.10, .05))
    p.own(k.block(1.02, .13, .80, .020), tr(0, 1.015, 0))
    # Corner posts and their bolts.
    for x in (-.500, .500):
        p(k.block(.055, .86, .055, .010), DARK, tr(x, .535, -.365), INKED)
    p.bolts([(x * 1.0, y, z) for x in (-.512, .512) for y in (.055, 1.015) for z in (-.30, -.10, .10, .30)], .016)
    # Warning stripes over and under the mouth.
    p(slants(.98, .085, 8), BLACK, tr(0, 1.012, .400))
    p(slants(.98, .085, 8), BLACK, tr(0, .055, .390))

    # The bay: black lining, ribs, sealing gasket round the mouth, lights.
    p(vm.merge(vm.moved(k.bar(.84, .016, .64), tr(0, .138, -.005)), vm.moved(k.bar(.84, .016, .64), tr(0, .942, -.005)),
               vm.moved(k.bar(.84, .80, .016), tr(0, .54, -.304)), *[vm.moved(k.bar(.016, .80, .64), tr(.414 * s, .54, -.005)) for s in (-1, 1)]), "1E2019", None, PLAIN, True)
    p(vm.merge(*[vm.moved(k.bar(.022, .035, .54), tr(.398 * s, y, -.03)) for s in (-1, 1) for y in (.26, .42, .66, .82)]), IRON, None, PLAIN)
    gasket = [(-.418, .150), (.418, .150), (.418, .930), (-.418, .930)]
    p(vm.merge(*[vm.moved(k.bar(w, h, .030), tr(x, y, .335)) for x, y, w, h in ((0, .146, .87, .030), (0, .934, .87, .030), (.424, .54, .030, .80), (-.424, .54, .030, .80))]), BLACK, None, PLAIN)
    for s in (-1, 1):
        p.lit(k.block(.012, .62, .030, .003), "var:_bay_mat", tr(.400 * s, .54, .285))
    p.lit(k.block(.50, .012, .030, .003), "var:_bay_mat", tr(0, .930, .270))

    # Team lights: under the mouth, on both sides, at the back and on the rim.
    p(k.block(.50, .050, .040, .008), DARK, tr(0, -.028, .372), PLAIN)
    p.lit(k.block(.44, .030, .024, .005), "team", tr(0, -.028, .392))
    for s in (-1, 1):
        p(k.block(.022, .070, .30, .005), DARK, tr(.506 * s, .345, .02), PLAIN)
        p.lit(k.block(.018, .040, .26, .004), "team", tr(.516 * s, .345, .02))

    # Left: the plate with six strokes. Right: a dock number and a grab rail.
    m = tr(.512, .70, -.16) @ rot(y=90)
    p(k.block(.20, .15, .012, .004), CREAM, m, PLAIN)
    p(vm.merge(*[vm.moved(k.bar(.010, .080, .006), tr(-.066 + i * .0235 + (.012 if i == 5 else 0), 0, .008) @ rot(z=-4 + (i * 37) % 9)) for i in range(4)],
               vm.moved(k.bar(.108, .010, .006), tr(-.031, 0, .009) @ rot(z=32)), vm.moved(k.bar(.010, .080, .006), tr(.056, 0, .008) @ rot(z=3))), BLACK, m, PLAIN)
    p.bolts([(x, y, .008) for x in (-.086, .086) for y in (-.060, .060)], .007, BRASS, m)
    m = tr(-.512, .70, .16) @ rot(y=-90)
    p(k.block(.20, .15, .012, .004), DARK, m, PLAIN)
    p(vm.merge(*[vm.moved(k.bar(w, h, .006), tr(x, y, .008)) for x, y, w, h in (
        (-.055, .038, .050, .014), (-.055, 0, .044, .014), (-.055, -.038, .050, .014), (-.034, .019, .014, .040), (-.034, -.019, .014, .040),
        (.030, .038, .066, .012), (.030, .010, .066, .010), (.030, -.012, .066, .010), (.030, -.038, .044, .012))]), CREAM, m, PLAIN)
    p(vm.tube([(-.505, .52, -.22), (-.545, .52, -.22), (-.555, .54, -.22), (-.555, .74, -.22), (-.545, .76, -.22), (-.505, .76, -.22)], .012, 7), STEEL, None, METAL, False)


def funnel(b):
    p = Pen(b, "torso")
    z0 = -.04
    # A flared, open funnel: outside, rolled edge, inside.
    bm = bmesh.new()
    loops = []
    for y, hx, hz in ((1.060, .325, .265), (1.100, .335, .272), (1.268, .438, .356), (1.268, .408, .328), (1.090, .300, .238)):
        loops.append([bm.verts.new((x * hx, y, z0 + z * hz)) for x, z in ((1, 1), (1, -1), (-1, -1), (-1, 1))])
    for i in range(5):
        a, c = loops[i], loops[(i + 1) % 5]
        for j in range(4):
            q = (j + 1) % 4
            bm.faces.new((a[j], a[q], c[q], c[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    p.own(k.bevel(bm, .008))
    p(k.bar(.60, .012, .48), BLACK, tr(0, 1.092, z0), PLAIN)
    # Rim angle iron with corner blocks.
    for s in (-1, 1):
        p(k.block(.93, .046, .046, .008), DARK, tr(0, 1.280, z0 + .366 * s), INKED)
        p(k.block(.046, .046, .73, .008), DARK, tr(.448 * s, 1.280, z0), INKED)
        p.lit(k.block(.018, .010, .50, .002), "team", tr(.448 * s, 1.307, z0))
        # Gusset ribs up the flared sides.
        for z in (-.16, .10):
            p.own(vm.slab([(.0, .0), (.100, .175), (.100, .195), (.060, .195), (-.015, .02)], .020, .004, 1), tr(.338 * s, 1.075, z0 + z) @ (rot() if s > 0 else rot(y=180)))
    p.bolts([(x, 1.306, z0 + z) for x in (-.448, .448) for z in (-.33, .33)], .014)
    p.bolts([(x, 1.306, z0 + .366 * s) for x in (-.22, 0, .22) for s in (-1, 1)], .012)
    # The warning beacon's base.
    p(vm.lathe([(.062, 1.075), (.062, 1.094), (.050, 1.104)], 14), DARK, tr(-.435, 0, .290), INKED, False)
    q = Pen(b, "_warn")
    q.lit(vm.lathe([(.040, .012), (.044, .030), (.044, .062), (.036, .082), (.016, .094)], 14), "var:_warn_mat", None, False)
    q(vm.merge(*[vm.moved(k.bar(.010, .070, .010), rot(y=a) @ tr(0, .045, .043)) for a in (0, 120, 240)]), DARK, None, PLAIN)
    q(vm.cylinder(.020, .016, .014, 10), DARK, tr(0, .090, 0), PLAIN, False)


def cube(b):
    p = Pen(b, "_cube")
    for bm, c in scrap_cube(.42, bits=36):
        p(bm, c, None, INKED if c == CORE else PLAIN)
    p(straps(.42), STEEL, None, METAL)


# ---------------------------------------------------------------- doors, ram

SEAM = .47      # hinge to the middle of the mouth
TOP = .455      # half the doors' height
TEETH = 5


def seam(s, inset=0.0):
    """The zigzag where the doors meet, bottom to top, in the left door's
    space: x (from the hinge, toward the middle) and y."""
    out, n = [], TEETH * 2
    for i in range(n + 1):
        y = lerp(-TOP, TOP, i / n)
        out.append((-SEAM + (.042 if i % 2 else -.042) * 1.0, y))
    return [(x + (.005 + inset) * s, y) for x, y in out]


def door(b, name, s):
    p = Pen(b, name)
    # Built as the left door (reaching to -X), then turned over for the right.
    # The zigzag is shared: what is a tooth on one is a gap on the other.
    line = seam(1, .036) if s > 0 else [(-(x + 2 * SEAM), y) for x, y in seam(-1, .036)]
    edge = seam(1) if s > 0 else [(-(x + 2 * SEAM), y) for x, y in seam(-1)]
    f = tr() if s > 0 else vm.scl(-1, 1, 1)
    sheet = [(.004, -TOP)] + [(.004, TOP)] + list(reversed(line))
    # Their own paint, a little cleaner than the body's, so a skin can give the
    # doors another color.
    p(vm.slab(list(reversed(sheet)), .066, .009, 1), grime(-.50, -.12, base=DOOR), f, INKED, ao=False)
    # Steel teeth along the edge, thicker than the sheet and worn bright.
    band = edge + [(x + .020, y) for x, y in reversed(line)]
    p(vm.slab(list(reversed(band)), .088, .008, 1), lambda co: tuple(k.srgb(BRIGHT) * lerp(1.0, .72, smoothstep(-.42, -.34, co.x))), f, METAL_I)
    # A sunk panel with warning slats.
    g = f @ tr(-.215, .010, .034)
    p(vm.slab(k.chamfered(.255, .600, .022), .020, .005, 1), DARK, g, INKED)
    for i in range(5):
        lean = .050
        o = [(-.100, -.030), (.050, -.030), (.100, .030), (-.050, .030)]
        p.own(k.plate(o, .020, .004), g @ tr(0, -.212 + i * .106, .013) @ rot(x=-10), role="hull")
    p.bolts([(x, y, .012) for x in (-.108, .108) for y in (-.275, .275)], .010, STEEL, g)
    # Pull bar.
    p(vm.tube([(-.372, -.17, .030), (-.372, -.17, .075), (-.372, -.145, .088), (-.372, .145, .088), (-.372, .17, .075), (-.372, .17, .030)], .0145, 8), STEEL, f, METAL, False)
    # Hinge barrel with knuckles.
    p(rod(.026, 2 * TOP + .02, 10), STEEL, f @ tr(.010, -TOP - .01, .010), METAL_I, False)
    for y in (-.36, -.12, .12, .36):
        p(rod(.036, .085, 12, .005), DARK, f @ tr(.010, y - .042, .010), PLAIN, False)
        p(k.block(.10, .060, .014, .004), DARK, f @ tr(-.045, y, .036), PLAIN)
    # Bare metal by the edges.
    p(chips([(-.060, -.415, .10, .045), (-.300, -.420, .12, .035), (-.055, .425, .08, .030), (-.330, .400, .06, .07), (-.075, .23, .03, .10)] if s > 0 else
            [(-.090, .420, .13, .035), (-.310, .405, .05, .06), (-.060, -.400, .06, .08), (-.250, -.425, .15, .028), (-.075, -.20, .03, .07)], 11 if s > 0 else 12), IRON, f @ tr(0, 0, .033), METAL)
    # Inside: a rubber face with two braces.
    p(k.block(.34, .78, .016, .004), BLACK, f @ tr(-.215, 0, -.036), PLAIN)
    p(vm.merge(*[vm.moved(k.block(.33, .050, .028, .006), tr(-.215, y, -.046)) for y in (-.25, .25)]), IRON, f, PLAIN)


def ram(b):
    p = Pen(b, "_ram")
    p(k.block(.78, .74, .050, .010), STEEL, None, METAL_I)
    # Blunt studs that bite.
    studs = []
    for i in range(4):
        for j in range(4):
            studs.append(vm.moved(k.block(.085, .036, .085, .008, (.45, .45)), tr(-.27 + .18 * i, -.255 + .17 * j, .040) @ rot(x=90)))
    p(vm.merge(*studs), IRON, None, METAL)
    p(vm.merge(*[vm.moved(k.bar(.74, .020, .008), tr(0, y, .026)) for y in (-.345, .345)]), "C9A21E", None, PLAIN)
    for x in (-.24, .24):
        for y in (-.20, .20):
            p(vm.moved(rod(.030, .315, 10), rot(x=-90)), BRIGHT, tr(x, y, -.02), METAL, False)


# ---------------------------------------------------------------- brow

LAMPS = ((-.290, .042), (-.150, .066), (.010, .044), (.160, .066), (.300, .042))


def brow(b):
    p = Pen(b, "head")
    p(k.shard([(x, y, z) for x, y, z in [(a * .385, h, .040) for a in (-1, 1) for h in (-.082, .070)] + [(a * .350, h, .078) for a in (-1, 1) for h in (-.070, .058)] +
               [(a * .385, h, -.080) for a in (-1, 1) for h in (-.082, .082)]], .010), DARK, None, INKED)
    p(k.block(.60, .10, .10, .008), DARK, tr(0, 0, -.110), PLAIN)
    for i, (x, r) in enumerate(LAMPS):
        m = tr(x, -.004, .070) @ rot(x=90)
        p(vm.lathe([(r + .020, -.02), (r + .022, .028), (r + .012, .040), (r + .002, .040), (r * .98, .020)], 14, cap0=False, cap1=False), STEEL, m, METAL_I, False)
        p(vm.cylinder(r, r, .006, 14), BLACK, m @ tr(0, .010, 0), PLAIN, False)
        p.lit(vm.lathe([(r * .97, .014), (r * .93, .026), (r * .70, .038), (r * .34, .045), (.002, .047)], 14, cap0=False), "var:_lamp_mat", m, False)
        # A hood over each lamp; the two big ones are tipped like lids.
        big = r > .05
        a = [math.radians(lerp(18, 162, j / 8)) for j in range(9)][::2]
        grid = [[((r + .026) * math.cos(q), (r + .026) * math.sin(q), z) for z in (.055, .118 if big else .100)] for q in a]
        out, _ = k.shell(grid, .010)
        tilt = (9 if x < 0 else -9) if big else 0
        p(vm.merge(out, _), DARK, tr(x, -.002, .010) @ rot(x=5, z=tilt), PLAIN, False)
    p.bolts([(x, y, .070) for x in (-.352, .362) for y in (-.050, .045)], .011)
    # Cables back into the funnel.
    for s in (-1, 1):
        p(vm.tube([(.33 * s, .06, -.02), (.34 * s, .105, -.05), (.33 * s, .10, -.12)], .012, 6), BLACK, None, PLAIN, False)


# ---------------------------------------------------------------- back

def engine(b):
    p = Pen(b, "torso")
    p(k.block(.68, .56, .210, .018), DARK, tr(0, .52, -.490), INKED)
    p(k.block(.72, .050, .24, .010), IRON, tr(0, .235, -.485), PLAIN)
    # Louvers over a black grille.
    p(k.bar(.54, .36, .010), BLACK, tr(0, .50, -.596), PLAIN)
    for i in range(6):
        p(k.block(.56, .038, .016, .004), STEEL, tr(0, .345 + .062 * i, -.606) @ rot(x=28), METAL)
    p(vm.merge(*[vm.moved(k.bar(.030, .42, .030), tr(x, .50, -.606)) for x in (-.290, .290)]), IRON, None, PLAIN)
    p(k.block(.46, .046, .024, .006), BLACK, tr(0, .752, -.596), PLAIN)
    p.lit(k.block(.40, .028, .020, .004), "team", tr(0, .752, -.606))
    # Two exhaust stacks with heat shields and rain caps.
    for s in (-1, 1):
        p(vm.tube([(.250 * s, .72, -.500), (.250 * s, .84, -.505), (.250 * s, .93, -.540), (.250 * s, 1.02, -.555), (.250 * s, 1.400, -.555)], .046, 12), STEEL, None, METAL_I, False)
        p(vm.lathe([(.062, 1.330), (.066, 1.338), (.066, 1.405), (.050, 1.412), (.040, 1.380)], 14, cap0=False), DARK, tr(.250 * s, 0, -.555), INKED, False)
        g = [[(.060 * math.sin(a), y, .060 * -math.cos(a)) for y in (1.03, 1.27)] for a in [math.radians(lerp(-80, 80, i / 8)) for i in range(9)]]
        out, back = k.shell(g, .008)
        p(vm.merge(out, back), IRON, tr(.250 * s, 0, -.555), PLAIN, False)
        p(vm.merge(*[vm.moved(k.bar(.040, .012, .006), tr(.250 * s, 1.07 + .04 * i, -.617)) for i in range(5)]), BLACK, None, PLAIN)
        p(k.block(.10, .030, .12, .005), DARK, tr(.250 * s, 1.050, -.475), PLAIN)
        # Hydraulic lines from the engine to the shoulders.
        for d in (0, .045):
            p(vm.tube([(.33 * s, .62 + d, -.47), (.42 * s, .64 + d, -.47), (.50 * s, .70 + d, -.40), (.545 * s, .78 + d, -.24), (.560 * s, .80 + d, -.12)], .017, 7), BLACK, None, PLAIN, False)
    # The can of lamp oil on its hook.
    p(vm.tube([(-.335, .665, -.500), (-.385, .665, -.500), (-.410, .655, -.500), (-.415, .670, -.500)], .008, 6), STEEL, None, METAL, False)
    q = Pen(b, "_can")
    q(vm.tube([(.0, .0, .035), (.0, -.045, .046), (.0, -.080, .040)], .005, 5), STEEL, None, METAL, False)
    q(vm.tube([(.0, .0, .035), (.0, .008, 0), (.0, .0, -.035)], .005, 5), STEEL, None, METAL, False)
    q(vm.tube([(.0, .0, -.035), (.0, -.045, -.046), (.0, -.080, -.040)], .005, 5), STEEL, None, METAL, False)
    q(vm.lathe([(.016, -.050), (.020, -.062), (.048, -.082), (.052, -.092), (.052, -.180), (.048, -.188)], 14), BRASS, None, METAL_I, False)
    q(vm.lathe([(.0535, -.115), (.0545, -.118), (.0545, -.150), (.0535, -.153)], 14, cap0=False, cap1=False), RUST, None, PLAIN, False)
    q(vm.tube([(-.040, -.100, 0), (-.075, -.080, 0), (-.095, -.045, 0)], .008, 6, [.010, .008, .005]), BRASS, None, METAL, False)


# ---------------------------------------------------------------- arms

def arm(b, name, hand, s):
    upper, fore = b.arm(name, -.370)
    u, f = Pen(b, name, upper), Pen(b, name, fore)
    f_ = lambda x, y, z: (x * s, y, z)
    # Shoulder drum with a hub on each side.
    u.own(across(.158, .200, 22, .022), tr(.010 * s, 0, 0), False)
    u(across(.098, .255, 18, .010), DARK, tr(.010 * s, 0, 0), PLAIN, False)
    u(across(.060, .285, 12, .008), STEEL, tr(.010 * s, 0, 0), METAL, False)
    u.bolts([(.115 * s, .125 * math.cos(a), .125 * math.sin(a)) for a in [math.pi * i / 4 for i in range(8)]], .012)
    # Upper arm: a tapered box running out to the elbow.
    u.own(k.shard([f_(*q) for q in ((-.060, -.060, .115), (-.060, -.060, -.115), (.100, -.030, .115), (.100, -.030, -.115),
                                    (.085, -.350, .090), (.085, -.350, -.090), (.245, -.320, .090), (.245, -.320, -.090))], .014), color=grime(-.40, -.16, .72))
    m = tr(.158 * s, -.180, 0) @ rot(z=26 * s) @ rot(y=90 * s)
    u(vm.slab(k.chamfered(.130, .170, .020), .014, .004, 1), DARK, m, PLAIN)
    u(slants(.118, .150, 3, .5, .004), "C9BC2C", m @ tr(0, 0, .006), PLAIN)
    # Hydraulic cylinder behind the arm.
    u(vm.tube([f_(.075, -.060, -.150), f_(.150, -.220, -.150)], .032, 10), DARK, None, PLAIN, False)
    u(vm.tube([f_(.140, -.200, -.150), f_(.190, -.330, -.130)], .017, 8), BRIGHT, None, METAL, False)
    # Elbow.
    e = tr(.180 * s, -.370, 0)
    u(across(.098, .230, 18, .012), STEEL, e, METAL_I, False)
    u(across(.050, .262, 10, .006), DARK, e, PLAIN, False)
    # Forearm: piston core in a painted sleeve.
    f(rod(.064, .26, 14), DARK, tr(.188 * s, -.650, 0), PLAIN, False)
    f.own(k.shard([f_(.188 + x, y, z) for x, y, z in [(a * .092, -.430, c * .080) for a in (-1, 1) for c in (-1, 1)] +
                   [(a * .118, -.490, c * .110) for a in (-1, 1) for c in (-1, 1)] + [(a * .108, -.590, c * .100) for a in (-1, 1) for c in (-1, 1)]], .012), color=grime(-.64, -.46, .7))
    f(across(.022, .26, 8, .004), STEEL, tr(.188 * s, -.510, .0), METAL, False)
    f(k.block(.060, .100, .012, .004), DARK, tr(.188 * s, -.530, .108) @ rot(x=6), PLAIN)
    # Two loose hoses from the elbow to the wrist.
    for x, z in ((.100, -.115), (.275, -.115)):
        f(vm.tube([f_(x, -.385, -.075), f_(x + (.035 if x > .2 else -.035), -.440, z - .020), f_(x + (.045 if x > .2 else -.045), -.540, z - .025), f_(x + (.010 if x > .2 else -.010), -.630, z + .040), f_(.188 + (.05 if x > .2 else -.05), -.660, -.03)], .015, 7), BLACK, None, PLAIN, False)
    # Pressing plate.
    h = Pen(b, hand)
    h(vm.lathe([(.078, .035), (.086, .020), (.086, -.010), (.070, -.022)], 16), STEEL, None, METAL_I, False)
    h.own(k.shard([(a * w, y, z) for a in (-1, 1) for w, y, z in ((.150, -.005, -.055), (.150, -.005, .045), (.190, -.050, -.065), (.190, -.050, .050), (.190, -.330, -.060), (.190, -.330, .050), (.170, -.345, -.050), (.170, -.345, .045), (.110, -.10, -.095), (.110, -.28, -.090))], .012),
          color=grime(-.36, -.16, .75))
    h(k.block(.318, .285, .040, .010), lambda co: tuple(k.srgb(BRIGHT) * lerp(.78, 1.0, smoothstep(-.2, .16, co.y + .05 * math.sin(co.x * 30)))), tr(0, -.180, .064), METAL_I)
    h(k.block(.230, .034, .012, .003), BLACK, tr(0, -.080, .084), PLAIN)
    h(vm.merge(*[vm.moved(k.bar(.250, .008, .006), tr(0, y, .085)) for y in (-.150, -.200, -.250, -.300)]), IRON, None, PLAIN)
    # Three blunt fingers, two joints each, curling a little over the plate.
    for i in (-1, 0, 1):
        x = i * .122
        h(k.block(.100, .100, .094, .014), IRON, tr(x, -.372, .010) @ rot(x=-12), INKED)
        h(k.block(.092, .086, .080, .016), STEEL, tr(x, -.445, .040) @ rot(x=-34), METAL_I)
    h(across(.024, .372, 8, .004), DARK, tr(0, -.336, -.006), PLAIN, False)
    # Back of the hand: a ram and two bolts.
    h(vm.cylinder(.036, .030, .100, 10), DARK, tr(0, -.09, -.086) @ rot(x=6), PLAIN, False)
    h.bolts([(x, y, -.066) for x in (-.150, .150) for y in (-.09, -.29)], .014)


# ---------------------------------------------------------------- legs

def pelvis(b):
    p = Pen(b, "hips")
    p(k.block(.70, .10, .46, .014), DARK, tr(0, -.040, 0), INKED)
    p(vm.lathe([(.20, -.06), (.20, .02)], 20), BLACK, None, PLAIN, False)


def leg(b, name, foot, s):
    thigh, shin = b.leg(name, -.200, -.420)
    u, f = Pen(b, name, thigh), Pen(b, name, shin)
    u(across(.130, .200, 18, .012), DARK, tr(0, -.040, 0), INKED, False)
    u(across(.070, .230, 10, .006), STEEL, tr(0, -.040, 0), METAL, False)
    u(k.shard([(a * w, y, c * d) for a in (-1, 1) for c in (-1, 1) for w, y, d in ((.105, -.060, .110), (.120, -.120, .135), (.110, -.215, .120))], .012), DARK, None, INKED)
    u.own(k.block(.150, .100, .024, .008), tr(0, -.145, .132) @ rot(x=-4), color=grime(-.2, 0, .7))
    u.bolts([(x, -.145, .148) for x in (-.055, .055)], .011)
    # Piston shin with a dust boot, and two struts.
    f(vm.lathe([(.090, -.190), (.072, -.205), (.088, -.220), (.070, -.235), (.080, -.250), (.060, -.262)], 16), BLACK, None, PLAIN, False)
    f(rod(.060, .190, 14), STEEL, tr(0, -.430, 0), METAL_I, False)
    for x in (-.090, .090):
        f(vm.tube([(x, -.215, -.080), (x, -.330, -.092)], .026, 8), DARK, None, PLAIN, False)
        f(vm.tube([(x, -.320, -.091), (x, -.440, -.100)], .014, 7), BRIGHT, None, METAL, False)
    # Wide foot on its own ankle.
    g = Pen(b, foot)
    g(across(.050, .190, 12, .006), DARK, tr(0, -.010, 0), PLAIN, False)
    g.own(k.shard([(a * w, y, z) for a in (-1, 1) for w, y, z in ((.150, -.118, -.175), (.150, -.118, .220), (.155, -.085, -.170), (.155, -.085, .205), (.110, .005, -.120), (.110, .005, .085), (.128, -.040, .180))], .012), color=grime(-.14, -.02, .6))
    g(vm.moved(vm.slab([(-.160, -.185), (.160, -.185), (.164, .235), (-.164, .235)], .030, .006, 1), rot(x=90)), BLACK, tr(0, -.125, 0), INKED)
    for x in (-.106, 0, .106):
        g(k.block(.090, .078, .070, .014), STEEL, tr(x, -.092, .226), METAL_I)
    g(slants(.210, .044, 4, .4, .004), BLACK, tr(0, -.022, .146) @ rot(x=-62), PLAIN)


def build(b: vm.Build):
    pelvis(b)
    hopper(b)
    funnel(b)
    cube(b)
    ram(b)
    engine(b)
    brow(b)
    door(b, "_door_l", 1)
    door(b, "_door_r", -1)
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    leg(b, "leg_l", "_foot_l", 1)
    leg(b, "leg_r", "_foot_r", -1)
