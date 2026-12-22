"""Oort, Warden (Nivalis, the ice folk): forty years of hauling comets.

Made by Opus 5.6 (Dec 2026): a broad old ice-hauler in a pale parka quilted
in diamonds, long enough to cover her thighs and edged with frozen fur. A
sealed deep-cold helmet: a dark visor frosting over from its rim, cut by one
bright snow-goggle slit, a breather hung with icicles of her own breath, and a
crest of ice that grows out of the frost on top. The fur ruff round her neck
spins, so it is round. Leather harness, horn toggles, a lit belt, ice tongs
and a small brass comet (for the pupil who rides too fast). On her back the
tow ring turns with its spool of line and two frozen chains. The left hand is a
hauler's three-finger mitt; the right is swallowed by a fist of blue ice with
light in its cracks. Fur-topped boots ride on steel runners.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

PAINT = "rgb:FFFFFF+ink"        # colored per vertex
SMALL = "rgb:FFFFFF"            # the same without an outline
METAL = "rgb:FFFFFF+metal+ink"
SHELL = "hull+ink"

PARKA = "DCEAF1"
PARKA_LOW = "A6C1D1"
SLATE = "3E4C5B"
DARK = "232C36"
LEATHER = "5A463A"
HORN = "E3CFA4"
ROPE = "D9BA88"
BRASS = "C99B45"
STEEL = "8D9CA8"
FUR = "FFFFFF"
FUR_DEEP = "B4C8D4"
ICE = "2FA3CB"
ICE_TIP = "F4FDFF"
HIDE = "AEBFCA"

KNEE, ANKLE, ELBOW, FLOOR = -.46, -.80, -.30, -.92

BODY = k.Skin([(.785, .120, .110), (.74, .215, .165), (.66, .285, .200), (.52, .312, .226), (.38, .308, .228), (.24, .298, .220), (.12, .300, .222)], 2.5)
SKIRT = k.Skin([(.20, .302, .224), (.06, .322, .240), (-.10, .346, .268), (-.27, .372, .300)], 2.4)


def C(h):
    c = tuple(k.srgb(h))
    return lambda co: c


class Pen:
    """Adds painted pieces to one bone (or weight rule) in one node's space."""

    def __init__(self, b, bone, at, base=None):
        self.b, self.bone, self.at, self.base = b, bone, at, base

    def __call__(self, bm, paint, local=None, role=PAINT, bone=None, **kw):
        m = local if local is not None else tr()
        if self.base is not None:
            m = self.base @ m
        if paint is not None:
            kw["color"] = C(paint) if isinstance(paint, str) else paint
        self.b.add(bm, role, self.bone if bone is None else bone, at=self.at, local=m, **kw)

    def ice(self, piece, local=None, **kw):
        self(*piece, local, flat=True, ao=False, **kw)

    def small(self, bm, paint, local=None, **kw):
        self(bm, paint, local, role=SMALL, **kw)

    def metal(self, bm, paint, local=None, **kw):
        self(bm, paint, local, role=METAL, **kw)

    def lit(self, bm, role, local=None, **kw):
        self(bm, None, local, role=role, ao=False, **kw)


# ------------------------------------------------------------------ shapes

def facing_out(bm, cx=0.0, cz=0.0):
    """Turns an open tube round the Y axis to face away from it."""
    bm.normal_update()
    if sum((f.normal.x * (c.x - cx) + f.normal.z * (c.z - cz)) * f.calc_area() for f in bm.faces for c in [f.calc_center_median()]) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def tube_y(rings, segs, cap0=None, cap1=None):
    return facing_out(vm.loft(rings, segs, cap0=cap0, cap1=cap1))


def hoop(y0, y1, rx, rz, n=2.0, segs=16, deep=.016):
    """A flat band round something solid."""
    m = min(.006, (y1 - y0) * .3)
    return tube_y([(y1, rx - deep, rz - deep, n), (y1 - m, rx, rz, n), (y0 + m, rx, rz, n), (y0, rx - deep, rz - deep, n)], segs)


def drum(r0, r1, h, segs=12, bevel=0.0):
    if not bevel:
        return vm.lathe([(r0, 0), (r1, h)], segs)
    return vm.lathe([(r0 - bevel, 0), (r0, bevel), (r1, h - bevel), (r1 - bevel, h)], segs)


def even_angles(skin, y, n, a0=0.0, a1=360.0):
    """n + 1 angles between two, evenly spaced along the surface."""
    fine = np.linspace(a0, a1, 361)
    p = np.array([skin.around(a, y)[0] for a in fine])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    return np.interp(np.linspace(0, s[-1], n + 1), s, fine)


def quilt(skin, ys, cols, deep, high, low, span=None, cap=False, seam=.74):
    """Cloth padded in diamonds, four columns and four rows each: the stitches
    run along the mesh's own diagonals. Returns the shape and its paint. `span`
    leaves it open between two angles; `cap` closes the top."""
    closed = span is None
    a0, a1 = span or (0.0, 360.0)
    angles = even_angles(skin, ys[len(ys) // 2], cols, a0, a1)
    if closed:
        angles = angles[:-1]
    bm, tone, rows = bmesh.new(), {}, []
    hi, lo = k.srgb(high), k.srgb(low)
    for j, y in enumerate(ys):
        row = []
        for i, a in enumerate(angles):
            u, w = (i + j) % 4, (i - j) % 4
            puff = 0.0 if u == 0 or w == 0 else (1.0 if u == 2 else .72)
            v = bm.verts.new(skin.around(a, y, deep * (puff - .35))[0])
            row.append(v)
            t = smoothstep(ys[0], ys[-1], y)
            tone[tuple(round(c, 4) for c in v.co)] = tuple(np.clip((hi * (1 - t) + lo * t) * lerp(seam, 1.04, puff ** .7), 0, 1))
        rows.append(row)
    n = len(angles)
    for j in range(len(ys) - 1):
        for i in range(n if closed else n - 1):
            m = (i + 1) % n
            a, c, d, e = rows[j][i], rows[j][m], rows[j + 1][m], rows[j + 1][i]
            if (i - j) % 4 == 0:
                bm.faces.new((a, c, d)), bm.faces.new((a, d, e))
            else:
                bm.faces.new((a, c, e)), bm.faces.new((c, d, e))
    if cap:
        pole = bm.verts.new(sum((v.co for v in rows[0]), Vector()) / n + Vector((0, .02, 0)))
        for i in range(n):
            bm.faces.new((rows[0][i], pole, rows[0][(i + 1) % n]))
    facing_out(bm)
    return bm, lambda co: tone.get(tuple(round(c, 4) for c in co), tuple(hi))


def fur(points, r, closed=True, m=7, wild=.42, seed=1, up=(0, 1, 0), flat=1.0):
    """A frozen fur edge: a fat roll along `points` broken into locks that
    all lie the same way. Returns the shape and its paint."""
    rng = np.random.default_rng(seed)
    pts = np.array(points, float)
    n = len(pts)
    tan = np.roll(pts, -1, 0) - np.roll(pts, 1, 0) if closed else np.gradient(pts, axis=0)
    tan /= np.linalg.norm(tan, axis=1)[:, None]
    bm, tone, loops = bmesh.new(), {}, []
    deep, light = k.srgb(FUR_DEEP), k.srgb(FUR)
    for i in range(n):
        s = np.cross(up, tan[i])
        s /= np.linalg.norm(s)
        u = np.cross(tan[i], s)
        loop = []
        for j in range(m):
            a = 2 * math.pi * j / m
            w = ((i + j * 2) % 3) / 2.0
            f = 1.0 - wild * .5 + wild * w * rng.uniform(.75, 1.15)
            end = .62 if not closed and i in (0, n - 1) else 1.0
            v = bm.verts.new(pts[i] + (s * math.cos(a) + u * math.sin(a) * flat) * r * f * end + tan[i] * (w - .5) * r * .35)
            tone[tuple(round(c, 4) for c in v.co)] = tuple(deep + (light - deep) * (.25 + .75 * w))
            loop.append(v)
        loops.append(loop)
    for a, c in list(zip(loops, loops[1:])) + ([(loops[-1], loops[0])] if closed else []):
        for j in range(m):
            q = (j + 1) % m
            bm.faces.new((a[j], a[q], c[q], c[j]))
    if not closed:
        bm.faces.new(loops[0])
        bm.faces.new(list(reversed(loops[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm, lambda co: tone.get(tuple(round(c, 4) for c in co), tuple(light))


def ring(rx, rz, y, n, sq=2.0, cz=0.0):
    return [(x, y, z) for x, z in vm.superellipse(rx, rz, sq, n, 0, cz)]


def lock(length, w, curl):
    """One stiff lock of fur along +Z, its tip curling down."""
    bm = bmesh.new()
    rows = []
    for t, s in ((0, .8), (.45, 1.0), (.8, .55)):
        y = -curl * length * t * t
        rows.append([bm.verts.new(p) for p in ((-w * s, y - .3 * w, length * t), (0, y + .55 * w * s, length * t), (w * s, y - .3 * w, length * t))])
    tip = bm.verts.new((0, -curl * length, length))
    for a, c in zip(rows, rows[1:]):
        for j in range(3):
            q = (j + 1) % 3
            bm.faces.new((a[j], a[q], c[q], c[j]))
    for j in range(3):
        bm.faces.new((rows[-1][j], rows[-1][(j + 1) % 3], tip))
    bm.faces.new(list(reversed(rows[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def ice(length, r, sides=6, w=.12, lean=0.0):
    """A cut crystal along +Y, deep blue at the root and white at the tip."""
    return vm.moved(k.crystal(length, r, sides, lean, w), rot(x=-90)), k.fade(ICE, ICE_TIP, length * .10, length * .95, 1)


def icicle(length, r, sides=5):
    """Hangs along -Y from the origin."""
    bm = vm.loft([(.012, r * .8, r * .8, 2), (0, r, r, 2), (-length * .45, r * .55, r * .55, 2), (-length, r * .08, r * .08, 2)], sides, cap0=0, cap1=0)
    return bm, k.fade(ICE_TIP, "8FD3E8", -length, 0, 1)


# ------------------------------------------------------------------ head

HC, HR = Vector((0, .026, -.006)), (.196, .200, .204)


def dome(yaw, pitch, lift=0.0):
    a, e = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
    return Vector((d.x * (HR[0] + lift), d.y * (HR[1] + lift), d.z * (HR[2] + lift))) + HC, d


def _rim(i, n, grow=1.0):
    """The visor's opening: a wide soft lens, drawn down a little at the sides."""
    a = 2 * math.pi * i / n
    c, s = math.cos(a), math.sin(a)
    yaw = 62 * grow * math.copysign(abs(c) ** .80, c)
    return yaw, 3 - 5 * (yaw / 62) ** 2 + 21 * grow * math.copysign(abs(s) ** .80, s)


def head(b):
    p = Pen(b, b.bone("head"), "head")
    p(vm.moved(vm.ellipsoid(*HR, 24, 14), tr(*HC)), None, role=SHELL)
    # The visor: dark glass, frost creeping in from the rim.
    n, bm = 28, bmesh.new()
    rows = [[bm.verts.new(dome(*_rim(i, n, g), h)[0]) for i in range(n)] for g, h in ((1, .006), (.86, .013), (.62, .017), (.3, .019))]
    pole = bm.verts.new(dome(0, 3, .020)[0])
    for u, w in zip(rows, rows[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((u[i], u[j], w[j], w[i]))
    for i in range(n):
        bm.faces.new((rows[-1][i], rows[-1][(i + 1) % n], pole))
    bm.normal_update()
    if sum(f.normal.z for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    tone = {}
    for r, frost in zip(rows, (1.0, .55, .12, 0)):
        for i, v in enumerate(r):
            f = min(1.0, frost * (1.25 if i % 4 == 0 else .75 if i % 2 else 1.0))
            tone[tuple(round(c, 4) for c in v.co)] = tuple(k.srgb("16222E") * (1 - f) + k.srgb("CFE9F2") * f)
    p.small(bm, lambda co: tone.get(tuple(round(c, 4) for c in co), tuple(k.srgb("16222E"))), ao=False)
    # One bright slit, like carved snow goggles: narrow in the middle.
    g = [[dome(lerp(-43, 43, i / 14), 4 - 5 * abs(i / 7 - 1) ** 2 + e * (3.0 + 3.4 * abs(i / 7 - 1) ** 1.5 if i not in (0, 14) else 3.6), .026)[0] for e in (-1, 1)] for i in range(15)]
    out, _ = k.shell(g, .008)
    p.lit(out, "var:_visor_mat")
    # Rubber rim with steel bolts, and a peak of frosted shell over it.
    rim = [dome(*_rim(i, 32, 1.02), .006)[0] for i in range(32)]
    p(k.sweep(rim, (0, 0, 1), k.ring_pts(.018, .016, 6), close=True), SLATE)
    for i in (3, 13, 19, 29):
        q, d = dome(*_rim(i, 32, 1.03), .018)
        p.metal(drum(.011, .009, .010, 7), BRASS, k.place(q, d) @ rot(x=90))
    peak = [[dome(yaw, 27 - 5 * (yaw / 62) ** 2 + e * (1 - .35 * (yaw / 62) ** 2), l)[0] for e, l in ((9, .006), (3, .030), (-4, .052))] for yaw in np.linspace(-60, 60, 13)]
    out, under = k.shell(peak, .012)
    p.small(out, k.fade("FFFFFF", PARKA, .10, .16, 1))
    p.small(under, SLATE)
    # Ear pods.
    for s in (-1, 1):
        f = tr(.186 * s, .012, -.012) @ rot(z=-90 * s)
        p(drum(.070, .062, .036, 14, .009), SLATE, f)
        p.metal(drum(.044, .036, .022, 12, .006), STEEL, f @ tr(0, .032, 0))
        p.small(drum(.018, .014, .010, 8), BRASS, f @ tr(0, .052, 0))
    # Breather with frozen breath under it, and its two hoses.
    q, d = dome(0, -27, .020)
    f = k.place(q, d)
    p(k.block(.116, .062, .052, .014, (.82, 1)), SLATE, f, flat=True)
    for i in range(4):
        p.small(k.bar(.012, .036, .010), PARKA, f @ tr(-.033 + .022 * i, .002, .024), flat=True)
    for s in (-1, 1):
        pts = [f @ Vector((.052 * s, -.004, .004)), Vector((.105 * s, -.108, .172)), Vector((.150 * s, -.134, .110)), Vector((.150 * s, -.160, .030))]
        p.small(vm.tube(pts, .019, 6), "6B7C8A")
    for i, (x, l) in enumerate(((-.040, .052), (-.016, .082), (.012, .060), (.038, .074))):
        bm, c = icicle(l, .013)
        p.small(bm, c, tr(x, -.096, .226 - abs(x) * .4), flat=True, ao=False)
    # A ribbed seal closes the neck, for when she throws her head back.
    p.small(tube_y([(-.120, .130, .134, 2), (-.140, .152, .156, 2), (-.160, .134, .138, 2), (-.182, .156, .160, 2), (-.205, .138, .142, 2)], 14), "7C8D9B")
    # Frost over the crown, ragged at its edge, where the crest takes root.
    n, bm = 24, bmesh.new()
    rng = np.random.default_rng(5)
    drip = [rng.uniform(.0, 1.0) if i % 2 else rng.uniform(-.5, .1) for i in range(n)]

    def crown(i, t, lift):
        a = 2 * math.pi * i / n
        e = 90 - t * (40 + 9 * drip[i % n] + 14 * max(0, -math.cos(a)) - 6 * max(0, math.cos(a)))
        return dome(math.degrees(a), e, lift)[0]
    rows = [[bm.verts.new(crown(i, t, l)) for i in range(n)] for t, l in ((1, -.003), (.97, .009), (.7, .015), (.35, .018))]
    pole = bm.verts.new(dome(0, 90, .020)[0])
    for u, w in zip(rows, rows[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((u[i], u[j], w[j], w[i]))
    for i in range(n):
        bm.faces.new((rows[-1][i], rows[-1][(i + 1) % n], pole))
    bm.normal_update()
    if sum(f.normal.y for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    p.small(bm, "FBFEFF")
    # The crest: four crystals on their own pivots, each with two offshoots.
    for i, (l, r, tilt) in enumerate(((.190, .036, 14), (.270, .043, -4), (.240, .040, -24), (.175, .034, -46))):
        name = "_crest[%d]" % i
        c = Pen(b, b.bone(name), name, tr(0, .036 - .012 * i * (i - 1) * .5, 0))
        c.ice(ice(l, r), rot(x=tilt))
        for s in (-1, 1):
            c.ice(ice(l * (.50 if (i + s) % 2 else .62), r * .66, 5, 0), tr(.030 * s, -.012, 0) @ rot(x=tilt * 1.1) @ rot(z=-32 * s))


# ------------------------------------------------------------------ ruff

def collar(b):
    """The frost ruff. It spins, so it stays inside a circle."""
    p = Pen(b, b.bone("_collar"), "_collar", tr(0, -.046, 0))
    p(*fur(ring(.205, .205, 0, 36), .076, m=8, wild=.22, seed=3))
    rng = np.random.default_rng(8)
    for row, (count, r, y, pitch, l, w) in enumerate(((20, .180, .056, 30, .110, .040), (22, .205, .026, 2, .112, .042), (22, .205, -.020, -30, .118, .042))):
        for i in range(count):
            a = 360 * (i + .5 * (row % 2)) / count + rng.uniform(-3, 3)
            s = rng.uniform(.85, 1.12)
            m = rot(y=a) @ tr(0, y, r) @ rot(x=-pitch + rng.uniform(-6, 6)) @ rot(z=rng.uniform(-14, 14))
            p.small(lock(l * s, w, .42), k.fade("BCD0DB", FUR, 0, l * .5), m, ao=False)
    for i in range(10):
        l = (.080, .125)[i % 2]
        m = rot(y=36 * i) @ tr(0, -.060, .236)
        p.small(*icicle(l, .021, 6), m, flat=True, ao=False)


# ------------------------------------------------------------------ body

def horn_toggle(p, y, bone=None):
    """A horn peg through two loops of rope."""
    q, d = BODY.on(0, y, .046)
    f = k.place(q, d)
    p(vm.loft([(-.058, .015, .015, 2), (-.048, .021, .021, 2), (0, .019, .019, 2), (.048, .021, .021, 2), (.058, .015, .015, 2)], 8, cap0=.4, cap1=.4),
      HORN, f @ rot(z=90 + 4))
    for s in (-1, 1):
        p.small(vm.tube([(0, .010, .010), (.040 * s, .015, -.004), (.076 * s, .002, -.013), (.040 * s, -.015, -.004), (0, -.010, .010)], .0065, 5), ROPE, f)
        p.small(k.block(.030, .040, .010, .003), LEATHER, k.place(*BODY.on(.084 * s, y, .024)), flat=True)


def body(b, hips, torso):
    waist = vm.split(torso, hips, .12, .16)
    p = Pen(b, waist, "torso")
    rows = [.745 - .0452 * j for j in range(15)]
    bm, tone = quilt(BODY, rows, 36, .026, PARKA, "C8DBE6", cap=True)
    p(bm, tone, role=PAINT)
    # Trousers under the coat.
    p(tube_y([(.12, .235, .175, 2.4), (.0, .262, .190, 2.4), (-.08, .245, .180, 2.4), (-.14, .17, .14, 2.3)], 18, cap1=.4), SLATE, bone=hips)
    # Storm flap down the front.
    ys = [.700, .62, .54, .46, .38, .30, .25]
    line = [BODY.on(0, y, .022) for y in ys]
    p.small(vm.ribbon([q for q, _ in line], [d for _, d in line], .100, .020), PARKA_LOW)
    for y in (.590, .470, .350):
        horn_toggle(p, y)
    # Harness: over the shoulders to the plate on her back.
    for s in (-1, 1):
        pts, nrm = [], []
        for x, y in ((.196, .20), (.192, .30), (.186, .40), (.180, .50), (.176, .60), (.170, .68)):
            q, d = BODY.on(x * s, y, .030)
            pts.append(q), nrm.append(d)
        for v, d in (((.160, .765, .070), (0, 1, .5)), ((.155, .780, .0), (0, 1, 0)), ((.150, .745, -.10), (0, 1, -.6)), ((.140, .640, -.215), (0, .2, -1))):
            pts.append(Vector((v[0] * s, v[1], v[2]))), nrm.append(Vector(d))
        p(vm.ribbon(pts, nrm, .066, .020), LEATHER)
        lift = [q + d.normalized() * .005 for q, d in zip(pts, nrm)]
        for e in (-.024, .024):
            p.small(vm.ribbon([q + Vector((e, 0, 0)) for q in lift], nrm, .006, .006), ROPE)
        f = k.place(*BODY.on(.182 * s, .455, .036))
        p.metal(k.block(.086, .062, .018, .006), BRASS, f, flat=True)
        p.small(k.bar(.056, .030, .024), DARK, f, flat=True)
        p.metal(k.bar(.012, .050, .030), BRASS, f, flat=True)
    # Heat gauge on the left strap; the needle has seen better days.
    f = k.place(*BODY.on(.186, .335, .034)) @ rot(x=90)
    p.metal(drum(.044, .040, .024, 14, .005), STEEL, f)
    p.lit(drum(.031, .031, .006, 12), "core", f @ tr(0, .021, 0))
    p.small(k.bar(.006, .006, .030), DARK, f @ tr(0, .029, 0) @ rot(y=40) @ tr(0, 0, .008), flat=True)

    # Belt: leather over a band of team light, a brass buckle.
    p(tube_y([(.262, .300, .222, 2.5), (.254, .326, .248, 2.5), (.206, .328, .250, 2.5), (.198, .306, .228, 2.5)], 28), LEATHER)
    p.lit(tube_y([(.202, .306, .228, 2.5), (.194, .324, .246, 2.5), (.160, .326, .248, 2.5), (.152, .306, .228, 2.5)], 28), "team")
    p.metal(k.block(.120, .096, .026, .010), BRASS, tr(0, .222, .252), flat=True)
    p(k.block(.074, .054, .030, .006), DARK, tr(0, .222, .254), flat=True)
    p.metal(k.shard(k.slate([(.026 * math.cos(math.radians(a)), .026 * math.sin(math.radians(a))) for a in range(30, 390, 60)], .012, 0), .003), ICE_TIP, tr(0, .222, .270), flat=True)
    belt = k.Skin([(.30, .322, .244), (-.10, .330, .252)], 2.5)
    for a, w, h in ((41, .100, .110), (-41, .112, .100)):
        q, d = belt.around(a, .176, .026)
        f = k.place(q, d)
        p(k.block(w, h, .056, .012, (1.06, 1.1)), LEATHER, f, bone=vm.pinned(waist, .206), flat=True)
        p(k.block(w * 1.10, h * .46, .066, .010), "6E5747", f @ tr(0, h * .30, .002), bone=vm.pinned(waist, .206), flat=True)
        p.metal(k.bar(.022, .026, .012), BRASS, f @ tr(0, h * .06, .036), bone=vm.pinned(waist, .206), flat=True)


def skirt(b, hips, thighs):
    """The coat's long hem: open in front, carried by both thighs."""
    def rule(co):
        t = .86 * smoothstep(.08, -.24, co[1])
        s = smoothstep(-.13, .13, co[0])
        return {hips: 1 - t, thighs[0]: t * s, thighs[1]: t * (1 - s)}
    p = Pen(b, rule, "torso")
    rows = [.170 - .0452 * j for j in range(10)]
    span = (9.0, 351.0)
    bm, tone = quilt(SKIRT, rows, 36, .024, "C8DBE6", PARKA_LOW, span=span)
    p(bm, tone)
    inner = k.Skin([(y, rx - .016, rz - .016) for y, rx, rz in SKIRT.rings], 2.4)
    bm, _ = quilt(inner, [.10, -.06, -.232], 20, 0, SLATE, SLATE, span=span)
    bmesh.ops.reverse_faces(bm, faces=bm.faces)
    p.small(bm, DARK)
    # Frozen fur along the hem and up both front edges.
    y = rows[-1] - .006
    line = [SKIRT.around(a, y)[0] for a in even_angles(SKIRT, y, 58, 14, 346)]
    p(*fur(line, .040, False, 7, .36, 11))
    for s in (1, -1):
        line = [SKIRT.around(9 * s, lerp(.13, y, i / 13), .004)[0] for i in range(14)]
        p(*fur(line, .026, False, 6, .36, 12 + s, up=(0, 0, 1)))


def tow(b, torso):
    """The plate on her back, and what turns on it: spool, ring, chains."""
    p = Pen(b, torso, "torso")
    plate = [(-.150, .640), (-.170, .600), (-.170, .400), (-.120, .330), (.120, .330), (.170, .400), (.170, .600), (.150, .640)]
    p(k.plate(plate[::-1], .050, .010), SLATE, tr(0, 0, -.238), flat=True)
    for s in (-1, 1):
        p.lit(k.block(.018, .150, .016, .004), "team", tr(.150 * s, .500, -.262), flat=True)
        p.metal(drum(.013, .011, .012, 7), BRASS, tr(.120 * s, .372, -.260) @ rot(x=-90))
    r = Pen(b, b.bone("_ring"), "_ring", tr(0, 0, -.030))
    back = rot(x=-90)
    r(drum(.166, .166, .016, 20, .004), LEATHER, back @ tr(0, -.004, 0), ao=False)
    for i, (q, y) in enumerate(((.136, .026), (.112, .034), (.088, .040))):
        r(vm.torus(q, .0165, 22, 6), (ROPE, "D8BC8C", ROPE)[i], back @ tr(0, y, 0) @ rot(y=20 * i), ao=False)
    r.metal(drum(.074, .062, .064, 14, .008), STEEL, back)
    r.lit(vm.torus(.046, .009, 16, 5), "team", back @ tr(0, .066, 0))
    r.lit(drum(.030, .022, .014, 6), "tint", back @ tr(0, .060, 0))
    # The ring: forged steel, a bright line round its back, ice on its lower half.
    zr = -.090
    pts = [(.268 * math.cos(2 * math.pi * i / 28), .268 * math.sin(2 * math.pi * i / 28), zr) for i in range(28)]
    r.metal(k.sweep(pts, (0, 0, 1), k.chamfered(.046, .052, .012), close=True), "6E7F8D")
    pts = [(.268 * math.cos(2 * math.pi * i / 28), .268 * math.sin(2 * math.pi * i / 28), zr - .022) for i in range(28)]
    r.lit(k.sweep(pts, (0, 0, 1), k.chamfered(.012, .018, .003), close=True), "tint")
    for a in (90, 210, 330):
        t = rot(z=a - 90)
        r.metal(k.block(.044, .150, .022, .006, (.7, 1)), STEEL, t @ tr(0, .185, -.074) @ rot(x=8), flat=True)
        r.metal(k.block(.066, .066, .068, .010), BRASS, t @ tr(0, .268, zr), flat=True)
    for a, l, w in ((232, .085, .024), (247, .120, .030), (262, .150, .034), (278, .125, .031), (293, .095, .026), (307, .070, .022)):
        q = Vector((.262 * math.cos(math.radians(a)), .262 * math.sin(math.radians(a)), zr))
        r.ice(ice(l, w, 5, 0), tr(*q) @ rot(z=(a - 270) * .35 + 180))
    for i, s in enumerate((-1, 1)):
        name = "_chains[%d]" % i
        c = Pen(b, b.bone(name), name, tr(.012 * s, -.020, -.120))
        for j in range(4):
            c(vm.torus(.026, .0095, 10, 5), k.fade("7CC4DB", "E9F8FC", -.03, .03, 2), tr(0, -.058 * j, 0) @ rot(y=90 * (j % 2)) @ rot(x=90) @ scl(.85, 1, 1.42))
        c.ice(ice(.085, .024, 5, 0), tr(0, -.200, 0) @ rot(z=180))


def hangers(b):
    # Ice tongs, points down, at the back of her left hip.
    p = Pen(b, b.bone("_tongs"), "_tongs")
    p(k.block(.050, .060, .020, .005), LEATHER, tr(0, .012, 0), flat=True)
    p.metal(vm.torus(.020, .006, 10, 5), BRASS, tr(0, -.030, 0) @ rot(x=90))
    for s in (-1, 1):
        q = [(.010 * s, -.040), (.044 * s, -.066), (.040 * s, -.104), (0, -.140), (-.060 * s, -.190), (-.084 * s, -.250), (-.062 * s, -.312), (-.018 * s, -.340)]
        p.metal(vm.tube([(x, y, .007 * s) for x, y in q], .011, 6, [.010, .012, .012, .013, .013, .012, .010, .003]), STEEL)
    p.metal(vm.moved(drum(.020, .020, .034, 8, .004), tr(0, -.017, 0)), BRASS, tr(0, -.140, 0) @ rot(x=90))
    # A brass comet on a cord, at the front of her belt.
    p = Pen(b, b.bone("_charm"), "_charm")
    p.small(vm.tube([(0, .020, 0), (.004, -.030, .004), (0, -.070, 0)], .005, 5), ROPE)
    p.metal(vm.ellipsoid(.023, .023, .018, 10, 7), BRASS, tr(0, -.090, 0))
    for a, l in ((-20, .060), (0, .080), (20, .060)):
        p.ice(ice(l, .009, 4, 0), tr(0, -.104, 0) @ rot(z=180 + a))


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, KNEE, ANKLE)
    p = Pen(b, vm.split(thigh, shin, KNEE, .13), name)
    p(tube_y([(.06, .110, .116, 2.3), (-.06, .134, .142, 2.3), (-.20, .128, .136, 2.3), (-.34, .118, .128, 2.3), (-.38, .124, .134, 2.3), (-.44, .110, .120, 2.3),
              (-.48, .118, .126, 2.3), (-.56, .108, .116, 2.3)], 16, cap0=.5), SLATE)
    # Knee guard: a frosted plate with a ridge.
    at_knee = vm.split(thigh, shin, KNEE, .05)
    hexa = [(.076 * math.cos(math.radians(a)), .088 * math.sin(math.radians(a))) for a in range(30, 390, 60)]
    p(k.shard(k.slate(hexa, .036, -.020, (0, 0, .052), .70), .006), k.fade(PARKA_LOW, "F2F8FA", -.06, .06, 1), tr(0, -.455, .112), bone=at_knee, flat=True)
    # Boot on two steel runners.
    s = Pen(b, shin, name)
    k.boot(b, name, shin, FLOOR + .020, PAINT, sole=PAINT, w=1.42, length=1.18, top=.330, shaft=1.12)
    for q in b.pieces[-2:]:
        q["color"] = C(DARK)
    b.pieces[-2]["color"] = k.fade("8DA2B0", HIDE, -.90, -.72, 1)
    s(vm.sphere_patch(.108, -88, 88, 4, 78, 12, 5, ry=.078, rz=.108, center=(0, FLOOR + .044, .108)), SLATE)
    for x in (-.052, .052):
        rail = [(x, FLOOR + .030, .190), (x, FLOOR + .009, .150), (x, FLOOR + .009, -.110), (x, FLOOR + .022, -.136)]
        s.metal(k.sweep(rail, (1, 0, 0), k.chamfered(.018, .018, .004)), STEEL)
    # Rope laced up the shin.
    front = lambda y: .112 + .040 * smoothstep(-.70, -.80, y)
    for i in range(3):
        y = -.655 - .052 * i
        for t in (-1, 1):
            s.small(vm.tube([(-.076 * t, y - .022, front(y - .022) - .034), (-.030 * t, y - .010, front(y - .010) + .004), (.030 * t, y + .010, front(y + .010) + .004), (.076 * t, y + .022, front(y + .022) - .034)], .0075, 5), ROPE)
    s(hoop(-.832, -.800, .110, .132, 2.4, 16), LEATHER, tr(0, 0, .018))
    s.metal(k.block(.042, .044, .016, .004), BRASS, tr(.112 * side, -.816, .020) @ rot(y=90 * side), flat=True)
    s(*fur(ring(.112, .118, -.588, 30, 2.2), .042, m=7, wild=.38, seed=20 + side))


ARM = k.Skin([(.125, .040, .040), (.105, .080, .080), (.06, .112, .114), (-.02, .126, .130), (-.14, .118, .122), (-.26, .108, .112), (-.36, .104, .106), (-.48, .096, .098)], 2.2)


def arm(b, name, hand, side):
    upper, fore = b.arm(name, ELBOW)
    elbow = vm.split(upper, fore, ELBOW, .11)
    p = Pen(b, elbow, name)
    last = 15 if side > 0 else 12
    bm, tone = quilt(ARM, [.118 - .0415 * j for j in range(last)], 20, .020, PARKA, "C8DBE6", cap=True)
    p(bm, tone)
    p.lit(hoop(-.196, -.162, .138, .142, 2.2, 18), "team", bone=upper)
    p(hoop(-.162, -.146, .137, .141, 2.2, 18), LEATHER, bone=upper)
    p(hoop(-.212, -.196, .135, .139, 2.2, 18), LEATHER, bone=upper)
    # Ice settled on the shoulder: a frosted cap and its crystals.
    n, bm = 14, bmesh.new()
    rng = np.random.default_rng(31 if side > 0 else 32)
    rows = []
    for t, lift in ((1, .0), (.96, .018), (.6, .024), (.3, .026)):
        rows.append([])
        for i in range(n):
            a = 2 * math.pi * i / n
            e = math.radians(90 - t * (58 + (12 if i % 2 else -8) * (t > .9)))
            d = Vector((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)))
            rows[-1].append(bm.verts.new((d.x * (.128 + lift), .012 + d.y * (.112 + lift), d.z * (.132 + lift))))
    pole = bm.verts.new((0, .152, 0))
    for u, w in zip(rows, rows[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((u[i], u[j], w[j], w[i]))
    for i in range(n):
        bm.faces.new((rows[-1][i], rows[-1][(i + 1) % n], pole))
    bm.normal_update()
    if sum(f.normal.y for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    p(bm, k.fade("C5E4EE", "FDFFFF", .03, .10, 1), rot(z=-26 * side), bone=upper)
    big = 1.0 if side > 0 else 1.25
    for x, y, z, l, r, tz, tx in ((.050, .100, .0, .170, .040, 34, 0), (.078, .070, .062, .120, .032, 52, 26), (.074, .072, -.064, .130, .033, 48, -28), (.112, .020, .006, .095, .028, 78, 4)):
        p.ice(ice(l * big, r * big, 6, .12 if l > .15 else 0), tr(x * side, y, z) @ rot(x=tx) @ rot(z=-tz * side), bone=upper)
    if side > 0:
        mitt(b, p, fore, hand)
    else:
        gauntlet(b, p, fore)


def mitt(b, p, fore, hand):
    """A hauler's mitt: thumb, first finger, and the rest together."""
    p(*fur(ring(.094, .096, -.500, 27), .040, m=7, wild=.38, seed=41), bone=fore)
    g = Pen(b, b.bone(hand), hand, scl(1.18, 1.18, 1.18))
    g(vm.loft([(.070, .058, .062, 2.2), (.030, .056, .062, 2.3), (-.010, .050, .066, 2.5), (-.050, .046, .068, 2.6), (-.076, .040, .064, 2.6)], 14, cap0=0, cap1=.4), LEATHER)
    g(vm.tube([(-.002, -.060, -.022), (-.010, -.104, -.022), (-.034, -.140, -.020), (-.062, -.150, -.018)], .034, 9, [.034, .037, .034, .022]), LEATHER, scl(1, 1, 1.18))
    g(vm.tube([(-.002, -.058, .040), (-.008, -.106, .044), (-.030, -.140, .044), (-.052, -.150, .042)], .021, 7, [.022, .022, .020, .013]), LEATHER)
    g(vm.tube([(-.012, -.010, .050), (-.026, -.044, .080), (-.044, -.082, .084)], .022, 7, [.025, .023, .014]), LEATHER)
    g(k.shard(k.slate([(.050, -.052), (.056, .020), (.030, .050), (-.030, .050), (-.056, .020), (-.050, -.052)], .018, -.012, (0, 0, .026)), .004),
      k.fade("BFE3EE", "FBFEFF", -.05, .05, 1), tr(.048, -.020, 0) @ rot(y=90), flat=True)
    g.small(hoop(.012, .030, .062, .070, 2.3, 14, .010), ROPE)


def gauntlet(b, p, fore):
    """The fist of ice: blue plates grown over her hand, lit from within."""
    # The sleeve ends in a frozen bracer.
    p(tube_y([(-.335, .098, .100, 2.2), (-.345, .122, .124, 2.2), (-.375, .124, .126, 2.2), (-.390, .104, .106, 2.2), (-.520, .094, .096, 2.2)], 16), LEATHER, bone=fore)
    p.metal(hoop(-.372, -.350, .128, .130, 2.2, 16), BRASS, bone=fore)
    for i in range(7):
        a = 360 * i / 7 + 12
        l = (.150, .115)[i % 2]
        p.ice(ice(l, .036, 5, 0), rot(y=a) @ tr(0, -.505, .088) @ rot(x=9), bone=fore)
    g = Pen(b, b.bone("_gauntlet"), "_gauntlet", scl(1.2, 1.12, 1.2))
    paint = lambda co: tuple(k.srgb("2A97C2") * (1 - (t := smoothstep(-.02, .13, abs(co[0]) * .5 + co[1]))) + k.srgb("D8F3FA") * t)
    # A glowing heart, showing between the plates.
    g.lit(vm.ellipsoid(.088, .098, .098, 12, 8), "var:_gauntlet_mat", tr(0, -.070, 0))
    stone = k.cut_stone(7, 13, (.112, .062, .122), .10, .004)
    yaws, pitches = k.turn(16, 8, 78)
    g(k.sculpt(stone, (0, 0, 0), yaws, pitches), paint, tr(-.004, .012, 0), flat=True)
    # Back of the hand, outward: a broad plate; the palm side has two.
    out = [(.092, -.050), (.100, .030), (.050, .074), (-.050, .074), (-.100, .030), (-.092, -.050), (-.040, -.072), (.040, -.072)]
    face = k.fade("2A97C2", "E4F7FC", -.07, .07, 1)
    g(k.shard(k.slate(out, .032, -.022, (.0, .010, .048), .66), .006), face, tr(-.092, -.070, 0) @ rot(y=-90) @ rot(x=6), flat=True)
    for z in (-.052, .052):
        half = [(.036, -.046), (.040, .034), (.0, .052), (-.040, .034), (-.036, -.046)]
        g(k.shard(k.slate(half, .022, -.020), .005), face, tr(.082, -.064, z) @ rot(y=90), flat=True)
    # Four fingers, two crystals each, curling in; and a thumb.
    for z, l in ((-.076, .092), (-.026, .108), (.026, .112), (.076, .098)):
        f = tr(-.034, -.132, z) @ rot(x=-z * 90) @ rot(z=180 - 10)
        g.ice(ice(l * .92, .035, 6, .10), f)
        g.ice(ice(l * 1.25, .030, 6, 0), f @ tr(0, l * .66, 0) @ rot(z=26))
    f = tr(.030, -.062, .098) @ rot(x=138) @ rot(z=-14)
    g.ice(ice(.090, .034, 6, .10), f)
    g.ice(ice(.105, .028, 6, 0), f @ tr(0, .062, 0) @ rot(x=30))
    # Shards standing off the back of the hand.
    for y, z, l, tx in ((-.020, -.030, .140, -24), (-.010, .034, .165, 14), (-.060, .000, .110, -4)):
        g.ice(ice(l, .030, 5, 0), tr(-.100, y, z) @ rot(x=tx) @ rot(z=58))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    skirt(b, hips, (b.bone("leg_l", "thigh"), b.bone("leg_r", "thigh")))
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    tow(b, torso)
    hangers(b)
    collar(b)
    head(b)
