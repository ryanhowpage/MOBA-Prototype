"""Wish (Flagship): Comet, whom somebody once wished on.

Form 1, Paper Star: a puffy star folded from gift paper, with a paper chain
for a tail and the wish itself on a tag. Its five points sit on the neck and
the four legs he will have.
Form 2, Silver Mane: the front half of a silver horse, the rest still a long
glittering tail.
Form 3, Starlight Horse: a whole white horse, with galaxies in the mane.
"""

import math

import bmesh
import vm
from skinkit import Skin, curve, rgb, turned
from skins import _heroes as h
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

GOLD, CORAL, MINT, SKY, CREAM, INK = "FFD23F", "FF8E6B", "7AD3E8", "6C8CF5", "FFF7E0", "2B2F5A"
LEGS = (("_legs[0]", "_shins[0]", 1, 1), ("_legs[1]", "_shins[1]", -1, 1), ("_legs[2]", "_shins[2]", 1, -1), ("_legs[3]", "_shins[3]", -1, -1))


def build(b, form):
    s = Skin(b, __file__, form)
    s.body(keep=[])
    (paper, silver, starlight)[form - 1](s, b)


# ------------------------------------------------------------------ form 1

def puffy(outer, inner, high, thick=.0, rings=7, per=5):
    """A lucky star facing +Z: five fat rays with a crease down each."""
    n = per * 10

    def rim(i):
        a = 2 * math.pi * i / n
        f = abs(((i / per) % 2) - 1)             # 1 on a point, 0 in a valley
        lo, hi = outer * math.sin(math.radians(36)), inner
        x, y = outer - (outer - inner * math.cos(math.radians(36))) * (1 - f), inner * math.sin(math.radians(36)) * (1 - f)
        return math.hypot(x, y), a, f
    bm = bmesh.new()
    sides = []
    for z in (1, -1):
        c, loops = bm.verts.new((0, 0, high * z)), []
        for j in range(1, rings):
            t = j / rings
            row = []
            for i in range(n):
                r, a, f = rim(i)
                y = high * (1 - t ** 1.7) * lerp(.80, 1.0, f) + .012
                row.append(bm.verts.new((r * t * math.sin(a), r * t * math.cos(a), y * z)))
            loops.append(row)
        sides.append((c, loops))
    edge = []
    for i in range(n):
        r, a, f = rim(i)
        edge.append(bm.verts.new((r * math.sin(a), r * math.cos(a), 0)))
    for c, loops in sides:
        loops = loops + [edge]
        for i in range(n):
            m = (i + 1) % n
            bm.faces.new((c, loops[0][i], loops[0][m]))
            for p, q in zip(loops, loops[1:]):
                bm.faces.new((p[i], q[i], q[m], p[m]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm, [Vector((rim(i)[0] * math.sin(rim(i)[1]), rim(i)[0] * math.cos(rim(i)[1]), 0)) for i in range(n)]


def paper(s, b):
    main = b.bone("head")
    joints = [b.bone("_neck"), b.bone("_legs[0]"), b.bone("_legs[2]"), b.bone("_legs[3]"), b.bone("_legs[1]")]

    def bend(co):
        r = math.hypot(co.x, co.y)
        i = int(round(math.degrees(math.atan2(co.x, co.y)) / 72)) % 5
        w = smoothstep(.16, .36, r)
        return {main: 1 - w, joints[i]: w}
    # A little lean, so the camera above sees the face.
    p = s.on("head", bend)
    bm, rim = puffy(.47, .245, .165)

    def print_(co):
        # Gift paper: gold with pale stripes across each fold, and warm tips.
        a = math.degrees(math.atan2(co[0], co[1])) % 72
        r = math.hypot(co[0], co[1])
        c = h.mix(rgb(GOLD), rgb("FF9E3D"), smoothstep(.22, .46, r))
        if .27 < r < .31 or .345 < r < .365:
            c = rgb(CREAM)
        return h.mix(c, rgb("D98A1E"), .55 * (1 - smoothstep(0, 3.2, min(a, 72 - a))) * smoothstep(.17, .25, r))
    h.bright(p, bm, print_)
    p.add(vm.tube([c * 1.004 for c in rim] + [rim[0] * 1.004], .012, 5), "team")
    # The folded strip crosses the middle in five creases.
    f = s.on("head")
    for d in (-1, 1):
        f.add(vm.ellipsoid(.024, .036, .012, 10, 7), INK + "n", tr(.075 * d, .045, .160))
        f.add(vm.ellipsoid(.008, .010, .006, 6, 4), "FFFFFFn", tr(.075 * d + .008, .060, .171))
        f.add(vm.ellipsoid(.026, .015, .008, 8, 5), "FF7F6En", tr(.125 * d, -.008, .150))
    f.add(vm.tube([(-.030, .010, .168), (-.014, -.006, .171), (0, -.010, .172), (.014, -.006, .171), (.030, .010, .168)], .0065, 5), INK + "n")
    # Printed stars on his back.
    for x, y, r in ((0, .0, .085), (.0, .26, .040), (.20, .08, .036), (-.20, .08, .036), (.13, -.18, .036), (-.13, -.18, .036)):
        f.add(h.star(5, r, r * .42, .012, puff=.008), CREAM, tr(x, y, -.168 + .30 * math.hypot(x, y) ** 1.5) @ rot(y=180), flat=True)
    f.add(vm.ellipsoid(.020, .020, .010, 8, 5), "var:_crack_mat", tr(0, 0, -.184))
    # A paper forelock: curled strips on the top point.
    n = s.on("_neck")
    for i, (c, x) in enumerate(((CORAL, -.05), (MINT, 0), (SKY, .05))):
        pts = [Vector((x + .02 * x * j, .19 + .05 * math.sin(j * .55), .02 - .030 * j + (.012 * j if j > 5 else 0))) for j in range(9)]
        n.add(vm.ribbon(pts, [(0, 1, .3)] * 9, .035, .006, [.032] * 8 + [.012]), c)
    # The wish, on a tag of ruled paper.
    t = s.on("_tow")
    t.add(vm.tube([(-.02, .06, 0), (.02, -.02, .0), (.0, -.10, 0)], .006, 5), "FFFFFF")
    t.add(k.block(.13, .19, .010, .004), CREAM, tr(0, -.20, 0) @ rot(z=8, y=20), flat=True)
    for i in range(4):
        for z in (-1, 1):
            t.add(k.bar(.090 - .03 * (i == 3), .010, .004), SKY + "n", tr(0, -.20, 0) @ rot(z=8, y=20) @ tr(-.008 * (i == 3), .045 - .032 * i, .006 * z), flat=True)
    # Paper chain and small stars for a tail.
    cols = (CORAL, CREAM, MINT, GOLD, SKY)
    for i in range(9):
        q = s.on("_tail_bits[%d]" % i)
        r = .085 - .0045 * i
        for j in range(2):
            m = tr(0, 0, -.02 - .10 * j) @ rot(z=90 * j + 14 * i)
            loop = [Vector((0, r * .62 * math.sin(a), r * math.cos(a))) for a in [2 * math.pi * u / 14 for u in range(15)]]
            nn = [Vector((0, math.sin(a) / .62, math.cos(a))) for a in [2 * math.pi * u / 14 for u in range(15)]]
            lit = i % 3 == 1 and j == 0
            q.add(vm.ribbon(loop, nn, .055, .006), "team" if lit else cols[(2 * i + j) % 5], m)
        if i in (2, 4, 6, 8):
            d = 1 if i % 4 else -1
            bm, _ = puffy(.075, .040, .030, rings=3, per=2)
            h.bright(q, bm, cols[(i // 2) % 5 if i != 4 else 3], tr(.115 * d, .05, -.06) @ rot(x=-40, z=20 * i))
            q.add(vm.tube([(0, .02, -.05), (.06 * d, .06, -.05), (.115 * d, .05, -.06)], .004, 4), "FFFFFFn")
    for node, c in (("hand_l", MINT), ("hand_r", CORAL)):
        q = s.on(node)
        bm, rm = puffy(.140, .074, .052, rings=4, per=3)
        h.bright(q, bm, c, rot(x=-20))
        q.add(h.star(5, .052, .022, .010, puff=.008), CREAM, rot(x=-20) @ tr(0, 0, .050), flat=True)
        q.add(vm.tube([v * 1.01 for v in rm] + [rm[0] * 1.01], .006, 4), "var:_shard_mat", rot(x=-20))


# ------------------------------------------------------------------ the horse (forms 2 and 3)

BODY = [(-.36, .05, .07, .06), (-.31, .125, .135, .045), (-.22, .165, .170, .02), (-.08, .150, .155, -.01), (.06, .150, .165, -.02),
        (.18, .165, .185, -.01), (.27, .135, .155, .02), (.33, .06, .08, .04)]
SKULL = [(-.12, .045, .055, 0), (-.075, .082, .100, .002), (.01, .080, .098, 0), (.09, .062, .072, -.006), (.17, .048, .052, -.012),
         (.235, .052, .050, -.016), (.280, .044, .040, -.018), (.300, .020, .020, -.018)]


def horse_head(s, coat, muzzle, lit=True):
    p = s.on("_skull")
    m = tr(0, .02, .0) @ rot(x=34)
    p.place = m
    h.bright(p, h.along(SKULL, 16, 2.1), lambda co: h.mix(coat(co), rgb(muzzle), smoothstep(.12, .26, co[2])))
    for d in (-1, 1):
        p.add(vm.ellipsoid(.013, .024, .022, 10, 7), "1B2050n", tr(.079 * d, .022, .022))
        p.add(vm.ellipsoid(.006, .008, .007, 6, 4), "FFFFFFg", tr(.090 * d, .032, .028))
        p.add(vm.tube([(.076 * d, .040, .050), (.090 * d, .052, .024), (.082 * d, .046, -.004)], .006, 5), "5C6A94n")
        p.add(vm.ellipsoid(.010, .013, .010, 8, 5), "5C6A94n", tr(.040 * d, .004, .272))
        h.bright(p, h.ear([(.048 * d, .070, -.055), (.056 * d, .125, -.070), (.062 * d, .175, -.070)], [.030, .028, .003], .014), coat)
    p.add(vm.tube([(-.036, -.040, .262), (0, -.046, .285), (.036, -.040, .262)], .004, 4), "5C6A94n")
    return p


def neck(s, coat):
    h.bright(s.on("_neck"), h.limb([(0, -.12, -.10), (0, .06, .0), (0, .18, .08), (0, .29, .14)], [.170, .140, .105, .085], 16, flat=.80), coat)


def legs(s, coat, hoof, only=(1, -1), glow=None):
    for leg, shin, d, front in LEGS:
        if front not in only:
            continue
        p, q = s.on(leg), s.on(shin)
        if front > 0:
            h.bright(p, h.limb([(0, .05, -.01), (0, -.10, 0), (0, -.22, .0)], [.088, .060, .044], 12), coat)
            h.bright(q, h.limb([(0, .015, 0), (0, -.13, .004), (0, -.24, .010)], [.044, .030, .034], 10), coat)
            z = .014
        else:
            h.bright(p, h.limb([(0, .06, 0), (0, -.09, .035), (0, -.21, .04)], [.128, .092, .052], 12, flat=.8), coat)
            h.bright(q, h.limb([(0, .015, 0), (0, -.07, -.075), (0, -.25, -.060)], [.050, .032, .034], 10), coat)
            z = -.058
        q.add(turned([(.034, -.235), (.040, -.24), (.056, -.300), (.0, -.300)], 12), hoof, tr(0, 0, z))
        if glow:
            q.add(vm.torus(.044, .008, 14, 5), glow, tr(0, -.228, z))


def mane(s, r, low, high, ln, lit=True, n=9):
    """Three bunches of long hair down the crest, each on its own pivot."""
    crest = [Vector(p) for p in ((0, .335, .115), (0, .275, .045), (0, .205, -.010), (0, .125, -.060), (0, .06, -.105))]
    line = curve(crest, 4)
    for i in range(3):
        rows = []
        at = (Vector((0, .30, .08)), Vector((0, .19, -.02)), Vector((0, .08, -.09)))[i]
        for q in range(n):
            t = (i + (q + .5) / n) / 3
            c = line[int(t * (len(line) - 1))]
            d = (-1, 0, 1)[q % 3]
            rows.append((c + Vector((.022 * d, 0, .02)) - at, Vector((.42 * d, .30 - .05 * i - .16 * abs(d), -1)), ln * r.uniform(.85, 1.1) * (1 - .06 * i), .034))
        bm, look = h.locks(r, rows, low, high, droop=.18)
        h.bright(s.on("_mane[%d]" % i), bm, look)
    p = s.on("_skull")
    p.place = tr(0, .02, 0) @ rot(x=34)
    bm, look = h.locks(r, [((.02 * d, .095, -.055), (.5 * d, .35, .9), .13, .022) for d in (-1, 0, 1)], low, high, droop=.35)
    h.bright(p, bm, look)
    return line


def hair_tail(s, r, stops, ln, rad, n=6, glint="FFFFFFg"):
    for i in range(9):
        t = i / 8
        lo, hi = (h.ramp(stops, min(t + e, 1)) for e in (0, .22))
        rows = []
        for q in range(n if i else n + 2):
            a = 2 * math.pi * (q + r.random() * .6) / n
            w = .055 * (1 - .4 * t)
            rows.append(((math.cos(a) * w, math.sin(a) * w, .03), (math.cos(a) * (.24 - .08 * t), math.sin(a) * (.20 - .08 * t), -1), ln * r.uniform(.8, 1.15), rad * (1 - .45 * t)))
        hx = lambda c: "%02X%02X%02X" % tuple(max(0, min(255, round(v * 255))) for v in c)
        bm, look = h.locks(r, rows, hx(lo), hx(hi), droop=-.04)
        p = s.on("_tail_bits[%d]" % i)
        h.bright(p, bm, look)
        w = .15 * (1 - .3 * t)
        p.add(h.dots([((math.cos(a) * w, math.sin(a) * w, -r.uniform(.05, .2)), (math.cos(a), math.sin(a), 0), r.uniform(.5, 1.2)) for a in [r.uniform(0, 6.28) for _ in range(5)]], .028), glint)


def round_body(z, lift=.006, n=24, rings=BODY):
    import numpy as np
    w, t, y = (float(np.interp(z, [q[0] for q in rings], [q[i] for q in rings])) for i in (1, 2, 3))
    pts = [Vector(((w + lift) * math.sin(2 * math.pi * i / n), y + (t + lift) * math.cos(2 * math.pi * i / n), z)) for i in range(n)]
    return pts + pts[:1]


def silver(s, b):
    r = h.rng(21)
    base, deep, ice = rgb("EEF2FA"), rgb("8A9AC4"), rgb("BCD2FF")

    def coat(co):
        return h.mix(base, deep, .55 * smoothstep(.0, -.22, co[1]) + .35 * smoothstep(.1, -.45, co[2]))
    rings = [(-.62, .02, .025, .05), (-.52, .055, .06, .05), (-.40, .095, .10, .045), (-.26, .125, .130, .03), (-.10, .140, .145, .0)] + BODY[4:]
    q = s.on("head")
    h.bright(q, h.along(rings, 20, 2.0), coat)
    neck(s, coat)
    p = horse_head(s, coat, "B9C6E2")
    legs(s, coat, "7F8FBAm", (1,), "team")
    mane(s, r, "8FA3D0", "FFFFFF", .40)
    # Tack of moon silver: a bridle, a breast strap and the star on his brow.
    p.add(h.star(5, .058, .024, .014, puff=.014), "var:_crack_mat", tr(0, .098, .045) @ rot(x=-76), flat=True)
    for z, w, t, y in ((.150, .058, .064, -.010), (-.045, .088, .106, .002)):
        p.add(vm.tube([Vector((w * math.sin(a), y + t * math.cos(a), z)) for a in [2 * math.pi * i / 18 for i in range(19)]], .008, 5), "team")
    for d in (-1, 1):
        p.add(vm.tube([(.066 * d, -.02, .150), (.088 * d, -.004, .06), (.088 * d, .002, -.045)], .007, 5), "F6DFA0m")
    q.add(vm.tube(round_body(.02, .008, rings=rings), .013, 6), "team")
    strap = [Vector((.150 * math.sin(a) * 1.02, -.01 + .13 * (1 - math.cos(a)) * .6, .05 + .275 * math.cos(a))) for a in [-1.5 + 3.0 * i / 10 for i in range(11)]]
    q.add(vm.tube(curve(strap, 2), .012, 6), "F6DFA0m")
    q.add(h.star(8, .060, .026, .016, puff=.014), "F6DFA0m", tr(0, .0, .338), flat=True)
    # Where the hind legs will be, light pours off him in feathers of glitter.
    rows = []
    for i in range(22):
        a, z = r.uniform(0, 6.28), r.uniform(-.38, -.08)
        import numpy as np
        w = float(np.interp(z, [g[0] for g in rings], [g[1] for g in rings]))
        rows.append(((math.cos(a) * w * .85, .03 + math.sin(a) * w * .85, z), (math.cos(a) * .35, math.sin(a) * .35, -1), r.uniform(.22, .36), .030))
    bm, look = h.locks(r, rows, "8FA3D0", "F4F8FF")
    h.bright(q, bm, look)
    hair_tail(s, r, ("8FA3D0", "DCE6FA", "FFFFFF"), .42, .040)
    for i in (1, 4, 7):
        s.on("_tail_bits[%d]" % i).add(vm.torus(.120 - .008 * i, .016, 18, 6), "team", tr(0, 0, -.04) @ rot(x=90))
    for node in ("hand_l", "hand_r"):
        g = s.on(node)
        g.add(h.star(5, .130, .055, .030, puff=.036), "DCE4F4m", rot(x=-20), flat=True)
        g.add(h.star(5, .070, .030, .036, puff=.044), "var:_shard_mat", rot(x=-20), flat=True)


# ------------------------------------------------------------------ form 3

def galaxy(pen, m, r, arm="C9A6FFg", dust="7FB0FFg", heart="FFF4D8g"):
    """A small spiral galaxy lying in the XY plane."""
    pen.add(vm.ellipsoid(r * .22, r * .22, r * .10, 10, 6), heart, m)
    for q in range(4):
        a0 = q * math.pi / 2
        pts = [Vector((r * (.16 + .84 * t) * math.cos(a0 + 3.6 * t), r * (.16 + .84 * t) * math.sin(a0 + 3.6 * t), 0)) for t in [i / 10 for i in range(11)]]
        w = r * (.075 if q % 2 == 0 else .045)
        pen.add(vm.tube(pts, w, 4, [w * (1.2 - 1.1 * i / 10) for i in range(11)]), arm if q % 2 == 0 else dust, m)
    dots_ = [((r * f * math.cos(a), r * f * math.sin(a), 0), (0, 0, 1), .6 + .5 * f) for f, a in ((.5, 1.1), (.72, 2.6), (.85, 4.2), (.6, 5.3), (1.0, .4))]
    pen.add(h.dots(dots_, r * .13), "FFFFFFg", m)
    pen.add(h.dots(dots_, r * .13), "FFFFFFg", m @ rot(y=180))


def starlight(s, b):
    r = h.rng(33)
    white, shade, rose = rgb("FFFFFF"), rgb("A9B8F2"), rgb("E9D6FF")

    def coat(co):
        return h.mix(h.mix(white, rose, .35 * smoothstep(.0, -.3, co[2])), shade, .75 * smoothstep(.02, -.24, co[1]))
    q = s.on("head")
    h.bright(q, h.along(BODY, 22, 2.0), coat)
    neck(s, coat)
    p = horse_head(s, coat, "D9D0FF")
    legs(s, coat, "FFE9B0g", (1, -1), "team")
    # Galaxies turn in the mane.
    mane(s, r, "4A35B8", "F3B8FF", .52, n=12)
    for i, (at, size) in enumerate((((.085, .02, -.17), .085), ((.095, .0, -.19), .10), ((.10, .0, -.20), .085))):
        for d in (-1, 1):
            galaxy(s.on("_mane[%d]" % i), tr(at[0] * d, at[1], at[2] - .02 * (d > 0)) @ rot(y=90 * d) @ rot(x=-14), size)
    p.add(h.star(4, .100, .026, .016, puff=.020), "var:_crack_mat", tr(0, .104, .045) @ rot(x=-76), flat=True)
    for z, w, t, y in ((.150, .058, .064, -.010), (-.045, .088, .106, .002)):
        p.add(vm.tube([Vector((w * math.sin(a), y + t * math.cos(a), z)) for a in [2 * math.pi * i / 18 for i in range(19)]], .008, 5), "team")
    # A breastplate like a crescent moon, and a girth of the team's light.
    q.add(h.crescent(.150, .018, .86, .30, 22, 90), "F6D98Am", tr(0, .035, .338) @ rot(x=-6), flat=True)
    q.add(h.star(8, .050, .020, .014, puff=.014), "FFF4D8g", tr(0, .055, .355), flat=True)
    for z in (.03, -.10):
        q.add(vm.tube(round_body(z, .007), .012, 6), "team")
    # Constellations on the flanks.
    import numpy as np
    for d in (-1, 1):
        pts = []
        for z, a in ((-.28, 60), (-.20, 95), (-.15, 58), (.10, 80), (.20, 105), (.24, 62)):
            w, t, y = (float(np.interp(z, [g[0] for g in BODY], [g[i] for g in BODY])) for i in (1, 2, 3))
            n = Vector((math.sin(math.radians(a)) * d, math.cos(math.radians(a)), 0))
            pts.append((Vector((n.x * w, y + n.y * t, z)) + n * .008, n))
        q.add(h.dots([(c, n, u) for (c, n), u in zip(pts, (1, 1.5, .9, .9, 1.5, 1))], .036), "8F7BFFg")
        q.add(h.lines([(pts[0][0], pts[1][0]), (pts[1][0], pts[2][0]), (pts[3][0], pts[4][0]), (pts[4][0], pts[5][0])], .004), "8F7BFFg")
    # Feathers of light at the hocks, like a horse of the north.
    for leg, shin, d, front in LEGS:
        z = .014 if front > 0 else -.058
        rows = [((.030 * math.cos(a), -.205, z + .030 * math.sin(a)), (math.cos(a) * .30, -1, math.sin(a) * .30 - .20), .105, .018) for a in [i * 1.05 for i in range(6)]]
        bm, look = h.locks(r, rows, "B9C4FF", "FFFFFF")
        h.bright(s.on(shin), bm, look)
    hair_tail(s, r, ("4A35B8", "7A5BE0", "E08CF0", "FFD9F4", "FFFFFF"), .50, .050, 7)
    for i, d in ((1, 1), (3, -1), (5, 1)):
        for e in (-1, 1):
            galaxy(s.on("_tail_bits[%d]" % i), tr(.125 * e, .02 * d, -.12) @ rot(y=90 * e), .085 - .008 * i)
    for i in (1, 4, 7):
        s.on("_tail_bits[%d]" % i).add(vm.torus(.135 - .008 * i, .016, 18, 6), "team", tr(0, 0, -.04) @ rot(x=90))
    for node in ("hand_l", "hand_r"):
        g = s.on(node)
        galaxy(g, rot(x=-62), .150)
        g.add(vm.ellipsoid(.034, .034, .034, 10, 7), "var:_shard_mat")
