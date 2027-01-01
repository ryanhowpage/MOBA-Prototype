"""Torpor, Warden (Nivalis): a winter moth who stands as tall as a person.

Made by Opus 5.6 (Dec 2026) from her approved concept: a white ruff of long
tufts in three tiers, a round furred head with two great dark eyes under
feathered antennae, slate limbs that end in hooked claws, a banded abdomen,
and four broad wings painted like a moon moth's, dark scalloped lines and an
eye-spot on each, on both sides. The key to Vault Two-Eleven hangs from the
ruff on a red cord, strung with lamps in her team's color.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.b11kit import along

INKED, PLAIN = "rgb:FFFFFF+ink", "rgb:FFFFFF"
GOLD = "rgb:C9A45A+metal+ink"
CREAM, WHITE, SHADE, GRAY = (k.srgb(c) for c in ("E8E1CF", "FBF7EA", "A3AAA3", "BFC6BF"))
LIMB, LIMB_HI, CLAW = (k.srgb(c) for c in ("46535C", "6C7D86", "232C33"))
PALE, MINT, SLATE, NIGHT, PUPIL, FROST = (k.srgb(c) for c in ("E6EBE2", "86C9B4", "55656F", "22323C", "C6F7E6", "F6FAF5"))
STEM, STEM_HI = k.srgb("A89A78"), k.srgb("E6DABB")


class Paint:
    """Gathers small pieces into one mesh and remembers each corner's color."""

    def __init__(self):
        self.bm, self.c = bmesh.new(), {}

    def key(self, co):
        return (round(co[0], 5), round(co[1], 5), round(co[2], 5))

    def vert(self, p, c):
        v = self.bm.verts.new(p)
        self.c[self.key(v.co)] = tuple(float(min(max(x, 0.0), 1.0)) for x in c)
        return v

    def face(self, *vs):
        if len(set(vs)) > 2:
            self.bm.faces.new(vs)

    def fix(self):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        return self.bm

    def of(self, co):
        return self.c.get(self.key(co), (1.0, 1.0, 1.0))

    def add(self, b, role, w, at, **kw):
        b.add(self.bm, role, w, at=at, color=self.of, **kw)


def tuft(pt, base, out, down, length, width, low=SHADE, mid=CREAM, high=WHITE, curl=.35, lift=.0):
    """One lock of fur: a pointed, ridged leaf that leaves `base` along `out`
    and bends toward `down`. Flat underneath, 18 triangles."""
    out, down = Vector(out).normalized(), Vector(down).normalized()
    p, d = Vector(base), (out * (1 - curl) + down * curl).normalized()
    side = down.cross(out)
    side = side.normalized() if side.length > .05 else Vector((1, 0, 0))
    rows = []
    for t, w, h, c in ((0.0, .62, .30, low), (.36, 1.0, .42, mid), (.70, .74, .30, mid * .45 + high * .55)):
        q = p + d * length * t + down * length * curl * t * t * .5
        n = side.cross(d).normalized()
        if n.dot(out) < 0:
            n = -n
        rows.append([pt.vert(q - side * width * w * .5, c * .93), pt.vert(q + n * width * h, c), pt.vert(q + side * width * w * .5, c * .93), pt.vert(q - n * width * .10, low * .8)])
    tip = pt.vert(p + d * length + down * length * curl * .5 + Vector((0, 0, lift)), high)
    for a, e in zip(rows, rows[1:]):
        for i in range(4):
            j = (i + 1) % 4
            pt.face(a[i], a[j], e[j], e[i])
    for i in range(4):
        pt.face(rows[-1][i], rows[-1][(i + 1) % 4], tip)


def limb(b, bone, at, pts, radii, segs=8, w=None, tone=(LIMB, LIMB_HI)):
    """A chitin limb through `pts`, paler along its middle."""
    n = 5 * (len(pts) - 1)
    path = along(pts, n)
    r = [float(np.interp(i / n * (len(pts) - 1), range(len(pts)), radii)) for i in range(n + 1)]
    b.add(vm.tube(path, r[0], segs, r), INKED, bone if w is None else w, at=at,
          color=lambda co: tuple(tone[0] + (tone[1] - tone[0]) * smoothstep(-.02, .035, co.z + co.y * .0)))


def claw(b, bone, at, p, prongs, r=.016, segs=6, role=PLAIN):
    """Hooked claws from p: `prongs` is a list of (knuckle, tip) offsets."""
    p = Vector(p)
    bms = []
    for a, e in prongs:
        a, e = Vector(a), Vector(e)
        bms.append(vm.tube(along([p, p + a, p + e], 5), r, segs, [r, r * 1.08, r * .98, r * .78, r * .48, r * .10]))
    far = max(Vector(e).length for _, e in prongs)
    b.add(vm.merge(*bms), role, bone, at=at, color=lambda co: tuple(LIMB_HI * .8 + (CLAW - LIMB_HI * .8) * smoothstep(far * .35, far * .8, (co - p).length)))


# ---------------------------------------------------------------- wings

class Wing:
    """One wing in its hinge's space, flat in X and Y with the root at the
    origin: u runs from the root (0) to the margin (1), w from the leading
    edge (0) to the trailing edge (1)."""

    def __init__(self, side, a0, a1, reach, spot, spot_r, waves):
        self.side, self.a0, self.a1, self.reach, self.spot, self.spot_r, self.waves = side, a0, a1, reach, spot, spot_r, waves

    def margin(self, w):
        return self.reach(w) * (1 - .034 * abs(math.sin(math.pi * w * self.waves)) ** .8)

    def flat(self, u, w):
        """Where (u, w) lies, before the wing bends."""
        # The leading edge bows forward and the trailing edge is a little hollow.
        a = lerp(self.a0, self.a1, w) + math.sin(math.pi * min(u, 1.0)) * (7.0 * (1 - w) ** 3 + 5.0 * w ** 3)
        r = max(u, .035) * self.margin(w)
        return r * math.cos(math.radians(a)), r * math.sin(math.radians(a))

    def bend(self, x, y):
        """The camber: cupped toward her back, with a soft ripple."""
        r = math.hypot(x, y)
        return -.085 * math.sin(min(r, 1.5) * 1.75) - .012 * math.sin(6.5 * math.atan2(y, x + .001) + 1.0) * min(r, 1.0)

    def at(self, x, y, lift=0.0):
        return Vector((x * self.side, y, self.bend(x, y) + lift))


def orient(bm, z):
    """Turns every face of an open sheet to look along z (+1 front, -1 back)."""
    bm.normal_update()
    bmesh.ops.reverse_faces(bm, faces=[f for f in bm.faces if f.normal.z * z < 0])
    return bm


def wing(b, node, g, cols=27):
    bone = b.bone(node)
    lines = lambda w: .013 * math.sin(w * 31.0) + .010 * math.sin(w * 13.0 + 1.0)
    # Bands from the root out: (inner edge, outer edge, inner color, outer color).
    bands = [(.0, .20, CREAM * .5 + PALE * .5, PALE), (.20, .395, PALE, PALE * .72 + MINT * .28), (.395, .435, SLATE, SLATE), (.435, .62, PALE * .55 + MINT * .45, MINT * .85 + PALE * .15),
             (.62, .815, MINT * .85 + PALE * .15, MINT * .92), (.815, .86, SLATE * .9, SLATE * .9), (.86, .925, MINT * 1.02, PALE * .4 + MINT * .6), (.925, .998, FROST, FROST)]
    for z in (1, -1):
        lift = .006 * z
        pt = Paint()
        dim = 1.0 if z < 0 else .97
        for n, (u0, u1, c0, c1) in enumerate(bands):
            rows = []
            for u, c in ((u0, c0), (u1, c1)):
                row = []
                for i in range(cols + 1):
                    w = i / cols
                    uu = u + (lines(w) if .3 < u < .9 else 0.0)
                    x, y = g.flat(uu, w)
                    row.append(pt.vert(g.at(x, y, lift * (1.0 if u < .95 else .7) + 3e-5 * n), np.array(c) * dim * (1 - .10 * smoothstep(.55, 1.0, w))))
                rows.append(row)
            for i in range(cols):
                pt.face(rows[0][i], rows[0][i + 1], rows[1][i + 1], rows[1][i])
        orient(pt.bm, z)
        pt.add(b, PLAIN, bone, node)
        # Veins, fanning out from the root.
        pt = Paint()
        for w in (.10, .24, .38, .52, .66, .80, .92):
            for u0, u1 in ((.10, .385), (.445, .80)):
                last = None
                for i in range(4):
                    u = lerp(u0, u1, i / 3)
                    x, y = g.flat(u, w)
                    x1, y1 = g.flat(u, w + .01)
                    n = Vector((x1 - x, y1 - y)).normalized() * lerp(.0065, .0035, u)
                    now = [pt.vert(g.at(x + n.x * s, y + n.y * s, lift * 1.55), SLATE * .55 + MINT * .40) for s in (-1, 1)]
                    if last:
                        pt.face(last[0], last[1], now[1], now[0])
                    last = now
        orient(pt.bm, z)
        pt.add(b, PLAIN, bone, node)
        # The eye-spot: crisp rings, an egg a little longer outward.
        pt = Paint()
        n = 24
        cx, cy = g.spot
        ang = math.atan2(cy, cx)
        ca, sa = math.cos(ang), math.sin(ang)
        ringpts = lambda r: [(cx + r * (1.10 * math.cos(t) * ca - .92 * math.sin(t) * sa), cy + r * (1.10 * math.cos(t) * sa + .92 * math.sin(t) * ca)) for t in (2 * math.pi * i / n for i in range(n))]
        for q, (r0, r1, c0, c1) in enumerate(((1.0, .78, NIGHT, NIGHT), (.78, .56, MINT, PALE), (.56, .34, NIGHT, NIGHT), (.34, 0.0, MINT, PUPIL))):
            a = [pt.vert(g.at(x, y, lift * 2.1 + 3e-5 * q), c0) for x, y in ringpts(r0 * g.spot_r)]
            e = [pt.vert(g.at(x, y, lift * 2.1 + 3e-5 * q), c1) for x, y in ringpts(max(r1, .001) * g.spot_r)]
            for i in range(n):
                j = (i + 1) % n
                pt.face(a[i], a[j], e[j], e[i])
        x, y = cx + g.spot_r * .13, cy + g.spot_r * .16
        c = pt.vert(g.at(x, y, lift * 2.7), WHITE)
        dot = [pt.vert(g.at(x + g.spot_r * .10 * math.cos(t), y + g.spot_r * .10 * math.sin(t), lift * 2.7), WHITE) for t in (2 * math.pi * i / 8 for i in range(8))]
        for i in range(8):
            pt.face(c, dot[i], dot[(i + 1) % 8])
        orient(pt.bm, z)
        pt.add(b, PLAIN, bone, node, ao=False)
    # The rim: a stout leading vein, thin round the margin and back. It
    # carries the outline and hides the seam between the two faces.
    path = [g.flat(i / 9, 0.0) for i in range(1, 10)]
    thick = [lerp(.021, .011, i / 8) for i in range(9)]
    m = 2 * cols
    path += [g.flat(1.0, i / m) for i in range(1, m)]
    thick += [.0085] * (m - 1)
    path += [g.flat(i / 7, 1.0) for i in range(7, 0, -1)]
    thick += [lerp(.012, .0085, i / 7) for i in range(7, 0, -1)]
    loops, bm = [], bmesh.new()
    pts = [Vector(p) for p in path]
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        n, t = Vector((d.y, -d.x)), thick[i]
        loops.append([bm.verts.new(g.at(p.x + n.x * a * t, p.y + n.y * a * t, c * max(t, .010))) for a, c in ((1.0, 0), (0, 1.0), (-1.3, 0), (0, -1.0))])
    for a, e in zip(loops, loops[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], e[j], e[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    b.add(bm, INKED, bone, at=node, color=lambda co: tuple(k.srgb("6E7F80") + (FROST * .96 - k.srgb("6E7F80")) * smoothstep(.55, .95, math.hypot(co.x, co.y))))
    # A furred root where it joins her back.
    pt = Paint()
    for i in range(5):
        a = math.radians(lerp(g.a0, g.a1, i / 4))
        d = Vector((math.cos(a) * g.side, math.sin(a), 0))
        for z in (1, -1):
            tuft(pt, d * .02 + Vector((0, 0, .012 * z)), Vector((0, 0, z)), d, .19, .075, curl=.92)
    pt.fix()
    pt.add(b, INKED, bone, node)


# ---------------------------------------------------------------- body

def tier(pt, rng, y, r, length, n, width, out=.0, squash=.92, z=0.0, colors=(SHADE, CREAM, WHITE), curl=.62, skip=None):
    """A ring of fur hanging from height y."""
    for i in range(n):
        a = 2 * math.pi * (i + rng.uniform(-.22, .22)) / n
        d = Vector((math.sin(a), 0, math.cos(a) * squash))
        if skip and skip(math.degrees(a) % 360):
            continue
        s = rng.uniform(.82, 1.14)
        tuft(pt, Vector((0, y + rng.uniform(-.012, .012), z)) + d * r, d + Vector((0, out, 0)), (d.x * .10, -1, d.z * .10), length * s, width * rng.uniform(.9, 1.12), *colors, curl=curl)


def body(b, t):
    rng = np.random.default_rng(4)
    # The trunk under the fur.
    b.add(vm.loft([(-.06, .11, .10, 2.2), (.02, .135, .125, 2.2), (.12, .15, .14, 2.2), (.30, .19, .165, 2.2), (.44, .20, .17, 2.2), (.56, .15, .14, 2.2), (.66, .09, .09, 2.0)], 14, cap0=.4, cap1=.2), INKED, t, at="torso", color=k.fade("A3AAA3", "E8E1CF", -.05, .45, 1))
    for y, r, ln, n, w, out, cur in ((.20, .150, .20, 15, .080, .0, .80), (.335, .172, .22, 17, .086, .05, .74), (.475, .188, .245, 19, .092, .15, .66)):
        pt = Paint()
        tier(pt, rng, y, r, ln, n, w, out, colors=(SHADE, GRAY * .35 + CREAM * .65, CREAM), curl=cur)
        pt.fix()
        pt.add(b, INKED, t, "torso")
    # The ruff proper: two long pale tiers standing off her shoulders.
    pt = Paint()
    tier(pt, rng, .600, .165, .28, 21, .098, .40, curl=.52)
    tier(pt, rng, .675, .115, .26, 18, .092, .85, curl=.42, z=.01)
    pt.fix()
    pt.add(b, INKED, t, "torso")
    # Lamps: a pair on the cord, one on each shoulder, one between the wings.
    for x, y, z, r in ((.115, .345, .292, .026), (-.115, .345, .292, .026)):
        b.add(vm.ellipsoid(r, r, r, 10, 7), "team", t, at="torso", local=tr(x, y, z))
    for s in (-1, 1):
        b.add(vm.ellipsoid(.024, .036, .036, 10, 7), "team", t, at="torso", local=tr(.292 * s, .500, .02))
        b.add(vm.torus(.040, .011, 12, 5), GOLD, t, at="torso", local=tr(.283 * s, .500, .02) @ rot(z=90))
    b.add(vm.ellipsoid(.040, .062, .026, 12, 8), "team", t, at="torso", local=tr(0, .52, -.292) @ rot(x=-10))
    b.add(vm.torus(.056, .012, 14, 5), GOLD, t, at="torso", local=tr(0, .52, -.284) @ rot(x=80) @ scl(.78, 1, 1.18))
    # The cord.
    cord = along([(.150, .430, .165), (.140, .385, .255), (.092, .318, .306), (0, .272, .325), (-.092, .318, .306), (-.140, .385, .255), (-.150, .430, .165)], 20)
    b.add(vm.tube(cord, .0125, 6), "rgb:B3262C+ink", t, at="torso")


def key(b):
    """The key to Vault Two-Eleven, as long as her hand."""
    kb = b.bone("_key")
    parts = [vm.moved(vm.torus(.052, .0145, 18, 6), tr(0, -.052, 0) @ rot(x=90)), vm.moved(vm.cylinder(.0135, .0125, .155, 8), tr(0, -.262, 0)), vm.moved(vm.torus(.0165, .0075, 10, 5), tr(0, -.118, 0)),
             vm.moved(k.block(.058, .020, .020, .004), tr(.030, -.246, 0)), vm.moved(k.block(.040, .020, .020, .004), tr(.022, -.208, 0)), vm.moved(k.block(.016, .034, .020, .004), tr(.052, -.232, 0))]
    b.add(vm.merge(*parts), GOLD, kb, at="_key")
    b.add(vm.torus(.017, .0075, 10, 5), "rgb:B3262C", kb, at="_key", local=tr(0, -.004, 0) @ rot(z=90))


def head(b):
    h = b.bone("head")
    b.add(vm.loft([(-.075, .070, .075, 2.1, 0, .030), (-.03, .118, .118, 2.1, 0, .020), (.045, .142, .140, 2.1, 0, .010), (.115, .130, .128, 2.1, 0, .0), (.170, .088, .088, 2.1, 0, -.005)], 16, cap0=.5, cap1=.55), INKED, h, at="head", color=k.fade("BFC6BF", "FBF7EA", -.07, .10, 1))
    # A furred brow and bridge between the eyes, and cheeks under them.
    pt = Paint()
    for x, y, z, dx, ln, w in ((0, .150, .118, 0, .135, .082), (-.036, .165, .100, -.25, .10, .062), (.036, .165, .100, .25, .10, .062)):
        tuft(pt, (x, y, z), (dx, .2, 1), (dx * .15, -1, .30), ln, w, CREAM * .9, CREAM, WHITE, curl=.80)
    for s in (-1, 1):
        for i in range(5):
            a = math.radians(18 + 32 * i) * s
            d = Vector((math.sin(a), 0, math.cos(a)))
            tuft(pt, Vector((0, -.028, .022)) + d * .108, d, (d.x * .5, -1, d.z * .5), .125, .088, SHADE * .5 + CREAM * .5, CREAM, WHITE, curl=.50)
    for a in (-52, -26, 0, 26, 52, 180, 150, 210):
        r = math.radians(a)
        d = Vector((math.sin(r), .9, math.cos(r) * .35 - .55))
        tuft(pt, Vector((math.sin(r) * .070, .165, math.cos(r) * .05 - .030)), d, (d.x, 1, -.8), .115, .060, CREAM * .9, CREAM, WHITE, curl=.45)
    pt.fix()
    pt.add(b, INKED, h, "head")
    # Eyes: dark glass, lit teal from below, with a window's glint.
    for s in (-1, 1):
        m = tr(.104 * s, .070, .074) @ rot(y=30 * s)
        lo, hi = k.srgb("2F7F78"), k.srgb("0B141C")
        b.add(vm.moved(vm.ellipsoid(.086, .100, .070, 18, 12), scl(1, 1, 1)), "rgb:FFFFFF+metal+ink", h, at="head", local=m, ao=False,
              color=lambda co: tuple(lo + (hi - lo) * smoothstep(-.105, -.015, co.y - co.z * .25)))
        for x, y, r in ((.026, .040, .0185), (-.020, -.030, .0095)):
            z = .070 * math.sqrt(max(0, 1 - (x / .086) ** 2 - (y / .100) ** 2))
            b.add(vm.ellipsoid(r, r * 1.15, .006, 9, 5), PLAIN, h, at="head", local=m @ tr(x * (1 if s > 0 else 1), y, z) @ rot(x=-math.degrees(y / .11), y=math.degrees(x / .09)), ao=False, color=lambda co: (.96, 1.0, .98))
    # The coiled tongue.
    coil = [(0, -.050, .140), (0, -.098, .168)] + [(0, -.112 + .024 * f * math.cos(a), .150 + .026 * f * math.sin(a)) for a, f in ((math.radians(50 - 55 * i), 1 - .085 * i) for i in range(9))]
    b.add(vm.tube(coil, .010, 6, [lerp(.0125, .005, i / (len(coil) - 1)) for i in range(len(coil))]), INKED, h, at="head", color=lambda co: tuple(LIMB))


def antenna(b, name, s):
    """A feather: a curved stem with two combs of barbs."""
    a = b.bone(name)
    n = 26
    p = along([(0, -.02, -.01), (.055 * s, .16, .085), (.165 * s, .335, .115), (.335 * s, .435, .060)], n)
    b.add(vm.tube(p[::2] + [p[-1]] if n % 2 else p[::2], .012, 6, [lerp(.0145, .005, i / (n // 2)) for i in range(n // 2 + 1)]), INKED, a, at=name, color=lambda co: tuple(STEM))
    pt = Paint()
    for i in range(3, n):
        t = (p[min(i + 1, n)] - p[i - 1]).normalized()
        face = Vector((0, -.35, 1))
        side = face.cross(t).normalized()
        up = t.cross(side).normalized()
        ln = .118 * math.sin(math.pi * min(1.0, (i + 1.5) / (n + 1.5))) ** .62 + .012
        for q in (-1, 1):
            d = (side * q + t * .62).normalized()
            rows = []
            for f, r, c in ((0.0, .0088, STEM), (.55, .0072, STEM * .5 + STEM_HI * .5)):
                o = p[i] + d * ln * f + t * ln * .10 * f * f
                rows.append([pt.vert(o + t * r, c), pt.vert(o + up * r * .8 - t * r * .5, c), pt.vert(o - up * r * .8 - t * r * .5, c)])
            tip = pt.vert(p[i] + d * ln + t * ln * .10, STEM_HI)
            for j in range(3):
                m = (j + 1) % 3
                pt.face(rows[0][j], rows[0][m], rows[1][m], rows[1][j])
                pt.face(rows[1][j], rows[1][m], tip)
    pt.fix()
    pt.add(b, PLAIN, a, name)


def tail(b):
    """The abdomen: six banded rolls, a tuft at the end."""
    tb = b.bone("_tail")
    pt_ = lambda u: Vector((0, .06 - .60 * u, -(.02 + .27 * u ** 1.25)))
    rings, n = [], 6
    for i in range(n):
        for f, g in ((.04, .80), (.30, 1.0), (.70, 1.0), (.96, .80)):
            u = (i + f) / n
            c = pt_(u)
            r = (.150 - .078 * u) * g
            rings.append((c.y, r * 1.05, r, 2.1, 0, c.z))

    def paint(co):
        u = (.06 - co.y) / .60
        f = (u * n) % 1.0
        c = CREAM if f > .32 else GRAY * .55 + MINT * .30
        return tuple(np.array(c) * (.80 + .20 * min(1.0, 3 * min(f, 1 - f))))
    b.add(vm.loft(rings, 14, cap0=.3, cap1=.5), INKED, tb, at="_tail", color=paint)
    pt = Paint()
    c = pt_(.97)
    for i in range(7):
        a = 2 * math.pi * i / 7
        d = Vector((math.cos(a), -.3, math.sin(a)))
        tuft(pt, c + Vector((d.x, 0, d.z)) * .045, d, (d.x * .2, -1, d.z * .2 - .25), .17, .068, curl=.72)
    pt.fix()
    pt.add(b, INKED, tb, "_tail")


def limbs(b, t):
    for name, s in (("leg_l", 1), ("leg_r", -1)):
        thigh, shin = b.leg(name, -.50, -1.02)
        w = vm.split(thigh, shin, -.50, .07)
        limb(b, None, name, [(0, .02, 0), (.030 * s, -.24, .075), (.045 * s, -.50, .100)], [.062, .056, .037], w=w)
        limb(b, None, name, [(.045 * s, -.485, .100), (.042 * s, -.76, .035), (.040 * s, -1.035, -.030)], [.039, .037, .025], w=w)
        b.add(vm.ellipsoid(.046, .050, .048, 10, 7), INKED, w, at=name, local=tr(.045 * s, -.50, .104), color=lambda co: tuple(LIMB_HI))
        claw(b, shin, name, (.040 * s, -1.03, -.028), [((x * .062, -.040, z * .062), (x * .15, -.062, z * .15)) for x, z in ((-.50, .92), (.05, 1.08), (.62, .86), (.0, -.78))], .021, role=INKED)
        # Furred hip: pantaloons of long tufts.
        pt = Paint()
        for i in range(9):
            a = 2 * math.pi * i / 9 + .2
            d = Vector((math.sin(a), 0, math.cos(a)))
            tuft(pt, Vector((.012 * s, -.045, .018)) + d * .062, d, (d.x * .18, -1, d.z * .18 + .10), .215 * (1 + .08 * math.sin(i * 2.4)), .080, SHADE, GRAY * .3 + CREAM * .7, CREAM, curl=.80)
        pt.fix()
        pt.add(b, INKED, thigh, name)
    for name, fore, s in (("arm_l", "_fore_l", 1), ("arm_r", "_fore_r", -1)):
        a, f = b.bone(name), b.bone(fore)
        limb(b, a, name, [(0, .02, 0), (0, -.15, .004), (0, -.30, 0)], [.044, .041, .031])
        b.add(vm.ellipsoid(.038, .038, .038, 10, 7), INKED, a, at=name, local=tr(0, -.30, 0), color=lambda co: tuple(LIMB_HI))
        limb(b, f, fore, [(0, 0, 0), (0, -.14, .004), (0, -.275, 0)], [.031, .033, .022])
        claw(b, f, fore, (0, -.268, 0), [((.036 * x, -.052, .030 * z), (.026 * x, -.130, .055 * z)) for x, z in ((-1.0, .55), (.0, 1.15), (1.0, .55), (.0, -1.0))], .0175)
    for name, s in (("_mid_l", 1), ("_mid_r", -1)):
        m = b.bone(name)
        limb(b, m, name, [(0, .01, 0), (.105 * s, -.080, .055), (.125 * s, -.165, .120)], [.036, .036, .028])
        b.add(vm.ellipsoid(.031, .031, .031, 9, 6), INKED, m, at=name, local=tr(.125 * s, -.167, .121), color=lambda co: tuple(LIMB_HI))
        limb(b, m, name, [(.125 * s, -.167, .121), (.035 * s, -.185, .205), (-.045 * s, -.155, .240)], [.028, .028, .019])
        claw(b, m, name, (-.043 * s, -.156, .239), [((-.030 * s, .022 * y, .018), (-.078 * s, .034 * y - .008, .020)) for y in (-1.0, .2, 1.2)], .0135)


def build(b):
    t = b.bone("torso")
    body(b, t)
    key(b)
    head(b)
    antenna(b, "_ant_l", 1)
    antenna(b, "_ant_r", -1)
    tail(b)
    limbs(b, t)
    for i, s in ((0, 1), (1, -1)):
        wing(b, "_wing_f[%d]" % i, Wing(s, 60, -13, lambda w: 1.40 * (1 - .27 * w ** 1.5) * (.90 + .10 * math.sin(math.pi * min(1.0, w * 1.5 + .12))), (.80, .36), .205, 7))
        wing(b, "_wing_h[%d]" % i, Wing(s, 6, -84, lambda w: 1.02 * (.84 + .20 * math.sin(math.pi * min(1.0, w * 1.08))), (.50, -.44), .150, 6), 23)
