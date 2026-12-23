"""Albedo, Tank (Halcyon): the suit of plate that woke up while it was polished.

Made by Opus 5.6 (Dec 2026): a frame of dark joints and bellows plated in
Halcyon's old solar sails. White faceted plate with gold spars; a sealed great
helm with a keeled face, a gold cross and the glowing cross slit in it, and a
swept sail fin; a keeled breastplate round the inverted mirror triangle. Every
mirror is painted with what it reflects: pale sky, a dark horizon and, on the
tall kite shield, the relay works themselves. The four reflectors behind the
shoulders are sail panels on gold spars, gold foil on the back. More of the
sail, still in the folds it was stowed in, hangs behind the hips and in two
strips down the thighs.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

PLATE = "hull+ink"
PAINT = "rgb:FFFFFF+ink"  # colored per vertex, so every paint shares a surface
SMALL = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal+ink"
SHINE = "rgb:FFFFFF+metal"
MIRROR = "var:_mirror"
VISOR = "var:_visor"

GOLD = "D9A548"
FOIL = ("E2B45C", "B9853A")
SAIL = ("EEF4F8", "B4C6D4")
DARK = "2B3440"
JOINT = "3F4C5C"
STEEL = "93A3B1"
WHITE = "E8EEF4"

BODY = k.Skin([(.735, .150, .112), (.690, .262, .160), (.60, .312, .196), (.49, .318, .206), (.38, .288, .196), (.27, .250, .176),
               (.15, .238, .168), (.02, .246, .172), (-.07, .226, .160)], 2.5)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


class Kit:
    """Adds pieces to one node with one weight rule."""

    def __init__(self, b, at, weights, base=None):
        self.b, self.at, self.w, self.base = b, at, weights, base

    def __call__(self, bm, role, local=None, weights=None, hexa=None, **kw):
        if hexa:
            kw["color"] = flat(hexa)
        if self.base:
            local = self.base @ local if local else self.base
        self.b.add(bm, role, self.w if weights is None else weights, at=self.at, local=local, **kw)

    def plate(self, bm, role, local=None, **kw):
        self(bm, role, local, flat=True, **kw)

    def lit(self, bm, role, local=None, **kw):
        self(bm, role, local, ao=False, **kw)


# ------------------------------------------------------------------ shapes

KEELED = [(0, 1), (.60, .70), (1, .10), (.74, -.72), (0, -1), (-.74, -.72), (-1, .10), (-.60, .70)]


def faceted(rings, poly=KEELED, w=.006, cap=True):
    """Flat-sided plate round the Y axis: rings of (y, rx, rz[, cz]) over an
    outline with a keel in front."""
    bm = bmesh.new()
    loops = []
    for r in rings:
        cz = r[3] if len(r) > 3 else 0.0
        loops.append([bm.verts.new((x * r[1], r[0], z * r[2] + cz)) for x, z in poly])
    n = len(poly)
    for a, c in zip(loops, loops[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], c[j], c[i]))
    if cap:
        bm.faces.new(loops[0])
        bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return k.bevel(bm, w) if w else bm


def facing(bm, d):
    """Turns an open sheet to face direction `d`."""
    bm.normal_update()
    if sum((f.normal * f.calc_area() for f in bm.faces), Vector()).dot(Vector(d)) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def grid(rows, d):
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in row] for row in rows]
    for a, c in zip(vs, vs[1:]):
        for j in range(len(a) - 1):
            bm.faces.new((a[j], c[j], c[j + 1], a[j + 1]))
    return facing(bm, d)


def folds(point, nu, nv, d, zig=.30, deep=.012):
    """A sail still in its stowing folds: zigzag rows of flat facets on the
    surface point(u, t, lift). Returns its two kinds of facet."""
    def at(i, j):
        t = (j + zig * (i % 2) * (0 < j < nv)) / nv
        return point(i / nu, t, deep * (j % 2))
    out = (bmesh.new(), bmesh.new())
    for i in range(nu):
        for j in range(nv):
            bm = out[(i + j) % 2]
            bm.faces.new([bm.verts.new(at(a, c)) for a, c in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))])
    return [facing(bm, d) for bm in out]


SKY = ((0.0, "26364A"), (.16, "3C5876"), (.55, "8FBAD2"), (1.0, "F4FBFF"))
FLOOR = ((0.0, "5F7C95"), (.45, "A9C3D4"), (.85, "EAF4FA"), (1.0, "FFFFFF"))


def ramp(stops, t):
    for (a, c), (e, f) in zip(stops, stops[1:]):
        if t <= e:
            return tuple(k.srgb(c) + (k.srgb(f) - k.srgb(c)) * max(0.0, (t - a) / (e - a)))
    return tuple(k.srgb(stops[-1][1]))


class Pane:
    """A mirror. `bot(x)`, `hor(x)` and `top(x)` are its lower edge, painted
    horizon and upper edge; `surf(x, y, lift)` puts it in space."""

    def __init__(self, bot, hor, top, surf, d=(0, 0, 1)):
        self.bot, self.hor, self.top, self.surf, self.d = bot, hor, top, surf, d

    def add(self, add, xs, lift=0.0, local=None):
        for lo, hi, stops in ((self.bot, self.hor, FLOOR), (self.hor, self.top, SKY)):
            ts = [s for s, _ in stops]
            bm = grid([[self.surf(x, lerp(lo(x), hi(x), t), lift) for t in ts] for x in xs], self.d)
            # Rows sit on the stops, so each row takes its own color.
            table = {}
            for x in xs:
                for t in ts:
                    table[tuple(round(c, 4) for c in self.surf(x, lerp(lo(x), hi(x), t), lift))] = ramp(stops, t)
            add(bm, SHINE, local, ao=False, color=lambda co, m=table: m.get(tuple(round(c, 4) for c in co), (.8, .9, 1.0)))

    def glint(self, add, x0, x1, slope, c0, c1, lift, local=None, n=8, pad=.006):
        """A live streak across the pane, cut to its edges."""
        rows = []
        for i in range(n + 1):
            x = lerp(x0, x1, i / n)
            lo, hi = max(self.bot(x) + pad, slope * x + c0), min(self.top(x) - pad, slope * x + c1)
            if hi > lo + .001:
                rows.append([self.surf(x, lo, lift), self.surf(x, hi, lift)])
        if len(rows) > 1:
            add.lit(grid(rows, self.d), MIRROR, local)


def line(xs, ys):
    return lambda x: float(np.interp(abs(x), xs, ys))


# ------------------------------------------------------------------ head

HELM = [(-.185, .118, .140, .004), (-.120, .146, .176, .002), (-.020, .160, .192), (.080, .160, .190), (.165, .146, .170, -.004), (.225, .104, .118, -.012),
        (.248, .050, .060, -.016)]


def helm_at(y):
    ys = [r[0] for r in HELM]
    return tuple(float(np.interp(y, ys, [(r + (0.0,))[i] for r in HELM])) for i in (1, 2, 3))


def face_at(s, u, y, lift=0.0):
    """On the front facet of side `s`: u 0 at the keel, 1 at the cheek."""
    rx, rz, cz = helm_at(y)
    n = Vector((s * .30 * rz, 0, .60 * rx)).normalized()
    return Vector((s * u * .60 * rx, y, cz + rz * (1 - .30 * u))) + n * lift, n


def cheek_at(s, u, y, lift=0.0):
    """Past the cheek, on the side facet: u 0 at the cheek, 1 at the temple."""
    rx, rz, cz = helm_at(y)
    n = Vector((s * .60 * rz, 0, .40 * rx)).normalized()
    return Vector((s * lerp(.60, 1, u) * rx, y, cz + rz * lerp(.70, .10, u))) + n * lift


def head(b):
    add = Kit(b, "head", b.bone("head"))
    add(vm.lathe([(.108, -.250), (.102, -.225), (.110, -.205), (.102, -.185), (.108, -.165)], 14, cap0=False), PAINT, hexa=DARK)
    add.plate(faceted(HELM, w=.007), PLATE)
    # The cross: a gold strap, a dark recess and the live slit, all bent
    # over the keel of the face.
    for half, y0, y1, lift, role, hexa in ((.030, -.168, .158, .009, METAL, GOLD), (.0165, -.128, .040, .0125, SMALL, "141A22"),
                                           (.0065, -.108, .030, .0155, VISOR, None)):
        rows = []
        for y in (y0, -.020, .080, y1) if y1 > .08 else (y0, y1):
            u = half / (.60 * helm_at(y)[0])
            rows.append([face_at(-1, u, y, lift)[0], Vector((0, y, helm_at(y)[1] + helm_at(y)[2] + lift * 1.15)), face_at(1, u, y, lift)[0]])
        if role == VISOR:
            add.lit(grid(rows, (0, 0, 1)), role)
        else:
            out, _ = k.shell(rows, .014)
            add.plate(out, role, hexa=hexa)
    for wide, tall, lift, role, hexa in ((.62, .045, .009, METAL, GOLD), (.48, .031, .0125, SMALL, "141A22"), (.40, .0175, .0155, VISOR, None)):
        rows = []
        for v in (-1, 1):
            half = [cheek_at(1, wide, .040 + v * tall * .55, lift), face_at(1, 1.0, .036 + v * tall * .85, lift * 1.1)[0]]
            y = .028 + v * tall
            rows.append([Vector((-p.x, p.y, p.z)) for p in half] + [Vector((0, y, helm_at(y)[1] + helm_at(y)[2] + lift * 1.15))] + half[::-1])
        if role == VISOR:
            add.lit(grid(rows, (0, 0, 1)), role)
        else:
            out, _ = k.shell(rows, .014)
            add.plate(out, role, hexa=hexa)
    # Breaths: slots in the sealed cheeks, and rivets on the strap.
    for s in (-1, 1):
        for i in range(4):
            p, n = face_at(s, .50 + .02 * i, -.052 - .026 * i, .001)
            add.plate(k.bar(.046 - .005 * i, .010, .008), SMALL, k.place(p, n), hexa="141A22")
        for u, y in ((.0, .140), (.0, .112)):
            p, n = face_at(s, .14, y, .010)
            add(vm.ellipsoid(.008, .008, .006, 6, 4), SHINE, k.place(p, n), hexa="F3D692")
        # Pivot bosses at the temples.
        add(vm.cylinder(.034, .028, .020, 12, .004), METAL, tr(.148 * s, .040, .014) @ rot(z=-90 * s), hexa=GOLD)
        add(vm.cylinder(.016, .014, .010, 8), SMALL, tr(.166 * s, .040, .014) @ rot(z=-90 * s), hexa=DARK)
    # Rim at the neck.
    rim = [(x * .126, -.178, z * .150 + .004) for x, z in KEELED]
    add.plate(k.sweep(rim, (0, 1, 0), [(-.016, -.012), (.016, -.012), (.012, .010), (-.012, .010)], close=True), METAL, hexa=GOLD)
    # Sail fin: three swept vanes, stepped back over the crown.
    for i, (z, y, ln, h) in enumerate(((.112, .196, .150, .092), (.020, .236, .165, .112), (-.075, .214, .150, .108))):
        o = [(0, 0), (-ln * .52, h), (-ln * 1.08, h * 1.12), (-ln * .80, -.030), (-ln * .30, -.050)]
        vane = tr(0, y, z) @ rot(y=-90)
        add.plate(k.plate(o, .026 - .002 * i, .005), PLATE, vane)
        add.plate(k.sweep([(x, q, 0) for x, q in o[:3]], (0, 0, 1), k.chamfered(.040, .016, .004)), METAL, vane, hexa=GOLD)


# ------------------------------------------------------------------ body

def chest(x, y, lift=0.0):
    """The keeled breastplate."""
    rx, rz = BODY.section(y)
    q, n = BODY.on(x, y, .026 + lift)
    keel = max(0.0, 1.0 - abs(x) / .22)
    return Vector((q.x, y, q.z + .034 * keel * smoothstep(.24, .40, y) * smoothstep(.76, .60, y)))


def body(b, hips, torso):
    waist = vm.split(torso, hips, .13, .20)
    add, top, low = Kit(b, "torso", waist), Kit(b, "torso", torso), Kit(b, "torso", hips)
    add(BODY.mesh(20), PAINT, hexa=JOINT)
    # Bellows at the waist, and a piston each side of them.
    rings = []
    for i in range(4):
        y = .115 + i * .042
        rings += [(y, .240, .168, 2.5), (y + .021, .258, .184, 2.5)]
    add(vm.loft(rings, 22, cap0=None, cap1=None), PAINT, hexa=DARK)
    for s in (-1, 1):
        for deg in (46, 134):
            p, _ = BODY.around(deg * s, .10, .024)
            q, _ = BODY.around(deg * s, .33, .004)
            add(vm.tube([p, p.lerp(q, .55)], .021, 7), METAL, hexa=STEEL)
            add(vm.tube([p.lerp(q, .5), q], .012, 6), SHINE, hexa="F2F7FA")

    # Breastplate: two halves that meet in a keel, gold along the edges.
    for s in (-1, 1):
        cols = []
        for i in range(8):
            u = i / 7
            x = math.sin(math.radians(74 * u))
            hi, lo = .640 + .062 * smoothstep(.1, .8, u) - .03 * smoothstep(.85, 1, u), .278 + .078 * u
            cols.append([tuple(chest(s * x * BODY.section(y)[0], y)) for y in (lerp(hi, lo, j / 7) for j in range(8))])
        out, back = k.shell(cols, .024)
        top(vm.merge(out, back), PLATE)
        top(vm.tube([c[-1] for c in cols], .010, 6), METAL, hexa=GOLD)
        top(vm.tube([c[0] for c in cols], .010, 6), METAL, hexa=GOLD)
    # The inverted mirror triangle, folded over the keel in a gold frame.
    tri = Pane(line((0, .180), (.372, .600)), line((0, .180), (.470, .6075)), line((0, .180), (.622, .622)), lambda x, y, l: tuple(chest(x, y, .008 + l)))
    for xs in ((0, .06, .12, .174), (0, -.06, -.12, -.174)):
        tri.add(top, xs)
    tri.glint(top, -.150, .150, .75, .470, .535, .004, n=12)
    tri.glint(top, -.150, .150, .75, .555, .575, .004, n=12)
    edge = [chest(x, y, .008) for x, y in ((0, .366), (.062, .446), (.124, .526), (.190, .612), (.182, .632), (.09, .634), (0, .634))]
    edge += [Vector((-p.x, p.y, p.z)) for p in edge[1:-1]][::-1]
    top.plate(k.sweep([tuple(p) for p in edge], (0, 0, 1), k.chamfered(.026, .024, .006), close=True), METAL, hexa=GOLD)

    # Backplate with a spine of steel blocks.
    ys = [.690, .62, .53, .44, .36, .30]
    a = [38, 52, 62, 64, 58, 46]
    back, _ = BODY.sheet([180 - x for x in a], [180 + x for x in a], ys, .022, .028, 11)
    top(back, PLATE)
    top(vm.tube([BODY.around(180 + lerp(-46, 46, i / 8), .30, .022)[0] for i in range(9)], .010, 5), METAL, hexa=GOLD)
    for i in range(5):
        p, n = BODY.on(0, .60 - i * .082, .034 - .006 * max(0, i - 3), True)
        add.plate(k.block(.070 - .006 * i, .058, .040, .010), METAL, k.place(p, n), hexa=STEEL)
    for s in (-1, 1):
        p, n = BODY.around(180 - 34 * s, .52, .028)
        top.plate(k.block(.020, .150, .020, .004), SMALL, k.place(p, n) @ rot(z=8 * s), hexa=DARK)
        top.lit(k.block(.010, .130, .026, .002), "team", k.place(p, n) @ rot(z=8 * s), flat=True)

    # Gorget: a faceted collar the helm turns in, open in front.
    ring = []
    for x, z in KEELED:
        back = .5 - .5 * z
        ring.append((x * .185, .706 + .050 * back, z * .165 - .004))
    top.plate(k.sweep(ring, (0, 1, 0), [(-.046, -.040), (-.036, -.044), (.030, .000), (.030, .014), (.018, .018), (-.046, -.010)], close=True), PLATE)
    top.plate(k.sweep([(x * 1.03, y + .028, z * 1.03) for x, y, z in ring], (0, 1, 0), k.chamfered(.014, .024, .004), close=True), METAL, hexa=GOLD)

    # Team belt, its buckle a small sun, and the fauld under it.
    add.lit(vm.band(.085, .128, .286, .216, 2.5, .030, 28), "team")
    for y0, y1 in ((.072, .088), (.125, .141)):
        add(vm.band(y0, y1, .292, .222, 2.5, .030, 28), METAL, hexa=GOLD)
    sun = tr(0, .106, .222) @ rot(x=90)
    add(vm.cylinder(.056, .048, .022, 12, .004), METAL, sun, hexa=GOLD)
    add(vm.cylinder(.034, .032, .030, 10), SHINE, sun, hexa="F4FBFF")
    for i, (y, r, d) in enumerate(((.078, .284, .212), (.010, .300, .226))):
        rings = [(y, r - .012, d - .012, 2.5), (y - .040, r + .004, d + .004, 2.5), (y - .084, r + .024, d + .022, 2.5), (y - .088, r + .008, d + .006, 2.5)]
        low(vm.loft(rings, 28, cap0=None, cap1=None), PLATE)
        low(vm.band(y - .092, y - .078, r + .030, d + .028, 2.5, .018, 28), METAL, hexa=GOLD)
    low(vm.loft([(.02, .246, .174, 2.5), (-.08, .240, .166, 2.5), (-.135, .150, .120, 2.5)], 16, cap0=None, cap1=.2), PAINT, hexa=DARK)

    # Mast step behind the neck: what the reflectors are stayed to.
    top.plate(k.block(.150, .230, .060, .014), PLATE, tr(0, .700, -.200), hexa=None)
    top.plate(k.block(.060, .250, .030, .008), METAL, tr(0, .720, -.232), hexa=GOLD)
    for s in (-1, 1):
        top(vm.tube([(.050 * s, .760, -.225), (.17 * s, .800, -.262), (.30 * s, .770, -.262), (.36 * s, .720, -.215)], .013, 6), METAL, hexa=STEEL)
        top(vm.ellipsoid(.026, .026, .026, 8, 6), METAL, tr(.362 * s, .716, -.212), hexa=GOLD)


def hub(b):
    add = Kit(b, "_panels", b.bone("_panels"), tr(0, -.055, .035) @ rot(x=90))
    add.plate(vm.moved(k.gear(.088, .040, 12, .030, .012), rot(x=90)), METAL, hexa=GOLD)
    add.lit(vm.torus(.052, .010, 18, 5), "team", tr(0, -.016, 0))
    add(vm.ellipsoid(.040, .034, .040, 12, 6), SHINE, tr(0, -.010, 0), hexa="F4FBFF")


# ------------------------------------------------------------------ sails

def sail(b, name, hips, legs):
    """The folded sail behind the hips."""
    swing = b.bone(name)

    def rule(co):
        up = smoothstep(-.05, .06, co[1])
        leg = (1 - up) * smoothstep(-.10, -.45, co[1]) * .45
        left = smoothstep(-.12, .12, co[0])
        return {hips: up, swing: 1 - up - leg, legs[0]: leg * left, legs[1]: leg * (1 - left)}
    add = Kit(b, "hips", rule)

    def at(u, t, off=0.0):
        x = lerp(-1, 1, u)
        end = .52 + .075 * (1 - abs(x))
        return (x * (.200 + .075 * t), .010 - end * t, -(.205 + .100 * t - .055 * x * x * (1 - .3 * t) + off))
    out, back = k.shell([[at(i / 8, j / 6, -.004) for j in range(7)] for i in range(9)], .008)
    add(out, METAL, hexa=GOLD)
    add(back, METAL, hexa=GOLD)
    for bm, c in zip(folds(lambda u, t, d: at(u, t, .003 + d), 8, 7, (0, 0, -1), deep=.020), SAIL):
        add(bm, SHINE, hexa=c)
    hem = [at(0, j / 6, .006) for j in range(7)] + [at(i / 8, 1.0, .006) for i in range(1, 8)] + [at(1, j / 6, .006) for j in reversed(range(7))]
    add(vm.tube(hem, .011, 5), METAL, hexa=GOLD)
    # Team pennant line: a lit batten across the folds.
    add.lit(k.sweep([at(u, .30, .030) for u in (.03, .25, .5, .75, .97)], (0, 1, 0), k.chamfered(.022, .014, .003)), "team", flat=True)
    # Brass eyelets it was laced to its mast by.
    for u in (.10, .37, .63, .90):
        p = Vector(at(u, .93, .020))
        add(vm.torus(.014, .005, 8, 4), SHINE, k.place(p, (0, 0, -1)) @ rot(x=90), hexa="F3D692")


def tab(b, name, leg, hips, s):
    """One half of the front tabard, hanging on its thigh."""
    swing = b.bone(name)
    add = Kit(b, leg, lambda co: (lambda up: {hips: up, swing: 1 - up})(smoothstep(-.34, -.05, co[1])))

    def at(u, t, off=0.0):
        x = lerp(-.160, -.018, u)  # hip side of the thigh: the middle of the body is at -.17
        end = .50 - .09 * u
        return (x * s, -.045 - end * t, .222 + .040 * t - .10 * (x + .09) ** 2 / .09 + off)
    out, back = k.shell([[at(i / 3, j / 5, -.002) for j in range(6)] for i in range(4)], .008)
    add(out, METAL, hexa=GOLD)
    add(back, METAL, hexa=GOLD)
    for bm, c in zip(folds(lambda u, t, d: at(u, t, .003 + d), 3, 7, (0, 0, 1), deep=.013), SAIL):
        add(bm, SHINE, hexa=c)
    hem = [at(0, j / 5, .004) for j in range(6)] + [at(1, j / 5, .004) for j in reversed(range(6))]
    add(vm.tube(hem, .009, 5), METAL, hexa=GOLD)


def reflector(b, i):
    """One of the four sail panels behind the shoulders."""
    name = "_panel_nodes[%d]" % i
    off = i - 1.5
    tall = .47 if abs(off) < 1 else .41
    add = Kit(b, name, b.bone(name), rot(z=-off * 9))
    top, bot = line((0, .075, .125), (tall, tall - .035, tall - .12)), line((0, .085, .125), (.045, .060, .105))
    pane = Pane(bot, lambda x: .045 + tall * .40 - .10 * x, top, lambda x, y, l: (x, y, .020 - .16 * abs(x) + l))
    for xs in ((.006, .045, .085, .122), (-.006, -.045, -.085, -.122)):
        pane.add(add, xs)
    pane.glint(add, -.116, .116, 1.1, .235, .315, .004, n=14)
    pane.glint(add, -.116, .116, 1.1, .345, .368, .004, n=14)
    # Gold foil behind, still creased.
    def rear(u, t, d):
        x = lerp(-.122, .122, u)
        return (x, lerp(bot(x), top(x), t), -.004 - .16 * abs(x) - d)
    for bm, c in zip(folds(rear, 4, 6, (0, 0, -1), deep=.007), FOIL):
        add(bm, SHINE, hexa=c)
    o = [(0, bot(0)), (.085, bot(.085)), (.125, bot(.125)), (.125, top(.125)), (.075, top(.075)), (0, top(0))]
    o += [(-x, y) for x, y in o[1:-1]][::-1]
    add.plate(k.sweep([(x, y, .005 - .16 * abs(x)) for x, y in o], (0, 0, 1), k.chamfered(.044, .026, .007), close=True), PLATE)
    # Mast: a gold spar down the middle, a cross spar and the lit foot.
    add.plate(k.sweep([(0, y, .020) for y in (-.060, .05, tall * .55, tall + .012)], (1, 0, 0), [k.chamfered(w, .030, .005) for w in (.034, .026, .020, .012)]),
              METAL, hexa=GOLD)
    add.plate(k.sweep([(x, .045 + tall * .40 - .10 * abs(x), -.022 - .16 * abs(x)) for x in (-.118, 0, .118)], (0, 1, 0), k.chamfered(.018, .016, .004)), METAL, hexa=STEEL)
    add.plate(k.block(.150, .046, .056, .010), PAINT, tr(0, .012, .004), hexa=DARK)
    add.lit(k.block(.170, .024, .064, .005), "team", tr(0, .012, .004), flat=True)


# ------------------------------------------------------------------ shield

S_TOP, S_BOT = line((0, .21, .325), (.560, .505, .410)), line((0, .20, .325), (-.660, -.430, -.110))


def fold(x):
    return .050 - .22 * abs(x)


def shield(b):
    add = Kit(b, "_shield", b.bone("_shield"))
    horizon = -.050
    pane = Pane(S_BOT, lambda x: max(horizon, S_BOT(x) + .01), S_TOP, lambda x, y, l: (x, y, fold(x) + l))
    for s in (-1, 1):
        pane.add(add, [s * x for x in (.010, .08, .15, .21, .27, .318)])
    # The relay works on the horizon, slightly brighter than they are: a
    # wheel station on his right, the mast and its dishes on his left.
    def art(x, y, lift=.003):
        return (x, horizon + y, fold(x) + lift)

    def stroke(pts, w, hexa="E6F5FC", lift=.004):
        add.lit(k.sweep([art(x, y, lift) for x, y in pts], (0, 0, 1), [(-.001, -w), (.001, -w), (.001, w), (-.001, w)]), SMALL, hexa=hexa)

    for flip, tone in ((1, "E6F5FC"), (-.45, "5B7488")):
        def ink(pts, w, lift=.004):
            stroke([(x, y * flip) for x, y in pts], w * (1 if flip > 0 else .7), tone, lift)
        ink([(-.300, .010), (-.030, .010)], .010)
        ink([(-.165, .015), (-.165, .235)], .006)
        ink([(-.165 + .092 * math.cos(math.radians(a)), .125 + .030 * math.sin(math.radians(a))) for a in range(0, 361, 24)], .007)
        ink([(-.200, .125), (-.130, .125)], .014)
        ink([(-.188, .190), (-.142, .190)], .005)
        ink([(-.265, .015), (-.265, .070)], .014)
        ink([(-.070, .015), (-.070, .060)], .018)
        ink([(.030, .010), (.300, .010)], .010)
        ink([(.105, .015), (.105, .120), (.105, .205)], .010)
        ink([(.060, .150), (.082, .128), (.105, .121), (.128, .128), (.150, .150)], .006)
        ink([(.205, .015), (.205, .092)], .015)
        ink([(.176, .118), (.190, .102), (.205, .097), (.220, .102), (.234, .118)], .005)
        ink([(.262, .015), (.262, .050)], .018)
    for x, y in ((-.185, .125), (-.165, .125), (-.145, .125), (-.265, .045), (-.070, .040), (.205, .060), (.205, .035), (.262, .034), (.105, .070)):
        add.lit(k.bar(.009, .009, .002), SMALL, tr(*art(x, y, .006)) @ rot(y=12.4 * (1 if x > 0 else -1)), hexa="E8A93C")
    # The Pale Sun over them, and two live glints across everything.
    disc = bmesh.new()
    bmesh.ops.create_circle(disc, cap_ends=True, segments=16, radius=.046)
    add.lit(facing(disc, (0, 0, 1)), SHINE, tr(.200, .300, fold(.200) + .003) @ rot(y=12.4), hexa="FFF3CF")
    pane.glint(add, -.312, .312, .95, .110, .235, .008, n=26)
    pane.glint(add, -.312, .312, .95, .280, .312, .008, n=26)
    pane.glint(add, -.312, .312, .95, -.420, -.330, .008, n=26)

    # Frame: a heavy white rim, gold clamps at the corners, a gold keel spar.
    right = [(0, .560), (.21, .505), (.325, .410), (.325, -.110), (.20, -.430), (0, -.660)]
    o = right + [(-x, y) for x, y in right[1:-1]][::-1]
    add.plate(k.sweep([(x, y, fold(x) - .008) for x, y in o], (0, 0, 1), k.chamfered(.076, .050, .014), close=True), PLATE)
    add.plate(k.sweep([(0, y, .062) for y in (.575, .30, -.10, -.45, -.685)], (1, 0, 0), [k.chamfered(w, .034, .008) for w in (.046, .036, .040, .034, .018)]),
              METAL, hexa=GOLD)
    for x, y, a in ((.325, .395, 28), (.325, -.120, -14), (.205, -.420, -38), (.21, .505, 65)):
        for s in (-1, 1):
            add.plate(k.block(.064, .078, .094, .010), METAL, tr(x * s, y, fold(x) - .008) @ rot(y=12.4 * s) @ rot(z=a * s), hexa=GOLD)
            add(vm.ellipsoid(.010, .010, .007, 6, 4), SMALL, tr(x * s, y, fold(x) + .040), hexa=DARK)
    # Boss: a cut mirror in a gold ring.
    boss = tr(0, .060, .070) @ rot(x=90)
    add(vm.lathe([(.066, .0), (.066, .016), (.054, .026), (.046, .014)], 14, cap0=False, cap1=False), METAL, boss, hexa=GOLD)
    add.lit(vm.lathe([(.047, .010), (.030, .030), (.010, .036)], 8), MIRROR, boss, flat=True)
    # Team light over the top edge and along the two lower ones.
    for s in (-1, 1):
        for pts in (((.030, .582), (.20, .537), (.300, .457)), ((.312, -.205), (.232, -.408), (.030, -.655))):
            add.lit(k.sweep([(x * s, y, fold(x) - .006) for x, y in pts], (0, 0, 1), k.chamfered(.050, .022, .005)), "team", flat=True)

    # Back: creased gold foil, two ribs, a padded brace and the grip.
    def rear(u, t, d):
        x = lerp(-.312, .312, u)
        return (x, lerp(S_BOT(x) + .015, S_TOP(x) - .015, t), fold(x) - .018 - d)
    for bm, c in zip(folds(rear, 8, 9, (0, 0, -1), deep=.012), FOIL):
        add(bm, SHINE, hexa=c)
    for y in (.260, -.240):
        w = .300 if y > 0 else .240
        add.plate(k.sweep([(x, y, fold(x) - .046) for x in (-w, 0, w)], (0, 1, 0), k.chamfered(.046, .032, .008)), PLATE)
    add.plate(k.block(.120, .110, .040, .010), PAINT, tr(-.100, .035, -.030), hexa=DARK)
    add(vm.tube([(-.100, -.052, -.030), (-.100, -.060, -.085), (-.100, -.150, -.098), (-.100, -.238, -.085), (-.100, -.245, -.020)], .017, 7), PAINT, hexa=DARK)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.46, -.86)
    add, up, low = Kit(b, name, vm.split(thigh, shin, -.46, .13)), Kit(b, name, thigh), Kit(b, name, shin)
    rings = [(.03, .098, .104, 2.2), (-.10, .104, .110, 2.2), (-.30, .090, .096, 2.2)]
    for i in range(4):
        rings += [(-.37 - i * .045, .080, .084, 2.2), (-.392 - i * .045, .092, .096, 2.2)]
    add(vm.loft(rings + [(-.60, .080, .084, 2.2), (-.84, .070, .076, 2.2)], 14, cap0=.4, cap1=None), PAINT, hexa=JOINT)
    # Cuisse, open behind, and a hip plate over it.
    up.plate(faceted([(-.375, .104, .112, .012), (-.350, .116, .126, .012), (-.20, .130, .138, .010), (-.06, .124, .130, .006)]), PLATE)
    up.plate(faceted([(-.384, .108, .118, .012), (-.360, .122, .132, .012)], w=.004), METAL, hexa=GOLD)
    tasset = [(-.085, .020), (.085, .020), (.105, -.150), (.050, -.245), (-.050, -.245), (-.105, -.150)]
    spot = tr(.158 * side, -.075, .000) @ rot(z=7 * side) @ rot(y=90 * side)
    up.plate(k.shard(k.slate(tasset, .040, .0, shrink=.76), .007), PLATE, spot)
    up.plate(k.shard([(x * .42, -.112 + (y + .112) * .42, z) for x, y, z in k.slate(tasset, .055, .030, shrink=.7)], .004), METAL, spot, hexa=GOLD)
    # Knee: a keeled cop with a fan at the outside.
    kn = Kit(b, name, vm.split(thigh, shin, -.46, .05))
    cop = [(0, .092), (.066, .046), (.070, -.040), (0, -.100), (-.070, -.040), (-.066, .046)]
    kn.plate(k.shard(k.slate(cop, .060, -.010, (0, .0, .086), .62), .006), PLATE, tr(0, -.455, .088))
    kn(vm.cylinder(.046, .036, .024, 12, .004), METAL, tr(.092 * side, -.455, .010) @ rot(z=-90 * side), hexa=GOLD)
    # Greave with a mirror down each side of its keel.
    low.plate(faceted([(-.830, .094, .110, .014), (-.800, .108, .126, .016), (-.640, .122, .140, .014), (-.545, .114, .130, .012), (-.525, .102, .118, .012)]), PLATE)

    def shell(x, y, l):
        rx, rz = float(np.interp(-y, (.545, .640, .800), (.114, .122, .108))), float(np.interp(-y, (.545, .640, .800), (.130, .140, .126)))
        u = abs(x) / (.60 * rx)
        return (x, y, .015 + rz * (1 - .30 * u) + .005 + l)
    glass = Pane(line((0, .055), (-.790, -.745)), line((0, .055), (-.690, -.680)), line((0, .055), (-.555, -.590)), shell)
    for s in (-1, 1):
        glass.add(low, [s * x for x in (.007, .032, .054)])
    glass.glint(low, -.050, .050, .9, -.705, -.665, .003, n=8, pad=.002)
    low.plate(k.sweep([shell(0, y, .004) for y in (-.530, -.640, -.815)], (1, 0, 0), k.chamfered(.018, .018, .004)), METAL, hexa=GOLD)
    low.plate(faceted([(-.846, .098, .114, .014), (-.822, .112, .130, .015)], w=.004), METAL, hexa=GOLD)
    # Sabaton: a dark sole, three lapped lames and a pointed toe.
    low(vm.loft([(-.940, .100, .172, 2.8, 0, .042), (-.915, .106, .178, 2.8, 0, .042)], 16, cap0=0, cap1=0), PAINT, hexa=DARK)
    foot = [(0, 1), (.62, .62), (1, -.10), (.80, -.80), (0, -1), (-.80, -.80), (-1, -.10), (-.62, .62)]
    low.plate(faceted([(-.918, .108, .200, .050), (-.885, .108, .180, .036), (-.835, .086, .110, .012)], foot, .006), PLATE)
    for i, (z, y) in enumerate(((.172, -.872), (.124, -.846))):
        w = .062 + .010 * i
        low.plate(k.sweep([(-w, y - .034, z - .036), (-w * .55, y + .004, z - .006), (0, y + .016, z + .010), (w * .55, y + .004, z - .006), (w, y - .034, z - .036)],
                          (0, .5, 1), k.chamfered(.026, .014, .004)), METAL, hexa=GOLD if i == 0 else STEEL)


def pauldron(up, side):
    """Three lapped lames under a mirror cap, the lowest one lit."""
    for j, (y, r, qs) in enumerate(((.050, .178, (74, 48, 22, -4)), (-.006, .186, (18, -4, -22)), (-.070, .180, (4, -14, -32)))):
        g = []
        for c in range(9):
            a = math.radians(lerp(-104, 104, c / 8))
            g.append([(side * (math.cos(a) * r * .92 * math.cos(math.radians(q)) - .012), y + r * .74 * math.sin(math.radians(q)),
                       math.sin(a) * r * 1.08 * math.cos(math.radians(q))) for q in qs])
        out, back = k.shell(g, .016)
        up(out, PLATE)
        if j == 2:
            up(back, PAINT, hexa=DARK)
        up(vm.tube([c[-1] for c in g], .011, 5), "team" if j == 2 else METAL, hexa=None if j == 2 else GOLD, ao=j != 2)
    # Cap: a cut mirror plate in a gold frame.
    cap = tr(.052 * side, .176, 0) @ rot(z=-30 * side) @ rot(x=-90)
    pane = Pane(line((0, .056), (-.105, -.075)), line((0, .056), (-.040, -.030)), line((0, .056), (.105, .075)), lambda x, y, l: (x, y, .021 - .10 * abs(x) + l))
    for s in (-1, 1):
        pane.add(up, [s * x for x in (0, .030, .056)], local=cap)
    pane.glint(up, -.054, .054, .8, .028, .062, .003, cap, 6)
    o = [(0, -.112), (.062, -.078), (.062, .078), (0, .112), (-.062, .078), (-.062, -.078)]
    up.plate(k.sweep([(x, y, .010 - .10 * abs(x)) for x, y in o], (0, 0, 1), k.chamfered(.030, .020, .005), close=True), SHINE, cap, hexa=GOLD)


def arm(b, name, side):
    upper, fore = b.arm(name, -.25)
    add, up, low = Kit(b, name, vm.split(upper, fore, -.25, .10)), Kit(b, name, upper), Kit(b, name, fore)
    end = -.40 if side > 0 else -.50
    rings = [(.05, .076, .082, 2.1), (-.02, .092, .098, 2.1), (-.12, .078, .082, 2.1)]
    for i in range(3):
        rings += [(-.18 - i * .042, .068, .072, 2.1), (-.20 - i * .042, .080, .084, 2.1)]
    add(vm.loft(rings + [(-.32, .068, .072, 2.1), (end, .060, .064, 2.1)], 12, cap0=.4, cap1=.2), PAINT, hexa=JOINT)
    pauldron(up, side)
    up.plate(faceted([(-.190, .086, .092), (-.170, .094, .100), (-.090, .096, .102)]), PLATE)
    low(vm.cylinder(.040, .030, .022, 10, .004), METAL, tr(.074 * side, -.250, 0) @ rot(z=-90 * side), hexa=GOLD)
    low.plate(k.shard(k.slate([(-.050, -.060), (.050, -.060), (.056, .030), (0, .078), (-.056, .030)], .036, 0, shrink=.6), .005), PLATE,
              tr(0, -.250, -.066) @ rot(y=180))
    if side > 0:  # short, so nothing comes through the shield it carries
        low.plate(faceted([(-.370, .070, .076), (-.355, .078, .084), (-.300, .082, .088), (-.290, .074, .080)]), PLATE)
        low(k.fist(-1, .018), PAINT, tr(0, -.405, -.020) @ rot(x=50) @ vm.scl(1.15, 1.0, 1.1), hexa=DARK)
        return
    # The hammer hand: a flared cuff and a fist as big as the helm.
    low.plate(faceted([(-.475, .124, .130), (-.450, .134, .142), (-.330, .096, .102), (-.310, .084, .090)]), PLATE)
    low.plate(faceted([(-.486, .126, .134), (-.462, .142, .150)], w=.004), METAL, hexa=GOLD)
    low.lit(vm.band(-.522, -.488, .098, .104, 2.6, .020, 16), "core")
    low.plate(k.block(.150, .116, .168, .020, (.92, .92)), PLATE, tr(-.018 * side, -.572, 0))
    for i, z in enumerate((.063, .021, -.021, -.063)):
        # Fingers: two plates each, curled into the palm.
        low.plate(k.block(.062, .054, .038, .008), PAINT, tr(-.044 * side, -.648 + .004 * (i % 3), z) @ rot(z=10 * side), hexa=DARK)
        low.plate(k.block(.070, .040, .040, .008), PLATE, tr(.026 * side, -.652 + .004 * (i % 3), z))
        low(vm.ellipsoid(.017, .019, .017, 8, 5), SHINE, tr(.064 * side, -.632 + .004 * (i % 3), z), hexa=GOLD)
    low(vm.tube([(-.030 * side, -.545, .088), (-.050 * side, -.590, .112), (-.070 * side, -.636, .088)], .025, 7, [.028, .027, .020]), PAINT, hexa=DARK)
    # Back of the hand: a round signal mirror.
    disc = tr(.056 * side, -.566, 0) @ rot(z=-90 * side)
    low(vm.lathe([(.058, 0), (.058, .016), (.046, .026), (.040, .014)], 14, cap0=False, cap1=False), METAL, disc, hexa=GOLD)
    low.lit(vm.lathe([(.041, .012), (.026, .026), (.008, .030)], 8), MIRROR, disc, flat=True)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    legs = (b.leg("leg_l", -.46, -.86)[0], b.leg("leg_r", -.46, -.86)[0])
    body(b, hips, torso)
    hub(b)
    for i in range(4):
        reflector(b, i)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    sail(b, "_sail", hips, legs)
    tab(b, "_tab_l", "leg_l", hips, 1)
    tab(b, "_tab_r", "leg_r", hips, -1)
    shield(b)
    head(b)
