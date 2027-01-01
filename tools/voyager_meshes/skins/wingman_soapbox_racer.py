"""Soapbox Racer (Dock): Wingman.

No engine: a barrel with a tin bucket for a nose, nailed to a crate he sits in.
Painted planks for wings, pram wheels where the engine pods were, a broom for a
tail, a paper number and two garden hoses for guns. A colander sits on the
sealed helmet.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers import wingman as base

from skins import _loud as loud
from skins import _sea_life as sea
from skins import _wingman_kit as wk

CREAM, ORANGE, WOOD, WOOD_D = "EFDDB4", "D9782C", "B98650", "7A5230"
TIN, TIN_D, IRON, PAPER, INK = "B9BEC2m", "7F868Cm", "4A4744m", "F7F1E0", "2A241E"
HOSE, HOSE_D, BRASS = "D8A23A", "9C6E22", "C9973Am"


def grain(paint, size=80, axis=2, worn=.93):
    """Painted boards: a little grain, and bare wood where the paint is worn."""
    a, w = sea.rgb(paint), sea.rgb(WOOD)

    def fn(co):
        n = math.sin(co[(axis + 1) % 3] * size + 4 * math.sin(co[axis] * 6)) * .5 + .5
        c = sea.blend(a, sea.rgb(WOOD_D), .14 * n)
        m = math.sin(co[0] * 37 + 2 * math.sin(co[2] * 23)) * math.sin(co[1] * 43 + co[2] * 29)
        return sea.blend(c, w, smoothstep(worn, worn + .04, m))
    return fn


def board(p, size, m, paint, axis=2):
    p.add(k.block(*size, .006), grain(paint, axis=axis), m, flat=True)


def nails(p, spots):
    p.add(vm.merge(*[vm.moved(vm.ellipsoid(.011, .011, .006, 6, 3), k.place(Vector(a), Vector(n))) for a, n in spots]), TIN_D)


def racer(s):
    p = s.on("_ship", like="root")
    # The barrel: twelve staves, cream and orange by turns, three iron hoops.
    zs, rad = [.10, .24, .42, .60, .76, .88], [.300, .330, .345, .340, .318, .290]
    n = 14
    for i in range(n):
        a0, a1 = 2 * math.pi * (i + .035) / n, 2 * math.pi * (i + .965) / n
        g = [[Vector((math.cos(a) * r * 1.04, .955 + math.sin(a) * r, z)) for z, r in zip(zs, rad)] for a in (a0, (a0 + a1) / 2, a1)]
        p.add(k.shell(g, .022)[0], grain(CREAM if i % 2 else ORANGE))
    p.add(vm.cylinder(.300, .300, .012, 22), WOOD_D, tr(0, .955, .100) @ rot(x=90) @ scl(1.04, 1, 1))
    for z in (.17, .50, .82):
        r = float(np.interp(z, zs, rad)) + .006
        p.add(vm.lathe([(r, -.026), (r + .012, -.024), (r + .012, .024), (r, .026)], 26, False, False), IRON, tr(0, .955, z) @ rot(x=90) @ scl(1.04, 1, 1))
    # The bucket on its end, its handle hanging down in front.
    m = tr(0, .955, .86) @ rot(x=90)
    p.add(vm.lathe([(.272, .0), (.284, .010), (.272, .022), (.258, .030), (.196, .330), (.202, .338), (.190, .346), (.172, .336), (.0, .332)], 24, False), TIN, m)
    for y, r in ((.110, .243), (.235, .218)):
        p.add(vm.torus(r, .0075, 26, 4), TIN_D, m @ tr(0, y, 0))
    hoop = [Vector((math.cos(a) * .268, .955 - .03 - math.sin(a) * .200, .905 + math.sin(a) * .150)) for a in np.linspace(0, math.pi, 13)]
    p.add(vm.tube(hoop, .0075, 5), TIN_D)
    p.add(vm.moved(vm.cylinder(.017, .017, .11, 9, .003), rot(z=90)), WOOD, tr(.055, .728, 1.055))
    for q in (-1, 1):
        p.add(vm.ellipsoid(.022, .022, .014, 8, 5), TIN_D, tr(.274 * q, .930, .900) @ rot(y=90))
        # Two bicycle lamps: the team's light in front.
        p.add(vm.lathe([(.020, -.060), (.050, -.030), (.062, .020), (.052, .026)], 14, True, False), IRON, tr(.235 * q, 1.170, .790) @ rot(x=90))
        p.add(vm.lathe([(.053, .018), (.030, .036), (.0, .042)], 14, False), "team", tr(.235 * q, 1.170, .790) @ rot(x=90))
        p.add(vm.tube([Vector((.215 * q, 1.115, .765)), Vector((.200 * q, 1.02, .730))], .013, 5), IRON)
    # The crate: slats on a frame, open on top.
    for q in (-1, 1):
        for i, y in enumerate((.735, .880, 1.025, 1.170)):
            board(p, (.034, .126, .985), tr(.365 * q, y, -.410) @ rot(z=(1.5 if i % 2 else -1) * q), CREAM if i % 2 == 0 else ORANGE)
        for z in (-.86, -.42, .04):
            board(p, (.040, .560, .060), tr(.338 * q, .950, z), WOOD, 1)
        nails(p, [((.384 * q, y + d, z), (q, 0, 0)) for y in (.735, .880, 1.025, 1.170) for d in (-.03, .03) for z in (-.86, .03)])
        line = [Vector((.392 * q, .952, z)) for z in np.linspace(-.80, -.02, 7)]
        p.add(vm.ribbon(line, [(q, 0, 0)] * 7, .038, .014), "team")
        board(p, (.052, .034, 1.02), tr(.360 * q, 1.252, -.410), WOOD)
    for i, y in enumerate((.735, .880, 1.025, 1.170)):
        board(p, (.720, .126, .034), tr(0, y, -.905) @ rot(z=1.2 if i % 2 else -.8), CREAM if i % 2 == 0 else ORANGE, 0)
        board(p, (.720, .126, .034), tr(0, y, .072), WOOD, 0)
    for z in (-.905, .072):
        board(p, (.760, .034, .052), tr(0, 1.252, z), WOOD, 0)
    board(p, (.700, .030, 1.00), tr(0, .672, -.410), WOOD_D)
    p.add(k.block(.660, .020, .930, .004), "3B2A1E", tr(0, 1.150, -.410), flat=True)
    # A patched cushion and a plank to lean on.
    p.add(vm.rbox(.400, .110, .330, .40, 2), "B5563C", tr(0, 1.190, -.205))
    board(p, (.360, .420, .034), tr(0, 1.400, -.455) @ rot(x=-10), ORANGE, 1)
    p.add(vm.rbox(.290, .230, .070, .45, 2), "8C6A9A", tr(0, 1.435, -.415) @ rot(x=-10))
    # The paper number, pinned on both sides and on the back.
    for m in (tr(.396, 1.075, -.560) @ rot(y=90, z=4), tr(-.396, 1.075, -.560) @ rot(y=-90, z=-3), tr(0, 1.060, -.932) @ rot(y=180, z=3)):
        p.add(k.block(.300, .300, .008, .003), PAPER, m, flat=True)
        p.add(base.digit(.150, .200, .036, .008), INK + "n", m @ tr(0, 0, .007))
        for x in (-.12, .12):
            p.add(vm.ellipsoid(.012, .012, .008, 7, 4), ORANGE, m @ tr(x, .125, .008))
    # Tail: a broom held up by two battens, a team lamp on the crate below it.
    p.add(vm.cylinder(.017, .017, .62, 8, .004), WOOD, tr(0, 1.06, -.965) @ rot(x=-9))
    p.add(vm.cylinder(.040, .052, .060, 10, .006), ORANGE, tr(0, 1.655, -1.060) @ rot(x=-9), flat=False)
    straw = lambda co: sea.blend(sea.rgb("B8863A"), sea.rgb("EFD08C"), .5 + .5 * math.sin(co[0] * 190 + co[2] * 60))
    p.add(vm.loft([(.0, .060, .040, 2.4), (.05, .090, .044, 2.6), (.15, .125, .040, 3), (.165, .120, .032, 3)], 18, cap0=.2, cap1=.2), straw, tr(0, 1.690, -1.066) @ rot(x=-9))
    p.add(vm.lathe([(.060, .0), (.064, .020), (.040, .052), (.0, .062)], 16, True), "team", tr(0, .800, -.930) @ rot(x=-90))
    p.add(vm.torus(.066, .010, 16, 5), IRON, tr(0, .800, -.932) @ rot(x=90))
    # A rope to steer by, from the front axle over the barrel to his hands.
    a = s.on("_antenna")
    a.add(vm.tube([(0, -.02, 0), (0, .20, -.01), (0, .42, -.035)], .008, 5, [.010, .008, .006]), WOOD)
    pts = [(0, .270), (.0, .410), (-.170, .340)]
    a.add(vm.slab(pts, .012, .002, 1), ORANGE, tr(0, 0, -.035) @ rot(y=90), flat=True)
    for q in (-1, 1):
        p.add(loud.rope([(.20 * q, .82, .55), (.33 * q, 1.02, .36), (.24 * q, 1.285, .13)], .013, 5), "D9C49A")


def wheel(p, r, w=.040, spokes=12):
    """A pram wheel standing in the YZ plane, its hub at the origin."""
    m = rot(z=90)
    p.add(vm.torus(r, w * .55, 30, 7), "2A2726", m)
    p.add(vm.torus(r - w * .62, w * .28, 30, 5), TIN, m)
    p.add(vm.lathe([(.030, -.052), (.044, -.030), (.044, .030), (.030, .052)], 12), ORANGE, m)
    p.add(vm.ellipsoid(.020, .024, .024, 9, 6), TIN, tr(.050, 0, 0))
    p.add(vm.ellipsoid(.020, .024, .024, 9, 6), TIN, tr(-.050, 0, 0))
    for i in range(spokes):
        a = 2 * math.pi * i / spokes
        d = .018 if i % 2 else -.018
        p.add(vm.tube([(d, math.cos(a) * .035, math.sin(a) * .035), (0, math.cos(a) * (r - .02), math.sin(a) * (r - .02))], .0045, 4), TIN)


def wheels(s):
    for q, n in ((1, "l"), (-1, "r")):
        e = s.on("_engine_" + n)
        at = tr(.135 * q, -.215, .055)

        class At:
            """Puts the wheel's pieces where the wheel hangs."""
            def add(self, bm, color, m=None, flat=False):
                e.add(bm, color, at @ (m if m is not None else tr()), flat=flat)
        wheel(At(), .275)
        e.add(vm.cylinder(.020, .020, .20, 8), WOOD_D, tr(.120 * q, -.215, .055) @ rot(z=90 * q))
        # A tin mudguard over each.
        arc = [Vector((.135 * q, -.215 + math.cos(a) * .325, .055 + math.sin(a) * .325)) for a in np.linspace(-1.25, 1.05, 9)]
        e.add(vm.ribbon(arc, [(v - Vector((.135 * q, -.215, .055))).normalized() for v in arc], .085, .012), ORANGE)


def wings(s):
    for q, n in ((1, "l"), (-1, "r")):
        w = s.on("_wing_" + n, like="root")
        lean = rot(z=-7 * q)
        for i, (z, x, ln, tone) in enumerate(((.110, .640, .640, CREAM), (-.065, .665, .690, ORANGE), (-.240, .650, .660, CREAM), (-.410, .620, .600, ORANGE))):
            board(w, (ln, .036, .160), tr(x * q, .905 - .115 * (x - .30), z) @ lean @ rot(y=(2 - i) * 1.4 * q), tone, 0)
        for x in (.44, .84):
            board(w, (.070, .030, .640), tr(x * q, .930 - .115 * (x - .30), -.150) @ lean, WOOD)
            nails(w, [((x * q, .948 - .115 * (x - .30), z), (0, 1, 0)) for z in (.110, -.065, -.240, -.410)])
        # A strut to the crate, a jam jar with the team's light at the tip.
        w.add(vm.tube([Vector((.36 * q, .74, -.10)), Vector((.62 * q, .855, -.10))], .017, 6), WOOD_D)
        m = tr(.985 * q, .850, -.080)
        w.add(vm.lathe([(.040, -.055), (.050, -.045), (.050, .030), (.036, .046)], 14, True, False), "team", m)
        w.add(vm.cylinder(.042, .042, .024, 14, .003), TIN, m @ tr(0, .044, 0))
        w.add(vm.torus(.052, .006, 14, 4), IRON, m @ tr(0, -.045, 0))


def hoses(s):
    for q, n in ((1, "l"), (-1, "r")):
        g = s.on("_gun_" + n)
        z = rot(x=90)
        # The coil, tied under the wing, and the nozzle that points ahead.
        for i, (r, x) in enumerate(((.110, -.024), (.116, .0), (.108, .024))):
            g.add(vm.torus(r, .0165, 22, 6), HOSE if i != 1 else HOSE_D, tr(x, -.010, -.090) @ rot(z=90))
        g.add(k.block(.082, .040, .036, .008), WOOD_D, tr(0, .098, -.090), flat=True)
        g.add(vm.tube(sea.smooth([Vector((.024, -.115, -.060)), Vector((.012, -.080, .060)), Vector((0, -.010, .150)), Vector((0, 0, .260))], 3), .0165, 7), HOSE)
        g.add(vm.lathe([(.024, .240), (.036, .250), (.036, .300), (.026, .312), (.022, .400), (.026, .500), (.040, .560), (.042, .600), (.032, .612), (.024, .580), (.0, .560)], 14, True, False), BRASS, z)
        for y in (.262, .288, .420):
            g.add(vm.torus(.0375 if y < .4 else .0265, .005, 14, 4), "8A6420m", z @ tr(0, y, 0))
        g.add(k.block(.018, .040, .090, .005), ORANGE, tr(0, .038, .350) @ rot(x=14), flat=True)


def rider(s):
    h = s.on("head")
    # The colander: a tin bowl with rows of holes, two handles, a chin string.
    m = tr(0, .205, -.018) @ rot(x=-9, z=3)
    prof = [(.196, .0), (.206, .004), (.200, .012), (.188, .012), (.180, .050), (.152, .098), (.100, .132), (.0, .146)]
    h.add(vm.lathe(prof, 26, False), TIN, m)
    for r, y, c in ((.186, .034, 14), (.170, .072, 12), (.134, .112, 9)):
        for i in range(c):
            a = 2 * math.pi * (i + (.5 if c == 12 else 0)) / c
            out = Vector((math.cos(a), .35 + y * 5, math.sin(a))).normalized()
            h.add(vm.ellipsoid(.0095, .0095, .004, 6, 3), "2E3236n", m @ k.place(Vector((math.cos(a) * r, y, math.sin(a) * r)), out))
    for q in (-1, 1):
        h.add(vm.tube([(.196 * q, .006, -.050), (.246 * q, .010, -.030), (.246 * q, .010, .030), (.196 * q, .006, .050)], .0085, 6), TIN_D, m)
        h.add(vm.tube([(.190 * q, .200, .01), (.172 * q, .080, .050), (.075 * q, -.010, .130)], .0065, 5), WOOD_D)
    c = s.on("_chest")
    # Patches on the suit and a wind-up key somebody stuck on his back.
    c.add(k.block(.070, .064, .012, .004), CREAM, k.place(Vector((-.095, .105, .118)), Vector((-.35, .05, 1))) @ rot(z=12), flat=True)
    c.add(k.block(.056, .052, .012, .004), "8C6A9A", k.place(Vector((.100, .055, -.112)), Vector((.35, 0, -1))) @ rot(z=-9), flat=True)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=wk.SHIP, change=wk.no_hose)
    racer(s)
    wheels(s)
    wings(s)
    hoses(s)
    rider(s)
