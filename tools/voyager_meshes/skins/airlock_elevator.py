"""Elevator (Dock): Airlock runs the lift. Polished brass and walnut, a floor
dial with an arrow on the door, a carpet strip up the front, a bellhop cap,
and folding gates for arm blades."""

import math

import vm
from skinkit import Skin
from skins import _burning as bu
from skins import _court as court
from skins import _signals as sig
from skins import _sky as sky
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import airlock as base
from voyagers import o6kit as k

BRASS, BRASS_D, WALNUT, WALNUT_D = "D9A648m", "9A6E2C", "6A4028", "3A2216"
CARPET, CARPET_D, CREAM = "A8402C", "6E2418", "F6E8C8"
SEAM = "var:_frost_mat"


def walnut(co):
    t = .5 + .5 * math.sin(co[0] * 70 + 2.6 * math.sin(co[1] * 9 + co[2] * 14) + co[2] * 60)
    return bu.mix(WALNUT_D, "7C4C2E", .25 + .75 * t)


def door(s):
    """The floor dial over the hub: it stays, and the arrow turns with the door."""
    pen = s.on("torso", like="torso")
    at = tr(0, .5, -.278) @ rot(y=180)
    pen.add(vm.moved(vm.cylinder(.020, .020, .17, 8), rot(x=90)), BRASS, tr(0, .5, -.285))
    pen.add(bu.disc(.205, .018, 32), walnut, at)
    pen.add(bu.disc(.180, .012, 32), CREAM, at @ tr(0, 0, .010), ao=False)
    pen.add(bu.hoop(.193, .024, .022, 32), BRASS, at @ tr(0, 0, .008))
    pen.add(vm.moved(vm.torus(.212, .0085, 32, 5), rot(x=90)), "team", at @ tr(0, 0, .004), ao=False)
    for i in range(9):
        a = lerp(-112, 112, i / 8)
        pen.add(k.bar(.009, .034 if i % 4 == 0 else .020, .006), CARPET_D + "n", at @ rot(z=-a) @ tr(0, .152, .017), flat=True)
        pen.add(vm.ellipsoid(.0075, .0075, .005, 7, 4), BRASS + "n", at @ rot(z=-a) @ tr(0, .118, .017))
    ring = s.on("_ring")
    arrow = [(-.012, -.040), (.012, -.040), (.008, .070), (.030, .066), (0, .128), (-.030, .066), (-.008, .070)]
    m = tr(0, 0, -.140) @ rot(y=180)
    ring.add(vm.slab(arrow, .010, .002, 1), CARPET, m, flat=True)
    ring.add(vm.moved(vm.cylinder(.024, .020, .020, 12, .003), rot(x=90)), BRASS, m)


def uniform(s):
    pen = s.on("torso")
    # The carpet: from the belt to the neck, with brass rods at its sides.
    for pts in ([base.PELVIS.on(0, y, .030) for y in (-.06, .02, .10, .17)], [base.CHEST.on(0, y, .032) for y in (.39, .47, .56, .64, .715)]):
        p, n = zip(*pts)
        p = [Vector((0, q.y, q.z)) for q in p]
        pen.add(vm.ribbon(p, n, .096, .012), CARPET)
        for q in (-1, 1):
            pen.add(vm.tube([v + Vector((.050 * q, 0, .004)) for v in p], .0065, 5), BRASS)
    pen.add(vm.ribbon([Vector((0, y, .108)) for y in (.16, .28, .40)], [Vector((0, 0, 1))] * 3, .092, .012), CARPET)
    for y in (.215, .335):
        pen.add(vm.tube([(-.055, y, .118), (.055, y, .118)], .007, 6), BRASS)
    # Its loose end, with a fringe.
    at = sky.hang(-26, 26, .02, -.38, (.150, .130), (.150, .200), 1, .004, None, 1.0)
    hem = s.on("hips", weights=court.legs(s.b))
    ink = lambda co: bu.rgb(CARPET if abs(co[0]) < .040 else CARPET_D)
    sky.cloth(hem, at, 8, 7, ink, CARPET_D, BRASS, .010, .006, sides=True)
    for i in range(9):
        p = at((i + .5) / 9, 1.0)
        hem.add(vm.cylinder(.0065, .003, .034, 5), CREAM + "n", tr(p[0], p[1] - .034, p[2]))
    # Two rows of buttons, and fringed epaulettes.
    for q in (-1, 1):
        for i in range(4):
            p, n = base.CHEST.around(q * (38 + i * 3), .665 - .062 * i, .024)
            pen.add(vm.moved(vm.ellipsoid(.017, .017, .010, 10, 6), rot()), BRASS, k.place(p, n))
        arm = s.on("arm_" + ("l" if q > 0 else "r"))
        arm.add(vm.loft([(.092, .070, .084, 2.6, .030 * q, 0), (.108, .074, .088, 2.6, .034 * q, 0), (.120, .058, .072, 2.6, .032 * q, 0)], 14, cap0=0, cap1=.2), CARPET)
        for i in range(9):
            a = math.radians(lerp(-80, 80, i / 8))
            arm.add(vm.cylinder(.004, .0075, .058, 5), BRASS, tr((.034 + .074 * math.cos(a)) * q, .040, .088 * math.sin(a)))
        arm.add(vm.band(-.640, -.600, .062, .066, 2.4, .016, 16), CARPET)
        arm.add(vm.band(-.606, -.594, .066, .070, 2.4, .012, 16), BRASS)
        leg = s.on("leg_" + ("l" if q > 0 else "r"))
        leg.add(k.block(.010, .300, .040, .003), CARPET, tr(.078 * q, -.265, .010), flat=True)


def cap(s):
    pen = s.on("head")
    m = tr(.010, .148, .006) @ rot(z=-7, x=4)
    pen.add(vm.loft([(0, .092, .112, 2.3), (.012, .097, .117, 2.3), (.062, .094, .114, 2.3), (.070, .086, .106, 2.3)], 22, cap0=0, cap1=.08), CARPET, m)
    for y in (.004, .052):
        pen.add(vm.band(y, y + .014, .102, .122, 2.3, .012, 22), BRASS, m)
    pen.add(vm.ellipsoid(.012, .010, .012, 8, 5), BRASS, m @ tr(0, .078, 0))
    pts = [base.HEAD.around(a, y, .010)[0] for a, y in ((-88, .150), (-84, .05), (-70, -.05), (-40, -.105), (0, -.125), (40, -.105), (70, -.05), (84, .05), (88, .150))]
    pen.add(vm.tube(pts, .0065, 5), CARPET_D)


def gates(s, i, q):
    """A folding lift gate: two rails, crossed brass laths and a cutting edge."""
    pen, m = s.on("_blades[%d]" % i), tr(.070 * q, 0, -.070) @ base.SIDE
    pen.add(k.block(.034, .190, .070, .006), walnut, tr(.058 * q, -.045, -.066), flat=True)
    for x in (-.044, .044):
        pen.add(vm.slab([(x - .009, .02), (x + .009, .02), (x + .009, -.62), (x * .7, -.665), (x - .009, -.62)][::-1], .012, .002, 1), BRASS, m, flat=True)
    for h in range(5):
        y0 = -.02 - .118 * h
        for a, c in ((-.040, .040), (.040, -.040)):
            pen.add(vm.tube([(a, y0, .003 if a < 0 else -.003), (c, y0 - .118, .003 if a < 0 else -.003)], .0065, 5), BRASS, m)
        pen.add(vm.ellipsoid(.010, .010, .010, 7, 4), CREAM, m @ tr(0, y0 - .059, 0))
    pen.add(vm.slab([(-.056, -.615), (.056, -.615), (0, -.735)][::-1], .012, .003, 1), BRASS, m, flat=True)
    pen.add(vm.tube([(.056, -.05, 0), (.057, -.615, 0), (0, -.738, 0), (-.057, -.615, 0), (-.056, -.05, 0)], .0045, 4), SEAM, m, ao=False)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["@_blades[0]", "@_blades[1]", *range(69, 77), 4, 5, 6, 10, 11, 12, 13, 15, 16, 17, 18, 208, 132, 173],
           change=bu.repaint({"hull": BRASS, "trim": "2A1A14", "paint2": walnut, "A9ACAF": BRASS, "FFFFFF": WALNUT_D}))
    door(s)
    uniform(s)
    cap(s)
    gates(s, 0, 1)
    gates(s, 1, -1)
    sig.trim(b, most=26200)
