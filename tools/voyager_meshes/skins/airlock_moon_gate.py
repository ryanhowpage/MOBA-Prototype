"""Moon Gate (Deep Space): Airlock as the keeper of a night garden.

White and black lacquer with gold seams, a paper mask with one brush stroke
for the eye, wide cloth sleeves, and on its back a round garden gate of pale
stone: a full moon stands in the opening and a plum branch grows across it.
The arm blades are folded fans with steel ribs.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _burning as bu
from skins import _court as court
from skins import _signals as sig
from skins import _sky as sky
from skins import _wild as wild
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import airlock as base
from voyagers import o6kit as k

WHITE, BLACK, GOLD = "F2EEE4", "1A1820", "D9A84E"
STONE, STONE_D, TILE = "CFCDC4", "8E8F92", "2C2D38"
SILK, PLUM, PAPER = "F4F0E6", "7A2F66", "FBF6E8"
NIGHT, BARK = "17183A", "3A2A2C"
SEAM = "var:_frost_mat"


def body(s):
    s.body(drop=["door", "@_blades[0]", "@_blades[1]", 3, 19, 4, 5, 6, 10, 11, 12, 13, 16, 17, 18, 32, 113, 154, *range(118, 122), *range(159, 163), 130, 171,
                 *range(131, 142), *range(172, 183), *range(192, 202), *range(203, 207), 202, 207, 208, 196, 197, 209, 210],
           change=bu.repaint({"hull": WHITE, "trim": BLACK, "paint2": BLACK, "A9ACAF": GOLD + "m", "FFFFFF": BLACK}))


def stone(co):
    t = .5 + .5 * math.sin(co[0] * 41 + 3 * math.sin(co[1] * 29)) * math.sin(co[1] * 37 + co[2] * 50)
    return bu.mix(STONE_D, STONE, .35 + .65 * t)


def gate(s):
    pen = s.on("_gate")
    pt = lambda r, a, z=0.0: Vector((math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r, z))
    # Fourteen cut stones with dark joints.
    n = 14
    for i in range(n):
        a0, a1 = 360 / n * i + 1.0, 360 / n * (i + 1) - 1.0
        pts = [tuple(pt(r, lerp(a0, a1, j / 2), z)) for z in (-.046, .040) for r in (.330, .404) for j in range(3)]
        pen.add(k.shard(pts, .007), stone, flat=True)
    pen.add(bu.hoop(.360, .050, .062, 28), "4A4B52n")
    # The inner rim: a thin line of moonlight, and gold outside it.
    for z in (-.046, .040):
        pen.add(vm.moved(vm.torus(.336, .0065, 36, 4), rot(x=90)), SEAM, tr(0, 0, z), ao=False)
    # A coping of dark round tiles over the top, like a garden wall's.
    for i in range(13):
        a = lerp(-66, 66, i / 12)
        pen.add(k.block(.046, .032, .118, .008, (.72, 1.0)), TILE, rot(z=-a) @ tr(0, .418, -.003), flat=True)
        for z in (-.062, .056):
            pen.add(vm.moved(vm.cylinder(.015, .015, .008, 7), rot(x=90)), GOLD + "m", rot(z=-a) @ tr(0, .418, z - .004))
    # Team light runs along the foot of the ring, front and back.
    for z in (-.050, .044):
        pts = [pt(.368, a, z) for a in range(108, 253, 12)]
        pen.add(vm.tube(pts, .010, 5), "team", ao=False)
    # The night behind the moon, with stars, and bamboo at the foot.
    pen.add(vm.moved(vm.cylinder(.336, .336, .010, 36), rot(x=90)), lambda co: bu.mix("3B3568", NIGHT, smoothstep(-.30, .10, co[2])), tr(0, 0, -.004))
    rng = random.Random(4)
    for i in range(12):
        p = pt(rng.uniform(.16, .31), rng.uniform(-120, 80))
        for z, y in ((-.007, 180), (.009, 0)):
            pen.add(sky.star(rng.choice((.008, .012)), .3, 4, .003), "FFF4D2g", tr(p.x, p.y, z) @ rot(y=y))
    for x, h, w in ((.225, .30, .013), (.185, .40, .015), (.262, .20, .011)):
        for z in (-.012, .014):
            pen.add(vm.tube([(x, -.335 + abs(x) * .55, z), (x - .012, -.30 + h, z)], w, 5, [w, w * .7]), "0F1024")
            for j in range(4):
                pen.add(vm.moved(sky.leaf(.085, .020, .005), rot(z=(58 if j % 2 else -64) - 180 * 0)), "0F1024", tr(x - .008, -.24 + h * (.25 + .2 * j), z))
    # The arm that carries the gate.
    s.on("torso").add(k.block(.120, .220, .050, .010), BLACK, tr(0, .520, -.108), flat=True)

    moon = s.on("_moon")

    def face(co):
        t = .5 + .5 * math.sin(co[0] * 26 + 2.2 * math.sin(co[2] * 21 + 1)) * math.sin(co[2] * 24 - co[0] * 9 + .6)
        return bu.mix("FFE9AE", "D8B978", smoothstep(.55, .95, t) * .8)
    for q in (1, -1):
        bu.lit(moon, vm.moved(vm.lathe([(.205, 0), (.200, .006), (.150, .013), (.075, .017), (0, .018)], 32), rot(x=90 * q)), face, tr(0, 0, .010 if q > 0 else -.004))
    shade = s.on("_shade")
    shade.add(vm.moved(vm.cylinder(.207, .207, .044, 28), rot(x=90)), NIGHT + "n", tr(0, 0, -.022))

    # The plum branch.
    br = s.on("_branch")
    paths = [([(0, 0, 0), (.07, .10, -.012), (.15, .13, -.004), (.24, .22, -.014), (.35, .25, -.006), (.47, .36, 0)], .017, .005),
             ([(.15, .13, -.004), (.19, .03, -.014), (.28, -.01, -.010)], .010, .004), ([(.24, .22, -.014), (.23, .32, -.018), (.29, .41, -.010)], .010, .004),
             ([(.07, .10, -.012), (.03, .19, -.018), (.05, .27, -.010)], .009, .004)]
    for p, r0, r1 in paths:
        pts = wild.smooth([Vector(q) for q in p], 3)
        br.add(vm.tube(pts, r0, 6, [lerp(r0, r1, i / (len(pts) - 1)) for i in range(len(pts))]), BARK + "n")
    spots = [(.05, .27, 1.0), (.03, .18, .8), (.09, .12, 1.1), (.16, .15, .8), (.28, -.01, 1.1), (.20, .03, .75), (.27, .24, 1.15), (.29, .41, 1.0), (.23, .32, .8), (.37, .27, .9), (.46, .36, 1.1), (.42, .30, .7)]
    for i, (x, y, z) in enumerate(spots):
        for q in ((-1, 1) if i % 3 == 0 else (-1,)):
            blossom(br, tr(x, y, (-.022 if q < 0 else .012)) @ rot(x=90 * q + rng.uniform(-22, 22), y=0, z=rng.uniform(-22, 22)) @ rot(y=40 * i), .040 * z)
    for x, y in ((.12, .115), (.33, .245), (.245, -.005), (.255, .38)):
        br.add(vm.ellipsoid(.010, .012, .010, 6, 4), "E9A9BD", tr(x, y + .012, -.014))


def blossom(pen, m, r, petals=5):
    """A plum blossom facing +Y."""
    for i in range(petals):
        bu.lit(pen, vm.moved(vm.ellipsoid(r * .46, r * .13, r * .50, 6, 3), tr(0, r * .10, r * .60) @ rot(x=-16)), lambda co: bu.mix("D9688C", "F7D6DE", smoothstep(.1, .85, co[2] / r)), m @ rot(y=72 * i))
    pen.add(vm.ellipsoid(r * .28, r * .20, r * .28, 6, 3), "F6C95An", m @ tr(0, r * .20, 0))


def lanterns(s):
    for side, q in (("l", 1), ("r", -1)):
        s.on("_gate").add(vm.tube([(.352 * q, -.085, -.03), (.375 * q, -.080, -.03), (.375 * q, -.102, -.03)], .006, 5), GOLD + "m")
        pen = s.on("_lantern_" + side)
        pen.add(vm.tube([(0, .004, 0), (0, -.030, 0)], .004, 4), GOLD + "m")
        pen.add(vm.lathe([(.012, -.026), (.034, -.034), (.034, -.044)], 10), BLACK)
        rings = [(.032, -.042), (.047, -.058), (.052, -.080), (.052, -.100), (.047, -.122), (.032, -.138)]
        pen.add(vm.lathe(rings, 12), "team", ao=False)
        for y, r in ((-.070, .0525), (-.090, .0550), (-.110, .0525)):
            pen.add(vm.moved(vm.torus(r, .0030, 12, 4), tr(0, y, 0)), BLACK + "n")
        pen.add(vm.lathe([(.034, -.136), (.034, -.146), (.012, -.154)], 10), BLACK)
        pen.add(vm.lathe([(.007, -.152), (.013, -.168), (.015, -.215), (.010, -.220)], 7), GOLD)


def head(s):
    pen = s.on("head")
    # The paper mask: one sheet, a little too long, folded down the middle.
    rows = [(.176, 40), (.140, 58), (.085, 68), (.020, 70), (-.045, 60), (-.105, 42), (-.150, 16)]
    g = []
    for i in range(15):
        u = i / 14 * 2 - 1
        col = []
        for y, wide in rows:
            p, n = base.HEAD.around(u * wide, max(y, -.110), .025 + .016 * (1 - abs(u)) ** 1.5)
            col.append((p.x, y, p.z - (.020 if y < -.11 else 0)))
        g.append(col)
    out, inner = k.shell(g, .008)
    pen.add(out, PAPER)
    pen.add(inner, "CFC6B0")
    pen.add(vm.tube([Vector(c[0]) for c in g], .0048, 5), GOLD + "m")
    on = lambda u, y, lift: base.HEAD.around(u, y, .027 + .016 * (1 - abs(u) / 70) ** 1.5 + lift)
    # One brush stroke for the eye, thick where the brush came down, with light in it.
    pts, nrm, wide = [], [], []
    for i in range(17):
        t = i / 16
        p, n = on(lerp(-50, 52, t), .062 + .034 * math.sin(t * 3.4) - .030 * t, .004)
        pts.append(p)
        nrm.append(n)
        wide.append(.005 + .062 * math.sin(math.pi * min(1, t * .9 + .08)) ** .6 * lerp(1.15, .22, t))
    pen.add(vm.ribbon(pts, nrm, .03, .006, wide), "15131Bn")
    pen.add(vm.ribbon([p + n * .004 for p, n in zip(pts[2:13], nrm[2:13])], nrm[2:13], .01, .005, [w * .22 for w in wide[2:13]]), "var:_slit_mat", ao=False)
    for u, y, r in ((57, .040, .006), (50, .020, .0045), (-54, .062, .005)):
        p, n = on(u, y, .002)
        pen.add(vm.moved(vm.cylinder(r, r, .005, 7), rot(x=90)), "15131Bn", k.place(p, n))
    # A black lacquer cap with a gold band and two ribbons down the back.
    cap = lambda r0, r1, y0, y1: vm.loft([(y0, .092, .126, 2.6), (lerp(y0, y1, .4), .092 * r0, .126 * r0, 2.5), (y1, .092 * r1, .120 * r1, 2.4)], 20, cap0=0, cap1=.18)
    pen.add(cap(.98, .72, .150, .206), BLACK)
    pen.add(vm.band(.146, .166, .098, .132, 2.6, .012, 24), GOLD + "m")
    pen.add(vm.loft([(.170, .040, .044, 2.2, 0, -.082), (.222, .032, .036, 2.2, 0, -.092)], 12, cap0=0, cap1=.3), BLACK)
    pen.add(vm.moved(vm.cylinder(.006, .003, .230, 6), tr(-.115, .212, -.092) @ rot(z=-90)), GOLD + "m")
    for q in (-1, 1):
        pen.add(vm.ellipsoid(.013, .013, .013, 8, 5), GOLD + "m", tr(.115 * q, .212, -.092))
        g = [[(q * (.022 + .034 * v + .02 * u), lerp(.185, -.120, u), -.134 - .018 * math.sin(u * 5) - .022 * u) for u in (j / 6 for j in range(7))] for v in (0, .5, 1)]
        out, inner = k.shell(g, .005)
        pen.add(vm.merge(out, inner), PLUM)
    blossom(pen, tr(.098, .150, .050) @ rot(z=-78, y=-20), .044)
    blossom(pen, tr(.106, .108, .020) @ rot(z=-84, y=10), .030)


def robe(s):
    b = s.b
    pen = s.on("torso")
    # What shows of the waist between the plates and the sash.
    pen.add(vm.loft([(.190, .098, .084, 2.2), (.460, .098, .084, 2.2)], 14, cap0=None, cap1=None), BLACK, None)
    # A wide sash with a gold cord, and its knot behind.
    pen.add(vm.loft([(.225, .124, .104, 2.4), (.250, .132, .112, 2.4), (.360, .132, .112, 2.4), (.385, .124, .104, 2.4)], 24, cap0=None, cap1=None), PLUM)
    pen.add(vm.band(.292, .316, .142, .122, 2.4, .012, 24), GOLD + "m")
    pen.add(vm.ellipsoid(.024, .018, .014, 10, 6), GOLD + "m", tr(0, .304, .126))
    for q in (-1, 1):
        pen.add(vm.moved(vm.ellipsoid(.062, .042, .030, 10, 6), rot(z=24 * q)), PLUM, tr(.058 * q, .330, -.128))
    # Crossed collar: two silk lapels, one over the other, from the neck to the sash.
    for q in (-1, 1):
        pts, nrm = [], []
        for i in range(8):
            t = i / 7
            p, n = base.CHEST.around(q * lerp(62, -7, t ** .8), lerp(.728, .350, t), .024 * (1 - t ** 4) + (.007 if q > 0 else 0))
            pts.append(p)
            nrm.append(n)
        pen.add(vm.ribbon(pts, nrm, .060, .010), SILK if q > 0 else PLUM)
        pen.add(vm.ribbon([p + n * .003 for p, n in zip(pts, nrm)], nrm, .012, .010), GOLD + "m")
    # Four long panels from the belt: white silk with a plum lining and a black hem.
    for a0, a1, y1, folds in ((58, 128, -.66, 2), (232, 302, -.66, 2), (146, 214, -.60, 2), (-22, 22, -.50, 1)):
        at = sky.hang(a0, a1, .110, y1, (.176, .140), (.300, .270), folds, .012, None, 1.0)
        p2 = s.on("hips", weights=court.legs(b))
        ink = lambda co: bu.mix("23202A", SILK, smoothstep(y1 + .02, y1 + .19, co[1] + .028 * math.sin(math.atan2(co[0], co[2]) * 13)))
        sky.cloth(p2, at, 10, 7, ink, PLUM, GOLD + "m", .010, .006, sides=True)
        if a0 in (58, 232, 146):
            p2.add(sky.strip(at, .06, .94, .80, .835, 10, .006, .008), "team", ao=False)


def sleeves(s):
    b = s.b
    for side, q in (("l", 1), ("r", -1)):
        name = "arm_" + side
        upper, fore = b.arm(name, -.350)
        elbow = vm.split(upper, fore, -.350, .06)
        one, two = b.bone("_sleeve_" + side), b.bone("_sleeve_%s2" % side)

        def rule(co, elbow=elbow, one=one, two=two):
            low = smoothstep(-.020, -.150, co[2]) * smoothstep(-.20, -.42, co[1])
            hem = smoothstep(-.150, -.290, co[2]) * smoothstep(-.30, -.50, co[1])
            out = {x: w * (1 - low) for x, w in elbow(co).items()}
            out[one] = low * (1 - hem)
            out[two] = low * hem
            return {x: w for x, w in out.items() if w > 0}

        # A wide silk tube whose back corner hangs far behind the arm.
        def at(u, t, lift=0.0):
            a = 2 * math.pi * u
            y = lerp(-.085, -.600, t)
            rx = lerp(.064, .088, smoothstep(.1, 1, t)) + lift
            front, back = lerp(.066, .092, t) + lift, lerp(.066, .330, smoothstep(.12, 1.0, t) ** 1.25) + lift
            c, sn = math.cos(a), math.sin(a)
            z = c * (front if c > 0 else back)
            wide = rx * abs(sn) ** .75 * (1 - .30 * smoothstep(-.10, -.32, z))
            return Vector((math.copysign(wide, sn) * q, y - .150 * smoothstep(-.03, -.32, z) * t + .010 * math.sin(a * 5) * t, z))
        pen = s.on(name, weights=rule)
        ink = lambda co: bu.mix("2A2632", SILK, smoothstep(-.70, -.50, co[1] - .15 * smoothstep(-.03, -.32, co[2]) + .016 * math.sin(co[2] * 60)))
        sky.cloth(pen, at, 26, 8, ink, PLUM, GOLD + "m", .010, .007)
        pen.add(sky.strip(at, 0, 1, .74, .775, 26, .006, .008), "team", ao=False)
        # Forearm inside it: a slim black gauntlet.
        s.on(name).add(vm.loft([(-.340, .036, .038, 2), (-.500, .040, .042, 2), (-.655, .032, .036, 2)], 12, cap0=.3, cap1=None), BLACK)
        s.on(name).add(vm.band(-.664, -.640, .036, .040, 2.4, .010, 14), GOLD + "m")
        fans(s, side, 0 if q > 0 else 1, q)


def fans(s, side, i, q):
    """A folded fan along the forearm: two black guards and a steel edge that
    stay, and between them the pleated leaf that opens."""
    pen, m = s.on("_blades[%d]" % i), tr(.066 * q, .05, -.070)
    for x in (-.012, .012):
        guard = [(-.017, .035), (.017, .035), (.021, -.30), (.017, -.640), (0, -.712), (-.017, -.640), (-.021, -.30)]
        pen.add(vm.slab(list(reversed(guard)), .007, .002, 1), BLACK, m @ tr(x, 0, 0) @ base.SIDE, flat=True)
        for y in (-.06, -.34, -.60):
            pen.add(k.block(.010, .020, .046, .002), GOLD + "m", m @ tr(x * 1.15, y, 0), flat=True)
    edge = [(-.026, -.300), (-.034, -.560), (-.022, -.660), (0, -.745), (.022, -.660), (.034, -.560), (.026, -.300), (.018, -.560), (0, -.700), (-.018, -.560)]
    pen.add(vm.slab([(x, y) for x, y in edge], .010, .0015, 1), SEAM, m @ base.SIDE, ao=False, flat=True)
    pen.add(vm.moved(vm.cylinder(.020, .020, .050, 12, .003), tr(-.025, 0, 0) @ rot(z=-90)), GOLD + "m", m)
    pen.add(vm.tube([(0, .020, -.018), (0, .075, -.030), (0, .070, -.075), (0, .030, -.090)], .005, 5), PLUM, m)
    # The leaf: twelve pleats from -46 to 46 degrees.
    fan = s.on("_fan_" + side)
    import bmesh
    bm, n = bmesh.new(), 24
    rows = []
    for j in range(n + 1):
        a = math.radians(lerp(-46, 46, j / n))
        x = .0065 * (1 if j % 2 else -1)
        rows.append([[bm.verts.new((x + d, -math.cos(a) * r, math.sin(a) * r)) for r in (.250, .400, .540, .655)] for d in (-.0025, .0025)])
    for (a, a2), (c, c2) in zip(rows, rows[1:]):
        for h in range(3):
            bm.faces.new((a[h], a[h + 1], c[h + 1], c[h]))
            bm.faces.new((a2[h], c2[h], c2[h + 1], a2[h + 1]))
        bm.faces.new((a[3], a2[3], c2[3], c[3]))
        bm.faces.new((a[0], c[0], c2[0], a2[0]))
    for a, a2 in (rows[0], rows[-1]):
        for h in range(3):
            bm.faces.new((a[h], a2[h], a2[h + 1], a[h + 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    def leaf(co):
        r, a = math.hypot(co[1], co[2]), math.degrees(math.atan2(co[2], -co[1]))
        if r > .635:
            return bu.rgb(GOLD)
        c = bu.mix(PAPER, "E9C4CC", smoothstep(.42, .25, r))
        line = abs(r - (.44 + .10 * math.sin(math.radians(a * 2.2)))) < .03
        return bu.mix(c, BARK, .85 if line else 0)
    fan.add(bm, leaf, flat=True)
    for j in range(9):
        a = lerp(-46, 46, j / 8)
        fan.add(vm.slab([(-.006, .0), (.006, .0), (.008, -.640), (-.008, -.640)], .004, 0), "AEB4BCm", rot(x=-a) @ base.SIDE, flat=True)


def build(b):
    s = Skin(b, __file__)
    body(s)
    gate(s)
    lanterns(s)
    head(s)
    robe(s)
    sleeves(s)
    sig.trim(b, most=26200)

