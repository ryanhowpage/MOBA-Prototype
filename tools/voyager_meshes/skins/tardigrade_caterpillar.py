"""Caterpillar (Orbit): Tardigrade in fat rings of cream and plum.

Fuzzy tufts stand on every ring, two feelers bob on his brow, a bitten leaf
hangs from his shoulders and the apple on his back is his tank. He owns eight
shoes and no two match. Dry, he is a chrysalis."""

import math
import random

import bmesh
import numpy as np
import vm
from skinkit import Skin
from skins import _waterbear as wb
from skins._sea_life import Paint, blend, rgb, smooth
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import tardigrade as t

CREAM, PLUM, GOLD, LEAF, LEAF2 = "F4E8CA", "7A3F70", "EDB04A", "5F7F38", "9DB45A"
WAVE = (17.5, 13.5)


def ring(p):
    """Where a point lies along his rings: they lean with his body."""
    return p[..., 1] * WAVE[0] + p[..., 2] * WAVE[1]


class Hide(wb.Hide):
    """Fat rings with a deep crease between them; two rolls on each limb."""

    def folds(self, p):
        x, y, z = p.T
        trunk = np.sin(ring(p))
        arm = np.clip((np.abs(x) - .50) / .10, 0, 1) * (z < 1.6)
        limb = np.sin(np.abs(x) * 26 - y * 30)
        leg = np.clip((.36 - z) / .12, 0, 1)
        limb = np.where(leg > .5, np.sin(z * 40), limb)
        w = np.maximum(arm, leg)
        smooth_ = np.clip((-y - .42) / .18, 0, 1) * (z > 1.25) * (np.abs(x) < .4)
        return (trunk * (1 - w) + limb * w * .5) * (1 - smooth_)


def hide(b, h):
    """The hide cut along its creases, so each ring is one clean color."""
    bm = h.mesh(5000)
    for i in range(-3, 9):
        d = (2 * math.pi * i - math.pi / 2) / math.hypot(*WAVE)
        n = Vector((0, WAVE[0], WAVE[1])).normalized()
        bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), dist=.012, plane_co=n * d, plane_no=n)
    # The mask on his face ends in clean lines too.
    for co, no in (((0, -.44, 0), (0, 1, .25)), ((0, 0, 1.55), (0, .28, 1))):
        bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), dist=.008, plane_co=co, plane_no=no)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    kinds = {"cream": [], "plum": []}
    for f in bm.faces:
        c = f.calc_center_median()
        limb = abs(c.x) > .53 and c.z < 1.6 and c.y < .12 or c.z < .27
        mask = (c - Vector((0, -.44, 0))).dot(Vector((0, 1, .25))) < 0 and c.z > 1.2 and not limb
        if limb:
            kind = "plum"
        elif mask:
            kind = "plum" if (c - Vector((0, 0, 1.55))).dot(Vector((0, .28, 1))) > 0 else "cream"
        else:
            kind = "cream" if int(math.floor((c.y * WAVE[0] + c.z * WAVE[1] + math.pi / 2) / (2 * math.pi))) % 2 else "plum"
        kinds[kind].append(f.index)
    for kind, base, light in (("cream", CREAM, "FFF6E2"), ("plum", PLUM, "9A5C90")):
        part = bm.copy()
        part.faces.ensure_lookup_table()
        keep = set(kinds[kind])
        bmesh.ops.delete(part, geom=[f for f in part.faces if f.index not in keep], context="FACES")

        def paint(co, base=rgb(base), light=rgb(light)):
            g = float(h.folds(np.array([list(co)]))[0])
            return tuple(min(q * (1 - .34 * max(0, -g)), 1) for q in blend(base, light, max(0, g) * .8))
        t.put(b, part, wb.INKED, h.weights, color=paint)


def cuffs(b):
    """Tufts round his wrists and ankles, over the shoes."""
    rng = random.Random(8)
    spots = [("_fores[%d]" % (row * 2 + i), (w[0] * x, w[1] + .085, w[2] - .03), (Vector(w) - Vector(e)).normalized() * 1.0, r * .92, x) for row, (a, e, w, r) in enumerate(t.SH) for i, x in enumerate((1, -1))]
    spots += [("_legs[%d]" % (row * 2 + i), (e[0] * x, e[1], .285), Vector((0, 0, -1)), r1 * 1.08, x) for row, (a, e, r0, r1) in enumerate(t.LEG) for i, x in enumerate((1, -1))]
    for node, p, d, r, x in spots:
        d = Vector((d.x * x, d.y, d.z)).normalized()
        side = d.orthogonal().normalized()
        up = d.cross(side)
        hair = []
        for j in range(13):
            a = 2 * math.pi * j / 13 + rng.uniform(-.12, .12)
            o = side * math.cos(a) + up * math.sin(a)
            q = Vector(p) + o * r * .92
            ln = rng.uniform(.085, .12)
            hair.append(vm.tube([q, q + (o * .75 + d * .6).normalized() * ln * .55, q + (o * .55 + d * .9).normalized() * ln], .01, 3, [.030, .022, .002]))
        t.put(b, vm.merge(*hair), wb.PLAIN, b.bone(node), color=t.flat(GOLD if x > 0 else "FFF0CC"))


def tufts(b, h):
    """Little bunches of hair on top of each ring."""
    rng = random.Random(5)
    want = []
    s = np.linspace(.04, .99, 200)
    for deg in (-104, -84, -62, -30, 0, 30, 62, 84, 104):
        p, n, w = h.back(s, [deg] * 200)
        r = ring(p)
        for i in range(1, 199):
            top = math.cos(r[i])  # sin(r) peaks where cos changes sign
            if math.cos(r[i - 1]) > 0 >= top:
                if .14 < s[i] < .93 and abs(deg) < 66 or p[i][1] < -.36 and abs(deg) < 34 or abs(p[i][0]) > .5 and p[i][1] < .1:
                    continue  # under the leaf and the apple
                idx = int(math.floor((r[i] + math.pi / 2) / (2 * math.pi)))
                want.append((Vector(p[i]), Vector(n[i]), idx % 2))
    by = {0: [], 1: []}
    for p, n, odd in want:
        side = n.orthogonal().normalized()
        up = n.cross(side)
        for j in range(6):
            a = 2 * math.pi * j / 6 + rng.uniform(-.3, .3)
            d = (n + (side * math.cos(a) + up * math.sin(a)) * (.55 if j else 0)).normalized()
            ln = rng.uniform(.095, .135)
            q = p - n * .012
            by[odd].append(vm.tube([q, q + d * ln * .6, q + d * ln + Vector((0, .010, -.012))], .01, 3, [.022, .016, .002]))
    t.put(b, vm.merge(*by[0]), wb.PLAIN, h.weights, color=t.flat(GOLD))
    t.put(b, vm.merge(*by[1]), wb.PLAIN, h.weights, color=t.flat("FFF4DC"))


def feelers(b):
    for x, node in ((1, "_feeler_l"), (-1, "_feeler_r")):
        S = t.S
        line = smooth([Vector((0, -.05, .01)) * S, Vector((.02 * x, .06, .03)) * S, Vector((.06 * x, .13, .10)) * S, Vector((.13 * x, .13, .17)) * S], 3)
        b.add(vm.tube(line, .01, 6, [lerp(.026, .015, i / (len(line) - 1)) * S for i in range(len(line))]), wb.INKED, b.bone(node), at=node, color=t.flat(PLUM))
        b.add(vm.ellipsoid(.046 * S, .046 * S, .046 * S, 10, 7), wb.INKED, b.bone(node), at=node, local=tr(*line[-1]), color=t.flat(GOLD))


# ---------------------------------------------------------------- eight shoes

SHOES = (  # upper, toe and sole, stripe or strap, laces, how high, kind
    ("E8503C", "FFF6E8", "FFF6E8", "FFF6E8", .15, "stripe"),
    ("2F8C8C", "FFF6E8", "F2C14A", "FFF6E8", .24, "star"),
    ("F2C14A", "5A3A28", "5A3A28", None, .13, "check"),
    ("F6F0E4", "D07AA8", "D07AA8", None, .16, "strap"),
    ("6A4AA0", "F4E4C0", "F2C14A", "F2C14A", .15, "stripe"),
    ("4A4A54", "E8E0D0", "9DB45A", "9DB45A", .25, "star"),
    ("C8884A", "F4E8D0", "7A4A28", "FFF6E8", .19, "strap"),
    ("8CB8A8", "FFF6E8", "E8784A", "E8784A", .14, "check"),
)


def shoe(b, bone, m, i, size=1.0, low=None):
    """A sneaker in the design's axes: sole on z 0, toe to -Y, ankle over y .03."""
    upper, toe, mark, lace, high, kind = SHOES[i]
    high = min(high, low or .19)
    m = m @ vm.scl(size, size, size)
    put = lambda bm, c, ink=True, at=tr(), **kw: t.put(b, bm, wb.INKED if ink else wb.PLAIN, bone, m=m @ at, color=t.flat(c), **kw)

    def outline(wide, long, n=14):
        pts = []
        for q in range(n):
            a = 2 * math.pi * q / n
            x, y = math.sin(a), math.cos(a)
            pts.append((x * wide * (1 + (.12 if y < 0 else -.10) * abs(y)), y * long - .055))
        return pts
    sole = vm.slab([(x, y) for x, y in outline(.112, .195)][::-1], .050, .012, 1)
    put(sole, toe, at=tr(0, 0, .025))
    f = lambda p: k.su(k.ell(p, (0, -.085, .075), (.098, .150, .072)), k.cap(p, (0, .045, .06), (0, .055, high), .092, .080), .05)
    put(t.skin(f, (-.14, -.28, .0), (.14, .18, high + .12), .028, 150), upper)
    put(vm.moved(vm.ellipsoid(.082, .055, .050, 9, 5), tr(0, -.185, .068)), toe, False)  # the toe cap
    put(vm.moved(vm.torus(.080, .017, 9, 4), tr(0, .056, high + .022) @ rot(x=90)), mark if kind != "check" else toe, False)
    if lace:
        for j in range(3):
            put(vm.moved(vm.tube([(-.052, 0, -.006), (0, 0, .010), (.052, 0, -.006)], .009, 4), tr(0, -.095 + .040 * j, .137 + .012 * j)), lace, False)
    for x in (1, -1):
        if kind == "stripe":
            for j in (0, 1):
                put(k.bar(.012, .080, .022), mark, False, tr(.092 * x, -.010 + .045 * j, .085) @ rot(x=68))
        elif kind == "star":
            star = [((.044 if q % 2 == 0 else .019) * math.cos(math.pi / 2 + math.pi * q / 5), (.044 if q % 2 == 0 else .019) * math.sin(math.pi / 2 + math.pi * q / 5)) for q in range(10)]
            put(vm.slab(star, .016, 0), mark, False, tr(.090 * x, .050, high * .62) @ rot(z=90) @ rot(x=90))
        elif kind == "check":
            for j in range(4):
                put(k.bar(.012, .026, .026), mark, False, tr(.096 * x, -.115 + .052 * j, .066 + .026 * (j % 2)))
    if kind == "strap":
        for j in (0, 1):
            put(vm.moved(vm.tube([(-.100, 0, -.045), (-.070, 0, .008), (0, 0, .026), (.070, 0, .008), (.100, 0, -.045)], .014, 5), tr(0, -.095 + .075 * j, .125 + .010 * j)), mark, False)


def shoes(b):
    n = 0
    for row, (a, e, w, r) in enumerate(t.SH):
        for i, x in enumerate((1, -1)):
            shoe(b, b.bone("_fores[%d]" % (row * 2 + i)), tr(w[0] * x, w[1] - .045, w[2] - .125) @ rot(x=(-34, -26)[row]), n, 1.30, .125)
            n += 1
    for row, (a, e, r0, r1) in enumerate(t.LEG):
        for i, x in enumerate((1, -1)):
            shoe(b, b.bone("_legs[%d]" % (row * 2 + i)), tr(e[0] * x, e[1] - .035, .0) @ rot(z=(16, 14)[row] * x), n, 1.42)
            n += 1


# ---------------------------------------------------------------- the leaf and the apple

def leaf(b, h):
    """A leaf as long as his back: a rib down the middle, veins, a few bites."""
    ns, nd = 13, 17
    s = np.linspace(.17, .97, ns)
    half = [68 * math.sin(math.pi * min(1, (u * .90 + .10))) ** .62 * (1 if u < .55 else 1 - .10 * (u - .55)) for u in np.linspace(0, 1, ns)]
    half[-1] = 9
    ss, dd = [], []
    for i in range(ns):
        for j in range(nd):
            v = -1 + 2 * j / (nd - 1)
            ss.append(s[i] + .055 * abs(v) ** 1.4)
            dd.append(v * half[i])
    p, n, _ = h.back(ss, dd)
    v = np.abs(np.tile(np.linspace(-1, 1, nd), ns))
    tooth = np.array([(.010 if (i + j) % 2 else -.006) for i in range(ns) for j in range(nd)])
    q = (p + n * (.052 + .030 * v + tooth * (v > .9))[:, None]).reshape(ns, nd, 3)
    for _ in range(2):
        q[1:-1] = q[1:-1] * .5 + (q[2:] + q[:-2]) * .25
    bites = {(4, 0), (5, 0), (4, 1), (5, 1), (9, 15), (8, 15), (9, 14), (2, 15), (10, 1), (10, 0)}

    def tone(i, j):
        if (i, j) in bites:
            return "gap"
        return LEAF
    bone = b.bone("_leaf")
    for bm, c in wb.cloth(q, .016, tone):
        if c != "gap":
            t.put(b, bm, wb.INKED, bone, color=lambda co, c=c: blend(rgb(c), rgb(LEAF2), .40 + .30 * math.sin(co[0] * 16 + co[1] * 9)))
    mid = [Vector(q[i, nd // 2]) + Vector((0, .0, .012)) for i in range(ns)]
    t.put(b, vm.tube(mid, .02, 6, [lerp(.026, .008, i / (ns - 1)) for i in range(ns)]), wb.PLAIN, bone, color=t.flat("D5DC8E"))
    for i in range(1, ns - 3, 2):
        for d in (1, -1):
            line = []
            for a in range(5):
                j = nd // 2 + d * a * 2
                ii = min(i + a * .55, ns - 1)
                lo, f = int(ii), ii - int(ii)
                hi = min(lo + 1, ns - 1)
                if (lo, j - (d > 0)) in bites or (lo, j) in bites:
                    break
                line.append(Vector(q[lo, j]).lerp(Vector(q[hi, j]), f) + Vector((0, .004, .008)))
            if len(line) > 2:
                t.put(b, vm.tube(line, .01, 4, [lerp(.012, .004, z / 4) for z in range(len(line))]), wb.PLAIN, bone, color=t.flat("BCCB78"))
    # A twig pins it at his throat; drops of dew hold the team's light.
    t.put(b, vm.tube(smooth([Vector(q[0, nd // 2]) + Vector((0, -.05, .05)), mid[0], mid[1]], 2), .02, 6, [.012, .018, .024, .024, .024][:5]), wb.INKED, bone, color=t.flat("7A5638"))
    for i, j in ((3, 3), (3, 13), (7, 2), (7, 14), (10, 5), (10, 11), (8, 8)):
        t.put(b, vm.ellipsoid(.046, .046, .036, 9, 6), "team", bone, m=tr(*(Vector(q[i, j]) + Vector((0, .010, .022)))), ao=False)


def apple(b, h):
    """His tank, with one bite out of it and a straw."""
    chest = h.chest
    m = tr(0, .33, 1.56) @ rot(x=30)
    bite = [(.17, .06, .10), (.20, -.03, .04), (.19, .10, .0)]

    def f(p):
        r = np.hypot(p[:, 0], p[:, 1])
        d = k.ell(p, (0, 0, 0), (.225, .225, .205)) + .055 * np.exp(-(r / .070) ** 2) * (np.abs(p[:, 2]) > .05) + .010 * np.cos(np.arctan2(p[:, 1], p[:, 0]) * 5) * (p[:, 2] < 0)
        for c in bite:
            d = k.ss(d, k.ell(p, c, (.072, .072, .072)), .012)
        return d

    def skin(co):
        if min((Vector(co) - Vector(c)).length for c in bite) < .083:
            return rgb("FFF3CE")
        g = .5 + .5 * math.sin(math.atan2(co[1], co[0]) * 3 + co[2] * 5)
        return blend(blend(rgb("D9553A"), rgb("F0A63C"), .35 * g + smoothstep(.0, -.18, co[2]) * .5), rgb("C9CF6A"), smoothstep(.12, .20, co[2]) * .6)
    t.put(b, t.skin(f, (-.27, -.27, -.25), (.27, .27, .25), .028, 900), wb.INKED, chest, m=m, color=skin)
    t.put(b, vm.tube([(0, 0, .12), (.004, .01, .19), (.022, .03, .25)], .01, 6, [.012, .013, .019]), wb.INKED, chest, m=m, color=t.flat("6A4428"))
    lf = vm.slab([(0, 0), (.055, .035), (.13, .040), (.185, 0), (.13, -.040), (.055, -.035)], .010, .003, 1)
    t.put(b, lf, wb.INKED, chest, m=m @ tr(.01, .02, .205) @ rot(y=-24, z=35), color=t.flat(LEAF2))
    # The straw: green stripes, out of the bite's other side to his mouth.
    pts = smooth([Vector((.05, .30, 1.72)), Vector((.12, .14, 1.90)), Vector((.29, -.10, 1.93)), Vector((.40, -.31, 1.82)), Vector((.41, -.52, 1.63)), Vector((.34, -.70, 1.49)), Vector((.235, -.83, 1.43))], 3)

    def along(co):
        w = smoothstep(.0, -.55, t.FORWARD - co[2] / t.S)
        return {chest: 1 - w, h.head: w}
    rings = [vm.tube([pts[i], pts[i + 1]], .026, 7) for i in range(len(pts) - 1)]
    for q in (0, 1):
        t.put(b, vm.merge(*rings[q::2]), wb.INKED, along, color=t.flat(("FFF6E4", "8CA84A")[q]))


def packs(b, h):
    """Two acorn-cup baskets on a vine belt."""
    t.belt(b, h, (0, .60, .68), (0, -.90, .42), h.body, .075)
    for x, name in ((1, "_pack_l"), (-1, "_pack_r")):
        p = b.bone(name)
        m = tr(.585 * x, .56, .74) @ rot(y=8 * x)
        t.put(b, vm.moved(vm.lathe([(.001, -.02), (.075, .0), (.120, .060), (.135, .130), (.120, .150), (.095, .140)], 12), rot(x=90)), wb.INKED, p, m=m, color=lambda co: blend(rgb("6A4428"), rgb("B08048"), .5 + .5 * math.sin(co[2] * 90)))
        t.put(b, vm.ellipsoid(.105, .105, .110, 11, 7), wb.INKED, p, m=m @ tr(0, 0, .165), color=lambda co: blend(rgb("B87A34"), rgb("EDC878"), .5 + co[2] * 4))
        t.put(b, vm.tube([(0, 0, .25), (0, 0, .31)], .012, 5), wb.INKED, p, m=m, color=t.flat("6A4428"))
        t.put(b, vm.moved(vm.torus(.130, .016, 14, 5), rot(x=90)), "team", p, m=m @ tr(0, 0, .128), ao=False)


def balls(s):
    b = s.b
    rng = random.Random(2)
    r = .555

    def f(p):
        a = np.arctan2(p[:, 2], p[:, 1])
        return k.ell(p, (0, 0, 0), (.52, r, r)) - .034 * (np.abs(np.sin(a * 4)) ** .55 - .5) * np.clip(1.3 - np.abs(p[:, 0]) * 1.7, .1, 1)

    def paint(co):
        a = math.atan2(co[2], co[1])
        i = int(math.floor(a * 4 / math.pi)) % 2
        c = rgb(CREAM) if i else rgb(PLUM)
        return tuple(q * (.70 + .32 * abs(math.sin(a * 4)) ** .5) for q in c)
    wb.on_ball(s, "_ball", t.skin(f, (-.64,) * 3, (.64,) * 3, .038, 1500), wb.INKED, paint)
    hair = {0: [], 1: []}
    for i in range(8):
        a = math.pi / 4 * (i + .5)
        for x in (-.26, 0, .26):
            d = Vector((x * 1.3, math.cos(a), math.sin(a))).normalized()
            p = Vector((x, math.cos(a) * (r + .012) * math.sqrt(1 - (x / .52) ** 2), math.sin(a) * (r + .012) * math.sqrt(1 - (x / .52) ** 2)))
            for j in range(5):
                q = (d + Vector((rng.uniform(-.5, .5), rng.uniform(-.5, .5), rng.uniform(-.5, .5)))).normalized()
                hair[int(math.floor(a * 4 / math.pi)) % 2].append(vm.tube([p - d * .01, p + q * rng.uniform(.065, .095)], .01, 3, [.024, .002]))
    wb.on_ball(s, "_ball", vm.merge(*hair[1]), wb.PLAIN, t.flat(GOLD))
    wb.on_ball(s, "_ball", vm.merge(*hair[0]), wb.PLAIN, t.flat("FFF4DC"))
    for x in (1, -1):  # toes and soles of the shoes, tucked in at the sides
        for i in range(4):
            a = math.radians(45 + 90 * i)
            c = SHOES[i + (0 if x > 0 else 4)]
            y, z = .24 * math.cos(a), .24 * math.sin(a)
            wb.on_ball(s, "_ball", vm.ellipsoid(.085, .115, .115, 7, 5), wb.INKED, t.flat(c[0]), tr(.465 * x, y, z))
            wb.on_ball(s, "_ball", vm.ellipsoid(.030, .085, .085, 7, 3), wb.PLAIN, t.flat(c[1]), tr(.545 * x, y * .95, z * .95))
    wb.team_hubs(s, "_ball", .560)
    # Dry Spell: the chrysalis, standing on its tail, ribbed and dotted with gold.
    def f(p):
        z = p[:, 2]
        r_ = np.hypot(p[:, 0], p[:, 1])
        wide = np.interp(z, [-.44, -.36, -.20, .04, .24, .38, .47], [.05, .17, .31, .40, .37, .24, .06])
        a = np.arctan2(p[:, 1], p[:, 0])
        rib = .018 * np.sin(np.clip(z, -.44, .06) * 46) * (z < .06) + .012 * np.cos(a * 6)
        return np.maximum((r_ - wide - rib) * .75, np.abs(z) - .47)

    def shell(co):
        c = blend(rgb("8FA05A"), rgb("E3DDA0"), smoothstep(-.40, .42, co[2]) + .25 * math.cos(math.atan2(co[1], co[0]) * 6))
        return tuple(q * (.86 + .14 * math.sin(co[2] * 46) * (co[2] < .06)) for q in c)
    wb.on_ball(s, "_husk", t.skin(f, (-.52, -.52, -.52), (.52, .52, .52), .032, 1150), wb.INKED, shell)
    for i in range(12):
        a = 2 * math.pi * i / 12
        z = .10 + .03 * math.cos(6 * a)
        wb.on_ball(s, "_husk", vm.ellipsoid(.024, .024, .024, 5, 3), "rgb:FFFFFF+metal", t.flat("F0C04A"), tr(math.cos(a) * .405, math.sin(a) * .405, z))
    band = [Vector((math.cos(a) * .372, math.sin(a) * .372, .235 + .012 * math.cos(3 * a))) for a in (2 * math.pi * i / 24 for i in range(25))]
    wb.on_ball(s, "_husk", vm.tube(band, .012, 3), "rgb:FFFFFF+metal", t.flat("F0C04A"))
    for x in (1, -1):  # the team's light glows through the wing cases
        lens = vm.ellipsoid(.030, .055, .085, 9, 6)
        wb.on_ball(s, "_husk", lens, "team", None, tr(.392 * x, -.03, -.03), ao=False)
    lens = vm.ellipsoid(.055, .030, .085, 9, 6)
    for y in (1, -1):
        wb.on_ball(s, "_husk", lens.copy(), "team", None, tr(0, .392 * y, -.03), ao=False)
    for i in range(6):  # silk that holds it to the ground
        a = 2 * math.pi * i / 6
        wb.on_ball(s, "_husk", vm.tube([(math.cos(a) * .09, math.sin(a) * .09, -.38), (math.cos(a) * .26, math.sin(a) * .26, -.468)], .01, 4, [.016, .007]), wb.PLAIN, t.flat("FFF6E4"))


def build(b):
    s = Skin(b, __file__)
    wb.colors(MOSS=CREAM, DEEP=PLUM, PALE="F8DDB0", LIGHT=CREAM, PLUM="8A4A7C", CLAW=GOLD, TOOTH="FFF6E4", STRAP="6E8A3C", CANVAS=GOLD, IVORY=CREAM, NAVY=PLUM)
    h = Hide(b, amp=.036)
    hide(b, h)
    first = len(b.pieces)
    t.face(b, h)
    gone = {first + i for i in (13, 15, 16, 17, 19, 20)}  # the upper whiskers and the small eyes
    b.pieces[:] = [p for i, p in enumerate(b.pieces) if i not in gone]
    for x in (1, -1):  # bigger, friendlier eyes and round cheeks
        t.put(b, vm.ellipsoid(.082, .070, .078, 13, 9), wb.INKED, h.head, m=tr(.215 * x, -.735, 1.700), color=t.flat("FFFDF4"))
        t.put(b, vm.ellipsoid(.052, .040, .056, 11, 7), wb.PLAIN, h.head, m=tr(.232 * x, -.783, 1.702), color=t.flat("2A1626"))
        t.put(b, vm.ellipsoid(.017, .012, .017, 6, 5), wb.PLAIN, h.head, m=tr(.250 * x, -.820, 1.724), color=t.flat("FFFFFF"), ao=False)
        t.put(b, vm.ellipsoid(.045, .030, .038, 9, 5), wb.PLAIN, h.head, m=tr(.225 * x, -.755, 1.560), color=t.flat("E89A90"))
    feelers(b)
    tufts(b, h)
    shoes(b)
    cuffs(b)
    leaf(b, h)
    apple(b, h)
    packs(b, h)
    wb.lights(b, h)
    balls(s)
