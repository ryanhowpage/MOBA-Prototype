"""Salvor, Engage (Drifters): the salvage tug pilot, short and planted.

Made by Opus 5.6 (Dec 2026): a deep-sea diver's rig for the nebula. A sealed
copper helmet with one great round window of dark green glass, bolted to a
copper breastplate that carries a welded hull patch; a baggy sea-green canvas
suit, a belt of lead weights and heavy magnet boots with lit soles. On the back
rides the winch unbolted from the tug Patience: a toothed drum of steel cable
in a frame, with a motor and a funnel. The lime tow line runs from it over the
right shoulder to a pay-out grip and the yellow cargo hook. A tug's tire
fender guards the left shoulder, and a brass scale hangs at the belt, because
the old salvage rate is charged by the kilo.
"""

import math

import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
DARK = "trim+ink"
COPPER = "paint2+ink"
CREAM = "accent+ink"
STEEL = "rgb:A9AFA8+metal+ink"
IRON = "rgb:4B5350+metal+ink"
RUBBER = "rgb:191D1D+ink"
LEATHER = "rgb:7A4B2C+ink"
YELLOW = "rgb:E6CF3E+ink"
BRASS = "rgb:D0A548+metal"
PAINTED = "rgb:FFFFFF"

# The body sits a little forward, clear of the drum.
AHEAD = tr(0, 0, .030)
BODY = k.Skin([(.63, .150, .135), (.57, .225, .165), (.48, .272, .184), (.36, .288, .198), (.24, .294, .206), (.12, .284, .200),
               (.02, .262, .188), (-.08, .215, .165)], 2.5)
PLATE = k.Skin([(.640, .188, .172), (.600, .212, .184), (.555, .254, .200), (.500, .284, .212), (.440, .299, .220), (.395, .308, .227)], 2.5)
OUTER = k.Skin([(.640, .188, .172), (.600, .212, .184), (.555, .254, .200), (.500, .284, .212), (.440, .299, .220), (.395, .308, .227),
                (.345, .292, .203), (.24, .294, .206), (.12, .284, .200), (.02, .262, .188)], 2.5)


def folds(bm, deep, waves, drift=9.0, lo=-9.0, hi=9.0):
    """Soft diagonal creases in heavy canvas, fading out past lo and hi."""
    def fn(co):
        a = math.atan2(co.x, co.z)
        f = deep * math.sin(co.y * waves + math.sin(a * 2.0 + co.y * drift) * 1.6) * smoothstep(lo, lo + .05, co.y) * smoothstep(hi, hi - .05, co.y)
        r = math.hypot(co.x, co.z) + 1e-6
        return Vector((co.x * (1 + f / r), co.y, co.z * (1 + f / r)))
    return vm.deform(bm, fn)


def fine(rings, step=.030):
    """More rings between two far ones, so the creases have points to bend."""
    out = [rings[0]]
    for a, b in zip(rings, rings[1:]):
        n = max(1, round(abs(b[0] - a[0]) / step))
        out += [tuple(lerp(p, q, i / n) for p, q in zip(a, b)) for i in range(1, n + 1)]
    return out


def smooth(pts, n=3):
    """A curve through every point (Catmull-Rom), n steps between two."""
    p = [pts[0], *pts, pts[-1]]
    out = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for i in range(n):
            t = i / n
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [pts[-1]]


# ------------------------------------------------------------------ helmet

R = .232
MID = tr(0, .092, .022)


def window(a, turn):
    """A point on the round window: `a` 0 at its middle, 1 at the rim."""
    t = math.radians(78 * a)
    r = .200 * math.sin(t) / math.sin(math.radians(78))
    z = .108 + .150 * (math.cos(t) - math.cos(math.radians(78))) / (1 - math.cos(math.radians(78)))
    return Vector((r * math.sin(turn), r * math.cos(turn), z))


def helmet(b):
    h = b.bone("head")
    face = MID @ rot(x=-4)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="head", local=MID if local is None else local, **kw)
    # The shell, copper beaten round, with a crown strap and two seams.
    add(vm.ellipsoid(R, R * .985, R, 24, 15), COPPER)
    if True:
        pts = [(0, (R + .002) * math.sin(math.radians(a)), (R + .002) * math.cos(math.radians(a))) for a in range(64, 205, 14)]
        add(k.sweep(pts, (1, 0, 0), k.chamfered(.046, .022, .006)), "paint2", flat=True)
        for p in pts[1::2]:
            add(vm.ellipsoid(.009, .009, .009, 6, 4), BRASS, MID @ tr(p[0], p[1] * 1.045, p[2] * 1.045))
    # One great round window: dark sea-green glass with a painted sky in it.
    rows, n = (0, .24, .46, .66, .84, 1.0), 28
    glass = k.bmesh.new()
    mid = glass.verts.new(window(0, 0))
    rings = [[glass.verts.new(window(a, 2 * math.pi * i / n)) for i in range(n)] for a in rows[1:]]
    for i in range(n):
        j = (i + 1) % n
        glass.faces.new((mid, rings[0][j], rings[0][i]))
        for p, q in zip(rings, rings[1:]):
            glass.faces.new((p[i], p[j], q[j], q[i]))
    k.bmesh.ops.recalc_face_normals(glass, faces=glass.faces)
    if sum(f.normal.z for f in glass.faces) < 0:
        k.bmesh.ops.reverse_faces(glass, faces=glass.faces)

    def sky(co):
        low, deep, high = k.srgb("2E6A5E"), k.srgb("0B2422"), k.srgb("4FA08C")
        y = co.y + co.x * .25
        c = low + (deep - low) * smoothstep(-.17, -.04, y)
        return tuple(c + (high - c) * smoothstep(.03, .17, y))
    add(glass, "rgb:FFFFFF+metal", face, color=sky, ao=False)
    for a0, a1, turn, w in ((.50, .78, -.95, .030), (.52, .74, -.66, .012)):
        pts = [window(lerp(a0, a1, .5), turn + t * .16) * 1.012 for t in (-1.6, -.8, 0, .8, 1.6)]
        add(vm.ribbon(pts, [p - Vector((0, 0, .06)) for p in pts], w, .003, [w * .4, w, w, w, w * .4]), "core", face, ao=False)
    # The rim: a bolted copper ring with a steel lip.
    add(vm.moved(vm.torus(.206, .024, 28, 6), rot(x=90)), COPPER, face @ tr(0, 0, .106))
    add(vm.moved(vm.torus(.196, .010, 28, 4), rot(x=90)), STEEL, face @ tr(0, 0, .126))
    for i in range(10):
        a = 2 * math.pi * (i + .5) / 10
        add(vm.cylinder(.0125, .0125, .014, 6), BRASS, face @ tr(.213 * math.sin(a), .213 * math.cos(a), .124) @ rot(x=90))
    # Side ports, barred.
    for s in (-1, 1):
        port = MID @ tr(.216 * s, .000, -.030) @ rot(z=-90 * s)
        add(vm.lathe([(.076, 0), (.076, .028), (.066, .038), (.046, .038)], 16), COPPER, port)
        add(vm.cylinder(.050, .050, .010, 12), RUBBER, port @ tr(0, .032, 0))
        for a in (0, 90):
            add(k.bar(.108, .010, .012), BRASS, port @ tr(0, .046, 0) @ rot(y=a + 45))
    # The lime guard hoop over the brow, from port to port.
    hoop = []
    for i in range(15):
        a = math.radians(lerp(2, 178, i / 14))
        hoop.append((.262 * math.cos(a), .270 * math.sin(a), 0))
    add(k.sweep(hoop, (0, 0, 1), k.chamfered(.036, .020, .006)), "tint", MID @ tr(0, 0, -.018) @ rot(x=33) @ rot(z=5), flat=True)
    # A tug's searchlight on the right brow.
    lamp = MID @ tr(-.158, .196, .060) @ rot(x=84, y=-4)
    add(k.block(.040, .070, .050, .008), IRON, MID @ tr(-.135, .160, .040) @ rot(z=38), flat=True)
    add(vm.lathe([(.022, -.050), (.040, -.034), (.046, .024), (.053, .030), (.053, .044), (.043, .046)], 14), DARK, lamp)
    add(vm.ellipsoid(.043, .014, .043, 14, 6), "core", lamp @ tr(0, .040, 0), ao=False)
    # Neck: the locking ring that turns with the head, and the air hose.
    add(vm.band(-.120, -.078, .186, .182, 2.2, .030, 28), COPPER, tr(0, .010, .020))
    for i in range(8):
        a = 2 * math.pi * (i + .5) / 8
        add(k.block(.040, .046, .020, .005), STEEL, tr(.186 * math.sin(a), -.089, .020 + .182 * math.cos(a)) @ rot(y=math.degrees(a)), flat=True)
    hose = [(.16, -.045, -.150), (.205, -.01, -.165), (.228, .055, -.130), (.232, .080, -.070)]
    add(vm.tube([Vector(p) for p in hose], .019, 7), RUBBER, tr())


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .10, .20)
    add = lambda bm, role, w=torso, local=AHEAD, **kw: b.add(bm, role, w, at="torso", local=local, **kw)
    add(folds(BODY.mesh(28, cap0=.1, cap1=None), .009, 62, lo=.12, hi=.40), SUIT, waist)
    add(vm.loft([(.02, .262, .188, 2.5), (-.06, .240, .176, 2.5), (-.12, .175, .140, 2.5)], 22, cap0=None, cap1=.4), SUIT, hips)
    # Breastplate: a copper yoke all the way round, its rim rolled and bolted.
    add(vm.loft([(r[0], r[1], r[2], 2.5) for r in PLATE.rings], 32, cap0=0, cap1=None), COPPER)
    add(vm.tube([PLATE.around(a, .396, .001)[0] for a in range(0, 361, 12)], .013, 6), COPPER)
    for i in range(12):
        a = 15 + i * 30
        if abs(math.sin(math.radians(a))) < .9:
            p, n = PLATE.around(a, .424, .002)
            add(vm.ellipsoid(.012, .012, .009, 7, 4), BRASS, local=AHEAD @ k.place(p, n))
    # Collar: the team light, all round under the helmet.
    add(vm.band(.612, .642, .206, .194, 2.3, .030, 28), "team", ao=False)
    add(vm.band(.590, .614, .220, .203, 2.4, .030, 28), IRON)
    # The hull patch: a scrap of steel welded on askew, lime weld all round.
    p, n = PLATE.on(.004, .492, .010)
    f = AHEAD @ k.place(p, n) @ rot(z=-8)
    w, h = .098, .066
    o = [(w, -h), (w, h - .022), (w - .026, h), (-w, h), (-w, -h + .016), (-w + .018, -h)]
    add(k.plate(o, .026, .006), STEEL, local=f, flat=True)
    bead = []
    for i, (q, r) in enumerate(zip(o, o[1:] + o[:1])):
        m = max(2, int(math.dist(q, r) / .022))
        bead += [(lerp(q[0], r[0], j / m), lerp(q[1], r[1], j / m)) for j in range(m)]
    bead = [(x * 1.02, y * 1.03, .003 + .003 * (i % 2)) for i, (x, y) in enumerate(bead)]
    add(vm.tube(bead + bead[:1], .0085, 5, [.0095 if i % 2 else .0065 for i in range(len(bead) + 1)]), "tint", local=f, ao=False)
    for x, y in ((-.074, .044), (.070, .034), (.074, -.044), (-.066, -.044)):
        add(vm.cylinder(.010, .010, .010, 6), IRON, local=f @ tr(x, y, .010) @ rot(x=90))
    add(k.bar(.090, .010, .004), IRON, local=f @ tr(.004, .012, .014) @ rot(z=4))
    add(k.bar(.060, .010, .004), IRON, local=f @ tr(-.012, -.014, .014) @ rot(z=4))
    # Winch harness: two cream straps over the plate down to the belt.
    for s in (-1, 1):
        pts, nrm = [], []
        for x, y in ((.150, .600), (.166, .555), (.176, .490), (.180, .420), (.180, .385), (.176, .320), (.172, .250), (.170, .196)):
            q, m = OUTER.on(s * x, y, .016)
            pts.append(q); nrm.append(m)
        add(vm.ribbon(pts, nrm, .046, .014), CREAM, waist)
        q, m = OUTER.on(s * .180, .400, .022)
        add(k.block(.066, .044, .018, .005), IRON, local=AHEAD @ k.place(q, m), flat=True)
        add(k.bar(.034, .014, .012), BRASS, local=AHEAD @ k.place(q + m * .008, m))
    # Weight belt: leather, lead bars, a big buckle, the team light above it.
    add(vm.band(.150, .182, .302, .220, 2.5, .024, 30), "team", waist, ao=False)
    add(vm.band(.052, .146, .304, .222, 2.5, .030, 30), LEATHER, waist)
    for a in (34, 62, 90, 118, 150, 180, 210, 242, 270, 298, 326):
        q, m = BODY.around(a, .098, .026)
        add(k.block(.082, .108, .036, .010, (.9, .8)), IRON, waist, local=AHEAD @ k.place(q, m), flat=True)
    q, m = BODY.around(0, .098, .026)
    add(k.block(.128, .100, .026, .010), COPPER, waist, local=AHEAD @ k.place(q, m), flat=True)
    # On the buckle: the tug's anchor-ring mark.
    add(vm.moved(vm.torus(.026, .0065, 16, 5), rot(x=90)), BRASS, waist, local=AHEAD @ k.place(q + m * .016, m))
    add(k.bar(.012, .076, .008), BRASS, waist, local=AHEAD @ k.place(q + m * .016, m))


def winch(b, torso):
    """The tug's winch: a frame on the back, and the drum that spins in it."""
    drum = b.bone("_drum")
    turn = lambda bm, role, local=None, **kw: b.add(bm, role, drum, at="_drum", local=local, **kw)
    # Cable, wound tight: steel, with the live lime end on the right.
    side = rot(z=90)  # +Y becomes -X
    wraps, half = 14, .420
    for i0, i1, role in ((0, 10, "rgb:87908A+metal"), (10, wraps, "tint")):
        rings = []
        for i in range(i0, i1):
            y = lerp(-half, half, i / wraps)
            step = 2 * half / wraps
            rings += [(y + step * .06, .152, .152, 2), (y + step * .3, .170, .170, 2), (y + step * .7, .170, .170, 2), (y + step * .94, .152, .152, 2)]
        turn(vm.loft(rings, 16, cap0=0, cap1=0), role, side)
    for s in (-1, 1):
        x = .444 * s
        disc = tr(x, 0, 0) @ rot(y=90)
        turn(k.gear(.268, .205, 16, .036, .024, .55), COPPER, disc, flat=True)
        turn(vm.cylinder(.212, .212, .016, 18), DARK, tr(x - .008, 0, 0) @ rot(z=-90))
        for i in range(5):
            turn(k.bar(.034, .150, .034), COPPER, disc @ rot(z=i * 72) @ tr(0, .135, 0))
        turn(vm.lathe([(.066, 0), (.066, .020), (.056, .030)], 12), STEEL, tr(x + .010 * s, 0, 0) @ rot(z=-90 * s))
    for i in range(3):
        a = 2 * math.pi * i / 3
        turn(vm.tube([(0, 0, 0), (0, .860, 0)], .017, 7), "tint" if i == 0 else IRON, tr(.43, .226 * math.cos(a), .226 * math.sin(a)) @ side)
    # The frame: a cheek each side, tied by bars below and behind.
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=local, **kw)
    ax = Vector((0, .5, -.32))
    low, top = ax + Vector((0, -.300, .020)), ax + Vector((0, .200, -.228))
    for s in (-1, 1):
        o = Vector((.502 * s, 0, 0))
        for p in (low, top):
            add(k.sweep([ax + o, p + o], (1, 0, 0), [k.chamfered(.030, .092, .012), k.chamfered(.030, .058, .012)]), IRON, flat=True)
        add(vm.lathe([(.078, 0), (.078, .026), (.064, .040)], 14), IRON, tr(*(ax + o)) @ rot(z=-90 * s) @ tr(0, -.012, 0))
        add(vm.cylinder(.032, .032, .024, 6, .004), BRASS, tr(*(ax + o)) @ rot(z=-90 * s) @ tr(0, .022, 0))
        add(k.sweep([Vector((.17 * s, .215, -.13)), Vector((.17 * s, .205, -.34))], (1, 0, 0), k.chamfered(.060, .070, .012)), IRON, flat=True)
    add(vm.tube([(0, 0, 0), (0, 1.03, 0)], .024, 8), IRON, tr(.515, low.y, low.z) @ side)
    add(vm.tube([(0, 0, 0), (0, 1.03, 0)], .026, 8), IRON, tr(.515, top.y, top.z) @ side)
    # Team light along the back bar.
    add(k.block(.640, .046, .040, .010), "team", tr(0, top.y + .006, top.z - .010) @ rot(x=45), ao=False, flat=True)
    for x in (-.345, .345):
        add(k.block(.050, .076, .070, .010), COPPER, tr(x, top.y + .004, top.z - .006) @ rot(x=45), flat=True)
    # The motor on the left, with the tug's funnel standing on it.
    m = tr(.545, .50, -.32)
    add(vm.lathe([(.098, 0), (.098, .062), (.086, .075)], 14), COPPER, m @ rot(z=-90) @ tr(0, -.022, 0))
    for i in range(3):
        add(k.bar(.012, .150, .150), IRON, m @ tr(-.006 + i * .020, 0, 0) @ rot(x=45))
    fun = m @ tr(.004, .080, -.010) @ rot(x=-9, z=-4)
    add(vm.lathe([(.050, 0), (.048, .06), (.045, .20), (.058, .215), (.058, .236), (.044, .240)], 12), CREAM, fun)
    add(vm.band(.090, .135, .053, .053, 2, .012, 12), "tint", fun)
    add(vm.lathe([(.059, .208), (.061, .240), (.042, .242), (.036, .222)], 12), RUBBER, fun)


# ------------------------------------------------------------------ legs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.36, -.62)
    knee = vm.split(thigh, shin, -.36, .13)
    rings = [(y, r, r * 1.04, 2.2) for y, r in ((.05, .104), (-.03, .126), (-.12, .134), (-.20, .130), (-.265, .114), (-.285, .110), (-.32, .122), (-.38, .126),
                                                 (-.43, .134), (-.475, .128), (-.51, .104))]
    b.add(folds(vm.loft(fine(rings), 18, cap0=.5, cap1=None), .011, 70, lo=-.50, hi=-.02), SUIT, knee, at=name)
    # Boot, magnet coil and lit sole.
    k.boot(b, name, shin, -.75, RUBBER, sole="tint", w=1.48, length=1.24, top=.255, shaft=1.02)
    b.add(vm.sphere_patch(.112, -90, 90, 2, 80, 12, 5, ry=.076, rz=.116, center=(0, -.726, .108)), STEEL, shin, at=name)
    coil = []
    for i in range(3):
        y = -.618 + i * .030
        coil += [(y - .012, .098, .108, 2.2, 0, .002), (y, .113, .123, 2.2, 0, .002), (y + .012, .098, .108, 2.2, 0, .002)]
    b.add(vm.loft(coil, 16, cap0=None, cap1=None), "paint2", shin, at=name)
    for s in (-1, 1):  # the magnet's two steel shoes, either side of the heel
        b.add(k.block(.034, .084, .110, .010), STEEL, shin, at=name, local=tr(.108 * s, -.694, -.030), flat=True)
        b.add(k.bar(.036, .020, .070), "tint", shin, at=name, local=tr(.110 * s, -.690, -.030), ao=False)
    # Shin plate over the gathered cuff, and a round copper knee.
    g = k.Skin([(-.60, .112, .122), (-.50, .128, .138), (-.43, .137, .145)], 2.2)
    out, _ = g.sheet([-40, -48, -46], [40, 48, 46], [-.585, -.50, -.435], .014, .016, 7)
    b.add(out, COPPER, shin, at=name)
    b.add(k.bar(.060, .012, .008), BRASS, shin, at=name, local=tr(0, -.520, .152) @ rot(x=6))
    b.add(vm.band(-.292, -.262, .121, .126, 2.2, .016, 18), CREAM, thigh, at=name)
    b.add(vm.ellipsoid(.074, .070, .040, 12, 8), COPPER, vm.split(thigh, shin, -.36, .05), at=name, local=tr(0, -.355, .112))
    b.add(vm.ellipsoid(.018, .018, .012, 8, 5), BRASS, vm.split(thigh, shin, -.36, .05), at=name, local=tr(0, -.355, .150))
    if side > 0:  # a sewn patch on the left thigh
        g = k.Skin([(-.24, .128, .133), (-.08, .136, .140)], 2.2)
        out, _ = g.sheet([8, 12, 9], [58, 55, 60], [-.215, -.150, -.085], .006, .008, 5)
        b.add(out, LEATHER, thigh, at=name)
        for a, y in ((14, -.098), (32, -.098), (50, -.098), (14, -.200), (32, -.200), (50, -.200)):
            p, n = g.around(a, y, .008)
            b.add(k.bar(.008, .026, .005), CREAM, thigh, at=name, local=k.place(p, n))
    if side < 0:  # a marlinspike pocket on the right thigh
        p = tr(-.128, -.16, .020) @ rot(y=-82)
        b.add(k.block(.090, .110, .036, .010), LEATHER, thigh, at=name, local=p, flat=True)
        b.add(k.block(.096, .036, .044, .008), CREAM, thigh, at=name, local=p @ tr(0, .044, 0), flat=True)


# ------------------------------------------------------------------ arms

def arm(b, name, side):
    left = side > 0
    if left:
        upper, fore = b.arm(name, -.25)
        elbow = vm.split(upper, fore, -.25, .12)
    else:  # the line hangs from this one: stiff from the shoulder
        upper = fore = elbow = b.bone(name)
    add = lambda bm, role, w=upper, local=None, **kw: b.add(bm, role, w, at=name, local=local, **kw)
    rings = [(y, r, r * 1.02, 2.1) for y, r in ((.075, .060), (.045, .100), (-.02, .110), (-.10, .104), (-.17, .102), (-.215, .092), (-.25, .096), (-.30, .106), (-.36, .104), (-.40, .088))]
    add(folds(vm.loft(fine(rings), 16, cap0=.5, cap1=None), .010, 72, lo=-.39, hi=-.06), SUIT, elbow)
    add(vm.ellipsoid(.058, .060, .034, 10, 7), COPPER, elbow, tr(0, -.25, -.086))
    # Copper cuff, strap and work glove.
    add(vm.loft([(-.350, .112, .114, 2.2), (-.372, .118, .120, 2.2), (-.440, .098, .100, 2.2), (-.452, .088, .090, 2.2)], 16, cap0=0, cap1=0), COPPER, fore)
    add(vm.band(-.376, -.352, .121, .123, 2.2, .012, 16), CREAM, fore)
    add(vm.loft([(-.43, .076, .080, 2.2), (-.475, .066, .072, 2.2), (-.51, .060, .068, 2.2)], 12, cap0=None, cap1=0), DARK, fore)
    if left:
        add(k.open_hand(side, 1.25, 1.52), DARK, fore, tr(0, -.470, 0))
        fender(add)
    else:
        grip(b)


def fender(add):
    """A tug's tire, lashed over the left shoulder."""
    at = tr(.044, .010, 0) @ rot(z=-58)
    add(vm.ellipsoid(.112, .060, .116, 16, 8), COPPER, local=at @ tr(0, .040, 0))
    rings = [(.000, .092, .092, 2), (.004, .134, .134, 2), (.022, .154, .154, 2), (.060, .154, .154, 2), (.080, .136, .136, 2), (.084, .092, .092, 2), (.060, .080, .080, 2)]
    add(vm.loft(rings, 22, cap0=0, cap1=None), RUBBER, local=at @ tr(0, .012, 0))
    for i in range(12):
        a = 30 * i
        add(k.bar(.030, .046, .012), "rgb:191D1D+ink", local=at @ rot(y=a) @ tr(0, .053, .157))
    for i in range(4):
        a = math.radians(45 + 90 * i)
        c = Vector((math.sin(a), 0, math.cos(a)))
        add(vm.tube([c * r + Vector((0, y, 0)) for r, y in ((.086, .080), (.110, .106), (.148, .092), (.168, .055), (.148, .012))], .012, 5), CREAM, local=at)


def grip(b):
    """The pay-out grip in the right hand, and the lime line that feeds it."""
    arm_r, hand, torso = b.bone("arm_r"), b.bone("hand_r"), b.bone("torso")
    add = lambda bm, role, w=hand, local=None, **kw: b.add(bm, role, w, at="hand_r", local=local, **kw)
    add(k.fist(-1, .030), DARK, local=vm.scl(1.42, 1.42, 1.42) @ tr(.003, 0, 0))
    ahead = rot(x=90)  # +Y becomes +Z
    add(vm.tube([(0, 0, 0), (0, .230, 0)], .034, 10), STEEL, local=tr(0, 0, -.110) @ ahead)
    add(vm.lathe([(.040, .0), (.046, .010), (.046, .030), (.036, .040), (.040, .052), (.058, .066), (.052, .070), (.030, .056)], 12), BRASS, local=tr(0, 0, .088) @ ahead)
    add(vm.cylinder(.040, .040, .006, 12), RUBBER, local=tr(0, 0, .151) @ ahead)
    add(vm.torus(.028, .007, 12, 5), "tint", local=tr(0, 0, .158) @ ahead, ao=False)
    # Shoulder cap with the eye the line runs through.
    cap = lambda bm, role, local=None, **kw: b.add(bm, role, arm_r, at="arm_r", local=local, **kw)
    g = []
    for i in range(12):
        a = math.radians(lerp(-105, 105, i / 11))
        g.append([(-math.cos(a) * .140 * math.cos(math.radians(q)) + .010, .026 + .118 * math.sin(math.radians(q)), math.sin(a) * .142 * math.cos(math.radians(q))) for q in (80, 50, 20, -10, -38)])
    out, _ = k.shell(g, .014)
    cap(out, COPPER)
    cap(vm.tube([c[-1] for c in g], .011, 5), CREAM)
    line = [Vector(p) for p in ((-.020, .176, -.030), (-.095, .142, .000), (-.140, .040, .006), (-.128, -.10, .000), (-.120, -.24, -.004), (-.136, -.36, -.020),
                                (-.112, -.46, -.080), (-.050, -.520, -.140), (0, -.520, -.104))]
    for i, ax in ((1, rot(z=128)), (4, rot(z=4)), (5, rot(z=-6, x=8))):
        cap(vm.torus(.027, .010, 12, 6), COPPER if i == 1 else BRASS, tr(*line[i]) @ ax)
    # From the drum over the shoulder: held by the back at one end, the arm at the other.
    m = b.mat("torso").inverted() @ b.mat("arm_r")
    start = [Vector((-.300, .655, -.330)), Vector((-.305, .735, -.240)), Vector((-.325, .790, -.120))]
    whole = smooth(start + [m @ p for p in line])

    def rule(co):
        t = smoothstep(-.26, -.06, co[2]) if co[1] > .60 else 1.0
        return {torso: 1 - t, arm_r: t}
    b.add(vm.tube(whole, .0135, 6), "tint", rule, at="torso", ao=False)


def hook(b):
    """The cargo hook: a copper block with its wheel, a swivel, forged yellow steel."""
    h = b.bone("_hook")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="_hook", local=TURN if local is None else TURN @ local, **kw)
    TURN = rot(y=32)
    o = [(.028, -.066), (.052, -.030), (.052, .024), (.026, .052), (-.026, .052), (-.052, .024), (-.052, -.030), (-.028, -.066)]
    for s in (-1, 1):
        add(k.plate(o, .016, .004), COPPER, tr(.030 * s, 0, 0) @ rot(y=90), flat=True)
        add(vm.cylinder(.018, .018, .014, 6), BRASS, tr(.036 * s, -.006, 0) @ rot(z=-90 * s))
    add(vm.cylinder(.046, .046, .036, 14, .006), STEEL, tr(.018, -.006, 0) @ rot(z=90))
    add(vm.cylinder(.030, .030, .034, 10, .005), STEEL, tr(0, -.094, 0))
    j = ((-.090, .000), (-.122, -.014), (-.160, -.054), (-.205, -.086), (-.258, -.090), (-.306, -.058), (-.328, -.004), (-.318, .054), (-.280, .098), (-.236, .114), (-.198, .118))
    r = (.028, .030, .035, .041, .046, .049, .049, .044, .036, .026, .010)
    add(vm.tube([(0, y, z) for y, z in j], .04, 10, list(r)), YELLOW)
    # Worn steel at the point and a spring latch across the mouth.
    add(vm.tube([(0, -.262, .1075), (0, -.232, .1165), (0, -.190, .120)], .02, 8, [.0345, .0285, .0125]), STEEL)
    add(k.sweep([Vector((0, -.140, -.018)), Vector((0, -.232, .094))], (1, 0, 0), k.chamfered(.030, .012, .003)), STEEL, flat=True)


# ------------------------------------------------------------------ belt gear

def gear(b):
    s, t = b.bone("_scale"), b.bone("_tags")
    # The scale: a brass drum with a cream dial, a ring above and a hook below.
    f = rot(y=30)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, s, at="_scale", local=f if local is None else f @ local, **kw)
    add(vm.moved(vm.torus(.022, .006, 12, 5), rot(x=90)), BRASS, tr(0, -.010, .014))
    add(vm.cylinder(.066, .066, .040, 18, .008), COPPER, tr(0, -.096, -.004) @ rot(x=90))
    add(vm.cylinder(.053, .053, .008, 18), CREAM, tr(0, -.096, .036) @ rot(x=90))
    for a in (-110, -55, 0, 55, 110):
        add(k.bar(.007, .016, .004), IRON, tr(0, -.096, .046) @ rot(z=a) @ tr(0, .040, 0))
    add(k.bar(.010, .052, .005), "tint", tr(0, -.096, .048) @ rot(z=-38) @ tr(0, .016, 0), ao=False)
    add(vm.ellipsoid(.010, .010, .008, 8, 4), BRASS, tr(0, -.096, .048))
    add(vm.tube([(0, -.158, .014), (0, -.182, .014), (.018, -.200, .014), (.016, -.224, .014), (-.006, -.228, .014), (-.018, -.212, .014)], .007, 6), BRASS)
    # Salvage tags on a ring: one per haul still owed for.
    f2 = rot(y=-24)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, t, at="_tags", local=f2 if local is None else f2 @ local, **kw)
    add(vm.moved(vm.torus(.024, .006, 12, 5), rot(x=90)), BRASS, tr(0, -.014, .020))
    tag = [(.030, -.115), (.030, -.022), (.014, 0), (-.014, 0), (-.030, -.022), (-.030, -.115)]
    for a, z, role in ((-24, .010, COPPER), (18, .020, "tint"), (-3, .030, CREAM)):
        add(k.plate(tag, .009, .002), role, tr(0, -.036, z) @ rot(z=a), flat=True)
    for i in range(3):
        add(k.bar(.034 - .008 * (i == 2), .007, .004), IRON, tr(0, -.036, .0355) @ rot(z=-3) @ tr(0, -.044 - i * .020, 0))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    b.keep_part("_line")
    body(b, hips, torso)
    winch(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    helmet(b)
    hook(b)
    gear(b)
