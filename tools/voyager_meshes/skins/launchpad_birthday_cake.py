"""Birthday Cake (Dock): Launchpad.

The deck is a layer cake with a ribbon round it and cream piped along the edge,
the tower a bundle of striped candles, the tanks two cupcakes, the cab a gift
box with a lit window in every side, and each leg a cake stand.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _desert as desert
from skins import _islands as isle
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

RING, TRENCH, VENT, BEACON = "var:_ring_mat", "var:_trench_mat", "var:_vent_mat", "var:_beacon_mat"
SPOTS = [(-.62, .52), (.62, .52), (-.62, -.52), (.62, -.52)]
CREAM, BUTTER, PINK, ROSE, JAM = "FFF4DE", "FFD98C", "F79DB8", "E56C93", "C8406A"
SPONGE, CRUST, CHOCO, MINT, CHINA = "F4C671", "C98A3E", "6B3A24", "9FE0C6", "FFFDF6"
SPRINKLES = ("FFD23F", "7FD8C8", "FF8FB4", "FFFFFF", "B79CF0")
N = 5.0


def crumbs(co):
    return isle.mix(CRUST, SPONGE, .30 + .8 * isle.cloud(co, 24, 3))


def dollop(r, h, turns=6):
    """A swirl of piped cream, standing on y 0."""
    rows = []
    for y, q in ((0, .92), (.20, 1.0), (.48, .74), (.76, .38), (1.0, .02)):
        rows.append((q, y))
    grid = []
    m = turns * 2
    for i in range(m + 1):
        col = []
        for q, y in rows:
            a = 2 * math.pi * i / m + y * 1.5
            s = q * r * (1.0 if i % 2 else .80)
            col.append(Vector((math.sin(a) * s, y * h, math.cos(a) * s)))
        grid.append(col)
    return k.shell(grid, .002)[0]


def candle(pen, h, r, wind, color, m, segs=12):
    """A cream candle along +Y with a stripe of `color` winding round it."""
    pen.add(vm.cylinder(r, r, h, segs), CREAM + "b", m)
    isle.plain(pen, isle.winding(h, r, wind * h, .55, 2, .0025, 9), color, m, ao=False)


def cake(s):
    p = s.on("_deck")
    slab = lambda w, d, ys, inset=None, n=N, segs=48: vm.loft([(y, w / 2 - i, d / 2 - i, n) for y, i in zip(ys, inset or [0] * len(ys))], segs, 0.0, 0.0)
    # The board it stands on, gold with a paper lace edge.
    p.add(slab(1.51, 1.31, [-.140, -.132, -.112], [.012, 0, 0]), "E8B84A" + "m")
    for o, _ in isle.march(.752, .652, N, 52):
        isle.plain(p, vm.cylinder(.034, .034, .008, 8), CHINA, tr(o.x, -.112, o.z), ao=False)
    # Three layers of sponge with jam and cream between.
    p.add(slab(1.43, 1.23, [-.104, -.096, -.040, -.034], [.010, 0, 0, .008]), crumbs)
    p.add(slab(1.45, 1.25, [-.040, -.030, -.020], [.008, 0, .008]), JAM + "n")
    p.add(slab(1.455, 1.255, [-.022, -.010, .002], [.010, 0, .010]), CREAM)
    p.add(slab(1.43, 1.23, [.000, .010, .074, .082], [.010, 0, 0, .008]), crumbs)
    # The team's ribbon, tied round the middle.
    p.add(slab(1.462, 1.262, [.026, .050]), "team")
    # Icing over the top, running down in drips.
    p.add(slab(1.49, 1.29, [.078, .092, .140, .158, .166], [.012, 0, 0, .014, .040]), PINK)
    rnd = random.Random(5)
    p.add(slab(1.415, 1.215, [.150, .1675]), "FFB3C9b", flat=True, ao=False)
    for o, way in isle.march(.738, .638, N, 46):
        ln = rnd.choice((.020, .035, .060))
        w = rnd.uniform(.020, .030)
        p.add(vm.loft([(.120, w * 1.35, .018, 2.0), (.085, w, .018, 2.0), (.085 - ln, w * .92, .019, 2.0), (.070 - ln, w * .6, .012, 2.0)], 8, .4, .6), PINK, isle.facing(o, way))
    # Cream piped along the edge, a cherry or a sweet on every fourth.
    for i, (o, _) in enumerate(isle.march(.680, .580, N, 36, .5)):
        if (o - Vector((-.60, 0, -.50))).length < .13 or (o - Vector((.56, 0, .46))).length < .18:
            continue
        p.add(dollop(.058, .072), CREAM + "b", tr(o.x, .160, o.z))
        if i % 4 == 1:
            p.add(vm.ellipsoid(.026, .026, .026, 9, 6), JAM, tr(o.x, .236, o.z))
    # The launch ring is a big biscuit, iced with light.
    c = tr(0, 0, .05)
    p.add(vm.lathe([(.440, .155), (.452, .164), (.446, .174), (.001, .176)], 40), lambda co: isle.mix("D9984A", "F6D08C", isle.cloud(co, 14, 1)), c)
    for i in range(30):
        q = c @ rot(y=12 * i) @ tr(0, .168, .448)
        isle.plain(p, vm.ellipsoid(.022, .012, .020, 7, 4), "F6D08C", q)
    p.add(vm.moved(vm.torus(.372, .020, 40, 6), scl(1, .7, 1)), RING, c @ tr(0, .180, 0))
    p.add(vm.moved(vm.torus(.110, .012, 24, 5), scl(1, .7, 1)), RING, c @ tr(0, .179, 0))
    for i in range(8):
        p.add(vm.tube([(0, .178, .150), (0, .180, .32)], .012, 6), RING if i % 2 == 0 else CREAM, c @ rot(y=45 * i))
    bits = {}
    for i in range(70):
        a, r = rnd.uniform(0, 6.28), rnd.uniform(.15, .34) if i < 34 else 0
        x, z = (math.sin(a) * r, .05 + math.cos(a) * r) if r else (rnd.uniform(-.62, .62), rnd.uniform(-.52, .52))
        if not r and math.hypot(x, z - .05) < .47:
            continue
        bits.setdefault(SPRINKLES[i % 5], []).append(vm.moved(k.bar(.030, .010, .010), tr(x, .180 if r else .170, z) @ rot(y=rnd.uniform(0, 180))))
    for col, b in bits.items():
        isle.plain(p, vm.merge(*b), col, ao=False)
    # Four sweets in front light up one by one.
    for i, x in enumerate((-.30, -.10, .10, .30)):
        p.add(vm.moved(dollop(.056, .040), rot(x=90)), CREAM, tr(x, .096, .640))
        p.add(vm.ellipsoid(.034, .034, .028, 12, 7), "var:_lamps[%d]" % i, tr(x, .096, .682))
    for i in range(3):
        p.add(k.bar(.90, .012, .012), TRENCH, tr(0, -.056 - .018 * i, .617))
    for x in (-.45, .45):
        for z in (-.35, .35):
            p.add(vm.lathe([(.060, 0), (.100, -.010), (.112, -.040), (.094, -.052)], 14, cap0=False, cap1=False), CHINA, tr(x, -.136, z))
            p.add(vm.cylinder(.090, .090, .006, 14), VENT, tr(x, -.182, z))


def candles(s):
    p = s.on("_deck")
    o = tr(-.58, .155, -.48)
    p.add(dollop(.150, .050, 9), CREAM, o)
    for x, z, h, r, cols in ((0, 0, .960, .052, (CREAM, ROSE)), (.080, .030, .560, .032, (CREAM, "FFC23F")), (-.070, .050, .430, .032, (CREAM, "62C8B4")), (-.020, -.085, .660, .032, (CREAM, "A98AE8")), (.030, .095, .300, .030, (CREAM, "FF9A4A"))):
        candle(p, h, r, 6.0 if r > .04 else 9.0, cols[1], o @ tr(x, 0, z))
        if r < .04:
            # Wax, a wick and a flame.
            p.add(vm.lathe([(r * 1.02, h - .012), (r * 1.08, h + .002), (.004, h + .010)], 10), CREAM, o @ tr(x, 0, z))
            isle.plain(p, vm.tube([(x, h, z), (x, h + .034, z)], .004, 4), "3A2418", o)
            p.add(vm.lathe([(.001, 0), (.013, .014), (.010, .030), (.001, .056)], 8), "FFC24Ag", o @ tr(x, h + .026, z))
    # A ribbon of light round the bundle.
    p.add(vm.band(.265, .305, .125, .130, 2, .020, 22), "team", o)
    p.add(vm.lathe([(.060, .950), (.092, .962), (.090, .978), (.052, .990)], 16), CHINA, o)
    p.add(vm.lathe([(.001, 0), (.034, .034), (.026, .072), (.001, .130)], 10), BEACON, o @ tr(0, .990, 0))
    # A candy cane swings the plate out.
    a = s.on("_tower_arm")
    candle(a, .60, .025, 12, ROSE, rot(x=90), 10)
    a.add(vm.cylinder(.036, .036, .090, 12, .006), "E8B84Am", tr(0, -.045, 0))
    a.add(vm.ellipsoid(.034, .034, .034, 10, 7), "E8B84Am", tr(0, 0, .605))
    d = s.on("_pad")
    d.add(vm.tube([(0, .02, 0), (0, -.195, 0)], .006, 5), "E8B84Am")
    for q in range(3):
        d.add(vm.tube([(0, -.190, 0), rot(y=120 * q) @ Vector((.098, -.286, 0))], .005, 4), "E8B84Am")
    d.add(dollop(.030, .034, 5), ROSE, tr(0, -.198, 0))
    # A doughnut to stand on.
    d.add(vm.moved(vm.torus(.078, .044, 20, 8), scl(1, .62, 1)), SPONGE, tr(0, -.312, 0))
    d.add(vm.moved(vm.torus(.078, .046, 20, 8), scl(1, .52, 1)), PINK, tr(0, -.304, 0))
    d.add(vm.torus(.088, .009, 20, 5), RING, tr(0, -.281, 0))
    d.add(vm.cylinder(.040, .040, .006, 12), "team", tr(0, -.290, 0))


def cupcakes(s):
    p = s.on("_deck")
    for x, z, r, base in ((.545, -.440, .125, CHOCO), (.310, -.485, .098, ROSE)):
        m = tr(x, .158, z)
        n = 16
        grid = [[Vector((math.sin(2 * math.pi * i / n) * q * (1 if i % 2 else .90), y, math.cos(2 * math.pi * i / n) * q * (1 if i % 2 else .90))) for q, y in ((r * .74, 0), (r * 1.02, r * 1.05))] for i in range(n + 1)]
        p.add(k.shell(grid, .006)[0], base, m, flat=True)
        for j, (q, y, c) in enumerate(((1.12, 1.05, CREAM), (.88, 1.42, CREAM), (.60, 1.75, CREAM))):
            p.add(dollop(r * q, r * .62, 8), c if base == CHOCO else BUTTER, m @ tr(0, r * y, 0) @ rot(y=30 * j))
        p.add(vm.ellipsoid(r * .26, r * .26, r * .26, 12, 8), JAM, m @ tr(0, r * 2.34, 0))
        p.add(vm.tube([m @ Vector((0, r * 2.55, 0)), m @ Vector((r * .16, r * 2.85, 0)), m @ Vector((r * .40, r * 3.0, 0))], .005, 4), "5E7A32")
        rnd, bits = random.Random(int(r * 1000)), {}
        for i in range(16):
            a, q = rnd.uniform(0, 6.28), rnd.uniform(.75, 1.0)
            bits.setdefault(SPRINKLES[i % 5], []).append(vm.moved(k.bar(.022, .008, .008), m @ tr(math.sin(a) * r * q, r * 1.42 + rnd.uniform(-.01, .02), math.cos(a) * r * q) @ rot(y=rnd.uniform(0, 180), z=20)))
        for col, b in bits.items():
            isle.plain(p, vm.merge(*b), col, ao=False)


def gift(s):
    h = s.on("head")
    h.add(k.block(.300, .230, .270, .012), BUTTER, tr(0, .115, 0), flat=True)
    # Dots on the paper, a lit window behind the ribbon in each side.
    for q in range(4):
        m = rot(y=90 * q) @ tr(0, .115, .136 if q % 2 == 0 else .151)
        for sx in (-1, 1):
            h.add(k.block(.080, .110, .010, .004), CREAM, m @ tr(.075 * sx, .010, 0), flat=True)
            h.add(k.bar(.062, .092, .014), "core", m @ tr(.075 * sx, .010, 0))
        h.add(k.block(.044, .232, .014, .003), ROSE, m, flat=True)
        for x, y in ((-.115, -.075), (.115, -.075), (-.045, -.085), (.045, -.085)):
            isle.plain(h, vm.moved(vm.cylinder(.010, .010, .004, 8), rot(x=90)), CREAM, m @ tr(x, y, 0), ao=False)
    h.add(k.block(.330, .062, .300, .012), PINK, tr(0, .250, 0), flat=True)
    h.add(k.block(.334, .064, .046, .004), ROSE, tr(0, .251, 0), flat=True)
    h.add(k.block(.046, .064, .304, .004), ROSE, tr(0, .251, 0), flat=True)
    h.add(k.block(.150, .034, .014, .004), "team", tr(0, .250, -.153), flat=True)
    # A fat bow.
    for q in (-1, 1):
        loop = isle.smooth([(0, 0, 0), (q * .065, .055, .012), (q * .125, .040, .0), (q * .110, -.004, -.012), (0, 0, 0)], 4)
        grid = [[v + Vector((0, 0, z)) for z in (-.026, .026)] for v in loop]
        h.add(vm.merge(*k.shell(grid, .008)), ROSE, tr(0, .285, 0) @ rot(y=35), flat=False)
        h.add(vm.merge(*k.shell(grid, .008)), JAM, tr(0, .283, 0) @ rot(y=125) @ scl(.86, .86, .86))
    h.add(vm.ellipsoid(.030, .026, .030, 10, 7), ROSE, tr(0, .298, 0))


def stands(s):
    """Each leg is a china cake stand with a lace foot."""
    for i, (x, z) in enumerate(SPOTS):
        p, q = s.on("_legs[%d]" % i), s.on("_rods[%d]" % i)
        p.add(vm.lathe([(.120, -.115), (.150, -.100), (.146, -.086), (.050, -.082)], 20), CHINA)
        for j in range(12):
            isle.plain(p, vm.ellipsoid(.022, .016, .022, 7, 4), PINK, rot(y=30 * j) @ tr(0, -.096, .142))
        p.add(vm.lathe([(.040, -.340), (.058, -.315), (.040, -.270), (.056, -.225), (.082, -.190), (.060, -.155), (.078, -.110)], 16), CHINA)
        p.add(vm.band(-.236, -.206, .086, .086, 2, .016, 20), "team")
        p.add(vm.torus(.052, .010, 16, 5), "E8B84Am", tr(0, -.318, 0))
        q.add(vm.lathe([(.120, -.232), (.092, -.205), (.056, -.165), (.040, -.100), (.050, -.050), (.040, .020)], 16), CHINA)
        q.add(vm.torus(.050, .010, 16, 5), "E8B84Am", tr(0, -.050, 0))
        q.add(vm.lathe([(.152, -.280), (.158, -.262), (.146, -.244), (.100, -.226)], 20), CHINA)
        for j in range(12):
            isle.plain(q, vm.ellipsoid(.022, .012, .022, 7, 4), ROSE, rot(y=30 * j + 15) @ tr(0, -.256, .150))


def build(b):
    s = Skin(b, __file__)
    s.body(keep=["none"])
    cake(s)
    candles(s)
    cupcakes(s)
    gift(s)
    stands(s)
    desert.slim(b, 24600)
