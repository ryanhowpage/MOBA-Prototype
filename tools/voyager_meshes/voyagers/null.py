"""Null, Assassin (Drifters): a slim stalker that never left a name.

Made by Opus 5.6 (Dec 2026): a sealed helmet drawn out to a point behind, its
whole face one black plate with a violet slit (dark until it strikes), a
silver crest with team light along it. A slate suit under cut silver plates, a
row of vertebrae down the back, clawed gloves, pointed boots. A wound cowl
whose two torn tails fade to violet and come apart into shards, as if the dark
were still holding on to them. Two blank pattern tags on the hip, one from
each station. The long blade is hinged to a gauntlet on the right forearm and
steered by a crossbar in the fist, so the hand never holds the blade itself.

It always stands in a crouch, so the legs are built bent (see fold()).
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
PAINT = "rgb:FFFFFF+ink"        # painted per vertex
PLAIN = "rgb:FFFFFF"            # the same without an outline: linings, marks
STEEL = "rgb:FFFFFF+metal+ink"
GLASS = "rgb:FFFFFF+metal"

NIGHT, BLACK = "2E3142", "14141C"
SILVER, GREY = "D3D8E8", "8A92A8"
VIOLET, LILAC, PALE = "7B52C9", "B48CFF", "EBDDFF"
SHROUD, FOLD = "4B3F72", "6552A0"

BODY = k.Skin([(.655, .070, .064), (.61, .118, .088), (.55, .150, .108), (.47, .156, .114), (.38, .138, .106), (.28, .112, .092), (.20, .108, .088), (.12, .122, .094),
               (.04, .136, .100), (-.03, .134, .098), (-.09, .110, .086)], 2.4)
THIGH = k.Skin([(.05, .068, .078), (-.06, .073, .084), (-.17, .066, .076), (-.28, .055, .063), (-.36, .049, .056)], 2.2)
SHIN = k.Skin([(-.34, .050, .057), (-.43, .050, .060), (-.52, .045, .053), (-.62, .037, .042), (-.69, .036, .040)], 2.2)
# A leg is drawn straight (knee and ankle down -Y), then bent at the knee.
KNEE, ANKLE = -.36, -.69
UP = rot(x=-22)                                             # the thigh, tipped forward
DOWN = tr(*(UP @ Vector((0, KNEE, 0)))) @ rot(x=24.2) @ tr(0, -KNEE, 0)    # the shin, back under it


def fold(bm):
    """Bends a straight piece that spans the knee."""
    def fn(co):
        t = smoothstep(KNEE + .05, KNEE - .05, co.y)
        return (UP @ co) * (1 - t) + (DOWN @ co) * t
    return vm.deform(bm, fn)


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def panel(skin, half, center, ys, lift, thick=.012, ridge=0.0, nu=6, back=0.0):
    """An armor plate lying on a Skin: `half` its half width (degrees) at each
    height in `ys`, `center` its middle (one angle or one per height). `ridge`
    lifts the middle into a crease; its border is let down."""
    g = []
    for i in range(nu + 1):
        s = 2 * i / nu - 1
        col = []
        for j, y in enumerate(ys):
            c = center[j] if isinstance(center, (list, tuple)) else center
            col.append(skin.around(back + c + s * half[j], y, lift + ridge * (1 - abs(s)))[0])
        g.append(col)
    m = len(ys) // 2
    c = center[m] if isinstance(center, (list, tuple)) else center
    return sheet(g, skin.around(back + c, ys[m], lift + ridge + .03)[0], thick)


def sheet(g, above, thick):
    """The top and the edges of a grid of points; `above` is over its middle."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in col] for col in g]
    nu, nv = len(g), len(g[0])
    for i in range(nu - 1):
        for j in range(nv - 1):
            bm.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]))
    bm.normal_update()
    mid = vs[nu // 2][nv // 2]
    if mid.normal.dot(Vector(above) - mid.co) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.normal_update()
    low = {v: v.co - v.normal * thick for v in bm.verts}
    for e in [e for e in bm.edges if e.is_boundary]:
        f = e.link_faces[0]
        a, c = next((l.vert, l.link_loop_next.vert) for l in f.loops if l.edge == e)
        bm.faces.new([bm.verts.new(x) for x in (a.co, low[a], low[c], c.co)])
    return bm


# ------------------------------------------------------------------ head

HC = np.array((0, 0, -.01))


def helm_field(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .012, -.006), (.126, .136, .146))
    d = k.su(d, k.ell(q, (0, -.070, .044), (.074, .080, .084)), .06)
    return k.su(d, k.cap(q, (0, .020, -.070), (0, .012, -.250), .092, .018), .06)


def helm(yaw, pitch, lift=0.0):
    p, d = k.on_field(helm_field, HC, yaw, pitch, lift, .34)
    return p


def face_at(deg, r=1.0):
    """The faceplate's outline: broad at the brow, a point at the chin."""
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    if s >= 0:
        return 54 * math.copysign(abs(c) ** .72, c) * r, -2 + 30 * s ** .85 * r
    return 54 * math.copysign(abs(c) ** 1.15, c) * r, -2 - 50 * (-s) ** 1.05 * r


def head(b):
    h = b.bone("head")
    yaws = [-70 + 140 * i / 13 for i in range(14)] + [84, 100, 118, 135, 148, 158, 166, 173, 180, 187, 194, 202, 212, 225, 242, 260, 276]
    pitches = [-74, -60, -48, -36, -25, -14, -4, 5, 12, 18, 24, 31, 40, 52, 66, 80]
    b.add(k.sculpt(helm_field, HC, yaws, pitches, .34), SUIT, h, at="head")
    # The face: one black plate, faintly violet along the brow.
    n = 32
    bm = bmesh.new()
    mid = bm.verts.new(helm(0, -5, .012))
    rings = [[bm.verts.new(helm(*face_at(360 * i / n, r), .012 if r < .95 else .004)) for i in range(n)] for r in (.3, .6, .85, 1.0)]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((mid, rings[0][i], rings[0][j]))
        for a, c in zip(rings, rings[1:]):
            bm.faces.new((a[i], c[i], c[j], a[j]))
    lo, hi = k.srgb("0B0A12"), k.srgb("2E2348")
    b.add(bm, GLASS, h, at="head", ao=False, color=lambda co: tuple(lo + (hi - lo) * smoothstep(.02, .10, co[1])))
    edge = [helm(*face_at(360 * i / 40, 1.03), .004) for i in range(40)]
    b.add(k.sweep(edge, (0, 0, 1), k.ring_pts(.0095, .0085, 6), close=True), STEEL, h, at="head", color=flat(SILVER))
    # The slit, drawn out thin at both ends.
    bm = bmesh.new()
    rows = []
    for i in range(17):
        s = i / 8 - 1
        w = 3.3 * (1 - abs(s) ** 2.6) + .2
        y = 2.5 - 1.5 * abs(s) ** 2
        rows.append([bm.verts.new(helm(46 * s, y + q * w, .0165)) for q in (-1, 0, 1)])
    for a, c in zip(rows, rows[1:]):
        for j in range(2):
            bm.faces.new((a[j], c[j], c[j + 1], a[j + 1]))
    b.add(bm, "var:_slit_mat", h, at="head", ao=False)
    # Shell seams and cut cheek plates that sweep back past the ears.
    for s in (-1, 1):
        g = []
        for i in range(8):
            t = i / 7
            y0, y1 = lerp(-40, 0, t ** .8), lerp(-20, 4, t ** .8)
            yaw = lerp(48, 132, t)
            g.append([helm(s * yaw, lerp(y0, y1, j / 3), .010 + .016 * math.sin(math.pi * j / 3) * (1 - t * .6)) for j in range(4)])
        b.add(sheet(g, helm(s * 90, -9, .10), .016), PAINT, h, at="head", color=flat(SILVER))
        pts = [helm(s * lerp(60, 172, i / 9), lerp(26, 10, i / 9), .001) for i in range(10)]
        b.add(vm.tube(pts, .0042, 4), PLAIN, h, at="head", color=flat(BLACK))
        p = helm(s * 92, -3, .026)
        m = tr(*p) @ rot(z=-90 * s)
        b.add(vm.cylinder(.027, .022, .012, 12, .003), PAINT, h, at="head", local=m, color=flat(NIGHT))
        b.add(vm.cylinder(.011, .011, .017, 8, .002), PLAIN, h, at="head", local=m, color=flat(LILAC))
        for i in range(2):      # breather slots beside the chin
            a, c = helm(s * (34 + 9 * i), -52 + 7 * i, .003), helm(s * (40 + 9 * i), -42 + 7 * i, .003)
            b.add(vm.tube([a, c], .0052, 5), PLAIN, h, at="head", color=flat(BLACK))
    # A silver brow over the faceplate, cut to a point on the crown.
    g = []
    for i in range(11):
        s = i / 5 - 1
        low = face_at(90 - 62 * s, 1.0)[1] + 4
        g.append([helm(50 * s * (1 - .45 * t), lerp(low, 60 - 24 * abs(s), t), .010 + .005 * (1 - abs(s))) for t in (0, .33, .66, 1)])
    b.add(sheet(g, helm(0, 42, .10), .014), PAINT, h, at="head", color=flat(SILVER))
    # The crest: a silver blade from the brow to behind the point.
    top = [helm(0, a, 0) for a in (44, 56, 70, 85)] + [helm(180, a, 0) for a in (76, 60, 44, 30, 19, 10)]
    high = (.004, .016, .026, .033, .038, .042, .045, .046, .042, .030)
    bm = bmesh.new()
    loops = []
    for i, (p, w) in enumerate(zip(top, high)):
        t = i / 9
        up = Vector((0, .9, -.28 - .3 * t)).normalized()
        q = p + up * w + Vector((0, 0, -.045 * t * t))
        r = .017 * math.sin(math.pi * min(1, .25 + t * .7)) + .003
        base = p - up * .012
        loops.append([bm.verts.new(v) for v in (base + Vector((r, 0, 0)), q + Vector((.0045, 0, 0)), q - Vector((.0045, 0, 0)), base - Vector((r, 0, 0)))])
    for a, c in zip(loops, loops[1:]):
        for i in range(4):
            bm.faces.new((a[i], a[(i + 1) % 4], c[(i + 1) % 4], c[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ridge = [(l[1].co + l[2].co) * .5 for l in loops]
    b.add(bm, STEEL, h, at="head", color=flat(SILVER), flat=True)
    b.add(vm.tube(ridge[1:], .0070, 5, [.004, .0065, .0075, .0078, .0078, .0078, .0075, .0065, .003]), "team", h, at="head", ao=False)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .13, .12)
    b.add(BODY.mesh(24, cap0=.2, cap1=.35), SUIT, waist, at="torso")
    b.add(vm.loft([(.62, .066, .062, 2), (.70, .058, .058, 2), (.77, .058, .058, 2)], 12, cap0=None, cap1=None), PLAIN, torso, at="torso", color=flat(BLACK))
    # Ribs of the suit showing between the plates.
    for y in (.205, .235, .265, .295):
        rx, rz = BODY.section(y)
        b.add(vm.band(y - .011, y + .011, rx + .006, rz + .006, 2.4, .012, 22), PLAIN, waist, at="torso", color=flat(NIGHT))
    # Breastplates: two cut wings that meet over a dark keel.
    b.add(panel(BODY, (4, 12, 18, 20, 20), 0, (.300, .37, .45, .53, .595), .018, .014, 0, 4), PLAIN, torso, at="torso", color=flat(BLACK))
    for s in (-1, 1):
        b.add(panel(BODY, (22, 31, 34, 25), [s * a for a in (28, 36, 40, 41)], (.452, .480, .535, .578), .016, .024, .015), PLAIN, torso, at="torso", color=flat(SILVER), flat=True)
        b.add(panel(BODY, (9, 17, 22, 26), [s * a for a in (13, 21, 27, 33)], (.325, .365, .405, .440), .014, .022, .012), PLAIN, torso, at="torso", color=flat(SILVER), flat=True)
        b.add(panel(BODY, (10, 12, 9), [s * a for a in (62, 66, 66)], (.335, .385, .435), .012, .018, .008, 4), PLAIN, torso, at="torso", color=flat(GREY), flat=True)
        b.add(panel(BODY, (11, 14, 8), [s * a for a in (18, 26, 40)], (.300, .322, .350), .011, .016, .006, 4), PLAIN, torso, at="torso", color=flat(GREY), flat=True)
    # The mark on the breastbone: the same slit, in a black lens.
    p, n = BODY.around(0, .462, .024)
    m = k.place(p, n)
    b.add(k.plate([(0, -.052), (.026, -.012), (.026, .022), (0, .050), (-.026, .022), (-.026, -.012)], .022, .004), PLAIN, torso, at="torso", local=m, color=flat(NIGHT), flat=True)
    b.add(k.plate([(0, -.030), (.0075, 0), (0, .030), (-.0075, 0)], .010, .0), PLAIN, torso, at="torso", local=m @ tr(0, 0, .011), color=flat(LILAC))
    # Vertebrae: silver, shrinking to the waist, a line of team light through them.
    for i in range(6):
        y = .585 - .066 * i
        p, n = BODY.around(180, y, .013)
        w = .060 - .0055 * i
        o = [(0, -.034), (w * .62, -.010), (w, .026), (w * .45, .020), (0, .030), (-w * .45, .020), (-w, .026), (-w * .62, -.010)]
        b.add(k.plate(o, .022, .005), PAINT, waist, at="torso", local=k.place(p, n) @ rot(x=8), color=flat(SILVER), flat=True)
    pts = [BODY.around(180, y, .029)[0] for y in np.linspace(.60, .245, 9)]
    b.add(vm.ribbon(pts, [BODY.around(180, .42)[1]] * 9, .013, .010), "team", waist, at="torso", ao=False)
    # Belt: team light between two dark edges, a plain buckle.
    b.add(vm.band(.128, .164, .137, .112, 2.4, .018, 26), "team", waist, at="torso", ao=False)
    for y0, y1 in ((.112, .130), (.161, .178)):
        b.add(vm.band(y0, y1, .142, .117, 2.4, .024, 26), PAINT, waist, at="torso", color=flat(NIGHT))
    p, n = BODY.around(0, .144, .026)
    b.add(k.plate([(0, -.040), (.034, -.010), (.026, .030), (-.026, .030), (-.034, -.010)], .018, .004), STEEL, waist, at="torso", local=k.place(p, n), color=flat(SILVER), flat=True)
    # Hip plates, one lapping the next, and a pointed one in front.
    for s in (-1, 1):
        for c, h, w, col in ((76, -.120, 30, GREY), (101, -.100, 22, GREY), (86, -.055, 31, SILVER)):
            b.add(panel(BODY, (w * .12, w * .7, w, w * .9), [s * (c + 6), s * c, s * c, s * c], (h, h * .45, .05, .105), .026 if col == GREY else .036, .012, .010), PAINT, hips, at="hips",
                  color=flat(col), flat=True)
    b.add(panel(BODY, (2, 14, 20, 17), 0, (-.115, -.03, .06, .108), .020, .010, .010), PAINT, hips, at="hips", color=flat(NIGHT), flat=True)


def cowl(b, torso):
    """Three loose turns of cloth round the neck, open enough for the chin."""
    for q, (y, rx, rz, w, dip, col) in enumerate(((.636, .126, .118, .036, .018, SHROUD), (.668, .108, .104, .031, .024, FOLD), (.706, .092, .092, .023, .014, SHROUD))):
        loop, secs = [], []
        for i in range(22):
            a = 2 * math.pi * i / 22
            loop.append((math.sin(a) * rx, y - dip * math.cos(a) + .007 * math.sin(2 * a + q * 2), math.cos(a) * rz - .004))
            f = w * (1 + .13 * math.sin(3 * a + q))
            secs.append([(f * (1 + .12 * math.cos(3 * z + 3 * a)) * math.cos(z), f * .78 * math.sin(z)) for z in [2 * math.pi * j / 7 for j in range(7)]])
        b.add(k.sweep(loop, (0, 1, 0), secs, close=True), PAINT, torso, at="torso", color=flat(col))


def tail(b, name, side, seed, length):
    q = b.bone(name)
    lean = rot(x=-14.3)         # the torso leans; the cloth hangs plumb
    ts = [0, .06, .14, .25, .37, .49, .61, .72, .82, .91, 1]
    down = lambda t: (float(np.interp(t, [0, .06, .14, .3, .6, .85, 1], [.03, -.035, -.12, -.30, -.60, -.86, -1.0])) * length,
                      float(np.interp(t, [0, .06, .14, .3, .45, .6, .85, 1], [.005, -.040, -.075, -.132, -.178, -.202, -.225, -.260])))
    rnd = np.random.default_rng(seed)
    nu = 10
    cut = [1 - .30 * abs(((i * 3 + seed) % 5) / 4 - .5) * 2 * (1 if i % 2 else .55) - .08 * abs(i / nu - .5) for i in range(nu + 1)]

    def at(u, t):
        y, z = down(t)
        w = float(np.interp(t, [0, .12, .45, .8, 1], [.054, .068, .092, .080, .056]))
        fold_ = math.cos(u * 6.5 + seed) * .013 * (.35 + .65 * t)
        return lean @ Vector((side * (.012 + .050 * t) + u * w, y, z - fold_ + .018 * u * u))
    g = [[at(2 * i / nu - 1, t * cut[i]) for t in ts] for i in range(nu + 1)]
    out, lin = k.shell(g, .008)
    a, m, z = k.srgb(SHROUD), k.srgb(VIOLET), k.srgb(LILAC)
    span = length * .97

    def fade(co):
        t = -co[1] / span
        c = a + (m - a) * smoothstep(.30, .72, t)
        return tuple(c + (z - c) * smoothstep(.70, .96, t))
    b.add(out, PAINT, q, at=name, color=fade)
    b.add(lin, PLAIN, q, at=name, color=lambda co: tuple(np.array(fade(co)) * .72))
    # Where the cloth ends it breaks up into shards.
    for i in range(6):
        u = -1 + 2 * (i + .5) / 6
        c = at(u, .90 + .06 * (i % 3) + .05 * rnd.random())
        s = (.017, .012, .021, .010, .015, .011)[(i + seed) % 6]
        pts = [(0, s * 1.9, 0), (0, -s * 1.7, 0), (s, .1 * s, 0), (-s * .8, 0, 0), (0, 0, s * .6), (0, 0, -s * .6)]
        b.add(k.shard(pts, 0), PLAIN, q, at=name, local=tr(*(c + Vector((.012 * (i % 2 - .5), -.050 - .012 * (i % 3), -.012)))) @ rot(y=40 * i, z=18 * (i % 3 - 1)), color=flat(PALE if i % 3 == 0 else LILAC), flat=True, ao=False)
    # The cloth is pinned to the shoulder plate.
    b.add(k.plate([(0, -.026), (.020, 0), (0, .024), (-.020, 0)], .012, .003), STEEL, b.bone("torso"), at=name, local=lean @ tr(.012 * side, -.010, -.034) @ rot(x=25, y=180), color=flat(SILVER), flat=True)


def tags(b):
    q = b.bone("_tags")
    b.add(vm.tube([(0, .012, -.010), (.014, -.014, 0), (.020, -.045, .004)], .0042, 5), PLAIN, q, at="_tags", color=flat(BLACK))
    for i, (c, a, x, y) in enumerate((("DCE9EE", 12, .024, -.088), (VIOLET, -14, .032, -.098))):     # Halcyon's white, Vael's violet
        m = tr(x, y, .004 - .012 * i) @ rot(y=70) @ rot(z=a)
        b.add(k.plate([(-.021, -.040), (.021, -.040), (.021, .028), (.010, .040), (-.010, .040), (-.021, .028)], .006, .0015), PAINT, q, at="_tags", local=m, color=flat(c), flat=True)
        b.add(k.bar(.026, .0045, .008), PLAIN, q, at="_tags", local=m @ tr(0, -.022, 0), color=flat(BLACK))


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    m = b.mat(name)
    at, foot = (m @ (DOWN @ Vector((0, y, 0))) for y in (KNEE, ANKLE))
    thigh, shin = b.bone(name, "thigh"), b.bone(name, "shin", at=at, foot=foot)
    knee_y = (DOWN @ Vector((0, KNEE, 0))).y
    knee = vm.split(thigh, shin, knee_y, .11)
    b.add(fold(vm.loft([(r[0], r[1], r[2], 2.2) for r in THIGH.rings] + [(r[0], r[1], r[2], 2.2) for r in SHIN.rings[1:]], 14, cap0=.3, cap1=None)), SUIT, knee, at=name)
    # Thigh: a long cut plate in front, a dark one outside with a violet line.
    b.add(panel(THIGH, (6, 30, 46, 40, 14), [side * a for a in (4, 8, 12, 16, 24)], (-.305, -.25, -.18, -.11, -.055), .010, .012, .012), PAINT, thigh, at=name, local=UP, color=flat(SILVER), flat=True)
    b.add(panel(THIGH, (8, 24, 28, 14), side * 92, (-.27, -.21, -.12, -.06), .007, .018, .008, 4), PLAIN, thigh, at=name, local=UP, color=flat(GREY), flat=True)
    b.add(panel(THIGH, (2, 5, 5, 2), side * 92, (-.245, -.205, -.13, -.085), .020, .008, 0, 2), PLAIN, thigh, at=name, local=UP, color=flat(VIOLET))
    b.add(vm.band(-.292, -.272, .063, .071, 2.2, .010, 14), PLAIN, thigh, at=name, local=UP, color=flat(BLACK))
    # Kneecap: a blade that points up.
    kp = tr(*(UP @ Vector((0, KNEE, 0)))) @ tr(0, .004, .040)
    soft = vm.split(thigh, shin, knee_y, .05)
    b.add(k.shard(k.slate([(0, -.060), (.034, -.030), (.042, .012), (.018, .050), (0, .082), (-.018, .050), (-.042, .012), (-.034, -.030)], .026, -.010, (0, .010, .040), .60), .004), PAINT, soft, at=name, local=kp @ rot(x=-6),
          color=flat(SILVER), flat=True)
    # Greave and calf plate.
    b.add(panel(SHIN, (10, 40, 48, 40, 26), 0, (-.655, -.60, -.52, -.45, -.405), .010, .012, .015), PAINT, shin, at=name, local=DOWN, color=flat(SILVER), flat=True)
    b.add(panel(SHIN, (12, 34, 40, 20), 180, (-.615, -.55, -.46, -.40), .007, .018, .010), PLAIN, shin, at=name, local=DOWN, color=flat(GREY), flat=True)
    b.add(panel(SHIN, (3, 6, 3), 0, (-.60, -.52, -.45), .026, .006, 0, 2), PLAIN, shin, at=name, local=DOWN, color=flat(BLACK))
    # Pointed boot, flat on the floor, with a silver toe and a heel spur.
    f = tr(*(DOWN @ Vector((0, ANKLE, 0))))
    b.add(vm.loft([(-.066, .044, .104, 2.4, 0, .046), (-.046, .048, .104, 2.4, 0, .044), (-.018, .046, .080, 2.2, 0, .026), (.018, .042, .055, 2.2, 0, .008), (.062, .046, .056, 2.1, 0, .020)], 16, cap0=0, cap1=None),
          PAINT, shin, at=name, local=f, color=flat(NIGHT))
    toe = lambda bm: vm.deform(bm, lambda c: Vector((c.x * (1 - .55 * smoothstep(.06, .19, c.z)), c.y, c.z)))
    b.add(toe(vm.loft([(-.082, .049, .124, 2.6, 0, .062), (-.062, .053, .128, 2.6, 0, .062)], 18, cap0=0, cap1=0)), PAINT, shin, at=name, local=f, color=flat(BLACK))
    b.add(toe(vm.sphere_patch(.053, -88, 88, 3, 80, 10, 5, ry=.048, rz=.092, center=(0, -.063, .096))), PAINT, shin, at=name, local=f, color=flat(SILVER))
    b.add(k.shard([(.016, -.050, -.050), (-.016, -.050, -.050), (.014, .020, -.044), (-.014, .020, -.044), (0, -.010, -.100), (0, .060, -.076)], .003), PAINT, shin, at=name, local=f, color=flat(SILVER), flat=True)
    b.add(vm.band(.044, .066, .054, .064, 2.1, .014, 14, 0, .018), PAINT, shin, at=name, local=f, color=flat(GREY))


ELBOW = -.265
ARM = k.Skin([(.045, .034, .036), (.015, .050, .053), (-.05, .050, .054), (-.15, .043, .047), (-.25, .039, .042), (-.32, .043, .046), (-.42, .036, .039), (-.50, .029, .033)], 2.1)


def sleeve(b, name, side):
    upper, fore = b.arm(name, ELBOW)
    elbow = vm.split(upper, fore, ELBOW, .11)
    b.add(ARM.mesh(12, cap0=.5, cap1=None), SUIT, elbow, at=name)
    for y in (-.240, -.265, -.290):
        b.add(vm.torus(.041, .0085, 12, 4, 1.2), PLAIN, elbow, at=name, local=tr(0, y, 0), color=flat(NIGHT))
    b.add(panel(ARM, (12, 42, 50, 24), side * 90, (-.215, -.17, -.125, -.095), .007, .018, .010, 4), PLAIN, upper, at=name, color=flat(GREY), flat=True)
    return upper, fore


def left_arm(b):
    name = "arm_l"
    upper, fore = sleeve(b, name, 1)
    # Shoulder: three blades, one over the other, swept up and back.
    for i, (s, y, a, c) in enumerate(((1.02, -.056, 4, GREY), (1.18, -.012, 18, GREY), (1.34, .034, 34, SILVER))):
        o = [(-.066, .000), (-.052, -.040), (.030, -.052), (.074, -.020), (.066, .014), (.020, .036), (-.040, .030)]
        g = k.shard(k.slate([(x * s, z * s) for x, z in o], .020, -.014, (.004, -.004, .034), .70), .004)
        b.add(g, PAINT, upper, at=name, local=tr(.052 + .004 * i, y, -.004) @ rot(x=0, y=90, z=0) @ rot(x=-a, z=-8), color=flat(c), flat=True)
    # What is left of a buoy crew's stencil: a seven, scraped down.
    top = tr(.060, .034, -.004) @ rot(y=90) @ rot(x=-34, z=-8) @ tr(-.020, 0, .029)
    b.add(k.bar(.024, .0055, .006), PLAIN, upper, at=name, local=top @ tr(0, .012, 0) @ rot(y=-10), color=flat(NIGHT))
    b.add(k.bar(.0055, .030, .006), PLAIN, upper, at=name, local=top @ tr(.004, -.002, 0) @ rot(z=-24), color=flat(NIGHT))
    # Bracer: a cut plate outside, a lit team line, dark straps.
    b.add(panel(ARM, (12, 46, 60, 52), 90, (-.300, -.345, -.42, -.480), .012, .012, .012), PAINT, fore, at=name, color=flat(SILVER), flat=True)
    b.add(vm.band(-.482, -.462, .046, .049, 2.1, .012, 14), "team", fore, at=name, ao=False)
    for y in (-.345, -.435):
        b.add(vm.band(y - .010, y + .010, .049, .052, 2.1, .010, 14), PAINT, fore, at=name, color=flat(NIGHT))
    # An open hand, clawed.
    h = b.bone("hand_l")
    b.add(k.open_hand(1, 1.35, .95), PAINT, h, at="hand_l", local=tr(0, .034, 0), color=flat(NIGHT))
    b.add(k.block(.012, .048, .060, .005), PAINT, h, at="hand_l", local=tr(.024, -.008, .002), color=flat(SILVER), flat=True)
    for i, (z, n) in enumerate(((.032, .068), (.011, .078), (-.010, .073), (-.030, .058))):
        c, p, a = 1.35 * (.8 + .12 * i), Vector((0, -.072, z)), 0.0
        for seg in (.40, .33, .27):
            a += .34 * c
            p = Vector((p.x - math.sin(a) * n * seg, p.y - math.cos(a) * n * seg, p.z * .98))
        p = p * .95 + Vector((0, .034, 0))
        d = Vector((-math.sin(a + .15), -math.cos(a + .15), 0))
        b.add(vm.tube([p - d * .020, p + d * .008, p + d * .036], .008, 6, [.0095, .0085, .0012]), STEEL, h, at="hand_l", color=flat(SILVER))


def right_arm(b):
    name = "arm_r"
    upper, fore = sleeve(b, name, -1)
    o = [(-.060, .000), (-.050, -.044), (.030, -.056), (.066, -.022), (.058, .016), (.010, .036), (-.040, .028)]
    b.add(k.shard(k.slate([(-x * 1.15, z * 1.15) for x, z in o], .020, -.014, (-.004, -.006, .032), .70), .004), PAINT, upper, at=name, local=tr(-.052, .012, -.004) @ rot(y=-90) @ rot(x=-26, z=8), color=flat(SILVER), flat=True)
    # The gauntlet: a six-sided cuff the forearm goes into.
    h = b.bone("hand_r")
    n = 8
    ring = lambda y, r: (y, r, r * 1.05, 4.0)
    b.add(vm.loft([ring(.245, .052), ring(.225, .058), ring(.090, .052), ring(.060, .044)], 20, cap0=.05, cap1=None), PAINT, h, at="hand_r", color=flat(NIGHT))
    for y0, y1, r in ((.222, .246, .063), (.070, .090, .055)):
        b.add(vm.band(y0, y1, r, r * 1.05, 4.0, .012, 20), STEEL, h, at="hand_r", color=flat(SILVER))
    b.add(vm.band(.186, .204, .0615, .0645, 4.0, .010, 20), "team", h, at="hand_r", ao=False)
    # The hinge plate on the outside, and the pin the blade turns on.
    b.add(k.plate([(-.030, .040), (.030, .040), (.040, .100), (.026, .176), (-.026, .176), (-.040, .100)], .022, .004), PAINT, h, at="hand_r", local=tr(-.062, 0, 0) @ rot(y=-90), color=flat(GREY), flat=True)
    pin = tr(-.066, .100, 0) @ rot(z=90)
    b.add(vm.cylinder(.030, .030, .066, 16, .003), PLAIN, h, at="hand_r", local=pin, color=flat(NIGHT))
    b.add(vm.cylinder(.024, .020, .078, 6, .003), PLAIN, h, at="hand_r", local=pin, color=flat(SILVER), flat=True)
    # The crossbar in the fist, on two struts from the cuff.
    y = -.046
    b.add(vm.cylinder(.0165, .0165, .156, 10), PAINT, h, at="hand_r", local=tr(0, y, -.074) @ rot(x=90), color=flat(GREY))
    for z, lean in ((-.074, 4), (.082, -8)):
        b.add(k.sweep([(0, y - .022, z), (0, y + .02, z), (0, .040, z * .86), (0, .086, z * .62)], (0, 0, 1), k.chamfered(.018, .026, .005)), STEEL, h, at="hand_r", color=flat(SILVER), flat=True)
    b.add(vm.moved(k.fist(1, .0165), vm.scl(.94, .94, .94)), PAINT, h, at="hand_r", local=tr(0, y, 0), color=flat(NIGHT))
    b.add(k.block(.013, .050, .062, .005), PAINT, h, at="hand_r", local=tr(-.050, y + .010, 0), color=flat(SILVER), flat=True)
    b.add(vm.loft([(.075, .032, .036, 2.2), (.0, .029, .034, 2.2)], 12, cap0=None, cap1=None), PLAIN, h, at="hand_r", color=flat(BLACK))
    blade(b)


def blade(b):
    """Along its pivot's Y, the edge toward +Z. The pin goes through it at the
    origin. A long slot runs down it: the slit again, with nothing in it."""
    q = b.bone("_blade")
    X = -.040
    ys = [.225, .18, .12, .06, 0, -.06, -.12, -.18, -.25, -.32, -.39, -.46, -.53, -.60, -.66, -.71, -.75]
    rear = [-.020, -.032, -.038, -.040, -.040, -.040, -.041, -.042, -.042, -.039, -.032, -.020, -.002, .024, .054, .086, .118]
    wide = [.006, .020, .040, .060, .072, .076, .078, .080, .081, .081, .079, .075, .068, .057, .043, .025, .002]
    front = [r + w for r, w in zip(rear, wide)]
    seam = [lerp(r, f, .42) for r, f in zip(rear, front)]
    gap = [0, 0, 0, 0, 0, 0, .0, .007, .010, .010, .008, .0, 0, 0, 0, 0, 0]

    def strip(inner, outer, hi, lo):
        bm = bmesh.new()
        loops = []
        for y, a, c in zip(ys, inner, outer):
            f = min(1, abs(c - a) / .03)
            loops.append([bm.verts.new((X + x, y, z)) for x, z in ((hi * f, a), (lo * f, c), (-lo * f, c), (-hi * f, a))])
        for a, c in zip(loops, loops[1:]):
            for i in range(4):
                bm.faces.new((a[i], a[(i + 1) % 4], c[(i + 1) % 4], c[i]))
        bm.faces.new(loops[0])
        bm.faces.new(loops[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return bm
    v, l, p = k.srgb(VIOLET), k.srgb(LILAC), k.srgb(PALE)

    def edge(co):
        z = float(np.interp(-co[1], [-y for y in ys], front))
        s = float(np.interp(-co[1], [-y for y in ys], seam))
        t = (co[2] - s) / max(z - s, 1e-4)
        return tuple(l + (p - l) * smoothstep(.62, 1, t))
    b.add(strip([s + g for s, g in zip(seam, gap)], front, .013, .0025), PAINT, q, at="_blade", color=edge, flat=True, ao=False)
    b.add(strip([s - g for s, g in zip(seam, gap)], rear, .0135, .008), PAINT, q, at="_blade", color=flat(VIOLET), flat=True, ao=False)
    lit = [(X, y, z) for y, z in zip(ys, front)][1:]
    b.add(vm.tube(lit, .006, 5, [.002] + [.0046] * (len(lit) - 3) + [.004, .002]), "core", q, at="_blade", ao=False)
    # Its back: a dark spine with two barbs.
    back = [(X, y, z - .004) for y, z in zip(ys, rear)]
    b.add(k.sweep(back[:-1], (1, 0, 0), k.chamfered(.026, .020, .005)), STEEL, q, at="_blade", color=flat(NIGHT), flat=True)
    for y in (-.30,):
        z = float(np.interp(-y, [-t for t in ys], rear))
        b.add(k.plate([(z + .006, y + .085), (z - .052, y - .040), (z + .006, y - .010)], .018, .003), PAINT, q, at="_blade", local=tr(X, 0, 0) @ rot(y=-90), color=flat(GREY), flat=True)
    # The collar round the pin.
    b.add(vm.cylinder(.044, .044, .034, 16, .004), PLAIN, q, at="_blade", local=tr(X + .017, 0, 0) @ rot(z=90), color=flat(NIGHT))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    for p in ("1", "2", "3", "4", "5"):     # the trailing wisps
        b.keep_part(p)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    body(b, hips, torso)
    left_arm(b)
    right_arm(b)
    cowl(b, torso)
    tail(b, "_tail_l", 1, 3, .98)
    tail(b, "_tail_r", -1, 1, .90)
    tags(b)
    head(b)
