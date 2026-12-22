"""Corona, solar physicist (Mage, Scions of Time): the lamplighter who bottled a flare.

Made by Opus 5.6 (Dec 2026): a wheat-gold wool coat, split at the front and
flaring to a wide hem worked with coronal loops above its line of light; a
charcoal mantle cut in flame points, a sun sewn on its back; a deep hood with
a long weighted tip, and in its shadow a sealed black faceplate where a small
sun rises over one bright slit. At the left hip hangs a ring of sun filters,
at the right her logbook. The right hand holds an iron gimbal ring wound with
copper; inside it floats the lantern, a magnetic bottle with the flare in it.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

CLOTH = "rgb:FFFFFF+ink"    # painted per vertex: cloth, leather, iron
PLAIN = "rgb:FFFFFF"        # the same without an outline: linings, small marks
METAL = "rgb:FFFFFF+metal"

WHEAT, WHEAT_DK = "F3BE58", "A3601F"
CHAR, CHAR_DK, SOOT = "4C3B52", "2C2233", "15121D"
CREAM, SAFFRON = "FFF0CC", "E0902F"
BRASS, COPPER, IRON = "E0AA48", "CC7238", "3A3546"
LEATHER, LEATHER_DK = "5C3A28", "38241C"
GLOVE, WRAP = "8A5736", "D8C3A0"

FLOOR = -.95  # in hip and leg space
KNEE, ANKLE = -.47, FLOOR + .075
BODY = k.Skin([(.75, .085, .080), (.715, .150, .108), (.66, .198, .128), (.56, .200, .138), (.42, .182, .130), (.30, .162, .118), (.18, .160, .116),
               (.04, .172, .124)], 2.6)


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def disc_at(p, n):
    """Lays a piece built standing on +Y flat against a surface."""
    return k.place(p, n) @ rot(x=90)


# ------------------------------------------------------------------ hood and helmet
# The hood is a stack of arches from the lip to the nape: z, half width, height
# over and under the middle, and how far the top leans forward.
LIP = [(.020, .098, .122, .112, .0), (.075, .108, .140, .125, .014), (.110, .119, .158, .138, .030), (.126, .132, .173, .150, .036)]
HOOD = [(.126, .132, .173, .150, .036), (.112, .146, .188, .160, .033), (.084, .147, .191, .160, .024), (.035, .166, .214, .166, .010), (-.030, .177, .236, .168, .0),
        (-.090, .168, .250, .164, .0), (-.140, .134, .238, .150, .0), (-.175, .078, .190, .110, .0)]


def arch(ring, th, fold=0.0):
    z, w, up, dn, lean = ring
    s, c = math.sin(th), math.cos(th)
    f = 1 + fold * (.028 * math.cos(th * 7) + .018 * math.cos(th * 4 + 1))
    y = up * c * (1 + .15 * max(0, 1 - abs(s) * 1.5) ** 1.3) if c > 0 else dn * c
    return Vector((w * s * f, y * f, z + lean * c))


def hood_at(deg, v, lift=0.0):
    """A point on the hood: angle from the crown (+ to her left), v along HOOD."""
    def at(d, u):
        u = max(0, min(len(HOOD) - 1.001, u))
        i = int(u)
        r = [lerp(a, b, u - i) for a, b in zip(HOOD[i], HOOD[i + 1])]
        return arch(r, math.radians(d), smoothstep(1.5, 4, u))
    p = at(deg, v)
    n = (at(deg + 2, v) - at(deg - 2, v)).cross(at(deg, v + .05) - at(deg, v - .05)).normalized()
    if n.dot(p - Vector((0, 0, p.z))) < 0:
        n = -n
    return p + n * lift, n


def rings_mesh(loops, close_end):
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in r] for r in loops]
    m = len(vs[0])
    for a, b in zip(vs, vs[1:]):
        for i in range(m):
            bm.faces.new((a[i], a[(i + 1) % m], b[(i + 1) % m], b[i]))
    if close_end:
        bm.faces.new(vs[-1])
    bm.normal_update()
    return bm


def facing(bm, out):
    """Turns an open tube's faces away from (or toward) the Z axis."""
    s = sum(f.normal.dot(Vector((f.calc_center_median().x, f.calc_center_median().y, 0))) * f.calc_area() for f in bm.faces)
    if (s > 0) != out:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def head(b):
    h, tip = b.bone("head"), b.bone("_hood_tip")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, h, at="head", local=local, **kw)
    m = 30
    ths = [2 * math.pi * i / m for i in range(m)]
    fine = []
    for i in range(len(HOOD) - 1):
        fine += [(i + t) for t in ((0,) if i in (0, 1) else (0, .5))]
    fine.append(len(HOOD) - 1.001)
    loops = [[hood_at(math.degrees(t), v)[0] for t in ths] for v in fine]
    add(facing(rings_mesh(loops, True), True), CLOTH, color=k.fade(WHEAT_DK, WHEAT, -.20, .06, 1))
    add(facing(rings_mesh([[arch(r, t) for t in ths] for r in LIP], False), False), PLAIN,
        color=lambda co: tuple(k.srgb(CHAR_DK) + (k.srgb(SAFFRON) - k.srgb(CHAR_DK)) * smoothstep(.055, .120, co[2])))
    # Brass piping behind the lip, the crown seam, and rays sewn round the face.
    add(k.sweep([hood_at(360 * i / 40, 1.5, .002)[0] for i in range(40)], (0, 0, 1), k.ring_pts(.0075, .0075, 5), close=True), METAL, color=flat(BRASS))
    pts = [hood_at(0, v, .002) for v in (1.6, 2.4, 3.2, 4.0, 4.8, 5.4)]
    add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .013, .010), PLAIN, color=flat(WHEAT_DK))
    for i in range(1, 7):
        ln = 1.9 if i % 2 else 1.1
        for s in (-1, 1):
            d = s * 19 * i
            pts = [hood_at(d, lerp(1.75, 1.75 + ln, t), .003) for t in (0, .5, 1)]
            add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .02, .009, [.020, .012, .002]), METAL, color=flat(BRASS))
    # The long tip, folded back over itself, a brass weight at the end.
    tail = [(0, .130, -.060), (0, .172, -.112), (0, .184, -.166), (0, .160, -.214), (0, .112, -.246), (0, .048, -.266), (0, -.020, -.278), (0, -.080, -.284)]

    def rule(co):
        t = smoothstep(-.15, -.235, co[2])
        return {h: 1 - t, tip: t}
    b.add(vm.tube(tail, .05, 10, [.118, .104, .082, .062, .048, .038, .030, .022]), CLOTH, rule, at="head", color=k.fade(WHEAT_DK, WHEAT, -.08, .12, 1))
    b.add(vm.torus(.026, .0075, 12, 5), METAL, tip, at="head", local=tr(0, -.074, -.284), color=flat(BRASS))
    b.add(vm.lathe([(.0, -.075), (.010, -.066), (.022, -.036), (.018, -.012), (.010, 0)], 10), METAL, tip, at="head", local=tr(0, -.082, -.284), color=flat(BRASS))

    # The sealed helmet in the hood's shadow.
    add(vm.ellipsoid(.106, .132, .104, 24, 16), PLAIN, tr(0, -.002, .006), color=lambda co: tuple(k.srgb(SOOT) * (1 + .9 * smoothstep(.02, .12, co[1]))), ao=False)
    add(vm.loft([(-.24, .070, .066, 2), (-.10, .074, .072, 2)], 14), PLAIN, color=flat(SOOT))

    def face(x, y, lift=0.0):
        z = .104 * math.sqrt(max(0, 1 - (x / .106) ** 2 - ((y + .002) / .132) ** 2)) + .006
        n = Vector((x / .106 ** 2, (y + .002) / .132 ** 2, (z - .006) / .104 ** 2)).normalized()
        return Vector((x, y, z)) + n * lift, n
    # One narrow slit, a small sun standing half risen on it.
    xs = [-.086 + .172 * i / 12 for i in range(13)]
    pts = [face(x, .020 - .019 * (x / .086) ** 2, .005) for x in xs]  # bowed like a world's edge
    add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .02, .008, [.022 * (1 - .8 * abs(x / .086) ** 2.2) for x in xs]), "core", ao=False)
    g = [[tuple(face(.030 * math.cos(math.pi * i / 10) * q, .027 + .030 * math.sin(math.pi * i / 10) * q, .005)[0]) for q in (.02, 1)] for i in range(11)]
    add(k.shell(g, .006)[0], "core", ao=False)
    for a, r1 in ((90, .066), (58, .058), (122, .058)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        pts = [face(c * r, .027 + s * r, .005) for r in (.040, r1)]
        add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .006, .006, [.008, .004]), "core", ao=False)
    # A brass frame round the faceplate and breather slots under the slit.
    add(k.sweep([face(.092 * math.sin(2 * math.pi * i / 32), -.002 + .114 * math.cos(2 * math.pi * i / 32), .002)[0] for i in range(32)], (0, 0, 1), k.ring_pts(.006, .006, 5), close=True),
        METAL, color=flat(BRASS))
    for x, ln in ((-.028, .024), (-.014, .032), (0, .036), (.014, .032), (.028, .024)):
        p, n = face(x, -.060, .002)
        add(k.bar(.0062, ln, .008), METAL, k.place(p, n), color=flat(BRASS), flat=True)


# ------------------------------------------------------------------ mantle

def mantle_pt(deg, t, lift=0.0):
    """The mantle at an angle from the front, from the neck (t 0) to its flame points (t 1)."""
    a = math.radians(deg)
    side = abs(math.sin(a)) ** 1.5
    back = (1 - math.cos(a)) / 2
    q = smoothstep(.0, 1, t) * .35 + .65 * t ** .62
    rx, rz = lerp(.128, .292, q), lerp(.120, .196 + .012 * back, q)
    drop = lerp(.285 + .055 * back, .088, smoothstep(.45, .92, side))
    wave = abs(math.sin(math.radians(deg * 7)))
    y = .778 - drop * t ** 1.45 - .040 * wave ** 1.4 * smoothstep(.62, 1, t) * lerp(1, .5, side)
    f = 1 + .030 * t * math.cos(math.radians(deg * 14))
    n = Vector((math.sin(a) / rx, .15, math.cos(a) / rz)).normalized()
    return Vector((rx * f * math.sin(a), y, rz * f * math.cos(a))) + n * lift, n


def mantle(b):
    torso = b.bone("torso")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, torso, at="torso", local=local, **kw)
    cols = 56
    degs = [lerp(1.6, 358.4, i / cols) for i in range(cols + 1)]
    rows = [[mantle_pt(d, t)[0] for t in (0, .18, .40, .64, .84, 1)] for d in degs]
    out, _ = k.shell(rows, .010)
    add(out, CLOTH, color=k.fade(CHAR_DK, CHAR, .46, .72, 1))
    _, lining = k.shell([[r[j] for j in (0, 3, 5)] for r in rows[::2]], .011)
    add(lining, PLAIN, color=flat(SAFFRON))
    add(k.sweep([r[-1] for r in rows], (0, 1, 0), k.ring_pts(.0085, .0070, 5)), METAL, color=flat(BRASS))
    for r in (rows[0], rows[-1]):
        add(vm.tube(r[1:], .006, 5), METAL, color=flat(BRASS))
    # A rolled collar, wide of the helmet.
    add(k.sweep([(.150 * math.sin(2 * math.pi * i / 28), .772 + .010 * math.cos(2 * math.pi * i / 28 + math.pi), .140 * math.cos(2 * math.pi * i / 28)) for i in range(28)], (0, 1, 0),
                k.ring_pts(.030, .024, 8), close=True), CLOTH, color=flat(CHAR))
    # A flame sewn up from each point, front and back.
    for i in range(14):
        d = (i + .5) * 180 / 7
        if min(abs(d - x) for x in (0, 90, 180, 270, 360)) < 20:
            continue
        pts = [mantle_pt(d, t, .004) for t in (.92, .80, .62)]
        add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .02, .009, [.026, .018, .002]), PLAIN, color=flat(SAFFRON))
    # The sun brooch at the throat: her color, in eight brass rays.
    p, n = mantle_pt(0, .52, .012)
    m = k.place(p, (0, .28, 1))
    add(vm.lathe([(.030, -.010), (.042, -.008), (.043, .006), (.033, .012)], 18), METAL, m @ rot(x=90), color=flat(BRASS))
    add(vm.ellipsoid(.031, .014, .031, 14, 6), "tint", m @ tr(0, 0, .008) @ rot(x=90), ao=False)
    for i in range(8):
        add(vm.slab([(-.010, 0), (.010, 0), (0, .036 if i % 2 == 0 else .024)], .012, 0), METAL, m @ rot(z=45 * i) @ tr(0, .040, 0), color=flat(BRASS), flat=True)
    # The great sun on the back: a team light in a brass ring, long wavering rays.
    p, n = mantle_pt(180, .60, .010)
    m = k.place(p, (0, .30, -1))
    add(vm.lathe([(.036, -.010), (.054, -.010), (.056, .005), (.046, .012), (.036, .008)], 24), METAL, m @ rot(x=90), color=flat(BRASS))
    add(vm.ellipsoid(.038, .012, .038, 16, 6), "team", m @ tr(0, 0, .008) @ rot(x=90), ao=False)
    for i in range(14):
        a = 360 * i / 14
        ln = .062 if i % 2 == 0 else .040
        w = .011
        blade = [(-w, 0), (w, 0), (w * .4 + .006, ln * .45), (0, ln), (-w * .8 + .006, ln * .45)]
        add(vm.slab(blade, .011, 0), METAL, m @ rot(z=a) @ tr(0, .058, -.002), color=flat(BRASS if i % 2 == 0 else SAFFRON), flat=True)


# ------------------------------------------------------------------ coat

TOP, HEM = .275, -.795


def skirt_r(y):
    t = smoothstep(TOP + .10, HEM - .10, y) * .55 + .45 * ((TOP - y) / (TOP - HEM))
    return lerp(.166, .470, t), lerp(.122, .455, t)


def skirt_pt(deg, y, lift=0.0):
    """A point on the coat's skirt (hip space) at an angle from the front."""
    rx, rz = skirt_r(y)
    a = math.radians(deg)
    f = 1 + .058 * smoothstep(.12, -.62, y) * (math.cos(a * 12) + .30 * math.cos(a * 5 + .7))
    n = Vector((math.sin(a) / rx, .12, math.cos(a) / rz)).normalized()
    return Vector((rx * f * math.sin(a), y, rz * f * math.cos(a) - .012)) + n * lift, n


def edge_deg(y):
    """Half the front opening at a height."""
    return 2.0 + 21 * smoothstep(.16, HEM - .1, y)


def coat(b):
    hips, torso, flare = b.bone("hips"), b.bone("torso"), b.bone("_coat")
    thighs = [b.leg(q, KNEE, ANKLE)[0] for q in ("leg_l", "leg_r")]
    waist = vm.split(torso, hips, .15, .16)

    def add(bm, role, w=waist, local=None, **kw):
        b.add(bm, role, w, at="torso", local=local, **kw)
    add(BODY.mesh(30), CLOTH, color=k.fade(WHEAT_DK, WHEAT, .02, .34, 1))
    # Double-breasted: a lapped front edge with four brass buttons a side, back seams.
    add(vm.tube([BODY.on(x, y, .003)[0] for x, y in ((.070, .52), (.060, .44), (.050, .36), (.046, .28))], .0065, 5), PLAIN, color=flat(WHEAT_DK))
    for s in (-1, 1):
        for y in (.475, .425, .375):
            p, n = BODY.on(s * .034, y, .006)
            add(vm.cylinder(.0125, .010, .008, 9), METAL, local=disc_at(p, n), color=flat(BRASS))
        add(vm.tube([BODY.around(s * a, y, .002)[0] for a, y in ((146, .52), (154, .44), (158, .36), (158, .28))], .0048, 4), PLAIN, color=flat(WHEAT_DK))
        add(vm.tube([BODY.around(s * a, y, .002)[0] for a, y in ((66, .56), (62, .46), (62, .36), (64, .28))], .0048, 4), PLAIN, color=flat(WHEAT_DK))

    # Belt: a team light all the way round between brass rails, and its buckle.
    add(vm.band(.268, .326, .194, .148, 2.6, .024, 30), "team", ao=False)
    for y in (.260, .334):
        add(vm.band(y - .008, y + .008, .197, .151, 2.6, .028, 30), METAL, color=flat(BRASS))
    p, n = BODY.on(0, .297, .034)
    m = k.place(p, n)
    add(vm.lathe([(.022, -.008), (.044, -.008), (.046, .006), (.036, .014), (.022, .010)], 16, False, False), METAL, local=m @ rot(x=90), color=flat(BRASS))
    add(vm.ellipsoid(.024, .010, .024, 12, 5), PLAIN, local=m @ rot(x=90), color=flat(SOOT))

    # The skirt hangs from the waist and flares with the coat node below it.
    def rule(co):
        up = smoothstep(.0, .28, co[1])
        low = (1 - up) * smoothstep(.19, -.32, co[1])
        # The front panels give way to a knee coming forward.
        a = abs(math.atan2(co[0], co[2]))
        knee = .5 * low * smoothstep(.02, -.40, co[1]) * smoothstep(1.35, .55, a)
        out = {torso: up, flare: low - knee, hips: 1 - up - low, thighs[co[0] < 0]: knee}
        w = sorted(out.items(), key=lambda q: -q[1])
        return {q: x for q, x in w if x > 0}

    def add(bm, role, local=None, **kw):  # noqa: F811
        b.add(bm, role, rule, at="hips", local=local, **kw)
    cols, ys = 60, [TOP, .20, .11, .0, -.12, -.25, -.39, -.53, -.67, HEM]

    def around(u, y, lift=0.0, inset=0.0):
        e = edge_deg(y) + inset
        return skirt_pt(lerp(e, 360 - e, u), y, lift)
    rows = [[around(i / cols, y)[0] for y in ys] for i in range(cols + 1)]
    add(k.shell(rows, .013)[0], CLOTH, color=k.fade(WHEAT_DK, WHEAT, HEM, -.30, 1))
    add(k.shell([[r[j] for j in (0, 1, 2, 3, 4, 5, 7, 9)] for r in rows[::2]], .014)[1], PLAIN, color=k.fade(SAFFRON, LEATHER_DK, HEM, -.35, 1))
    # Its line of light at the hem, brass up the two front edges.
    hem = [around(i / 60, HEM + .010, .002)[0] for i in range(61)]
    add(k.sweep(hem, (0, 1, 0), [(.016, -.012), (.016, .007), (-.016, .007), (-.016, -.012)]), "tint", ao=False)
    for u in (0, 1):
        add(vm.tube([around(u, y, .004)[0] for y in [.255] + ys[1:-1] + [HEM + .03]], .0085, 5), METAL, color=flat(BRASS))
    # Coronal loops: arches of brass thread standing on the hem, a small one inside each.
    n_loops = 13
    for i in range(n_loops):
        u = (i + .5) / n_loops
        big = i % 2 == 0
        for hgt, w, role_c, r in ((.235 if big else .150, .029 if big else .024, BRASS, .0068), (.120 if big else .070, .014, SAFFRON, .0058)):
            pts = []
            for j in range(8):
                a = math.pi * j / 7
                y = HEM + .040 + hgt * math.sin(a) ** .85
                pts.append(around(u + w * math.cos(a) * (1.05 if j in (0, 7) else 1), y, .003)[0])
            add(vm.tube(pts, r, 3), METAL if role_c == BRASS else PLAIN, color=flat(role_c))
    add(vm.tube([around(lerp(.004, .996, i / 60), HEM + .044, .003)[0] for i in range(61)], .0055, 3), METAL, color=flat(BRASS))
    # Long seams from the belt, fading out over the folds.
    for d in (45, 105, 165, 195, 255, 315):
        pts = [skirt_pt(d, y, .002) for y in (.24, .12, -.02, -.18, -.34)]
        add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .01, .008, [.010, .012, .011, .008, .002]), PLAIN, color=flat(WHEAT_DK))


# ------------------------------------------------------------------ what she carries

def filters(b):
    """Three sun filters of tinted glass on a brass ring, at the front of the left hip."""
    f = b.bone("_filters")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, f, at="_filters", local=local, **kw)
    o = tr(.016, 0, .022) @ rot(y=36) @ rot(x=-9)
    add(vm.torus(.030, .0055, 16, 5), METAL, o @ tr(0, -.034, .014) @ rot(x=90), color=flat(BRASS))
    add(vm.tube([(0, .050, .008), (.010, .020, .022), (.022, -.008, .034)], .007, 5), PLAIN, color=flat(LEATHER_DK))
    for i, (a, glass) in enumerate(((-34, "2B2140"), (30, "B8322B"), (-2, "F39A2C"))):
        m = o @ tr(0, -.040, .004 + .013 * i) @ rot(z=a) @ tr(0, -.078, 0)
        add(vm.lathe([(.040, -.006), (.050, -.006), (.050, .006), (.040, .006)], 18, False, False), METAL, m @ rot(x=90), color=flat(BRASS))
        add(vm.cylinder(.042, .042, .007, 16), PLAIN, m @ rot(x=90) @ tr(0, -.0035, 0), color=flat(glass), ao=False)
        add(k.bar(.013, .034, .007), METAL, m @ tr(0, .058, 0), color=flat(BRASS), flat=True)


def logbook(b):
    """Her flare log: a thick strapped book, hung from the belt at the right."""
    f = b.bone("_logbook")
    m = rot(y=-94) @ tr(0, -.110, .034)

    def add(bm, role, local=None, **kw):
        b.add(bm, role, f, at="_logbook", local=local, **kw)
    for z in (-.026, .026):
        add(k.block(.112, .150, .009, .003), CLOTH, m @ tr(0, 0, z), color=flat(LEATHER), flat=True)
    add(k.block(.010, .150, .058, .003), CLOTH, m @ tr(-.055, 0, 0), color=flat(LEATHER_DK), flat=True)
    add(k.bar(.102, .138, .044), PLAIN, m @ tr(.002, 0, 0), color=flat(CREAM), flat=True)
    add(k.block(.020, .156, .066, .003), PLAIN, m @ tr(.024, 0, 0), color=flat(LEATHER_DK), flat=True)
    add(vm.cylinder(.021, .021, .006, 12), METAL, m @ tr(-.016, .006, .030) @ rot(x=90), color=flat(BRASS))
    for i in range(8):
        add(vm.slab([(-.005, 0), (.005, 0), (0, .016)], .006, 0), METAL, m @ tr(-.016, .006, .033) @ rot(z=45 * i) @ tr(0, .023, 0), color=flat(BRASS), flat=True)
    for x in (-.030, .030):
        add(vm.tube([(-.006, .030, x), (-.024, .000, x), (-.034, -.045, x)], .007, 5), PLAIN, color=flat(LEATHER_DK))


# ------------------------------------------------------------------ limbs

def legs(b):
    for name in ("leg_l", "leg_r"):
        thigh, shin = b.leg(name, KNEE, ANKLE)
        knee = vm.split(thigh, shin, -.47, .14)
        b.add(vm.loft([(.04, .082, .090, 2.2), (-.12, .082, .090, 2.2), (-.32, .072, .078, 2.2), (-.47, .062, .067, 2.2), (-.62, .058, .062, 2.2)], 14, cap0=.5, cap1=None),
              CLOTH, knee, at=name, color=flat(CHAR_DK))
        k.boot(b, name, shin, FLOOR, CLOTH, sole=CLOTH, w=.86, length=.92, top=.36, shaft=.92, segs=14)
        for q in b.pieces[-2:]:
            q["color"] = flat(LEATHER)
        b.pieces[-1]["color"] = flat(SOOT)
        b.add(vm.sphere_patch(.067, -85, 85, 3, 80, 9, 4, ry=.048, rz=.080, center=(0, FLOOR + .022, .090)), METAL, shin, at=name, color=flat(BRASS))
        b.add(vm.band(FLOOR + .335, FLOOR + .365, .078, .082, 2.2, .014, 14), METAL, shin, at=name, color=flat(BRASS))


def arms(b):
    for s in (-1, 1):
        name, hand = ("arm_l", "hand_l") if s > 0 else ("arm_r", "hand_r")
        if s > 0:
            upper, fore = b.arm(name, -.31)
            elbow = vm.split(upper, fore, -.31, .12)
        else:  # the lantern arm never bends at the elbow
            upper = fore = elbow = b.bone(name)

        def add(bm, role, w=fore, local=None, **kw):
            b.add(bm, role, w, at=name, local=local, **kw)
        add(vm.loft([(.045, .040, .040, 2), (.02, .068, .070, 2), (-.05, .075, .077, 2), (-.15, .068, .070, 2), (-.25, .060, .062, 2), (-.31, .058, .060, 2), (-.38, .058, .060, 2)],
                    16, cap0=.5, cap1=None), CLOTH, elbow, color=k.fade(WHEAT_DK, WHEAT, -.40, -.16, 1))
        add(vm.band(-.182, -.150, .0755, .0775, 2, .016, 18), "team", upper, ao=False)
        for y in (-.192, -.140):
            add(vm.band(y - .006, y + .006, .077, .079, 2, .018, 18), METAL, upper, color=flat(BRASS))
        # The bell of the sleeve: folds from the elbow, trailing behind the wrist.
        ys = (-.275, -.33, -.39, -.45, -.505) if s > 0 else (-.235, -.28, -.33, -.385, -.440)  # clear of the lantern hand
        rows = []
        for i in range(19):
            a = 2 * math.pi * i / 18 + math.pi
            back = max(0, -math.cos(a)) ** 1.6
            row = []
            for j, y in enumerate(ys):
                t = j / 4
                r = lerp(.063, .098, t ** 1.2) * (1 + .060 * t * math.cos(a * 6))
                row.append((math.sin(a) * r, y - .060 * t * t * back, math.cos(a) * r - .085 * t ** 1.6 * back))
            rows.append(row)
        out, lining = k.shell(rows, .008)
        add(out, CLOTH, color=k.fade(WHEAT_DK, WHEAT, -.56, -.33, 1))
        add(lining, PLAIN, color=flat(SAFFRON))
        rim = [Vector(r[-1]) for r in rows[:-1]]
        add(k.sweep(rim, (0, 1, 0), k.ring_pts(.010, .008, 5), close=True), METAL, color=flat(BRASS))
        add(vm.torus(.064, .0075, 16, 5), METAL, local=tr(0, ys[0] - .003, 0), color=flat(BRASS))
        # Loops on the sleeve, the same as at the hem.
        for i in range(6):
            a0 = 2 * math.pi * (i + .5) / 6
            pts = []
            for j in range(7):
                q = math.pi * j / 6
                a = a0 + .36 * math.cos(q)
                t = lerp(.86, .36, math.sin(q) ** .8)
                back = max(0, -math.cos(a)) ** 1.6
                r = lerp(.063, .098, t ** 1.2) * (1 + .060 * t * math.cos(a * 6)) + .003
                y = float(np.interp(t, (0, .25, .5, .75, 1), ys))
                pts.append((math.sin(a) * r, y - .060 * t * t * back, math.cos(a) * r - .085 * t ** 1.6 * back))
            add(vm.tube(pts, .0050, 3), METAL, color=flat(BRASS))
        # Glove: a long leather gauntlet.
        hn = b.bone(hand)
        if s > 0:
            b.add(vm.loft([(.17, .040, .042, 2), (.07, .035, .039, 2), (.015, .028, .034, 2)], 12, cap0=None, cap1=None), CLOTH, hn, at=hand, color=flat(GLOVE))
            b.add(vm.torus(.037, .0075, 12, 5), METAL, hn, at=hand, local=tr(0, .045, 0), color=flat(BRASS))
            b.add(k.open_hand(1, .75, 1.18), CLOTH, hn, at=hand, local=tr(0, .030, 0), color=flat(GLOVE))
            b.add(vm.cylinder(.018, .014, .009, 12), "tint", hn, at=hand, local=tr(.022, -.032, .004) @ rot(z=-90), ao=False)
        else:
            b.add(vm.loft([(.25, .042, .044, 2), (.16, .036, .040, 2), (.105, .030, .040, 2.2)], 12, cap0=None, cap1=None), CLOTH, hn, at=hand, color=flat(GLOVE))
            b.add(vm.torus(.039, .0075, 12, 5), METAL, hn, at=hand, local=tr(0, .150, 0), color=flat(BRASS))
            b.add(k.fist(1, .0175), CLOTH, hn, at=hand, local=tr(0, GRIP, 0), color=flat(GLOVE))


# ------------------------------------------------------------------ the lantern

GRIP = .062
RING = .12 + GRIP  # the gimbal's radius: from the lantern's middle to her fist


def lantern(b):
    hand, lan, sun, arcs = b.bone("hand_r"), b.bone("_lantern"), b.bone("_sun"), b.bone("_arcs")
    # The iron gimbal: it stays in her hand while the lantern floats level inside.
    c = tr(0, -.12, 0)

    def at(deg, r=RING):  # 0 is the grip
        a = math.radians(deg)
        return Vector((0, math.cos(a) * r, math.sin(a) * r))

    def add(bm, role, local=None, **kw):
        b.add(bm, role, hand, at="hand_r", local=c @ local if local else c, **kw)
    add(k.sweep([at(lerp(-108, 108, i / 22)) for i in range(23)], (1, 0, 0),
                [(.013, -.006), (.013, .006), (.007, .011), (-.007, .011), (-.013, .006), (-.013, -.006), (-.007, -.011), (.007, -.011)]), CLOTH, color=flat(IRON), flat=True)
    # The grip: pale cord wound round the iron, right through her fist.
    add(k.sweep([at(lerp(-21, 21, i / 12)) for i in range(13)], (1, 0, 0), [k.ring_pts(q, q, 8) for q in [.0175, .0162] * 6 + [.0175]]), PLAIN, color=flat(WRAP))
    for sg in (-1, 1):
        m = tr(*at(70 * sg)) @ rot(x=70 * sg)  # a copper winding between brass cheeks
        add(vm.loft([(-.034, .020, .018, 3), (.034, .020, .018, 3)], 10, cap0=0, cap1=0), METAL, m @ rot(x=90), color=flat(COPPER))
        for z in (-.037, .037):
            add(k.bar(.050, .046, .007), METAL, m @ tr(0, 0, z), color=flat(BRASS), flat=True)
        # The pole piece at the tip, turned in toward the lantern.
        add(k.block(.034, .034, .026, .004), METAL, tr(*at(110 * sg, RING - .004)) @ rot(x=110 * sg), color=flat(COPPER), flat=True)
        add(k.bar(.042, .040, .010), METAL, tr(*at(22.5 * sg)) @ rot(x=22.5 * sg), color=flat(BRASS), flat=True)

    def add(bm, role, local=None, **kw):  # noqa: F811
        b.add(bm, role, lan, at="_lantern", local=local, **kw)
    # A six-sided cage with an open crown, so the flare shows from above.
    add(vm.lathe([(.050, -.150), (.062, -.142), (.056, -.128), (.102, -.104), (.103, -.092), (.084, -.088)], 6), CLOTH, color=flat(IRON), flat=True)
    add(vm.band(-.100, -.086, .107, .107, 2, .012, 6), METAL, color=flat(BRASS), flat=True)
    add(vm.band(.082, .096, .107, .107, 2, .013, 6), METAL, color=flat(BRASS), flat=True)
    add(vm.torus(.034, .0085, 12, 5), METAL, tr(0, .122, 0), color=flat(BRASS))
    for i in range(6):
        a = math.radians(60 * i + 30)
        x, z = math.sin(a), math.cos(a)
        add(vm.tube([(x * .092, -.092, z * .092), (x * .099, .0, z * .099), (x * .092, .088, z * .092), (x * .070, .110, z * .070), (x * .034, .121, z * .034)], .0065, 4), METAL, color=flat(BRASS))
    for y, r in ((-.078, .072), (-.064, .056)):
        add(vm.torus(r, .0085, 18, 5), METAL, tr(0, y, 0), color=flat(COPPER))
    # The bottled flare: a small sun with loops of fire standing on it.
    b.add(vm.ellipsoid(.074, .074, .074, 18, 12), "var:_sun_mat", sun, at="_sun", ao=False)
    for i, (rx, ry, w) in enumerate(((20, 0, .030), (-35, 72, .024), (15, 144, .028), (-15, 216, .024), (40, 288, .030))):
        pts = [(w * math.cos(math.pi * j / 6), .062 + .034 * math.sin(math.pi * j / 6), 0) for j in range(7)]
        b.add(vm.tube(pts, .0055, 5), "var:_sun_mat", sun, at="_sun", local=rot(y=ry) @ rot(x=90 - rx), ao=False)
    # Its field lines, the cage of Flux Shield: two hoops, each with beads of plasma.
    for i in range(2):
        m = rot(y=40 * i) @ rot(x=60 * i + 30)
        b.add(vm.torus(.205, .0055, 52, 5), "tint", arcs, at="_arcs", local=m, ao=False)
        for j in range(3):
            a = math.radians(120 * j + 50 * i)
            b.add(vm.moved(vm.ellipsoid(.030, .0125, .0125, 8, 6), rot(y=90 - math.degrees(a))), "tint", arcs, at="_arcs", local=m @ tr(.205 * math.cos(a), 0, .205 * math.sin(a)), ao=False)


def build(b: vm.Build):
    coat(b)
    mantle(b)
    legs(b)
    arms(b)
    head(b)
    filters(b)
    logbook(b)
    lantern(b)
