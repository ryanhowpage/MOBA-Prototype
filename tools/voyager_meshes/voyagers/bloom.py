"""Bloom, Enchanter (Kestrel): the hydroponics botanist, sealed for the vacuum.

Made by Opus 5.6 (Dec 2026): a cream enamel helmet with a dark wraparound
visor, two round brass lenses and a walnut respirator whose twin filters
glow; a terracotta hood over it, veined like a leaf and drawn up to a bud; a
mantle cut in petals with green sepals under it; an open work coat with real
folds over a linen apron and its tool pocket; seed vials, trowel and satchel
at the belt. On the back rides the greenhouse: a staved planter with a team
light, brass ribs over the glass dome (kept), and four different plants, one
of which has climbed out over the left shoulder. A watering can hangs below.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

COAT = "paint2+ink"
LINEN = "hull+ink"
WALNUT = "trim+ink"
WALNUT_IN = "trim"
PAINT = "rgb:FFFFFF"  # painted per vertex with color=
PAINT_INK = "rgb:FFFFFF+ink"
BRASS = "rgb:C99A3F+metal"
BRASS_INK = "rgb:C99A3F+metal+ink"
FILTER = "var:_filter_mat"
SHOOT = "var:_plant_mat"
GLASS_PART = "0/2/17/1"

CREAM, VISOR = "EFE6CF", "16302C"
MOSS, LEAF, LEAF_DARK = "6E8F3E", "7FA646", "47692F"
PINK, PINK_DEEP, PINK_PALE = "F29BBE", "CF5688", "FFD3E2"
GLOVE, SOIL, RED, STEEL, TEAL = "B98A50", "3B2A1E", "D8543A", "AEB6BC", "4F9C8C"

BODY = k.Skin([(.745, .100, .090), (.71, .160, .115), (.65, .218, .145), (.56, .216, .155), (.45, .200, .150), (.34, .190, .142),
               (.24, .198, .148), (.12, .212, .158)], 2.5)
HELM = k.Skin([(-.130, .088, .086), (-.105, .112, .114), (-.065, .130, .136), (-.02, .138, .146), (.035, .139, .146), (.085, .124, .130),
               (.122, .096, .100), (.148, .058, .060)], 2.1)


def loft(rings, segs, cap0=None, cap1=None):
    """vm.loft, always facing out (an open, creased tube can come out inside
    out from Blender's own guess)."""
    bm = vm.loft(rings, segs, cap0=cap0, cap1=cap1)
    bm.normal_update()
    cz = sum(q[5] if len(q) > 5 else 0.0 for q in rings) / len(rings)
    if sum((f.normal.x * c.x + f.normal.z * (c.z - cz)) * f.calc_area() for f in bm.faces for c in [f.calc_center_median()]) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


# ------------------------------------------------------------------ leaves

def leaf(length, width, droop=.3, fold=.25, n=5, full=.85, thick=.004):
    """A leaf from the origin along +Z, its face up (+Y): a midrib with the
    two halves folded up from it, bending down toward the tip."""
    bm = bmesh.new()

    def at(t):
        return -droop * length * t * t, length * t * (1 - .18 * droop * t)
    y, z = at(0)
    base = bm.verts.new((0, y, z))
    rows = []
    for i in range(1, n):
        t = i / n
        w = width * .5 * math.sin(math.pi * t ** full) ** .8
        y, z = at(t)
        rows.append([bm.verts.new(p) for p in ((w, y + fold * w, z), (0, y, z), (-w, y + fold * w, z), (0, y - thick, z))])
    y, z = at(1)
    tip = bm.verts.new((0, y, z))
    for j in range(4):
        m = (j + 1) % 4
        bm.faces.new((base, rows[0][j], rows[0][m]))
        for a, b in zip(rows, rows[1:]):
            bm.faces.new((a[j], b[j], b[m], a[m]))
        bm.faces.new((tip, rows[-1][m], rows[-1][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def leaf_paint(low, high, length):
    return k.fade(low, high, 0, length)


def blossom(b, r, bone, at, local, inner=True):
    """A pink flower facing +Y."""
    outer = [vm.moved(leaf(r, r * .92, -.32, .16, 4, .62), rot(y=72 * i) @ rot(x=-16)) for i in range(5)]
    if inner:
        outer += [vm.moved(leaf(r * .62, r * .55, -.30, .25, 3, .62), rot(y=72 * i + 36) @ tr(0, .004, 0) @ rot(x=-46)) for i in range(5)]
    a, c, d = k.srgb(PINK_DEEP), k.srgb(PINK), k.srgb(PINK_PALE)

    def color(co):
        t = math.hypot(co.x, co.z) / r
        return tuple(k.mix(k.mix(a[None], c[None], np.array([smoothstep(.1, .45, t)])), d[None], np.array([smoothstep(.6, 1.0, t)]))[0])
    b.add(vm.merge(*outer), PAINT, bone, at=at, local=local, color=color, ao=False)
    b.add(vm.ellipsoid(r * .20, r * .17, r * .20, 7, 4), "tint", bone, at=at, local=local @ tr(0, r * .12, 0), ao=False)


# ------------------------------------------------------------------ helmet

def helmet(b):
    h = b.bone("head")
    m = tr(0, 0, .010)
    b.add(HELM.mesh(16, cap0=0, cap1=.42), PAINT_INK, h, at="head", local=m, color=flat(CREAM), ao=False)
    # The neck seal.
    b.add(loft([(-.158, .098, .098, 2), (-.146, .116, .118, 2), (-.128, .118, .120, 2), (-.116, .108, .110, 2)], 18, cap0=0, cap1=None), BRASS_INK, h, at="head", local=m)
    b.add(loft([(-.26, .078, .076, 2), (-.15, .084, .082, 2)], 10, cap0=None, cap1=None), WALNUT_IN, h, at="head", local=m)
    # The dark wraparound visor in a walnut frame.
    ys = [.078, .055, .025, -.005, -.030]
    out, _ = HELM.sheet([-56, -66, -70, -66, -54], [56, 66, 70, 66, 54], ys, .008, .012, 13)
    b.add(out, PAINT, h, at="head", local=m, color=flat(VISOR), ao=False)
    top = [HELM.around(lerp(-56, 56, i / 12), .081, .010)[0] for i in range(13)]
    low = [HELM.around(lerp(54, -54, i / 12), -.033, .010)[0] for i in range(13)]
    side = [HELM.around(a, y, .010)[0] for a, y in ((67, .055), (71, .025), (67, -.005))]
    other = [Vector((-p.x, p.y, p.z)) for p in reversed(side)]
    ring = top + side + low + other
    b.add(k.sweep(ring, (0, 1, 0), k.ring_pts(.010, .009, 5), close=True), WALNUT_IN, h, at="head", local=m)
    # Two round lenses over it, brass bezels, a glint on each.
    for s in (-1, 1):
        p, n = HELM.around(27 * s, .026, .004)
        f = m @ k.place(p, n)
        b.add(vm.lathe([(.036, 0), (.053, 0), (.055, .012), (.050, .022), (.041, .024), (.037, .014)], 16, False, False), BRASS, h, at="head", local=f @ rot(x=90))
        b.add(vm.ellipsoid(.040, .040, .020, 14, 6), PAINT, h, at="head", local=f @ tr(0, 0, .004), ao=False,
              color=k.fade("86C9AE", "D9F4DF", -.030, .025, 1))
        b.add(vm.ellipsoid(.010, .007, .004, 8, 4), PAINT, h, at="head", local=f @ tr(-.012, .016, .021) @ rot(z=35), color=flat("FFFFFF"), ao=False)
    # Respirator: walnut muzzle, two filter cans cut like flowers.
    b.add(loft([(-.140, .040, .030, 2.5, 0, .130), (-.122, .064, .050, 2.6, 0, .138), (-.075, .074, .058, 2.6, 0, .146), (-.038, .056, .044, 2.4, 0, .146),
                   (-.016, .030, .026, 2.2, 0, .144)], 16, cap0=.3, cap1=.4), WALNUT, h, at="head")
    b.add(vm.lathe([(.0, 0), (.020, 0), (.020, .008), (.012, .014), (0, .014)], 10), BRASS, h, at="head", local=tr(0, -.075, .200) @ rot(x=90))
    for s in (-1, 1):
        c = tr(.066 * s, -.092, .150) @ rot(y=34 * s) @ rot(x=98)
        b.add(vm.lathe([(.046, 0), (.050, .012), (.050, .046), (.045, .054)], 14), WALNUT_IN, h, at="head", local=c)
        b.add(vm.torus(.044, .0075, 16, 4), BRASS, h, at="head", local=c @ tr(0, .055, 0))
        b.add(vm.cylinder(.040, .040, .010, 14), FILTER, h, at="head", local=c @ tr(0, .048, 0), ao=False)
        for a in (0, 60, 120):
            b.add(k.bar(.080, .006, .0060), WALNUT_IN, h, at="head", local=c @ tr(0, .059, 0) @ rot(y=a), flat=True)
        b.add(vm.ellipsoid(.012, .007, .012, 8, 4), BRASS, h, at="head", local=c @ tr(0, .061, 0))


# ------------------------------------------------------------------ hood

# (height, depth, half width, half depth, tilt back): cross sections, neck to tip.
HOOD = [(-.205, .000, .200, .172, 0), (-.150, .004, .170, .156, 0), (-.090, .010, .166, .160, 0), (-.030, .014, .174, .172, 0), (.030, .014, .176, .178, 0),
        (.090, .008, .164, .172, 2), (.140, -.004, .142, .152, 5), (.190, -.022, .112, .122, 9), (.240, -.046, .079, .088, 15), (.290, -.076, .050, .056, 24),
        (.335, -.112, .029, .032, 36), (.366, -.158, .015, .016, 56), (.376, -.205, .003, .003, 78)]
OPENING = [74, 74, 74, 71, 62, 46, 20, 0, 0, 0, 0, 0, 0]


def hood_point(yaw, j, off=0.0):
    """A point on the hood at yaw (degrees, 0 front) on section j (may be a
    fraction), `off` meters out."""
    i = min(int(j), len(HOOD) - 2)
    y, z, rx, rz, tilt = (lerp(HOOD[i][q], HOOD[i + 1][q], j - i) for q in range(5))
    a = math.radians(yaw)
    # Soft folds down the sides and back, fading up into the point.
    amp = .0065 * (1 - smoothstep(5, 9, j)) * smoothstep(50, 95, min(yaw, 360 - yaw))
    r = 1 + (amp * math.cos(a * 9) + off) / max(rx, .02)
    p = rot(x=-tilt) @ Vector((math.sin(a) * rx * r, 0, math.cos(a) * rz * r))
    return p + Vector((0, y, z))


def hood(b):
    h, tip = b.bone("head"), b.bone("_hood")

    def rule(co):
        t = smoothstep(.17, .33, co[1])
        return {h: 1 - t, tip: t}
    cols, rows = 24, len(HOOD)

    def skin(off, step=1):
        js = sorted(set(list(range(0, rows, step)) + [rows - 1]))
        return [[hood_point(lerp(OPENING[j], 360 - OPENING[j], i / cols), j, off) for j in js] for i in range(cols + 1)]
    grids = [skin(0.0), skin(-.013)]
    for off, role, color in ((0, COAT, lambda co: (lambda v: (v, v, v))(lerp(.90, 1.0, smoothstep(-.1, .3, co.y)))), (1, PAINT, flat("6B3A26"))):
        g, other = grids[off], grids[1 - off]
        bm = bmesh.new()
        v = [[bm.verts.new(p) for p in c] for c in g]
        for i in range(cols):
            for j in range(rows - 1):
                f = (v[i][j], v[i + 1][j], v[i + 1][j + 1], v[i][j + 1])
                bm.faces.new(tuple(reversed(f)) if off else f)
        if not off:
            # Its thickness, round the opening and along the bottom.
            o = [[bm.verts.new(p) for p in c] for c in (other[0], other[-1])]
            for j in range(rows - 1):
                if OPENING[j] + OPENING[j + 1] > 0:
                    bm.faces.new((v[0][j], v[0][j + 1], o[0][j + 1], o[0][j]))
                    bm.faces.new((v[cols][j + 1], v[cols][j], o[1][j], o[1][j + 1]))
            bmesh.ops.delete(bm, geom=[q for c in o for q in c if not q.link_faces], context='VERTS')
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0008)
        bm.normal_update()
        away = sum(f.normal.dot(f.calc_center_median() - Vector((0, .05, 0))) * f.calc_area() for f in bm.faces)
        if (away < 0) != bool(off):
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        b.add(bm, role, rule, at="head", color=color)
    # The edge of the opening: a rolled walnut hem.
    hem = [hood_point(OPENING[j], j, .002) for j in range(7)] + [hood_point(0, 6.55, .002)] + [hood_point(-OPENING[j], j, .002) for j in range(6, -1, -1)]
    b.add(vm.tube(hem, .011, 6), WALNUT_IN, rule, at="head")
    # Leaf veins: a midrib from the brow over the top, side veins off it.
    vein = flat("DE9468")
    b.add(vm.tube([hood_point(0, j, .001) for j in (7, 8, 9, 10, 11)], .007, 5, [.009, .008, .007, .006, .004]), PAINT, rule, at="head", color=vein)
    b.add(vm.tube([hood_point(180, j, .001) for j in (11, 10, 9, 8, 7, 6, 5, 4)], .007, 5, [.003, .005, .006, .007, .007, .007, .007, .006]), PAINT, rule, at="head", color=vein)
    for s in (-1, 1):
        for j0, j1, y0, y1 in ((9.6, 8.0, 4, 88), (8.6, 6.6, 4, 84), (7.5, 5.2, 4, 78)):
            pts = [hood_point(s * lerp(y0, y1, t ** .8), lerp(j0, j1, t), .001) for t in (0, .25, .5, .75, 1)]
            b.add(vm.tube(pts, .005, 4, [.006, .0055, .005, .004, .002]), PAINT, rule, at="head", color=vein)
    # The bud at the tip.
    m = tr(0, .374, -.196) @ rot(x=-68)
    for i in range(3):
        b.add(leaf(.060, .040, .25, .3, 4), PAINT, tip, at="head", local=m @ rot(y=120 * i) @ rot(x=48), color=leaf_paint(LEAF_DARK, LEAF, .06))
    b.add(loft([(-.012, .012, .012, 2), (.012, .022, .022, 2), (.036, .015, .015, 2), (.052, .004, .004, 2)], 10, cap0=.3, cap1=.3), PAINT, tip, at="head", local=m,
          color=k.fade(PINK_DEEP, PINK, 0, .05, 1))


# ------------------------------------------------------------------ coat

def cloth_rule(b, hips, torso, thighs):
    """The skirt: torso above the belt, hips below it, the legs pushing from
    inside and each back half on its own swinging tail."""
    tail_l, tail_r = b.bone("_coat_l"), b.bone("_coat_r")

    def rule(co):
        up = smoothstep(.10, .26, co[1])
        a = abs(math.atan2(co[0], co[2]))
        back = smoothstep(1.2, 2.2, a) * smoothstep(.18, .0, co[1])
        leg = smoothstep(.10, -.32, co[1]) * .74 * (1 - back)
        left = smoothstep(-.20, .20, co[0])
        low, tl = 1 - up, 1.0 if co[0] > 0 else 0.0
        out = {torso: up, hips: low * (1 - leg) * (1 - back), thighs[0]: low * leg * left, thighs[1]: low * leg * (1 - left),
               tail_l: low * back * tl, tail_r: low * back * (1 - tl)}
        return {q: w for q, w in out.items() if w > 0}
    return rule


def skirt(phi, t, off=0.0):
    """The coat's surface below the belt: angle round the body, 0..1 down."""
    fold = math.cos(phi * 8) * .020 * t ** 1.2 * smoothstep(.3, .8, abs(phi))
    q = t ** .85
    rx, rz = lerp(.200, .318, q) + fold + off, lerp(.150, .262, q) + fold + off
    return Vector((math.sin(phi) * rx, lerp(.285, -.405, t), math.cos(phi) * rz))


def coat(b, hips, torso, rule):
    waist = vm.split(torso, hips, .18, .16)
    b.add(BODY.mesh(20, cap0=.2), COAT, waist, at="torso")
    valley = lambda co: (lambda v: (v, v, v))(1 - .20 * smoothstep(.2, 1.0, -math.cos(math.atan2(co.x, co.z) * 8)) * smoothstep(.2, -.3, co.y))
    cols = 20
    for s in (-1, 1):
        edge = lambda t: .42 + .24 * t
        end = lambda t: math.pi - .015 - .07 * t
        rows = [[skirt(s * lerp(edge(j / 8), end(j / 8), i / (cols - 1)), j / 8) for j in range(9)] for i in range(cols)]
        out, _ = k.shell(rows, .012)
        _, lining = k.shell([[c[j] for j in (0, 3, 6, 8)] for c in rows[::2] + rows[-1:]], .012)
        b.add(out, COAT, rule, at="torso", color=valley)
        b.add(lining, WALNUT_IN, rule, at="torso")
        # Front edge turned back in linen, a walnut hem, a line of stitched leaves.
        turn = [[skirt(s * (edge(t) + (.04 + .24 * t) * i / 3), t, .005 + .012 * math.sin(math.pi * i / 3) * t) for i in range(4)] for t in [lerp(.08, .985, j / 7) for j in range(8)]]
        flap, _ = k.shell(turn, .008)
        b.add(flap, LINEN, rule, at="torso")
        b.add(k.sweep([skirt(s * lerp(edge(1) + .27, end(1) - .01, i / (cols - 1)), .982, .003) for i in range(cols)], (0, 1, 0), k.ring_pts(.016, .008, 4)), WALNUT_IN, rule, at="torso")
        for i in range(8):
            phi = s * lerp(edge(1) + .40, end(1) - .16, i / 7)
            p = skirt(phi, .885 + .022 * (-1) ** i, .003)
            f = k.place(p, (p.x, .02, p.z)) @ rot(z=(38 if i % 2 else -38) - 90) @ rot(x=90) @ rot(z=180)
            b.add(leaf(.062, .034, .0, -.1, 3), PAINT, rule, at="torso", local=f @ rot(y=90) @ tr(0, 0, -.03), color=flat("A9C463" if i % 2 else "8FB04F"), ao=False)
        # Vent edge and the side seam.
        b.add(vm.tube([skirt(s * end(t), t, .003) for t in (.3, .5, .7, .85, .98)], .006, 4), WALNUT_IN, rule, at="torso")


def apron(b, hips, torso, thighs):
    ap = b.bone("_apron")

    def rule(co):
        up = smoothstep(.12, .26, co[1])
        leg = smoothstep(.12, -.30, co[1]) * .74
        left = smoothstep(-.20, .20, co[0])
        low = 1 - up
        out = {torso: up, ap: low * (1 - leg), thighs[0]: low * leg * left, thighs[1]: low * leg * (1 - left)}
        return {q: w for q, w in out.items() if w > 0}

    def on(u, t, off=0.0):
        """u -1..1 across, t 0..1 down."""
        p = skirt(u * lerp(.50, .62, t), t * 1.05, -.004 + off + .006 * math.cos(u * 7) * t)
        return p
    # Linen, soiled toward the hem.
    dirt = lambda co: tuple(k.mix(np.array([[1.0, 1.0, 1.0]]), np.array([[.66, .56, .42]]), np.array([smoothstep(-.16, -.46, co.y + .025 * math.sin(co.x * 40))]))[0])
    out, _ = k.shell([[on(lerp(-1, 1, i / 12), j / 8) for j in range(9)] for i in range(13)], .010)
    _, back = k.shell([[on(lerp(-1, 1, i / 10), j / 6) for j in range(7)] for i in range(11)], .010)
    b.add(out, LINEN, rule, at="torso", color=dirt)
    b.add(back, PAINT, rule, at="torso", color=flat("8F8163"))
    b.add(k.sweep([on(lerp(-.97, .97, i / 10), .955, .004) for i in range(11)], (0, 1, 0), k.ring_pts(.005, .004, 4)), PAINT, rule, at="torso", color=flat("A48A5C"))
    # Bib, its stitched edge and two brass studs.
    waist = vm.split(torso, hips, .18, .16)
    ys = [.645, .60, .52, .43, .34, .26]
    ang = [30, 33, 34, 35, 36, 38]
    bib, _ = BODY.sheet([-a for a in ang], ang, ys, .010, .012, 9)
    b.add(bib, LINEN, waist, at="torso")
    # The pocket: a wide pouch with a walnut binding and an embroidered sprout.
    pouch, _ = k.shell([[on(lerp(-.62, .62, i / 8), t, .010 + .022 * math.sin(math.pi * i / 8) ** .5 * (1 if 0 < q < 4 else .6)) for q, t in enumerate((.36, .42, .50, .58, .63))] for i in range(9)], .012)
    b.add(pouch, LINEN, rule, at="torso")
    b.add(vm.tube([on(lerp(-.62, .62, i / 8), .36, .010 + .014 * math.sin(math.pi * i / 8) ** .5) for i in range(9)], .0085, 5), WALNUT_IN, rule, at="torso")
    c = on(0, .50, .035)
    fixed = rule(c)
    keep = lambda co: fixed
    f = k.place(c, (0, .12, 1))
    b.add(vm.tube([(0, -.030, 0), (.002, 0, .002), (0, .022, 0)], .005, 4), PAINT, keep, at="torso", local=f, color=flat(LEAF_DARK))
    for s in (-1, 1):
        b.add(leaf(.052, .034, .05, .1, 4), PAINT, keep, at="torso", local=f @ tr(0, -.006, .002) @ rot(z=-s * 48) @ rot(x=-90), color=leaf_paint(LEAF_DARK, LEAF, .05), ao=False)
    # In it: a hand fork's wooden grip, red shears, a seedling.
    p = on(-.40, .33, .020)
    b.add(vm.lathe([(.009, -.05), (.009, .015), (.016, .022), (.019, .055), (.015, .085), (.018, .105), (.010, .118)], 9), PAINT, keep, at="torso", local=tr(*p) @ rot(z=10, x=4), color=flat("D8A050"))
    p = on(.02, .32, .024)
    for s in (-1, 1):
        m = tr(*p) @ rot(z=-17 * s)
        b.add(vm.tube([(0, -.03, 0), (.002 * s, .030, 0)], .008, 5), "rgb:AEB6BC+metal", keep, at="torso", local=m)
        b.add(vm.moved(vm.torus(.019, .0075, 10, 4), rot(x=90) @ vm.scl(1, 1, 1.7)), PAINT, keep, at="torso", local=m @ tr(.004 * s, .058, 0), color=flat(RED))
    p = on(.44, .33, .020)
    b.add(vm.tube([(0, -.04, 0), (.004, .03, .004), (0, .075, .010)], .006, 5), PAINT, keep, at="torso", local=tr(*p), color=flat(LEAF_DARK))
    for i, (y, a) in enumerate(((.035, 70), (.050, -80), (.072, 20), (.074, 160))):
        b.add(leaf(.055, .036, .35, .2, 4), PAINT, keep, at="torso", local=tr(*p) @ tr(0, y, .006) @ rot(y=a) @ rot(x=-28), color=leaf_paint(LEAF_DARK, LEAF, .05))


def belt(b, hips, torso):
    waist = vm.split(torso, hips, .18, .16)
    n = 2.5
    b.add(vm.band(.246, .290, .222, .172, n, .022, 20), "team", waist, at="torso", ao=False)
    for y in (.238, .298):
        b.add(vm.band(y - .009, y + .009, .226, .176, n, .028, 20), WALNUT_IN, waist, at="torso")
    ring = k.Skin([(.40, .222, .172), (.10, .222, .172)], n)
    p, q = ring.around(0, .268, .002)
    f = k.place(p, q)
    b.add(k.block(.082, .070, .022, .008), BRASS_INK, waist, at="torso", local=f, flat=True)
    b.add(vm.ellipsoid(.019, .019, .009, 10, 5), "core", waist, at="torso", local=f @ tr(0, 0, .011), ao=False)
    # Seed vials in walnut loops on his right.
    for a in (-24, -40, -56, -73):
        p, q = ring.around(a, .215, .026)
        f = k.place(p, (q.x, 0, q.z))
        b.add(vm.lathe([(.014, -.072), (.0215, -.062), (.0215, .020)], 9), "tint", waist, at="torso", local=f, ao=False)
        b.add(vm.lathe([(.0265, .016), (.0265, .038), (.018, .044)], 9), BRASS, waist, at="torso", local=f)
        b.add(vm.band(-.034, -.014, .027, .027, 2, .008, 9), WALNUT_IN, waist, at="torso", local=f)
    # A trowel through a loop on his left.
    p, q = ring.around(46, .230, .030)
    f = k.place(p, (q.x, .10, q.z)) @ rot(z=6)
    b.add(vm.lathe([(.010, .020), (.017, .030), (.019, .060), (.014, .092), (.018, .112), (.009, .124)], 9), PAINT_INK, waist, at="torso", local=f, color=flat("D8A050"))
    b.add(vm.cylinder(.009, .009, .070, 7), BRASS, waist, at="torso", local=f @ tr(0, -.045, 0))
    blade = leaf(.150, .082, .05, .42, 5, .75, .012)
    b.add(blade, "rgb:AEB6BC+metal+ink", waist, at="torso", local=f @ tr(0, -.030, .004) @ rot(x=90))
    b.add(k.block(.056, .034, .040, .006), WALNUT_IN, waist, at="torso", local=f @ tr(0, .004, -.006), flat=True)
    # Seed satchel on the right hip, behind the arm.
    p, q = k.Skin([(.4, .235, .185), (-.2, .285, .225)], 2.2).around(-112, .085, .030)
    f = k.place(p, (q.x, .12, q.z))
    b.add(k.block(.150, .140, .070, .014), WALNUT, hips, at="torso", local=f, flat=True)
    b.add(k.block(.160, .080, .080, .010), LINEN, hips, at="torso", local=f @ tr(0, .038, .002), flat=True)
    b.add(vm.moved(leaf(.036, .032, 0, .1, 4, .6), rot(y=0)), PAINT, hips, at="torso", local=f @ tr(0, .036, .044) @ rot(x=-90), color=flat(PINK), ao=False)
    b.add(k.block(.030, .030, .014, .004), BRASS, hips, at="torso", local=f @ tr(0, -.010, .042), flat=True)


# ------------------------------------------------------------------ mantle, harness

SIDE = [(.0, .130, .775), (.25, .205, .768), (.5, .282, .748), (.75, .350, .700), (1.0, .392, .612), (1.25, .410, .520)]
FRONT = [(.0, .118, .762), (.25, .150, .735), (.5, .178, .695), (.75, .196, .650), (1.0, .206, .600), (1.25, .212, .545)]


def mantle_point(phi, t, off=0.0):
    ts = [q[0] for q in SIDE]
    sx, sy = (float(np.interp(t, ts, [q[i] for q in SIDE])) for i in (1, 2))
    fz, fy = (float(np.interp(t, ts, [q[i] for q in FRONT])) for i in (1, 2))
    w = math.sin(phi) ** 2
    return Vector((math.sin(phi) * (sx + off), lerp(fy, sy, w) + off * .6, math.cos(phi) * (fz + off)))


def mantle(b, torso):
    arms = {1: b.arm("arm_l", -.29)[0], -1: b.arm("arm_r", -.29)[0]}

    def rule(co):
        t = smoothstep(.20, .40, abs(co[0])) * .45
        return {torso: 1 - t, arms[1 if co[0] > 0 else -1]: t} if t > 0 else {torso: 1.0}
    a0, a1, petals, per = 21, 128, 4, 5
    for s in (-1, 1):
        for layer in (0, 1):  # green sepals, then the terracotta petals over them
            rows = []
            n = petals * (per if layer else 4)
            for i in range(n + 1):
                u = i / n
                phase = u * petals + (0 if layer else .5)
                round_ = abs(math.sin(math.pi * phase)) ** .55
                reach = (.80 + .22 * round_) if layer else (.92 + .20 * abs(math.sin(math.pi * phase)) ** .9)
                puff = .012 * round_ if layer else -.012
                phi = math.radians(s * lerp(a0, a1, u))
                ts = (0, .25, .5, .72, .88, 1.0) if layer else (.6, .82, 1.0)
                rows.append([mantle_point(phi, t * reach, puff * t) for t in ts])
            out, _ = k.shell(rows, .011)
            _, back = k.shell([r[::2] + ([] if len(r) % 2 else r[-1:]) for r in rows], .011)
            if layer:
                b.add(out, COAT, rule, at="torso", color=lambda co: (lambda v: (v, v, v))(lerp(.80, 1.0, smoothstep(.62, .76, co.y))))
                b.add(vm.tube([r[-1] for r in rows], .0055, 4), PAINT, rule, at="torso", color=flat("DE9468"))
            else:
                b.add(out, PAINT, rule, at="torso", color=k.fade(LEAF, LEAF_DARK, .56, .70, 1))
            b.add(back, PAINT, rule, at="torso", color=flat("6B3A26" if layer else LEAF_DARK))
    # Strap and two studs that hold it shut under the chin.
    b.add(vm.ribbon([(-.105, .705, .172), (-.05, .700, .186), (0, .698, .190), (.05, .700, .186), (.105, .705, .172)], [(-.3, .3, 1), (-.1, .3, 1), (0, .3, 1), (.1, .3, 1), (.3, .3, 1)], .034, .012),
          WALNUT_IN, torso, at="torso")
    for s in (-1, 1):
        b.add(vm.ellipsoid(.017, .017, .010, 10, 5), BRASS, torso, at="torso", local=tr(.092 * s, .706, .180))


def harness(b, hips, torso):
    waist = vm.split(torso, hips, .18, .16)
    for s in (-1, 1):
        pts, nrm = zip(*[BODY.on(lerp(.120, .112, i / 6) * s, lerp(.70, .30, i / 6), .024) for i in range(7)])
        b.add(vm.ribbon(pts, nrm, .046, .014), WALNUT, waist, at="torso")
        p, q = BODY.on(.115 * s, .42, .028)
        b.add(k.block(.060, .044, .014, .005), BRASS, waist, at="torso", local=k.place(p, q), flat=True)
    # The regulator on the bib: gauge, team lights; it feeds the mask.
    f = tr(0, .545, .186) @ rot(x=-3)
    b.add(k.block(.122, .092, .050, .012), WALNUT, torso, at="torso", local=f, flat=True)
    b.add(vm.lathe([(.022, 0), (.031, 0), (.031, .012), (.024, .014)], 14, False, False), BRASS, torso, at="torso", local=f @ tr(-.022, .004, .022) @ rot(x=90))
    b.add(vm.ellipsoid(.024, .024, .008, 12, 5), "core", torso, at="torso", local=f @ tr(-.022, .004, .026), ao=False)
    for y in (-.018, .012):
        b.add(k.block(.022, .020, .014, .004), "team", torso, at="torso", local=f @ tr(.035, y + .006, .026), ao=False, flat=True)
    h = b.bone("head")

    def sag(co):
        t = smoothstep(.62, .74, co[1])
        return {torso: 1 - t, h: t}
    n = 13
    pts = [(.0, lerp(.735, .590, i / n), .150 + .062 * math.sin(math.pi * min(1, i / n + .12)) ** .8) for i in range(n + 1)]
    b.add(vm.tube(pts, .02, 7, [.024 if i % 2 else .018 for i in range(n + 1)]), WALNUT_IN, sag, at="torso")
    hose = [(-.050, .555, .200), (-.095, .580, .222), (-.140, .650, .232), (-.165, .735, .185), (-.178, .795, .090), (-.186, .802, -.020), (-.200, .740, -.120), (-.205, .60, -.210)]
    b.add(vm.tube(hose, .015, 7), PAINT, torso, at="torso", color=flat("8C6A3E"))
    b.add(vm.lathe([(.022, 0), (.022, .020), (.017, .026)], 9), BRASS, torso, at="torso", local=tr(-.052, .552, .196) @ rot(z=65))


def vine(b, torso):
    """The plant that climbed out: over the left shoulder and down the strap."""
    path = [(.245, .50, -.260), (.262, .660, -.200), (.250, .775, -.110), (.215, .812, -.010), (.190, .800, .080), (.178, .748, .172), (.172, .680, .215), (.150, .610, .216),
            (.164, .540, .206), (.150, .475, .196)]
    b.add(vm.tube(path, .011, 6, [.014, .014, .013, .013, .012, .011, .010, .009, .007, .003]), PAINT, torso, at="torso", color=flat(LEAF_DARK))
    pts = [Vector(p) for p in path]
    leaves = ((1.4, 110, 20, .085), (1.9, 60, 30, .080), (2.4, 150, 20, .080), (3.0, 85, 35, .085), (3.5, -30, 40, .070), (4.5, 95, 20, .085), (5.3, 40, 0, .075), (6.2, 105, -5, .080),
              (6.8, -70, -10, .070), (7.7, 95, -20, .070), (8.4, -60, -20, .060), (8.9, 20, -50, .055))
    for u, yaw, up, ln in leaves:
        i = int(u)
        p = pts[i].lerp(pts[i + 1], u - i)
        b.add(leaf(ln, ln * .62, .35, .22, 5), PAINT, torso, at="torso", local=tr(*p) @ rot(y=yaw) @ rot(x=-up), color=leaf_paint(LEAF_DARK, LEAF, ln))
    blossom(b, .066, torso, "torso", tr(.232, .815, .050) @ rot(x=38, z=-28))
    blossom(b, .050, torso, "torso", tr(.182, .655, .222) @ rot(x=72, z=-16))
    blossom(b, .042, torso, "torso", tr(.268, .765, -.090) @ rot(x=-30, z=-48), inner=False)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.42, -.765)
    knee = vm.split(thigh, shin, -.42, .13)
    b.add(loft([(.05, .088, .094, 2.2), (-.10, .094, .100, 2.2), (-.28, .088, .094, 2.2), (-.37, .084, .088, 2.2), (-.42, .083, .088, 2.2), (-.48, .088, .092, 2.2), (-.535, .096, .100, 2.2),
                   (-.565, .088, .092, 2.2)], 10, cap0=.4, cap1=None), LINEN, knee, at=name)
    # A terracotta knee patch.
    b.add(vm.rbox(.105, .110, .030, .3, 1), COAT, vm.split(thigh, shin, -.42, .06), at=name, local=tr(0, -.43, .080))
    k.boot(b, name, shin, -.85, WALNUT, w=1.06, length=1.02, top=.30, shaft=1.04, segs=12)
    b.add(loft([(-.590, .084, .088, 2.2), (-.580, .100, .104, 2.2), (-.545, .102, .106, 2.2), (-.535, .088, .092, 2.2)], 14, cap0=None, cap1=None), PAINT_INK, shin, at=name, color=flat(GLOVE))
    b.add(vm.band(-.737, -.710, .080, .098, 2.3, .012, 14, cz=.010), PAINT, shin, at=name, color=flat(GLOVE))
    b.add(k.block(.014, .034, .034, .004), BRASS, shin, at=name, local=tr(.080 * side, -.723, .012), flat=True)


def arm(b, name, hand, side):
    upper, fore = b.arm(name, -.29)
    elbow = vm.split(upper, fore, -.29, .12)
    crease = [(.050, .045, .045), (.030, .076, .080), (-.03, .088, .094), (-.10, .084, .090), (-.165, .078, .084), (-.215, .080, .085), (-.245, .072, .077), (-.270, .080, .084), (-.295, .071, .076),
              (-.320, .081, .085), (-.345, .075, .079), (-.385, .086, .090)]
    b.add(loft([(*r, 2.1) for r in crease], 12, cap0=.4, cap1=None), COAT, elbow, at=name)
    b.add(vm.band(-.180, -.146, .090, .095, 2.1, .012, 13), "team", upper, at=name, ao=False)
    # Linen cuff rolled twice, then a leather gauntlet with its strap.
    b.add(loft([(-.368, .080, .084, 2), (-.374, .098, .102, 2), (-.392, .104, .108, 2), (-.408, .099, .103, 2), (-.413, .094, .098, 2), (-.420, .102, .106, 2), (-.438, .104, .108, 2), (-.452, .094, .098, 2),
                   (-.450, .070, .072, 2)], 12, cap0=None, cap1=0), LINEN, fore, at=name)
    glove = flat(GLOVE)
    b.add(loft([(-.440, .066, .070, 2), (-.480, .060, .064, 2), (-.530, .046, .052, 2), (-.565, .038, .046, 2)], 12, cap0=None, cap1=None), PAINT_INK, fore, at=name, color=glove)
    b.add(vm.band(-.538, -.514, .054, .060, 2, .012, 12), WALNUT_IN, fore, at=name)
    h = b.bone(hand)
    b.add(k.open_hand(side, .75, 1.16), PAINT_INK, h, at=hand, local=tr(0, .030, 0), color=k.fade("8F6636", GLOVE, -.150, -.050, 1))
    if side < 0:
        # The spore sprayer strapped along the back of the right forearm.
        x = -.078
        b.add(vm.cylinder(.024, .024, .100, 10, .005), "tint", fore, at=name, local=tr(x, -.548, .0), ao=False)
        for y in (-.560, -.458):
            b.add(vm.cylinder(.029, .029, .022, 10, .005), BRASS_INK, fore, at=name, local=tr(x, y, 0))
        b.add(vm.lathe([(.022, 0), (.010, -.020), (.010, -.052), (.022, -.062), (.022, -.072), (0, -.074)], 9), BRASS, fore, at=name, local=tr(x, -.560, 0))


# ------------------------------------------------------------------ the greenhouse

def dome_r(y):
    return .30 * math.sqrt(max(0.0, 1 - (y / .345) ** 2))


def greenhouse(b):
    d = b.bone("_dome")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, d, at="_dome", local=local, **kw)
    tub = [(-.375, .215), (-.365, .238), (-.300, .268), (-.235, .292), (-.200, .304)]
    ry = lambda y: float(np.interp(y, [q[0] for q in tub], [q[1] for q in tub]))
    # A tub of walnut staves.
    seam = lambda co: (lambda a: abs((a - 15) % 30) < 1 or abs((a - 15) % 30) > 29)(math.degrees(math.atan2(co.z, co.x)) % 360)
    wood = vm.deform(loft([(y, r, r, 2) for y, r in tub], 36, cap0=0, cap1=None), lambda co: Vector((co.x * .968, co.y, co.z * .968)) if seam(co) else co)
    bark, dark = k.srgb("8A5E38"), k.srgb("4A2F1C")
    add(wood, PAINT_INK, color=lambda co: tuple(dark if seam(co) else bark * (1.0 if int(math.degrees(math.atan2(co.z, co.x)) % 360 / 30 + .5) % 2 else .86)))
    add(loft([(-.206, .300, .300, 2), (-.200, .318, .318, 2), (-.180, .320, .320, 2), (-.172, .310, .310, 2), (-.176, .286, .286, 2), (-.200, .284, .284, 2)], 26, cap0=None, cap1=None), WALNUT)
    add(vm.band(-.278, -.244, ry(-.244) + .010, ry(-.244) + .010, 2, .022, 22), "team", ao=False)
    for y in (-.288, -.234, -.352):
        add(vm.band(y - .008, y + .008, ry(y) + .013, ry(y) + .013, 2, .022, 20), BRASS)
    # Soil and a ring of moss round the foot of the glass.
    add(loft([(-.200, .287, .287, 2), (-.186, .270, .270, 2), (-.182, .12, .12, 2)], 16, cap0=None, cap1=0), PAINT, color=flat(SOIL))
    rng = np.random.default_rng(4)
    moss = [vm.moved(vm.ellipsoid(rng.uniform(.026, .040), rng.uniform(.014, .024), rng.uniform(.030, .042), 6, 3), rot(y=-i * 25.7) @ tr(.272, -.182, 0)) for i in range(14)]
    add(vm.merge(*moss), PAINT, color=lambda co: tuple(k.srgb(MOSS) * (.78 + .22 * math.sin(co.x * 60 + co.z * 47))))
    # Brass glazing: a foot ring, eight ribs, two hoops, the vent cap.
    add(vm.torus(dome_r(-.172) + .008, .010, 24, 4), BRASS, tr(0, -.166, 0))
    for i in range(8):
        arc = [(math.cos(t) * .307, math.sin(t) * .351, 0) for t in [math.radians(lerp(-29, 84, j / 8)) for j in range(9)]]
        add(vm.tube(arc, .0095, 4), BRASS, rot(y=45 * i + 22.5))
    for y in (.02, .195):
        add(vm.torus(dome_r(y) + .007, .0080, 24, 3), BRASS, tr(0, y, 0))
    add(vm.lathe([(.062, .325), (.066, .338), (.052, .352), (.030, .358), (.030, .378), (.044, .384), (.040, .394), (.012, .410), (0, .412)], 14), BRASS_INK)
    add(vm.torus(.046, .008, 14, 5), "core", tr(0, .322, 0), ao=False)
    plants(b)
    can(b)


def plants(b):
    """Four different plants on their own nodes, so they grow and wilt."""
    def stem(name, bone, pts, r):
        b.add(vm.tube(pts, r, 6, [lerp(r, r * .45, i / (len(pts) - 1)) for i in range(len(pts))]), SHOOT, bone, at=name, ao=False)

    def frond(name, bone, y, yaw, up, ln, w, droop=.45, low="86B23E", high="D6EE7C"):
        b.add(leaf(ln * 1.15, w * 1.25, droop, .22, 4), PAINT, bone, at=name, local=tr(0, y, 0) @ rot(y=yaw) @ rot(x=-up), color=leaf_paint(low, high, ln), ao=False)
    # 0: a broad bloom.
    n, q = "_plants[0]", b.bone("_plants[0]")
    stem(n, q, [(0, 0, 0), (.008, .12, .004), (.002, .235, .010)], .010)
    for i in range(4):
        frond(n, q, .05 + .035 * i, 100 * i + 20, 30, .100, .058)
    blossom(b, .075, q, n, tr(.002, .240, .010) @ rot(x=14, z=-14))
    # 1: a fern.
    n, q = "_plants[1]", b.bone("_plants[1]")
    stem(n, q, [(0, 0, 0), (-.004, .10, 0), (0, .19, .004)], .009)
    for i in range(9):
        frond(n, q, .02 + .019 * i, 137 * i, 34 + 4 * i, .125 - .005 * i, .036, .8, "5FA04E", "C8F08C")
    # 2: a tall flower with a bud beside it.
    n, q = "_plants[2]", b.bone("_plants[2]")
    stem(n, q, [(0, 0, 0), (-.012, .15, .004), (.004, .315, .012)], .010)
    stem(n, q, [(-.012, .14, .004), (-.050, .20, -.020), (-.056, .245, -.024)], .008)
    b.add(vm.ellipsoid(.018, .027, .018, 8, 6), PAINT, q, at=n, local=tr(-.056, .262, -.024), color=k.fade(PINK_DEEP, PINK, -.02, .025, 1), ao=False)
    for i in range(4):
        frond(n, q, .06 + .05 * i, 95 * i + 60, 26, .105, .052)
    blossom(b, .070, q, n, tr(.004, .320, .012) @ rot(x=-12, z=10))
    # 3: a tomato vine, because half the station eats from this ring.
    n, q = "_plants[3]", b.bone("_plants[3]")
    stem(n, q, [(0, 0, 0), (.014, .10, 0), (-.008, .21, 0), (.004, .31, 0)], .010)
    for i in range(6):
        frond(n, q, .05 + .046 * i, 125 * i + 15, 24, .090, .062, .5)
    for i, (y, a) in enumerate(((.12, 200), (.17, 60), (.215, 290), (.25, 150))):
        p = rot(y=a) @ Vector((0, y, .046))
        b.add(vm.ellipsoid(.023, .021, .023, 9, 6), PAINT, q, at=n, local=tr(*p), color=flat(RED if i % 2 else "E88A34"), ao=False)


def can(b):
    """The enamel watering can on its hook under the planter."""
    q = b.bone("_can")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, q, at="_can", local=local, **kw)
    c = tr(0, -.150, -.020)
    enamel = flat(TEAL)
    add(loft([(-.060, .056, .056, 2), (-.052, .062, .062, 2), (.030, .055, .055, 2), (.046, .046, .046, 2), (.050, .034, .034, 2)], 12, cap0=0, cap1=0), PAINT_INK, c, color=enamel)
    add(vm.torus(.0615, .0055, 12, 3), PAINT, c @ tr(0, -.046, 0), color=flat(CREAM))
    add(vm.tube([(-.050, -.030, 0), (-.090, -.010, 0), (-.120, .050, 0), (-.134, .074, 0)], .012, 7, [.016, .013, .010, .010]), PAINT_INK, c, color=enamel)
    add(vm.lathe([(.010, 0), (.026, .022), (.024, .028), (0, .030)], 12), BRASS, c @ tr(-.130, .066, 0) @ rot(z=32))
    add(vm.tube([(-.030, .044, 0), (-.022, .095, 0), (.012, .110, 0), (.060, .080, 0), (.074, .030, 0), (.054, -.020, 0)], .0085, 6), PAINT, c, color=enamel)
    add(vm.tube([(0, .030, 0), (.004, -.010, -.010), (.004, -.040, -.020)], .008, 6), BRASS)


def spores(b):
    """Clumps of glowing pollen."""
    clump = ((0, 0, 0, .044), (.040, .018, .012, .026), (-.030, .032, .016, .024), (.006, -.036, .024, .023), (-.014, .004, -.042, .025), (.012, .042, -.018, .018))
    for i in range(4):
        name = "_spores[%d]" % i
        parts = [vm.moved(vm.ellipsoid(r, r, r, 6 if n else 8, 4 if n else 6), tr(x, y, z)) for n, (x, y, z, r) in enumerate(clump)]
        b.add(vm.moved(vm.merge(*parts), rot(x=70 * i, y=110 * i)), "tint", b.bone(name), at=name, ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    b.keep_part(GLASS_PART)
    b.add(loft([(-.11, .130, .100, 2.4), (-.03, .172, .125, 2.4), (.14, .182, .130, 2.4)], 14, cap0=.4, cap1=None), LINEN, hips, at="hips")
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    thighs = (b.leg("leg_l", -.42, -.765)[0], b.leg("leg_r", -.42, -.765)[0])
    coat(b, hips, torso, cloth_rule(b, hips, torso, thighs))
    apron(b, hips, torso, thighs)
    belt(b, hips, torso)
    harness(b, hips, torso)
    mantle(b, torso)
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    helmet(b)
    hood(b)
    greenhouse(b)
    vine(b, torso)
    spores(b)
