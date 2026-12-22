"""Rime, Tank (Drifters): the cryo-pod survivor.

Made by Opus 5.6 (Dec 2026): someone who thawed only halfway, in the pod's
own frost-teal survival suit, quilted in real diamonds. A sealed hood with a
frosted dark visor, two pale lights for eyes and a beard of icicles under
the breather; pieces of the white pod worn as plates, with hazard-orange
marks; the pod's cooling unit on the back with its torn umbilical still
hanging from it. Ice has grown over the left shoulder, arm and shin. On the
right arm is the lid of the pod: its window is frosted over except for
the print of a hand pressed on it from inside. It has a padded lining, arm
loops and one snapped hinge.
"""

import math

import bmesh
import numpy as np
import vm
from mathutils.kdtree import KDTree
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

PAINT = "rgb:FFFFFF+ink"        # colored per vertex
SMALL = "rgb:FFFFFF"            # the same without an outline
METAL = "rgb:FFFFFF+metal+ink"
GLOW = "var:_crystal_mat"       # flares when Rime casts

TEAL, SEAM = "98C4CD", "527E8C"
SHELL, SHELL_LO = "EDF1F0", "B9C6CC"
SLATE, DARK = "3A4652", "20282F"
HAZ = "F0832F"
STEEL = "A7B2B8"
FROST, ICE, DEEP = "F1FAFE", "8CD6F4", "2C86BC"
GLASS = "16242F"

KNEE, ANKLE, ELBOW = -.46, -.80, -.33

BODY = k.Skin([(.775, .195, .150), (.70, .262, .184), (.60, .288, .200), (.48, .290, .202), (.36, .270, .192), (.24, .252, .180),
               (.12, .250, .176), (.0, .252, .176)], 2.6)


def C(h):
    c = tuple(k.srgb(h))
    return lambda co: c


class Pen:
    """Adds painted pieces to one bone in one node's space."""

    def __init__(self, b, bone, at):
        self.b, self.bone, self.at = b, bone, at

    def __call__(self, bm, paint, local=None, role=PAINT, bone=None, **kw):
        if paint is not None:
            kw["color"] = C(paint) if isinstance(paint, str) else paint
        self.b.add(bm, role, self.bone if bone is None else bone, at=self.at, local=local if local is not None else tr(), **kw)

    def small(self, bm, paint, local=None, **kw):
        self(bm, paint, local, role=SMALL, **kw)

    def metal(self, bm, paint, local=None, **kw):
        self(bm, paint, local, role=METAL, **kw)

    def lit(self, bm, role, local=None, **kw):
        self(bm, None, local, role=role, ao=False, **kw)

    def ice(self, foot, way, length, r, local=None, sides=6, glow=False, low=DEEP, **kw):
        """A crystal growing from `foot` toward `way`."""
        m = (local if local is not None else tr()) @ k.place(Vector(foot), Vector(way))
        if glow:
            self.lit(k.crystal(length, r, sides, 0, .10), GLOW, m, flat=True, **kw)
        else:
            a, c, d = k.srgb(low), k.srgb(ICE), k.srgb(FROST)

            def color(co):
                t = co.z / length
                return tuple(a + (c - a) * smoothstep(0, .40, t) + (d - c) * smoothstep(.45, .95, t))
            # Small ones go without an outline: it would be thicker than they are.
            self(k.crystal(length, r, sides, 0, .12), color, m, role=PAINT if r >= .030 else SMALL, flat=True, **kw)


# ---------------------------------------------------------------- shapes

def quilt(keys, segs, rows, deep=.012, n=2.2, frost=None, top=None, base=TEAL):
    """A padded tube of diamond quilting. `keys`: (y, rx, rz[, cz]) from top
    to bottom. Every diamond is a raised middle between four stitched corners,
    and the seams run along the faces' diagonals. `frost(co)` 0..1 whitens it.
    Returns the shape and its color function."""
    ys = [-q[0] for q in keys]
    full = [tuple(q) + (0.0,) * (4 - len(q)) for q in keys]
    at = lambda y, i: float(np.interp(-y, ys, [q[i] for q in full]))
    bm = bmesh.new()
    grid, tone = [], []
    for j in range(rows + 1):
        y = lerp(keys[0][0], keys[-1][0], j / rows)
        ring = []
        for i, (x, z) in enumerate(vm.superellipse(at(y, 1), at(y, 2), n, segs)):
            up = (i + j) % 2
            d = Vector((x, 0, z)).normalized()
            ring.append(bm.verts.new(Vector((x, y, z + at(y, 3))) + d * (deep if up else -deep * .35)))
            tone.append(1.0 if up else 0.0)
        grid.append(ring)
    for j in range(rows):
        for i in range(segs):
            i2 = (i + 1) % segs
            a, b, c, d = grid[j][i], grid[j][i2], grid[j + 1][i2], grid[j + 1][i]
            # Cut along the seam: the diagonal between two low corners.
            tris = ((a, b, c), (a, c, d)) if (i + j) % 2 == 0 else ((a, b, d), (b, c, d))
            for t in tris:
                bm.faces.new(t)
    for ring, y, bulge in ((grid[0], keys[0][0], top), (grid[-1], keys[-1][0], None)):
        if bulge is not None:
            pole = bm.verts.new((0, y + bulge, at(y, 3)))
            tone.append(1.0)
            for i in range(segs):
                bm.faces.new((ring[i], ring[(i + 1) % segs], pole))
    bm.normal_update()
    f = list(bm.faces)[segs]
    if f.normal.dot(Vector((f.calc_center_median().x, 0, f.calc_center_median().z))) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    tree = KDTree(len(tone))
    for i, v in enumerate(bm.verts):
        tree.insert(v.co, i)
    tree.balance()
    lo, hi, white = k.srgb(SEAM), k.srgb(base), k.srgb(FROST)

    def color(co):
        t = tone[tree.find(co)[1]]
        c = lo + (hi - lo) * t
        if frost:
            c = c + (white - c) * min(1.0, frost(co) * (.55 + .45 * t))
        return tuple(c)
    return bm, color


def hoop(y0, y1, rx, rz, n=2.2, segs=16, cz=0.0, lip=.014):
    """A flat band round something solid: no inside faces."""
    return vm.loft([(y1, rx - lip, rz - lip, n, 0, cz), (y1 - .004, rx, rz, n, 0, cz), (y0 + .004, rx, rz, n, 0, cz), (y0, rx - lip, rz - lip, n, 0, cz)],
                   segs, cap0=None, cap1=None)


def drum(r0, r1, h, segs=12, bevel=.004):
    return vm.lathe([(r0 - bevel, 0), (r0, bevel), (r1, h - bevel), (r1 - bevel, h)], segs)


def lump(seed, r, points=16, w=.006):
    """A chunk of cut ice filling an ellipsoid of radii r."""
    rng = np.random.default_rng(seed)
    d = rng.normal(size=(points, 3))
    d /= np.linalg.norm(d, axis=1)[:, None]
    return k.shard([tuple(p) for p in d * np.array(r) * rng.uniform(.85, 1.0, points)[:, None]], w)


def shell_paint(lo, hi, axis=1):
    """Pod white, shaded cooler toward the bottom."""
    return k.fade(SHELL_LO, SHELL, lo, hi, axis)


# ---------------------------------------------------------------- body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .10, .16)
    p = Pen(b, torso, "torso")
    w = Pen(b, waist, "torso")

    def rimed(co):  # frost spreading from the ice on the left shoulder
        return 1.1 * smoothstep(.36, .06, (co - Vector((.30, .72, .02))).length)
    keys = [(r[0], r[1], r[2]) for r in BODY.rings]
    trunk, paint = quilt(keys, 30, 14, .013, 2.6, rimed, top=.02)
    w(trunk, paint)
    seat, paint = quilt([(.04, .254, .180), (-.05, .246, .176), (-.12, .200, .150), (-.165, .110, .095)], 26, 4, .010, 2.5)
    w(seat, paint, bone=hips)
    w(vm.ellipsoid(.115, .040, .100, 14, 6), SEAM, tr(0, -.155, 0), bone=hips)

    # Chest: two plates cut from the pod on a slate frame, the lit seam between.
    ys = [.675, .61, .54, .47, .405]
    frame, _ = BODY.sheet([-50, -60, -65, -62, -50], [50, 60, 65, 62, 50], [.690, .61, .54, .46, .385], .024, .020, 13)
    p(frame, SLATE)
    for s in (-1, 1):
        plate, _ = BODY.sheet([9 * s] * 5, [43 * s, 53 * s, 58 * s, 55 * s, 42 * s], ys, .044, .022, 7)
        white = shell_paint(.38, .56)

        def paint(co, s=s):
            c = np.array(white(co))
            return tuple(c + (k.srgb(ICE) - c) * .8 * (smoothstep(.26, .08, (co - Vector((.27, .68, .10))).length) if s > 0 else 0))
        p(plate, paint)
        q, n = BODY.on(.112 * s, .640, .050)
        p.small(k.block(.086, .030, .016, .004), HAZ, k.place(q, n), flat=True)
        for x, y in ((.195, .600), (.200, .475), (.060, .425)):
            q, n = BODY.on(x * s, y, .045)
            p.small(vm.ellipsoid(.010, .010, .007, 7, 4), SLATE, k.place(q, n))
    line = [BODY.on(0, y, .038) for y in (.672, .60, .53, .46, .40)]
    p.lit(vm.ribbon([q for q, _ in line], [n for _, n in line], .030, .018), "core")
    # The pod's vital signs, still running, on the right plate.
    q, n = BODY.on(-.125, .535, .050)
    f = k.place(q, n)
    p(k.block(.118, .078, .020, .006), SLATE, f, flat=True)
    p.small(k.block(.100, .060, .016, .003), "0E1A22", f @ tr(0, 0, .004), flat=True)
    beat = [(-.045, -.004), (-.020, -.004), (-.012, .008), (-.003, -.020), (.007, .021), (.015, -.004), (.045, -.004)]
    p.lit(vm.tube([(x, y, .0135) for x, y in beat], .0034, 4), "core", f)
    # Vent slots in the left one, rimed over, with ice breaking out of its edge.
    q, n = BODY.on(.110, .500, .046)
    f = k.place(q, n)
    for i in range(4):
        p.small(k.bar(.076, .010, .008), SLATE, f @ tr(0, .030 - i * .021, 0), flat=True)
    for x, y, way, ln, r in ((.215, .615, (.5, .2, 1), .080, .024), (.180, .655, (.2, .5, 1), .062, .020), (.235, .560, (.9, -.1, .8), .055, .018)):
        q, _ = BODY.on(x, y, .030)
        p.ice(q, way, ln, r)

    # Belt: slate webbing under a band of team light.
    w(hoop(.080, .138, .278, .204, 2.6, 26), SLATE)
    w.lit(hoop(.140, .166, .276, .202, 2.6, 26), "team")
    w(k.block(.110, .084, .030, .010), shell_paint(-.05, .02), tr(0, .108, .208), flat=True)
    w.small(k.block(.062, .040, .026, .005), HAZ, tr(0, .108, .214), flat=True)
    # Heat packs on the right hip front, a quilted pouch on the left.
    skin = k.Skin([(.30, .270, .196), (-.1, .270, .196)], 2.6)
    q, n = skin.around(-40, .095, .026)
    f = k.place(q, n)
    w(k.block(.138, .064, .036, .008), SLATE, f, flat=True)
    for i in range(3):
        g = f @ tr(-.044 + .044 * i, -.055, .014)
        w(drum(.0185, .0185, .118, 9), HAZ, g)
        w.small(drum(.0200, .0200, .022, 9, .002), SHELL, g @ tr(0, .074, 0))
    q, n = skin.around(66, .085, .034)
    f = k.place(q, n)
    w(k.block(.120, .120, .062, .014), TEAL, f, flat=True)
    w(k.block(.128, .046, .072, .010), SLATE, f @ tr(0, .046, 0), flat=True)
    w.small(k.bar(.026, .060, .076), HAZ, f @ tr(0, .030, 0), flat=True)

    # Collar: the pod's neck seal, its team light showing all the way round.
    ring = lambda *q: vm.loft([(y, r, r * .90, 2.0) for r, y in q], 28, cap0=None, cap1=None)
    p(ring((.200, .668), (.250, .674), (.264, .690), (.264, .708)), shell_paint(.62, .69))
    p.lit(ring((.254, .704), (.260, .710), (.260, .732), (.254, .738)), "team")
    p(ring((.264, .734), (.264, .752), (.248, .768), (.214, .770), (.200, .748)), shell_paint(.67, .74))
    for a in (-62, -28, 28, 62, 118, 180, -118):
        x, z = .262 * math.sin(math.radians(a)), .236 * math.cos(math.radians(a))
        p.small(k.block(.040, .026, .012, .003), HAZ, k.place((x, .745, z), (x, 0, z)), flat=True)


def tag(b):
    """The pod's tag: a number and no name."""
    p = Pen(b, b.bone("_tag"), "_tag")
    p.metal(vm.torus(.013, .0035, 9, 4), STEEL, tr(0, -.006, 0) @ rot(x=90))
    p(k.block(.056, .092, .010, .003), SHELL, tr(0, -.066, 0), flat=True)
    p.small(k.bar(.057, .018, .012), HAZ, tr(0, -.034, 0), flat=True)
    for i, x in enumerate((.036, .028, .036)):
        p.small(k.bar(x, .006, .012), SLATE, tr(-.018 + x / 2 - .003, -.062 - i * .014, .0008), flat=True)


def pack(b, torso):
    """The pod's cooling unit: a white cowl, fins, two frosted bottles."""
    p = Pen(b, torso, "torso")
    m = tr(0, .455, -.255)
    p(k.block(.330, .420, .130, .020), SLATE, m, flat=True)
    p(k.block(.236, .250, .080, .020, (.90, .8)), shell_paint(-.14, .06), m @ tr(0, .082, -.060), flat=True)
    p.lit(k.block(.264, .026, .100, .006), "team", m @ tr(0, .216, -.012), flat=True)
    # A round window onto the coolant, and the hazard mark over it.
    f = m @ tr(0, .070, -.098) @ rot(x=-90)
    p(drum(.064, .056, .022, 18), SLATE, f)
    p.lit(vm.ellipsoid(.042, .012, .042, 16, 5), "core", f @ tr(0, .020, 0))
    for s in (-1, 1):
        p.small(k.plate([(0, 0), (.030, 0), (.060, .040), (.030, .040)], .012, .001), HAZ, m @ tr(0, .152, -.096) @ rot(y=180) @ scl(s, 1, 1), flat=True)
    for i in range(6):
        p.small(k.block(.226, .012, .050, .002), STEEL, m @ tr(0, -.066 - i * .022, -.074), flat=True)
    for s in (-1, 1):
        t = m @ tr(.192 * s, -.200, -.012)

        def cold(co):
            c = k.srgb(HAZ if .085 < co.y < .125 else STEEL)
            return tuple(c + (k.srgb(FROST) - c) * smoothstep(.17, .30, co.y))
        p(vm.lathe([(.030, 0), (.054, .024), (.054, .085), (.054, .0851), (.054, .1249), (.054, .125), (.054, .17), (.054, .24), (.054, .310), (.040, .348), (.018, .358)], 12), cold, t)
        p.metal(drum(.020, .020, .040, 8), SLATE, t @ tr(0, .350, 0))
        p.small(vm.tube([(0, .380, 0), (-.030 * s, .420, .010), (-.075 * s, .420, .020)], .012, 6), DARK, t)
        # Straps over the shoulders and round to the chest frame.
        pts, nrm = [], []
        for v, n in (((.150, .400, .225), (0, 0, 1)), ((.165, .60, .222), (0, .1, 1)), ((.172, .705, .175), (0, .7, .7)), ((.172, .755, .060), (0, 1, .2)),
                     ((.170, .745, -.08), (0, 1, -.3)), ((.160, .665, -.200), (0, .5, -1))):
            pts.append((v[0] * s, v[1], v[2])); nrm.append(n)
        if s < 0:
            p(vm.ribbon(pts[2:], nrm[2:], .054, .018), SLATE)
    # Ice has crept over its left corner.
    p(lump(5, (.100, .085, .085), 16), k.fade(DEEP, FROST, -.08, .06, 1), tr(.150, .655, -.260), flat=True)
    for foot, way, ln, r in (((.150, .680, -.290), (.25, .8, -.75), .150, .034), ((.190, .640, -.300), (.7, .15, -.8), .105, .026), ((.095, .690, -.300), (-.25, .7, -.8), .090, .024)):
        p.ice(foot, way, ln, r)


def umbilical(b):
    """The line torn out of the pod, hanging from the cooling unit."""
    p = Pen(b, b.bone("_umbilical"), "_umbilical")
    p.metal(drum(.036, .040, .034, 12), STEEL, tr(0, -.030, 0))
    # A ribbed line with hazard bands, swung out to the side where it tore.
    way = [(0, -.02, 0), (-.006, -.075, -.020), (-.026, -.130, -.034), (-.058, -.175, -.034), (-.094, -.200, -.022)]
    pts, rad = [], []
    for i in range(23):
        t = i / 22 * (len(way) - 1)
        q = min(int(t), len(way) - 2)
        pts.append(tuple(Vector(way[q]).lerp(Vector(way[q + 1]), t - q)))
        rad.append(.0165 if i % 2 else .0125)
    p(vm.tube(pts, .02, 7, rad), SLATE)
    for i in (6, 16):
        d = Vector(pts[i + 1]) - Vector(pts[i - 1])
        p.small(drum(.0205, .0205, .024, 9, .003), HAZ, k.place(pts[i], d) @ rot(x=90) @ tr(0, -.012, 0))
    f = k.place(way[-1], Vector(way[-1]) - Vector(way[-2])) @ rot(x=90)
    p.metal(drum(.019, .027, .028, 10, .003), STEEL, f @ tr(0, -.008, 0))
    for i in range(5):
        a = 2 * math.pi * i / 5
        p.small(vm.tube([(.008 * math.cos(a), .016, .008 * math.sin(a)), (.020 * math.cos(a), .040 + .010 * (i % 2), .020 * math.sin(a))], .0042, 4), "C98A4A", f)
    # A thin coolant line that still reaches round to the pack, iced over.
    p.small(vm.tube([(.016, -.02, 0), (.030, -.066, -.012), (.066, -.082, -.018), (.100, -.056, -.012), (.110, -.004, .002)], .0115, 7), DARK)
    for foot, ln, r in (((.052, -.080, -.016), .062, .0135), ((.078, -.080, -.016), .044, .0115), ((.034, -.068, -.013), .036, .010)):
        p.ice(foot, (0, -1, .05), ln, r, sides=5, low=ICE)


# ---------------------------------------------------------------- head

def _rim(i, n):
    """Yaw and pitch (radians) of the visor's edge, a soft wide square."""
    a = 2 * math.pi * i / n
    c, s = math.cos(a), math.sin(a)
    return math.radians(58) * math.copysign(abs(c) ** .74, c), math.radians(0 + 22 * math.copysign(abs(s) ** .74, s))


def _aim(yaw, pitch):
    return Vector((math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)))


def head(b):
    p = Pen(b, b.bone("head"), "head")
    R = .188
    # The hood: quilted like the suit, closed over a hard shell.
    keys = []
    for a in (78, 64, 50, 36, 22, 8, -8, -24, -40, -54):
        t = math.radians(a)
        keys.append((R * 1.02 * math.sin(t), R * math.cos(t), R * 1.03 * math.cos(t), -.008))
    hood, paint = quilt(keys, 26, 11, .009, 2.1, lambda co: 1.2 * smoothstep(.17, .03, (co - Vector((.090, .165, .02))).length), top=.004)
    p(hood, paint)
    # Visor: dark glass, frost creeping in from the edge.
    n, mid = 32, math.radians(0)

    def glass(yaw, pitch, lift=0.0):
        d = _aim(yaw, pitch)
        return d * (R + .012 + .020 * max(0.0, math.cos(yaw * 1.4) * math.cos((pitch - mid) * 2.6)) + lift)
    bm = bmesh.new()
    rng = np.random.default_rng(4)
    fs, tone = (1, .86, .70, .5, .25), []
    rows = []
    for f in fs:
        rows.append([])
        for i in range(n):
            y, e = _rim(i, n)
            rows[-1].append(bm.verts.new(glass(y * f, mid + (e - mid) * f)))
            corner = .5 * abs(math.sin(2 * math.pi * i / n * 2))
            tone.append({1: 1.0, .86: .50 + corner * .6 + rng.uniform(-.25, .25), .70: max(0, corner * .5 + rng.uniform(-.3, .2))}.get(f, 0.0))
    pole = bm.verts.new(glass(0, mid))
    tone.append(0.0)
    for i in range(n):
        j = (i + 1) % n
        for u, v in zip(rows, rows[1:]):
            bm.faces.new((u[i], u[j], v[j], v[i]))
        bm.faces.new((rows[-1][i], rows[-1][j], pole))
    bm.normal_update()
    if list(bm.faces)[0].normal.dot(Vector((0, 0, 1))) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    tree = KDTree(len(tone))
    for i, v in enumerate(bm.verts):
        tree.insert(v.co, i)
    tree.balance()
    lo, hi = k.srgb(GLASS), k.srgb("CDEBF6")
    p.small(bm, lambda co: tuple(lo + (hi - lo) * min(1.0, tone[tree.find(co)[1]])), ao=False)
    # Eyes: two pale lights, a little tired.
    for s in (-1, 1):
        eye = [glass(math.radians(x) * s, math.radians(y), .002) for x, y in ((9, 2.5), (16, 4), (24, 2), (29, -2))]
        p.lit(vm.tube(eye, .010, 7, [.0085, .0135, .0130, .0060]), "core")
    # A streak of light across the glass.
    for y0, y1 in ((-44, -37), (-34, -32)):
        g = [[glass(math.radians(lerp(y0, y1, u) + e * .5), math.radians(e), .003) for e in (-16, -8, 2, 13)] for u in (0, 1)]
        out, _ = k.shell(g, .002)
        p.small(out, "5D7F92", ao=False)
    # Its frame, cut from the pod, and a shade over it.
    edge = [_aim(*_rim(i, 32)) * (R + .010) for i in range(32)]
    p(k.sweep(edge, (0, 0, 1), k.ring_pts(.024, .020, 6), close=True), shell_paint(-.10, .02))
    g = []
    for i in range(13):
        a = lerp(-64, 64, i / 12)
        g.append([_aim(math.radians(a), math.radians(q)) * r for q, r in ((23 - abs(a) * .10, R + .052), (30 - abs(a) * .06, R + .044), (42, R + .024), (52, R + .012))])
    out, under = k.shell(g, .014)
    p(vm.merge(out, under), SHELL)
    band = [(_aim(math.radians(a), math.radians(33 - abs(a) * .05)) * (R + .046), _aim(math.radians(a), math.radians(50))) for a in range(-56, 57, 14)]
    p.small(vm.ribbon([q for q, _ in band], [m for _, m in band], .026, .010), HAZ)
    # A spine of pod plate over the crown to the nape.
    pts, nrm = [], []
    for a in range(52, 206, 17):
        d = Vector((0, math.sin(math.radians(a)), math.cos(math.radians(a))))
        pts.append(d * (R + .017)); nrm.append(d)
    p(vm.ribbon(pts, nrm, .062, .022), SHELL)
    p.small(vm.ribbon([q + m * .004 for q, m in zip(pts, nrm)], nrm, .018, .008), SLATE)
    # Breather under the glass, with lines back round the jaw.
    f = tr(0, -.112, .200) @ rot(x=12)
    p(k.block(.122, .056, .060, .014), SLATE, f, flat=True)
    for i in range(3):
        p.small(k.bar(.074, .007, .010), "8FB2C0", f @ tr(0, .014 - i * .014, .029), flat=True)
    for s in (-1, 1):
        p(drum(.029, .025, .026, 11), SHELL, f @ tr(.054 * s, 0, .004) @ rot(z=-90 * s))
        p(vm.tube([(.082 * s, -.112, .200), (.140 * s, -.108, .160), (.186 * s, -.085, .085), (.196 * s, -.050, .010)], .017, 7), DARK)
        pod = tr(.180 * s, -.012, -.012) @ rot(z=-90 * s)
        p(drum(.062, .054, .034, 14, .008), SLATE, pod)
        p.small(drum(.040, .036, .012, 12, .003), HAZ, pod @ tr(0, .032, 0))
        p.small(drum(.018, .018, .010, 8, .002), SHELL, pod @ tr(0, .042, 0))
    # The beard: icicles off the breather and its lines, over the collar.
    for x, y, z, ln, r in ((-.120, -.112, .182, .058, .014), (-.078, -.122, .216, .080, .017), (-.040, -.130, .232, .108, .020), (.000, -.130, .236, .138, .023), (.042, -.130, .232, .098, .019),
                           (.082, -.122, .216, .090, .018), (.124, -.112, .180, .064, .015)):
        p.ice((x, y, z), (x * .8, -1, .22), ln, r, sides=5, low="5FB6DE")
    # Ice taking hold of the crown on the left.
    p(lump(8, (.066, .036, .070), 14, .005), k.fade(ICE, FROST, -.03, .03, 1), tr(.096, .142, -.006) @ rot(z=-32), flat=True)
    for foot, way, ln, r in (((.098, .150, .010), (.42, 1, .10), .118, .027), ((.126, .125, -.030), (.95, .8, -.35), .090, .022), ((.070, .168, -.045), (.05, 1, -.55), .080, .021)):
        p.ice(foot, way, ln, r)


# ---------------------------------------------------------------- the ice

def crystals(b):
    """The growth on the left shoulder, on the pivot that swells on a cast."""
    p = Pen(b, b.bone("_crystals"), "_crystals")
    p(lump(3, (.128, .086, .128), 20, .008), k.fade(DEEP, ICE, -.08, .07, 1), tr(.045, -.005, 0), flat=True)
    for foot, way, ln, r in (((.020, .040, -.010), (.30, 1, -.06), .360, .058), ((.080, .030, .040), (.85, .95, .32), .285, .050), ((.060, .020, -.070), (.55, .85, -.75), .255, .046),
                             ((.110, -.010, -.010), (1, .32, -.10), .225, .044), ((.020, .030, .080), (.25, .75, .85), .175, .038), ((.105, -.030, .070), (1, .05, .75), .150, .034),
                             ((.090, -.030, -.085), (.9, .05, -.9), .150, .034)):
        p.ice(foot, way, ln, r)
    # The cold itself: thin bright spears between them.
    for foot, way, ln, r in (((.055, .040, .020), (.62, 1, .14), .345, .036), ((.040, .035, -.045), (.40, 1, -.45), .285, .030), ((.100, .010, .045), (1, .62, .35), .265, .031),
                             ((.045, .035, .070), (.45, .95, .60), .215, .026), ((.100, -.005, -.050), (1, .40, -.50), .220, .026)):
        p.ice(foot, way, ln, r, sides=5, glow=True)


# ---------------------------------------------------------------- limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, KNEE, ANKLE)
    knee = vm.split(thigh, shin, KNEE, .15)
    p = Pen(b, shin, name)
    icy = (lambda co: 1.1 * smoothstep(.20, .04, (co - Vector((.06, -.62, .06))).length)) if side > 0 else None
    keys = [(.07, .092, .102), (.0, .118, .128), (-.12, .122, .132), (-.26, .112, .122), (-.40, .096, .106), (-.47, .092, .102), (-.58, .100, .108), (-.70, .096, .102)]
    pants, paint = quilt(keys, 18, 15, .011, 2.3, icy, top=.03)
    p(pants, paint, bone=knee)
    # Strap round the thigh.
    p(hoop(-.262, -.226, .126, .136, 2.3, 16), SLATE, bone=thigh)
    p.small(k.block(.044, .050, .016, .004), HAZ, tr(.124 * side, -.244, .02) @ rot(y=90 * side), bone=thigh, flat=True)
    # Knee: a pod plate with an orange band, over a slate pad.
    kn = vm.split(thigh, shin, KNEE, .05)
    hexa = [(-.052, .098), (.052, .098), (.086, .030), (.072, -.070), (0, -.118), (-.072, -.070), (-.086, .030)]
    p(k.shard(k.slate([(x * 1.12, y * 1.08) for x, y in hexa], .022, -.030, shrink=.95), .006), SLATE, tr(0, -.462, .104), bone=kn, flat=True)
    p(k.shard(k.slate(hexa, .046, -.004, peak=(0, -.010, .058), shrink=.70), .006), shell_paint(-.11, .03), tr(0, -.462, .110), bone=kn, flat=True)
    p.small(k.block(.112, .024, .022, .004), HAZ, tr(0, -.414, .148) @ rot(x=-16), bone=kn, flat=True)
    # Boots: insulated, with a pod-white toe and heel strap and steel ice teeth.
    k.boot(b, name, shin, -.90, "rgb:3A4652+ink", sole="rgb:20282F+ink", w=1.42, length=1.20, top=.205, shaft=1.12)
    p(vm.sphere_patch(.108, -88, 88, 4, 80, 10, 5, ry=.074, rz=.112, center=(0, -.878, .108)), shell_paint(-.90, -.82))
    p(hoop(-.728, -.676, .116, .122, 2.3, 18), shell_paint(-.75, -.69))
    p.small(hoop(-.712, -.694, .119, .125, 2.3, 18, lip=.006), HAZ)
    p.small(hoop(-.800, -.772, .108, .128, 2.4, 14, cz=.016), DARK)
    p.metal(k.block(.040, .040, .016, .004), STEEL, tr(.108 * side, -.786, .016) @ rot(y=90 * side), flat=True)
    for x in (-.060, 0, .060):
        p.metal(k.shard([(-.014, 0, 0), (.014, 0, 0), (-.014, .026, 0), (.014, .026, 0), (0, 0, .040 - abs(x) * .2)], 0), STEEL, tr(x, -.898, .208 - abs(x) * .45) @ rot(y=x * 420), flat=True)
    if side > 0:
        p(lump(11, (.050, .080, .060), 14, .005), k.fade(DEEP, FROST, -.07, .06, 1), tr(.082, -.620, .040), flat=True)
        for foot, way, ln, r in (((.100, -.590, .040), (1, .75, .30), .125, .028), ((.105, -.640, .010), (1, .10, -.25), .090, .024), ((.085, -.610, .085), (.6, .35, 1), .080, .021)):
            p.ice(foot, way, ln, r)


def sleeve(side, rows, icy=None):
    keys = [(.095, .060, .062), (.060, .098, .102), (.0, .112, .116), (-.08, .108, .112), (-.20, .094, .098), (-.33, .084, .088), (-.42, .086, .090), (-.505, .076, .080)]
    return quilt(keys, 16, rows, .010, 2.1, icy, top=.02)


def glove(p, side, bone=None):
    p(hoop(-.555, -.492, .092, .094, 2.1, 16), shell_paint(-.57, -.51), bone=bone)
    p.small(hoop(-.530, -.515, .095, .097, 2.1, 16, lip=.006), HAZ, bone=bone)
    p(vm.loft([(-.54, .070, .074, 2.1), (-.575, .064, .070, 2.1), (-.60, .050, .060, 2.1)], 12, cap0=None, cap1=0), SLATE, bone=bone)


def left_arm(b):
    """The arm the ice took: a gauntlet of it, spikes swept back, an open hand."""
    upper, fore = b.arm("arm_l", ELBOW)
    elbow = vm.split(upper, fore, ELBOW, .12)
    p = Pen(b, elbow, "arm_l")

    def icy(co):
        return max(1.2 * smoothstep(-.10, .06, co.y), 1.1 * smoothstep(-.22, -.34, co.y) * smoothstep(-.05, .05, co.x))
    bm, paint = sleeve(1, 13, icy)
    p(bm, paint)
    glove(p, 1, fore)
    h = Pen(b, b.bone("hand_l"), "hand_l")
    h(k.open_hand(1, 1.25, 1.30), SLATE, tr(0, .010, 0))
    # Ice plates down the outside, overlapping like scales.
    for i, (y, r, bone) in enumerate(((-.150, (.046, .076, .080), upper), (-.400, (.050, .078, .086), fore), (-.485, (.044, .058, .076), fore))):
        p(lump(20 + i, r, 15, .006), k.fade(DEEP, FROST, -.06, .06, 1), tr(.074, y, .004), bone=bone, flat=True)
    for foot, way, ln, r, bone in (((.095, -.130, .010), (1, .55, .10), .150, .034, upper), ((.085, -.180, -.045), (.9, .30, -.7), .105, .026, upper),
                                   ((.090, -.375, .015), (1, .70, .15), .175, .036, fore), ((.090, -.430, -.050), (.85, .55, -.8), .125, .028, fore),
                                   ((.085, -.440, .060), (.8, .30, .9), .105, .025, fore), ((.090, -.490, .010), (1, .20, .0), .110, .026, fore)):
        p.ice(foot, way, ln, r, bone=bone)
    for foot, way, ln, r, bone in (((.095, -.155, .030), (1, .50, .45), .150, .022, upper), ((.095, -.400, -.015), (1, .65, -.25), .185, .024, fore), ((.090, -.465, .035), (1, .25, .45), .135, .020, fore)):
        p.ice(foot, way, ln, r, sides=5, glow=True, bone=bone)
    # Knuckles frozen over.
    h(lump(31, (.026, .034, .052), 12, .004), k.fade(ICE, FROST, -.03, .03, 1), tr(.030, -.062, .002), flat=True)


def right_arm(b, torso):
    arm = b.bone("arm_r")
    p = Pen(b, arm, "arm_r")
    bm, paint = sleeve(-1, 13)
    p(bm, paint)
    glove(p, -1)
    p.lit(hoop(-.262, -.238, .106, .110, 2.1, 16), "team")
    p(k.fist(-1, .017), SLATE, tr(-.004, -.640, 0) @ scl(1.30, 1.30, 1.30))
    # Pauldron: two shells of pod hull, orange stripe, a lit edge.
    t = Pen(b, torso, "torso")
    m = tr(-.312, .722, 0) @ rot(z=20)
    t(vm.loft([(-.072, .136, .150, 2.2), (-.066, .150, .164, 2.2), (-.010, .146, .160, 2.2), (.03, .120, .134, 2.2)], 20, cap0=None, cap1=None), SLATE, m)
    t.lit(vm.loft([(-.018, .152, .166, 2.2), (-.012, .160, .174, 2.2), (.006, .160, .174, 2.2), (.012, .150, .164, 2.2)], 20, cap0=None, cap1=None), "team", m)
    t(vm.loft([(.008, .150, .164, 2.2), (.014, .166, .180, 2.2), (.034, .164, .178, 2.2), (.076, .138, .150, 2.1), (.108, .088, .096, 2.0), (.120, .040, .044, 2.0)], 20, cap0=None, cap1=0), shell_paint(-.02, .06), m)
    pts, nrm = [], []
    for z, y in ((-.166, .040), (-.140, .078), (-.088, .114), (0, .127), (.088, .114), (.140, .078), (.166, .040)):
        pts.append((-.040, y - .006, z)); nrm.append((-.3, .3 + y * 6, z * 8))
    t.small(vm.ribbon(pts, nrm, .046, .012), HAZ, m)
    for z in (-.10, .0, .10):
        t.small(vm.ellipsoid(.011, .008, .011, 7, 4), SLATE, m @ tr(-.150 + abs(z) * .25, .052, z))


# ---------------------------------------------------------------- the lid

H, W = .425, .315          # half height and half width


def _bowl(y, z, lift=0.0):
    """A point on the lid's outside (it faces -X) and the way out."""
    def x(y, z):
        f = (abs(y / H) ** 2.5 + abs(z / W) ** 2.5) ** (1 / 2.5)
        return -(.018 + .078 * (1 - min(f, 1.0) ** 2.4))
    e = .004
    n = Vector((-1, -(x(y + e, z) - x(y - e, z)) / (2 * e) * -1, -(x(y, z + e) - x(y, z - e)) / (2 * e) * -1)).normalized()
    return Vector((x(y, z), y, z)) + n * lift, n


def _oval(f, i, n):
    a = 2 * math.pi * i / n
    c, s = math.cos(a), math.sin(a)
    return H * f * math.copysign(abs(c) ** .8, c), W * f * math.copysign(abs(s) ** .8, s)


def _disc(points, rings, lift, facing=-1):
    """A sheet over the lid's curve: `points` (y, z) round `mid`, filled in
    by `rings` (shares of the way out, largest first)."""
    bm = bmesh.new()
    my, mz = sum(q[0] for q in points) / len(points), sum(q[1] for q in points) / len(points)
    rows = [[bm.verts.new(_bowl(my + (y - my) * f, mz + (z - mz) * f, lift)[0]) for y, z in points] for f in rings]
    pole = bm.verts.new(_bowl(my, mz, lift)[0])
    n = len(points)
    for i in range(n):
        j = (i + 1) % n
        for u, v in zip(rows, rows[1:]):
            bm.faces.new((u[i], u[j], v[j], v[i]))
        bm.faces.new((rows[-1][i], rows[-1][j], pole))
    bm.normal_update()
    if list(bm.faces)[-1].normal.x * facing < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def lid(b):
    p = Pen(b, b.bone("_lid"), "_lid")
    n = 36
    # Hull outside, padding inside, a gasket round the edge.
    p(_disc([_oval(1, i, n) for i in range(n)], (1, .92, .80, .62, .40, .2), 0), shell_paint(-.40, .05))
    p(_disc([_oval(.97, i, n) for i in range(n)], (1, .8, .55, .3), -.030, 1), "4E7685")
    edge = [_bowl(*_oval(1, i, n))[0] + Vector((.012, 0, 0)) for i in range(n)]
    p(k.sweep(edge, (1, 0, 0), k.ring_pts(.030, .019, 6), close=True), SLATE)
    # Window: a bolted frame and frosted glass.
    cy, wh, ww, m = .105, .215, .175, 26
    win = [(cy + wh * math.copysign(abs(math.cos(a)) ** .85, math.cos(a)), ww * math.copysign(abs(math.sin(a)) ** .85, math.sin(a))) for a in (2 * math.pi * i / m for i in range(m))]
    p(k.sweep([_bowl(y, z, .004)[0] for y, z in win], (-1, 0, 0), k.ring_pts(.020, .021, 6), close=True), SLATE, role=SMALL)

    def rime(co):
        r = math.hypot((co.y - cy) / wh, co.z / ww)
        return tuple(lerp(np.array(k.srgb("9CCDE2")), np.array(k.srgb(FROST)), smoothstep(.35, .95, r + .16 * math.sin(co.y * 70 + co.z * 40))))
    p.small(_disc(win, (1, .8, .6, .4, .2), .006), rime, ao=False)
    # The print of a hand pressed on it from inside, melted clear at the edges.
    def pill(y0, z0, y1, z1, r0, r1):
        a = math.atan2(z1 - z0, y1 - y0)
        out = [(y0 + r0 * math.cos(a + math.radians(q)), z0 + r0 * math.sin(a + math.radians(q))) for q in range(90, 271, 45)]
        return out + [(y1 + r1 * math.cos(a + math.radians(q)), z1 + r1 * math.sin(a + math.radians(q))) for q in range(-90, 91, 45)]
    for grow, up, tone in ((.012, .0080, "5DA6C8"), (0, .0100, "17394D")):
        palm = [(cy - .050 + (.050 + grow) * math.cos(a) * (1.0 if math.cos(a) > 0 else 1.25), (.050 + grow) * math.sin(a)) for a in (2 * math.pi * i / 14 for i in range(14))]
        p.small(_disc(palm, (1, .5), up), tone, ao=False)
        for z, deg, y0, ln, r in ((-.036, -20, -.010, .070, .0135), (-.012, -6, .004, .088, .0145), (.013, 6, .004, .082, .0145), (.037, 19, -.010, .060, .0125), (.046, 62, -.060, .058, .0150)):
            t = math.radians(deg)
            y0 += cy
            p.small(_disc(pill(y0, z, y0 + ln * math.cos(t), z + ln * math.sin(t), r + grow * .8, r * .92 + grow * .8), (1, .5), up), tone, ao=False)
    for i in range(0, m, 3):
        y, z = win[i]
        q, w = _bowl(cy + (y - cy) * 1.0, z, .022)
        p.small(vm.ellipsoid(.009, .009, .006, 6, 4), STEEL, k.place(q, w))
    # Below it: the lit release strip between three hazard chevrons.
    line = [_bowl(y, 0, .012) for y in (-.150, -.20, -.26, -.32, -.365)]
    p(vm.ribbon([q for q, _ in line], [w for _, w in line], .052, .018), SLATE)
    line = [_bowl(y, 0, .018) for y in (-.160, -.21, -.26, -.31, -.355)]
    p.lit(vm.ribbon([q for q, _ in line], [w for _, w in line], .026, .014), "tint")
    for s in (-1, 1):
        for i in range(3):
            y = -.180 - i * .058
            line = [_bowl(y + .040 * t, (.040 + (.120 - i * .022) * t) * s, .008) for t in (0, .5, 1)]
            p.small(vm.ribbon([q for q, _ in line], [w for _, w in line], .030, .012), HAZ)
    # Four clamps round the edge; the hinge side has one whole and one snapped.
    for a, whole in ((38, True), (142, True), (218, False), (322, True)):
        y, z = _oval(.965, a / 10, 36)
        q, w = _bowl(y, z, .010)
        f = tr(*q) @ rot(x=math.degrees(math.atan2(z, y)))
        p.metal(k.block(.060, .060, .078, .008), STEEL, f, flat=True)
        if whole:
            p.small(k.block(.066, .022, .050, .004), HAZ, f @ tr(0, .012, 0), flat=True)
        else:
            p.metal(vm.tube([(.0, .02, 0), (.010, .055, .006), (.0, .085, .024)], .013, 6), SLATE, f)
    # Ice along the lower edge.
    for y, z, way, ln, r in ((-.405, .060, (-.35, -1, .15), .085, .020), (-.410, .010, (-.15, -1, 0), .110, .023), (-.400, -.060, (-.3, -1, -.2), .070, .018), (-.345, .180, (-.4, -.8, .7), .070, .019)):
        p.ice((-.022, y, z), way, ln, r, sides=5, low=ICE)
    # Inside: two arm loops on a rail and the grip.
    p(k.block(.026, .460, .110, .006), SLATE, tr(-.018, -.02, -.120), flat=True)
    for y in (.030, -.100):
        loop = [(.140 + .118 * math.cos(a), y, -.120 + .112 * math.sin(a)) for a in (math.radians(q) for q in range(-150, 151, 30))]
        p(k.sweep(loop, (0, 1, 0), k.chamfered(.040, .014, .004)), HAZ if y > 0 else SLATE)
    p.metal(vm.tube([(-.01, -.335, .010), (.110, -.340, -.030), (.144, -.340, -.060), (.144, -.340, -.180), (.110, -.336, -.205), (.0, -.320, -.160)], .020, 7), STEEL)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    for i in range(3):
        b.keep_part("_breath[%d]" % i)
    body(b, hips, torso)
    pack(b, torso)
    umbilical(b)
    tag(b)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    left_arm(b)
    right_arm(b, torso)
    head(b)
    crystals(b)
    lid(b)
