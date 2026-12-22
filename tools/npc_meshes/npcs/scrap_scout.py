"""Scrap scout (visuals/scrap_scout_model.gd): a skittish salvage bird the
size of a dog. Made by Opus 5.6 (Dec 2026).

One big camera eye in a barrel under a steel shutter, a hooked beak, a bitten
satellite dish for a crest, stub wings of cut sheet metal folded against an
egg of a body, a canvas satchel stuffed with stolen parts, a crane claw
tucked under the breast and long reverse-knee legs. The lead scout
(scrap_scout_leader, same script) flies a pennant from a whip mast and wears
shoulder plates and a fuller satchel.

Pivots: Body (bob), Torso, Satchel, Neck, Head, Eye (ScrapScoutAnim scales
it), Dish, Mast, Claw, Leg_* and Shin_*. New with this model: tail, wing_*,
foot_*, flap, jaw, lid, grip, finger_* and the lead's pennant.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

INK = "rgb:FFFFFF"  # painted per vertex, ink outlined
CREAM, TAN, OCHRE, RUST = "C9BD9F", "A0967F", "B98A3C", "8A4F31"
PATINA, STEEL, IRON, SOOT = "8A9C90", "85888C", "4C4D52", "2A2A2E"
CANVAS, STRAP = "93694A", "4F3829"
AMBER = "part:0/0/5/3"


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def worn(hexa, amount=0.5, scale=9.0):
    """Paint with rust creeping in by patches."""
    a, r = k.srgb(hexa), k.srgb(RUST)

    def fn(co):
        n = (math.sin(co.x * scale * 1.7 + 1.3) + math.sin(co.y * scale * 2.1 + co.z * 5.0) + math.sin(co.z * scale * 1.3 - co.x * 7.0)) / 3
        return tuple(a if n < 0.15 else a + (r - a) * min(1.0, (n - 0.15) * 2.2) * amount)
    return fn


def adder(b, name):
    """Adds pieces to one node: put(mesh, color, local, role)."""
    n = b.bone(name)
    at = b.path(name)

    def put(bm, color=None, local=None, role=INK, **kw):
        if color is not None:
            kw["color"] = color if callable(color) else flat(color)
        b.add(bm, role, n, at=at, local=local, **kw)
    return put


def disc(r, w, segs=10, x=0.0):
    """A drum across X, centered on x."""
    return vm.moved(vm.cylinder(r, r, w, segs), tr(x, 0, 0) @ rot(0, 0, 90) @ tr(0, -w * 0.5, 0))


def strut(points, sizes, c=0.25, side=(1, 0, 0)):
    """A chamfered beam through `points`, (width, depth) at each."""
    return k.sweep(points, side, [k.chamfered(w, d, min(w, d) * c) for w, d in sizes])


def facing(outline, thick, w=0.01):
    """A plate drawn as (z, y) seen from the side, `thick` across X."""
    return vm.moved(k.plate(outline, thick, w), rot(0, -90, 0))


def cog_plate(outer, inner, teeth, thick):
    """A cog cut from plate, facing +Z."""
    o = []
    for i in range(teeth):
        for f, q in ((-0.30, inner), (-0.17, outer), (0.17, outer), (0.30, inner)):
            a = 2 * math.pi * (i + f) / teeth
            o.append((math.cos(a) * q, math.sin(a) * q))
    return k.plate(o, thick, 0.007)


def build(b):
    leader = b.id.endswith("_leader")
    pelvis(b)
    torso(b, leader)
    tail(b)
    for key, s in (("l", -1), ("r", 1)):
        wing(b, key, s)
        leg(b, key, s)
        foot(b, key)
    satchel(b, 1.25 if leader else 1.0, leader)
    neck(b)
    head(b)
    dish(b)
    claw(b)
    if leader:
        mast(b)


# ---------------------------------------------------------------- body

TILT = tr(0, 0.12, 0.05) @ rot(-18, 0, 0)
EGG = ((-0.50, 0.12, 0.13), (-0.40, 0.21, 0.20), (-0.22, 0.29, 0.28), (0.0, 0.335, 0.325),
       (0.20, 0.325, 0.315), (0.36, 0.26, 0.25), (0.47, 0.15, 0.15))


def egg(z, deg, lift=0.0):
    """A point on the body: z along it, deg round it (0 top, 90 his +X)."""
    rx, ry = (float(np.interp(z, [e[0] for e in EGG], [e[i] for e in EGG])) + lift for i in (1, 2))
    a = math.radians(deg)
    return (rx * math.sin(a), ry * math.cos(a), z)


def casing(z0, z1, a0, a1, lift, thick=0.03, cols=9, rows=5):
    """A plate lying on the egg. z0 / z1 may change with the angle: fn(0..1)."""
    f0 = z0 if callable(z0) else (lambda t: z0)
    f1 = z1 if callable(z1) else (lambda t: z1)
    g = [[egg(lerp(f0(i / (cols - 1)), f1(i / (cols - 1)), j / (rows - 1)), lerp(a0, a1, i / (cols - 1)), lift) for j in range(rows)] for i in range(cols)]
    return vm.merge(*k.shell(g, thick))


def pelvis(b):
    put = adder(b, "Body")
    put(disc(0.10, 0.30, 12), IRON, tr(0, -0.10, -0.02))
    put(k.block(0.17, 0.16, 0.20, 0.02, (0.8, 0.8)), SOOT, tr(0, -0.03, -0.02), flat=True)


def torso(b, leader):
    put = adder(b, "0/0")
    put(vm.loft([(z, rx, ry, 2.2) for z, rx, ry in EGG], 12, cap0=0.4, cap1=0.4), IRON, TILT @ rot(90, 0, 0) @ vm.scl(1, 1, -1))
    # Breast: a cream bib over the front, with a chin to it.
    put(casing(lambda t: 0.12 - 0.16 * math.sin(math.pi * t), 0.43, 105, 255, 0.035, 0.035, 11), worn(CREAM), TILT)
    # Two hoops show in the gap behind it.
    for z in (-0.12, -0.27):
        put(casing(z - 0.03, z + 0.03, 70, 290, 0.022, 0.03, 13, 2), STEEL, TILT)
    # Collar plates over the shoulders and a saddle under the satchel.
    for s in (-1, 1):
        put(casing(0.17, 0.44, s * 12, s * 92, 0.045, 0.035, 7), worn(TAN if s < 0 else CREAM), TILT)
    put(casing(-0.40, 0.14, -52, 52, 0.03, 0.04, 9), worn(TAN), TILT)
    # The vent: a dark hood with three lit slots.
    put(k.shard(k.slate([(-0.15, 0.13), (0.15, 0.13), (0.205, -0.02), (0.11, -0.21), (-0.11, -0.21), (-0.205, -0.02)], 0.10, -0.06), 0.014), worn(CREAM), TILT @ tr(0, -0.03, 0.47), flat=True)
    m = TILT @ tr(0, -0.03, 0.55) @ rot(4, 0, 0)
    put(k.block(0.25, 0.17, 0.10, 0.016, (0.86, 0.9)), SOOT, m, flat=True)
    for i in range(3):
        put(k.bar(0.18 - i * 0.025, 0.026, 0.03), None, m @ tr(0, 0.046 - i * 0.046, 0.048), "part:0/0/2", ao=False, flat=True)
    # The satchel's straps come over the shoulders to a buckle by the vent.
    for s in (-1, 1):
        pts, nrm = [], []
        for z, a in ((-0.16, 22), (0.02, 27), (0.17, 36), (0.28, 57), (0.27, 84), (0.19, 108)):
            p, q = Vector(egg(z, s * a, 0.062)), Vector(egg(z, s * a, 0.10))
            pts.append(p)
            nrm.append(q - p)
        put(vm.ribbon(pts, nrm, 0.055, 0.022), STRAP, TILT)
        put(k.block(0.07, 0.07, 0.03, 0.008), OCHRE, TILT @ k.place(egg(0.28, s * 57, 0.066), nrm[3]), flat=True)
    if leader:
        # Shoulder plates: two lapped shells each, no two the same.
        for s in (-1, 1):
            m = tr(s * 0.335, 0.33, 0.13) @ rot(-18, 0, s * -30)
            for w, d, y, c in ((0.30, 0.50, 0.0, RUST), (0.22, 0.37, 0.055, OCHRE)):
                put(k.shard([(q * w * f, y - 0.045, r * d * e) for q in (-1, 1) for r in (-1, 1) for f, e in ((0.5, 0.32), (0.3, 0.5))] +
                            [(q * w * 0.26, y + 0.045, r * d * 0.3) for q in (-1, 1) for r in (-1, 1)], 0.012), worn(c), m, flat=True)
            put(vm.moved(k.crystal(0.19, 0.05, 5, w=0), rot(-90, 0, 0)), STEEL, m @ tr(0, 0.08, 0.02), flat=True)


def tail(b):
    """A fan of three cut plates round a lit lamp."""
    put = adder(b, "tail")
    put(disc(0.05, 0.13, 8), IRON)
    for i, (yaw, n, c) in enumerate(((0, 0.40, CREAM), (-27, 0.34, OCHRE), (27, 0.34, TAN))):
        o = [(-0.04, 0.0), (0.04, 0.0), (0.075, n * 0.62), (0.045, n), (-0.03, n * 0.90), (-0.075, n * 0.70)]
        put(vm.moved(k.plate(o, 0.034, 0.008), rot(-90, 0, 0)), worn(c, 0.7), tr(0, 0.012 - abs(yaw) * 0.0012, 0) @ rot(24, yaw, 0), flat=True)
    put(vm.tube([(0, 0.03, -0.02), (0, 0.13, -0.17), (0, 0.17, -0.31)], 0.02, 6, [0.026, 0.018, 0.016]), IRON)
    put(vm.ellipsoid(0.048, 0.048, 0.048, 8, 6), None, tr(0, 0.18, -0.345), "part:0/0/4", ao=False)


def wing(b, key, s):
    """A stub wing: a shoulder plate and three blades folded along the flank."""
    put = adder(b, "wing_" + key)
    m = tr(s * 0.012, 0, 0) @ rot(0, s * 5, s * 3)
    put(disc(0.055, 0.12, 9), IRON)
    for i, (c, drop, reach) in enumerate(((TAN, 0.27, 0.40), (PATINA if s > 0 else OCHRE, 0.20, 0.50), (CREAM, 0.11, 0.57))):
        o = [(0.05, -drop * 0.5), (0.0, -drop - 0.03), (-reach * 0.62, -drop - 0.03), (-reach, -drop * 0.62 + 0.02), (-reach * 0.55, -drop + 0.095), (0.0, -drop + 0.11)]
        put(facing(o, 0.028, 0.007), worn(c, 0.6), m @ tr(s * (0.026 + 0.022 * i), 0, 0), flat=True)
    o = [(0.12, -0.02), (0.08, -0.13), (-0.04, -0.17), (-0.20, -0.09), (-0.22, 0.0), (-0.10, 0.07), (0.05, 0.07)]
    put(facing(o, 0.045, 0.013), worn(CREAM, 0.6), m @ tr(s * 0.10, 0, 0), flat=True)


# ---------------------------------------------------------------- satchel

def satchel(b, c, leader):
    put = adder(b, "0/0/5")
    size = vm.scl(c, c, c)
    m = rot(-12, 0, 0) @ size
    # A canvas bag gone round with loot, on an iron frame.
    put(vm.loft([(-0.15, 0.17, 0.12, 3.6), (-0.08, 0.215, 0.165, 3.2), (0.03, 0.21, 0.16, 3.2), (0.12, 0.175, 0.13, 3.4)], 16, cap0=0.15, cap1=0.1),
        k.fade(STRAP, CANVAS, -0.15, 0.0, 1), m)
    put(k.block(0.40, 0.035, 0.30, 0.01), IRON, m @ tr(0, -0.155, 0), flat=True)
    for s in (-1, 1):
        put(k.block(0.12, 0.13, 0.06, 0.02, (0.85, 0.7)), RUST, m @ tr(s * 0.10, -0.06, -0.165), flat=True)
    # The loot: a cog, a pipe, a spring and a bent rod.
    cog = m @ tr(-0.08, 0.17, 0.02) @ rot(-14, 40, 10)
    put(cog_plate(0.165, 0.115, 7, 0.05), STEEL, cog, flat=True)
    put(vm.moved(vm.cylinder(0.05, 0.05, 0.10, 8), rot(90, 0, 0) @ tr(0, -0.05, 0)), OCHRE, cog)
    p = m @ tr(0.13, 0.05, 0.03) @ rot(-8, 0, -24)
    put(vm.cylinder(0.034, 0.034, 0.25, 8), PATINA, p)
    put(vm.cylinder(0.05, 0.05, 0.05, 8), OCHRE, p @ tr(0, 0.22, 0))
    if leader:
        put(vm.tube([(0.02, 0.05, 0.05), (0.03, 0.24, 0.07), (-0.03, 0.34, 0.04)], 0.018, 5), RUST, m)
        # A bedroll strapped under the frame.
        put(disc(0.075, 0.42, 10), OCHRE, m @ tr(0, -0.13, -0.20))
        for s in (-1, 1):
            put(disc(0.083, 0.035, 10, s * 0.12), STRAP, m @ tr(0, -0.13, -0.20))
    put(vm.ellipsoid(0.042, 0.042, 0.042, 8, 6), None, tr(0.19 * c, 0.02 * c, 0.14 * c), AMBER, ao=False)
    put(vm.cylinder(0.034, 0.034, 0.035, 8), IRON, tr(0.19 * c, -0.035 * c, 0.14 * c))
    # The flap lies over the back of the bag, held by one strap.
    flap = adder(b, "flap")
    g = []
    for i in range(7):
        x = lerp(-0.20, 0.20, i / 6)
        sag = 0.012 * math.cos(i * 2.1)
        g.append([Vector((x * w * c, (y + sag * w) * c, z * c)) for w, y, z in ((0.80, -0.005, 0.0), (0.92, 0.012, -0.08), (1.0, 0.0, -0.20), (1.06, -0.06, -0.305), (1.02 - 0.12 * abs(i - 3) / 3, -0.15 - 0.03 * math.cos((i - 3) * 0.9), -0.345))])
    flap(vm.merge(*k.shell(g, 0.028 * c)), k.fade(CANVAS, "A98258", -0.16, 0.0, 1))
    flap(k.sweep([(0, y * c, z * c) for y, z in ((0.022, -0.02), (0.028, -0.10), (0.014, -0.21), (-0.055, -0.325), (-0.18, -0.365))], (1, 0, 0), k.chamfered(0.06 * c, 0.02, 0.005)), STRAP, flat=True)
    flap(k.block(0.085 * c, 0.065 * c, 0.03, 0.008), OCHRE, tr(0, -0.13 * c, -0.365 * c), flat=True)


# ---------------------------------------------------------------- neck, head

def neck(b):
    put = adder(b, "neck")
    pts = [(0, -0.07, -0.05), (0, 0.06, 0.035), (0, 0.18, 0.05), (0, 0.29, 0.12)]
    put(vm.tube(pts, 0.05, 9, [0.075, 0.055, 0.05, 0.05]), SOOT)
    for (y, z, r, a) in ((0.0, 0.0, 0.088, 32), (0.085, 0.04, 0.078, 16), (0.165, 0.05, 0.070, 14), (0.24, 0.088, 0.066, 38)):
        put(vm.cylinder(r, r * 0.9, 0.045, 10), STEEL if y < 0.2 else OCHRE, tr(0, y, z) @ rot(a, 0, 0) @ tr(0, -0.02, 0))
    for s in (-1, 1):
        put(vm.tube([(s * 0.10, -0.06, -0.02), (s * 0.125, 0.08, 0.0), (s * 0.09, 0.22, 0.03), (s * 0.06, 0.29, 0.09)], 0.016, 5), RUST if s < 0 else IRON)


def head(b):
    put = adder(b, "head")
    # Skull: a dark wedge with a cream cap and cheek plates.
    put(vm.loft([(-0.15, 0.09, 0.075, 3.0), (-0.06, 0.13, 0.105, 3.2), (0.07, 0.125, 0.105, 3.2), (0.15, 0.095, 0.08, 3.0)], 12, cap0=0.3, cap1=0.1), IRON, rot(90, 0, 0) @ vm.scl(1, 1, -1))
    put(k.shard([(-0.125, 0.05, -0.17), (0.125, 0.05, -0.17), (-0.155, 0.055, 0.03), (0.155, 0.055, 0.03), (-0.11, 0.085, 0.13), (0.11, 0.085, 0.13),
                 (-0.07, 0.145, -0.13), (0.07, 0.145, -0.13), (-0.08, 0.155, 0.02), (0.08, 0.155, 0.02), (0, 0.15, 0.13)], 0.012), worn(CREAM), flat=True)
    for s in (-1, 1):
        o = [(-0.15, 0.04), (-0.17, -0.03), (-0.06, -0.115), (0.06, -0.10), (0.10, -0.03), (0.07, 0.04)]
        put(facing(o, 0.035, 0.009), worn(OCHRE if s < 0 else CREAM, 0.6), tr(s * 0.135, 0, 0) @ rot(0, s * -4, 0), flat=True)
        # Swept fins behind the cheeks.
        o = [(0.0, -0.035), (0.0, 0.035), (-0.12, 0.10), (-0.25, 0.13), (-0.14, 0.03)]
        put(facing(o, 0.022, 0.006), worn(RUST if s < 0 else TAN), tr(s * 0.155, 0.02, -0.06) @ rot(0, s * 22, 0), flat=True)
        put(disc(0.036, 0.03, 8, s * 0.162), STEEL, tr(0, -0.015, -0.03))
    # The eye's barrel, long enough to hood the lens.
    put(vm.lathe([(0.085, -0.02), (0.118, 0.0), (0.118, 0.075), (0.108, 0.088), (0.088, 0.088), (0.082, 0.05)], 16, True, False), SOOT, tr(0, 0.04, 0.12) @ rot(90, 0, 0))
    put(vm.torus(0.119, 0.014, 16, 5), OCHRE, tr(0, 0.04, 0.145) @ rot(90, 0, 0))
    adder(b, "eye")(vm.ellipsoid(0.082, 0.082, 0.055, 14, 8), None, None, "part:Eye", ao=False)
    # Beak: a hooked upper half, and the jaw below it.
    put(k.sweep([(0, -0.055, 0.10), (0, -0.062, 0.20), (0, -0.085, 0.31), (0, -0.135, 0.385), (0, -0.19, 0.395)], (1, 0, 0),
                [k.chamfered(w, d, min(w, d) * 0.3) for w, d in ((0.17, 0.065), (0.145, 0.07), (0.10, 0.065), (0.055, 0.05), (0.012, 0.014))]), worn(OCHRE, 0.7), flat=True)
    jaw = adder(b, "jaw")
    jaw(k.sweep([(0, -0.03, -0.01), (0, -0.05, 0.09), (0, -0.075, 0.18), (0, -0.105, 0.245)], (1, 0, 0),
                [k.chamfered(w, d, min(w, d) * 0.3) for w, d in ((0.14, 0.05), (0.115, 0.05), (0.07, 0.04), (0.02, 0.018))]), STEEL, flat=True)
    jaw(disc(0.032, 0.30, 8), IRON)
    # Shutter: a hood over the top of the lens, hinged at its sides.
    lid = adder(b, "lid")
    g = [[(0.132 * math.cos(math.radians(p)) * math.sin(math.radians(y)), 0.132 * math.sin(math.radians(p)), 0.128 * math.cos(math.radians(p)) * math.cos(math.radians(y))) for p in (38, 56, 74, 90)]
         for y in range(-90, 91, 20)]
    lid(vm.merge(*k.shell(g, 0.018)), worn(CREAM))
    for s in (-1, 1):
        lid(disc(0.034, 0.035, 8, s * 0.130), STEEL)


def dish(b):
    """A satellite dish with a bite out of its rim, facing up and forward."""
    put = adder(b, "dish")
    m = tr(0, 0.085, -0.05) @ rot(32, 0, -6)
    put(vm.cylinder(0.06, 0.045, 0.05, 9), SOOT, tr(0, -0.02, 0))
    put(vm.tube([(0, 0, 0), (0, 0.085, -0.04)], 0.032, 7), STEEL)
    g = []
    for i in range(25):
        a = 2 * math.pi * i / 24
        gap = abs((math.degrees(a) - 292 + 180) % 360 - 180)
        rim = 0.23 * lerp(0.70, 1.0, vm.smoothstep(12, 46, gap))
        g.append([(math.cos(a) * rim * t, 0.01 + 0.105 * (rim / 0.23 * t) ** 2, math.sin(a) * rim * t) for t in (0.14, 0.55, 1.0)])
    back, bowl = k.shell(g, 0.018)
    put(back, worn(PATINA, 0.7), m)
    put(bowl, k.fade(OCHRE, CREAM, 0.03, 0.06, 1), m)
    put(vm.cylinder(0.05, 0.04, 0.03, 9), IRON, m)
    put(vm.tube([(0, 0.02, 0), (0, 0.15, 0)], 0.016, 6), IRON, m)
    put(vm.ellipsoid(0.052, 0.052, 0.052, 10, 7), None, m @ tr(0, 0.165, 0), "part:0/0/6/1/3/2", ao=False)


def mast(b):
    put = adder(b, "Mast")
    put(vm.cylinder(0.04, 0.032, 0.06, 8), OCHRE, tr(0, -0.01, 0))
    put(vm.tube([(0, 0.0, 0.0), (0, 0.28, -0.05), (0, 0.60, -0.12)], 0.015, 6, [0.022, 0.016, 0.012]), IRON)
    put(vm.ellipsoid(0.045, 0.045, 0.045, 8, 6), None, tr(0, 0.625, -0.125), AMBER, ao=False)
    put(vm.ellipsoid(0.03, 0.03, 0.03, 8, 5), None, tr(0, 0.29, -0.052), AMBER, ao=False)
    # A torn pennant, streaming back.
    flag = adder(b, "pennant")
    g = []
    for i, (z, y0, y1) in enumerate(((0.0, -0.17, 0.05), (-0.08, -0.16, 0.05), (-0.16, -0.14, 0.035), (-0.24, -0.125, 0.02), (-0.31, -0.075, -0.01), (-0.38, -0.10, -0.075))):
        # It rolls over as it streams, so it shows from above too.
        x, a = 0.03 * math.sin(i * 1.25), math.radians(min(i, 3) * 20)
        g.append([(x - q * math.sin(a) * 1.25, q * math.cos(a) * 1.25, z * 1.15) for q in (lerp(y0, y1, t) for t in (0.0, 0.5, 1.0))])
    flag(vm.merge(*k.shell(g, 0.016)), lambda co: tuple(k.srgb(OCHRE if co.z < -0.12 or co.z > -0.04 else CREAM)))


# ---------------------------------------------------------------- claw

def claw(b):
    put = adder(b, "claw")
    put(disc(0.062, 0.15, 10), IRON)
    put(strut([(0, 0.0, 0.0), (0, -0.045, 0.13), (0, -0.14, 0.285)], [(0.085, 0.105), (0.08, 0.095), (0.06, 0.07)]), worn(OCHRE, 0.7), flat=True)
    put(vm.tube([(0, -0.07, 0.02), (0, -0.175, 0.24)], 0.02, 6), STEEL)
    grip = adder(b, "grip")
    grip(disc(0.05, 0.13, 9), IRON)
    grip(k.block(0.13, 0.05, 0.09, 0.012, (0.8, 0.8)), RUST, tr(0, -0.03, 0.02), flat=True)
    grip(vm.ellipsoid(0.034, 0.034, 0.034, 8, 6), None, tr(0, -0.065, 0.03), AMBER, ao=False)
    for key, s in (("finger_l", -1), ("finger_r", 1)):
        put = adder(b, key)
        put(strut([(0, 0.01, 0), (s * 0.055, -0.07, 0.03), (s * 0.05, -0.15, 0.045), (s * -0.015, -0.215, 0.04)],
                  [(0.045, 0.06), (0.04, 0.055), (0.034, 0.045), (0.010, 0.014)], side=(0, 0, 1)), STEEL, flat=True)
        put(vm.ellipsoid(0.034, 0.034, 0.04, 7, 5), IRON)


# ---------------------------------------------------------------- legs

def leg(b, key, s):
    put = adder(b, "leg_" + key)
    put(disc(0.075, 0.12, 10), IRON)
    # A drumstick of a thigh under one cut plate.
    put(strut([(0, 0.02, 0.01), (0, -0.16, -0.06), (0, -0.36, -0.17)], [(0.10, 0.17), (0.09, 0.14), (0.055, 0.06)]), IRON, flat=True)
    o = [(0.10, 0.05), (0.115, -0.05), (0.02, -0.21), (-0.115, -0.31), (-0.15, -0.26), (-0.12, -0.08), (-0.05, 0.07)]
    put(facing(o, 0.05, 0.013), worn(CREAM if s < 0 else TAN, 0.6), tr(s * 0.055, 0, 0) @ rot(0, 0, s * 3), flat=True)
    # Shin: knee drum, a long bone with a guard, a piston behind.
    shin = adder(b, "shin_" + key)
    shin(disc(0.058, 0.09, 10), IRON)
    for q in (-1, 1):
        shin(disc(0.042, 0.022, 8, q * 0.052), None, None, "part:%s/1" % b.path("shin_" + key), ao=False)
    shin(strut([(0, 0.03, -0.02), (0, -0.20, 0.045), (0, -0.45, 0.13)], [(0.055, 0.075), (0.052, 0.06), (0.045, 0.05)]), STEEL, flat=True)
    o = [(0.05, -0.05), (0.095, -0.16), (0.135, -0.31), (0.085, -0.32), (0.03, -0.17), (0.0, -0.06)]
    shin(facing(o, 0.082, 0.012), worn(OCHRE if s > 0 else RUST, 0.6), flat=True)
    shin(vm.tube([(0, -0.04, -0.045), (0, -0.33, 0.045)], 0.014, 5), SOOT)


def foot(b, key):
    put = adder(b, "foot_" + key)
    put(disc(0.044, 0.085, 9), IRON)
    put(k.block(0.085, 0.05, 0.09, 0.012, (0.75, 0.75)), IRON, tr(0, -0.045, 0.01), flat=True)
    for t in (-1, 0, 1, 2):
        n = (0.22, 0.25, 0.22, 0.13)[t + 1]
        m = tr(0, 0, 0.0) @ rot(0, 180 if t == 2 else t * 36, 0)
        put(strut([(0, -0.045, 0.02), (0, -0.038, n * 0.5), (0, -0.062, n * 0.8)], [(0.045, 0.05), (0.04, 0.045), (0.034, 0.034)]), STEEL, m, flat=True)
        put(k.shard([(-0.02, -0.080, n * 0.72), (0.02, -0.080, n * 0.72), (-0.016, -0.036, n * 0.76), (0.016, -0.036, n * 0.76), (0, -0.082, n + 0.03)], 0), CREAM, m, flat=True)
