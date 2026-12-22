"""Corvid, Assassin (Kestrel recon, wired into the Lattice): a pilot who comes
apart into a flock.

Made by Opus 5.6 (Dec 2026): a hooded crow in a flight suit. A sealed
raven-black helmet with a gunmetal beak for a breather, a coral slit in a smoked
visor and three folded scout drones for a crest; a violet scarf; eight pale
drones, each with its own wings, beak and team-lit eye, lying down her front
like feathers; two folded wings of long drone feathers and a wedge tail behind;
a neural rig down her spine; feathered shoulders, talon boots and a steel
blade with a coral edge in each forearm sheath. A ninth drone rides on her left
shoulder.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
DARK = "trim+ink"
DARK_S = "trim"
PAINT = "rgb:FFFFFF+ink"  # colored per vertex
MARK = "rgb:FFFFFF"  # the same without an outline, for thin and small pieces
STEEL = "rgb:8E96A6+metal"
CORAL = "var:_visor_mat"
EYE = "var:_eye_mats[0]"  # all eight eyes shine alike

RAVEN, VIOLET, SHEEN = "1B1728", "6A5AB0", "C0B4F0"
GREY, GREY_LOW = "A7B3BA", "6E7F88"
CLOTH, CLOTH_LOW = "8472C4", "45397A"

BODY = k.Skin([(.700, .070, .070), (.665, .122, .094), (.612, .170, .112), (.530, .182, .124), (.450, .176, .126), (.340, .156, .112),
               (.240, .143, .104), (.150, .150, .108), (.050, .168, .116), (-.030, .172, .120)], 2.5)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def hard(bm, deg=32):
    """Splits the sharp edges so a thin plate shades crisply (no outline)."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.split_edges(bm, edges=[e for e in bm.edges if e.is_manifold and e.calc_face_angle(0) > math.radians(deg)])
    return bm


# ------------------------------------------------------------------ feathers

def feather(length, width, thick=.012, bend=.0, ridge=.010):
    """A drone feather hanging from the origin down -Y, its face to +Z: a
    raised quill, a full leading edge (+X) and a slanted cut at the tip."""
    rows = [(0.0, .30, .30), (.12, .46, .44), (.45, .54, .50), (.80, .50, .42), (.93, .40, .16)]
    bm = bmesh.new()
    loops = []
    for t, a, c in rows:
        y, z = -length * t, bend * t * t
        loops.append([bm.verts.new(p) for p in ((width * a, y, z), (0, y, z + ridge * (1 - .5 * t)), (-width * c, y, z), (-width * c, y, z - thick), (width * a, y, z - thick))])
    for a, b in zip(loops, loops[1:]):
        for i in range(5):
            j = (i + 1) % 5
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(loops[0])
    tip = bm.verts.new((width * .20, -length, bend - thick * .5))
    for i in range(5):
        bm.faces.new((loops[-1][i], loops[-1][(i + 1) % 5], tip))
    return hard(bm)


def plume(length, low=RAVEN, high=VIOLET, quill=SHEEN, start=.25):
    """Feather paint: dark at the root, sheen toward the tip, a pale quill."""
    a, b, q = k.srgb(low), k.srgb(high), k.srgb(quill)

    def fn(co):
        t = -co[1] / length
        c = a + (b - a) * smoothstep(start, 1.0, t)
        if abs(co[0]) < .0015:
            c = c + (q - c) * (.30 + .45 * smoothstep(.1, .9, t))
        return tuple(c)
    return fn


# ------------------------------------------------------------------ drones

SHELL = [(-.030, .068), (.030, .068), (.055, .032), (.049, -.034), (0, -.094), (-.049, -.034), (-.055, .032)]


def drone(add, m, eye, s=1.0, rim=True, role=PAINT, splay=34):
    """A scout drone folded flat, facing +Z, beak down: `add(bm, role, local)`."""
    m = m @ vm.scl(s, s, s)
    add(k.shard(k.slate(SHELL, .022, -.020, shrink=.78), .004), role, m, color=k.fade("8797A0", "C6D0D4", -.09, .03, 1), flat=True)
    for sx in (-1, 1):
        f = m @ tr(.046 * sx, .038, .014 if splay > 20 else .017) @ rot(y=splay * sx) @ rot(z=-13 * sx * splay / 34)
        add(vm.moved(feather(.146, .034, .010, -.004, .007), vm.scl(sx, 1, 1)), MARK, f, color=plume(.146, start=.10))
    e = m @ tr(0, .030, .020)
    if rim:
        add(vm.torus(.0205, .0068, 12, 4), DARK_S, e @ rot(x=90))
    add(vm.ellipsoid(.0165, .0165, .011, 10, 5), eye, e @ tr(0, 0, .002), ao=False)
    # The beak under the eye.
    add(hard(k.shard([(-.012, .004, .012), (.012, .004, .012), (0, .008, .026), (0, -.032, .022)], 0)), STEEL, m @ tr(0, 0, .006))


# ------------------------------------------------------------------ helmet

SKULL = (0, .005, -.005)


def skull(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .026, -.018), (.126, .140, .154))
    d = k.su(d, k.ell(q, (0, -.062, .014), (.092, .078, .112)), .06)
    # An angry brow over the visor, and the cheek bones under it.
    d = k.su(d, k.cap(q, (.006, .040, .134), (.104, .088, .058), .012, .010), .022)
    d = k.su(d, k.cap(q, (.030, -.046, .112), (.108, .004, .020), .012, .014), .025)
    return d


def on(yaw, pitch, lift=0.0):
    return k.on_field(skull, SKULL, yaw, pitch, lift, .3)[0]


def head(b, torso):
    h = b.bone("head")
    add = lambda bm, role, local=None, w=h, **kw: b.add(bm, role, w, at="head", local=local, **kw)
    neck = vm.split(h, torso, -.13, .08)
    add(vm.loft([(-.06, .070, .074, 2), (-.12, .066, .070, 2), (-.19, .072, .076, 2)], 14, cap0=None, cap1=None), DARK_S, w=neck)

    # The shell: raven black with a violet sheen on the crown.
    a, c = k.srgb(RAVEN), k.srgb("3D3466")
    pitches = [-62, -46, -34, -24, -15, -7, 0, 6, 12, 18, 24, 31, 39, 49, 61, 75]
    add(k.sculpt(skull, SKULL, k.dense_front(22, 12), pitches), PAINT, color=lambda co: tuple(a + (c - a) * smoothstep(.02, .15, co[1])))
    # Neck ring.
    add(vm.band(-.142, -.118, .098, .104, 2, .020, 22, 0, .004), STEEL)

    # Visor: a smoked band that rises to the sides, with the coral slit in it.
    low, high = lambda y: -6 + abs(y) * .10, lambda y: 11 + abs(y) * .16
    n = 16
    g = [[on(lerp(-74, 74, i / n), lerp(low(lerp(-74, 74, i / n)), high(lerp(-74, 74, i / n)), j / 3), .006) for j in range(4)] for i in range(n + 1)]
    add(k.shell(g, .010)[0], MARK, color=k.fade("15121F", "6A63A0", -.02, .085, 1), ao=False)
    add(k.sweep([on(y, high(y) + .5, .006) for y in [lerp(-76, 76, i / 14) for i in range(15)]], (0, 1, 0), k.ring_pts(.0075, .0075, 5)), STEEL)
    g = []
    for i in range(n + 1):
        y = lerp(-60, 60, i / n)
        m, w = lerp(low(y), high(y), .50), lerp(3.4, .5, abs(y / 60) ** 2.2)
        g.append([on(y, m + w * d, .0105) for d in (-1, 0, 1)])
    add(k.shell(g, .004)[0], CORAL, ao=False)
    # A streak of sky on her left side of the glass.
    for y0, w in ((34, 5), (43, 2.2)):
        g = [[on(y0 + w * i + 5 * j / 2, lerp(low(y0) + 2, high(y0) - 1.5, j / 2), .0085) for j in range(3)] for i in range(2)]
        add(k.shell(g, .002)[0], MARK, color=flat("8E86B8"), ao=False)

    # The beak: a gunmetal breather, hooked at the tip, split from its jaw.
    up = [((0, -.028, .098), .070, .040), ((0, -.026, .140), .054, .038), ((0, -.034, .182), .037, .031), ((0, -.052, .222), .021, .022), ((0, -.080, .250), .007, .008)]
    sec = lambda w, t: [(-w, -.45 * t), (-w * .92, .15 * t), (-w * .30, t), (w * .30, t), (w * .92, .15 * t), (w, -.45 * t)]
    add(k.bevel(k.sweep([p for p, _, _ in up], (-1, 0, 0), [sec(w, t) for _, w, t in up]), .003), "rgb:747C92+ink", flat=True)
    jaw = [((0, -.062, .092), .060, .030), ((0, -.066, .140), .043, .024), ((0, -.074, .180), .027, .017), ((0, -.086, .212), .010, .008)]
    add(k.sweep([p for p, _, _ in jaw], (-1, 0, 0), [[(-w, .4 * t), (-w * .6, -t), (w * .6, -t), (w, .4 * t)] for _, w, t in jaw]), DARK_S, flat=True)
    for s in (-1, 1):
        # Nostril vents and the valve the hose plugs into.
        for i in range(3):
            z = .128 + i * .017
            add(k.bar(.008, .020 - .003 * i, .006), MARK, tr((.052 - i * .0072) * s, -.022 - i * .004, z) @ rot(y=-24 * s) @ rot(x=24), color=flat("12101A"))
        v = tr(.062 * s, -.066, .096) @ rot(y=48 * s)
        add(vm.cylinder(.024, .021, .022, 12, .004), STEEL, v @ rot(x=90))
        add(vm.torus(.021, .005, 12, 4), CORAL, v @ tr(0, 0, .021) @ rot(x=90), ao=False)
        # The breather hose, ribbed, back under the ear to the rig.
        way = [Vector(p) for p in ((.066 * s, -.074, .098), (.104 * s, -.100, .070), (.130 * s, -.108, .008), (.118 * s, -.112, -.070), (.070 * s, -.134, -.128), (.034 * s, -.200, -.150))]
        pts, m = [], 20
        for i in range(m):
            u = i / (m - 1) * (len(way) - 1)
            j = min(int(u), len(way) - 2)
            f = u - j
            p0, p1, p2, p3 = way[max(j - 1, 0)], way[j], way[j + 1], way[min(j + 2, len(way) - 1)]
            pts.append(.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (3 * p1 - p0 - 3 * p2 + p3) * f ** 3))
        rule = lambda co: {h: 1 - smoothstep(-.02, -.15, co[2]), torso: smoothstep(-.02, -.15, co[2])}
        add(vm.tube(pts, .013, 7, [.0150 if i % 2 else .0112 for i in range(m)]), DARK_S, w=rule)
        # Ear disc with a swept antenna blade.
        e = tr(*on(92 * s, 0, -.004)) @ rot(z=-90 * s)
        add(vm.cylinder(.040, .036, .016, 14, .004), STEEL, e)
        add(vm.cylinder(.026, .022, .012, 12, .003), DARK_S, e @ tr(0, .013, 0))
        add(vm.cylinder(.010, .010, .010, 8), "team", e @ tr(0, .018, 0), ao=False)
        for i, (l, up_) in enumerate(((.150, 118), (.120, 96), (.095, 76))):
            f = feather(l, .034, .008, -.012)
            f = f if s > 0 else vm.moved(f, vm.scl(-1, 1, 1))
            add(f, MARK, tr(.128 * s, .012 - .012 * i, -.018 - .006 * i) @ rot(y=90 * s) @ rot(x=-10) @ rot(z=-up_ * s if s > 0 else up_), color=plume(l, start=0))

    # The crest: three folded scout drones over the crown, tails lifting.
    for i, (p, sz) in enumerate(((66, .84), (100, .98), (134, 1.10))):
        pt, d = k.on_field(skull, SKULL, 0, p, .014, .3)
        z = Vector(d)
        y = -Vector((0, math.cos(math.radians(p)), -math.sin(math.radians(p))))  # the pointed tail (-Y) runs back over the crown
        x = y.cross(z)
        f = tr(*pt) @ vm.Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))
        drone(lambda bm, role, m, **kw: add(bm, role, m, **kw), f @ rot(x=-9 - 5 * i) @ tr(0, 0, .006), "team", sz, rim=False, role=MARK, splay=14)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .10, .14)
    add = lambda bm, role, w=torso, local=None, **kw: b.add(bm, role, w, at="torso", local=local, **kw)
    add(vm.loft([(y, *BODY.section(y), 2.5) for y in (.700, .665, .612, .530, .450, .340, .240, .150, .050)], 24, cap0=.1, cap1=None), SUIT, waist)
    add(vm.loft([(.06, .170, .117, 2.5), (-.03, .174, .121, 2.5), (-.095, .138, .106, 2.5)], 22, cap0=None, cap1=.5), DARK, hips)
    # Ribbed side panels.
    for s in (-1, 1):
        for i in range(6):
            y = .165 + i * .056
            pts = [BODY.around(s * a, y + .012 * math.sin(math.pi * j / 4), .002)[0] for j, a in enumerate((62, 78, 94, 110, 126))]
            add(k.sweep(pts, (0, 1, 0), k.ring_pts(.020, .010, 5)), MARK, waist, color=flat("3A4E52"))
    # Harness: straps over the shoulders to the rig, a chest bar.
    for s in (-1, 1):
        pts, nrm = [], []
        for x, y in ((.128, .30), (.124, .42), (.118, .53), (.108, .61)):
            q, m = BODY.on(s * x, y, .010)
            pts.append(q); nrm.append(m)
        for y, z, m in ((.672, .052, (0, 1, .5)), (.690, -.01, (0, 1, 0)), (.660, -.085, (0, 1, -.6)), (.590, -.135, (0, .3, -1))):
            pts.append(Vector((.104 * s, y, z))); nrm.append(Vector(m))
        add(vm.ribbon(pts, nrm, .038, .012), DARK_S, waist)
    # Belt: team light between dark webbing, a steel buckle, field pouches.
    add(vm.band(-.004, .036, .183, .131, 2.5, .022, 22), "team", waist, ao=False)
    for y in (-.034, .036):
        add(vm.band(y, y + .024, .186, .134, 2.5, .024, 22), DARK_S, waist)
    add(k.shard(k.slate([(-.046, .020), (.046, .020), (.034, -.030), (0, -.052), (-.034, -.030)], .020, -.010), .004), STEEL, waist, tr(0, .014, .128), flat=True)
    add(k.shard([(-.012, .012, .0), (.012, .012, 0), (0, -.018, 0), (0, .004, .010)], 0), CORAL, waist, tr(0, .010, .146), ao=False)
    for a, w in ((66, .078), (-66, .078), (108, .070), (-108, .070)):
        p, n = BODY.around(a, -.022, .040)
        f = k.place(p, n)
        add(k.block(w, .090, .046, .009), DARK, hips, f, flat=True)
        add(k.block(w + .006, .034, .052, .006), MARK, hips, f @ tr(0, .030, 0), flat=True, color=flat("4A4376"))
        add(k.bar(.016, .018, .008), STEEL, hips, f @ tr(0, .014, .027))

    # Her drones: eight scouts, each on its own node, lapped like feathers.
    turn = [-24, 0, 24, -24, 0, 24, -13, 13]
    for i, a in enumerate(turn):
        name = "_shells[%d]" % i
        sb = b.bone(name)
        drone(lambda bm, role, m, **kw: b.add(bm, role, sb, at=name, local=m, **kw), rot(y=a) @ tr(0, -.004, 0) @ vm.scl(1.04, 1.10, 1), EYE)

    # Scarf: two soft wraps and a pointed fall at the front.
    cloth = k.fade(CLOTH_LOW, CLOTH, .56, .70, 1)
    for y, rx, rz, tilt, ph, fat, role in ((.648, .142, .124, .036, 0, 1.0, PAINT), (.678, .128, .116, .046, 1.7, .88, MARK)):
        pts, sec = [], []
        for i in range(24):
            a = 2 * math.pi * i / 24
            f, r = math.cos(a), 1 + .035 * math.sin(a * 5 + ph)
            pts.append((rx * r * math.sin(a), y - tilt * f + .007 * math.sin(a * 3 + ph), .006 + rz * r * f))
            w = fat * (1 + .18 * math.sin(a * 4 + ph * 2))
            sec.append(k.ring_pts(.030 * w, .028 * w, 7))
        add(k.sweep(pts, (0, 1, 0), sec, close=True), role, color=cloth)

    def fall(u, t):
        half = .118 * (1 - t) ** .8 + .004
        x = u * half
        y = .632 - .105 * t - .012 * abs(u) * (1 - t)
        z = BODY.on(x, min(y, .60), .040)[0].z + .016 * (1 - t) + .007 * math.cos(u * 9) * (1 - t * .5)
        return (x, y, z)
    out, back = k.shell([[fall(lerp(-1, 1, i / 12), j / 5) for j in range(6)] for i in range(13)], .008)
    add(vm.merge(out, back), MARK, color=cloth)


# ------------------------------------------------------------------ rig, wings, tail

def rig(b, hips, torso):
    add = lambda bm, role, local=None, w=torso, **kw: b.add(bm, role, w, at="torso", local=local, **kw)
    waist = vm.split(torso, hips, .10, .14)
    # Neural rig: six vertebrae with a team light in each gap.
    for i in range(6):
        y = .150 + i * .086
        z = BODY.on(0, y, .018, back=True)[0].z
        w = .070 + .010 * i
        f = tr(0, y, z) @ rot(y=180)
        ww = waist if i < 2 else torso
        add(k.shard(k.slate([(-w * .5, .034), (w * .5, .034), (w * .62, .004), (w * .30, -.040), (-w * .30, -.040), (-w * .62, .004)], .030, -.012, shrink=.66), .004), PAINT if i > 3 else MARK, f, ww,
            color=k.fade(GREY_LOW, GREY, -.04, .03, 1), flat=True)
        if i < 5:
            add(k.block(.034, .024, .020, .004), "team", f @ tr(0, .046, .010), ww, ao=False, flat=True)
    # Data cables from the nape of the helmet into the rig.
    h = b.bone("head")
    for j, x in enumerate((-.022, 0, .022)):
        pts = [(x, .800, -.150), (x * 1.6, .750, -.196), (x * 1.5, .690, -.196), (x, .630, -.160)]
        add(vm.tube(pts, .0085, 6), MARK, w=lambda co: {h: smoothstep(.64, .78, co[1]), torso: 1 - smoothstep(.64, .78, co[1])}, color=flat(("6F62A8", "FF6B73", "6F62A8")[j]))

    for s, name in ((1, "_wing_l"), (-1, "_wing_r")):
        wb = b.bone(name)
        wing(lambda bm, role, m=None, **kw: b.add(bm, role, wb, at=name, local=m, **kw), s)
        # The bracket that carries it.
        add(vm.tube([(.030 * s, .560, -.150), (.075 * s, .572, -.176), (.105 * s, .570, -.180)], .016, 7), STEEL)

    # The wedge tail, from under the belt.
    t = b.bone("_tail")
    ta = lambda bm, role, m=None, **kw: b.add(bm, role, t, at="_tail", local=m, **kw)
    ta(k.block(.150, .044, .036, .008), DARK, tr(0, 0, -.004), flat=True)
    for i, (a, l) in enumerate(((-26, .27), (26, .27), (-13, .335), (13, .335), (0, .39))):
        f = feather(l, .086, .011, -.030)
        ta(vm.moved(f, vm.scl(-1 if a < 0 else 1, 1, 1)), MARK, tr(-.026 * a / 13, -.008, -.010 - .006 * i) @ rot(y=180) @ rot(x=-24 + abs(a) * .1) @ rot(z=a), color=plume(l))


def wing(add, s):
    """A folded wing in its joint's space: the arm runs up and out to the
    wrist, long feathers hang from it down behind her. s: 1 left, -1 right."""
    wrist = Vector((.112 * s, .110, -.050))
    base = Vector((0, 0, 0))

    def hang(p, l, w, tilt, fan, yaw, role=MARK, **kw):
        f = feather(l, w, .012, .035 * l)
        # The leading edge faces away from the spine.
        f = vm.moved(f, vm.scl(-s, 1, 1))
        add(f, role, tr(*p) @ rot(y=180 - yaw * s) @ rot(x=-tilt) @ rot(z=-fan * s), **kw)
    # Primaries: the outermost is the longest and lies on the bottom.
    for i in range(6):
        t = i / 5
        l = lerp(.80, .50, t)
        p = wrist.lerp(base, t * .95) + Vector((0, -.01, .010 - .0085 * i))
        hang(p, l, .098, lerp(13, 17, t), lerp(3, -5, t), 26, color=plume(l, start=.42))
    # Coverts: two shorter rows over them.
    for r, (n, l, z, hi) in enumerate(((5, .34, -.052, "6E5FB0"), (4, .20, -.066, "AEB9C4"))):
        for i in range(n):
            t = i / (n - 1)
            p = wrist.lerp(base, t * .92) + Vector((0, .012, z + .014 - .006 * i))
            hang(p, l * lerp(1.0, .82, t), .088, 14, lerp(5, -4, t), 26, color=plume(l, high=hi, start=.05))
    # The arm: a grey spar with the team light along its top, a wrist joint.
    d = wrist - base
    pts = [base - d * .10, base.lerp(wrist, .5) + Vector((0, .012, 0)), wrist + d * .10]
    add(k.bevel(k.sweep(pts, (0, 0, 1), [k.chamfered(.062, .040, .010), k.chamfered(.070, .046, .012), k.chamfered(.054, .036, .010)]), .004), PAINT, color=flat(GREY), flat=True)
    n = Vector((-d.y * s, d.x * s, 0)).normalized()
    add(k.sweep([p + n * .024 for p in (base + d * .10, base.lerp(wrist, .5) + Vector((0, .013, 0)), wrist - d * .05)], (0, 0, 1), k.chamfered(.026, .014, .003)), "team", ao=False, flat=True)
    j = tr(*wrist) @ rot(x=90)
    add(vm.cylinder(.034, .034, .078, 14, .006), STEEL, j @ tr(0, -.039, 0))
    add(vm.cylinder(.017, .017, .088, 10, .004), DARK_S, j @ tr(0, -.044, 0))
    add(vm.cylinder(.030, .030, .070, 12, .006), DARK_S, rot(x=90) @ tr(0, -.035, 0))


def scout(b, torso):
    """The ninth drone, awake, on a perch over her left shoulder."""
    sb = b.bone("_scout")
    b.add(vm.tube([(.108, .672, -.060), (.160, .690, -.030), (.202, .694, -.002)], .0100, 6), STEEL, torso, at="torso")
    b.add(vm.tube([(.202, .694, -.030), (.202, .696, .034)], .0125, 7), DARK_S, torso, at="torso")
    add = lambda bm, role, m=None, **kw: b.add(bm, role, sb, at="_scout", local=m, **kw)
    # Body, breast plate and head.
    add(vm.moved(vm.ellipsoid(.034, .052, .038, 12, 8), rot(x=26)), PAINT, tr(0, .064, -.004), color=k.fade("8797A0", "C6D0D4", -.04, .04, 1))
    add(vm.ellipsoid(.030, .029, .033, 12, 8), MARK, tr(0, .122, .022), color=flat("55489A"))
    e = tr(0, .126, .048)
    add(vm.torus(.0165, .0055, 12, 4), STEEL, e @ rot(x=90))
    add(vm.ellipsoid(.0140, .0140, .010, 10, 5), EYE, e, ao=False)
    add(hard(k.shard([(-.012, .106, .046), (.012, .106, .046), (0, .112, .056), (0, .096, .088)], 0)), STEEL)
    for s in (-1, 1):
        f = vm.moved(feather(.135, .050, .009, -.010), vm.scl(s, 1, 1))
        add(f, MARK, tr(.030 * s, .098, -.006) @ rot(y=90 * s) @ rot(z=36 * s) @ rot(x=4), color=plume(.135))
        add(vm.tube([(.013 * s, .030, .002), (.014 * s, .010, .006), (.014 * s, .004, .020)], .005, 5), STEEL)
    for a in (-14, 14, 0):
        add(feather(.095, .036, .008, 0), MARK, tr(0, .040, -.030) @ rot(y=180) @ rot(x=-52) @ rot(z=a), color=plume(.095, start=0))


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.45, -.82)
    knee = vm.split(thigh, shin, -.45, .13)
    add = lambda bm, role, w, local=None, **kw: b.add(bm, role, w, at=name, local=local, **kw)
    rings = [(.060, .082, .098), (-.070, .088, .102), (-.180, .080, .092), (-.280, .070, .080), (-.360, .064, .073), (-.450, .060, .068),
             (-.520, .063, .071), (-.580, .066, .074), (-.660, .058, .064)]
    add(vm.loft([(y, x, z, 2.3) for y, x, z in rings], 12, cap0=.4, cap1=None), SUIT, knee)
    k.boot(b, name, shin, -.90, PAINT.replace("FFFFFF", "2C273E"), w=.86, length=.88, top=.30, shaft=1.10, segs=14)
    add(vm.band(-.626, -.590, .084, .088, 2.2, .020, 14), MARK, shin, color=flat("4A4376"))
    # Talons: three claws over the toe and a spur behind.
    f = -.90
    for x in (-.034, 0, .034):
        add(vm.tube([(x, f + .060, .118), (x * 1.15, f + .056, .156), (x * 1.25, f + .034, .188), (x * 1.25, f + .006, .204)], .012, 6, [.013, .0145, .010, .002]), STEEL, shin)
    add(vm.tube([(0, f + .080, -.064), (0, f + .070, -.098), (0, f + .030, -.118)], .010, 6, [.012, .009, .002]), STEEL, shin)
    # Shin: three lapped plates down the front.
    for i in range(3):
        y = -.560 - i * .078
        w = .108 - i * .010
        add(k.shard(k.slate([(-w * .5, .040), (0, .054), (w * .5, .040), (w * .42, -.030), (0, -.066), (-w * .42, -.030)], .020, -.020, shrink=.70), .004), PAINT if i == 0 else MARK, shin,
            tr(0, y, .066 + .003 * i) @ rot(x=-8), flat=True, color=k.fade(GREY_LOW, GREY, -.06, .04, 1))
    # Knee: a dark cup and a small steel beak.
    kb = vm.split(thigh, shin, -.45, .06)
    add(vm.ellipsoid(.058, .066, .034, 12, 8), DARK, kb, tr(0, -.452, .056))
    add(k.shard(k.slate([(-.030, .034), (.030, .034), (.036, .004), (0, -.044), (-.036, .004)], .042, .016, shrink=.62), .004), STEEL, kb, tr(0, -.450, .052), flat=True)
    # Thigh: a folded drone shell in front, three feathers down the outside.
    add(k.shard(k.slate([(-.050, .080), (.050, .080), (.062, .030), (.040, -.070), (0, -.104), (-.040, -.070), (-.062, .030)], .026, -.020, shrink=.74), .005), PAINT, thigh,
        tr(0, -.200, .088) @ rot(x=-6), flat=True, color=k.fade(GREY_LOW, GREY, -.10, .06, 1))
    add(k.block(.050, .010, .012, .003), DARK_S, thigh, tr(0, -.176, .115) @ rot(x=-6))
    add(k.block(.036, .010, .012, .003), DARK_S, thigh, tr(0, -.200, .118) @ rot(x=-6))
    for i, (z, l) in enumerate(((-.046, .25), (.040, .22), (-.004, .285))):
        fe = vm.moved(feather(l, .078, .010, -.020), vm.scl(side, 1, 1))
        add(fe, MARK, thigh, tr((.090 + .005 * i) * side, -.060, z) @ rot(y=90 * side) @ rot(x=3) @ rot(z=(-5, 5, 0)[i] * side), color=plume(l))
    add(vm.band(-.118, -.092, .098, .112, 2.3, .012, 14), DARK_S, thigh)


def arm(b, name, side, blade):
    upper, fore = b.arm(name, -.28)
    elbow = vm.split(upper, fore, -.28, .12)
    add = lambda bm, role, w, local=None, **kw: b.add(bm, role, w, at=name, local=local, **kw)
    rings = [(.046, .046), (.022, .064), (-.080, .062), (-.170, .056), (-.225, .053), (-.250, .057), (-.280, .051), (-.310, .056), (-.340, .050), (-.440, .047)]
    add(vm.loft([(y, r, r, 2.1) for y, r in rings], 12, cap0=.6, cap1=None), SUIT, elbow)
    # Shoulder: a grey cap over a fan of dark feathers.
    for i, a in enumerate((-64, 64, -32, 32, 0)):
        l = (.150, .150, .185, .185, .215)[i]
        fe = vm.moved(feather(l, .070, .010, .010), vm.scl(side, 1, 1))
        r = math.radians(a)
        add(fe, MARK, upper, tr(side * math.cos(r) * .068, .022, math.sin(r) * .068) @ rot(y=(90 - a) * side) @ rot(x=-9), color=plume(l))
    g = []
    for i in range(12):
        a = math.radians(lerp(-104, 104, i / 11))
        g.append([(side * math.cos(a) * r, y, math.sin(a) * r * 1.05) for r, y in ((.020, .084), (.055, .070), (.080, .034), (.089, -.008), (.083, -.040))])
    add(k.shell(g, .014)[0], PAINT, upper, color=k.fade(GREY_LOW, GREY, -.05, .06, 1))
    add(vm.tube([c[-1] for c in g], .0065, 5), "team", upper, ao=False)
    add(vm.band(-.236, -.212, .064, .064, 2.1, .012, 14), DARK_S, upper)

    # Bracer: a dark gauntlet with grey plates and the sheath in front.
    hy = (b.mat(name).inverted() @ b.mat("hand_l" if side > 0 else "hand_r").translation).y
    add(vm.loft([(-.345, .062, .062, 2.3), (-.365, .066, .066, 2.3), (-.500, .052, .052, 2.3), (-.520, .046, .048, 2.3)], 14, cap0=0, cap1=0), PAINT, fore, color=flat("2C273E"))
    for i in range(3):
        y = -.375 - i * .044
        w = .084 - i * .008
        add(k.shard(k.slate([(-w * .5, .026), (w * .5, .026), (w * .5, -.008), (0, -.034), (-w * .5, -.008)], .012, -.012, shrink=.74), .003), MARK, fore,
            tr(side * (.066 - .005 * i), y, 0) @ rot(y=90 * side) @ rot(x=-6), flat=True, color=k.fade(GREY_LOW, GREY, -.03, .02, 1))
    add(k.shard(k.slate([(-.026, .080), (.026, .080), (.026, -.066), (.016, -.082), (-.016, -.082), (-.026, -.066)], .026, -.020, shrink=.72), .004), STEEL, fore, tr(0, -.405, .070), flat=True)
    add(k.bar(.010, .086, .008), CORAL, fore, tr(0, -.400, .096), ao=False)
    add(vm.loft([(-.505, .044, .046, 2.2), (hy + .030, .036, .040, 2.2)], 12, cap0=0, cap1=None), DARK_S, fore)
    add(k.open_hand(side, 1.35, 1.06), DARK, fore, tr(0, hy + .030, 0))

    # The blade. Its space: +Y toward the hand, -Z out; the script stretches Y.
    bb = b.bone(blade)
    out = [(-.004, -.030), (.014, -.030), (.014, .170), (.004, .262), (-.018, .150), (-.020, 0)]
    m = rot(y=90)
    b.add(hard(vm.slab(out, .013, .003, 1), 20), "rgb:C9D0DE+metal", bb, at=blade, local=tr(0, 0, -.022) @ m)
    b.add(vm.slab([(.012, .0), (.022, .012), (.022, .176), (.004, .278), (.006, .240), (.013, .165)], .009, 0), CORAL, bb, at=blade, local=tr(0, 0, -.022) @ m, ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    rig(b, hips, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1, "_blades[0]")
    arm(b, "arm_r", -1, "_blades[1]")
    head(b, torso)
    scout(b, torso)
