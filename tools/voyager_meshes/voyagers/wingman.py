"""Wingman, Warden / Marksman (Corsa): a pilot in a stubby one-seat racer.

Made by Opus 5.6 (Dec 2026): a cream teardrop hull with a burnt-orange nose
cone, a checkered band and pinstripes; short swept wings with the number 2 and
team lights on the tip pods; one gun slung under each wing; two orange engine
pods with steel nozzles; a tail fin; foil canisters and two hover vents on the
belly. He sits half out of the cockpit behind a small windscreen: orange
flight suit, harness, sealed helmet with a black visor and an oxygen box, and
a cream scarf with two loose tails.

Written in the model's own space (+Z is the nose, +X his left); `part` moves a
piece into the node it belongs to. The arms are built along their own bones.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, scl, tr
from voyagers import o6kit as k
from voyagers.b11kit import PAINT, PAINT_I, along, bolts, flat

CREAM, CREAM_S, ORANGE, ORANGE_S, DARK, DARK_S = "hull+ink", "hull", "paint2+ink", "paint2", "trim+ink", "trim"
STEEL, STEEL_I = "rgb:A7ADB6+metal", "rgb:A7ADB6+metal+ink"
JET, HOVER, TEAM = "var:_jet_mat", "var:_hover_mat", "team"
BLACK, SUIT, SUIT_D, LEATHER, LEATHER_D, SCARF, GLASS, GLINT, GLOVE = (
    "15171B", "A9491A", "7E3413", "4A2F20", "33201A", "F4EFE2", "A9D6EA", "EAF6FC", "2B2725")
N = 2.3  # squareness of the hull's cross section

# ------------------------------------------------------------------ hull shape
# (z, half width, half height, center height), tail to nose.
HULL = [(-1.05, .120, .120, 1.040), (-.92, .172, .168, 1.036), (-.72, .245, .232, 1.026), (-.45, .335, .305, 1.004), (-.10, .402, .352, .984),
        (.22, .418, .364, .968), (.50, .392, .346, .957), (.72, .330, .294, .951), (.90, .238, .216, .950)]


def smooth(n):
    return [tuple(v) for v in along([Vector(r) for r in HULL], n)]


FINE = smooth(64)


def hull_at(z):
    zs = [r[0] for r in FINE]
    return [float(np.interp(z, zs, [r[i] for r in FINE])) for i in (1, 2, 3)]


def on_hull(deg, z, lift=0.0):
    """A point on the hull (0 his left side, 90 the top) and its normal."""
    def p(a, zz):
        rx, ry, cy = hull_at(zz)
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        return Vector((rx * math.copysign(abs(c) ** (2 / N), c), cy + ry * math.copysign(abs(s) ** (2 / N), s), zz))
    q = p(deg, z)
    n = (p(deg + 1.5, z) - p(deg - 1.5, z)).cross(p(deg, min(z + .01, .9)) - p(deg, max(z - .01, -1.05)))
    n.normalize()
    out = Vector((q.x, q.y - hull_at(z)[2], 0))
    if n.dot(out) < 0:
        n = -n
    return q + n * lift, n


def skin(a0, a1, z0, z1, lift=.006, thick=.010, cols=6, rows=2):
    """A panel lying on the hull between two angles and two stations."""
    g = [[on_hull(lerp(a0, a1, i / (cols - 1)), lerp(z0, z1, j / (rows - 1)), lift)[0] for j in range(rows)] for i in range(cols)]
    return k.shell(g, thick)[0]


def ring(z0, z1, lift=.006, thick=.012, cols=28):
    return skin(-180, 180, z0, z1, lift, thick, cols, 2)


def across(profile, segs=20, cap0=True, cap1=True):
    """A lathe along +Z from (radius, z) points."""
    return vm.moved(vm.lathe(profile, segs, cap0, cap1), rot(x=90))


def digit(w, h, t, d):
    """The number 2, facing +Z, centered, as one flat brush stroke."""
    a = [(-.42, .24), (-.33, .41), (-.10, .50), (.16, .47), (.33, .33), (.33, .14), (.16, -.09), (-.12, -.30), (-.34, -.47)]
    pts = [(x * w, y * (h - t), 0) for x, y in a]
    sec = [(-d / 2, -t / 2), (d / 2, -t / 2), (d / 2, t / 2), (-d / 2, t / 2)]
    return vm.merge(k.sweep(pts, (0, 0, 1), sec), vm.moved(k.bar(w * .94, t, d * .96), tr(0, -.5 * (h - t), 0)))


# ------------------------------------------------------------------ placement

class Parts:
    def __init__(self, b):
        self.b = b

    def __call__(self, node, bm, role, m=None, **kw):
        """Adds a piece written in the model's space to `node`."""
        inv = self.b.mat(node).inverted()
        self.b.add(bm, role, self.b.bone(node), at=node, local=inv @ (m if m is not None else tr()), **kw)


def both(fn):
    for s in (1.0, -1.0):
        fn(s, "l" if s > 0 else "r")


# ------------------------------------------------------------------ the ship

def hull(p):
    s = "_ship"
    body = [(z, rx, ry, N, 0, -cy) for z, rx, ry, cy in smooth(29)]
    p(s, vm.moved(vm.loft(body, 34, cap0=.0, cap1=None), rot(x=90)), CREAM)
    # Nose cone, its seam ring and the pitot tube.
    p(s, across([(.001, 1.170), (.034, 1.164), (.092, 1.130), (.150, 1.070), (.196, .996), (.222, .930), (.226, .890)], 32, True, False), ORANGE, tr(0, .950, 0) @ scl(1.03, .955, 1))
    p(s, across([(.232, .868), (.241, .878), (.241, .900), (.230, .910)], 32, False, False), DARK_S, tr(0, .950, 0) @ scl(1.03, .955, 1))
    p(s, across([(.026, 1.150), (.022, 1.185), (.011, 1.190), (.009, 1.330), (.0, 1.336)], 10, False), STEEL_I, tr(0, .950, 0))
    # Checkered band: two rows of ten.
    a = 360 / 20
    for j in range(2):
        p(s, vm.merge(*[skin(a * (i + j % 2), a * (i + j % 2 + 1), .600 + .078 * j, .678 + .078 * j, .005, .008, 3) for i in range(0, 20, 2)]), PAINT, color=flat(BLACK), ao=False)
    # Pinstripes round the waist, and one along each flank.
    p(s, ring(-.440, -.365), ORANGE_S)
    p(s, ring(-.335, -.312), ORANGE_S)
    for q in (0, 180):
        p(s, k.shell([[on_hull(q + (d if q == 0 else -d), lerp(-.29, .57, i / 9), .005)[0] for d in (8, 14)] for i in range(10)], .008)[0], ORANGE_S)
    # Panel seams: thin dark lines, and bolts along them.
    p(s, vm.merge(ring(.522, .530, .0035, .008, 24), ring(.060, .067, .0035, .008, 24)), PAINT, color=flat("5D5648"), ao=False)
    pts = [on_hull(q, z, .003) for z in (.545, .090) for q in (28, 52, 128, 152, -20, -50, -130, -160)]
    p(s, bolts([k.place(*q) for q in pts], .010, .006), STEEL)
    # Fuel cap and a louvred vent on the flanks.
    q, n = on_hull(44, -.200, .002)
    p(s, vm.moved(vm.cylinder(.040, .036, .012, 16, .003), rot(x=90)), STEEL, k.place(q, n))
    p(s, k.bar(.050, .012, .008), DARK_S, k.place(q + n * .013, n))
    for q in (30, 150):
        for i in range(4):
            c, n = on_hull(q, .270 + .048 * i, .004)
            p(s, k.bar(.012, .105, .014), DARK_S, k.place(c, n) @ rot(z=0))
    # The belly: two hover vents and between them two racks of foil canisters.
    for z, r in ((.240, .118), (-.440, .105)):
        y = hull_at(z)[2] - hull_at(z)[1]
        m = tr(0, y + .030, z)
        p(s, vm.lathe([(r * 1.16, .0), (r * 1.12, -.045), (r * .96, -.084), (r * .80, -.084), (r * .74, -.052), (.0, -.050)], 20, False, False), DARK, m)
        p(s, vm.cylinder(r * .74, r * .74, .008, 18), HOVER, m @ tr(0, -.064, 0), ao=False)
        p(s, vm.merge(*[vm.moved(k.bar(r * 1.6, .010, .012), rot(y=90 * i) @ tr(0, -.078, 0)) for i in range(2)]), DARK_S, m)

    def rack(x, _):
        m = tr(.140 * x, .640, -.110) @ rot(z=20 * x)
        p(s, k.block(.120, .070, .260, .012), DARK, m, flat=True)
        p(s, vm.merge(*[vm.moved(vm.cylinder(.022, .020, .026, 8), tr(q, -.058, z)) for q in (-.030, .030) for z in (-.090, -.030, .030, .090)]), STEEL, m)
    both(rack)


def cockpit(p):
    s = "_ship"
    c = tr(0, 1.316, -.110) @ rot(x=-3) @ scl(.96, 1, 1.24)
    p(s, vm.cylinder(.292, .292, .016, 28), PAINT, c @ tr(0, -.014, 0), color=flat("1E1D20"))
    p(s, vm.torus(.298, .040, 32, 7, .85), PAINT_I, c, color=flat(LEATHER))
    p(s, vm.merge(*[vm.moved(vm.torus(.041, .0055, 8, 3), rot(y=-q) @ tr(.298, 0, 0) @ rot(x=90)) for q in range(12, 372, 36)]), PAINT, c, color=flat(LEATHER_D))
    # Windscreen: a curved pane with bright corners in a steel frame.
    def pane(u, v, o=0.0):
        q = (u - .5) * 2.35
        r = .272 + o - .030 * v
        return Vector((math.sin(q) * r, 1.318 + .190 * v * (math.cos(q) ** .5), .015 + math.cos(q) * (.268 + o) - .125 * v))
    g = [[pane(i / 14, j / 4) for j in range(5)] for i in range(15)]
    shine = k.srgb(GLASS), k.srgb(GLINT)
    p(s, k.shell(g, .010)[0], PAINT, color=lambda co: tuple(shine[0] + (shine[1] - shine[0]) * (.75 if .02 < co.x - (co.y - 1.4) * .5 < .075 or -.16 < co.x - (co.y - 1.4) * .5 < -.13 else vm.smoothstep(1.33, 1.56, co.y) * .35)), ao=False)
    p(s, k.shell(g, .010)[1], PAINT, color=flat("7FAEC4"), ao=False)
    top = [pane(i / 14, 1, .002) for i in range(15)]
    p(s, vm.tube([pane(0, 0, .002), pane(0, .5, .002)] + top + [pane(1, .5, .002), pane(1, 0, .002)], .0105, 6), STEEL)
    p(s, vm.tube([pane(i / 14, .02, .004) for i in range(15)], .014, 6), DARK_S)
    # Dashboard with two dials, behind the glass.
    p(s, k.block(.300, .060, .080, .012), DARK_S, tr(0, 1.330, .150), flat=True)
    for x in (-.075, .075):
        p(s, vm.moved(vm.cylinder(.026, .026, .010, 12, .002), rot(x=-70)), PAINT, tr(x, 1.362, .112), color=flat("E9E2D0"))
    # Seat back with rolls, headrest and rails.
    m = tr(0, 1.475, -.430) @ rot(x=-10)
    p(s, vm.rbox(.330, .400, .070, .36, 1), PAINT_I, m, color=flat(LEATHER))
    for i in range(4):
        p(s, vm.rbox(.062, .300, .030, .45, 1), PAINT, m @ tr(-.111 + .074 * i, -.010, .036), color=flat("5B3B29"))
    p(s, vm.rbox(.190, .095, .085, .4, 2), PAINT_I, m @ tr(0, .235, .004), color=flat(LEATHER))
    for x in (-.120, .120):
        p(s, vm.tube([(x, -.180, -.050), (x, .160, -.050)], .012, 6), STEEL, m)


def tail(p):
    s = "_ship"
    side = rot(y=-90)  # an outline drawn (forward, up)
    fin = [(-.44, 1.215), (-.50, 1.170), (-1.035, 1.120), (-1.115, 1.560), (-1.080, 1.600), (-.950, 1.605), (-.900, 1.575), (-.640, 1.300)]
    p(s, k.plate(fin[::-1], .050, .010), ORANGE, side, flat=True)
    p(s, k.plate([(-1.030, 1.150), (-1.040, 1.150), (-1.105, 1.560), (-1.095, 1.560)][::-1], .056, .0), DARK_S, side)
    for x, y in ((1, 90), (-1, -90)):
        p(s, digit(.150, .175, .034, .010), CREAM_S, tr(.030 * x, 1.310, -.905) @ rot(y=y), ao=False)
        p(s, k.block(.105, .036, .012, .004), TEAM, tr(.028 * x, 1.475, -.965) @ rot(y=y), flat=True, ao=False)
    p(s, vm.merge(*[skin(66, 114, z, z + .020, .005, .008, 4) for z in (-.620, -.575, -.530)]), DARK_S)
    # Tail cone cap with a steady light.
    p(s, across([(.122, -1.050), (.118, -1.085), (.070, -1.125), (.0, -1.135)], 18, False), DARK, tr(0, 1.040, 0))
    p(s, across([(.040, -1.118), (.038, -1.150), (.0, -1.158)], 12, False), TEAM, tr(0, 1.040, 0), ao=False)
    # Whip antenna.
    a = "_antenna"
    q = p.b.pos(a)
    p(a, vm.lathe([(.024, -.020), (.022, .012), (.010, .030), (.0, .032)], 10), DARK_S, tr(*q))
    p(a, vm.tube([(0, .020, 0), (0, .180, -.012), (0, .360, -.040)], .006, 5, [.0075, .006, .004]), STEEL, tr(*q))
    p(a, vm.ellipsoid(.013, .013, .013, 8, 6), PAINT, tr(*q) @ tr(0, .362, -.040), color=flat("C4561C"))


def wings(p):
    # Leading edge first: root front, tip front, tip back, root back.
    top = [(.255, .225), (.640, .090), (.985, -.100), (1.050, -.200), (1.040, -.425), (.930, -.470), (.255, -.440)]
    droop = lambda x: -.115 * max(0.0, abs(x) - .30)
    thick = lambda x: lerp(1.0, .52, min(1.0, max(0.0, (abs(x) - .28) / .78)))
    mid = .915

    def surface(x, y):  # y is the wing's own height
        return mid + droop(x) + y * thick(x)

    def wing(s, n):
        w = "_wing_" + n

        def lay(bm):  # an outline drawn (out, forward) becomes a wing part
            bm = vm.moved(bm, rot(x=90))
            return vm.deform(bm, lambda v: Vector((v.x, surface(v.x, -v.y if False else v.y), v.z)))

        def out(o):
            q = [(x * s, z) for x, z in o]
            return q if s < 0 else q[::-1]
        p(w, lay(k.plate(out(top), .092, .020)), CREAM, flat=True)
        # Orange band near the tip, a dark flap line, the walkway, bolts.
        p(w, lay(k.plate(out([(.775, .024), (.880, -.036), (.880, -.474), (.775, -.462)]), .101, .008)), ORANGE_S, flat=True)
        for o in ([(.300, -.296), (.740, -.312), (.740, -.320), (.300, -.304)], [(.500, .120), (.506, .118), (.506, -.300), (.500, -.300)]):
            p(w, lay(k.plate(out(o), .098, 0)), PAINT, color=flat("5D5648"), ao=False)
        p(w, bolts([tr(x * s, surface(x, .046), z) @ rot(x=-90) for x, z in ((.345, .150), (.345, -.260), (.460, .110), (.460, -.270), (.735, .010), (.735, -.270))], .010, .006), STEEL)
        # The number, readable from behind and above.
        x = .620
        p(w, digit(.185, .260, .044, .012), PAINT, tr(x * s, surface(x, .049), -.110) @ rot(z=-6.5 * s) @ rot(x=-90) @ rot(z=180), color=flat(BLACK), ao=False)
        # Tip pod with the team light in front and a small one behind.
        m = tr(1.055 * s, surface(1.05, 0), -.245)
        p(w, across([(.022, .250), (.046, .215), (.058, .130), (.058, -.170), (.040, -.235), (.022, -.250)], 13), ORANGE, m)
        p(w, vm.ellipsoid(.034, .034, .056, 12, 8), TEAM, m @ tr(0, 0, .250), ao=False)
        p(w, vm.ellipsoid(.024, .024, .030, 10, 6), TEAM, m @ tr(0, 0, -.250), ao=False)
        p(w, across([(.0605, .100), (.0605, .082)], 16, False, False), DARK_S, m)
        # Fairing where the wing meets the hull.
        p(w, vm.moved(vm.ellipsoid(.075, .062, .345, 12, 8), tr(.318 * s, .912, -.115)), CREAM_S)
        # Gun pylon.
        p(w, k.block(.044, .110, .200, .008, (1, 1.3)), DARK, tr(.560 * s, .848, .030), flat=True)

    def gun(s, n):
        g = "_gun_" + n
        m = tr(*p.b.pos(g))
        p(g, k.block(.108, .112, .330, .016), DARK, m @ tr(0, 0, -.020), flat=True)
        p(g, k.block(.084, .020, .240, .005), ORANGE_S, m @ tr(0, -.056, -.020), flat=True)
        for z in (-.110, -.060, -.010):
            p(g, k.bar(.114, .058, .016), STEEL, m @ tr(0, .004, z))
        # Barrel: a cooling jacket with three openings, then the muzzle.
        p(g, across([(.046, .140), (.046, .175), (.030, .185)], 14, False, False), STEEL_I, m)
        p(g, across([(.021, .150), (.021, .600)], 10, False, False), PAINT, m, color=flat("2A2C31"))
        for i in range(4):
            p(g, across([(.024, .205 + .072 * i), (.037, .209 + .072 * i), (.037, .237 + .072 * i), (.024, .241 + .072 * i)], 10, False, False), STEEL_I, m)
        p(g, across([(.026, .500), (.040, .512), (.046, .600), (.040, .616), (.025, .616), (.023, .560), (.0, .555)], 14, False, False), DARK, m)
        # Ammunition feed from the pylon.
        p(g, vm.tube([(-.052 * s, .010, -.120), (-.092 * s, .030, -.110), (-.110 * s, .075, -.070)], .020, 7), STEEL, m)
    both(wing)
    both(gun)


def engines(p):
    def pod(s, n):
        e = "_engine_" + n
        m = tr(*p.b.pos(e))
        p(e, across([(.104, .330), (.128, .350), (.150, .336), (.171, .240), (.178, .090), (.176, -.110), (.160, -.232), (.146, -.262)], 22, False, False), ORANGE, m)
        # Intake: a dark throat, fan blades and a steel spinner.
        p(e, across([(.112, .336), (.108, .250), (.0, .246)], 18, False, False), PAINT, m, color=flat("191A1E"))
        p(e, vm.merge(*[vm.moved(k.bar(.026, .100, .006), tr(0, 0, .268) @ rot(z=40 * i) @ tr(0, .056, 0) @ rot(y=32)) for i in range(9)]), STEEL, m)
        p(e, across([(.030, .262), (.026, .290), (.0, .316)], 12, False), DARK_S, m)
        # Cream band and seams.
        p(e, across([(.1755, .130), (.1815, .124), (.1815, .062), (.1790, .056)], 24, False, False), CREAM_S, m)
        p(e, across([(.1755, -.112), (.1785, -.115), (.1770, -.126), (.1735, -.128)], 24, False, False), DARK_S, m)
        # Nozzle: overlapping petals round a hot throat.
        p(e, across([(.150, -.244), (.146, -.300), (.118, -.372), (.104, -.374), (.112, -.300), (.108, -.262)], 22, False, False), STEEL_I, m)
        p(e, vm.merge(*[vm.moved(k.bar(.040, .010, .100), rot(z=30 * i) @ tr(0, .140, -.318) @ rot(x=-19)) for i in range(12)]), "rgb:7D828B+metal", m, flat=True)
        p(e, across([(.110, -.300), (.0, -.292)], 20, False, True), JET, m, ao=False)
        p(e, across([(.052, -.300), (.044, -.334), (.0, -.350)], 12, False), DARK_S, m)
        # Pylon into the hull.
        p("_ship", k.block(.150, .100, .330, .020), CREAM_S, tr(.225 * s, 1.030, -.640), flat=True)
    both(pod)


# ------------------------------------------------------------------ the pilot

def pilot(p):
    b = p.b
    c = "_chest"
    o = b.pos(c)
    at = tr(*o)  # the cockpit floor level, middle of his chest
    # Suit: a tapered chest with soft folds.
    rings = [(-.110, .148, .112, 2.5), (-.020, .160, .118, 2.5), (.080, .176, .124, 2.6), (.170, .188, .124, 2.6), (.235, .176, .112, 2.5), (.285, .128, .092, 2.3), (.320, .080, .078, 2.1)]
    p(c, vm.loft(rings, 22, cap0=None, cap1=.1), PAINT_I, at, color=flat(SUIT))
    body = k.Skin([(r[0], r[1], r[2]) for r in rings], 2.5)
    p(c, vm.band(.010, .022, .1665, .1225, 2.5, .010, 24), PAINT, at, color=flat(SUIT_D))
    # Harness: two straps over the shoulders into one buckle, chest pack.
    for s in (1.0, -1.0):
        path = [body.on(s * lerp(.030, .092, i / 6), lerp(.045, .262, i / 6), .006) for i in range(7)]
        q = [x[0] for x in path] + [Vector((.098 * s, .300, .030)), Vector((.098 * s, .300, -.040)), Vector((.090 * s, .230, -.122))]
        nn = [x[1] for x in path] + [Vector((0, .8, .6)), Vector((0, .8, -.6)), Vector((0, .1, -1))]
        p(c, vm.ribbon(q, nn, .036, .010), PAINT, at, color=flat(LEATHER_D))
        q, n = body.on(s * .080, .215, .012)
        p(c, k.block(.042, .020, .010, .003), STEEL, at @ k.place(q, n), flat=True)
    q, n = body.on(0, .055, .012)
    p(c, vm.moved(vm.cylinder(.034, .030, .016, 14, .004), rot(x=90)), STEEL, at @ k.place(q, n))
    q, n = body.on(.115, .150, .006)
    p(c, k.plate(k.chamfered(.060, .044, .010), .010, .003), PAINT, at @ k.place(q, n), color=flat("F4EFE2"), flat=True)
    p(c, k.bar(.040, .012, .006), TEAM, at @ k.place(q + n * .007, n), ao=False)
    # Oxygen hose from the helmet's box down the right side.
    p(c, vm.tube(along([(-.045, .395, .140), (-.110, .320, .150), (-.135, .200, .135), (-.120, .060, .115)], 9), .015, 7), PAINT, at, color=flat("2A2C31"))
    # Collar and scarf: a fat twisted roll with a knot, and two loose tails.
    p(c, vm.band(.285, .345, .098, .098, 2.0, .020, 20), DARK_S, at)
    g = []
    for i in range(23):
        a = 2 * math.pi * i / 22
        g.append((math.sin(a) * .105, .338 + .012 * math.cos(a) + .006 * math.sin(3 * a), math.cos(a) * .102))
    p(c, vm.tube(g, .040, 8, [.040 + .005 * math.sin(i * 2.4) for i in range(23)]), PAINT_I, at, color=flat(SCARF))
    p(c, vm.ellipsoid(.046, .034, .034, 10, 8), PAINT, at @ tr(.004, .335, -.128), color=flat("E4DDCB"))

    def scarf(node, L, w, phase, turn):
        def pt(u, v):
            wid = w * (1 + .30 * u)
            return (turn * u + .010 * math.sin(u * 9 + phase), -.045 * u - .055 * u * u + .034 * math.sin(u * 7.5 + phase) * u ** .5 + (v - .5) * wid * .92,
                    -L * u - .012 * math.cos(v * 5 + u * 6))
        n = [[pt(i / 11, j / 4) for j in range(5)] for i in range(12)]
        shade = lambda co: tuple(k.srgb(SCARF) * (1 - .13 * (.5 + .5 * math.sin(co.z * 46 + co.y * 22 + phase))))
        end = lambda co: tuple(k.srgb("C4561C")) if co.z < -L * .84 else shade(co)
        face, back = k.shell(n, .009)
        b.add(face, PAINT_I, b.bone(node), at=node, color=end)
        b.add(back, PAINT, b.bone(node), at=node, color=end)
    scarf("_scarf_a", .56, .088, .4, .075)
    scarf("_scarf_b", .44, .080, 2.3, -.085)
    helmet(b)
    both(lambda s, n: arm(b, s, n))
    controls(p)


def helmet(b):
    h = b.bone("head")
    add = lambda bm, role, m=None, **kw: b.add(bm, role, h, at="head", local=m, **kw)
    c = (0, .140, .0)

    def field(q):
        d = k.ell(q, (0, .145, -.012), (.156, .160, .172))
        d = k.su(d, k.cap(k.mirror(q), (.0, .050, .106), (.050, .056, .082), .046, .042), .05)
        d = k.su(d, k.cap(k.mirror(q), (.045, .030, -.01), (.02, .030, -.06), .070), .06)
        # A step sunk round the face for the visor to sit in.
        return k.ss(d, k.ell(q, (0, .160, .112), (.142, .108, .090)), .018)
    add(k.sculpt(field, c, *k.turn(28, 16, 82), reach=.4), PAINT_I, color=flat("D8661F"))
    dark, glint = k.srgb("0A0C10"), k.srgb("C9D8E4")

    def shine(co):
        yaw, pit = math.degrees(math.atan2(co.x, co.z)), math.degrees(math.atan2(co.y - .158, math.hypot(co.x, co.z)))
        lit = (14 < yaw < 32 and 4 < pit < 20) or (-34 < yaw < -27 and 8 < pit < 22)
        return tuple(glint if lit else dark + (k.srgb("26303C") - dark) * vm.smoothstep(-6, 34, pit))
    add(vm.sphere_patch(.152, -72, 72, -34, 40, 20, 11, ry=.152, rz=.180, center=(0, .158, -.006)), PAINT, color=shine, ao=False)
    edge = []
    for i in range(32):
        a = 2 * math.pi * i / 32
        yaw, pit = math.radians(71 * abs(math.cos(a)) ** .62 * math.copysign(1, math.cos(a))), math.radians(3 + 37 * abs(math.sin(a)) ** .62 * math.copysign(1, math.sin(a)))
        edge.append((.155 * math.cos(pit) * math.sin(yaw), .158 + .155 * math.sin(pit), -.006 + .182 * math.cos(pit) * math.cos(yaw)))
    add(vm.tube(edge + edge[:1], .0085, 5), PAINT, color=flat("2B2E35"))
    # Ear cups, a cream racing stripe, the oxygen box with its two filters.
    for s in (1.0, -1.0):
        m = tr(.146 * s, .140, -.020) @ rot(z=-90 * s)
        add(vm.lathe([(.058, .0), (.060, .020), (.046, .036), (.0, .038)], 13, False), DARK, m)
        add(vm.cylinder(.026, .024, .010, 12, .003), PAINT, m @ tr(0, .036, 0), color=flat("C4561C"))
    for x, w in ((0, .040),):
        g = []
        for i in range(12):
            a = math.radians(lerp(38, 172, i / 11))
            q, n = k.on_field(field, c, 0, math.degrees(a)) if a < math.pi / 2 else k.on_field(field, c, 180, 180 - math.degrees(a))
            g.append((q + n * .004, n))
        add(vm.ribbon([q for q, _ in g], [n for _, n in g], w, .010), PAINT, color=flat(SCARF), ao=False)
    add(k.block(.094, .054, .046, .010), DARK, tr(0, .036, .158) @ rot(x=8), flat=True)
    for x in (-.026, .026):
        add(vm.moved(vm.cylinder(.015, .015, .012, 10, .002), rot(x=90)), STEEL, tr(x, .036, .182) @ rot(x=8))


def arm(b, s, n):
    u, f, h = b.bone("_upper_" + n), b.bone("_fore_" + n), b.bone("_palm_" + n)
    U, F = .235, .215
    cloth = lambda co: tuple(k.srgb(SUIT) * (1 - .10 * (.5 + .5 * math.sin(co.y * 95))))
    b.add(vm.loft([(.030, .068, .068, 2.1), (.0, .077, .077, 2.1), (-.040, .073, .073, 2.1), (-.110, .062, .062, 2.1), (-.190, .057, .057, 2.1), (-U, .054, .054, 2.1)], 11, cap0=.75, cap1=.9), PAINT_I, u, at="_upper_" + n, color=cloth)
    b.add(vm.loft([(.012, .050, .050, 2.1), (-.040, .057, .056, 2.1), (-.100, .052, .052, 2.1), (-F + .040, .046, .046, 2.1)], 11, cap0=.6, cap1=None), PAINT_I, f, at="_fore_" + n, color=cloth)
    b.add(vm.band(-.075, -.050, .0585, .0585, 2.1, .010, 14), PAINT, f, at="_fore_" + n, color=flat(SCARF))
    # Gauntlet, then the hand closed round its lever (along the palm's Z).
    b.add(vm.lathe([(.040, -F - .018), (.047, -F + .010), (.057, -F + .056), (.060, -F + .064), (.050, -F + .066)], 14, False, False), PAINT_I, f, at="_fore_" + n, color=flat(LEATHER))
    b.add(k.fist(-s, .019), PAINT_I, h, at="_palm_" + n, color=flat(GLOVE))


def controls(p):
    b = p.b
    for node, top, knob in (("_stick", .135, BLACK), ("_throttle", .100, "C4561C")):
        n = b.bone(node)
        b.add(vm.lathe([(.034, -.012), (.030, .012), (.014, .030)], 12, False, False), DARK_S, n, at=node)
        b.add(vm.cylinder(.010, .010, top, 8), STEEL, n, at=node)
        b.add(vm.lathe([(.015, top - .062), (.019, top - .050), (.019, top + .050), (.024, top + .062), (.020, top + .082), (.0, top + .086)], 9), PAINT, n, at=node, color=flat(knob))


def build(b):
    p = Parts(b)
    hull(p)
    cockpit(p)
    tail(p)
    wings(p)
    engines(p)
    pilot(p)
