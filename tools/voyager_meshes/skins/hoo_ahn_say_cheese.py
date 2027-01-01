"""Say Cheese (Orbit): Hoo-Ahn.

A museum's old folding camera: black grained leather over a walnut case, brass
corners, a carry strap on top and tripod legs with brass points. The front drops
down into a bed with two brass rails, black pleated bellows stretch out of it and
a long brass lens rides at the end. Its shells are three flashbulbs in a rack on
top, its lamp a polished flash dish.
"""

import math

import vm
from skinkit import Skin
from skins import _desert as desert
from skins import _islands as isle
from skins import _siege as g
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

BRASS, BRASS_DK, STEEL, BLACK, LINING = "D8AE5A", "9A7430", "C4C9D0", "17161A", "4A2A1A"
WALNUT, WALNUT_DK, CLOTH = "8A5430", "5E3620", "26242A"
LEATHER = isle.patchy("403D47", "625E6B", 55)
X, F, B, TOP = .545, .665, -.625, .93


def wood(axis, seed=0.0):
    return isle.grain("6E3E22", "A8683C", 24, axis, seed)


def frame(p, m, x0, x1, y0, y1, wide=.050, brass=True, sides=(1, 1, 1, 1)):
    """A walnut frame standing proud of a leather panel, brass at its corners.
    `sides`: left, right, bottom, top."""
    cx, cy, w, high = (x0 + x1) / 2, (y0 + y1) / 2, x1 - x0, y1 - y0
    for on, at, size, axis in ((sides[0], (x0 + wide / 2, cy), (wide, high), 1), (sides[1], (x1 - wide / 2, cy), (wide, high), 1),
                               (sides[2], (cx, y0 + wide / 2), (w, wide), 0), (sides[3], (cx, y1 - wide / 2), (w, wide), 0)):
        if on:
            p(k.block(*size, .026, .006), wood(axis, at[0] * 9 + at[1] * 5), m @ tr(*at, .006), g.INKED)
    if brass:
        c = wide * 1.75
        for q, x, on in ((1, x0, sides[0]), (-1, x1, sides[1])):
            for r, y, on2 in ((1, y0, sides[2]), (-1, y1, sides[3])):
                if on and on2:
                    pts = [(x - .004 * q, y - .004 * r), (x + c * q, y - .004 * r), (x - .004 * q, y + c * r)]
                    p(vm.slab(pts if q * r > 0 else pts[::-1], .020, .004, 1), BRASS, m @ tr(0, 0, .020), g.METAL_I)
                    p.bolts([(x + .022 * q, y + .022 * r, .032)], .008, BRASS_DK, m)


def case(b):
    p = g.Pen(b, "_hull")
    p(k.block(.80, .20, 1.10, .020), WALNUT_DK, tr(0, -.03, .02), g.INKED)
    p(k.block(1.02, .03, 1.22, .010), LINING, tr(0, .085, .02))
    for s in (-1, 1):
        # The sides stay shut, from the foot to the top.
        m, f = g.panel(p, g.flank(X, -.12, TOP - .03, B, F, s), LEATHER, .045, lining=LINING)
        frame(p, m, -.645, .645, -.505, .505, .058)
        g.strip(p, m, 0, -.395, .46)
        g.strip(p, m, 0, .395, .40)
        if s > 0:
            # A little window to look through, and the knob that winds the bed.
            p(k.block(.27, .115, .030, .008), BRASS, m @ tr(-.27, .24, .012), g.METAL_I)
            p(k.block(.215, .066, .034, .006), "7FA3AC", m @ tr(-.27, .24, .013), g.METAL)
            p(g.turned([(.110, 0), (.110, .018), (.092, .026), (.080, .026), (.080, .052), (.066, .062), (.004, .062)], 18), BRASS, m @ tr(.27, .06, 0), g.METAL_I, False)
            p(vm.merge(*[vm.moved(k.bar(.012, .016, .030), rot(z=a) @ tr(0, .080, .038)) for a in range(0, 360, 30)]), BRASS_DK, m @ tr(.27, .06, 0), g.METAL)
            p(g.turned([(.046, .062), (.040, .068), (.004, .069)], 12, cap0=False), WALNUT_DK, m @ tr(.27, .06, 0), g.PLAIN, False)
        else:
            # Three plate holders clipped to the other side.
            for i in range(3):
                p(k.block(.105, .36, .030, .006), (WALNUT, WALNUT_DK, WALNUT)[i], m @ tr(-.28 + .125 * i, .06, .012), g.INKED)
                p(k.block(.050, .026, .020, .004), BRASS, m @ tr(-.28 + .125 * i, .215, .032), g.METAL)
            p(k.block(.42, .034, .040, .006), BRASS, m @ tr(-.155, .10, .014), g.METAL_I)
            p(k.block(.42, .034, .040, .006), BRASS, m @ tr(-.155, -.07, .014), g.METAL_I)
        for z, back in ((F, False), (B, True)):
            m, f = g.panel(p, g.box_ring(0, X, -.12, .225, z, s, back), LEATHER, .045)
            out = 1 if (s > 0) != back else 0
            frame(p, m, -X / 2, X / 2, -.1725, .1725, .058, sides=(1 - out, out, 1, 0))
            g.strip(p, m, -.02 if out else .02, .03, .22 if not back else .18)
    p(k.block(1.00, .050, .040, .008), wood(0, 3), tr(0, .885, B + .02), g.INKED)


def opening(b):
    r = .216
    hole = [(.004, .44 + r), (r, .44 + r), (r, .230)]
    for n, s in (("l", 1), ("r", -1)):
        for name, at, z, back in (("_front_" + n, g.FRONT, F, False), ("_rear_" + n, g.REAR, B, True)):
            p = g.Pen(b, name)
            at = g.side(at, s)
            high = TOP - .035 if not back else TOP - .075
            m, to = g.half(p, at, s, z, X - .004, .230, high, hole, LEATHER, .045, back)
            x0, x1, y0, y1 = g.patch(to, .004, X - .004, .230, high)
            out = 1 if (s > 0) != back else 0
            frame(p, m, x0, x1, y0, y1, .058, sides=(1 - out, out, 0, 1))
            q = to(.33, .765)
            g.strip(p, m, q[0], q[1], .15 if not back else .12)
            # A brass edge round the hole.
            for (a0, a1), (c0, c1) in zip(hole, hole[1:]):
                a, c = to(a0, a1), to(c0, c1)
                p(k.block(abs(c[0] - a[0]) + .022, abs(c[1] - a[1]) + .022, .020, .004), BRASS, m @ tr((a[0] + c[0]) / 2, (a[1] + c[1]) / 2, .006), g.METAL_I)
            if not back:
                # Inside: a walnut bed with a rack to roll the lens on.
                x0, x1, y0, y1 = g.patch(to, .225, X - .03, .250, high - .02)
                p(k.block(x1 - x0, y1 - y0, .022, .006), wood(1, 5 * s), m @ tr((x0 + x1) / 2, (y0 + y1) / 2, -.054), g.INKED)
                q = to(.265, (.250 + high) / 2)
                p(k.block(.034, y1 - y0 - .03, .030, .006), BRASS, m @ tr(q[0], q[1], -.068), g.METAL_I)
                p(vm.merge(*[vm.moved(k.bar(.036, .012, .012), tr(q[0], lerp(y0 + .03, y1 - .03, i / 13), -.086)) for i in range(14)]), BRASS_DK, m, g.METAL)
        # Half the top, with half of what a tidy case has in its lid.
        p = g.Pen(b, "_side_" + n)
        off = tr(*(-Vector(g.side(g.SIDE, s))))
        p(k.block(X - .004, .045, 1.31, .010), LEATHER, off @ tr((X / 2) * s, TOP - .005, .02), g.INKED)
        m = off @ tr(X / 2 * s, TOP + .018, .02) @ rot(x=-90)
        frame(p, m, -X / 2 + .004, X / 2 + .004, -.655, .655, .055, sides=(s < 0, s > 0, 1, 1))
        g.strip(p, m, .03 * s, .30, .030, .34)
        g.strip(p, m, .03 * s, -.30, .030, .34)
        p(k.block(X - .06, .012, 1.22, .004), "7A3A30", off @ tr((X / 2 - .01) * s, TOP - .032, .02))
        p(vm.moved(vm.cylinder(.022, .022, 1.20, 8), off @ tr(X * s, TOP - .012, -.58) @ rot(x=90)), BRASS, None, g.METAL_I, False)
        if s > 0:
            # The strap it is carried by, with a brass ring at each end.
            for z in (-.16, .40):
                p(vm.moved(vm.torus(.036, .011, 12, 6), off @ tr(0, TOP + .045, z) @ rot(z=90)), BRASS, None, g.METAL_I, False)
            path = isle.smooth([(0, TOP + .045, -.16), (0, TOP + .120, -.10), (0, TOP + .150, .12), (0, TOP + .120, .34), (0, TOP + .045, .40)], 3)
            p(isle.paddle(path, [.042] * len(path), [.017] * len(path), 8), "6B3A22", off, g.INKED, False)


def lens(b):
    """The bellows, the board and the lens."""
    p = g.Pen(b, "_cradle")
    p(vm.slab(k.chamfered(.45, .45, .02), .045, .006, 1), WALNUT_DK, tr(0, 0, .50), g.INKED)
    p(k.block(.36, .30, .60, .012), CLOTH, tr(0, 0, .16), g.INKED)
    # Behind it, the hood of cloth the photographer used to stand under.
    p(g.turned([(.155, -.52), (.170, -.60), (.158, -.68), (.172, -.76), (.160, -.86), (.100, -.862)], 18, cap1=False), CLOTH, None, g.INKED, False)
    p(k.block(.30, .30, .40, .012), CLOTH, tr(0, 0, -.34), g.INKED)
    p = g.Pen(b, "_bellows")
    rows, n = [], 11
    for i in range(2 * n + 1):
        t = i / (2 * n)
        r = lerp(.205, .150, t) - (.052 if i % 2 else 0)
        c = r * .72
        rows.append([Vector((x, y, 1.44 * t)) for x, y in ((r, -c), (r, c), (c, r), (-c, r), (-r, c), (-r, -c), (-c, -r), (c, -r))])
    bm = g.h.bmesh.new()
    rings = [[bm.verts.new(v) for v in row] for row in rows]
    for a, c in zip(rings, rings[1:]):
        for j in range(8):
            bm.faces.new((a[j], a[(j + 1) % 8], c[(j + 1) % 8], c[j]))
    p(bm, lambda co: isle.mix("17161B", "6A6672", vm.smoothstep(.100, .19, max(abs(co[0]), abs(co[1])))), None, g.INKED)
    # A brass tube inside and rails under it, so the lens never floats.
    p = g.Pen(b, "_tube_a")
    for s in (-1, 1):
        p(vm.moved(vm.cylinder(.014, .014, 1.02, 8), tr(.120 * s, -.225, .10) @ rot(x=90)), BRASS, None, g.METAL_I, False)
    p(k.block(.30, .026, .050, .005), BRASS, tr(0, -.225, 1.10), g.METAL_I)
    q = g.Pen(b, "_tube_b")
    for s in (-1, 1):
        q(vm.moved(vm.cylinder(.010, .010, .62, 8), tr(.120 * s, -.225, .14) @ rot(x=90)), BRASS_DK, None, g.METAL, False)
    q(vm.slab(k.chamfered(.47, .47, .03), .050, .008, 1), wood(1, 8), tr(0, 0, .725), g.INKED)
    q(vm.slab(k.chamfered(.36, .36, .03), .018, .004, 1), BLACK, tr(0, 0, .755))
    q.bolts([(x * .200, y * .200, .752) for x in (-1, 1) for y in (-1, 1)], .014, BRASS)
    q(g.turned([(.145, .755), (.145, .775), (.128, .785), (.128, .98), (.140, .99), (.140, 1.05), (.128, 1.06), (.114, 1.07), (.114, 1.30), (.126, 1.33), (.150, 1.37), (.150, 1.55), (.160, 1.56), (.160, 1.645), (.150, 1.660), (.134, 1.660), (.128, 1.60)], 22, cap0=False, cap1=False), BRASS, None, g.METAL_I, False)
    q(vm.merge(*[g.turned([(r, z - .010), (r + .007, z - .006), (r + .007, z + .006), (r, z + .010)], 22, cap0=False, cap1=False) for r, z in ((.128, .84), (.128, .92), (.114, 1.14), (.114, 1.22), (.150, 1.42), (.150, 1.50))]), BRASS_DK, None, g.METAL, False)
    q(vm.merge(*[vm.moved(k.bar(.016, .012, .045), rot(z=a) @ tr(0, .141, 1.02)) for a in range(0, 360, 24)]), BRASS_DK, None, g.METAL)
    q(g.turned([(.151, 1.375), (.153, 1.38), (.153, 1.405), (.151, 1.41)], 22, cap0=False, cap1=False), BLACK, None, g.PLAIN, False)
    # Focus lever, glass, and the heat behind the glass after a shot.
    q(vm.tube([(.10, .10, 1.02), (.17, .17, 1.02)], .012, 6), STEEL, None, g.METAL, False)
    q(vm.ellipsoid(.026, .026, .026, 8, 6), WALNUT_DK, tr(.175, .175, 1.02), g.INKED, False)
    q.lit(g.turned([(.130, 1.615), (.112, 1.622)], 20, cap0=False, cap1=False), "var:_heat_mat", None, False)
    q(vm.ellipsoid(.114, .114, .040, 18, 8), lambda co: isle.mix("20303A", "A9D2DA", vm.smoothstep(-.10, .13, co[0] * .5 + co[1])), tr(0, 0, 1.600), g.METAL, False)
    q(vm.moved(vm.ellipsoid(.030, .018, .006, 8, 5), tr(-.040, .052, 1.634) @ rot(z=35)), "F4FBFC", None, g.PLAIN, False)


def bulbs(b):
    p = g.Pen(b, "_cradle")
    # The rack that lifts them out of the top.
    for s in (-1, 1):
        p(k.block(.026, .30, .10, .005), BRASS, tr(.185 * s, .270, -.32), g.METAL_I)
    p(k.block(.42, .030, .13, .006), BRASS, tr(0, .405, -.32), g.METAL_I)
    for i in range(3):
        q = g.Pen(b, "_shells[%d]" % i)
        q(vm.lathe([(.030, .180), (.036, .186), (.036, .240), (.028, .250)], 10), BRASS_DK, None, g.METAL_I, False)
        q.lit(vm.lathe([(.024, .246), (.050, .280), (.056, .315), (.046, .350), (.020, .372), (.002, .376)], 12), "glow:FFF0CC", None, False)
        q(vm.moved(vm.torus(.051, .006, 12, 5), tr(0, .290, 0)), BRASS, None, g.METAL, False)


def dish(b):
    at = tr(0, 0, .075)
    p = g.Pen(b, "_lamp")
    p(g.turned([(.030, -.150), (.062, -.140), (.070, -.060), (.130, -.020), (.176, .050), (.186, .090), (.178, .094)], 20, cap1=False), STEEL, at, g.METAL_I, False)
    p(g.turned([(.178, .093), (.166, .055), (.118, -.004), (.040, -.024)], 20, cap0=False, cap1=False), "F4F1E6", at, "rgb:FFFFFF+metal+bright", False)
    p.lit(vm.ellipsoid(.062, .062, .070, 14, 9), "var:_lamp_mat", at @ tr(0, 0, .040), False)
    p.lit(g.turned([(.150, .052), (.100, .006)], 20, cap0=False, cap1=False), "var:_lamp_mat", at, False)
    p(g.turned([(.183, .078), (.194, .086), (.186, .098)], 20, cap0=False, cap1=False), BRASS, at, g.METAL, False)
    p(g.pin(.020, .40, 8, .003), BRASS, None, g.METAL, False)


def legs(b):
    for i, s, hip, thigh, shin, foot in g.leg_pens(b):
        hip(vm.lathe([(.110, -.12), (.138, -.10), (.138, .05), (.115, .075)], 14), WALNUT_DK, None, g.INKED, False)
        hip(vm.lathe([(.140, -.045), (.148, -.038), (.148, -.002), (.140, .005)], 14, cap0=False, cap1=False), BRASS, None, g.METAL_I, False)
        for q in (-1, 1):
            hip(vm.slab([(-.02, -.10), (.11, -.08), (.13, .02), (.08, .08), (-.02, .07)], .030, .006, 1), BRASS, tr(.082 * q, 0, 0) @ rot(y=-90), g.METAL_I)
        # Thigh: a walnut beam between brass caps.
        thigh(g.pin(.078, .200, 14), BRASS, None, g.METAL_I, False)
        thigh(k.block(.130, .140, .42, .016), wood(2, i * 3.0), tr(0, 0, .28), g.INKED)
        for z in (.10, .46):
            thigh(k.block(.146, .156, .050, .008), BRASS, tr(0, 0, z), g.METAL_I)
        # Shin: two rods, a clamp, and one that slides out between them.
        shin(g.pin(.092, .190, 16), BRASS, None, g.METAL_I, False)
        shin(g.pin(.034, .224, 8, .004), BRASS_DK, None, g.METAL, False)
        for q in (-1, 1):
            shin(g.rod(.03, .44, .036, .036, 9), wood(2, i * 3.0 + q), tr(.050 * q, .01, 0), g.INKED, False)
        shin(g.rod(.24, .63, .044, .034, 9), wood(2, i * 3.0 + 7), tr(0, -.006, 0), g.INKED, False)
        shin(k.block(.170, .120, .060, .010), BRASS, tr(0, .005, .41), g.METAL_I)
        shin(vm.tube([(.080, .01, .41), (.125, .01, .41)], .014, 6), STEEL, None, g.METAL, False)
        shin(k.block(.056, .014, .20, .004), "1C1A20", tr(0, .056, .24))
        shin.lit(k.block(.030, .014, .165, .003), "team", tr(0, .062, .24))
        # Foot: a brass point in a small spiked shoe.
        foot(vm.lathe([(.012, -.130), (.042, -.105), (.058, -.040), (.064, .030), (.056, .046)], 12), BRASS, None, g.METAL_I, False)
        foot(vm.lathe([(.100, -.128), (.104, -.118), (.098, -.106), (.050, -.090)], 14), BRASS_DK, None, g.METAL_I, False)
        foot(vm.lathe([(.066, -.010), (.072, -.004), (.072, .012), (.066, .018)], 12, cap0=False, cap1=False), BRASS_DK, None, g.METAL, False)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["chassis", "gun@_cradle", "gun@_tube_a", "gun@_tube_b", "shells", "lamp@_lamp", "fronts", "sides", "rears", "leg"])
    case(b)
    opening(b)
    lens(b)
    bulbs(b)
    dish(b)
    legs(b)
    desert.slim(b, 24800)
