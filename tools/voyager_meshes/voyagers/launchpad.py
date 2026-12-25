"""Launchpad, Engage (Star Command): an old launch platform that learned to walk.

Made by Opus 5.6 (Dec 2026): a cut-cornered concrete deck on a steel truss,
with worn hazard edges, yellow railings and a blast plate inside a glowing
launch ring held by four clamps. Four hydraulic legs with bright rods stand on
wide steel feet. A lattice service tower with work floors, pipes and a red
beacon rises at the back left, its swing arm carrying the jump pad; two frosty
propellant tanks stand at the back right; the control cab looks out over the
front right corner. Countdown lamps and an open flame trench face forward, and
four engine bells hang under the deck.
"""

import math

import vm
from vm import Vector, lerp, rot, scl, tr
from voyagers import o6kit as k
from voyagers.b11kit import BLACK, IRON, IRON_I, PAINT, PAINT_I, STEEL, STEEL_I, YELLOW, adder, bolts, flat, stripes

HULL, HULL_S, DARK, DARK_S, SLATE, SLATE_S = "hull+ink", "hull", "trim+ink", "trim", "paint2+ink", "paint2"
RING, TRENCH, VENT, BEACON = "var:_ring_mat", "var:_trench_mat", "var:_vent_mat", "var:_beacon_mat"
Y, WHITE, RUST = "F2BF35", "DEDCD3", "9A4B2C"
FLOOR = rot(x=-90)  # lays an XY outline on the ground, its +Z up


def layer(w, d, c, ys, inset=None):
    """A stacked slab with cut corners: `ys` heights, `inset` per height."""
    inset = inset or [0] * len(ys)
    return k.sweep([(0, y, 0) for y in ys], (1, 0, 0), [k.chamfered(w - 2 * i, d - 2 * i, c) for i in inset])


def rail(add, pts, h=.105, step=.17):
    """A yellow railing along the deck floor."""
    pts = [Vector(p) for p in pts]
    top = [p + Vector((0, h, 0)) for p in pts]
    add(vm.tube(top, .0085, 5), PAINT, color=flat(Y))
    add(vm.tube([p + Vector((0, h * .52, 0)) for p in pts], .0055, 4), PAINT, color=flat(Y))
    posts = []
    for a, b_ in zip(pts, pts[1:]):
        n = max(1, round((b_ - a).length / step))
        posts += [a.lerp(b_, i / n) for i in range(n)]
    posts.append(pts[-1])
    add(vm.merge(*[vm.moved(k.bar(.011, h, .011), tr(p.x, p.y + h / 2, p.z)) for p in posts]), PAINT, color=flat(Y))


# ------------------------------------------------------------------ deck

def deck(b):
    d = b.bone("_deck")
    add = adder(b, d, "_deck")
    W, D, C = 1.55, 1.35, .130
    # Truss under the deck, the slab, a team light all round, the floor plate.
    add(layer(1.30, 1.10, .10, [-.100, -.085, -.010]), DARK, flat=True)
    add(layer(W, D, C, [-.022, -.006, .124, .142], [.016, 0, 0, .016]), HULL, flat=True)
    add(layer(W + .018, D + .018, C, [.012, .044]), "team", flat=True, ao=False)
    add(layer(W + .012, D + .012, C, [.044, .052]), DARK_S, flat=True)
    add(layer(W + .012, D + .012, C, [.004, .012]), DARK_S, flat=True)
    add(layer(W - .11, D - .11, C - .02, [.140, .152, .160], [0, 0, .006]), SLATE_S, flat=True)
    # Hazard paint round the whole edge, on a dark strip.
    top = .1425
    add(layer(W - .036, D - .036, C - .006, [top - .004, top]), DARK_S, flat=True)
    for n, L, m in ((17, W - 2 * C - .02, tr(0, top, D / 2 - .037)), (17, W - 2 * C - .02, rot(y=180) @ tr(0, top, D / 2 - .037)),
                    (14, D - 2 * C - .02, rot(y=90) @ tr(0, top, W / 2 - .037)), (14, D - 2 * C - .02, rot(y=-90) @ tr(0, top, W / 2 - .037))):
        add(stripes(L, .044, n, .006), PAINT, m @ FLOOR, color=flat(Y))
    # Side plates between seams, with bolts.
    for s in (-1, 1):
        for i in range(4):
            z = -.390 + .260 * i
            add(k.block(.020, .062, .225, .005), HULL_S if i % 2 else SLATE_S, tr(s * W / 2, .091, z), flat=True)
        for i in range(5):
            add(k.block(.225, .062, .020, .005), HULL_S if i % 2 else SLATE_S, tr(-.520 + .260 * i, .091, -D / 2), flat=True)
    add(bolts([tr(s * (W / 2 + .010), .091, -.390 + .260 * i + q) @ rot(y=90 * s) for s in (-1, 1) for i in range(4) for q in (-.095, .095)], .009, .007), STEEL)

    # The blast plate and the launch ring.
    c = tr(0, 0, .05)
    add(vm.cylinder(.455, .445, .016, 32), HULL_S, c @ tr(0, .158, 0))
    add(vm.cylinder(.405, .395, .012, 32), DARK_S, c @ tr(0, .170, 0))
    add(vm.moved(vm.torus(.372, .020, 40, 6), scl(1, .75, 1)), RING, c @ tr(0, .184, 0), ao=False)
    add(vm.moved(vm.torus(.120, .010, 24, 5), scl(1, .7, 1)), RING, c @ tr(0, .183, 0), ao=False)
    for i in range(8):
        add(k.bar(.026, .008, .150), RING if i % 2 == 0 else PAINT, c @ rot(y=45 * i) @ tr(0, .183, .245), ao=False, **({} if i % 2 == 0 else {"color": flat(Y)}))
    for i in range(4):
        f = c @ rot(y=45 + 90 * i) @ tr(0, .160, .452)
        # Hold-down clamps.
        add(k.block(.120, .040, .110, .008), DARK_S, f @ tr(0, .016, .020), flat=True)
        add(k.shard([(x * .038, y, z) for x in (-1, 1) for y, z in ((.030, .060), (.030, -.010), (.085, .050), (.092, .000), (.070, -.066), (.052, -.070))], .005), PAINT, f, flat=True, color=flat(Y))
        add(vm.tube([(-.048, .050, .036), (.048, .050, .036)], .013, 7), STEEL, f)

    # Front face: countdown lamps in a dark panel and the open flame trench.
    z = D / 2
    add(k.block(.800, .082, .030, .008), DARK, tr(0, .092, z), flat=True)
    for i in range(4):
        x = -.27 + .18 * i
        add(vm.moved(vm.cylinder(.038, .040, .026, 14, .004), rot(x=90)), STEEL, tr(x, .092, z + .010))
        add(vm.moved(vm.ellipsoid(.029, .029, .016, 12, 6), tr(0, 0, 0)), f"var:_lamps[{i}]", tr(x, .092, z + .037), ao=False)
    for x in (-.36, .36):
        add(vm.moved(stripes(.050, .056, 4, .006), rot()), PAINT, tr(x, .092, z + .016), color=flat(Y))
    add(k.block(1.060, .150, .070, .012), HULL, tr(0, -.070, z - .010), flat=True)
    add(k.block(.960, .096, .060, .006), DARK_S, tr(0, -.074, z + .002), flat=True)
    for i in range(3):
        add(k.bar(.900, .018, .012), TRENCH, tr(0, -.048 - .026 * i, z + .033), ao=False)
    add(vm.merge(*[vm.moved(k.block(.016, .100, .024, .003), tr(-.450 + .100 * i, -.074, z + .034)) for i in range(10)]), IRON, flat=True)
    for x in (-.545, .545):
        add(k.block(.050, .170, .100, .010), PAINT_I, tr(x, -.070, z - .004), flat=True, color=flat(Y))
    # Engine bells under the corners.
    for sx in (-1, 1):
        for sz in (-1, 1):
            f = tr(.45 * sx, -.070, .35 * sz)
            add(vm.lathe([(.050, .050), (.056, .010), (.070, -.010), (.118, -.080), (.106, -.080), (.060, -.012), (.0, -.004)], 16, cap0=False, cap1=False), IRON_I, f)
            add(vm.cylinder(.082, .082, .006, 14), VENT, f @ tr(0, -.052, 0), ao=False)
            add(vm.torus(.074, .010, 14, 5), STEEL, f @ tr(0, -.016, 0))
            # The hip housing over each leg.
            add(k.block(.250, .070, .230, .014), SLATE, tr(.62 * sx, -.050, .52 * sz), flat=True)

    # Pipes along the deck, railings, a control box, a coil of hose.
    y = .172
    add(vm.tube([(-.640, y, -.300), (-.640, y, .150), (-.600, y, .230), (-.520, y, .230)], .016, 7), PAINT_I, color=flat(RUST))
    add(vm.tube([(-.600, y, -.300), (-.600, y, .110), (-.565, y, .180), (-.520, y, .180)], .011, 6), PAINT, color=flat(WHITE))
    add(k.block(.110, .095, .130, .010), SLATE, tr(-.560, .205, .230), flat=True)
    add(k.bar(.060, .010, .070), RING, tr(-.560, .254, .230), ao=False)
    rail(add, [(-.725, .150, .440), (-.725, .150, -.300)])
    rail(add, [(-.360, .150, -.625), (.200, .150, -.625)])
    rail(add, [(.725, .150, .240), (.725, .150, -.180)])
    for r, h in ((.062, .012), (.062, .034), (.058, .054)):
        add(vm.torus(r, .012, 14, 5), PAINT, tr(-.590, .160 + h, .440), color=flat("33302B"))

    # Two propellant tanks at the back right, frosted at the foot.
    for x, z, r, h in ((.560, -.470, .125, .430), (.330, -.500, .092, .330)):
        f = tr(x, .160, z)
        add(vm.cylinder(r + .022, r + .016, .034, 18, .005), DARK, f)
        body = [(r * .55, .034), (r, .075), (r, h - .06), (r * .82, h - .015), (r * .45, h + .015), (.0, h + .022)]
        add(vm.lathe(body, 20), PAINT_I, f, color=k.fade("A9CBD8", WHITE, .06, .26, axis=1))
        add(vm.band(h * .62, h * .62 + .040, r + .005, r + .005, 2, .010, 20), PAINT, f, color=flat("B5432B"))
        add(vm.band(.090, .104, r + .008, r + .008, 2, .014, 20), IRON, f)
        add(vm.band(h - .075, h - .061, r + .008, r + .008, 2, .014, 20), IRON, f)
        add(vm.cylinder(.020, .020, .045, 8, .004), STEEL, f @ tr(0, h + .012, 0))
        add(vm.torus(.030, .006, 12, 4), PAINT, f @ tr(0, h + .050, 0), color=flat("B5432B"))
        for i in range(6):
            add(k.bar(.050, .006, .010), PAINT, f @ rot(y=25) @ tr(0, .110 + i * (h - .20) / 5, r + .012), color=flat(Y))
    add(vm.tube([(.560, .560, -.470), (.480, .600, -.485), (.330, .525, -.500)], .011, 6), STEEL)
    add(vm.tube([(.330, .200, -.400), (.300, .178, -.300), (.250, .176, -.230), (.200, .176, -.190)], .015, 6), PAINT, color=flat(WHITE))


# ------------------------------------------------------------------ cab

def cab(b):
    h = b.bone("head")
    add = adder(b, h, "head")
    # A slanted cabin: wide glass in front, a deep roof, lamps like eyebrows.
    add(k.block(.350, .040, .310, .008), DARK, tr(0, .010, 0), flat=True)
    lower = [(x * w, y, z) for x in (-1, 1) for w, y, z in ((.160, .020, .140), (.160, .020, -.140), (.168, .125, .152), (.160, .125, -.140))]
    add(k.shard(lower, .010), HULL, flat=True)
    upper = [(x * w, y, z) for x in (-1, 1) for w, y, z in ((.160, .120, .145), (.154, .120, -.136), (.150, .262, .176), (.150, .262, -.130))]
    add(k.shard(upper, .008), DARK_S, flat=True)
    # Windows: three panes in front, two on each side.
    tilt = math.degrees(math.atan2(.031, .142))
    for x in (-.098, 0, .098):
        add(k.block(.086, .098, .008, .003), "core", tr(x, .192, .165) @ rot(x=tilt), flat=True, ao=False)
    for s in (-1, 1):
        for z in (.070, -.040):
            add(k.block(.088, .090, .008, .003), "core", tr(.1555 * s, .192, z) @ rot(y=90 * s) @ rot(x=-3), flat=True, ao=False)
    for x in (-.150, -.049, .049, .150):
        add(k.block(.016, .150, .016, .003), HULL_S, tr(x, .190, .168) @ rot(x=tilt), flat=True)
    add(k.block(.372, .036, .370, .010), PAINT_I, tr(0, .278, .014), flat=True, color=flat(Y))
    add(k.block(.300, .026, .280, .008), HULL, tr(0, .306, .0), flat=True)
    # Floodlights under the roof edge, a stripe, a hand rail, the door.
    for x in (-.120, .120):
        add(vm.moved(vm.cylinder(.028, .034, .036, 12, .004), rot(x=90)), DARK, tr(x, .306, .176))
        add(vm.moved(vm.ellipsoid(.027, .027, .010, 10, 5), rot()), "core", tr(x, .306, .212), ao=False)
    add(stripes(.300, .034, 9, .006), PAINT, tr(0, .072, .150) @ rot(x=6), color=flat(Y))
    add(k.block(.100, .180, .012, .004), SLATE_S, tr(-.060, .118, -.140), flat=True)
    add(k.block(.150, .030, .014, .004), "team", tr(.050, .228, -.140), flat=True, ao=False)
    # Dish and whip antenna.
    dish = tr(-.080, .350, -.070) @ rot(x=-35, y=-25)
    add(vm.cylinder(.012, .012, .050, 6), STEEL, tr(-.080, .310, -.070))
    add(vm.lathe([(.006, 0), (.040, .010), (.062, .034), (.056, .034), (.034, .016), (.004, .008)], 14), PAINT_I, dish, color=flat(WHITE))
    add(vm.cylinder(.004, .003, .050, 5), DARK_S, dish)
    add(vm.tube([(.100, .310, -.090), (.104, .520, -.100)], .005, 4, [.006, .003]), DARK_S)
    add(vm.ellipsoid(.011, .011, .011, 8, 5), BEACON, tr(.104, .526, -.100), ao=False)


# ------------------------------------------------------------------ tower

def tower(b):
    d = b.bone("_deck")
    T = tr(-.58, .17, -.48)
    add0 = adder(b, d, "_deck")
    add = lambda bm, role, m=None, **kw: add0(bm, role, T @ (m if m is not None else rot()), **kw)
    add(k.block(.250, .050, .250, .010), DARK, tr(0, .010, 0), flat=True)
    P = .078
    for x in (-P, P):
        for z in (-P, P):
            add(k.block(.032, 1.000, .032, .004), PAINT, tr(x, .510, z), flat=True, color=flat(Y))
    levels = [.045, .285, .525, .765, 1.000]
    braces = []
    for i, (lo, hi) in enumerate(zip(levels, levels[1:])):
        for q in range(4):
            f = rot(y=90 * q)
            p0, p1 = f @ Vector((-P, lo, P)), f @ Vector((P, hi, P))
            if (i + q) % 2:
                p0, p1 = f @ Vector((P, lo, P)), f @ Vector((-P, hi, P))
            braces.append(vm.tube([p0, p1], .0085, 4))
    add(vm.merge(*braces), PAINT, color=flat("D9A62A"))
    # Work floors with a lip, the middle one lit in the team's color.
    for i, y in enumerate(levels[1:4]):
        add(k.block(.230, .018, .230, .004), SLATE, tr(0, y, 0), flat=True)
        if i == 1:
            for q in range(4):
                add(k.bar(.216, .022, .008), "team", rot(y=90 * q) @ tr(0, y + .020, .114), ao=False)
    # Lift shaft and riser pipes up the back.
    add(k.block(.060, .900, .050, .008), SLATE_S, tr(0, .480, 0), flat=True)
    for x, r, c in ((-.040, .015, RUST), (.0, .012, WHITE), (.034, .012, WHITE)):
        add(vm.tube([(x, .020, -.112), (x, .900, -.112), (x, .940, -.080)], r, 6), PAINT, color=flat(c))
    add(k.block(.080, .070, .016, .004), RING, tr(0, .640, .036), flat=True, ao=False)
    # Roof, crane hub and the beacon in its cage.
    add(k.block(.250, .040, .250, .010), HULL, tr(0, 1.022, 0), flat=True)
    add(vm.cylinder(.050, .044, .030, 12, .005), DARK, tr(0, 1.040, 0))
    add(vm.ellipsoid(.044, .052, .044, 12, 8), BEACON, tr(0, 1.092, 0), ao=False)
    for q in range(4):
        add(vm.tube([rot(y=45 + 90 * q) @ Vector(p) for p in ((.050, 1.060, 0), (.058, 1.100, 0), (.040, 1.145, 0), (0, 1.156, 0))], .005, 4), DARK_S)
    add(vm.tube([(.090, 1.040, -.090), (.090, 1.260, -.090)], .006, 5, [.007, .003]), STEEL)

    # Swing arm: a boxed truss with a walkway, hinged on the front right post.
    d = b.bone("_tower_arm")
    add = adder(b, d, "_tower_arm")
    add(vm.cylinder(.036, .036, .110, 10, .005), DARK, tr(0, -.055, 0))
    for y in (-.034, .034):
        for x in (-.028, .028):
            add(k.bar(.013, .013, .600), PAINT, tr(x, y, .310), color=flat(Y))
    zig = []
    for s in (-1, 1):
        for i in range(6):
            z0 = .020 + .100 * i
            zig.append(vm.tube([(.028 * s, -.034 if i % 2 else .034, z0), (.028 * s, .034 if i % 2 else -.034, z0 + .100)], .006, 4))
    add(vm.merge(*zig), PAINT, color=flat("D9A62A"))
    add(k.block(.076, .012, .580, .003), SLATE, tr(0, .044, .320), flat=True)
    add(k.block(.090, .090, .050, .008), PAINT_I, tr(0, 0, .605), flat=True, color=flat("B5432B"))
    add(vm.tube([(-.036, -.044, .040), (-.040, -.070, .200), (-.036, -.052, .340), (-.040, -.076, .480), (-.020, -.046, .590)], .010, 6), PAINT, color=flat("33302B"))
    # The jump pad on its cable.
    d = b.bone("_pad")
    add = adder(b, d, "_pad")
    add(vm.tube([(0, .030, 0), (0, -.200, 0)], .006, 5), IRON)
    for q in range(3):
        add(vm.tube([(0, -.195, 0), rot(y=120 * q) @ Vector((.092, -.290, 0))], .005, 4), IRON)
    add(k.block(.030, .036, .030, .005), PAINT, tr(0, -.200, 0), flat=True, color=flat(Y))
    add(vm.cylinder(.110, .128, .030, 8, .005), DARK, tr(0, -.322, 0))
    add(vm.cylinder(.126, .120, .012, 8), PAINT, tr(0, -.294, 0), color=flat(Y))
    add(vm.torus(.088, .010, 20, 5), RING, tr(0, -.282, 0), ao=False)
    add(vm.cylinder(.050, .050, .006, 12), "team", tr(0, -.284, 0), ao=False)


# ------------------------------------------------------------------ legs

def leg(b, i):
    sx, sz = (-1 if i % 2 == 0 else 1), (1 if i < 2 else -1)
    name = f"_legs[{i}]"
    d = b.bone(name)
    add = adder(b, d, name)
    # The hip knuckle and the cylinder in its square housing.
    add(vm.moved(vm.cylinder(.072, .072, .210, 14, .008), tr(-.105, 0, 0) @ rot(z=-90)), DARK, tr(0, -.040, 0))
    s8 = lambda w: k.chamfered(w, w, w * .26)
    add(k.sweep([(0, y, 0) for y in (-.045, -.070, -.235, -.262)], (1, 0, 0), [s8(.150), s8(.196), s8(.196), s8(.168)]), HULL, flat=True)
    add(vm.cylinder(.074, .074, .110, 16, .006), IRON_I, tr(0, -.365, 0))
    add(vm.band(-.320, -.288, .084, .084, 2, .016, 18), "team", ao=False)
    add(vm.band(-.372, -.350, .084, .084, 2, .020, 18), PAINT, color=flat(Y))
    f = rot(y=90 * sx) @ tr(0, -.155, .100)
    add(k.plate(k.chamfered(.110, .110, .020), .016, .004), PAINT, f, flat=True, color=flat(Y))
    add(stripes(.100, .036, 5, .006), PAINT, f @ tr(0, 0, .010), color=flat(BLACK))
    # A brace ram on the inner side.
    add(vm.tube([(-.080 * sx, -.020, -.070 * sz), (-.088 * sx, -.180, -.086 * sz)], .024, 8), DARK_S)
    add(vm.tube([(-.088 * sx, -.180, -.086 * sz), (-.080 * sx, -.330, -.060 * sz)], .013, 6), STEEL)
    # The rod and the foot, on the piston.
    name = f"_rods[{i}]"
    d = b.bone(name)
    add = adder(b, d, name)
    add(vm.cylinder(.043, .043, .330, 14), STEEL_I, tr(0, -.210, 0))
    add(vm.cylinder(.066, .056, .034, 14, .005), DARK, tr(0, -.222, 0))
    y = -.28
    add(layer(.310, .310, .080, [y, y + .008, y + .036, y + .050], [.006, 0, 0, .020]), IRON_I, flat=True)
    add(layer(.230, .230, .060, [y + .046, y + .070], [0, .030]), DARK_S, flat=True)
    for q in range(4):
        add(k.block(.100, .030, .040, .005), PAINT_I, rot(y=90 * q) @ tr(0, y + .036, .146), flat=True, color=flat(Y))


def build(b: vm.Build):
    deck(b)
    cab(b)
    tower(b)
    for i in range(4):
        leg(b, i)
        b.keep_part(f"_flames[{i}]")
    b.keep_part("_jet")
