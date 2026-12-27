"""Arc Turret: Truss's folding work-site gun. Made by Opus 5.6 (Dec 2026).

A little sibling of the drone that builds it: a white hard-hat head with the
same amber chevron crest and stenciled number, on a tripod of folding lattice
legs like the girder on his back. The barrel is a stack of cooling fins that
ends in three prongs round the lit arc coil its bolts leave from. A power cell
hangs under the hub. Team light runs beside the crest, round the hub and
across the back, so the side reads from everywhere.

Nodes: root (hub), Leg0..2 (hips), Head, Head/Barrel (recoils along Z).
"""

import math

import vm
from vm import Vector, rot, tr
from voyagers import o6kit as k

from npcs._truss import AMBER, BRIGHT, DARK, HOSE, LAMP, PIT, STEEL, TEAL, TEAM, WHITE, Dome, arc, body, bolt, light, mark, ring, rod, stencil

COIL = "part:Coil"


def hub(b):
    r = b.bone("")
    body(b, vm.lathe([(.0, .50), (.115, .50), (.140, .53), (.150, .60), (.150, .67), (.125, .71), (.125, .735), (.0, .735)], 16, False, False), DARK, r)
    body(b, vm.lathe([(.0, .735), (.170, .735), (.182, .748), (.182, .775), (.165, .788), (.0, .788)], 20, False, False), STEEL, r)
    for i in range(3):
        a = 120 * i
        light(b, arc(.153, .615, a + 28, a + 92, [(-.018, -.006), (.018, -.006), (.018, .006), (-.018, .006)], 5), TEAM, r, flat=True)
        for s in (-1, 1):  # hip cheeks either side of each leg
            body(b, k.block(.022, .120, .100, .006), WHITE, r, local=rot(y=a) @ tr(.052 * s, .640, .150), flat=True)
            mark(b, vm.moved(vm.cylinder(.024, .020, .010, 8), rot(z=-90 * s)), AMBER, r, local=rot(y=a) @ tr(.063 * s, .640, .155), flat=True)
    # The power cell under the hub.
    body(b, vm.lathe([(.0, .285), (.050, .285), (.078, .305), (.082, .330), (.082, .470), (.070, .500), (.0, .500)], 14, False, False), TEAL, r)
    light(b, vm.band(.365, .425, .087, .087, 2.0, .010, 14), LAMP, r)
    for y in (.348, .442):
        mark(b, vm.band(y - .010, y + .010, .090, .090, 2.0, .014, 14), PIT, r)
    body(b, vm.lathe([(.0, .245), (.022, .250), (.040, .286), (.0, .286)], 12, False, False), DARK, r)


def leg(b, i):
    at = "Leg%d" % i
    h = b.bone(at)
    foot = Vector((0, -.600, .330))  # the ankle, from the hip
    d = foot.normalized()
    tilt = rot(x=-math.degrees(math.atan2(foot.z, -foot.y)))
    body(b, vm.moved(vm.cylinder(.040, .040, .078, 12), tr(-.039, 0, 0) @ rot(z=-90)), STEEL, h, at, flat=True)
    # Two rails and teal lacing, then the steel shin that slides out of them.
    for s in (-1, 1):
        body(b, k.block(.034, .400, .054, .006), WHITE, h, at, tilt @ tr(.042 * s, -.215, 0), ao=False, flat=True)
    for j in range(4):
        y, e = -.085 - .078 * j, 1 if j % 2 else -1
        body(b, rod((-.040 * e, y, 0), (.040 * e, y - .078, 0), .011, 4), TEAL, h, at, tilt, ao=False)
    body(b, k.block(.118, .070, .066, .010), AMBER, h, at, tilt @ tr(0, -.425, 0), flat=True)
    for s in (-1, 1):
        for z in (-.034, .034):
            mark(b, vm.slab([(-.020, -.030), (-.002, -.030), (.020, .030), (.002, .030)], .004, 0, 1), PIT, h, at, tilt @ tr(.026 * s, -.425, z), ao=False, flat=True)
    a, c = d * .44, foot
    body(b, rod(a, c, .026, 8), BRIGHT, h, at, ao=False)
    # Strut from the knee back to the hub.
    body(b, rod(d * .34 + Vector((0, 0, -.02)), (0, -.105, -.035), .012, 6), STEEL, h, at)
    # Foot: ankle ball, a cleated pad with an amber toe.
    y = -.640 + .001
    body(b, vm.ellipsoid(.034, .034, .034, 8, 5), DARK, h, at, tr(*foot))
    body(b, k.block(.120, .040, .130, .010, (.72, .72)), DARK, h, at, tr(0, y + .020, .335), flat=True)
    body(b, k.block(.090, .034, .040, .008, (.80, .5)), AMBER, h, at, tr(0, y + .017, .412), flat=True)


def head(b):
    h = b.bone("Head")
    at = "Head"
    shell = Dome(.200, .150, .235)
    # Yoke: turntable plate and two arms up to the ear bearings.
    body(b, k.block(.300, .030, .220, .008), DARK, h, at, tr(0, -.147, -.01), flat=True)
    for s in (-1, 1):
        body(b, k.sweep([(.135 * s, -.147, -.01), (.205 * s, -.130, -.01), (.228 * s, -.085, -.01), (.228 * s, .035, -.01)], (0, 0, 1),
                        [[(-w, -.014), (w, -.014), (w, .014), (-w, .014)] for w in (.070, .070, .062, .040)]), DARK, h, at, flat=True)
        body(b, vm.moved(vm.cylinder(.056, .050, .024, 12), rot(z=-90 * s)), AMBER, h, at, tr(.234 * s, .010, -.01))
        mark(b, vm.moved(k.bar(.034, .012, .034), rot(z=-90 * s)), PIT, h, at, tr(.254 * s, .010, -.01), flat=True)
    # Dark core, white shell plates in two halves, one swapped for teal.
    body(b, vm.ellipsoid(.190, .140, .222, 16, 9), DARK, h, at)
    for s in (-1, 1):
        for (p0, p1), c in (((24, 88), WHITE), ((93, 158), TEAL if s < 0 else WHITE)):
            body(b, shell.panel(17 * s, 79 * s, p0, p1, .016, .030, 4, 4), c, h, at)
            for la, ph in ((60, p0 + 9), (24, p1 - 9)):
                q, n = shell.on(la * s, ph, .015)
                bolt(b, h, at, k.place(q, n), .009)
        # Chin plates under the seam.
        body(b, shell.panel(22 * s, 66 * s, -58, 6, .012, .026, 3, 3), STEEL, h, at)
        pts = [shell.on(12.6 * s, a, .016) for a in range(44, 147, 14)]
        light(b, vm.ribbon([p for p, _ in pts], [n for _, n in pts], .019, .016), TEAM, h, at)
        q, n = shell.on(43 * s, 60, .025)
        stencil(b, h, at, k.place(q, n), "04", .030, PIT)
    # Amber crest with black chevrons.
    path = [shell.on(0, a, .018)[0] for a in range(26, 160, 12)]
    body(b, k.sweep(path, (1, 0, 0), [(-.036, .024), (-.036, -.004), (-.026, -.016), (.026, -.016), (.036, -.004), (.036, .024)]), AMBER, h, at, flat=True)
    for a in range(44, 146, 20):
        n = shell.on(0, a)[1]
        for s in (-1, 1):
            c = [shell.on(la * s, a + ph, (.043 if la == 0 else .041))[0] for la, ph in ((0, 6), (7.0, -4))]
            mark(b, vm.ribbon(c, [n, n], .020, .012), PIT, h, at, ao=False)
    # Face: a dark mask round the barrel's sleeve, bolted on, with two lamps.
    m = tr(0, .02, .185)
    body(b, ring([(.118, -.05), (.118, .022), (.102, .040), (.078, .040), (.070, .020), (.070, -.05)], 24), DARK, h, at, m, flat=True)
    for a in (45, 135, 225, 315):
        q = m @ rot(z=a) @ tr(0, .098, .041)
        bolt(b, h, at, q, .012, AMBER)
    for s in (-1, 1):
        q = tr(.112 * s, .098, .165) @ rot(y=14 * s)
        body(b, k.block(.056, .050, .060, .009), STEEL, h, at, q, flat=True)
        light(b, vm.moved(vm.cylinder(.018, .016, .008, 12), rot(x=90)), LAMP, h, at, q @ tr(0, 0, .029))
    # Power pack on the back: lamp bar, team bar, vents, and a hose each side.
    body(b, k.block(.250, .170, .110, .016, (.88, .82)), WHITE, h, at, tr(0, .005, -.232), flat=True)
    body(b, k.block(.270, .034, .120, .008), DARK, h, at, tr(0, -.082, -.232), flat=True)
    light(b, k.block(.180, .030, .012, .004), LAMP, h, at, tr(0, .050, -.284) @ rot(x=6), flat=True)
    light(b, k.block(.180, .022, .012, .004), TEAM, h, at, tr(0, .008, -.290) @ rot(x=4), flat=True)
    for j in range(3):
        mark(b, k.bar(.150, .011, .008), PIT, h, at, tr(0, -.022 - .020 * j, -.288))
    for s in (-1, 1):
        mark(b, vm.tube([(.105 * s, -.045, -.250), (.165 * s, -.075, -.235), (.200 * s, -.105, -.160), (.170 * s, -.125, -.070)], .014, 6), HOSE, h, at)


def barrel(b):
    at = "Barrel"
    g = b.bone(at)
    # Along +Z: sleeve, cooling fins, collar, then three prongs round the coil.
    lie = rot(x=90)
    fins = []
    for j in range(4):
        z = .130 + .044 * j
        fins += [(.048, z - .010), (.074, z - .008), (.074, z + .010), (.048, z + .012)]
    body(b, vm.moved(vm.lathe([(.0, .0), (.064, .0), (.064, .100), (.048, .108)] + fins + [(.048, .310), (.0, .310)], 14, False, False), lie), STEEL, g, at, flat=True)
    body(b, ring([(.080, .305), (.090, .315), (.090, .350), (.078, .365), (.040, .365), (.040, .305)], 18), AMBER, g, at, flat=True)
    for j in range(6):
        mark(b, k.bar(.016, .006, .040), PIT, g, at, rot(z=60 * j) @ tr(0, .0905, .332) @ rot(y=24), ao=False)
    body(b, k.block(.050, .040, .190, .008), WHITE, g, at, tr(0, .072, .195), flat=True)
    light(b, k.block(.020, .010, .130, .003), TEAM, g, at, tr(0, .094, .195), flat=True)
    for j in range(3):
        m = rot(z=60 + 120 * j)
        body(b, k.sweep([(0, .066, .345), (0, .100, .420), (0, .110, .530), (0, .070, .655)], (1, 0, 0),
                        [[(-w, -t), (w, -t), (w * .7, t), (-w * .7, t)] for w, t in ((.026, .012), (.028, .015), (.022, .012), (.007, .006))]), WHITE, g, at, m, flat=True)
        mark(b, k.bar(.036, .014, .030), AMBER, g, at, m @ tr(0, .124, .475) @ rot(x=-4), flat=True)
    # The coil: a lit stem wound with steel rings, and the ball the bolt leaves.
    light(b, vm.moved(vm.lathe([(.0, .360), (.038, .360), (.034, .570), (.0, .570)], 8, False, False), lie), COIL, g, at)
    for z, r in ((.410, .052), (.460, .050), (.510, .046), (.555, .040)):
        mark(b, vm.torus(r, .010, 14, 5), BRIGHT, g, at, tr(0, 0, z) @ lie)
    light(b, vm.ellipsoid(.052, .052, .052, 12, 7), COIL, g, at, tr(0, 0, .610))


def build(b):
    hub(b)
    for i in range(3):
        leg(b, i)
    head(b)
    barrel(b)
