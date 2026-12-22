"""Accretor, Tank (Kestrel, gravity): a ball of magnets that never lets go.

Made by Opus 5.6 (Dec 2026): a round slate drum of a body on heavy magnet
boots, with a black hole held in a ring of copper coils in his chest, a bright
band of dust crossing it. His low, turtle-like head has two sleepy lamps under
a gold brow, and his hands are three-clawed grabs. Everything else he picked
up on the way: a freighter panel from Buoy Ten and a dead drone's shell stuck
to his shoulders, a hopper heaped with scrap with the buoy itself in it, a
chalkboard where the dock crews count their bets, and a boot by its laces. The
disk round him is real wreckage: bolts, gears, plates, stones, the other boot.
"""

import math

import vm  # noqa: I001 (vm first: it loads bpy, which provides bmesh)
import bmesh
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

INKED = "rgb:FFFFFF+ink"
PLAIN = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"
STEELINK = "rgb:FFFFFF+metal+ink"
HULL = "hull+ink"
CORE = "var:_core_mat"

GOLD = "D2A23C"
IRON = "3A3E4A"
BLACK = "14151A"
STEEL = "B4B8C0"
COPPER = "C4703A"
CREAM = "E8E0CC"
RED = "C23B28"
TEAL = "3C7F88"
ORANGE = "DD6B2A"
OLIVE = "7C8450"
STONE = "7D6A4C"
RUST = "8E4E2C"
LEATHER = "7A4A2C"
SOLAR = "24457E"

BALL = k.Skin([(.735, .235, .175), (.70, .295, .220), (.62, .365, .268), (.52, .402, .292), (.41, .412, .300), (.30, .392, .286), (.20, .345, .256),
               (.115, .285, .212)], 2.4)
HELM = k.Skin([(.165, .110, .100), (.145, .156, .142), (.105, .186, .170), (.045, .200, .184), (-.015, .197, .181), (-.062, .172, .158)], 2.8)
CHEST = tr(0, .478, 0)


def tone(h):
    c = tuple(k.srgb(h))
    return lambda co: c


class Pen:
    """Adds painted pieces to one node of the rig."""

    def __init__(self, b, at, rule=None):
        self.b, self.at = b, at
        self.rule = b.bone(at) if rule is None else rule

    def __call__(self, bm, color, local=None, role=PLAIN, flat=True, ao=True):
        self.b.add(bm, role, self.rule, at=self.at, local=local, ao=ao, flat=flat, color=tone(color))

    def hull(self, bm, local=None, flat=True, ink=True):
        self.b.add(bm, HULL if ink else "hull", self.rule, at=self.at, local=local, flat=flat)

    def lit(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.rule, at=self.at, local=local, ao=False, flat=flat)


# ------------------------------------------------------------------ shapes

def stack(rows, c, w=.0):
    """A block built up of chamfered rectangles: (y, width, depth[, z])."""
    bm = k.sweep([(0, r[0], r[3] if len(r) > 3 else 0) for r in rows], (1, 0, 0), [k.chamfered(r[1], r[2], min(c, r[1] * .3, r[2] * .3)) for r in rows])
    return k.bevel(bm, w) if w else bm


def pin(r, h, segs=14, bevel=.008):
    """A turned pin along X, centered, with cut rims (bevel 0 for a plain one)."""
    if not bevel:
        return k.sweep([(-h * .5, 0, 0), (h * .5, 0, 0)], (0, 1, 0), k.ring_pts(r, r, segs))
    return vm.moved(vm.lathe([(r - bevel, -h * .5), (r, bevel - h * .5), (r, h * .5 - bevel), (r - bevel, h * .5)], segs), rot(z=90))


def rod(r, y0, y1, segs=10):
    """A plain rod along Y whose ends are hidden."""
    return k.sweep([(0, y0, 0), (0, y1, 0)], (1, 0, 0), k.ring_pts(r, r, segs))


def spun(profile, segs=16):
    """A lathed shape whose axis is +Z: (radius, z) pairs."""
    return vm.moved(vm.lathe(profile, segs), rot(x=90))


def hoop(r, wide, deep, segs=32, c=.006):
    """A flat-sided ring facing +Z, centered on the origin."""
    pts = [(math.sin(2 * math.pi * i / segs) * r, math.cos(2 * math.pi * i / segs) * r, 0) for i in range(segs)]
    return k.sweep(pts, (0, 0, 1), k.chamfered(deep, wide, c), close=True)


def arc(r, a0, a1, wide, high, n, taper=True, y=.0):
    """A streak of the disk (XZ plane), thinning out at both ends."""
    pts, secs = [], []
    for i in range(n + 1):
        t = i / n
        a = math.radians(lerp(a0, a1, t))
        w = max(.12, math.sin(math.pi * t) ** .6) if taper else 1.0
        pts.append((math.sin(a) * r, y, math.cos(a) * r))
        secs.append([(-wide * w, 0), (0, high * w), (wide * w, 0), (0, -high * w)])
    return k.sweep(pts, (0, 1, 0), [[(q, p) for p, q in s] for s in secs])


def bolts(spots, r=.012):
    """Hex bolt heads on a face whose +Z points out."""
    return vm.merge(*[vm.moved(vm.cylinder(r, r * .8, r * .9, 6), tr(*p) @ rot(x=90)) for p in spots])


def on(point, turn=0.0):
    """A transform for a piece facing +Z at (point, normal)."""
    return k.place(*point) @ rot(z=turn)


def coil(r, length, turns, segs=10):
    """Copper wire wound on a rod along +Y, centered."""
    prof = [(r * .8, -length / 2)]
    for i in range(turns):
        y = length * ((i + .5) / turns - .5)
        prof += [(r, y), (r * .84, y + length * .5 / turns)]
    return vm.lathe(prof, segs)


# ------------------------------------------------------------------ wreckage

def bolt(size):
    s = size
    return vm.merge(k.bevel(vm.cylinder(.62 * s, .62 * s, .42 * s, 6), .05 * s), vm.moved(vm.cylinder(.32 * s, .32 * s, 1.1 * s, 10), tr(0, -1.08 * s, 0)),
                    *[vm.moved(vm.cylinder(.37 * s, .37 * s, .08 * s, 10), tr(0, -(.95 - .2 * i) * s, 0)) for i in range(3)])


def nut(r, h):
    """A hex nut facing +Z."""
    n = 6
    loops = []
    bm = bmesh.new()
    for q, z in ((r, h / 2), (r, -h / 2), (r * .55, -h / 2), (r * .55, h / 2)):
        loops.append([bm.verts.new((math.cos(2 * math.pi * i / n) * q, math.sin(2 * math.pi * i / n) * q, z)) for i in range(n)])
    for i in range(4):
        for j in range(n):
            bm.faces.new((loops[i][j], loops[i][(j + 1) % n], loops[(i + 1) % 4][(j + 1) % n], loops[(i + 1) % 4][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return k.bevel(bm, r * .08)


def torn(w, h, depth, bend=.0):
    """A hull plate with one ripped side, a little bent."""
    o = [(-.5, -.5), (.34, -.5), (.5, -.30), (.36, -.12), (.52, .06), (.33, .22), (.44, .5), (-.40, .5), (-.5, .40)]
    bm = k.plate([(x * w, y * h) for x, y in o], depth, .005)
    return vm.deform(bm, lambda co: Vector((co.x, co.y, co.z + bend * (co.x * co.x) / w)))


def stone(seed, r):
    f = k.cut_stone(seed, 11, r, .16, .008)
    return k.sculpt(f, (0, 0, 0), *k.turn(11, 7, 74), reach=max(r) * 1.7)


def boot(p, m):
    """An old deck boot, its cuff at the origin, sole down, toe to +Z."""
    p(vm.loft([(-.205, .046, .100, 2.6, 0, .040), (-.180, .052, .106, 2.6, 0, .040), (-.150, .048, .086, 2.4, 0, .026), (-.115, .043, .054, 2.2, 0, .000),
               (-.050, .046, .052, 2.1), (-.010, .053, .058, 2.1)], 12, cap0=0, cap1=None), LEATHER, m, INKED, False)
    p(vm.loft([(-.012, .046, .051, 2.1), (-.034, .042, .046, 2.1)], 12, cap0=None, cap1=0), BLACK, m, PLAIN, False)
    p(vm.loft([(-.226, .053, .110, 2.8, 0, .040), (-.200, .055, .112, 2.8, 0, .040)], 12, cap0=0, cap1=0), BLACK, m, INKED)
    p(vm.band(-.030, -.004, .058, .063, 2.1, .010, 12), CREAM, m)
    p(vm.merge(*[vm.moved(k.bar(.050, .008, .010), m2) for m2 in (tr(0, -.075, .056), tr(0, -.103, .062) @ rot(x=-20), tr(0, -.130, .078) @ rot(x=-40))]), CREAM, m)


def drone(p, m, r):
    """Half a dead drone, its eye to +Z."""
    p(spun([(r * .99, -r * .35), (r * 1.06, -r * .22), (r * 1.06, -r * .08), (r, 0), (r * .92, r * .36), (r * .74, r * .62), (r * .55, r * .78)], 13), OLIVE, m, INKED, False)
    p(spun([(r * .56, r * .70), (r * .56, r * .86), (r * .44, r * .88)], 11), IRON, m, METAL, False)
    p(vm.moved(vm.ellipsoid(r * .43, r * .43, r * .16, 12, 6), tr(0, 0, r * .84)), "2E1416", m, PLAIN, False)
    p(vm.merge(*[vm.moved(k.bar(r * n, r * .055, .004), tr(r * x, r * y, 0) @ rot(z=a)) for n, x, y, a in ((.30, -.13, .15, -58), (.26, .02, -.02, 20), (.24, .13, -.17, -62))]), CREAM, m @ tr(0, 0, r * 1.0))


# ------------------------------------------------------------------ body

def body(b):
    hips, torso = b.bone("hips"), b.bone("torso")
    waist = vm.split(torso, hips, .10, .14)
    p, w, pel = Pen(b, "torso", torso), Pen(b, "torso", waist), Pen(b, "hips", hips)

    # Pelvis and a bellows waist.
    pel(stack([(-.120, .300, .230), (-.070, .440, .320), (.030, .520, .370), (.062, .480, .340)], .085, .008), IRON, None, INKED)
    pel.hull(k.plate([(-.070, -.120), (.070, -.120), (.120, -.010), (.105, .050), (-.105, .050), (-.120, -.010)], .060, .010), tr(0, -.020, .175) @ rot(x=8))
    pel(nut(.040, .024), GOLD, tr(0, -.030, .214) @ rot(x=8), METAL)
    for y in (.080, .108):
        w(vm.loft([(y - .014, .235, .170, 2.4), (y, .272, .200, 2.4), (y + .014, .235, .170, 2.4)], 20, cap0=None, cap1=None), BLACK, None, PLAIN, False)

    # The ball, and the team light all the way round under it.
    b.add(BALL.mesh(30, cap0=0, cap1=0), HULL, torso, at="torso")
    ys = (.130, .182)
    rx, rz = BALL.section(.160)
    p.lit(vm.band(ys[0], ys[1], rx + .026, rz + .026, 2.4, .05, 28), "team")
    for y, g in ((.122, .018), (.192, .030)):
        rx, rz = BALL.section(y)
        p(vm.band(y - .009, y + .009, rx + g, rz + g, 2.4, .05, 26), IRON, None, INKED)
    # Gold plates round the flanks and the shoulders of the ball.
    for s in (-1, 1):
        lo, hi = sorted((46 * s, 128 * s))
        out, back = BALL.sheet(lo, hi, [.600, .52, .43, .34, .255], .017, .020, 9)
        p(vm.merge(out, back), GOLD, None, INKED, False)
        for i in range(3):
            q = BALL.around(88 * s, .37 + i * .055, .020)
            p(k.block(.170, .024, .016, .005), BLACK, on(q))
        p(vm.merge(*[vm.moved(vm.cylinder(.012, .010, .010, 6), on(BALL.around(d * s, y, .018)) @ rot(x=90)) for d in (52, 121) for y in (.290, .565)]), STEEL, None, METAL)
    # Neck ring.
    p(vm.loft([(.715, .250, .190, 2.6), (.738, .262, .202, 2.6), (.762, .240, .184, 2.6)], 24, cap0=None, cap1=0), IRON, None, INKED)

    # The black hole: a gold bezel, eight copper electromagnets, a bright ring
    # and a band of dust that crosses in front.
    p(hoop(.248, .042, .200, 30, .010), GOLD, CHEST @ tr(0, 0, .290), INKED)
    p(spun([(.236, .230), (.236, .318)], 28), BLACK, CHEST)
    for i in range(8):
        a = 45 * i + 22.5
        m = CHEST @ rot(z=-a) @ tr(0, .212, .358)
        p(coil(.029, .038, 2, 8), COPPER, m, METAL, False, False)
        p(k.bar(.034, .014, .036), STEEL, m @ tr(0, -.022, 0), METAL)
    p(vm.merge(*[vm.moved(vm.cylinder(.012, .010, .010, 6), tr(math.sin(a) * .248, math.cos(a) * .248, .390) @ rot(x=90)) for a in (math.pi * i / 4 for i in range(8))]), STEEL, CHEST, METAL)
    p(vm.moved(vm.ellipsoid(.148, .090, .148, 22, 8), rot(x=90)), "050507", CHEST @ tr(0, 0, .318), PLAIN, False, False)
    ring = Pen(b, "torso", b.bone("_core_ring"))
    ring.lit(vm.moved(vm.torus(.170, .0125, 34, 5), rot(x=90)), CORE, CHEST @ tr(0, 0, .332), False)
    dust = CHEST @ tr(0, 0, .318) @ rot(z=-16) @ rot(x=16)
    for r, wide in ((1.0, .013), (.86, .006)):
        pts = [(math.sin(math.radians(t)) * .172 * r, 0, math.cos(math.radians(t)) * .128 * (r + .02)) for t in range(-85, 86, 17)]
        ring.lit(k.sweep(pts, (0, 1, 0), [[(q * max(.25, math.cos(math.radians(t)) ** .5), v) for q, v in ((0, -wide), (.006, 0), (0, wide), (-.006, 0))] for t in range(-85, 86, 17)]), CORE, dust)
    # Two hoses from the coils round to the back.
    for s in (-1, 1):
        pts = [CHEST @ Vector((.140 * s, .190, .285)), BALL.around(44 * s, .680, .030)[0], BALL.around(80 * s, .690, .026)[0], BALL.around(125 * s, .680, .024)[0]]
        p(vm.tube(curve(pts, 9), .019, 7), COPPER, None, INKED, False)
    hopper(b, p)

    # Tow chain, with a horseshoe magnet that has caught some nuts.
    pel(k.block(.060, .060, .090, .008), IRON, tr(-.275, .030, .10), INKED)
    pel(k.block(.060, .060, .090, .008), IRON, tr(.285, .030, .08), INKED)
    ch = Pen(b, "_chain")
    links = [vm.moved(vm.deform(vm.torus(.018, .0065, 8, 4), lambda co: Vector((co.x, co.y, co.z * 1.45))),
                      tr(0, -.020 - i * .040, 0) @ rot(y=90 * (i % 2)) @ rot(x=90)) for i in range(5)]
    ch(vm.merge(*links), STEEL, None, METAL, False)
    shoe = [(math.cos(math.radians(a)) * .042, math.sin(math.radians(a)) * .042 - .250, 0) for a in range(180, -1, -30)]
    shoe = [(-.042, -.285, 0)] + shoe + [(.042, -.285, 0)]
    ch(k.sweep(shoe, (0, 0, 1), k.chamfered(.036, .030, .006)), RED, rot(y=70), INKED)
    for s in (-1, 1):
        ch(k.block(.031, .032, .037, .004), STEEL, rot(y=70) @ tr(.042 * s, -.300, 0), STEELINK)
    ch(nut(.026, .016), GOLD, rot(y=70) @ tr(.034, -.336, .004) @ rot(x=25), METAL)
    ch(nut(.018, .013), STEEL, rot(y=70) @ tr(-.040, -.328, .008) @ rot(x=-35), METAL)
    # Kestrel scrap-yard tags: eleven years of shift changes.
    tg = Pen(b, "_tags")
    for i, (c, z, turn) in enumerate(((ORANGE, .028, 7), (CREAM, .0, -5), (TEAL, -.026, 12))):
        m = tr(.010 + .008 * i, 0, z) @ rot(x=turn) @ rot(y=90)
        tg(k.plate([(-.030, -.150 + .012 * i), (.030, -.150 + .012 * i), (.030, -.052), (.016, -.034), (-.016, -.034), (-.030, -.052)], .009, .002), c, m, INKED if i == 0 else PLAIN)
        tg(vm.merge(*[vm.moved(k.bar(.036, .007, .012), tr(0, -.078 - j * .020, 0)) for j in range(3)]), BLACK, m)
        tg(vm.tube([(0, .004, 0), (0, -.044, 0)], .004, 4), STEEL, m, METAL, False)


def curve(pts, n):
    """Points along a Catmull-Rom curve through `pts`."""
    q = [Vector(p) for p in pts]
    q = [q[0] * 2 - q[1]] + q + [q[-1] * 2 - q[-2]]
    out = []
    for i in range(n):
        t = (len(q) - 3) * i / (n - 1)
        j = min(int(t), len(q) - 4)
        t -= j
        a, e, c, d = q[j:j + 4]
        out.append(.5 * (2 * e + (c - a) * t + (2 * a - 5 * e + 4 * c - d) * t * t + (3 * e - a - 3 * c + d) * t ** 3))
    return out


# ------------------------------------------------------------------ hopper

def hopper(b, p):
    """The scrap hopper on his back, full, with Buoy Ten sticking out of it."""
    p(stack([(.250, .340, .150, -.335), (.290, .390, .190, -.350), (.640, .540, .250, -.385)], .035, .008), IRON, None, INKED)
    rim = [(x, .652, z) for x, z in ((-.285, -.515), (.285, -.515), (.285, -.255), (-.285, -.255))]
    for a, e in zip(rim, rim[1:] + rim[:1]):
        p(k.sweep([a, e], (0, 1, 0), k.chamfered(.046, .040, .008)), GOLD, None, INKED)
    # Ribs, and team lights up the back corners.
    for s in (-1, 1):
        p.hull(k.sweep([(.150 * s, .285, -.452), (.196 * s, .630, -.520)], (1, 0, 0), k.chamfered(.050, .030, .006)))
        p.lit(k.sweep([(.196 * s, .300, -.444), (.258 * s, .625, -.508)], (1, 0, 0), k.chamfered(.030, .032, .007)), "team")
    # The dock crews' chalkboard: what will he be wearing when he comes home?
    m = tr(0, .455, -.496) @ rot(x=11) @ rot(y=180)
    p(k.block(.270, .230, .022, .006), "8A6238", m, INKED)
    p(k.block(.238, .198, .026, .003), BLACK, m)
    marks = []
    for row, count in enumerate((5, 3, 7)):
        y = .062 - row * .060
        marks.append(vm.moved(k.bar(.026, .026, .004), tr(-.092, y, .014) @ rot(z=45 * (row % 2))))
        for i in range(count):
            g, j = divmod(i, 5)
            x = -.052 + g * .080 + j * .014
            marks.append(vm.moved(k.bar(.005, .036, .004), tr(x, y, .014) @ rot(z=5 - 3 * (i % 3))) if j < 4 else
                         vm.moved(k.bar(.005, .062, .005), tr(x - .035, y, .0145) @ rot(z=-58)))
    p(vm.merge(*marks), CREAM, m, PLAIN, True, False)
    # The heap.
    p(vm.deform(vm.ellipsoid(.245, .085, .110, 14, 6), lambda co: co + Vector((0, .014 * math.sin(co.x * 40) * math.cos(co.z * 47), 0))), "5B4A38", tr(0, .665, -.385), PLAIN, False)
    p(k.gear(.105, .042, 9, .034, .020, .5), STEEL, tr(.105, .742, -.365) @ rot(y=-24) @ rot(x=-12), STEELINK)
    p(stone(5, (.075, .062, .066)), STONE, tr(.205, .705, -.430), INKED)
    p(stone(8, (.062, .055, .060)), STONE, tr(-.010, .718, -.462), INKED)
    p(torn(.190, .170, .016, .10), RED, tr(-.215, .735, -.360) @ rot(z=24) @ rot(y=20) @ rot(x=-14), INKED)
    p(bolt(.050), GOLD, tr(.080, .738, -.465) @ rot(z=62) @ rot(x=30), STEELINK)
    p(vm.tube([(-.05, .68, -.33), (-.01, .77, -.335), (.05, .815, -.340), (.115, .82, -.330)], .022, 8), RUST, None, INKED, False)
    p(vm.moved(vm.cylinder(.034, .034, .020, 10), tr(.115, .82, -.330) @ rot(z=-90)), RUST, None, INKED)
    # Buoy Ten.
    m = tr(-.105, .690, -.405) @ rot(z=13) @ rot(x=-9)
    p(vm.loft([(-.03, .074, .074, 2), (.055, .062, .062, 2)], 12, cap0=None, cap1=None), ORANGE, m, INKED, False)
    p(vm.loft([(.055, .062, .062, 2), (.125, .050, .050, 2)], 12, cap0=None, cap1=None), CREAM, m, INKED, False)
    p(vm.loft([(.125, .050, .050, 2), (.190, .040, .040, 2)], 12, cap0=None, cap1=0), ORANGE, m, INKED, False)
    p(vm.cylinder(.052, .052, .016, 12), IRON, m @ tr(0, .188, 0), INKED)
    p.lit(vm.loft([(.204, .032, .032, 2), (.250, .034, .034, 2)], 10, cap0=0, cap1=.6), "team", m, False)
    p(vm.merge(*[vm.tube([(math.sin(a) * .044, .200, math.cos(a) * .044), (math.sin(a) * .044, .252, math.cos(a) * .044), (0, .288, 0)], .0055, 4)
                 for a in (.4, .4 + math.pi / 2, .4 + math.pi, .4 + math.pi * 1.5)]), IRON, m, METAL, False)
    # A boot, hung over the rim by its laces.
    bt = Pen(b, "_boot")
    bt(vm.tube([(0, .036, .030), (.004, .034, -.004), (.010, -.02, -.012), (.018, -.085, -.004)], .006, 5), CREAM, None, PLAIN, False)
    bt(vm.tube([(0, .036, .030), (-.004, .030, -.004), (-.012, -.02, -.012), (-.014, -.085, -.004)], .006, 5), CREAM, None, PLAIN, False)
    boot(bt, tr(0, -.070, -.030) @ rot(y=150) @ rot(x=14))


# ------------------------------------------------------------------ shoulders

DOME = (.205, .172, .235)


def on_dome(s, a, c, lift):
    """A point over the shoulder dome: `a` degrees outward from the top, `c`
    degrees to the front."""
    a, c = math.radians(a), math.radians(c)
    d = Vector((math.sin(a) * math.cos(c), math.cos(a) * math.cos(c), math.sin(c)))
    r = 1.0 / math.sqrt(sum((d[i] / DOME[i]) ** 2 for i in range(3)))
    return Vector((.085 * s, -.065, 0)) + d * (r + lift)


def patch(s, a0, a1, c0, c1, lift, thick, n=3, m=3, edge=None):
    """A sheet bent over the dome. `edge(t)` moves its outer side in degrees."""
    g = [[on_dome(s, lerp(a0, a1 + (edge(j / (m - 1)) if edge else 0), i / (n - 1)), lerp(c0, c1, j / (m - 1)), lift) for j in range(m)] for i in range(n)]
    return vm.merge(*k.shell(g, thick))


def shoulder(b, i, s):
    p = Pen(b, "_plates[%d]" % i)
    c = (.085 * s, -.065, 0)
    p.hull(vm.moved(vm.loft([(-.040, DOME[0] * .97, DOME[2] * .97, 2), (0, DOME[0], DOME[2], 2), (.055, DOME[0] * .947, DOME[2] * .947, 2), (.105, DOME[0] * .792, DOME[2] * .792, 2),
                             (.145, DOME[0] * .538, DOME[2] * .538, 2), (.166, DOME[0] * .26, DOME[2] * .26, 2)], 20, cap0=None, cap1=.03), tr(*c)), None, False)
    p(vm.moved(vm.loft([(-.036, .190, .218, 2), (-.030, .10, .12, 2)], 14, cap0=None, cap1=0), tr(*c)), BLACK, None, PLAIN)
    p.lit(vm.band(-.030, -.004, .213, .243, 2, .03, 22), "team", tr(*c))
    for y0, y1 in ((-.050, -.030), (-.004, .014)):
        p(vm.band(y0, y1, .220, .250, 2, .035, 22), GOLD, tr(*c), INKED)
    if s > 0:
        # A freighter panel, torn off near Buoy Ten.
        rip = (0, 9, -4, 7, -6, 5, 0)
        p(patch(s, -36, 58, -48, 48, .012, .014, 6, 7, lambda t: rip[round(t * 6)]), CREAM, None, INKED, False)
        p(patch(s, -36, 56, 25, 38, .0155, .004, 5, 3), TEAL)
        for a0, a1, c0, c1 in ((-14, -6, -28, 12), (8, 15, -28, 12), (25, 32, -28, 12), (8, 32, -28, -20), (8, 32, 4, 12)):
            p(patch(s, a0, a1, c0, c1, .0165, .004, 3 if a1 - a0 > 10 else 2, 4 if c1 - c0 > 10 else 2), BLACK)
        spots = [(-30, -38), (-30, 40), (-30, 0), (50, -36)]
    else:
        # A dead drone, eye and all.
        q = on_dome(s, 4, 32, -.026)
        n = on_dome(s, 4, 32, .1) - q
        drone(p, on((q, n)), .122)
        spots = [(40, -30), (40, 24), (-46, -38), (30, -50)]
        p(patch(s, 30, 66, -44, 2, .010, .012, 4, 5), RUST, None, INKED, False)
    for a, c1 in spots:
        q = on_dome(s, a, c1, .012)
        p(vm.cylinder(.011, .009, .010, 6), STEEL, on((q, on_dome(s, a, c1, .1) - q)) @ rot(x=90), METAL)


# ------------------------------------------------------------------ head

def head(b):
    p = Pen(b, "head")
    up = tr(0, .030, .022)
    b.add(HELM.mesh(28, cap0=.05, cap1=0), HULL, p.rule, at="head", local=up)
    out, back = HELM.sheet([-26, -46, -68, -68], [26, 46, 68, 68], [.058, .048, .010, -.040], .013, .018, 11)
    p(vm.merge(out, back), BLACK, up)
    # Sleepy lamps: the brow comes down over the top of them.
    for s in (-1, 1):
        lo, hi = sorted((11 * s, 37 * s))
        out, back = HELM.sheet([lo + 2, lo, lo, lo + 5], [hi - 2, hi, hi, hi - 5], [.036, .020, -.012, -.028], .024, .010, 4)
        p.lit(vm.merge(out, back), "core", up)
    brow = [(d, .057 - .022 * abs(d) / 74) for d in (-74, -56, -36, -14, 0, 14, 36, 56, 74)]
    pts = [HELM.around(d, y, .010)[0] for d, y in brow]
    p(k.sweep(pts, (0, 1, 0), [k.chamfered(.050, w, .010) for w in (.024, .040, .050, .054, .054, .054, .050, .040, .024)]), GOLD, up, INKED)
    # Jaw: an iron bumper with a grille.
    pts = [HELM.around(d, -.056, .006)[0] for d in (-82, -60, -40, -20, 0, 20, 40, 60, 82)]
    p(k.sweep(pts, (0, 1, 0), [k.chamfered(.040, w, .010) for w in (.022, .036, .042, .046, .046, .046, .042, .036, .022)]), IRON, up, INKED)
    p(vm.merge(*[vm.moved(k.bar(.012, .026, .008), on(HELM.around(d, -.056, .030))) for d in (-26, -13, 0, 13, 26)]), STEEL, up, METAL)
    # Coil caps for ears.
    for s in (-1, 1):
        m = up @ on(HELM.around(92 * s, .020, -.004))
        p(spun([(.056, 0), (.060, .010), (.048, .020), (.056, .032), (.042, .046)], 11), COPPER, m, STEELINK, False)
        p(spun([(.030, .040), (.026, .054)], 10), STEEL, m, METAL)
    # Crown: a gold stripe over a steel hatch, seen from above, and a stuck washer.
    p.hull(vm.moved(vm.loft([(.150, .118, .108, 2.8), (.176, .108, .098, 2.8), (.184, .092, .082, 2.8)], 20, cap0=None, cap1=0), up))
    p(k.block(.060, .012, .150, .004), GOLD, up @ tr(0, .187, 0))
    p(vm.merge(*[vm.moved(vm.cylinder(.010, .008, .008, 6), up @ tr(x, .184, z)) for x in (-.066, .066) for z in (-.052, .052)]), STEEL, None, METAL)
    # A bent aerial with a rag of foil on it.
    a = up @ tr(-.100, .130, -.070)
    p(vm.tube([(0, 0, 0), (-.006, .085, -.006), (.020, .130, -.016), (.012, .215, -.024)], .0075, 6, [.012, .008, .008, .006]), STEEL, a, STEELINK, False)
    p(vm.ellipsoid(.017, .017, .017, 8, 6), RED, a @ tr(.012, .222, -.024), INKED, False)


# ------------------------------------------------------------------ limbs

def arm(b, name, hand, s):
    upper, fore = b.arm(name, -.310)
    u, f, h = Pen(b, name, upper), Pen(b, name, fore), Pen(b, hand, fore)
    u(vm.ellipsoid(.105, .105, .110, 12, 6), IRON, tr(-.010 * s, -.010, 0), INKED, False)
    u(rod(.062, -.310, -.095), IRON, None, INKED, False)
    u(coil(.086, .130, 4, 11), COPPER, tr(0, -.185, 0), METAL, False)
    f(pin(.078, .190), STEEL, tr(0, -.310, 0), STEELINK, False)
    f(pin(.044, .210, 10, 0), GOLD, tr(0, -.310, 0), PLAIN, False)
    # Forearm: a barrel that widens to the wrist, gold over slate.
    f.hull(vm.loft([(-.345, .080, .086, 3), (-.375, .102, .110, 3), (-.500, .128, .136, 3), (-.560, .126, .134, 3), (-.578, .108, .116, 3)], 15, cap0=0, cap1=0))
    skin = k.Skin([(-.345, .080, .086), (-.375, .102, .110), (-.500, .128, .136), (-.560, .126, .134)], 3)
    out, back = skin.sheet(90 * s - 74, 90 * s + 74, [-.385, -.44, -.500, -.545], .015, .018, 7)
    f(vm.merge(out, back), GOLD, None, INKED, False)
    for i in range(2):
        out, back = skin.sheet(90 * s - 74, 90 * s + 74, [-.420 - .050 * i, -.442 - .050 * i], .0185, .006, 7)
        f(vm.merge(out, back), BLACK)
    f(vm.merge(*[vm.moved(vm.cylinder(.011, .009, .010, 6), on(skin.around(90 * s + d, y, .016)) @ rot(x=90)) for d in (-64, 64) for y in (-.400, -.530)]), STEEL, None, METAL)
    # The grab: a lit magnet for a palm, three claws outside, one inside.
    h(vm.loft([(.030, .092, .096, 2.4), (-.010, .112, .120, 2.6), (-.062, .106, .116, 2.6), (-.074, .088, .098, 2.6)], 16, cap0=0, cap1=0), IRON, None, INKED)
    h.lit(vm.cylinder(.072, .066, .018, 14), "tint", tr(0, -.088, 0))
    claw = [(.084, -.020), (.140, -.075), (.148, -.150), (.098, -.225), (.030, -.258)]
    thick = (.060, .066, .058, .044, .014)
    for z, turn in ((-.092, 10), (0, 0), (.092, -10)):
        m = tr(0, 0, z) @ rot(y=turn * s)
        h(k.sweep([(x * s, y, 0) for x, y in claw], (0, 0, 1), [k.chamfered(w, d, .010) for w, d in zip((.062, .066, .060, .048, .020), thick)]), STEEL, m, STEELINK)
        h(vm.moved(vm.cylinder(.026, .026, .076, 8), tr(.140 * s, -.078, -.038) @ rot(x=90)), GOLD, m, METAL, False)
    # The scoop behind the claws.
    g = [[(x * s * .93, y + .006, z) for x, y in claw[1:4]] for z in (-.115, -.05, .05, .115)]
    out, back = k.shell(g, .012)
    h(vm.merge(out, back), GOLD)
    thumb = [(-.080, -.020), (-.130, -.070), (-.128, -.135), (-.072, -.195)]
    h(k.sweep([(x * s, y, 0) for x, y in thumb], (0, 0, 1), [k.chamfered(w, d, .010) for w, d in zip((.080, .084, .070, .028), (.056, .058, .046, .014))]), STEEL, None, STEELINK)
    h(vm.moved(vm.cylinder(.026, .026, .092, 8), tr(-.130 * s, -.074, -.046) @ rot(x=90)), GOLD, None, METAL, False)


def leg(b, name, s):
    thigh, shin = b.leg(name, -.405, -.780)
    t, p = Pen(b, name, thigh), Pen(b, name, shin)
    t(vm.ellipsoid(.112, .100, .118, 12, 6), IRON, tr(0, -.010, 0), INKED, False)
    t.hull(vm.loft([(-.055, .092, .104, 3), (-.085, .110, .124, 3), (-.255, .106, .120, 3), (-.300, .086, .098, 3)], 15, cap0=0, cap1=0))
    t(rod(.060, -.400, -.280), IRON, None, PLAIN, False)
    q = tr(0, -.180, .122)
    t(k.plate(k.chamfered(.130, .130, .024), .020, .005), GOLD, q, INKED)
    t(bolts([(x, y, .010) for x in (-.046, .046) for y in (-.046, .046)], .010), STEEL, q, METAL)
    # Knee drum with a cap.
    p(pin(.074, .196), STEEL, tr(0, -.405, 0), STEELINK, False)
    p(pin(.044, .214, 10, 0), GOLD, tr(0, -.405, 0), PLAIN, False)
    p(k.shard(k.slate([(-.070, -.060), (.070, -.060), (.084, .020), (.050, .072), (-.050, .072), (-.084, .020)], .050, 0, (0, .006, .060)), .006), GOLD, tr(0, -.400, .064), INKED)
    # Shin: a slate column, a coil round the ankle.
    p.hull(vm.loft([(-.445, .080, .088, 3), (-.475, .102, .112, 3), (-.610, .116, .128, 3), (-.645, .100, .112, 3)], 15, cap0=0, cap1=0))
    p(coil(.110, .076, 2, 14), COPPER, tr(0, -.680, 0), METAL, False)
    p(k.plate([(-.060, -.075), (.060, -.075), (.076, .040), (.056, .070), (-.056, .070), (-.076, .040)], .022, .006), GOLD, tr(0, -.545, .122) @ rot(x=-5), INKED)
    p(vm.merge(*[vm.moved(k.bar(.076, .014, .006), tr(0, -.040 + .030 * i, .013)) for i in range(3)]), BLACK, tr(0, -.545, .122) @ rot(x=-5))
    # Magnet boot: a slate upper, a gold toe cap, a red shoe magnet for a sole.
    p.hull(vm.loft([(-.815, .110, .172, 3, 0, .070), (-.775, .108, .165, 3, 0, .066), (-.735, .100, .130, 2.8, 0, .034), (-.700, .092, .104, 2.6, 0, .006)], 15, cap0=0, cap1=0))
    p(vm.sphere_patch(.116, -80, 80, 4, 74, 10, 4, ry=.080, rz=.105, center=(0, -.812, .146)), GOLD, None, INKED, False)
    shoe = [(-.082, -.092), (-.082, .150)] + [(math.sin(math.radians(a)) * .082, .170 + math.cos(math.radians(a)) * .080) for a in range(-60, 61, 30)] + [(.082, .150), (.082, -.092)]
    p(k.sweep([(x, -.837, z) for x, z in shoe], (0, 1, 0), k.chamfered(.046, .064, .008)), RED, None, INKED)
    for x in (-1, 1):
        p(k.block(.068, .047, .040, .005), STEEL, tr(.082 * x, -.8365, -.106), STEELINK)
    p(k.block(.110, .036, .240, .004), IRON, tr(0, -.830, .040))


# ------------------------------------------------------------------ the disk

def disk(b):
    p = Pen(b, "_disk")
    # A bright inner ring and broken streaks of dust outside it.
    n = 54
    pts = [(math.sin(2 * math.pi * i / n) * .775, 0, math.cos(2 * math.pi * i / n) * .775) for i in range(n)]
    p.lit(k.sweep(pts, (0, 1, 0), [(.013, 0), (0, .026), (-.013, 0), (0, -.026)], close=True), "tint")
    for r, a0, a1, w in ((.828, 10, 120, .012), (.836, 150, 265, .014), (.826, 285, 350, .010), (.930, 60, 160, .010), (.925, 210, 330, .010)):
        p.lit(arc(r, a0, a1, w, .009, 10), "tint")
    for r, a0, a1, w in ((.880, -20, 95, .020), (.890, 118, 215, .022), (.880, 232, 325, .020), (.968, 0, 62, .012), (.970, 170, 236, .012)):
        p(arc(r, a0, a1, w, .010, 9), "9A7638")
    chips = []
    for i in range(30):
        a, r = math.radians(i * 137.5), .82 + .16 * ((i * 7) % 10) / 9
        q = .011 + .005 * (i % 4)
        chips.append(vm.moved(k.bar(q * 1.7, q, q * 1.2), tr(math.sin(a) * r, .03 * math.sin(i * 2.1), math.cos(a) * r) @ rot(i * 40, i * 65, i * 25)))
    p(vm.merge(*chips[::2]), STONE)
    p(vm.merge(*chips[1::2]), STEEL, None, METAL)

    # The big pieces, each tumbling on its own node.
    r = [Pen(b, "_rocks[%d]" % i) for i in range(12)]
    r[0](torn(.230, .170, .022, .30), GOLD, rot(x=60), INKED)
    r[0](bolts([(x, y, .012) for x in (-.09, .055) for y in (-.055, .055)], .010), STEEL, rot(x=60), METAL)
    r[1](bolt(.088), STEEL, tr(0, .045, 0), STEELINK)
    r[2](stone(3, (.098, .080, .090)), STONE, None, INKED)
    r[3](k.gear(.115, .046, 10, .044, .022, .5), COPPER, rot(x=35), STEELINK)
    drone(r[4], tr(0, 0, -.03), .092)
    boot(r[5], tr(0, .12, -.03))
    pan = rot(x=70)
    r[6](k.block(.220, .150, .016, .004), SOLAR, pan, INKED)
    r[6](vm.merge(*[vm.moved(k.bar(.005, .146, .019), tr(x, 0, 0)) for x in (-.055, 0, .055)], vm.moved(k.bar(.216, .005, .019), tr())), STEEL, pan)
    r[6](vm.tube([(-.10, 0, 0), (-.150, .01, 0), (-.172, .035, 0)], .009, 5), STEEL, pan, METAL, False)
    r[7](stone(11, (.088, .076, .100)), STONE, None, INKED)
    r[8](nut(.092, .060), GOLD, rot(x=30), STEELINK)
    r[9](vm.tube([(-.10, -.03, 0), (-.03, -.03, 0), (.018, -.014, 0), (.034, .034, 0), (.034, .085, 0)], .031, 9), RUST, None, INKED, False)
    r[9](vm.merge(vm.moved(vm.cylinder(.050, .050, .018, 10), tr(-.100, -.03, 0) @ rot(z=90)), vm.moved(vm.cylinder(.050, .050, .018, 10), tr(.034, .076, 0))), STEEL, None, STEELINK)
    r[10](stone(17, (.080, .095, .078)), STONE, None, INKED)
    r[11](torn(.230, .200, .020, .25), CREAM, rot(x=50), INKED)
    r[11](k.bar(.150, .036, .028), TEAL, rot(x=50) @ tr(-.030, .045, .002))


def build(b: vm.Build):
    body(b)
    shoulder(b, 0, -1)
    shoulder(b, 1, 1)
    head(b)
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    disk(b)
