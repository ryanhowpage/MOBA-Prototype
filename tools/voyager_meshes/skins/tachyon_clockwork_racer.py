"""Clockwork Racer (Deep Space): Tachyon, wound up and on the start line.

A sealed leather helmet with brass goggles (one lens still a step ahead of the
other), an open clock in her chest, a winding key on her back and six exhaust
pipes swept up behind her shoulders.
"""

import math

import vm
from skinkit import Skin, curve
from skins._clockwork import FRONT, cog, key, rivets, spokes
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

BRASS, RICH, COPPER, STEEL = "DDA940m", "F2C25Am", "B06C36m", "C4CAD4m"
LEATHER, DARK, CREAM = "7A4222", "3A2116", "F4ECD8"


def leather(co):
    a, c = k.srgb("5E3019"), k.srgb("9A5A30")
    return tuple(a + (c - a) * smoothstep(-.10, .20, co[1]))


def helmet(s):
    p = s.on("head")
    # Six stitched panels, a rolled brow and ear flaps.
    n, rows = 36, 9
    import bmesh
    bm, loops = bmesh.new(), []
    for j in range(rows):
        t = j / (rows - 1) * math.pi * .5
        loops.append([bm.verts.new((math.sin(a) * .158 * r, .035 + .155 * math.sin(t), math.cos(a) * .185 * r - .012)) for a, r in
                      ((2 * math.pi * i / n, math.cos(t) * (1 - .030 * max(0, 1 - abs(((i + 3) % 6) - 3) * 1.4)) + 1e-4) for i in range(n))])
    for a, c in zip(loops, loops[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], c[(i + 1) % n], c[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    p.add(bm, leather)
    p.add(vm.torus(1.0, .06, 32, 6), DARK, tr(0, .036, -.012) @ vm.scl(.160, .16, .187))
    p.add(vm.ellipsoid(.022, .012, .022, 10, 5), BRASS, tr(0, .192, -.012))
    # A cream racing stripe front to back.
    stripe = [(0, .035 + .160 * math.sin(a), .190 * math.cos(a) - .012) for a in [math.radians(x) for x in range(14, 170, 13)]]
    p.add(vm.ribbon(stripe, [(0, y - .035, z + .012) for _, y, z in stripe], .046, .008), CREAM)
    # The strap and the goggles on it.
    p.add(vm.band(.018, .058, .166, .193, 2.0, .010, 24, 0, -.012), DARK)
    p = s.on("_goggles", like="head")
    for e, ahead in ((1, 0.0), (-1, .052)):
        m = tr(.066 * e, .030, .150) @ rot(y=11 * e) @ FRONT
        p.add(vm.lathe([(.066, -.030), (.066, .014 + ahead), (.072, .018 + ahead), (.072, .034 + ahead), (.060, .040 + ahead), (.052, .032 + ahead)], 20), BRASS, m)
        if ahead:
            for y in (.012, .034):
                p.add(vm.torus(.068, .0055, 18, 4), RICH, m @ tr(0, y, 0))
        p.add(vm.lathe([(.055, .024 + ahead), (.040, .036 + ahead), (.018, .042 + ahead), (0, .043 + ahead)], 14), "core", m)
    p.add(k.block(.030, .020, .026, .005), BRASS, tr(0, .032, .172), flat=True)
    p = s.on("head")
    # A brass breather sealed over the mouth.
    p.add(vm.loft([(-.135, .062, .070, 2.6, 0, .062), (-.100, .088, .086, 2.6, 0, .066), (-.050, .102, .096, 2.6, 0, .066), (-.015, .098, .094, 2.4, 0, .062)], 20, cap0=.15, cap1=0.0), "B8843Am")
    for i in range(4):
        p.add(k.bar(.056 - .007 * i, .008, .010), DARK, tr(0, -.052 - .018 * i, .162 - .008 * i))
    for e in (-1, 1):
        p.add(vm.lathe([(.026, 0), (.026, .024), (.020, .030), (0, .030)], 12), STEEL, tr(.070 * e, -.085, .125) @ rot(y=38 * e) @ FRONT)
    for i, e in ((0, -1), (1, 1)):
        p = s.on("_ears[%d]" % i)
        m = rot(y=90 * e)
        p.add(cog(.098, .058, 12, .024), BRASS, m @ tr(0, 0, .004), flat=True)
        p.add(spokes(.066, 5, .015, .014, .006), BRASS, m, flat=True)
        p.add(vm.lathe([(.034, 0), (.034, .030), (.022, .040), (0, .042)], 14), COPPER, m @ FRONT)


def clock(s):
    p = s.on("torso")
    m = tr(0, .455, .125) @ rot(x=-4)
    p.add(vm.lathe([(.172, -.05), (.172, .020), (.160, .034), (.146, .034), (.140, .014), (0, .012)], 32), CREAM, m @ FRONT)
    p.add(vm.torus(.160, .016, 32, 6), BRASS, m @ tr(0, 0, .026) @ FRONT)
    p.add(vm.torus(.139, .0055, 30, 4), "team", m @ tr(0, 0, .020) @ FRONT)
    p.add(vm.lathe([(.098, .010), (.098, .015), (0, .015)], 24), "6A4426", m @ FRONT)
    for i in range(12):
        p.add(k.bar(.006 if i % 3 else .010, .014 if i % 3 else .022, .004), DARK + "n", m @ rot(z=30 * i) @ tr(0, .118, .016))
    p.add(vm.cylinder(.020, .016, .040, 10, .004), BRASS, m @ tr(0, .176, .0))
    p.add(vm.ellipsoid(.028, .016, .020, 10, 5), RICH, m @ tr(0, .222, 0))
    for i, (r, n, c, z) in enumerate(((.052, 12, BRASS, .004), (.036, 9, STEEL, .010), (.028, 8, COPPER, .012))):
        q = s.on("_cogs[%d]" % i)
        q.add(cog(r, r * .55, n, .010, False), c, tr(0, 0, z), flat=True)
        q.add(spokes(r * .62, 4, r * .20, .006), c, tr(0, 0, z))
        q.add(vm.lathe([(r * .22, 0), (r * .18, .012), (0, .014)], 8), RICH, tr(0, 0, z) @ FRONT)
    q = s.on("_dial")
    q.add(vm.slab([(-.006, -.030), (.006, -.030), (.004, .080), (.012, .080), (0, .118), (-.012, .080), (-.004, .080)], .006, 0), "D8452An", tr(0, -.025, .030))
    q.add(vm.lathe([(.013, 0), (.010, .010), (0, .012)], 10), BRASS, tr(0, -.025, .026) @ FRONT)


def engine(s):
    """What the key winds: a brass barrel, copper bands, the pipes' roots."""
    p = s.on("torso")
    p.add(vm.lathe([(.05, -.205), (.092, -.190), (.098, -.165), (.098, .165), (.092, .190), (.05, .205)], 20), "9C6A30m", tr(0, .285, -.200) @ rot(z=90))
    for x in (-.16, -.055, .055, .16):
        p.add(vm.torus(.099, .0085, 20, 4), BRASS, tr(x, .285, -.200) @ rot(z=90))
    p.add(k.block(.17, .26, .10, .014), LEATHER, tr(0, .50, -.165), flat=True)
    p.add(vm.lathe([(.075, 0), (.075, .016), (.052, .026), (.034, .026)], 18), BRASS, tr(0, .50, -.208) @ rot(x=-90))
    p.add(rivets([((x, y, -.215), (0, 0, -1)) for x in (-.068, .068) for y in (.395, .605)], .010), BRASS)
    # Her team across the barrel: the light at her belt sits below it.
    p.add(k.block(.090, .070, .016, .006), DARK, tr(0, .285, -.298), flat=True)
    p.add(k.block(.072, .050, .016, .005), "team", tr(0, .285, -.303), flat=True)
    key(s.on("_key"), tr(), .080, STEEL, BRASS)
    for i, e in ((0, -1), (1, 1)):
        p = s.on("_pipes[%d]" % i, like="torso")
        for j in range(3):
            a = .060 * j
            pts = curve([Vector((x * e, y, z)) for x, y, z in ((.115 + a * .3, .285 - .045 + .045 * j, -.205), (.245 + a, .300 + a * .8, -.285 + .012 * j), (.330 + a * 1.05, .560 + a * .8, -.385 + .014 * j),
                                                              (.385 + a * 1.15, .880 + a * 1.1, -.440), (.440 + a * 1.25, 1.120 + a * 1.7, -.520))], 2)
            p.add(vm.tube(pts, .036, 8), k.fade("B06E34", "F2C462", .30, .75, 1))
            d = (pts[-1] - pts[-2]).normalized()
            m = tr(*pts[-1]) @ d.to_track_quat("Y", "Z").to_matrix().to_4x4()
            p.add(vm.lathe([(.036, -.030), (.041, .010), (.064, .070), (.068, .078), (.060, .080), (.038, .022), (0, .018)], 14), COPPER, m)
            p.add(vm.cylinder(.036, .036, .004, 10), "FFB347g", m @ tr(0, .024, 0))
            c = pts[len(pts) // 2 - 1]
            u = (pts[len(pts) // 2] - pts[len(pts) // 2 - 2]).normalized()
            p.add(vm.torus(.039, .008, 9, 4), COPPER, tr(*c) @ u.to_track_quat("Y", "Z").to_matrix().to_4x4())
        q = [Vector((x * e, y, z)) for x, y, z in ((.350, .650, -.405), (.425, .700, -.395), (.495, .750, -.385))]
        p.add(k.sweep(q, (0, 1, 0), k.chamfered(.05, .100, .012)), BRASS, flat=True)


def trim(s):
    for i, e in ((0, -1), (1, 1)):
        # Cog pauldrons, a small one meshing with a large one.
        p = s.on("torso")
        m = tr(.262 * e, .665, -.005) @ rot(z=-28 * e) @ rot(x=-90)
        p.add(cog(.128, .070, 14, .022), BRASS, m, flat=True)
        p.add(vm.lathe([(.082, 0), (.076, .024), (.050, .042), (0, .050)], 18), COPPER, m @ FRONT)
        leg = s.on("leg_l" if e > 0 else "leg_r")
        m = tr(.074 * e, -.47, .028) @ rot(y=90 * e)
        leg.add(cog(.072, .036, 10, .018), BRASS, m, flat=True)
        leg.add(vm.lathe([(.040, 0), (.034, .020), (0, .028)], 12), COPPER, m @ FRONT)
        # Coat tails: leather, brass at the hem.
        p = s.on("_coat[%d]" % i)
        grid = [[(e * lerp(-.070, lerp(.075, .115, v / 5), u / 4), .02 - .43 * v / 5, -.03 - .045 * (v / 5) - .018 * math.sin(math.pi * u / 4)) for v in range(6)] for u in range(5)]
        out, lining = k.shell(grid, .012)
        p.add(out, k.fade("4E2814", LEATHER, -.40, 0, 1))
        p.add(lining, "A8322A")
        p.add(vm.tube([Vector(c[-1]) for c in grid], .008, 5), BRASS)
        # The scarf's ends, checkered like the flag.
        p = s.on("_scarf[%d]" % i)
        w, n = .042 + .006 * i, 7
        line = [Vector((.022 * e * j + .010 * math.sin(j * .9), -.004 * j - (.0022 + .0012 * i) * j * j, -.030 - .036 * j + .010 * math.sin(j * 1.2 + i))) for j in range(n + 1)]
        for j in range(n):
            for h in (-1, 1):
                c = CREAM if j < n - 4 or (j + (h > 0)) % 2 else "1E1A1C"
                p.add(vm.ribbon([line[j] + Vector((h * w / 2, 0, 0)), line[j + 1] + Vector((h * w / 2, 0, 0))], [(0, .7, -.7)] * 2, w, .010), c, flat=True)
    p = s.on("torso")
    p.add(vm.torus(1.0, .30, 20, 7), CREAM, tr(0, .715, -.010) @ rot(x=8) @ vm.scl(.112, .115, .108))
    p.add(vm.torus(1.0, .26, 20, 7), "E6DAC0", tr(0, .680, .004) @ rot(x=-6) @ vm.scl(.124, .11, .120))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["chronometer", "lens", "target", "halo", "ghost", "tails", 17, 18, 19, 150, 151, 152, 153, *range(155, 159), *range(165, 184)])
    helmet(s)
    clock(s)
    engine(s)
    trim(s)
