"""Beepis, Marksman (Drifters): a slim courier pilot with a railgun longer than
the pilot is tall.

Made by Opus 5.6 (Dec 2026). A sealed white racing helmet with a swept tail, a
teal crest and a smoked visor whose light slit is broken into the ship's
three-note beep: short, longer, long. A white flight suit with teal guards and
folded sleeves, a courier satchel that is still sealed, and eleven tally marks
on the left thigh, one per reprint. Two turbine packs on a back frame. The
railgun is a teal courier rifle with an open two-prong muzzle and an amber buoy
capacitor bolted on top; the left hand slides on the rail under the barrel.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
TEAL = "paint2+ink"
TEALF = "paint2"
DARK = "trim+ink"
PAINT = "rgb:FFFFFF+ink"
FLAT = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"

AMBER, RUBBER, GLOVE = "E9A83A", "26232C", "3B3746"
STEEL, IRON, PAPER, BONE = "AEB6BD", "4B4A57", "EFE3C6", "E9E5DE"
CANVAS, CANVAS_D = "C98F3C", "8E5F28"


def col(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def side_on():
    """Turns a slab outline given as (z, y) to stand in the YZ plane."""
    return rot(y=-90)


def notes(b, bone, at, local, s, role, color=None):
    """The three-note mark: three bars, each taller than the last."""
    for i, h in enumerate((.45, .72, 1.0)):
        b.add(k.bar(.26 * s, h * s, .006), role, bone, at=at, local=local @ tr((i - 1) * .40 * s, (h - 1) * .5 * s, 0), color=color, ao=False)


# ------------------------------------------------------------------ helmet

HC = (0.0, .84, 0.0)


def helm(p):
    d = k.ell(p, (0, .012, -.006), (.147, .156, .160))
    d = k.su(d, k.ell(p, (0, -.078, .046), (.100, .074, .112)), .07)
    d = k.su(d, k.cap(p, (0, .055, -.09), (0, .062, -.225), .080, .022), .09)
    return np.maximum(d, -.150 - p[:, 1])


def on(yaw, pitch, lift=0.0):
    return k.on_field(helm, (0, 0, 0), yaw, pitch, lift, .4)[0]


def patch(yaws, lo, hi, lift, thick, rows=5):
    """A plate lying on the helmet; lo and hi give the pitch at each yaw."""
    g = [[on(y, lerp(lo(y), hi(y), j / (rows - 1)), lift) for j in range(rows)] for y in yaws]
    return k.shell(g, thick), [c[0] for c in g] + [c[-1] for c in reversed(g)]


def head(b, t):
    at, L = "_torso", tr(*HC)

    def put(bm, role, local=None, **kw):
        b.add(bm, role, t, at=at, local=L @ local if local is not None else L, **kw)
    put(k.sculpt(helm, (0, 0, 0), k.dense_front(16, 14), [-80, -62, -48, -35, -20, -5, 10, 22, 34, 46, 58, 72], .4), SUIT)
    # Smoked visor in a teal frame.
    yaws = [lerp(-80, 80, i / 18) for i in range(19)]
    def top(y):
        return 23 - 12 * (abs(y) / 80) ** 2.2
    def low(y):
        return -27 + 22 * (abs(y) / 80) ** 1.8
    (glass, back), edge = patch(yaws, low, top, .009, .012, 6)
    put(vm.merge(glass, back), METAL, ao=False, color=k.paint(lambda p: k.mix(k.srgb("141B25")[None].repeat(len(p), 0), k.srgb("2C6470"), k.step(-.05, .07, p[:, 1]))))
    put(vm.tube(edge + edge[:1], .0085, 6), TEAL)
    # The beep: short, longer, long.
    for y0, y1, n in ((-52, -44, 2), (-33, -14, 4), (-3, 50, 8)):
        (o, _), _ = patch([lerp(y0, y1, i / n) for i in range(n + 1)], lambda y: -4, lambda y: 4, .014, .006, 2)
        put(o, "core", ao=False)
    for y, ln in ((-60, .040), (-66, .026)):
        p = on(y, 11, .012)
        put(k.bar(.006, ln, .003), FLAT, k.place(p, p) @ rot(z=-22), color=col("BFE6EA"), ao=False)
    # Breather under the visor: a dark chin guard with two slots a side.
    (g, r), edge = patch([lerp(-44, 44, i / 10) for i in range(11)], lambda y: -58 + 10 * (abs(y) / 44) ** 2, lambda y: -35 + 5 * (abs(y) / 44) ** 2, .012, .014, 4)
    put(vm.merge(g, r), DARK)
    for i in (-2, -1, 1, 2):
        p = on(i * 13, -45, .014)
        put(k.bar(.009, .034, .005), FLAT, k.place(p, (p.x, -.03, p.z)) @ rot(z=-8 * i), color=col("7C8590"))
    p = on(0, -45, .016)
    put(vm.cylinder(.015, .013, .012, 12, .003), METAL, k.place(p, (0, -.03, 1)) @ rot(x=90), color=col(AMBER))
    # Crest fin along the top and down the tail, with an amber beacon.
    fin = [(.085, .135), (.075, .158), (.02, .186), (-.08, .214), (-.190, .222), (-.232, .206), (-.205, .165), (-.205, .10), (-.10, .10), (0, .13)]
    put(k.plate(fin, .024, .006), TEAL, side_on(), flat=True)
    put(k.plate([(.030, .1845), (-.08, .2165), (-.178, .2245), (-.172, .208), (-.08, .200), (.02, .172)], .030, .003), FLAT, side_on(), flat=True, color=col(BONE))
    put(vm.ellipsoid(.014, .014, .022, 10, 6), FLAT, tr(0, .213, -.232), color=col(AMBER), ao=False)
    # Two dark speed stripes running back from the visor, a seam round the tail.
    for s in (-1, 1):
        for pit, w in ((34, .016), (43, .008)):
            pts = [on(s * y, pit - .10 * (y - 40), .003) for y in range(38, 150, 14)]
            put(vm.ribbon(pts, [Vector(p) - Vector((0, 0, 0)) for p in pts], w, .006), TEALF)
        # Ear pod: teal housing, amber ring, dark grille.
        e = tr(.143 * s, -.004, -.012) @ rot(z=-90 * s)
        put(vm.cylinder(.052, .044, .034, 18, .007), TEAL, e)
        put(vm.torus(.034, .0055, 16, 5), METAL, e @ tr(0, .034, 0), color=col(AMBER))
        put(vm.cylinder(.027, .022, .012, 12, .003), FLAT, e @ tr(0, .029, 0), color=col(RUBBER))
        put(vm.cylinder(.009, .008, .010, 8), "tint", e @ tr(0, .036, 0), ao=False)
    # Exhaust vent on the back of the helmet.
    p = on(180, -20, .0)
    e = k.place(p, (0, -.25, -1))
    put(k.block(.110, .062, .020, .006), DARK, e, flat=True)
    for i in (-1, 0, 1):
        put(k.bar(.090, .007, .006), FLAT, e @ tr(0, i * .016, .011), color=col("7C8590"))
    # Neck: dark bellows and a steel lock ring with clasps.
    b.add(vm.loft([(.745, .088, .092, 2), (.735, .102, .104, 2), (.722, .092, .095, 2), (.708, .106, .106, 2), (.68, .098, .098, 2)], 18, cap0=None, cap1=None), DARK, t, at=at)
    b.add(vm.band(.690, .716, .128, .128, 2.1, .022, 24), METAL, t, at=at, color=col(STEEL))
    for a in (40, 140, 220, 320):
        b.add(k.block(.030, .038, .016, .004), METAL, t, at=at, flat=True, color=col(AMBER),
              local=tr(math.sin(math.radians(a)) * .129, .703, math.cos(math.radians(a)) * .129) @ rot(y=a))
    # Whip antenna from the left ear pod, on its own pivot.
    a = b.bone("_antenna")
    b.add(vm.cylinder(.013, .009, .040, 10, .002), METAL, a, at="_antenna", local=rot(x=-28), color=col(STEEL))
    whip = [(0, .035, -.018), (.006, .098, -.075), (.014, .142, -.150), (.022, .170, -.240)]
    b.add(vm.tube(whip, .004, 5, [.0055, .0045, .0038, .0035]), FLAT, a, at="_antenna", color=col(RUBBER))
    b.add(vm.ellipsoid(.012, .012, .012, 8, 6), "tint", a, at="_antenna", local=tr(*whip[-1]), ao=False)


# ------------------------------------------------------------------ torso

BODY = k.Skin([(.715, .098, .096), (.690, .150, .112), (.650, .194, .128), (.600, .212, .140), (.520, .208, .146), (.440, .192, .138),
               (.370, .170, .126), (.300, .158, .120), (.230, .162, .121), (.150, .174, .125), (.070, .182, .128)], 2.6)


def torso(b, t, hips):
    at = "_torso"
    waist = vm.split(t, hips, .15, .14)
    b.add(BODY.mesh(26, cap0=.1, cap1=None), SUIT, waist, at=at)
    b.add(vm.loft([(.12, .176, .126, 2.6), (.05, .182, .124, 2.6), (.0, .166, .108, 2.5), (-.05, .105, .078, 2.3)], 20, cap0=None, cap1=.35), SUIT, hips, at="_hips")
    # Flexible dark midriff in ribs.
    ribs = []
    for i in range(5):
        y = .372 - i * .026
        rx, rz = BODY.section(y)
        ribs += [(y, rx + .003, rz + .003, 2.6), (y - .013, rx + .010, rz + .010, 2.6)]
    b.add(vm.loft(ribs, 26, cap0=None, cap1=None), "trim", waist, at=at)
    # Teal crash vest: two chest plates with a dark zip between, one back plate.
    ys = [.640, .600, .550, .500, .450, .412]
    for s in (-1, 1):
        far = [58, 66, 70, 70, 64, 52]
        o, _ = BODY.sheet([5 * s] * 6, [f * s for f in far], ys, .016, .018, 9)
        b.add(o, TEAL, t, at=at)
        o, _ = BODY.sheet([22 * s] * 2, [50 * s] * 2, [.462, .440], .021, .006, 4)
        b.add(o, FLAT, t, at=at, color=col(BONE))
    pts = [BODY.on(0, y, .007)[0] for y in (.66, .60, .54, .48, .41)]
    b.add(vm.ribbon(pts, [(0, 0, 1)] * 5, .022, .010), "trim", t, at=at)
    p, n = BODY.on(0, .618, .012)
    b.add(k.block(.020, .034, .010, .003), METAL, t, at=at, local=k.place(p, n), flat=True, color=col(AMBER))
    p, n = BODY.around(36, .560, .020)
    notes(b, t, at, k.place(p, n), .062, FLAT, col("FFD166"))
    # Pack harness: straps over both shoulders to the belt, with buckles.
    for s in (-1, 1):
        pts, nr = [], []
        for y in (.225, .30, .37, .44, .52, .60, .655):
            p, n = BODY.on(s * lerp(.118, .142, (y - .22) / .44), y, .026 if y > .40 else .016)
            pts.append(p)
            nr.append(n)
        pts += [Vector((s * .146, .708, .045)), Vector((s * .146, .712, -.045)), Vector((s * .142, .655, -.140))]
        nr += [Vector((0, 1, .35)), Vector((0, 1, -.35)), Vector((0, .3, -1))]
        b.add(vm.ribbon(pts, nr, .036, .011), "trim", t, at=at)
        p, n = BODY.on(s * .127, .395, .024)
        b.add(k.block(.050, .036, .014, .004), METAL, t, at=at, local=k.place(p, n), flat=True, color=col(STEEL))
    # Satchel strap: right shoulder to left hip, over everything.
    pts, nr = [Vector((-.150, .700, -.060)), Vector((-.142, .726, .010))], [Vector((0, 1, -.4)), Vector((0, 1, .2))]
    for i in range(9):
        q = i / 8
        p, n = BODY.around(lerp(-46, 86, q), lerp(.655, .185, q ** .93), .032)
        pts.append(p)
        nr.append(n)
    b.add(vm.ribbon(pts, nr, .044, .010), PAINT, waist, at=at, color=col(CANVAS_D))
    p, n = BODY.around(lerp(-46, 86, .40), lerp(.655, .185, .40 ** .93), .036)
    b.add(k.block(.056, .034, .014, .004), METAL, t, at=at, local=k.place(p, n) @ rot(z=-38), flat=True, color=col(AMBER))
    # Belt: dark webbing with the team light all the way round.
    rx, rz = BODY.section(.20)
    b.add(vm.band(.170, .236, rx + .014, rz + .014, 2.6, .022, 28), DARK, waist, at=at)
    b.add(vm.band(.188, .218, rx + .021, rz + .021, 2.6, .014, 28), "team", waist, at=at, ao=False)
    b.add(k.block(.066, .060, .024, .006), METAL, waist, at=at, local=tr(0, .203, rz + .018), flat=True, color=col(STEEL))
    # The beeper on the right hip: a small radio with three buttons.
    p, n = BODY.around(-74, .13, .030)
    e = k.place(p, n)
    b.add(k.block(.070, .096, .042, .008), DARK, hips, at="_hips", local=e, flat=True)
    b.add(k.bar(.046, .030, .006), "tint", hips, at="_hips", local=e @ tr(0, .022, .021), ao=False)
    for i in range(3):
        b.add(k.bar(.011, .011, .008), FLAT, hips, at="_hips", local=e @ tr((i - 1) * .018, -.018, .021), color=col("FFD166"), ao=False)


def satchel(b):
    """The courier satchel, still sealed: flap, straps, seal and address label.
    Its strap ends at the pivot, so it swings from there."""
    s = b.bone("_satchel")
    at = "_satchel"
    e = tr(.050, -.115, .0) @ rot(z=5) @ rot(y=90)
    body = vm.rbox(.215, .175, .080, .24, 2)
    b.add(body, PAINT, s, at=at, local=e, color=col(CANVAS))
    # Flap: over the top and two thirds down the outside.
    prof = [(-.044, .040), (-.040, .094), (.0, .101), (.041, .092), (.049, .045), (.050, -.010), (.047, -.044)]
    rows = []
    for i in range(9):
        x = lerp(-.112, .112, i / 8)
        cut = .020 * (abs(i - 4) / 4) ** 2.5
        rows.append([(x, y + (cut if j == 6 else 0), z) for j, (z, y) in enumerate(prof)])
    o, _ = k.shell(rows, .008)
    b.add(o, PAINT, s, at=at, local=e, color=col("DBA24A"))
    b.add(vm.tube([r[-1] for r in rows], .005, 5), FLAT, s, at=at, local=e, color=col(CANVAS_D))
    for x in (-.070, .070):
        b.add(k.bar(.022, .110, .007), FLAT, s, at=at, local=e @ tr(x, -.012, .052), color=col(CANVAS_D))
        b.add(k.block(.032, .024, .012, .003), METAL, s, at=at, local=e @ tr(x, -.040, .055), flat=True, color=col(STEEL))
    b.add(k.bar(.082, .064, .005), FLAT, s, at=at, local=e @ tr(0, .026, .052), color=col(PAPER))
    notes(b, s, at, e @ tr(0, .026, .055), .044, FLAT, col("2F6F75"))
    b.add(vm.cylinder(.019, .017, .009, 12, .002), FLAT, s, at=at, local=e @ tr(0, -.046, .050) @ rot(x=90), color=col("C8453B"))
    # Straps to the belt.
    for x in (-.085, .085):
        b.add(vm.ribbon([(.018, .062, -x), (.030, .0, -x), (.030, -.045, -x)], [(1, .1, 0)] * 3, .034, .009), FLAT, s, at=at, color=col(CANVAS_D))


# ------------------------------------------------------------------ thruster packs

def packs(b, t):
    at = "_torso"
    # Back frame: a dark plate, two cross arms, a white spine with team light.
    b.add(k.plate(k.chamfered(.22, .34, .05), .050, .010), DARK, t, at=at, local=tr(0, .475, -.155), flat=True)
    for y in (.57, .39):
        b.add(k.block(.30, .042, .052, .008), METAL, t, at=at, local=tr(0, y, -.196), flat=True, color=col(IRON))
    b.add(k.plate(k.chamfered(.075, .36, .02), .050, .008), SUIT, t, at=at, local=tr(0, .485, -.208), flat=True)
    b.add(k.bar(.020, .26, .008), "team", t, at=at, local=tr(0, .485, -.235), ao=False)
    for i in range(2):
        name = "_packs[%d]" % i
        p = b.bone(name)
        s = -1 if i == 0 else 1
        # Everything is built on the flame's own line, exit at y .06.
        e = tr(0, -.38, 0) @ rot(x=-12)

        def put(bm, role, local=None, **kw):
            b.add(bm, role, p, at=name, local=e @ local if local is not None else e, **kw)
        put(vm.loft([(.215, .083, .083, 2), (.235, .096, .096, 2), (.33, .101, .101, 2), (.45, .100, .100, 2), (.53, .094, .094, 2), (.565, .086, .086, 2)], 16, cap0=None, cap1=None), TEAL)
        # Intake: rolled white lip, dark throat, spinner and blades.
        put(vm.loft([(.548, .088, .088, 2), (.572, .098, .098, 2), (.592, .094, .094, 2), (.598, .083, .083, 2), (.585, .074, .074, 2), (.555, .070, .070, 2)], 16, cap0=None, cap1=0), SUIT)
        put(vm.lathe([(.070, .560), (.030, .563), (.026, .585), (.012, .612), (.002, .622)], 8), METAL, color=col(STEEL))
        for a in range(0, 360, 45):
            put(k.bar(.046, .004, .020), FLAT, rot(y=a) @ tr(.050, .578, 0) @ rot(x=32), color=col("8D949E"))
        # Bands: team light, white panel, rivet strip.
        put(vm.band(.462, .490, .107, .107, 2, .014, 16), "team", ao=False)
        put(vm.band(.255, .282, .1035, .1035, 2, .012, 16), METAL, color=col(IRON))
        o, _ = k.shell([[(math.sin(a) * .1035, y, math.cos(a) * .1035) for y in (.30, .36, .43)] for a in [math.radians(lerp(180 - 38, 180 + 38, j / 6)) for j in range(7)]], .006)
        put(o, FLAT, color=col(BONE))
        notes(b, p, name, e @ tr(0, .365, -.1055) @ rot(y=180), .070, FLAT, col("E9A83A"))
        # Bell: petals, colored by heat toward the exit.
        heat = lambda co: tuple(k.srgb("5A5866") * (1 - q) + (k.srgb("B98A4E") * (1 - r) + k.srgb("46608C") * r) * q
                                for q, r in [(vm.smoothstep(.19, .12, co.y), vm.smoothstep(.12, .065, co.y))])[0]
        put(vm.loft([(.225, .078, .078, 2), (.200, .068, .068, 2), (.180, .074, .074, 2), (.120, .090, .090, 2), (.065, .098, .098, 2), (.062, .088, .088, 2), (.12, .078, .078, 2), (.16, .055, .055, 2)],
                    16, cap0=None, cap1=0), METAL, color=heat)
        for a in range(0, 360, 45):
            c, d = math.sin(math.radians(a)), math.cos(math.radians(a))
            put(vm.tube([(c * .078, .176, d * .078), (c * .094, .120, d * .094), (c * .101, .070, d * .101)], .0055, 3), METAL, color=heat)
        put(vm.torus(.074, .007, 14, 4), "tint", tr(0, .196, 0), ao=False)
        # Swept fin on the outside, amber tipped, and a feed pipe inside.
        fin = [(.086, .275), (.180, .175), (.205, .190), (.195, .275), (.150, .385), (.086, .455)]
        put(k.plate([(x * s, y) for x, y in fin][::s], .020, .006), SUIT, rot(y=22 * s), flat=True)
        tip = [(.168, .188), (.180, .175), (.205, .190), (.195, .275), (.182, .306)]
        put(k.plate([(x * s, y) for x, y in tip][::s], .027, .004), FLAT, rot(y=22 * s), flat=True, color=col(AMBER))
        put(vm.tube([(-s * .070, .245, -.080), (-s * .098, .30, -.070), (-s * .098, .42, -.070), (-s * .070, .50, -.080)], .010, 6), METAL, color=col(IRON))


# ------------------------------------------------------------------ limbs

def limb(b, name, length, bow, out, hand_side, rod, rod_off):
    """One arm with a set bend: shoulder at the origin, hand at (0, -length, 0)
    on the gun. `bow` is how far the elbow stands off, toward `out` (torso
    space). `rod` is the way the held bar runs in gun space, index finger end."""
    bone = b.bone(name)
    m, g = b.mat(name), b.mat("_gun")
    inv = m.inverted()
    d = inv.to_3x3() @ Vector(out)
    d.y = 0
    d = d.normalized() * bow
    elbow = Vector((d.x, -length * .50, d.z))
    hand = inv @ (m @ Vector((0, -length, 0)) + g.to_3x3() @ Vector(rod_off))
    # A sleeve along the bend, folds gathered at the elbow.
    keys = [Vector((0, .055, 0)), Vector((0, 0, 0)), elbow * .5, elbow * .86, elbow, elbow.lerp(hand, .16), elbow.lerp(hand, .5), elbow.lerp(hand, .80)]
    dist = [0]
    for a, c in zip(keys, keys[1:]):
        dist.append(dist[-1] + (c - a).length)

    def along(u):
        x = u * dist[-1]
        q = [float(np.interp(x, dist, [p[i] for p in keys])) for i in range(3)]
        lo = [float(np.interp(x - .03, dist, [p[i] for p in keys])) for i in range(3)]
        hi = [float(np.interp(x + .03, dist, [p[i] for p in keys])) for i in range(3)]
        return Vector([(q[i] * 2 + lo[i] + hi[i]) / 4 for i in range(3)])
    ue = dist[4] / dist[-1]
    us = [0, .06, .14, .24, .34, ue - .13, ue - .09, ue - .05, ue - .01, ue + .03, ue + .07, ue + .12, ue + .17, .90, 1]
    rs = [.030, .062, .070, .067, .062, .062, .056, .061, .055, .060, .053, .057, .052, .047, .043]
    b.add(vm.tube([along(u) for u in us], .06, 14, rs), SUIT, bone, at=name)

    def frame(p, axis, front):
        y = Vector(axis).normalized()
        z = Vector(front)
        z = (z - y * z.dot(y)).normalized()
        x = y.cross(z)
        return tr(*p) @ vm.Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))
    fore = (hand - elbow)
    # Elbow pad, forearm guard on the outside, dark cuff.
    e = frame(elbow, elbow, d)
    b.add(vm.ellipsoid(.040, .050, .026, 12, 7), TEAL, bone, at=name, local=e @ tr(0, 0, .046))
    f = frame(elbow, -fore, d)
    n = fore.length
    rows = [[(math.sin(a) * r, -n * v, math.cos(a) * r) for v, r in ((.27, .064), (.45, .063), (.66, .056))] for a in [math.radians(lerp(-82, 82, i / 8)) for i in range(9)]]
    o, _ = k.shell(rows, .010)
    b.add(o, TEAL, bone, at=name, local=f)
    b.add(vm.loft([(-n * .68, .053, .053, 2), (-n * .72, .058, .058, 2), (-n * .82, .056, .056, 2), (-n * .85, .049, .049, 2)], 14, cap0=0, cap1=0), DARK, bone, at=name, local=f)
    b.add(vm.torus(.0575, .0055, 14, 4), METAL, bone, at=name, local=f @ tr(0, -n * .77, 0), color=col(AMBER))
    # Delivery slate on the left forearm.
    if hand_side < 0:
        b.add(k.block(.062, .080, .016, .004), DARK, bone, at=name, local=f @ tr(0, -n * .46, .066), flat=True)
        b.add(k.bar(.046, .060, .004), "tint", bone, at=name, local=f @ tr(0, -n * .46, .075), ao=False)
    # Glove closed round the held bar.
    z = inv.to_3x3() @ (g.to_3x3() @ Vector(rod))
    b.add(k.fist(hand_side, .018), PAINT, bone, at=name, local=frame(hand, elbow - hand, z), color=col(GLOVE))
    h = frame(hand, elbow - hand, z)
    b.add(k.bar(.012, .044, .060), FLAT, bone, at=name, local=h @ tr(-.056 * hand_side, .014, 0), color=col("5FB8B2"))
    # Shoulder: a rounded teal cap with a team light on its rim.
    side = 1 if m.translation.x > 0 else -1
    s = inv.to_3x3().to_4x4() @ tr(.008 * side, .012, 0) @ rot(z=-24 * side)
    b.add(vm.sphere_patch(.090, 0, 360, 2, 88, 16, 4, ry=.082, rz=.092), TEAL, bone, at=name, local=s)
    b.add(vm.sphere_patch(.084, 0, 360, -4, 60, 12, 2, ry=.076, rz=.086), "trim", bone, at=name, local=s)
    ring = [(.092 * math.cos(2 * math.pi * i / 16), .002, .094 * math.sin(2 * math.pi * i / 16)) for i in range(16)]
    b.add(k.sweep(ring, (0, 1, 0), k.ring_pts(.0075, .006, 5), close=True), "team", bone, at=name, local=s, ao=False)
    b.add(k.block(.030, .012, .100, .004), FLAT, bone, at=name, local=s @ tr(0, .080, 0), color=col(BONE), flat=True)


def leg(b, name, s):
    th, sh = b.leg(name, -.47, -.87)
    knee = vm.split(th, sh, -.47, .13)
    rings = [(.07, .070, .090), (.0, .086, .106), (-.08, .092, .106), (-.17, .087, .096), (-.26, .078, .087), (-.36, .070, .078), (-.405, .070, .078),
             (-.445, .065, .073), (-.485, .068, .075), (-.53, .061, .068), (-.62, .062, .070), (-.72, .056, .062)]
    b.add(vm.loft([(y, x, z, 2.2) for y, x, z in rings], 16, cap0=.4, cap1=None), SUIT, knee, at=name)

    def guard(rows, ang, lift, role, bone, turn=0, color=None, thick=.012, cols=8):
        g = []
        for i in range(cols):
            a = math.radians(turn + lerp(-ang, ang, i / (cols - 1)))
            g.append([(math.sin(a) * (rx + lift), y, math.cos(a) * (rz + lift)) for y, rx, rz in rows])
        o, _ = k.shell(g, thick)
        b.add(o, role, bone, at=name, color=color)
        return g
    # Hip plate hanging from the belt, a dark seam down the back.
    guard([(-.105, .092, .108), (-.03, .091, .108), (.035, .083, .103)], 46, .008, TEAL, th, turn=36 * s, cols=7)
    b.add(vm.ribbon([(0, y, -z) for y, z in ((-.02, .110), (-.14, .103), (-.26, .091), (-.36, .082))], [(0, 0, -1)] * 4, .022, .006), "trim", th, at=name)
    b.add(vm.band(-.665, -.635, .068, .076, 2.2, .010, 14), "trim", sh, at=name)
    # Shin guard with a white stripe, knee cup, harness loop round the thigh.
    guard([(-.79, .073, .083), (-.73, .073, .083), (-.64, .069, .080), (-.555, .072, .082)], 68, .008, TEAL, sh)
    b.add(vm.ribbon([(0, -.78, .095), (0, -.72, .095), (0, -.64, .093), (0, -.565, .095)], [(0, 0, 1)] * 4, .020, .006), FLAT, sh, at=name, color=col(BONE))
    cup = vm.split(th, sh, -.47, .05)
    b.add(vm.ellipsoid(.052, .058, .032, 14, 8), TEAL, cup, at=name, local=tr(0, -.468, .066))
    b.add(vm.ellipsoid(.030, .034, .014, 10, 6), FLAT, cup, at=name, local=tr(0, -.466, .090), color=col(BONE))
    b.add(vm.band(-.160, -.125, .094, .106, 2.2, .014, 16), "trim", th, at=name)
    b.add(k.block(.036, .046, .016, .004), METAL, th, at=name, local=tr(.0, -.142, .108), flat=True, color=col(STEEL))
    if s > 0:
        # Eleven reprints: two bundles of five and one more.
        g = guard([(-.36, .074, .082), (-.27, .080, .088), (-.18, .086, .094)], 46, .005, DARK, th, turn=78)
        def mark(u, y, w, h, tilt, lift, role, color=None):
            a = math.radians(78 + u)
            r = lerp(.094, .104, (y + .36) / .18) + lift
            p = Vector((math.sin(a) * r * .97, y, math.cos(a) * r))
            b.add(k.bar(w, h, .005), role, th, at=name, local=k.place(p, (math.sin(a), 0, math.cos(a))) @ rot(z=tilt), color=color, ao=False)
        for y, n in ((-.212, 5), (-.268, 5), (-.324, 1)):
            for i in range(min(n, 4)):
                mark(-27 + i * 17, y, .0085, .042, 0, .002, "tint")
            if n == 5:
                mark(-1.5, y, .0085, .096, -66, .009, FLAT, col(AMBER))
    else:
        # Cargo pocket with a flap and two pens.
        e = tr(-.086, -.27, .0) @ rot(y=-90)
        b.add(vm.rbox(.110, .125, .036, .3, 1), SUIT, th, at=name, local=e)
        b.add(k.block(.118, .042, .046, .006), TEAL, th, at=name, local=e @ tr(0, .050, 0), flat=True)
        b.add(k.bar(.018, .016, .006), METAL, th, at=name, local=e @ tr(0, .038, .024), color=col(AMBER))
    # Pilot boot: dark, teal toe, thick rubber sole, two straps.
    boot = [(-.930, .064, .118, 2.8, 0, .056), (-.912, .072, .125, 2.8, 0, .056), (-.875, .070, .108, 2.5, 0, .042), (-.830, .062, .078, 2.3, 0, .014), (-.77, .064, .070, 2.2), (-.725, .070, .076, 2.2), (-.712, .066, .072, 2.2)]
    b.add(vm.loft(boot, 16, cap0=0, cap1=0), PAINT, sh, at=name, color=col(GLOVE))
    b.add(vm.loft([(-.952, .070, .124, 3, 0, .056), (-.925, .077, .131, 3, 0, .056)], 16, cap0=0, cap1=0), PAINT, sh, at=name, color=col(RUBBER))
    b.add(vm.sphere_patch(.083, -80, 80, 0, 80, 10, 4, ry=.064, rz=.090, center=(0, -.926, .102)), TEAL, sh, at=name)
    for y, rx, rz, cz in ((-.852, .069, .096, .029), (-.795, .066, .077, .008)):
        b.add(vm.band(y - .012, y + .012, rx, rz, 2.3, .010, 16, cz=cz), "trim", sh, at=name)
        b.add(k.block(.014, .030, .030, .003), METAL, sh, at=name, local=tr(rx * s, y, cz), flat=True, color=col(AMBER))


# ------------------------------------------------------------------ the railgun

def gun(b):
    g, at = b.bone("_gun"), "_gun"
    lie = rot(x=90)   # a shape built along +Y runs along +Z

    def put(bm, role, local=None, **kw):
        b.add(bm, role, g, at=at, local=local, **kw)
    # Barrel shroud: a teal eight-sided sleeve in three lengths, dark between.
    sec = k.chamfered(.094, .100, .026)
    put(k.sweep([(0, .012, z) for z in (.06, .3, .55, .8, 1.02)], (1, 0, 0), k.chamfered(.076, .080, .02)), "trim")
    for z0, z1 in ((.10, .255), (.345, .505), (.595, .755), (.845, .985)):
        put(k.bevel(k.sweep([(0, .012, z0), (0, .012, z1)], (1, 0, 0), sec), .005), TEAL, flat=True)
    # Charge rail in a white channel on top.
    put(k.sweep([(0, .066, .08), (0, .066, .55), (0, .066, 1.0)], (1, 0, 0), k.chamfered(.062, .030, .008)), DARK, flat=True)
    put(k.bar(.032, .026, 1.0), "var:_rail_mat", tr(0, .082, .60), ao=False)
    # Two long rails that run on past the shroud as an open fork.
    for s in (-1, 1):
        pts = [(s * .058, .010, .12), (s * .058, .010, .95), (s * .060, .010, 1.04), (s * .070, .010, 1.12), (s * .070, .010, 1.30), (s * .056, .010, 1.385)]
        ws = [(.026, .056), (.026, .056), (.028, .070), (.030, .092), (.030, .084), (.020, .044)]
        put(k.sweep(pts, (1, 0, 0), [k.chamfered(w, h, .007) for w, h in ws]), PAINT, flat=True, color=col(IRON))
        put(k.bar(.008, .034, .19), "tint", tr(s * .054, .010, 1.205), ao=False)
        put(k.block(.036, .100, .030, .006), FLAT, tr(s * .070, .010, 1.150), flat=True, color=col(AMBER))
        for i in range(4):
            put(k.bar(.006, .040, .014), FLAT, tr(s * .0865, .010, 1.20 + i * .026), color=col(BONE))
    # Breech block at the fork's root, with the core light between the prongs.
    put(k.block(.120, .120, .090, .014), DARK, tr(0, .010, 1.035), flat=True)
    put(vm.cylinder(.036, .028, .050, 14, .004), METAL, tr(0, .010, 1.078) @ lie, color=col(STEEL))
    put(vm.ellipsoid(.034, .034, .048, 14, 8), "core", tr(0, .010, 1.150), ao=False)
    # Three charge coils: horseshoes, open below for the sliding hand.
    for z in (.30, .55, .80):
        arc = [math.radians(lerp(-52, 232, i / 11)) for i in range(12)]
        put(vm.tube([(math.cos(a) * .086, .014 + math.sin(a) * .090, z) for a in arc], .020, 6), DARK)
        for d in (-.022, .022):
            put(vm.tube([(math.cos(a) * .092, .014 + math.sin(a) * .096, z + d) for a in arc[1:-1]], .007, 4), METAL, color=col("C27A45"))
        put(vm.tube([(math.cos(a) * .1035, .014 + math.sin(a) * .1075, z) for a in arc[1:-1]], .0055, 4), "tint", ao=False)
    # Hand rail under the barrel.
    put(vm.cylinder(.016, .016, .92, 10), METAL, tr(0, -.088, .085) @ lie, color=col(STEEL))
    for z in (.085, 1.0):
        put(k.block(.034, .080, .034, .006), DARK, tr(0, -.064, z), flat=True)
    # Receiver: white housing, dark lower, teal side plates, recoil pad.
    prof = [(-.125, -.030), (-.105, -.062), (.020, -.066), (.095, -.052), (.105, .040), (.070, .078), (-.075, .078), (-.125, .050)]
    put(k.plate(prof, .098, .010), DARK, side_on(), flat=True)
    put(k.plate([(-.100, .000), (.080, .000), (.085, .040), (.060, .068), (-.070, .068), (-.105, .044)], .112, .006), SUIT, side_on(), flat=True)
    for s in (-1, 1):
        for i in range(3):
            put(k.bar(.006, .030, .010), FLAT, tr(s * .057, .034, -.060 + i * .024) @ rot(x=-18), color=col(RUBBER))
        put(vm.cylinder(.012, .010, .008, 10, .002), METAL, tr(s * .055, .034, .045) @ rot(z=-90 * s), color=col(AMBER))
    # Pistol grip and trigger guard.
    grip = tr(0, -.125, -.080) @ rot(x=-15)
    put(vm.loft([(-.075, .021, .027, 2.6), (-.06, .022, .029, 2.6), (0, .019, .025, 2.6), (.075, .022, .030, 2.6)], 12, cap0=.2, cap1=0), PAINT, grip, color=col(RUBBER))
    put(vm.tube([(0, -.060, .050), (0, -.105, .046), (0, -.122, .010), (0, -.112, -.045)], .006, 5), METAL, color=col(STEEL))
    # The buoy capacitor, bolted on top: amber drum, white band, caged glass.
    c = tr(-.016, .148, .052) @ vm.scl(.88, .88, .88)   # small enough to pass the helmet when the gun is shouldered
    put(vm.lathe([(.040, 0), (.060, .010), (.068, .028), (.068, .115), (.062, .130)], 14), PAINT, c @ lie, color=lambda co: tuple(k.srgb("F2EEE6" if .052 < co.y < .092 else "E8942E")))
    put(vm.lathe([(.046, .125), (.050, .135), (.050, .215), (.046, .225)], 12), "tint", c @ lie, ao=False)
    for q in range(6):
        a = math.radians(q * 60 + 30)
        put(vm.tube([(math.cos(a) * .058, math.sin(a) * .058, .125), (math.cos(a) * .060, math.sin(a) * .060, .175), (math.cos(a) * .056, math.sin(a) * .056, .230)], .0065, 5), METAL, c, color=col(STEEL))
    put(vm.lathe([(.052, .218), (.066, .224), (.066, .244), (.050, .258), (.022, .266)], 14), PAINT, c @ lie, color=col("E8942E"))
    for z in (.028, .112):
        put(vm.torus(.069, .006, 14, 4), METAL, c @ tr(0, 0, z) @ lie, color=col(IRON))
    put(k.block(.060, .040, .110, .006), DARK, tr(0, .088, .090), flat=True)
    put(k.block(.050, .050, .040, .006), DARK, tr(0, .085, .262), flat=True)
    # Two cables from the capacitor to the first coil and on along the barrel.
    for s in (-1, 1):
        put(vm.tube([(s * .030 - .012, .146, .275), (s * .052, .146, .325), (s * .070, .110, .375), (s * .072, .066, .440), (s * .072, .062, .520)], .009, 6), PAINT, color=col("E8942E" if s > 0 else RUBBER))
    # Scope on the left of the drum.
    e = tr(.098, .150, -.045) @ lie
    put(vm.lathe([(.024, 0), (.026, .008), (.026, .040), (.020, .055), (.020, .150), (.030, .185), (.032, .225), (.028, .230)], 12), DARK, e)
    put(vm.ellipsoid(.026, .008, .026, 12, 5), "core", e @ tr(0, .229, 0), ao=False)
    for z in (.035, .110):
        put(k.block(.064, .018, .020, .003), METAL, tr(.062, .118, z - .01) @ rot(z=38), flat=True, color=col(STEEL))
    # Parcel tag on a string, swinging from under the muzzle.
    t = b.bone("_tag")
    b.add(vm.tube([(0, .012, 0), (.004, -.03, .002), (0, -.062, 0)], .0035, 4), FLAT, t, at="_tag", color=col(PAPER))
    tag = [(-.030, -.165), (.030, -.165), (.030, -.078), (.014, -.056), (-.014, -.056), (-.030, -.078)]
    b.add(k.plate(tag, .008, .002), PAINT, t, at="_tag", local=side_on(), color=col(PAPER), flat=True)
    b.add(k.bar(.011, .018, .061), FLAT, t, at="_tag", local=tr(0, -.150, 0), color=col("C8453B"))
    for i in range(2):
        b.add(k.bar(.010, .007, .040), FLAT, t, at="_tag", local=tr(0, -.100 - i * .018, 0), color=col(IRON))


def build(b: vm.Build):
    hips, t = b.bone("_hips"), b.bone("_torso")
    for p in ("_flame_l", "_flame_r"):
        b.keep_part(p)
    leg(b, "_leg_l", 1)
    leg(b, "_leg_r", -1)
    torso(b, t, hips)
    satchel(b)
    packs(b, t)
    limb(b, "_arm_r", .46, .13, (-1, -.25, -.8), 1, (0, .966, -.259), (0, 0, 0))
    limb(b, "_arm_l", .62, .11, (.7, -1, -.1), -1, (0, 0, 1), (0, -.018, 0))
    gun(b)
    head(b, t)
