"""War Beetle (Deep Space): Q.U.I.N.N., a rhinoceros beetle on six wheels.

Two grooved wing cases over clear wings, a horned shield behind the head, and
on the ram's own hinge a head with a long forked horn, mandibles, clubbed
feelers and the lip it plows with.
"""

import math

import vm
from skinkit import Skin
from skins._clockwork import FRONT, rivets
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

BARK, GOLD, RICH, BLACK = "5C4418m", "D09A34m", "F0C254m", "20180C"
LIGHT = "D4F25Ag"
C, RX, RY, RZ = Vector((0, .195, -.215)), .555, .415, .640  # the shell's egg


def over(u, v, lift=0.0):
    """A point of the left wing case: u 0 at the seam to 1 at its edge, v 0 at
    the shoulder to 1 at the tail. Five grooves run down it."""
    a = math.radians(lerp(22, 176, v))
    phi = math.radians(lerp(1.2, 100 + 6 * math.sin(math.pi * v), u))
    groove = .013 * (1 - abs(math.cos(phi * 5.2)) ** .5) * math.sin(math.pi * min(1, v * 1.06)) ** .6
    r = 1 - groove * 1.8 + lift
    wide = math.sin(a) ** .72
    return Vector((C.x + RX * r * wide * math.sin(phi), C.y + RY * r * wide * math.cos(phi) * (1.0 if phi < math.pi / 2 else .9), C.z + RZ * math.cos(a) * r))


def sheen(co):
    """Dark gold, going green toward the tail and bright along the back."""
    a, b, c = k.srgb("8A6420"), k.srgb("E2B04A"), k.srgb("8C8A32")
    up = smoothstep(.0, .60, co[1])
    base = a + (b - a) * up
    return tuple(base + (c - base) * .55 * smoothstep(-.15, -.80, co[2]))


def shells(s):
    for i, e in ((0, -1), (1, 1)):
        side = vm.scl(e, 1, 1)
        p = s.on("_shells[%d]" % i, like="_body")
        out, lining = k.shell([[over(u / 18, v / 16) for v in range(17)] for u in range(19)], .022)
        p.add(vm.moved(out, side), sheen)
        p.add(vm.moved(lining, side), "3A2C10")
        # The team line runs all the way round the hem.
        hem = [over(.90, v / 20, .014) for v in range(1, 20)]
        p.add(vm.moved(vm.tube(hem, .0145, 6), side), "team")
        p.add(vm.moved(vm.tube([over(1.0, v / 16, .004) for v in range(17)], .013, 5), side), RICH)
        for v in (.26, .44, .62):
            a, b, c, d = (over(u, w, .016) for u, w in ((.40, v), (.47, v + .05), (.40, v + .12), (.33, v + .05)))
            n = (b - d).cross(c - a).normalized()
            if n.y < 0:
                n = -n
            p.add(vm.moved(k.shard([q + n * h for q in (a, b, c, d) for h in (-.014, .008)], .004), side), LIGHT, flat=True)
        # The flying wings, flat under them in two joints: far too small.
        w, tip = s.on("_wings[%d]" % i), s.on("_wing_tips[%d]" % i)
        blade = [(-.012, 0), (.030, .02), (.125, -.10), (.165, -.28), (.120, -.46), (.0, -.46)]
        for pen, pts, veins in ((w, blade, ((.02, 0, .04, -.45), (.03, -.02, .15, -.27))),
                                (tip, [(-.045, 0), (.070, 0), (.075, -.14), (.045, -.28), (.010, -.33), (-.040, -.20)], ((0, 0, .008, -.30), (.02, -.02, .062, -.16)))):
            drop = lambda x, z: -.004 if pen is w else -.10 * (z / -.33) ** 2
            for y0, color in ((0, "FFE9B4c"),):
                bm = vm.slab([(x * e, z) for x, z in (pts if e > 0 else pts[::-1])], .006, 0)
                bm = vm.moved(bm, rot(x=90))
                for v in bm.verts:
                    v.co.z = -v.co.z if v.co.z > .021 else v.co.z
                    v.co.y += drop(v.co.x, v.co.z)
                pen.add(bm, color)
            for x0, z0, x1, z1 in veins:
                pen.add(vm.tube([(lerp(x0, x1, q / 3) * e, drop(0, lerp(z0, z1, q / 3)) + .004, lerp(z0, z1, q / 3)) for q in range(4)], .006, 4), GOLD)
    p = s.on("_body")
    p.add(vm.ellipsoid(.50, .15, .58, 22, 10), BLACK, tr(0, .185, -.20))


def shield(s):
    """The plate behind the head, with the short horn on it."""
    p = s.on("_body")
    rows = []
    for u in range(21):
        phi = math.radians(lerp(-104, 104, u / 20))
        col = []
        for v in range(8):
            t = v / 7
            wide = lerp(.86, .60, t ** 1.6) + .05 * math.sin(math.pi * t)
            ridge = .055 * math.exp(-(phi / .26) ** 2) * math.sin(math.pi * min(1, t * .9 + .15))
            col.append((math.sin(phi) * .545 * wide, .185 + math.cos(phi) * (.400 * wide + ridge) * (1.0 if abs(phi) < math.pi / 2 else .9), lerp(.250, .600, t) - .030 * abs(math.sin(phi))))
        rows.append(col)
    out, lining = k.shell(rows, .024)
    p.add(out, lambda co: tuple(k.srgb("4A3512") + (k.srgb("B5842E") - k.srgb("4A3512")) * smoothstep(.05, .60, co[1])))
    p.add(lining, BLACK)
    p.add(vm.tube([Vector(c[0]) for c in rows], .017, 6), RICH)
    p.add(vm.tube([Vector(c[-1]) for c in rows], .015, 6), RICH)
    p.add(vm.tube([Vector(c[4]) + (Vector(c[4]) - Vector((0, .185, .45))).normalized() * .006 for c in rows[2:-2]], .0125, 5), "team")
    p.add(vm.ellipsoid(.30, .24, .10, 18, 8), BLACK, tr(0, .185, .53))
    p.add(vm.tube([Vector(q) for q in ((0, .50, .40), (0, .62, .43), (0, .715, .51), (0, .760, .62), (0, .765, .72))], .06, 10, [.080, .055, .038, .022, .002]), k.fade("4A3512", "E0B04A", .55, .75, 1))


def horned(s):
    p = s.on("_blade")
    p.add(vm.ellipsoid(.235, .185, .235, 20, 12), k.fade("2C200C", "7A5A20", .05, .36, 1), tr(0, .185, .070))
    # The long horn sweeps up and forks.
    a = [Vector(q) for q in ((0, .24, .19), (0, .33, .36), (0, .52, .50), (0, .76, .55), (0, .93, .52))]
    from skinkit import curve
    main = curve(a, 4)
    horn = k.fade("3A2A0E", "D8A440", .35, 1.08, 1)
    p.add(vm.tube(main, .08, 12, [lerp(.108, .046, (i / (len(main) - 1)) ** .75) for i in range(len(main))]), horn)
    for e in (-1, 1):
        tine = curve([Vector(q) for q in ((0, .90, .525), (.055 * e, .975, .525), (.125 * e, 1.045, .550), (.150 * e, 1.125, .610))], 3)
        p.add(vm.tube(tine, .04, 9, [lerp(.046, .005, (i / (len(tine) - 1)) ** 1.3) for i in range(len(tine))]), horn)
        # Teeth up the inside of the horn.
        p.add(vm.tube([Vector((.05 * e, .46, .455)), Vector((.085 * e, .52, .500)), Vector((.100 * e, .575, .570))], .02, 7, [.026, .017, .003]), horn)
        # Faceted eyes in brass sockets.
        m = tr(.185 * e, .215, .180) @ rot(y=48 * e, x=-8)
        p.add(vm.torus(.058, .014, 16, 6), GOLD, m @ FRONT)
        p.add(vm.ellipsoid(.055, .055, .040, 10, 6), "FFD84Ag", m, flat=True)
        p.add(vm.tube([Vector((.135 * e, .335, .20)), Vector((.200 * e, .315, .235)), Vector((.255 * e, .255, .215))], .02, 7, [.014, .024, .010]), GOLD)
    for i, e in ((0, -1), (1, 1)):
        f = s.on("_feelers[%d]" % i)
        pts = [Vector((x * e, y, z)) for x, y, z in ((0, 0, 0), (.090, .060, .040), (.170, .055, .120), (.215, .030, .200))]
        f.add(vm.tube(curve(pts, 3), .011, 6), BARK)
        for j in range(3):
            f.add(vm.ellipsoid(.009, .058, .017, 8, 5), GOLD, tr(*pts[-1]) @ rot(x=78 - 34 * j, y=-10 * e) @ tr(0, .045, 0))
        j = s.on("_jaws[%d]" % i)
        jaw = curve([Vector((x * e, y, z)) for x, y, z in ((0, 0, -.03), (.085, -.010, .07), (.075, -.020, .180), (-.020, -.025, .245))], 3)
        j.add(vm.tube(jaw, .03, 8, [lerp(.044, .006, (q / (len(jaw) - 1)) ** 1.4) for q in range(len(jaw))]), k.fade("2A1E0A", "A87A2A", 0, .24))
    # The lip it plows with: as wide as the ram it replaces, and as low.
    cols = 14
    grid = []
    for q in range(cols + 1):
        t = q / cols * 2 - 1
        x, back = t * .575, .115 * abs(t) ** 1.8
        grid.append([(x, y, z - back) for y, z in ((.105 - .035 * abs(t), .160), (.030, .205), (-.060, .222), (-.150, .240), (-.235, .290))])
    out, lining = k.shell(grid, .030)
    p.add(out, k.fade("8A6420", "D6A440", -.22, .10, 1))
    p.add(lining, BLACK)
    p.add(vm.tube([Vector(c[-1]) for c in grid], .016, 6), RICH)
    p.add(vm.tube([Vector(c[0]) + Vector((0, .008, .006)) for c in grid], .0155, 6), "team")
    p.add(rivets([(Vector(c[2]) + Vector((0, 0, .003)), (0, .1, 1)) for c in grid[1:-1:2]], .016), RICH)
    for e in (-1, 1):
        p.add(k.block(.065, .090, .26, .012), BARK, tr(.33 * e, -.045, .0), flat=True)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["@_dish", "@_pennants", "patch", "name_plate", *range(27, 45), 49, 54])
    shells(s)
    shield(s)
    horned(s)
