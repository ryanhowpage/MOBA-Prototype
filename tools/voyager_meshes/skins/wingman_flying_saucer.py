"""Flying Saucer (Orbit): Wingman.

A polished chrome saucer with a ring of round lights, a glass dome with the
pilot under it, two short fins for wings and ray guns with rings under them.
The pilot wears a big-eyed gray mask over the sealed helmet and a silver collar.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

from skins import _sea_life as sea
from skins import _wingman_kit as wk

CHROME, CHROME_D, SEAM = "C9CFDAm", "858CA0m", "565B70"
VIOLET, VIOLET_D, PALE = "8A62C4", "4A2F74", "FFF2B8"
GRAY, GRAY_D, EYE = "CDD3CB", "8D9590", "0C0A14"

# The saucer's outline from the belly up: (radius, height).
SAUCER = [(.0, -.262), (.150, -.258), (.250, -.232), (.330, -.190), (.560, -.128), (.790, -.070), (.900, -.036), (.945, -.012), (.955, .008), (.945, .028), (.890, .048), (.760, .098), (.580, .158), (.470, .200), (.430, .228)]
Z = -.03
MID = .980


def at(r, a, lift=0.0, top=True):
    """A point on the saucer: radius, degrees round (0 ahead)."""
    rows = SAUCER[9:] if top else SAUCER[:9]
    rows = sorted(rows)
    y = float(np.interp(r, [q[0] for q in rows], [q[1] for q in rows]))
    c, n = math.radians(a), 1 if top else -1
    return Vector((math.sin(c) * r, MID + y + lift * n, Z + math.cos(c) * r))


def disc(s):
    p = s.on("_ship", like="root")
    sky = lambda co: sea.ramp(("5B6178", "AEB6C6", "F3F6FA", "9BA3B8", "D9DEE8"), smoothstep(-.27, .24, co[1]))
    p.add(vm.lathe(SAUCER, 48, True, False), "C6CCD8m", tr(0, MID, Z))
    # Seams that run out from the dome, a violet band under the lights.
    for i in range(16):
        a = 22.5 * i + 11.25
        p.add(vm.tube([at(r, a, .001) for r in (.46, .60, .76, .88)], .0055, 4), SEAM + "n")
    p.add(vm.lathe([(.905, .026), (.922, .054), (.846, .082), (.828, .060)], 48, False, False), VIOLET, tr(0, MID, Z))
    p.add(vm.lathe([(.905, -.032), (.915, -.052), (.810, -.086), (.800, -.066)], 48, False, False), VIOLET_D, tr(0, MID, Z))
    # The ring of round lights: the team's and pale ones by turns.
    for i in range(18):
        a = 20 * i
        m = k.place(at(.872, a, .024), Vector((math.sin(math.radians(a)) * .55, 1, math.cos(math.radians(a)) * .55)))
        p.add(vm.ellipsoid(.041, .041, .026, 12, 6), "team" if i % 2 == 0 else PALE + "g", m)
        p.add(vm.moved(vm.torus(.042, .0075, 14, 5), rot(x=90)), CHROME, m)
    for i in range(12):
        a = 30 * i + 15
        p.add(vm.ellipsoid(.030, .030, .018, 10, 5), "team" if i % 3 == 0 else "C9A6FFg", k.place(at(.800, a, .012, False), Vector((math.sin(math.radians(a)) * .3, -1, math.cos(math.radians(a)) * .3))))
    # The rim: a bright team line that reads from every side.
    p.add(vm.torus(.954, .0125, 56, 5), "team", tr(0, MID + .008, Z))
    # Belly: a stepped emitter and three round feet folded in.
    p.add(vm.lathe([(.270, -.226), (.278, -.262), (.226, -.286), (.198, -.268)], 28, False, False), CHROME_D, tr(0, MID, Z))
    p.add(vm.lathe([(.200, -.262), (.150, -.300), (.0, -.318)], 24, False), "var:_hover_mat", tr(0, MID, Z))
    for i in range(3):
        a = 60 + 120 * i
        p.add(vm.ellipsoid(.060, .032, .060, 12, 7), CHROME_D, tr(*at(.470, a, .012, False)))
    # Round the dome: a collar, a dark seat well, a padded chair.
    p.add(vm.lathe([(.438, .200), (.472, .214), (.470, .246), (.440, .262), (.404, .256), (.400, .226)], 40, False, False), CHROME, tr(0, MID, Z))
    p.add(vm.lathe([(.404, .232), (.380, .180), (.0, .170)], 28, False), "2A2440", tr(0, MID, Z))
    p.add(vm.rbox(.300, .330, .070, .5, 2), VIOLET, tr(0, 1.440, -.360) @ rot(x=-8))
    p.add(vm.rbox(.340, .080, .300, .5, 2), VIOLET_D, tr(0, 1.215, -.180))
    # A desk with three round buttons in front of the levers.
    p.add(k.block(.300, .060, .090, .018), CHROME_D, tr(0, 1.262, .225) @ rot(x=18), flat=True)
    for x, tone in ((-.09, PALE + "g"), (0, "C9A6FFg"), (.09, PALE + "g")):
        p.add(vm.ellipsoid(.022, .014, .022, 10, 5), tone, tr(x, 1.298, .218))
    # The glass dome with a chrome cap and four slim ribs.
    g = [(.424 * math.cos(t) ** .60, .245 + .725 * math.sin(t)) for t in np.linspace(0, math.pi / 2 - .10, 9)]
    p.add(vm.lathe(g, 32, False, True), "4E4478cn", tr(0, MID, Z))
    for i in range(4):
        a = math.radians(75 + 70 * i)
        p.add(vm.tube([Vector((math.sin(a) * (r + .003), MID + y, Z + math.cos(a) * (r + .003))) for r, y in g], .0065, 4), CHROME)
    p.add(vm.lathe([(.112, .952), (.104, .972), (.056, .986), (.0, .990)], 16, True), CHROME, tr(0, MID, Z))
    # Two antennas with balls: the ship's, on its pivot, and one across from it.
    for n, q in (("_antenna", 1),):
        b = s.on(n)
        b.add(vm.lathe([(.040, -.030), (.038, .004), (.016, .026)], 12, False, False), CHROME, tr(.18, -.02, -.02))
        b.add(vm.tube([(.18, .0, -.02), (.19, .14, -.04), (.21, .28, -.08)], .007, 5, [.009, .007, .005]), CHROME)
        b.add(vm.ellipsoid(.028, .028, .028, 12, 8), "C9A6FFg", tr(.21, .295, -.083))


def fins(s):
    for q, n in ((1, "l"), (-1, "r")):
        w = s.on("_wing_" + n, like="root")
        out = [(.700, .020), (.985, -.180), (1.085, -.420), (1.060, -.500), (.955, -.520), (.700, -.380)]
        pts = [(x * q, z) for x, z in out]
        bm = vm.moved(k.plate(pts if q < 0 else pts[::-1], .052, .014), rot(x=90))
        w.add(vm.deform(bm, lambda v: Vector((v.x, v.y * (1.2 - .5 * smoothstep(.7, 1.08, abs(v.x))) + 1.005 + .10 * smoothstep(.75, 1.08, abs(v.x)), v.z))), CHROME, flat=True)
        for z0, z1 in ((-.10, -.36),):
            line = [Vector((x * q, 1.040 + .10 * smoothstep(.75, 1.08, x), z)) for x, z in ((.80, -.120), (.90, -.200), (.975, -.290), (1.020, -.390))]
            w.add(vm.ribbon(line, [(0, 1, 0)] * 4, .036, .012), "team")
        w.add(vm.ellipsoid(.034, .034, .054, 12, 8), PALE + "g", tr(1.070 * q, 1.108, -.460))
        # What the gun hangs from.
        w.add(k.block(.050, .120, .120, .012), CHROME_D, tr(.560 * q, .862, .010), flat=True)
        e = s.on("_engine_" + n)
        e.add(vm.lathe([(.060, .060), (.086, .030), (.092, -.040), (.070, -.090), (.060, -.080), (.054, -.030)], 18, True, False), CHROME_D, tr(.02 * q, -.150, .040) @ rot(x=90) @ scl(1, -1, 1))
        e.add(vm.ellipsoid(.052, .052, .024, 12, 6), "C9A6FFg", tr(.02 * q, -.150, -.035))


def rays(s):
    z = rot(x=90)
    for q, n in ((1, "l"), (-1, "r")):
        g = s.on("_gun_" + n)
        # A ray gun: a fat round body, three rings that shrink, a ball at the end.
        g.add(vm.lathe([(.0, -.205), (.034, -.200), (.058, -.170), (.070, -.090), (.066, .010), (.044, .080), (.026, .110)], 18, True, False), VIOLET, z)
        g.add(vm.lathe([(.022, .090), (.018, .300), (.014, .560)], 10, True, False), CHROME, z)
        for y, r in ((.170, .076), (.270, .064), (.365, .052), (.450, .041)):
            g.add(vm.lathe([(r * .30, -.010), (r, -.008), (r * 1.05, 0), (r, .008), (r * .30, .010)], 20, False, False), CHROME, z @ tr(0, y, 0))
        g.add(vm.ellipsoid(.032, .032, .032, 14, 9), PALE + "g", tr(0, 0, .585))
        g.add(vm.torus(.071, .009, 20, 5), CHROME, z @ tr(0, -.085, 0))
        g.add(vm.lathe([(.0685, -.045), (.0705, -.030), (.0685, -.015)], 20, False, False), "team", z)
        for t in (-1, 1):
            g.add(vm.slab([(-.15, .058), (-.05, .058), (-.12, .120), (-.175, .120)][::-1], .012, .003, 1), CHROME_D, rot(z=-90 + 90 * t if t > 0 else 90) @ rot(y=-90), flat=True)


def visitor(s):
    """The mask: a gray head with huge eyes, drawn over the sealed helmet."""
    h = s.on("head")
    c = (0, .100, .0)

    def field(q):
        d = k.ell(q, (0, .118, -.010), (.178, .128, .182))
        d = k.su(d, k.ell(q, (0, .035, .040), (.100, .092, .118)), .11)
        d = k.su(d, k.ell(q, (0, -.022, .084), (.044, .032, .046)), .06)
        return k.ss(d, k.ell(k.mirror(q), (.092, .088, .172), (.066, .052, .040)), .030)
    skin = lambda co: sea.blend(sea.rgb(GRAY), sea.rgb(GRAY_D), .55 * smoothstep(.10, -.03, co[1]) + .20 * smoothstep(.75, 1.0, math.sin(co[0] * 40) * math.sin(co[1] * 46)))
    h.add(k.sculpt(field, c, *k.turn(34, 20, 82), reach=.4), skin)
    for q in (-1, 1):
        m = tr(.086 * q, .090, .126) @ rot(y=30 * q) @ rot(z=26 * q)
        h.add(vm.ellipsoid(.070, .043, .032, 18, 9), EYE + "n", m)
        h.add(vm.ellipsoid(.017, .010, .006, 9, 4), "F4F0FFg", m @ tr(-.022 * q + .010, .018, .027))
        h.add(vm.ellipsoid(.006, .005, .005, 6, 3), "2A2A30n", tr(.013 * q, .022, .160))
    h.add(vm.tube([(-.030, -.012, .130), (0, -.016, .138), (.030, -.012, .130)], .005, 4, [.002, .005, .002]), "3A3C42n")
    c = s.on("_chest")
    # The silver collar: a wide round ruff in two steps, the team's light between them.
    c.add(vm.lathe([(.092, .290), (.206, .322), (.216, .336), (.204, .342), (.096, .322)], 32, False, False), CHROME, tr(0, -.012, 0) @ scl(1, 1, .92))
    c.add(vm.lathe([(.092, .325), (.150, .356), (.158, .368), (.148, .372), (.096, .352)], 28, False, False), CHROME, tr(0, -.012, 0) @ scl(1, 1, .92))
    c.add(vm.torus(.172, .010, 30, 5), "team", tr(0, .328, 0) @ scl(1, 1, .92))
    c.add(vm.lathe([(.046, .0), (.050, .010), (.036, .018), (.0, .021)], 14), PALE + "g", tr(0, .160, .120) @ rot(x=90))
    c.add(vm.moved(vm.torus(.049, .008, 16, 5), rot(x=90)), CHROME, tr(0, .160, .126))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=wk.SHIP + ["scarf", "helmet"], change=wk.no_hose)
    disc(s)
    fins(s)
    rays(s)
    visitor(s)
