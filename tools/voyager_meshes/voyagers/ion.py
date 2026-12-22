"""Ion, Mage (Drifters): the signal pirate who sells both stations' traffic.

Made by Opus 5.6 (Dec 2026): a sealed black helmet deep inside a pointed
hood, only two lit receiver eyes and a voice trace showing. Over the hood sits
a pair of stolen headphones, one cup in Halcyon white and one in Kestrel
ochre, and the shoulder plates match: a panel off Buoy Eleven on the right,
under the relay dish, and a Kestrel hull plate with ceramic insulators on the
left. A torn lineman's coat with conductor wire sewn into it, a cape in five
charged strips, copper coils wound round the forearms, violet rubber gloves
with an emitter in each palm, thick insulating soles, and the arc itself: a
real, forked bolt that jumps from palm to palm.

The arms are built bent and follow one bone each, so the palms stay on the
ends of the arc in every pose.
"""

import math
import random

import bmesh
import numpy as np
import vm
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

CLOTH = "rgb:FFFFFF+ink"    # painted per vertex: every cloth, plate and leather
PLAIN = "rgb:FFFFFF"        # the same without an outline: linings, small marks
SUIT = "hull+ink"
COPPER = "rgb:C9824A+metal"
COPPER_INK = "rgb:C9824A+metal+ink"
GLASS = "rgb:0A0D14+metal"
FEED = "var:_dish_mat"
ARC = "var:_arc_mat"

COAT, COAT_DK, COAT_LT = "5C9083", "305850", "98C4B4"
HOOD, HOOD_DK = "50847A", "2C534C"
LINING, RUBBER, GLOVE = "3B2C63", "20272C", "6A559E"
WRAP, CERAMIC = "A9B8A8", "EADFC6"
HALCYON, KESTREL = "E3EAEC", "D0932A"
VIOLET = "B79CFF"

BODY = k.Skin([(.74, .080, .076), (.68, .160, .114), (.60, .192, .132), (.48, .194, .136), (.34, .174, .128), (.22, .164, .122), (.10, .170, .128), (.0, .176, .132)], 2.5)


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def grid_mesh(loops, cap0=False, cap1=False):
    """A round skin through loops of points, faces out."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in loop] for loop in loops]
    n = len(vs[0])
    for a, b in zip(vs, vs[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if cap0:
        bm.faces.new(vs[0])
    if cap1:
        bm.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    out = 0.0
    for loop in vs[:-1]:
        mid = sum((v.co for v in loop), Vector()) / n
        out += sum(f.normal.dot(v.co - mid) for v in loop for f in v.link_faces)
    if out < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def cloth(b, grid, thick, outside, inside, weights, at, toward=None, local=None, skip=1):
    """A cloth sheet with a lining. `toward` says which way its outside looks
    (needed for flat pieces); `outside` and `inside` are color functions."""
    a, c = k.shell(grid, thick)
    if skip > 1:
        _, c = k.shell([col[::skip] if (len(col) - 1) % skip == 0 else col for col in grid[::skip]], thick)
    if toward is not None:
        a.normal_update()
        faces = list(a.faces)[:(len(grid) - 1) * (len(grid[0]) - 1)]
        if sum((f.normal * f.calc_area() for f in faces), Vector()).dot(Vector(toward)) < 0:
            outside, inside = inside, outside
    b.add(a, CLOTH, weights, at=at, local=local, color=outside)
    b.add(c, PLAIN, weights, at=at, local=local, color=inside)


def hang(origin, end):
    """The space of a limb piece: origin at one end, the other end down -Y."""
    y = (Vector(origin) - Vector(end)).normalized()
    x = y.cross(Vector((0, 0, 1))).normalized()
    z = x.cross(y)
    return tr(*origin) @ Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))


# ------------------------------------------------------------------ head

HC = Vector((0, .055, .022))    # the helmet's center in head space
HR = (.128, .148, .138)

# The hood from its opening to its tip: center x, y, z, lean back, half width, half height.
# The tip falls to his left, clear of the dish.
COWL = [(0, .052, .132, 15, .158, .186), (0, .056, .074, 12, .188, .210), (0, .066, .002, 16, .198, .216), (0, .096, -.062, 30, .186, .202),
        (.004, .152, -.112, 46, .154, .166), (.022, .218, -.144, 58, .114, .118), (.052, .278, -.176, 50, .076, .080), (.088, .318, -.222, 22, .047, .050),
        (.118, .318, -.276, -12, .026, .027), (.136, .286, -.312, -44, .009, .009)]


def on_helm(yaw, pitch, lift=0.0):
    a, p = math.radians(yaw), math.radians(pitch)
    return HC + Vector((math.sin(a) * math.cos(p) * (HR[0] + lift), math.sin(p) * (HR[1] + lift), math.cos(a) * math.cos(p) * (HR[2] + lift)))


def cowl_pt(i, a, off=0.0):
    x, y, z, lean, rx, ry = COWL[i]
    r = math.radians(lean)
    fold = (0, .002, .005, .007, .007, .005, .003, .001, 0, 0)[i]
    s = 1 + fold * (math.cos(a * 6 + i * .9) + .6 * math.sin(a * 5 - i)) / rx
    # A pointed arch: the brow comes to a peak, which runs back as a ridge.
    peak = 1 + (.17, .13, .09, .06, .04, .02, 0, 0, 0, 0)[i] * max(0.0, math.sin(a)) ** 14
    u, v = math.cos(a) * (rx + off) * s, math.sin(a) * (ry + off) * s * peak
    brow = .030 * max(0.0, math.sin(a)) ** 8 if i == 0 else 0
    return Vector((x + u, y + v * math.cos(r), z + v * math.sin(r) + brow))


def helmet(b, h):
    # Shell, glass, and the gasket round it.
    b.add(vm.sphere_patch(HR[0], -105, 105, -58, 62, 12, 5, ry=HR[1], rz=HR[2], center=HC), PLAIN, h, at="head", color=flat("39444A"))
    b.add(vm.sphere_patch(HR[0] + .008, -64, 64, -24, 46, 14, 8, ry=HR[1] + .008, rz=HR[2] + .010, center=HC), GLASS, h, at="head", ao=False)
    edge = []
    for i in range(28):
        a = 2 * math.pi * i / 28
        c, s = math.cos(a), math.sin(a)
        edge.append(on_helm(64 * math.copysign(abs(c) ** .62, c), 11 + 35 * math.copysign(abs(s) ** .72, s), .008))
    b.add(k.sweep(edge, (0, 0, 1), k.ring_pts(.0095, .0095, 5), close=True), PLAIN, h, at="head", color=flat("6F8484"))
    # Two receiver eyes: a lit lens in a dark, stepped ring.
    for s in (-1, 1):
        p = on_helm(25 * s, 14, .012)
        m = k.place(p, (p - HC)) @ rot(z=-13 * s) @ vm.scl(1.12, .74, 1)
        b.add(vm.lathe([(.036, -.006), (.038, .004), (.031, .010), (.025, .004)], 14, False, False), PLAIN, h, at="head", local=m @ rot(x=90), color=flat("46525A"))
        b.add(vm.ellipsoid(.0275, .0275, .013, 12, 6), "core", h, at="head", local=m @ tr(0, 0, .002), ao=False)
    # The voice trace: a flat line on the glass with one burst of signal in it.
    trace = [(-30, 0), (-13, 0), (-10, 4), (-6.5, -6), (-3, 8.5), (1, -7.5), (4.5, 5), (7.5, -2.5), (10, 0), (30, 0)]
    b.add(vm.tube([on_helm(y, -11 + v, .013) for y, v in trace], .0040, 4, [.0015] + [.0040] * 8 + [.0015]), "tint", h, at="head", ao=False)
    # Rebreather: a leather chin guard, a barred speaker and two filter cans.
    b.add(vm.sphere_patch(HR[0] + .008, -46, 46, -64, -27, 9, 3, ry=HR[1] + .008, rz=HR[2] + .012, center=HC), PLAIN, h, at="head", color=flat(RUBBER))
    for i in range(3):
        b.add(vm.tube([on_helm(y, -33 - i * 7, .017) for y in (-15 + i, 0, 15 - i)], .0048, 4), PLAIN, h, at="head", color=flat(WRAP))
    for s in (-1, 1):
        p = on_helm(43 * s, -42, .004)
        m = k.place(p, (p - HC)) @ rot(x=90)
        b.add(vm.cylinder(.030, .028, .034, 10), PLAIN, h, at="head", local=m, color=flat("39444A"))
        b.add(vm.torus(.0235, .0050, 10, 3), COPPER, h, at="head", local=m @ tr(0, .034, 0))


def hood(b, h):
    tip = b.bone("_hood_tip")

    def lean(co):
        t = smoothstep(.20, .30, co[1] + max(0, -.16 - co[2]) * .5)
        return {h: 1 - t, tip: t}
    n = 26
    ang = [2 * math.pi * q / n - math.pi / 2 for q in range(n)]
    loops = [[cowl_pt(i, a) for a in ang] for i in range(len(COWL))]
    lo, hi = k.srgb(HOOD), k.srgb(HOOD_DK)

    def worn(co):
        t = .8 * smoothstep(-.02, -.30, co[2]) + .25 * smoothstep(.02, -.14, co[1])
        return tuple(lo + (hi - lo) * min(t, 1))
    b.add(grid_mesh(loops, cap1=True), CLOTH, lean, at="head", color=worn)
    lin = grid_mesh([[cowl_pt(i, a, -.012) for a in ang] for i in range(3)])
    bmesh.ops.reverse_faces(lin, faces=lin.faces)
    b.add(lin, PLAIN, h, at="head", color=flat(LINING))
    # A rolled pale hem with the conductor wire whipped round it.
    b.add(k.sweep(loops[0][4:n - 3], (0, 0, 1), k.ring_pts(.020, .016, 6)), PLAIN, h, at="head", color=flat(COAT_LT))
    for q in range(6, n - 4, 3):
        p, d = loops[0][q], (loops[0][(q + 1) % n] - loops[0][q - 1]).normalized()
        b.add(vm.moved(vm.torus(.0205, .0044, 7, 3), d.to_track_quat('Y', 'Z').to_matrix().to_4x4()), COPPER, h, at="head", local=tr(*p))
    # The seam along the ridge, and a charm on the tip.
    top = n // 2
    b.add(vm.tube([Vector(l[top]) + Vector((0, .003, .001)) for l in loops[:-1]], .0060, 5), PLAIN, lean, at="head", color=flat(COAT_LT))
    e = Vector(COWL[-1][:3])
    b.add(vm.lathe([(.004, .012), (.013, .004), (.016, -.012), (.013, -.028), (.004, -.032)], 8), COPPER, tip, at="head", local=tr(*e))
    b.add(vm.ellipsoid(.015, .021, .015, 8, 6), "tint", tip, at="head", local=tr(*(e + Vector((0, -.047, 0)))), ao=False)


def headphones(b, h):
    """Stolen headphones over the hood, one ear for each station."""
    arch = []
    for i in range(15):
        a = lerp(0, math.pi, i / 14)
        p = cowl_pt(1, a, .014).lerp(cowl_pt(2, a, .014), .55)
        arch.append(p)
    b.add(k.sweep(arch, (0, 0, 1), k.chamfered(.048, .016, .005)), CLOTH, h, at="head", color=flat("2B343A"), flat=True)
    b.add(k.sweep([p + Vector((0, .010 * math.sin(math.pi * i / 6) + .002, 0)) for i, p in enumerate(arch[4:11])], (0, 0, 1), k.chamfered(.036, .018, .006)), PLAIN, h, at="head",
          color=flat(LINING), flat=True)
    for s, shell in ((-1, HALCYON), (1, KESTREL)):
        m = tr(.196 * s, .040, .034) @ rot(z=-90 * s)
        b.add(vm.lathe([(.040, -.004), (.066, .0), (.070, .014), (.062, .026), (.040, .028)], 14), CLOTH, h, at="head", local=m, color=flat(RUBBER))
        b.add(vm.lathe([(.056, .022), (.060, .034), (.052, .052), (.030, .060), (.0, .060)], 14), CLOTH, h, at="head", local=m, color=flat(shell))
        b.add(vm.torus(.036, .0065, 14, 3), "tint", h, at="head", local=m @ tr(0, .058, 0), ao=False)
        b.add(vm.cylinder(.015, .012, .012, 8, .002), COPPER, h, at="head", local=m @ tr(0, .058, 0))
        b.add(k.block(.022, .070, .030, .005), PLAIN, h, at="head", local=tr(.214 * s, .100, .034) @ rot(z=6 * s), color=flat("4C5A60"), flat=True)
    # Whip antenna off the left cup, on its own pivot.
    w = b.bone("_whip")
    b.add(vm.lathe([(.013, -.012), (.016, .0), (.014, .026), (.006, .034)], 10), COPPER, w, at="_whip")
    coil = [(.0085 * math.cos(i * math.pi / 2), .030 + i * .0052, .0085 * math.sin(i * math.pi / 2)) for i in range(11)]
    b.add(vm.tube(coil, .0034, 3), COPPER, w, at="_whip")
    b.add(vm.tube([(0, .02, 0), (.006, .14, -.010), (.026, .27, -.034)], .0058, 5, [.0085, .0070, .0055]), PLAIN, w, at="_whip", color=flat("A9B8A8"))
    b.add(vm.ellipsoid(.015, .015, .015, 9, 6), "tint", w, at="_whip", local=tr(.027, .278, -.036), ao=False)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .10, .12)
    b.add(vm.loft([(-.14, .135, .100, 2.5), (-.06, .172, .126, 2.5), (.02, .176, .130, 2.5)], 16, cap0=.3, cap1=None), SUIT, hips, at="hips")
    b.add(BODY.mesh(14, cap0=None), SUIT, waist, at="torso")
    # Quilted ribs of the undersuit where the coat stands open.
    for y in (.60, .555, .345, .295, .245):
        b.add(vm.tube([BODY.around(a, y, .002)[0] for a in range(-33, 34, 11)], .013, 4), PLAIN, waist, at="torso", color=flat("4D5B66"))
    # Coat: back, then two fronts that never quite close.
    ys = [.70, .65, .58, .50, .41, .32, .23, .15, .10]
    shade = k.fade(COAT_DK, COAT, .08, .46, 1)
    back, _ = BODY.sheet(84, 276, ys, .014, .012, 11)
    b.add(back, CLOTH, waist, at="torso", color=shade)
    # The fronts start under the mantle, so their pale edges stay beneath it.
    ys, edge = [.575, .50, .41, .32, .23, .15, .10], [32, 26, 23, 20, 18, 17, 17]
    for s in (-1, 1):
        front, _ = BODY.sheet([s * e for e in edge], [s * 92] * len(ys), ys, .018, .014, 7)
        b.add(front, CLOTH, waist, at="torso", color=shade)
        line = [BODY.around(s * e, y, .023)[0] for e, y in zip(edge, ys)]
        b.add(k.sweep(line, (s * .5, .2, 0), k.ring_pts(.019, .009, 6)), CLOTH, waist, at="torso", color=flat(COAT_LT))
        for i in (1, 4):
            p, nn = BODY.around(s * (edge[i] + 13), ys[i] - .01, .020)
            b.add(vm.ellipsoid(.011, .011, .006, 8, 4), COPPER, waist, at="torso", local=k.place(p, nn))
    # The receiver on the chest: a scope with both stations' traces on it.
    p, nn = BODY.around(0, .455, .040)
    m = k.place(p, nn) @ rot(x=-3)
    b.add(k.block(.176, .148, .058, .012), CLOTH, torso, at="torso", local=m, color=flat("2B343A"), flat=True)
    b.add(k.block(.150, .082, .020, .008), PLAIN, torso, at="torso", local=m @ tr(0, .022, .026), color=flat("66777B"), flat=True)
    b.add(k.block(.132, .064, .010, .003), PLAIN, torso, at="torso", local=m @ tr(0, .022, .034), color=flat("171030"), ao=False, flat=True)
    for y, amp, f in ((.036, .010, 1.9), (.009, .012, 1.2)):
        b.add(vm.tube([m @ Vector((lerp(-.060, .060, i / 18), y + amp * math.sin(i * f) * math.sin(math.pi * i / 18), .041)) for i in range(19)], .0034, 3), "tint", torso, at="torso", ao=False)
    for i, c in enumerate((HALCYON, KESTREL)):
        b.add(vm.cylinder(.018, .016, .020, 10, .004), PLAIN, torso, at="torso", local=m @ tr(-.052 + .044 * i, -.045, .024) @ rot(x=90), color=flat(c))
        b.add(k.bar(.004, .014, .004), PLAIN, torso, at="torso", local=m @ tr(-.052 + .044 * i, -.041, .045), color=flat(RUBBER))
    for i in range(3):
        b.add(k.block(.010, .028, .014, .003), COPPER, torso, at="torso", local=m @ tr(.028 + i * .020, -.045, .030), flat=True)
    # Leads from the receiver, under the mantle, to each arm.
    for s in (-1, 1):
        a = m @ Vector((.080 * s, .040, .0))
        b.add(vm.tube([a, a + Vector((.030 * s, .030, .012)), Vector((.165 * s, .560, .150)), Vector((.205 * s, .620, .105))], .0105, 6), PLAIN, torso, at="torso", color=flat(GLOVE))
    belt(b, hips)


def belt(b, hips):
    b.add(vm.band(.106, .176, .206, .160, 2.5, .022, 22), CLOTH, hips, at="torso", color=flat(RUBBER))
    b.add(vm.band(.124, .158, .213, .167, 2.5, .022, 22), "team", hips, at="torso", ao=False)
    b.add(k.block(.074, .076, .024, .008), COPPER_INK, hips, at="torso", local=tr(0, .141, .170), flat=True)
    bolt = [(-.008, .026), (-.020, -.004), (-.004, -.002), (-.010, -.028), (.020, .006), (.004, .005), (.012, .026)]
    b.add(vm.slab(bolt, .008, .001, 1), PLAIN, hips, at="torso", local=tr(0, .141, .184), color=flat(RUBBER), flat=True)
    sk = k.Skin([(.2, .206, .160), (.0, .206, .160)], 2.5)
    for deg, c, w in ((-44, COAT_LT, .078), (47, "7C5A3A", .084)):
        p, nn = sk.around(deg, .100, .026)
        m = k.place(p, nn)
        b.add(k.block(w, .100, .052, .010), CLOTH, hips, at="torso", local=m, color=flat(c), flat=True)
        b.add(k.block(w + .008, .036, .060, .007), PLAIN, hips, at="torso", local=m @ tr(0, .036, 0), color=flat(RUBBER), flat=True)
        b.add(vm.ellipsoid(.009, .009, .006, 8, 4), COPPER, hips, at="torso", local=m @ tr(0, .026, .031))


def skirt_pt(deg, t, off=0.0):
    """The coat below the belt: deg round him (0 front, 90 his left), t from belt to hem."""
    a = math.radians(deg)
    f = (math.cos(a * 9 + .5) + .4 * math.cos(a * 5 + 2)) * .013 * t ** 1.1
    rx, rz = .188 + .092 * t ** .8 + f + off, .144 + .088 * t ** .8 + f + off
    return Vector((math.sin(a) * rx, .13 - .60 * t, math.cos(a) * rz))


def skirt(b, hips, thighs):
    def rule(co):
        # The fronts follow the thighs closely; the unbroken back shares them out, so a long step can't tear it.
        back = smoothstep(.06, -.08, co[2])
        low = smoothstep(.06, -.18, co[1]) * lerp(.86, .52, back)
        wide = lerp(.08, .17, back)
        left = smoothstep(-wide, wide, co[0])
        return {q: w for q, w in {hips: 1 - low, thighs[0]: low * left, thighs[1]: low * (1 - left)}.items() if w > 0}
    rng = random.Random(11)
    cols, rows = 41, 7
    torn = [1 - .11 * rng.random() - (.07 if i % 5 == 2 else 0) for i in range(cols)]
    gap = lambda t: lerp(16, 33, t)
    grid = [[skirt_pt(lerp(gap(t), 360 - gap(t), i / (cols - 1)), t * lerp(1, torn[i], t * t)) for t in [j / (rows - 1) for j in range(rows)]] for i in range(cols)]
    lo, hi = k.srgb(COAT), k.srgb(COAT_DK)

    def grime(co):
        return tuple(lo + (hi - lo) * smoothstep(.06, -.46, co[1]))
    cloth(b, grid, .013, grime, flat(LINING), rule, "torso", skip=2)
    for s in (0, -1):
        b.add(vm.tube([p + Vector((0, 0, .001)) for p in grid[s]], .0095, 5), PLAIN, rule, at="torso", color=flat(COAT_LT))
    # Conductor wire sewn round the coat, with a lit node at every fourth stitch.
    n = 48
    line = lambda i, t: skirt_pt(lerp(gap(t) + 3, 357 - gap(t), i / n), t + .030 * (1 if i % 2 else -1), .004)
    b.add(vm.tube([line(i, .70) for i in range(n + 1)], .0054, 3), PLAIN, rule, at="torso", color=flat(VIOLET))
    for i in range(3, n, 6):
        b.add(vm.ellipsoid(.012, .012, .012, 6, 4), "tint", rule, at="torso", local=tr(*line(i, .70)), ao=False)


def mantle_pt(deg, t, off=0.0):
    a = math.radians(deg)
    bk = max(0.0, -math.cos(a))
    rx = float(np.interp(t, [0, .25, .5, .75, 1], [.112, .200, .280, .316, .322]))
    rz = float(np.interp(t, [0, .25, .5, .75, 1], [.104, .138, .158, .172, .178]))
    f = (math.cos(a * 8 + 1.1) + .5 * math.cos(a * 5)) * .0085 * t + off
    y = lerp(.752 - .012 * math.cos(a) - .055 * max(0.0, math.cos(a)) ** 2, .545 - .02 * math.cos(a) - .04 * bk ** 3, t) + .046 * math.sin(math.pi * t) * abs(math.sin(a))
    return Vector((math.sin(a) * (rx + f), y, math.cos(a) * (rz + f) - .004))


def mantle(b, torso, arms):
    def rule(co):
        t = smoothstep(.17, .28, abs(co[0])) * .5
        return {torso: 1 - t, arms[0 if co[0] > 0 else 1]: t} if t > 0 else {torso: 1.0}
    n = 40
    rng = random.Random(4)
    cut = [1.0 + .10 * (1 if i % 4 == 0 else (-1 if i % 4 == 2 else 0)) + .06 * (rng.random() - .5) for i in range(n)]
    cut.append(cut[0])
    ts = [0, .22, .45, .72, 1]
    grid = [[mantle_pt(360 * i / n - 180, t * lerp(1, cut[i], t ** 3)) for t in ts] for i in range(n + 1)]
    cloth(b, grid, .013, k.fade(COAT_DK, HOOD, .50, .66, 1), flat(LINING), rule, "torso", skip=2)
    b.add(vm.tube([mantle_pt(360 * i / 40 - 180, .74, .004) for i in range(41)], .0062, 4), PLAIN, rule, at="torso", color=flat(COAT_LT))
    # A loose scarf roll where the hood meets it.
    loop, secs = [], []
    for i in range(18):
        a = 2 * math.pi * i / 18
        loop.append((math.sin(a) * .134, .738 - .012 * math.cos(a) - .060 * max(0.0, math.cos(a)) ** 2 + .008 * math.sin(2 * a), math.cos(a) * .120))
        w = .034 * (1 + .14 * math.sin(5 * a))
        secs.append([(w * (1 + .15 * math.cos(3 * q + 4 * a)) * math.cos(q), w * .85 * math.sin(q)) for q in [2 * math.pi * m / 6 for m in range(6)]])
    b.add(k.sweep(loop, (0, 1, 0), secs, close=True), CLOTH, torso, at="torso", color=flat(COAT_DK))


def shoulder_plate(b, side, torso, arm, paint, dark):
    """A curved hull plate strapped over a shoulder. Returns a function that
    gives a place on it."""
    def pt(u, v, off=0.0):
        a, p = math.radians(58 * u), math.radians(lerp(2, 76, v))
        x, y, z = math.cos(p) * math.cos(a), math.sin(p), math.cos(p) * math.sin(a)
        return Vector((side * (.195 + (.160 + off) * x), .588 + (.150 + off) * y, (.158 + off) * z))

    def rule(co):
        return {torso: .55, arm: .45}
    grid = [[pt(u, v) for v in (0, .25, .5, .75, 1)] for u in [i / 4 - 1 for i in range(9)]]
    cloth(b, grid, .018, flat(paint), flat(RUBBER), rule, "torso", toward=(side, .6, 0), skip=1)
    rim = [pt(u, 0, .002) for u in [i / 4 - 1 for i in range(9)]] + [pt(1, v, .002) for v in (.33, .67, 1)] + [pt(u, 1, .002) for u in (.5, 0, -.5, -1)] + [pt(-1, v, .002) for v in (.67, .33)]
    b.add(k.sweep(rim, (side, .5, 0), k.ring_pts(.0100, .0100, 4), close=True), PLAIN, rule, at="torso", color=flat(dark))
    b.add(vm.tube([pt(u, .16, .007) for u in (-.8, -.4, 0, .4, .8)], .0085, 5), "team", rule, at="torso", ao=False)
    for u in (-.8, .8):
        for v in (.32, .86):
            b.add(vm.ellipsoid(.009, .009, .009, 6, 4), PLAIN, rule, at="torso", local=tr(*pt(u, v, .002)), color=flat(dark))
    centre = Vector((side * .195, .588, 0))
    return lambda u, v, off=.004: k.place(pt(u, v, off), pt(u, v, off) - centre), rule


def shoulders(b, torso, arms):
    # His right: a panel off Buoy Eleven, its number still on it.
    at, rule = shoulder_plate(b, -1, torso, arms[1], HALCYON, "7C939B")
    for u in (-.17, .17):
        b.add(k.bar(.020, .062, .008), PLAIN, rule, at="torso", local=at(u, .46), color=flat("2C5E8A"))
    # His left: a Kestrel hull plate with hazard bars, and the insulators.
    at, rule = shoulder_plate(b, 1, torso, arms[0], KESTREL, "3B3835")
    for i in range(3):
        b.add(k.bar(.018, .066, .008), PLAIN, rule, at="torso", local=at(-.40 + i * .25, .42) @ rot(z=-28), color=flat("2A2826"))
    m = tr(.268, .722, -.050) @ rot(x=-12, z=-26)
    b.add(vm.cylinder(.040, .034, .028, 12, .005), COPPER_INK, torso, at="torso", local=m)
    prof = [(.020, .024)]
    for i in range(3):
        y, r = .032 + i * .038, .044 - i * .006
        prof += [(r, y), (r * .96, y + .009), (.020, y + .017), (.018, y + .034)]
    b.add(vm.lathe(prof + [(.018, .146)], 11), CLOTH, torso, at="torso", local=m, color=flat(CERAMIC))
    b.add(vm.cylinder(.017, .012, .018, 8, .003), COPPER, torso, at="torso", local=m @ tr(0, .144, 0))
    b.add(vm.ellipsoid(.023, .023, .023, 10, 7), FEED, torso, at="torso", local=m @ tr(0, .176, 0), ao=False)
    b.add(vm.tube([m @ Vector((-.020, .150, 0)), m @ Vector((-.075, .100, -.040)), Vector((.145, .690, -.150)), Vector((.06, .670, -.190))], .0078, 5), PLAIN, torso, at="torso", color=flat(GLOVE))


# ------------------------------------------------------------------ dish

def bowl(r0, r1, a0, a1, cols, lift=0.0, deep=.052, size=.172):
    out = []
    for i in range(cols):
        a = math.radians(lerp(a0, a1, i / (cols - 1)))
        out.append([Vector((math.sin(a) * r, deep * (r / size) ** 2 + lift, math.cos(a) * r)) for r in [lerp(r0, r1, j / 4) for j in range(5)]])
    return out


def dish(b, torso):
    # Mast: a clamp on the plate, a copper-banded post, two braces, a cable.
    b.add(vm.cylinder(.048, .042, .034, 12, .006), CLOTH, torso, at="torso", local=tr(-.22, .722, 0), color=flat("2B343A"))
    b.add(vm.cylinder(.023, .020, .200, 10, .004), CLOTH, torso, at="torso", local=tr(-.22, .745, 0), color=flat("66777B"))
    for y in (.790, .880):
        b.add(vm.band(y, y + .020, .029, .029, 2, .012, 10), COPPER, torso, at="torso", local=tr(-.22, 0, 0))
    for z in (-1, 1):
        b.add(vm.tube([(-.268, .728, .070 * z), (-.232, .872, .016 * z)], .0078, 5), PLAIN, torso, at="torso", color=flat("4C5A60"))
    b.add(vm.tube([(-.225, .905, -.024), (-.255, .850, -.090), (-.205, .745, -.150), (-.120, .690, -.190)], .0085, 6), PLAIN, torso, at="torso", color=flat(GLOVE))
    d = b.bone("_dish")
    b.add(vm.cylinder(.030, .026, .040, 10, .005), COPPER_INK, d, at="_dish", local=tr(0, -.006, 0))
    m = tr(0, .150, .010) @ rot(x=52)
    for s in (-1, 1):
        b.add(k.sweep([(.0, .030, 0), (.034 * s, .050, -.004), (.040 * s, .098, -.012), (.036 * s, .128, -.006)], (0, 0, 1), k.chamfered(.026, .014, .004)), PLAIN, d, at="_dish", color=flat("4C5A60"), flat=True)
    b.add(vm.cylinder(.042, .032, .036, 12, .005), CLOTH, d, at="_dish", local=m @ tr(0, -.030, 0), color=flat("2B343A"))
    face, rear = k.srgb("C6D6CF"), k.srgb("8FA89F")
    cloth(b, bowl(.0, .172, 0, 360, 25), .010, lambda co: tuple(rear), lambda co: tuple(face * (.80 + .20 * smoothstep(.02, .16, math.hypot(co[0], co[2])))), d, "_dish", local=m)
    # A patch cut from somebody's ochre hull, ribs, a rolled rim.
    _, patch = k.shell(bowl(.070, .166, 28, 84, 5, .010), .003)
    b.add(patch, PLAIN, d, at="_dish", local=m, color=flat(KESTREL))
    for i in range(8):
        a = math.radians(45 * i + 22)
        b.add(vm.tube([m @ Vector((math.sin(a) * r, .052 * (r / .172) ** 2 + .012, math.cos(a) * r)) for r in (.034, .10, .166)], .0044, 3), PLAIN, d, at="_dish", color=flat("7F968E"))
    b.add(vm.torus(.173, .0095, 26, 5), COPPER, d, at="_dish", local=m @ tr(0, .050, 0))
    # Feed horn on three legs: it lights up when he casts.
    for i in range(3):
        a = math.radians(120 * i + 60)
        b.add(vm.tube([m @ Vector((math.sin(a) * .150, .050, math.cos(a) * .150)), m @ Vector((math.sin(a) * .018, .142, math.cos(a) * .018))], .0058, 5), PLAIN, d, at="_dish", color=flat(RUBBER))
    b.add(vm.lathe([(.012, .118), (.028, .132), (.028, .148), (.014, .160)], 12), COPPER, d, at="_dish", local=m)
    b.add(vm.ellipsoid(.031, .031, .031, 12, 8), FEED, d, at="_dish", local=m @ tr(0, .116, 0), ao=False)


# ------------------------------------------------------------------ cape

def cape(b, torso):
    # A yoke across the shoulder blades: copper bar, team light, five hooks.
    b.add(k.block(.460, .040, .030, .008), COPPER_INK, torso, at="torso", local=tr(0, .676, -.196), flat=True)
    b.add(k.block(.400, .018, .018, .004), "team", torso, at="torso", local=tr(0, .678, -.212), ao=False, flat=True)
    for i in range(5):
        name = "_cape[%d]" % i
        c = b.bone(name)
        length = .97 - (i % 2) * .17
        rng = random.Random(20 + i)
        z, spread = -.046 - .012 * (i % 2), (i - 2) * .030
        cols, rows = 7, 7
        cut = [1 - (.03, .17, .06, .0, .15, .02, .20)[(q * (1 + i % 2) + i) % 7] - .03 * rng.random() for q in range(cols)]
        grid = []
        for q in range(cols):
            u = q / (cols - 1) * 2 - 1
            col = []
            for j in range(rows):
                t = j / (rows - 1)
                s = t * lerp(1, cut[q], t * t)
                w = lerp(.058, .076 - .010 * abs(i - 2), t)
                col.append(Vector((u * w + spread * t, -.012 - s * length, z - .022 * math.sin(t * 2.6) + .015 * (.3 + t) * math.cos(u * 5.5 + i))))
            grid.append(col)
        # Two of the strips were cut from the stations' own flags.
        dark, light = (("2F5850", COAT), ("7E9698", "C6D3D4"), ("27493F", "4A7C70"), ("6E4E1E", "B9862F"), ("2F5850", COAT))[i]
        cloth(b, grid, .010, k.fade(dark, light, -length, -.10, 1), flat(LINING), c, name, toward=(0, 0, -1), skip=2)
        # Conductor braid down the middle to a charged tip.
        mid = [p + Vector((0, 0, -.007)) for p in grid[3]]
        b.add(vm.tube(mid, .0066, 3), PLAIN, c, at=name, color=flat(VIOLET))
        end = mid[-1]
        b.add(vm.lathe([(.006, .022), (.013, .014), (.015, -.006), (.010, -.016)], 7), COPPER, c, at=name, local=tr(*end))
        b.add(vm.loft([(-.012, .011, .011, 2), (-.034, .013, .013, 2), (-.068, .002, .002, 2)], 7, cap0=0, cap1=0), "tint", c, at=name, local=tr(*end), ao=False)
        b.add(vm.torus(.016, .0050, 8, 3), PLAIN, c, at=name, local=tr(0, -.012, z - .008) @ rot(x=90), color=flat(COAT_LT))


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.47, -.87)
    knee = vm.split(thigh, shin, -.47, .13)
    b.add(vm.loft([(.03, .076, .084, 2.2), (-.08, .082, .090, 2.2), (-.24, .076, .082, 2.2), (-.40, .068, .074, 2.2), (-.47, .068, .076, 2.2), (-.56, .066, .072, 2.2), (-.70, .058, .062, 2.2)],
                  12, cap0=0, cap1=None), SUIT, knee, at=name)
    # Kneepad in one station's paint on each side.
    b.add(vm.sphere_patch(.064, -66, 66, -62, 66, 7, 5, ry=.076, rz=.040, center=(0, -.470, .054)), CLOTH, vm.split(thigh, shin, -.47, .05), at=name, color=flat(KESTREL if side > 0 else HALCYON))
    for y in (-.415, -.530):
        b.add(vm.band(y - .009, y + .009, .076, .083, 2.2, .010, 14), PLAIN, thigh if y > -.47 else shin, at=name, color=flat(RUBBER))
    # Lineman's boots: dark leather, pale wraps, a slab of insulating rubber underfoot.
    dark = flat("38444A")
    b.add(vm.loft([(-.905, .064, .124, 2.8, 0, .038), (-.880, .068, .124, 2.6, 0, .038), (-.850, .064, .104, 2.4, 0, .026), (-.800, .059, .074, 2.2, 0, .006), (-.72, .064, .068, 2.1),
                   (-.62, .076, .080, 2.1)], 14, cap0=0, cap1=None), CLOTH, shin, at=name, color=dark)
    b.add(vm.loft([(-.950, .070, .134, 3, 0, .038), (-.932, .078, .142, 3, 0, .038), (-.900, .076, .138, 3, 0, .038)], 14, cap0=0, cap1=0), CLOTH, shin, at=name, color=flat(CERAMIC))
    b.add(vm.band(-.922, -.913, .079, .143, 3, .006, 12, cz=.038), PLAIN, shin, at=name, color=flat(RUBBER))
    b.add(vm.sphere_patch(.070, -86, 86, 4, 78, 8, 3, ry=.052, rz=.074, center=(0, -.900, .096)), PLAIN, shin, at=name, color=flat("55646A"))
    for i, (y, r) in enumerate(((-.655, .076), (-.697, .070), (-.739, .067), (-.781, .064))):
        b.add(vm.moved(vm.torus(r, .0145, 11, 3, 1.35), vm.scl(1, 1, 1.08)), PLAIN, shin, at=name, local=tr(0, y, .002) @ rot(x=5, z=(-10, 9, -8, 7)[i]), color=flat(WRAP))
    b.add(vm.band(-.638, -.606, .085, .089, 2.1, .014, 14), CLOTH, shin, at=name, color=flat(RUBBER))
    b.add(k.block(.030, .034, .014, .004), COPPER, shin, at=name, local=tr(.086 * side, -.622, 0) @ rot(y=90 * side), flat=True)


ELBOW, PALM = (.050, -.285, -.115), (0, -.580, 0)


def arm(b, name, side):
    a = b.bone(name)
    e = Vector((ELBOW[0] * side, ELBOW[1], ELBOW[2]))
    up, fo = hang((0, 0, 0), e), hang(e, PALM)
    # Coat sleeve, bunched at the elbow, with a turned-back cuff.
    rings = [(.055, .030, .032, 2), (.030, .066, .070, 2)]
    for i in range(6):
        y = -.005 - .048 * i
        rings += [(y, .078 - .002 * i, .082 - .002 * i, 2), (y - .026, .071 - .0015 * i, .075 - .0015 * i, 2)]
    b.add(grid_mesh([[(p[0], r[0], p[1]) for p in vm.superellipse(r[1], r[2], 2, 12)] for r in rings], cap0=True), CLOTH, a, at=name, local=up, color=k.fade(COAT_DK, COAT, -.26, -.04, 1))
    b.add(vm.ellipsoid(.068, .074, .070, 10, 6), CLOTH, a, at=name, local=tr(*e), color=flat(COAT_DK))
    b.add(vm.loft([(.010, .066, .068, 2), (-.030, .072, .074, 2), (-.066, .074, .076, 2)], 14, cap0=None, cap1=0), CLOTH, a, at=name, local=fo, color=flat(COAT_DK))
    b.add(vm.band(-.082, -.044, .083, .085, 2, .016, 14), CLOTH, a, at=name, local=fo, color=flat(COAT_LT))
    b.add(vm.band(-.140, -.116, .086, .090, 2, .012, 14), "team", a, at=name, local=up, ao=False)
    # Forearm: a rubber sleeve wound with a real copper coil, between two
    # ceramic rings, and a lead running into it from the sleeve.
    b.add(vm.loft([(-.06, .050, .052, 2), (-.15, .046, .048, 2), (-.236, .038, .040, 2)], 12, cap0=None, cap1=None), CLOTH, a, at=name, local=fo, color=flat(RUBBER))
    turns, per = 5, 8
    coil = []
    for i in range(turns * per + 1):
        t, q = i / (turns * per), 2 * math.pi * i / per
        r = lerp(.056, .049, t)
        coil.append((r * math.cos(q), lerp(-.104, -.192, t), r * math.sin(q)))
    b.add(vm.tube(coil, .0082, 3), COPPER, a, at=name, local=fo)
    for y, r in ((-.106, .066), (-.216, .057)):
        b.add(vm.band(y, y + .018, r, r, 2, .022, 12), CLOTH, a, at=name, local=fo, color=flat(CERAMIC))
    b.add(vm.tube([(.070 * side, -.03, .0), (.088 * side, -.075, .0), (.074 * side, -.112, .0), (.054 * side, -.125, 0)], .0090, 4), PLAIN, a, at=name, local=fo, color=flat(GLOVE))
    # Glove: a flared rubber cuff, an open hand and the emitter in its palm.
    b.add(vm.loft([(-.205, .054, .056, 2), (-.236, .040, .043, 2), (-.262, .034, .040, 2)], 12, cap0=0, cap1=None), CLOTH, a, at=name, local=fo, color=flat(GLOVE))
    hand = fo @ tr(0, -.248, 0) @ rot(y=0)
    b.add(k.open_hand(side, 1.15, 1.30), CLOTH, a, at=name, local=hand, color=flat(GLOVE))
    palm = hand @ tr(-.026 * side, -.070, .002) @ rot(z=90 * side)
    b.add(vm.lathe([(.034, -.006), (.036, .006), (.026, .012), (.020, .006)], 12, True, False), COPPER, a, at=name, local=palm)
    b.add(vm.ellipsoid(.021, .012, .021, 10, 6), ARC, a, at=name, local=palm @ tr(0, .007, 0), ao=False)
    b.add(k.block(.012, .040, .066, .004), COPPER, a, at=name, local=hand @ tr(.030 * side, -.062, .003), flat=True)
    for z in (-.020, .002, .024):
        b.add(vm.ellipsoid(.009, .012, .008, 6, 4), "tint", a, at=name, local=hand @ tr(.036 * side, -.062, z), ao=False)


# ------------------------------------------------------------------ the arc

def bolt(b):
    """The live arc. The script lays _arc along its X between the hands,
    one long, and shakes its Y, so the kinks jump."""
    q = b.bone("_arc")
    rng = random.Random(7)

    def strand(n, amp, r, x0=-.5, x1=.5, start=None, end=None):
        pts = []
        for i in range(n + 1):
            t = i / n
            w = math.sin(math.pi * t) ** .6 * amp
            s = 1 if i % 2 else -1
            pts.append(Vector((lerp(x0, x1, t) + (0 if i in (0, n) else rng.uniform(-.25, .25) / n), s * w * rng.uniform(.45, 1), w * rng.uniform(-1, 1))))
        if start is not None:
            pts[0] = start
        b.add(vm.tube(pts, r, 5, [r * (.55 if i in (0, n) else 1) for i in range(n + 1)] if end is None else [lerp(r, r * .15, i / n) for i in range(n + 1)]), ARC, q, at="_arc", ao=False)
        return pts
    main = strand(11, .017, .0100)
    strand(15, .026, .0046)
    # Forks that end in the air.
    for i, (dx, dy, dz) in ((3, (.085, .045, .04)), (5, (.080, -.042, .05)), (8, (-.075, .045, -.04))):
        p = main[i]
        d = Vector((dx, dy, dz))
        pts = [p, p + d * .35 + Vector((0, d.y * .25, 0)), p + d * .62 - Vector((0, d.y * .15, 0)), p + d]
        b.add(vm.tube(pts, .006, 4, [.0075, .0056, .0038, .0010]), ARC, q, at="_arc", ao=False)


# ------------------------------------------------------------------ things that hang

def trophies(b):
    # A stolen handset on its curly cord, left hip.
    q = b.bone("_handset")
    cord = [(.011 * math.cos(i * math.pi / 2), -i * .0060, .011 * math.sin(i * math.pi / 2)) for i in range(20)]
    b.add(vm.tube(cord, .0042, 3), PLAIN, q, at="_handset", color=flat(GLOVE))
    m = tr(.004, -.205, 0) @ rot(x=8)
    b.add(k.sweep([(0, .090, .026), (0, .078, .008), (0, .030, -.008), (0, -.030, -.008), (0, -.078, .008), (0, -.090, .026)], (1, 0, 0), k.chamfered(.036, .024, .006)), CLOTH, q, at="_handset", local=m, color=flat(KESTREL), flat=True)
    for y in (-.080, .080):
        b.add(vm.cylinder(.027, .024, .022, 10, .004), PLAIN, q, at="_handset", local=m @ tr(0, y, .016) @ rot(x=90), color=flat(RUBBER))
    # Identity plates off the buoys he has taken, right hip.
    q = b.bone("_tags")
    b.add(vm.torus(.022, .0050, 12, 4), COPPER, q, at="_tags", local=tr(0, -.016, 0) @ rot(z=90))
    for i, (c, z, a, l) in enumerate(((HALCYON, .026, 13, .125), (KESTREL, .0, 1, .150), (COAT_LT, -.026, -12, .115))):
        m = tr(-.006 - .004 * i, -.030, z * .5) @ rot(x=a) @ tr(0, -l * .5, 0) @ rot(y=-90)
        b.add(k.plate([(-.024, -l * .5), (.024, -l * .5), (.024, l * .5 - .014), (.012, l * .5), (-.012, l * .5), (-.024, l * .5 - .014)], .009, .002), CLOTH, q, at="_tags", local=m, color=flat(c), flat=True)
        for y in (.004, -.016, -.036):
            b.add(k.bar(.028 if y > -.03 else .016, .007, .003), PLAIN, q, at="_tags", local=m @ tr(0, y, .005), color=flat(RUBBER))


def build(b: vm.Build):
    hips, torso, h = b.bone("hips"), b.bone("torso"), b.bone("head")
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    body(b, hips, torso)
    skirt(b, hips, [b.leg(n, -.47, -.87)[0] for n in ("leg_l", "leg_r")])
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    arms = [b.bone("arm_l"), b.bone("arm_r")]
    mantle(b, torso, arms)
    shoulders(b, torso, arms)
    cape(b, torso)
    dish(b, torso)
    helmet(b, h)
    hood(b, h)
    headphones(b, h)
    trophies(b)
    bolt(b)
