"""Ouroboros (Deep Space): Retrograde carries the snake that eats itself.

The ring behind his back is a great snake of bronze and dark jade with its own
tail in its mouth and bone hooks down its spine. Scales run over his armor in
bronze, bone and deep violet, a small snake lies coiled round the planet, and
his long coat tails end in rattles.
"""

import math
import random

import bmesh
import vm
from skinkit import Skin
from skins import _burning as bu
from skins import _court as court
from skins import _sea_life as sea
from skins import _signals as sig
from skins import _sky as sky
from skins import _wild as wild
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import retrograde as base

BRONZE, BRONZE_L, BRONZE_D = "C98E40", "F0C474", "7E5426"
JADE, JADE_D = "4A6A60", "22352F"
VIOLET, VIOLET_D, VIOLET_L = "4A2C6E", "241436", "7A52A6"
BONE, BONE_D = "EADFC4", "B09A74"
GLOW = "var:_glow_mat"
R = .420  # the great snake's ring
# An outline's x to the side (+Z), y along +X, z up: a snake's head at the top of the ring.
ALONG = Matrix(((0, 1, 0, 0), (0, 0, 1, 0), (1, 0, 0, 0), (0, 0, 0, 1)))


def body(s):
    gone = [*range(2, 14), 23, 24, 25, 35, 39, *range(46, 52), *range(64, 71), *range(103, 110), *range(85, 91), *range(124, 130), *range(130, 136), *range(141, 164), 54, 93]
    s.body(drop=gone, change=bu.repaint({"hull": VIOLET, "trim": "1C1626", "paint2": BONE, "C39A4A": BRONZE + "m", "B9A2E6": VIOLET_L, "D9572B": BRONZE_D, "FFFFFF": VIOLET}))


# ------------------------------------------------------------------ snake skin

def skin(along, across):
    """Dark diamonds with a bright rim on bronze; the belly in bone plates.
    `along` counts diamonds, `across` goes from 0 (spine) to 1 (belly)."""
    f = abs((along % 1.0) - .5) * 2
    if across > .70:
        return bu.mix(BONE_D, BONE, .25 + .75 * abs(((along * 3) % 1.0) - .5) * 2)
    d = f * .85 + across * .95
    if d < .62:
        return bu.mix(JADE_D, JADE, d / .62)
    if d < .84:
        return bu.rgb(BRONZE_L)
    return bu.mix(BRONZE, BRONZE_D, smoothstep(.8, 1.7, d))


def thick(t):
    """The great snake from its tail (0) to its neck (1)."""
    return lerp(.016, .056, min(1, t * 2.1) ** .8) * (1 - .22 * smoothstep(.88, 1, t))


def great_snake(s):
    pen = s.on("_halo")
    a0, a1, rows, sides = 18, 344, 120, 12
    bm, rings = bmesh.new(), []
    for i in range(rows + 1):
        t = i / rows
        a = math.radians(lerp(a0, a1, t))
        r = thick(t)
        ring = []
        for j in range(sides):
            b = math.tau * j / sides
            out = R + math.cos(b) * r
            ring.append(bm.verts.new((math.sin(a) * out, math.cos(a) * out, math.sin(b) * r * .92)))
        rings.append(ring)
    for p, q in zip(rings, rings[1:]):
        for j in range(sides):
            n = (j + 1) % sides
            bm.faces.new((p[j], p[n], q[n], q[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    def paint(co):
        a = math.degrees(math.atan2(co[0], co[1])) % 360
        t = min(1, max(0, (a - a0) / (a1 - a0)))
        b = abs(math.atan2(co[2] / .92, math.hypot(co[0], co[1]) - R)) / math.pi
        return skin(t * 15 + .5, b)
    pen.add(bm, paint)
    # Bone hooks down the spine, swept toward the tail.
    for i in range(16):
        t = lerp(.10, .95, i / 15)
        a = lerp(a0, a1, t)
        h = lerp(.030, .066, min(1, t * 1.8)) * (1.12 if i % 2 else .86)
        hook = [(-.016, -.010), (.020, -.010), (.012, h * .45), (h * .62, h)]
        pen.add(vm.slab([(x, y) for x, y in hook], .012, .003, 1), BONE, rot(z=-a) @ tr(0, R + thick(t) - .002, 0) @ rot(y=0), flat=True)
    # Light runs along its belly, inside the ring.
    pts = [Vector((math.sin(math.radians(a)) * (R - thick((a - a0) / (a1 - a0)) - .002), math.cos(math.radians(a)) * (R - thick((a - a0) / (a1 - a0)) - .002), 0)) for a in range(a0 + 8, a1 - 4, 8)]
    pen.add(vm.tube(pts, .0075, 5), GLOW, ao=False)

    # The head at the top of the ring, looking toward +X.
    m = tr(-.010, .428, 0) @ ALONG
    skull = [(-.150, .044, .042, 2.2, 0, -.002), (-.110, .050, .046, 2.3, 0, .004), (-.066, .068, .046, 2.5, 0, .008), (-.020, .070, .044, 2.6, 0, .010), (.024, .056, .040, 2.6, 0, .010),
             (.060, .043, .032, 2.6, 0, .006), (.094, .037, .026, 2.6, 0, .002), (.116, .026, .017, 2.4, 0, -.002)]

    def scalp(co):
        x, side = co[0] + .010, abs(co[2])
        c = bu.mix(BRONZE, BRONZE_D, smoothstep(.02, -.03, co[1] - .428))
        if side < .034 - abs(x + .02) * .22 and co[1] > .44:
            return bu.rgb(JADE_D)
        return bu.mix(c, BRONZE_L, smoothstep(.05, .11, x) * .5)
    pen.add(vm.loft(skull, 16, cap0=None, cap1=.5), scalp, m)
    for q in (-1, 1):
        # Brow, eye in team light, nostril, a fang and a swept horn.
        pen.add(vm.moved(vm.ellipsoid(.034, .011, .014, 10, 6), rot(z=-10)), BONE, tr(.012, .464, .051 * q))
        pen.add(vm.ellipsoid(.017, .012, .010, 10, 6), "team", tr(.018, .448, .061 * q), ao=False)
        pen.add(vm.ellipsoid(.006, .005, .005, 6, 4), "120E18n", tr(.098, .440, .026 * q))
        pen.add(vm.tube([(.074, .424, .026 * q), (.078, .400, .028 * q), (.068, .376, .026 * q)], .008, 6, [.009, .006, .001]), BONE + "n")
        pen.add(vm.tube([(-.030, .470, .040 * q), (-.080, .500, .054 * q), (-.135, .512, .060 * q), (-.180, .500, .054 * q)], .014, 7, [.015, .012, .008, .002]), BONE)
        pen.add(vm.tube([(-.070, .440, .062 * q), (-.115, .450, .080 * q), (-.150, .440, .082 * q)], .010, 6, [.011, .007, .002]), BONE)
    jaw = s.on("_jaw", like="_halo")
    low = [(-.052, .054, .016, 2.4, 0, 0), (.000, .056, .017, 2.5, 0, -.002), (.050, .042, .014, 2.5, 0, -.002), (.092, .032, .011, 2.4, 0, .002), (.110, .018, .007, 2.2, 0, .004)]
    jaw.add(vm.loft(low, 14, cap0=.4, cap1=.5), lambda co: bu.mix(BONE, BRONZE, smoothstep(.372, .392, co[1])), tr(-.010, .380, 0) @ rot(z=-6) @ ALONG)
    for q in (-1, 1):
        jaw.add(vm.tube([(.070, .384, .020 * q), (.074, .404, .021 * q)], .005, 5, [.005, .001]), BONE + "n")
    # Its own tail, between the teeth.
    tail = s.on("_tail_end")
    tail.add(vm.tube([(.004, .006, 0), (-.030, .016, 0), (-.070, .016, 0), (-.110, .012, 0), (-.140, .010, 0)], .015, 8, [.0165, .0145, .012, .009, .004]), lambda co: skin(co[0] * 30, .25 + abs(co[2]) * 8))


# ------------------------------------------------------------------ the planet and its small snake

def planet(s):
    g = s.on("_globe")

    def paint(co):
        x, y, z = co[0] / .158, co[1] / .150, co[2] / .158
        v = y * 5.2 + .55 * math.sin(3 * math.atan2(x, z) + y * 4) + .25 * math.sin(7 * math.atan2(x, z) - y * 9)
        cols = [VIOLET_D, VIOLET, JADE_D, BRONZE_D, VIOLET, BRONZE, VIOLET_D, JADE, VIOLET, BONE_D, VIOLET_D, VIOLET]
        i = v + 5.5
        n = max(0, min(len(cols) - 2, int(math.floor(i))))
        return bu.mix(cols[n], cols[n + 1], smoothstep(.35, .65, i - n))
    g.add(vm.ellipsoid(.158, .150, .158, 32, 20), paint)
    # The small snake: a turn and three quarters, head up and forward.
    pen = s.on("_band")
    pts = []
    n = 44
    for i in range(n + 1):
        t = i / n
        a = math.radians(-40 + 630 * t)
        r = lerp(.268, .205, t) if t < .9 else lerp(.211, .235, (t - .9) / .1)
        pts.append(Vector((math.sin(a) * r, lerp(-.034, .036, t) + .010 * math.sin(a * 3) + max(0, t - .92) * .55, math.cos(a) * r)))
    rad = [lerp(.004, .0215, min(1, i / n * 1.7)) * (1 - .25 * smoothstep(.86, 1, i / n)) for i in range(n + 1)]
    pen.add(vm.tube(pts, .02, 8, rad), lambda co: bu.rgb(JADE_D) if (math.degrees(math.atan2(co[0], co[2])) % 36) < 13 else bu.mix(BRONZE, BRONZE_L, smoothstep(-.02, .03, co[1])))
    d = (pts[-1] - pts[-2]).normalized()
    m = tr(*pts[-1]) @ vm.look(d) if hasattr(vm, "look") else k.place(pts[-1], d)
    pen.add(vm.loft([(-.012, .017, .014, 2.2), (.012, .025, .017, 2.4), (.036, .019, .013, 2.4), (.052, .008, .006, 2.2)], 10, cap0=.3, cap1=.5), BRONZE, m @ rot(x=90))
    for q in (-1, 1):
        pen.add(vm.ellipsoid(.006, .006, .006, 7, 5), GLOW, m @ tr(.018 * q, .008, .022), ao=False)


# ------------------------------------------------------------------ armor

def armor(s):
    pen = s.on("torso")
    # Scales down his chest and sides, violet at the shoulders to bronze at the waist.
    spots = []
    for i in range(10):
        y = lerp(.200, .562, i / 9)
        for j in range(-5, 6):
            a = j * 17 + (8.5 if i % 2 else 0)
            if abs(a) > 88 or (abs(a) < 27 and y < .365):
                continue
            p, n = base.BODY.around(a, y, .012)
            if math.hypot(p.x, y - .462) < .128 and p.z > 0:
                continue
            w = min(1, max(0, (y - .20) / .34 + .18 * math.sin(a * 2.1 + i)))
            spots.append((p, n, (0, -1, 0), (bu_hex(BRONZE_D, VIOLET_D, w), bu_hex(BRONZE_L, VIOLET_L, w))))
    bm, paint = sea.scales(spots, .062, VIOLET_D, VIOLET_L, .30)
    pen.add(bm, paint, ao=False)
    # Bone belly plates, like a snake's.
    for i in range(6):
        y = .318 - .044 * i
        out, _ = base.BODY.sheet(-24 + i * 1.5, 24 - i * 1.5, [y + .024, y, y - .024], .016 - .002 * (i % 2), .012, 7)
        pen.add(out, BONE)
    # Bronze edges at the collar, and a high back collar of long scales.
    pen.add(vm.tube([base.BODY.around(a, .578 + .012 * math.cos(math.radians(a)), .014)[0] for a in range(0, 361, 20)], .010, 6), BRONZE + "m")
    for a in range(110, 251, 20):
        p, n = base.BODY.around(a, .575, .010)
        ln = .125 - .0006 * abs(a - 180)
        pen.add(vm.slab([(-.024, 0), (.024, 0), (.020, ln * .55), (0, ln), (-.020, ln * .55)], .012, .004, 1), VIOLET if (a // 20) % 2 else BRONZE + "m", k.place(p, n) @ rot(x=16), flat=True)
    for side, q in (("l", 1), ("r", -1)):
        arm, leg = s.on("arm_" + side), s.on("leg_" + side)
        # A scaled shoulder with a bronze rim and one fang.
        c, r = Vector((.028 * q, .020, 0)), (.092, .092, .112)
        shape = [(-.030, .080, .100, 2.2, .024 * q, 0), (.020, .090, .110, 2.2, .028 * q, 0), (.070, .070, .088, 2.2, .022 * q, 0), (.105, .030, .040, 2.0, .014 * q, 0)]
        arm.add(vm.loft(shape, 16, cap0=None, cap1=.5), VIOLET_D)
        spots = []
        for i in range(4):
            e = 8 + 21 * i
            count = (13, 11, 8, 5)[i]
            for j in range(count):
                a = 360 / count * (j + .5 * (i % 2))
                n = Vector((math.sin(math.radians(a)) * math.cos(math.radians(e)), math.sin(math.radians(e)), math.cos(math.radians(a)) * math.cos(math.radians(e))))
                if n.x * q < -.55:
                    continue
                w = i / 3
                spots.append((c + Vector((n.x * r[0], n.y * r[1], n.z * r[2])), Vector((n.x / r[0], n.y / r[1], n.z / r[2])), (0, -1, 0), (bu_hex(BRONZE_D, VIOLET_D, w), bu_hex(BRONZE_L, VIOLET_L, w))))
        bm, paint = sea.scales(spots, .060, VIOLET_D, VIOLET_L, .34)
        arm.add(bm, paint, ao=False)
        arm.add(vm.tube([(.026 * q + .086 * math.sin(math.radians(a)), -.026, .106 * math.cos(math.radians(a))) for a in range(0, 361, 24)], .009, 5), BRONZE + "m")
        arm.add(vm.tube([(.026 * q + .080 * math.sin(math.radians(a)), -.044, .098 * math.cos(math.radians(a))) for a in range(0, 361, 24)], .009, 5), "team", ao=False)
        for z in (-.045, 0, .045):
            arm.add(vm.tube([((.086 - abs(z) * .3) * q, .060, z), (.122 * q, .096, z * 1.15), (.128 * q, .138, z * 1.25)], .012, 6, [.013, .008, .001]), BONE)
        # A bronze snake wound round the forearm.
        pts = [((.064 + .006 * (i / 20)) * math.sin(math.radians(i * 40 * q)), lerp(-.625, -.395, i / 20), (.068 + .004 * (i / 20)) * math.cos(math.radians(i * 40 * q))) for i in range(21)]
        arm.add(vm.tube(pts, .012, 7, [lerp(.004, .0135, min(1, i / 9)) for i in range(21)]), lambda co: bu.rgb(JADE_D) if (co[1] * 32) % 1 < .3 else bu.rgb(BRONZE))
        arm.add(vm.ellipsoid(.020, .012, .026, 10, 6), BRONZE, tr(*pts[-1]) @ rot(y=20 * 40 * q + 90 * q))
        # Scales down the front of the thigh.
        spots = []
        for i in range(6):
            for j in range(-2, 3):
                a = math.radians(j * 32 + (16 if i % 2 else 0) + 14 * q)
                y = lerp(-.330, -.110, i / 5)
                n = Vector((math.sin(a), 0, math.cos(a)))
                spots.append((Vector((.012 * q + n.x * .078, y, n.z * .088)), n, (0, -1, 0), (bu_hex(BRONZE_D, VIOLET_D, i / 5), bu_hex(BRONZE_L, VIOLET_L, i / 5))))
        bm, paint = sea.scales(spots, .058, VIOLET_D, VIOLET_L, .30)
        leg.add(bm, paint, ao=False)
    # Team light down the small of his back, inside the ring.
    for i in range(4):
        p, n = base.BODY.around(180, .355 - .062 * i, .010)
        for q in (-1, 1):
            pen.add(k.bar(.052, .018, .010), "team", k.place(p, n) @ tr(.052 * q, 0, .006) @ rot(z=-24 * q), ao=False, flat=True)
    # The buckle: a small ring of snake over the default one.
    pen.add(bu.hoop(.040, .014, .014, 18), BRONZE + "m", tr(0, .030, .145))


def bu_hex(a, b, t):
    c = bu.mix(a, b, max(0, min(1, t)))
    return "%02X%02X%02X" % tuple(int(max(0, min(1, x)) * 255) for x in c)


def coat(s):
    b = s.b
    # Side panels, violet with a bronze hem and a row of scales.
    for a0, a1 in ((44, 128), (232, 316)):
        at = sky.hang(a0, a1, .045, -.480, (.158, .122), (.255, .235), 2, .010, None, 1.0)
        pen = s.on("hips", weights=court.legs(b))
        ink = lambda co: bu.mix(VIOLET_D, VIOLET, smoothstep(-.50, -.20, co[1]))
        sky.cloth(pen, at, 10, 7, ink, BRONZE_D, BRONZE + "m", .010, .007, sides=True)
        spots = []
        for i in range(3):
            for j in range(8):
                u, t = (j + (.5 if i % 2 else .0) + .25) / 8.5, .90 - .085 * i
                p, q = at(u, t, .008), at(u, t, .030)
                spots.append((p, Vector(q) - Vector(p), (0, -1, 0), (BRONZE_D, BRONZE_L) if i % 2 == 0 else (BONE_D, BONE)))
        bm, paint = sea.scales(spots, .056, BRONZE_D, BRONZE_L, .25)
        pen.add(bm, paint, ao=False)
    # Two long tails behind, three joints each, and a rattle at the end.
    for side, q in (("l", 1), ("r", -1)):
        steps = [("_tail_" + side, (.03 * q, -.24, -.09), .205, .165), ("_tail_%s2" % side, (.03 * q, -.24, -.07), .165, .115), ("_tail_%s3" % side, (.018 * q, -.15, -.030), .115, .045)]
        for h, (node, to, w0, w1) in enumerate(steps):
            pen = s.on(node)
            grid = []
            for i in range(7):
                u = i / 6 * 2 - 1
                col = []
                for j in range(5):
                    v = lerp(-.05 if h else 0, 1.03, j / 4)
                    w = lerp(w0, w1, max(0, v)) * .5
                    col.append((to[0] * v + u * w, to[1] * v, to[2] * v + .030 * u * u - .006))
                grid.append(col)
            out, inner = k.shell(grid, .010)
            pen.add(out, VIOLET if h < 2 else VIOLET_D)
            pen.add(inner, BRONZE_D)
            pen.add(vm.tube([grid[0][j] for j in range(5)], .0065, 5), BRONZE + "m")
            pen.add(vm.tube([grid[-1][j] for j in range(5)], .0065, 5), BRONZE + "m")
            spots = []
            rows = (5, 4, 3)[h]
            for r in range(rows):
                v = lerp(.96, .10, r / rows)
                w = lerp(w0, w1, v) * .5
                n = max(1, int(w * 2 / .042))
                for c in range(n):
                    u = ((c + .5) / n * 2 - 1) * .92
                    back = Vector((-.1 * u, .3, -1))
                    t = (h + v) / 3
                    spots.append((Vector((to[0] * v + u * w, to[1] * v, to[2] * v + .030 * u * u - .022)), back, (0, -1, -.3), (bu_hex(VIOLET_D, BRONZE_D, t), bu_hex(VIOLET_L, BRONZE_L, t))))
            bm, paint = sea.scales(spots, .056, VIOLET_D, VIOLET_L, .30)
            pen.add(bm, paint, ao=False)
        pen = s.on("_tail_%s3" % side)
        at = Vector((.018 * q, -.150, -.030))
        for i in range(6):
            r = lerp(.032, .014, i / 5)
            pen.add(vm.ellipsoid(r, .017, r * .8, 9, 5), BONE if i % 2 == 0 else BONE_D, tr(*(at + Vector((0, -.008 - .0235 * i, -.002 * i)))))
        pen.add(vm.torus(.026, .007, 12, 5), "team", tr(at.x, at.y + .012, at.z), ao=False)


def build(b):
    s = Skin(b, __file__)
    body(s)
    great_snake(s)
    planet(s)
    armor(s)
    coat(s)
    sig.trim(b, most=26200)
