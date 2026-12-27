"""The Count (Deep Space): Umbra.

The shadow dressed for the opera: slicked hair with a widow's peak over the
black disc, two red eyes and two fangs, a tall standing collar lined in blood
red, a floor-length cape with a scalloped hem, a ruby on a silver chain, white
gloves, and bat wings on their own pivots (`_wing_l`, `_wing_r`).
"""

import math

import bmesh
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import umbra as um

BLACK, SILK = "1B1622", "2A2131"
BLOOD, WINE, DEEP = "B8102E", "7C1028", "3A0A18"
SILVER = "D6DBE6"
BONE = "F4EFE4"


def shade(low, high, y0, y1):
    return k.fade(low, high, y0, y1, 1)


def hair(s):
    """Hair combed back from a widow's peak, hard and glossy as a helmet."""
    h = s.on("head")
    n, rows = 48, 9
    bm = bmesh.new()
    loops, dark = [], {}
    for j in range(rows):
        t = j / (rows - 1)
        loop = []
        for i in range(n):
            g = 2 * math.pi * i / n  # 0 is straight up
            top = max(0.0, math.cos(g))
            d = abs((g + math.pi) % (2 * math.pi) - math.pi)
            peak = max(0.0, 1 - d / .42) ** 1.25  # down over the brow
            temple = math.exp(-((d - .80) / .30) ** 2)
            line = .196 - .092 * peak + .010 * temple if d < 1.7 else .204
            prof = ((line, .136 - .016 * temple * top - .020 * (1 - top)), (lerp(line, .226, .7), .128 - .018 * (1 - top)), (.226, .084), (.225, .030), (.213, -.040), (.190, -.106),
                    (.148, -.164), (.088, -.200), (.020, -.212))[j]
            comb = math.cos(g * 17 + 1.2 * t) * (.005 if 1 < j < 8 else .0015) * smoothstep(-.6, .1, math.cos(g))
            r = prof[0] + comb + .014 * top * math.sin(math.pi * t)
            p = (r * math.sin(g), .045 + r * math.cos(g) - .030 * t * t, prof[1])
            v = bm.verts.new(p)
            dark[tuple(round(c, 4) for c in v.co)] = .5 + .5 * math.cos(g * 17 + 1.2 * t)
            loop.append(v)
        loops.append(loop)
    for a, c in zip(loops, loops[1:]):
        for i in range(n):
            m = (i + 1) % n
            bm.faces.new((a[i], a[m], c[m], c[i]))
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    a, c = k.srgb("120E18"), k.srgb("5E5276")
    h.add(bm, lambda co: tuple(a + (c - a) * dark.get(tuple(round(q, 4) for q in co), 0) ** 3))


def face(s):
    h = s.on("head")
    for side in (-1, 1):
        # Narrow, slanted eyes under a hard brow.
        eye = [(.022, .016), (.062, .010), (.116, .046), (.130, .084), (.084, .070), (.036, .044)]
        bm = k.plate([(x * side, y) for x, y in (eye if side > 0 else eye[::-1])], .016, .003)
        h.add(bm, "FF3048g", tr(0, .010, .122) @ rot(y=9 * side))
        brow = [Vector((.016 * side, .050, .134)), Vector((.062 * side, .068, .134)), Vector((.112 * side, .104, .122)), Vector((.146 * side, .134, .104))]
        h.add(vm.tube(brow, .011, 6, [.008, .013, .011, .003]), "120E18", tr(0, .006, 0))
        # Fangs, curved and sharp, from a thin upper lip.
        fang = [Vector((.040 * side, -.060, .112)), Vector((.041 * side, -.096, .121)), Vector((.036 * side, -.134, .117))]
        h.add(vm.tube(fang, .014, 8, [.0165, .0125, .001]), BONE)
    lip = [Vector((x, -.052 - .012 * math.cos(x * 24) + .05 * abs(x) ** 1.4, .124 - .9 * x * x)) for x in (-.088, -.058, -.029, 0, .029, .058, .088)]
    h.add(vm.tube(lip, .007, 6, [.002, .006, .008, .007, .008, .006, .002]), WINE)


def collar(s):
    """Stands from the collarbones, highest beside the head, lined in red."""
    t = s.on("_collar", like="torso")
    cols, rows = 26, 7

    def at(i, j):
        a = lerp(-134, 134, i / cols)  # 0 is behind him
        g, v = math.radians(a), j / rows
        q = abs(a) / 134
        tall = .335 + .150 * math.exp(-((abs(a) - 62) / 26) ** 2) - .400 * smoothstep(.62, 1.0, q)
        flare = 1.0 + (.72 + .22 * math.exp(-((abs(a) - 62) / 30) ** 2)) * v ** 1.5 * (1 - .55 * smoothstep(.6, 1, q))
        x, z = math.sin(g) * .205 * flare, -math.cos(g) * .172 * flare - .012
        return Vector((x, .640 + .030 * math.cos(g) + tall * v - .045 * smoothstep(.7, 1, q), z))
    out, lining = k.shell([[at(i, j) for j in range(rows + 1)] for i in range(cols + 1)], .014)
    t.add(out, shade(BLACK, "2E2436", .62, 1.10))
    t.add(lining, shade(DEEP, "D01836", .66, 1.02))
    t.add(vm.tube([at(i, rows) for i in range(cols + 1)], .009, 5), SILVER + "mn")


def moves(b):
    """The default cloak's rule, for the longer cape on its own pivot."""
    torso, swing = b.bone("torso"), b.bone("_cape")
    here = b.mat("torso").inverted() @ b.mat("_cape")
    legs = (b.leg("leg_l", -.46, -.86)[0], b.leg("leg_r", -.46, -.86)[0])

    def rule(co):
        co = here @ co
        up = smoothstep(.28, .54, co[1])
        leg = (1 - up) * smoothstep(-.05, -.60, co[1]) * .42
        left = smoothstep(-.16, .16, co[0])
        return {torso: up, swing: 1 - up - leg, legs[0]: leg * left, legs[1]: leg * (1 - left)}
    return rule


def cape(s):
    c = s.on("_cape", moves(s.b), like="torso")
    cols, rows, points = 40, 11, 5

    def at(u, t, off=0.0, cut=.125):
        """u -1..1 across, t 0..1 down to the scalloped hem."""
        arch = abs(math.sin((u + 1) * .5 * math.pi * points))
        s_ = t * (1 - cut * arch ** .8 * t * t)
        x = u * lerp(.262, .560, s_ ** .75)
        fold = math.cos((u + 1) * .5 * math.pi * points * 2) * .026 * smoothstep(.08, .6, t)
        z = -.196 - .215 * s_ - .06 * s_ * s_ + (.150 - .02 * s_) * u * u - fold
        return Vector((x, .690 - 1.450 * s_, z - off))
    grid = [[at(i / cols * 2 - 1, j / rows) for j in range(rows + 1)] for i in range(cols + 1)]
    out, lining = k.shell(grid, .012)
    a, m, z = k.srgb("1A1521"), k.srgb("241B2C"), k.srgb("571022")
    c.add(out, lambda co: tuple(a + (m - a) * smoothstep(.5, -.2, co[1]) + (z - m) * smoothstep(-.42, -.78, co[1])))
    c.add(lining, shade("C01430", DEEP, -.72, .30))
    # Silver along the hem, and the team light above it.
    c.add(vm.tube([at(i / cols * 2 - 1, 1.0) for i in range(cols + 1)], .008, 5), SILVER + "mn")
    bm, rows_ = bmesh.new(), []
    for i in range(31):
        u = (i / 30 * 2 - 1) * .90
        p, q = at(u, .66, .006, 0), at(u, .688, .006, 0)
        back = Vector((0, 0, -.016))
        rows_.append([bm.verts.new(v) for v in (p, p + back, q + back, q)])
    for p, q in zip(rows_, rows_[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((p[i], p[j], q[j], q[i]))
    bm.faces.new(rows_[0])
    bm.faces.new(rows_[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    c.add(bm, "team")


def wing(s, name, side):
    """One bat wing, built for the left and mirrored."""
    pen = s.on(name)
    # Mirrored in the mesh itself, so its faces keep facing out.
    w = lambda bm, color: pen.add(vm.moved(bm, place), color)
    place = vm.scl(1.14 * side, 1.14, 1.14) @ rot(y=10)
    home = place.inverted()
    wrist = Vector((.250, .330, -.030))
    tips = [Vector(p) for p in ((.720, .300, -.110), (.665, -.020, -.070), (.480, -.215, -.035), (.255, -.245, -.010))]
    root = [Vector((0, 0, 0)), Vector((.020, -.110, 0)), Vector((.050, -.215, .004))]

    def finger(i, v):
        """A point of finger i, v 0 at the wrist to 1 at its tip."""
        if i == len(tips):  # the edge along the body, from the shoulder down
            return wrist.lerp(root[0], min(1, v * 2)) if v < .5 else root[0].lerp(root[2], v * 2 - 1)
        t = tips[i]
        mid = wrist.lerp(t, .5) + Vector((.045 - .012 * i, .050 - .014 * i, .030))
        return wrist * (1 - v) ** 2 + mid * (2 * v * (1 - v)) + t * v * v
    nu, nv = 5, 6
    grid = []
    for i in range(len(tips)):
        for a in range(nu + (i == len(tips) - 1)):
            u = a / nu
            hollow = math.sin(math.pi * u)
            col = []
            for b_ in range(nv + 1):
                v = b_ / nv
                e = v * (1 - .20 * hollow * v)
                p = finger(i, e).lerp(finger(i + 1, e), u)
                col.append(p + Vector((0, 0, -.050 * hollow * math.sin(math.pi * min(1, v * .85 + .08)))))
            grid.append(col)
    out, back = k.shell(grid, .010)
    red, dim = k.srgb("A3142F"), k.srgb("340A18")
    skin = lambda co: tuple(red + (dim - red) * smoothstep(.10, .52, (home @ Vector(co) - wrist).length))
    sheet = vm.merge(out, back)
    bmesh.ops.remove_doubles(sheet, verts=sheet.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(sheet, faces=sheet.faces)
    w(sheet, skin)
    w(vm.tube([Vector((-.03, -.02, .02)), Vector((.09, .200, .018)), wrist], .028, 8, [.034, .026, .024]), BLACK)
    for i in range(len(tips)):
        pts = [finger(i, v / 5) for v in range(6)]
        w(vm.tube(pts, .016, 6, [.020, .017, .015, .012, .009, .004]), BLACK)
    w(vm.moved(vm.ellipsoid(.032, .032, .030, 9, 6), tr(*wrist)), BLACK)
    w(vm.tube([wrist, wrist + Vector((-.012, .062, .012)), wrist + Vector((.022, .115, .018))], .015, 7, [.018, .013, .001]), BONE)


def jewel(s):
    """The ruby on its chain, and a bow of dark silk behind it."""
    t = s.on("torso")
    at = tr(0, .585, .232) @ rot(x=-8)
    for side in (-1, 1):
        bow = [(.0, .012), (.070, .046), (.112, .030), (.104, -.046), (.062, -.040), (.0, -.014)]
        t.add(k.plate([(x * side, y) for x, y in (bow if side < 0 else bow[::-1])], .026, .007), WINE, at @ tr(0, 0, -.018) @ rot(y=14 * side), flat=True)
        chain = [Vector((.150 * side, .690, .140)), Vector((.120 * side, .640, .205)), Vector((.062 * side, .598, .236))]
        t.add(vm.tube(chain, .010, 6), SILVER + "mn")
    t.add(vm.torus(.060, .014, 20, 6), SILVER + "m", at @ rot(x=90))
    for i in range(8):
        a = math.pi * i / 4
        t.add(vm.ellipsoid(.010, .010, .010, 6, 4), SILVER + "mn", at @ tr(.078 * math.cos(a), .078 * math.sin(a), 0))
    from skinkit import turned
    t.add(turned([(0, -.030), (.052, -.004), (.036, .024), (0, .030)], 8), "E0183Cm", at @ rot(x=90), flat=True)


def build(b):
    s = Skin(b, __file__)
    crimson, silk, glove = (tuple(k.srgb(c)) for c in ("8C1230", SILK, "ECE6EC"))

    def change(p):
        fn = p["by"]
        if "star" in fn:
            return False
        if p["role"] != um.PAINT:
            return
        if p["i"] in (81, 98):
            p["color"] = lambda co: glove
        elif "framed" in fn and p["node"] == "torso":
            p["color"] = lambda co: crimson
        elif p["color"] is not None and ("framed" in fn or "plate" in fn):
            p["color"] = lambda co: silk
    s.body(drop=["cloak", "sundial", "cowl", "halo", "@_halo"] + ["@_stars[%d]" % i for i in range(5)], change=change)
    # The cowl is added by head(), so it goes by its triangles.
    b.pieces = [p for p in b.pieces if not (p.get("node") == "head" and p["role"] == um.PAINT and len(p["bm"].verts) > 400)]
    hair(s)
    face(s)
    collar(s)
    cape(s)
    jewel(s)
    wing(s, "_wing_l", 1)
    wing(s, "_wing_r", -1)
