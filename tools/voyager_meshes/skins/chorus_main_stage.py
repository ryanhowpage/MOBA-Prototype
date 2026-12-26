"""Main Stage (Deep Space): Chorus.

The comms mast plays the lead on a floating round stage: two leaning speaker
stacks that thump on the beat, a truss arch with lamps, a star on top and a
floor that lights up. The stage is its own set of pivots
(entities/models/skins/chorus_main_stage.gd); the flags and the trunk cable of
the default look are gone. The team light runs right round the stage's edge.
"""

import math

import vm
from skinkit import Skin
from vm import lerp, rot, tr
from voyagers import o6kit as k

BLACK, CASE, EDGE = "26233A", "4B4468", "675E88"
PINK, CYAN, GOLD, SILVER = "FF3E98", "35D2F2", "FFC93C", "D4D8E6"
BEAT, GLOW = "var:_beat_mat", "var:_gold_mat"


def cone(pen, at, r, color, lit):
    """A loudspeaker facing +Z: a bright surround, a dark dish, a lit cap."""
    m = at @ rot(x=90)
    pen.add(vm.lathe([(r * 1.16, -.012), (r * 1.16, .008), (r * 1.02, .020), (r * .94, .010)], 15, False, False), "%sm" % SILVER, local=m)
    pen.add(vm.lathe([(r * 1.0, .006), (r * .93, .030), (r * .80, .030), (r * .72, .010)], 15, False, False), color, local=m)
    pen.add(vm.lathe([(r * .74, .014), (r * .34, -.022), (r * .30, -.022)], 13, False, False), "2B2838n", local=m)
    pen.add(vm.ellipsoid(r * .34, r * .20, r * .34, 10, 5), lit, local=m @ tr(0, -.018, 0))


def stack(s, node, q):
    """Three cabinets, each turned a little on the one below."""
    pen, y = s.on(node), 0.0
    for i, (w, h, d, turn) in enumerate(((.330, .480, .290, 0), (.310, .440, .270, 5 * q), (.270, .330, .230, -6 * q))):
        m = tr(0, y + h / 2, 0) @ rot(y=turn)
        pen.add(k.block(w, h - .012, d, .020), CASE, local=m, flat=True)
        pen.add(k.block(w * .90, h * .90, .020, .006), BLACK, local=m @ tr(0, 0, d / 2), flat=True)
        # Steel corners and a lit line down both front edges.
        for x in (-1, 1):
            pen.add(k.bar(.012, h * .84, .012), BEAT if i % 2 == 0 else GLOW, local=m @ tr(x * w * .485, 0, d * .485), flat=True)
            for v in (-1, 1):
                pen.add(k.bar(.046, .046, .046), "%sm" % SILVER, local=m @ tr(x * (w / 2 - .014), v * (h / 2 - .022), d / 2 - .012), flat=True)
        low, high = (PINK, GOLD) if i != 1 else (CYAN, GOLD)
        big = min(w, h * .66) * .37
        cone(pen, m @ tr(0, -h * .5 + big * 1.32 + .02, d / 2 + .012), big, low, BEAT)
        cone(pen, m @ tr(0, h * .5 - big * .62 - .036, d / 2 + .012), big * .50, high, GLOW)
        # The back: a jack panel and a handle.
        pen.add(k.block(w * .56, h * .34, .014, .004), EDGE, local=m @ tr(0, 0, -d / 2 - .004), flat=True)
        pen.add(vm.tube([(-.05, h * .30, -d / 2), (-.05, h * .30, -d / 2 - .034), (.05, h * .30, -d / 2 - .034), (.05, h * .30, -d / 2)], .009, 5), "%sm" % SILVER, local=m)
        y += h


def arch_at(t):
    """A point of the arch, t 0 (its left foot) to 1, in the pivot's space."""
    a = math.pi * t
    n = 2.7
    c, sn = math.cos(a), math.sin(a)
    x = math.copysign(abs(c) ** (2 / n), c) * lerp(.52, .66, min(math.sin(a) * 1.3, 1))
    return (x, 2.10 * abs(sn) ** (2 / n) + .03, .0)


def arch(s):
    pen = s.on("_arch")
    # Even steps along it, so the truss keeps one pitch.
    fine = [arch_at(i / 240) for i in range(241)]
    run = [0.0]
    for p, q in zip(fine, fine[1:]):
        run.append(run[-1] + math.dist(p, q))
    n = 28
    pts, j = [], 0
    for i in range(n + 1):
        while run[j] < run[-1] * i / n - 1e-9:
            j += 1
        pts.append(fine[j])
    mid = (0, .9)
    inner = []
    for i, p in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, n)]
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        nx, ny = (b[1] - a[1]) / d, -(b[0] - a[0]) / d
        if nx * (mid[0] - p[0]) + ny * (mid[1] - p[1]) < 0:
            nx, ny = -nx, -ny
        inner.append((p[0] + nx * .085, p[1] + ny * .085))
    for z in (-.036, .036):
        pen.add(vm.tube([(x, y, z) for x, y, _ in pts], .0155, 5), "%sm" % SILVER)
    pen.add(vm.tube([(x, y, 0) for x, y in inner], .0155, 5), "%sm" % SILVER)
    zig = [(*inner[i], 0) if i % 2 else (pts[i][0], pts[i][1], .036 * (1 if i % 4 else -1)) for i in range(n + 1)]
    pen.add(vm.tube(zig, .008, 4), "A9AEC4m")
    # Bulbs along the front of the arch.
    for i in range(2, n - 1, 2):
        pen.add(vm.ellipsoid(.021, .021, .021, 7, 4), BEAT if i % 4 else GLOW, local=tr(pts[i][0], pts[i][1], .058))
    # Two sleeping lamps beside the ones that sweep, feet, and a sign board.
    for q in (-1, 1):
        lamp(pen, tr(.17 * q, 1.94, .10) @ rot(x=-24, z=-7 * q), .8, BEAT if q > 0 else GLOW)
        pen.add(k.block(.130, .050, .150, .012), EDGE, local=tr(.50 * q, .020, 0), flat=True)


def lamp(pen, m, size, lit):
    """A stage lamp shining down its own -Y, with barn doors."""
    r = .062 * size
    pen.add(vm.lathe([(.0, .075 * size), (r * .72, .070 * size), (r, .02 * size), (r * 1.05, -.055 * size), (r * .86, -.060 * size)], 14, False, False), "4A4562", local=m)
    pen.add(vm.cylinder(r * .86, r * .86, .010, 14), lit, local=m @ tr(0, -.058 * size, 0))
    for i in range(4):
        pen.add(k.block(r * 1.5, .066 * size, .007, .002, (.72, 1)), "%s" % BLACK, local=m @ rot(y=90 * i) @ tr(0, -.088 * size, r * 1.16) @ rot(x=-20) @ rot(x=180), flat=True)
    pen.add(vm.tube([(-r * 1.25, 0, 0), (-r * 1.25, .10 * size, 0), (r * 1.25, .10 * size, 0), (r * 1.25, 0, 0)], .008, 5), "%sm" % SILVER, local=m)


def star(s):
    pen = s.on("_star")
    n, out, inn = 5, .165, .078
    pts = [((out, inn)[i % 2] * math.sin(i * math.pi / n), (out, inn)[i % 2] * math.cos(i * math.pi / n)) for i in range(2 * n)][::-1]
    pen.add(k.plate(pts, .052, .012), GOLD, flat=True)
    small = [(x * .70, y * .70) for x, y in pts]
    for z in (-1, 1):
        pen.add(k.plate(small, .012, .003), GLOW, local=tr(0, 0, .028 * z), flat=True)
    for i in range(n):
        a = 2 * math.pi * i / n
        pen.add(vm.ellipsoid(.017, .017, .017, 8, 5), "FFF3C4g", local=tr(math.sin(a) * out * .92, math.cos(a) * out * .92, 0))
    pen.add(vm.cylinder(.016, .016, .10, 8), "%sm" % SILVER, local=tr(0, -.16, 0))


def floor(s):
    pen, r = s.on("_floor"), .690
    pen.add(vm.lathe([(.30, -.085), (r - .13, -.075), (r - .03, -.040), (r, -.012), (r, .040), (r - .015, .052), (0, .052)], 40, True, False), CASE)
    # Team light all round the edge, a pink rail over it.
    pen.add(vm.lathe([(r + .001, -.010), (r + .014, -.006), (r + .014, .022), (r + .001, .026)], 40, False, False), "team")
    pen.add(vm.torus(r - .012, .012, 40, 6), BEAT, local=tr(0, .050, 0))
    # Tiles: a ring of wedges that light in turn round a mirror disc.
    m = 16
    for i in range(m):
        for r0, r1, off in ((.27, .43, 0), (.45, .635, 1)):
            a0, a1 = 2 * math.pi * (i + .06) / m, 2 * math.pi * (i + .94) / m
            am = (a0 + a1) / 2
            pts = [(r0 * math.cos(a0), r0 * math.sin(a0)), (r1 * math.cos(a0), r1 * math.sin(a0)), (r1 * 1.015 * math.cos(am), r1 * 1.015 * math.sin(am)),
                   (r1 * math.cos(a1), r1 * math.sin(a1)), (r0 * math.cos(a1), r0 * math.sin(a1))]
            kind = (i + off) % 4
            pen.add(vm.slab(pts, .010, .002, 1), (BEAT, "4B3F63n", GLOW, "4B3F63n")[kind], local=tr(0, .055, 0) @ rot(x=-90), flat=True)
    pen.add(vm.cylinder(.245, .245, .012, 28, .004), "%sm" % SILVER, local=tr(0, .050, 0))
    # Hover pods under the stage.
    for i in range(3):
        a = math.pi / 3 + 2 * math.pi * i / 3
        pen.add(vm.lathe([(.070, .03), (.086, -.02), (.060, -.055), (.044, -.045)], 12, False, False), EDGE, local=tr(.50 * math.cos(a), -.060, .50 * math.sin(a)))
        pen.add(vm.cylinder(.046, .046, .008, 12), BEAT, local=tr(.50 * math.cos(a), -.108, .50 * math.sin(a)))


def build(b):
    s = Skin(b, __file__)
    b.keep_part("_beams[0]")
    b.keep_part("_beams[1]")
    # The pod's fins and thruster bells would stand in the floor.
    s.body(drop=["flags", "flag", "trunk"] + list(range(23, 40)) + list(range(134, 144)) + list(range(166, 176)) + list(range(198, 208))
           + [2, 3, 72, 74, 85, 89, 156, 188, 220, 160, 192, 224])
    floor(s)
    stack(s, "_stack_l", 1)
    stack(s, "_stack_r", -1)
    arch(s)
    star(s)
    for i, lit in enumerate((GLOW, BEAT)):
        lamp(s.on("_lamps[%d]" % i), tr(0, 0, 0), 1.25, lit)
