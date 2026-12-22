"""Overclock Sentinel (buff camp, visuals/sentinel_model.gd): a derelict
furnace guard running far past its limits. Made by Opus 5.6 (Dec 2026).

A walking boiler: a round furnace mouth fills the chest, its overclock core
and two gyro rings burning behind a pair of barred doors. Lapped pauldron
plates ride over red hot shoulders that show through the gaps, the steel round
every hot spot is heat-tinted (straw, bronze, violet), and forge-hammer fists
hang from piston arms. A great helm with one tall visor slit looks out over
the collar. Its left shoulder still wears the old guard's amber stripes; the
right one has lost a corner and got a patch.

Pivots: Body (bob), Core (SentinelAnim scales it with heat), Rings and its two
spinning ring pivots, Head, ArmL / ArmR, Vents (stretch with heat), leg_l / r.
New with this model: pauldron_*, cage_* (furnace doors), fore_* (elbows),
knee_* and foot_*.
"""

import math

import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

INK = "rgb:FFFFFF"      # painted per vertex, ink outlined
HOT = "part:0/8"        # shared amber glow
SLATE, PALE, IRON, SOOT = "8D95A6", "B3BAC6", "50555F", "26282E"
STEEL, AMBER, CREAM = "777D88", "C07F2C", "D8CDB4"
STRAW, BRONZE, VIOLET = "CFA35C", "9A6440", "5E4560"


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def ramp(stops, axis=1):
    """A color running through [(position, hex), ...] along one axis."""
    s = [(p, k.srgb(h)) for p, h in stops]

    def fn(co):
        v = co[axis]
        if v <= s[0][0]:
            return tuple(s[0][1])
        for (p0, c0), (p1, c1) in zip(s, s[1:]):
            if v <= p1:
                return tuple(c0 + (c1 - c0) * ((v - p0) / (p1 - p0)))
        return tuple(s[-1][1])
    return fn


def arc(r, a0, a1, n, cx=0.0, cy=0.0):
    """Points on a circle in XY, angles in degrees from +X."""
    return [(cx + r * math.cos(math.radians(lerp(a0, a1, i / n))), cy + r * math.sin(math.radians(lerp(a0, a1, i / n)))) for i in range(n + 1)]


def side(outline, s):
    """Mirrors an outline drawn for the +X side when s is -1."""
    return outline if s > 0 else [(-x, y) for x, y in outline][::-1]


def beam(points, across, w, d, c=0.3):
    """A chamfered bar through `points`: w along `across`, d deep."""
    return k.sweep(points, across, k.chamfered(w, d, min(w, d) * c))


def drum(r, w, segs=12, bevel=0.0):
    """A drum along X, centered."""
    return vm.moved(vm.cylinder(r, r, w, segs, bevel), rot(0, 0, 90) @ tr(0, -w / 2, 0))


def bolt(r=0.022, h=0.022):
    """A hex bolt head standing along +Z."""
    return vm.moved(vm.cylinder(r, r * 0.8, h, 6), rot(90, 0, 0))


class Part:
    """Adds painted pieces to one node of the model."""

    def __init__(self, b, name, at=None):
        self.b, self.bone, self.at = b, b.bone(name), at or name

    def __call__(self, bm, color, local=None, role=INK, flat_=True, **kw):
        self.b.add(bm, role, self.bone, at=self.at, local=local, color=flat(color) if isinstance(color, str) else color, flat=flat_, **kw)

    def round(self, bm, color, local=None, **kw):
        self(bm, color, local, flat_=False, **kw)

    def glow(self, bm, local=None, role=HOT):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=False, flat=True)


def build(b):
    torso(b)
    back(b)
    core(b)
    head(b)
    vents(b)
    for s, key in ((-1, "l"), (1, "r")):
        cage(b, s, key)
        pauldron(b, s, key)
        arm(b, s, key)
        forearm(b, s, key)
        leg(b, s, key)


# ---------------------------------------------------------------- torso

MOUTH = (0.0, 0.2, 0.30)    # center of the furnace mouth
R = 0.335                   # its radius


def torso(b):
    p = Part(b, "Body")
    # Engine block behind the furnace, and a slab down each flank.
    p.round(vm.loft([(-0.20, 0.33, 0.17, 3.2, 0, -0.15), (0.0, 0.43, 0.20, 3.8, 0, -0.17), (0.40, 0.47, 0.21, 3.8, 0, -0.17), (0.60, 0.36, 0.16, 3.2, 0, -0.14)],
                    14, cap0=0.0, cap1=0.15), IRON)
    for s in (-1, 1):
        p(k.block(0.15, 0.62, 0.44, 0.035, (0.9, 0.8)), IRON, tr(s * 0.43, 0.20, 0.04) @ rot(0, 0, s * -4))
        # Ribbed side armor under the arm.
        for i in range(3):
            p(k.block(0.05, 0.13, 0.36 - i * 0.04, 0.016), SLATE, tr(s * (0.525 - i * 0.022), 0.26 - i * 0.165, 0.03) @ rot(0, 0, s * -10))

    # Furnace mouth: a deep bowl lit from inside, a thick heat-tinted collar.
    def bowl(edge, rz, cols, rows):
        bm = vm.sphere_patch(R - 0.01, -edge, edge, -edge, edge, cols, rows, rz=rz)
        for f in bm.faces:
            f.normal_flip()
        return bm
    p.round(bowl(90, 0.27, 12, 8), ramp([(0.02, SOOT), (0.14, "6A3014"), (0.27, "C4621C")], 2), tr(*MOUTH) @ rot(0, 180, 0), ao=False)
    p.glow(bowl(44, 0.255, 6, 6), tr(*MOUTH) @ rot(0, 180, 0))
    p.round(vm.band(-0.20, 0.07, R + 0.06, R + 0.06, 2.0, 0.07, 24), BRONZE, tr(*MOUTH) @ rot(90, 0, 0))
    p.round(vm.band(0.05, 0.10, R + 0.035, R + 0.035, 2.0, 0.055, 24), STRAW, tr(*MOUTH) @ rot(90, 0, 0))

    # Four chest plates wrap round it: two broad pecs, two belly plates.
    c = (0.0, 0.2)
    for s in (-1, 1):
        pec = arc(R + 0.075, 84, 12, 7, *c)[::-1] + [(0.05, 0.665), (0.40, 0.66), (0.55, 0.52), (0.56, 0.27)][::1]
        p(k.plate(side(pec, s), 0.12, 0.02), SLATE, tr(0, 0, 0.27) @ rot(0, s * 9, 0))
        belly = arc(R + 0.075, -14, -66, 5, *c)[::-1] + [(0.54, 0.09), (0.50, -0.10), (0.36, -0.25), (0.20, -0.27)][::1]
        p(k.plate(side(belly, s), 0.11, 0.02), PALE if s > 0 else SLATE, tr(0, 0, 0.25) @ rot(0, s * 9, 0))
        for x, y in ((0.49, 0.50), (0.51, 0.33), (0.33, 0.615), (0.47, 0.03), (0.37, -0.18)):
            p(bolt(), STEEL, tr(s * x, y, (0.335 if y > 0.2 else 0.31) - 0.15 * x))
        # A hot seam between pec and belly plate, out to the flank.
        p.glow(k.block(0.13, 0.05, 0.07, 0.01), tr(s * 0.475, 0.18, 0.21) @ rot(0, s * 14, 0))
        # Coolant hoses out of the collar, over the hip, to the back.
        pts = [(s * 0.24, -0.16, 0.27), (s * 0.35, -0.30, 0.26), (s * 0.44, -0.27, 0.06), (s * 0.42, -0.10, -0.18), (s * 0.32, 0.02, -0.34)]
        p.round(vm.tube(smooth(pts, 2), 0.042, 7), SOOT)
        p.round(vm.torus(0.045, 0.016, 10, 4), AMBER, tr(*pts[1]) @ rot(0, 0, s * 75) @ rot(20, 0, 0))

    # Waist: a bellows, then a hip block with a stamped front guard.
    for i, (y, r) in enumerate(((-0.24, 0.30), (-0.32, 0.275), (-0.40, 0.255))):
        p.round(vm.lathe([(r - 0.05, -0.045), (r, -0.015), (r, 0.015), (r - 0.05, 0.045)], 12), SOOT if i % 2 else IRON, tr(0, y, -0.01))
    p(k.block(0.50, 0.17, 0.32, 0.035, (1.08, 1.05)), IRON, tr(0, -0.49, 0))
    guard = [(-0.15, 0.10), (-0.13, -0.10), (0.0, -0.20), (0.13, -0.10), (0.15, 0.10), (0.09, 0.15), (-0.09, 0.15)]
    p(k.plate(guard, 0.07, 0.016), AMBER, tr(0, -0.47, 0.20) @ rot(6, 0, 0))
    for i in range(2):   # stencilled chevrons
        v = [(-0.085, 0.045), (0.0, -0.015), (0.085, 0.045), (0.085, 0.08), (0.0, 0.02), (-0.085, 0.08)]
        p(k.plate(v, 0.012, 0.0), SOOT, tr(0, -0.485 - i * 0.065 + 0.035, 0.238) @ rot(6, 0, 0))
    p(k.block(0.30, 0.20, 0.06, 0.015, (1.2, 1.0)), SLATE, tr(0, -0.50, -0.18) @ rot(-6, 0, 0))

    # Hot shoulders: an arched heat sink that the pauldron plates cover.
    for s in (-1, 1):
        for x, y, z in ((0.545, 0.625, 0.28), (0.665, 0.60, 0.27), (0.785, 0.53, 0.25)):
            p.glow(k.sweep([(s * x, y - 0.13, z), (s * x, y - 0.005, z * 0.62), (s * x, y + 0.02, 0), (s * x, y - 0.005, -z * 0.62), (s * x, y - 0.13, -z)],
                           (1, 0, 0), [(-0.07, -0.02), (0.07, -0.02), (0.07, 0.02), (-0.07, 0.02)]))
        p(k.block(0.36, 0.14, 0.40, 0.03), SOOT, tr(s * 0.62, 0.46, 0) @ rot(0, 0, s * -16))

    # Collar the helm sits down into.
    p.round(vm.lathe([(0.27, 0.0), (0.30, 0.03), (0.27, 0.10), (0.21, 0.10)], 16, True, True), IRON, tr(0, 0.58, 0.02))
    for s in (-1, 1):
        o = [(-0.20, 0.0), (0.17, 0.0), (0.12, 0.15), (-0.12, 0.17), (-0.20, 0.10)]
        p(k.plate(side(o, s), 0.05, 0.012), SLATE, tr(s * 0.285, 0.60, 0.0) @ rot(0, s * 90, 0) @ rot(-10, 0, 0))


def smooth(pts, n):
    """More points along a line, rounded (Catmull-Rom)."""
    v = [Vector(p) for p in pts]
    v = [v[0] * 2 - v[1]] + v + [v[-1] * 2 - v[-2]]
    out = []
    for i in range(1, len(v) - 2):
        for j in range(n):
            t = j / n
            a, b, c, d = v[i - 1:i + 3]
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return out + [tuple(v[-2])]


def back(b):
    p = Part(b, "Body")
    # Spine plates below the vents, a round burst valve, two exhaust pipes.
    for i, (y, w) in enumerate(((0.14, 0.40), (-0.02, 0.34), (-0.18, 0.28))):
        o = [(-w / 2, 0.05), (-w / 2 + 0.05, -0.08), (0, -0.115), (w / 2 - 0.05, -0.08), (w / 2, 0.05), (0, 0.085)]
        p(k.plate(o, 0.06, 0.014), SLATE if i != 1 else PALE, tr(0, y, -0.385 + i * 0.03) @ rot(-7, 0, 0))
    for s in (-1, 1):
        pts = [(s * 0.36, -0.08, -0.32), (s * 0.40, 0.14, -0.40), (s * 0.40, 0.46, -0.41), (s * 0.44, 0.70, -0.46)]
        p.round(vm.tube(smooth(pts, 2), 0.05, 8), ramp([(-0.1, IRON), (0.35, BRONZE), (0.62, VIOLET), (0.7, SOOT)]))
        p.round(vm.lathe([(0.05, 0), (0.068, 0.02), (0.068, 0.07), (0.045, 0.07), (0.04, 0.03)], 10, True, True), SOOT, tr(s * 0.44, 0.69, -0.46) @ rot(-14, 0, s * -8))


# ---------------------------------------------------------------- core and cage

def core(b):
    n = b.bone("Core")
    # The core: a cut stone with a burning band.
    b.add(vm.ellipsoid(0.20, 0.215, 0.20, 10, 6), "part:Core", n, at="Core", ao=False, flat=True)
    # A dark geared gyro ring turns in front of the light, a bright one round it.
    ra = Part(b, "0/6/0")
    ra(k.gear(0.272, 0.232, 10, 0.04, 0.018), BRONZE)
    b.add(vm.torus(0.292, 0.014, 24, 4), "part:0/6/1/0", b.bone("0/6/1"), at="0/6/1", local=rot(0, 0, 90), ao=False)


def cage(b, s, key):
    p = Part(b, "cage_" + key, "Body")
    r = R + 0.012

    def dome(yaw, pitch, d=0.0):
        a, e = math.radians(yaw), math.radians(pitch)
        return (MOUTH[0] + s * (r + d) * math.cos(e) * math.sin(a), MOUTH[1] + (r + d) * math.sin(e), MOUTH[2] + 0.07 + (r + d) * 0.86 * math.cos(e) * math.cos(a))
    # Frame: the meeting edge down the middle, the hinge side round the collar.
    p(beam([dome(5, e) for e in (-80, -52, -26, 0, 26, 52, 80)], (1, 0, 0), 0.03, 0.036), STEEL)
    p(beam([dome(80, e) for e in (-72, -48, -24, 0, 24, 48, 72)], (1, 0, 0), 0.04, 0.04), STEEL)
    # Bars. The right door has one torn loose and bent out.
    for i, e in enumerate((-30, 30)):
        yaws = (5, 24, 43, 62, 80)
        pts = [dome(a, e) for a in yaws]
        if s > 0 and i == 1:
            pts = [dome(80, e), dome(66, e + 2, 0.01), dome(50, e + 6, 0.04), dome(37, e + 14, 0.10)]
        p(beam(pts, (0, 1, 0), 0.036, 0.034), ramp([(0.0, STRAW), (0.2, BRONZE), (0.36, VIOLET)], 0) if s > 0 else ramp([(-0.36, VIOLET), (-0.2, BRONZE), (0.0, STRAW)], 0))
    # Hinge knuckles, and half a latch.
    for e in (-28, 28):
        x, y, z = dome(90, e)
        p.round(vm.cylinder(0.034, 0.034, 0.10, 8), IRON, tr(x + s * 0.012, y - 0.05, z - 0.02))
    if s < 0:
        _, y, z = dome(0, -30)
        p(k.block(0.15, 0.08, 0.05, 0.014), AMBER, tr(0, y, z + 0.012) @ rot(24, 0, 0))
        p(bolt(0.022, 0.03), SOOT, tr(0, y, z + 0.034) @ rot(24, 0, 0))


# ---------------------------------------------------------------- shoulders

def pauldron(b, s, key):
    p = Part(b, "pauldron_" + key, "Body")
    # Three lapped arches from the neck out, the hot shoulder in the gaps.
    for i, (x, y, z, w, tilt) in enumerate(((0.485, 0.70, 0.35, 0.135, -4), (0.655, 0.675, 0.36, 0.125, -12), (0.80, 0.59, 0.34, 0.115, -30))):
        path = [(0, -0.20, z), (0, -0.075, z * 0.90), (0, 0.0, z * 0.58), (0, 0.02, 0), (0, 0.0, -z * 0.58), (0, -0.075, -z * 0.90), (0, -0.20, -z)]
        if s > 0 and i == 1:
            path = path[1:]          # the torn corner
        paint = SLATE if i != 1 else PALE
        if s < 0 and i == 1:
            paint = AMBER
        p(k.sweep(path, (1, 0, 0), k.chamfered(w, 0.06, 0.018)), paint, tr(s * x, y, 0) @ rot(0, 0, s * tilt))
    # Straps that tie the arches together.
    for z in (-0.19, 0.19):
        pts = [(s * 0.43, 0.705, z), (s * 0.56, 0.715, z), (s * 0.68, 0.69, z), (s * 0.79, 0.625, z), (s * 0.85, 0.55, z)]
        p(k.sweep(pts, (0, 0, 1), k.chamfered(0.06, 0.04, 0.01)), IRON)
        p(vm.cylinder(0.024, 0.018, 0.02, 6), STEEL, tr(s * 0.655, 0.712, z) @ rot(0, 0, s * -14))
    # Outer guard: hangs over the arm. Left keeps its stripes, right is patched.
    o = [(-0.27, 0.10), (0.27, 0.10), (0.30, -0.04), (0.17, -0.20), (-0.17, -0.20), (-0.30, -0.04)]
    if s > 0:
        o = [(-0.27, 0.10), (0.27, 0.10), (0.30, -0.04), (0.23, -0.12), (0.13, -0.09), (0.07, -0.19), (-0.17, -0.20), (-0.30, -0.04)]
    m = tr(s * 0.885, 0.465, 0) @ rot(0, 0, s * 8) @ rot(0, s * 90, 0)
    p(k.plate(o, 0.06, 0.016), AMBER if s < 0 else SLATE, m)
    if s < 0:
        for x in (-0.17, -0.02, 0.13):
            p(k.plate([(x - 0.065, -0.155), (x - 0.005, -0.155), (x + 0.085, 0.075), (x + 0.025, 0.075)], 0.012, 0.0), SOOT, m @ tr(0, 0, 0.032))
    else:
        p(k.plate([(-0.20, 0.05), (-0.18, -0.12), (-0.01, -0.13), (0.02, 0.04)], 0.03, 0.006), PALE, m @ tr(0, 0, 0.04) @ rot(0, 0, 6))
        for x, y in ((-0.165, 0.02), (-0.155, -0.095), (-0.03, -0.10), (-0.01, 0.015)):
            p(bolt(0.017, 0.018), IRON, m @ tr(x, y, 0.055))


# ---------------------------------------------------------------- head

def head(b):
    p = Part(b, "Head")
    # Great helm: a dark skull under a faceted shell, its face split by the slit.
    p.round(vm.loft([(-0.09, 0.15, 0.15, 3.2), (0.10, 0.18, 0.18, 3.6), (0.24, 0.16, 0.165, 3.2)], 12, cap0=0.0, cap1=0.3), SOOT)
    for s in (-1, 1):
        # Cheek plates: raked back from the slit, notched at the jaw.
        cheek = [(0.0, -0.10), (0.10, -0.16), (0.19, -0.10), (0.215, 0.06), (0.20, 0.205), (0.0, 0.205)]
        p(k.plate(side(cheek, s), 0.06, 0.014), SLATE, tr(s * 0.045, 0.02, 0.215) @ rot(0, s * 33, 0))
        temple = [(-0.17, -0.06), (0.10, -0.09), (0.12, 0.17), (-0.17, 0.19)]
        p(k.plate(side(temple, s), 0.055, 0.014), PALE if s < 0 else SLATE, tr(s * 0.20, 0.03, -0.02) @ rot(0, s * 90, 0))
        for i in range(3):   # breathing slots
            p(k.bar(0.018, 0.085 - i * 0.014, 0.02), SOOT, tr(s * (0.105 + i * 0.036), 0.055 + i * 0.006, 0.224 - i * 0.0234) @ rot(0, s * 33, 0))
        # Horns: finned heat stacks, tips still burning.
        a, e = Vector((s * 0.165, 0.25, -0.05)), Vector((s * 0.235, 0.56, -0.16))
        p.round(vm.tube([a, a.lerp(e, 0.5) + Vector((s * 0.018, 0, 0)), e], 0.03, 7, [0.042, 0.032, 0.022]), ramp([(0.25, IRON), (0.4, BRONZE), (0.55, STRAW)]))
        for t, r in ((0.22, 0.068), (0.42, 0.060), (0.62, 0.050)):
            p.round(vm.cylinder(r, r, 0.024, 8), IRON, tr(*(a.lerp(e, t) + Vector((s * 0.03 * t * (1 - t) * 2, 0, 0)))) @ rot(-20, 0, s * -13))
        p.glow(vm.ellipsoid(0.03, 0.045, 0.03, 8, 5), tr(*(e + Vector((s * 0.004, 0.02, -0.006)))) @ rot(-20, 0, s * -13), "part:Eye")
    # Brow: two heavy peaks that meet low over the slit and sweep up and
    # back, a roof plate behind them, and a crest running over the crown.
    p(k.plate([(-0.16, 0.10), (0.16, 0.10), (0.21, -0.02), (0.19, -0.22), (-0.19, -0.22), (-0.21, -0.02)], 0.055, 0.016), SLATE,
      tr(0, 0.255, 0.05) @ rot(90, 0, 0))
    for s in (-1, 1):
        peak = [(0.0, 0.225, 0.315), (0.13, 0.27, 0.245), (0.245, 0.325, 0.08), (0.255, 0.335, -0.06), (0.17, 0.285, -0.02), (0.02, 0.285, 0.20)]
        low = [(x * 0.94, y - 0.06, z - 0.02) for x, y, z in peak]
        p(k.shard([(s * x, y, z) for x, y, z in peak + low], 0.012), PALE)
    crest = [(0.24, -0.02), (0.22, 0.045), (0.04, 0.12), (-0.17, 0.10), (-0.20, -0.03)]
    p(k.plate(crest, 0.07, 0.018), AMBER, tr(0, 0.27, 0) @ rot(0, -90, 0))
    # The visor slit, in a dark frame.
    p(k.block(0.115, 0.33, 0.05, 0.012), SOOT, tr(0, 0.055, 0.205))
    p.glow(k.block(0.055, 0.26, 0.04, 0.012), tr(0, 0.065, 0.228), "part:Eye")
    # Chin guard.
    p(k.plate([(-0.075, 0.045), (-0.06, -0.05), (0.0, -0.075), (0.06, -0.05), (0.075, 0.045)], 0.06, 0.012), STEEL, tr(0, -0.115, 0.215) @ rot(8, 0, 0))


# ---------------------------------------------------------------- vents

def vents(b):
    vp = "0/14"
    p = Part(b, vp)
    p(k.block(0.80, 0.17, 0.15, 0.03), IRON, tr(0, -0.02, 0.0))
    for s in (-1, 1):
        p(bolt(0.03, 0.03), STEEL, tr(s * 0.34, -0.02, -0.08) @ rot(0, 180, 0))
    for i in range(3):
        x, tall = (i - 1) * 0.255, 0.56 if i == 1 else 0.45
        m = tr(x, 0.02, -0.075) @ rot(-18, 0, (1 - i) * 5)
        heat = ramp([(0.0, IRON), (tall * 0.35, BRONZE), (tall * 0.7, STRAW), (tall, VIOLET)])
        # A hot slab between two cheeks, crossed by cooling fins.
        p.glow(k.block(0.07, tall - 0.04, 0.17, 0.012), m @ tr(0, tall / 2, 0))
        for s in (-1, 1):
            o = [(-0.12, -0.02), (0.10, -0.02), (0.11, tall * 0.5), (0.06, tall), (-0.05, tall + 0.03), (-0.13, tall * 0.7)]
            pl = k.plate(o, 0.035, 0.009)
            cut(pl, [tall * f for f in (0.35, 0.7)])
            p(pl, heat, m @ tr(s * 0.062, 0, 0) @ rot(0, -90, 0))
        for j in range(4 if i == 1 else 3):
            y = 0.10 + j * 0.115
            p(k.bar(0.125, 0.026, 0.225), SOOT, m @ tr(0, y, -0.005) @ rot(14, 0, 0))


def cut(bm, ys):
    """Adds level cuts, so a color ramp has corners to land on."""
    import bmesh
    for y in ys:
        bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), plane_co=(0, y, 0), plane_no=(0, 1, 0))


# ---------------------------------------------------------------- arms

def arm(b, s, key):
    p = Part(b, "arm_" + key)
    p.round(vm.ellipsoid(0.15, 0.15, 0.15, 10, 6), IRON, tr(s * 0.01, -0.02, 0))
    p.round(drum(0.10, 0.10, 12), STEEL, tr(s * 0.13, -0.03, 0))
    # A square beam, a piston front and back, a guard plate outside.
    p(k.block(0.16, 0.42, 0.17, 0.03, (0.95, 0.95)), IRON, tr(s * 0.045, -0.29, 0) @ rot(0, 0, s * 6))
    for z in (-0.115, 0.115):
        p.round(vm.tube([(s * 0.03, -0.10, z), (s * 0.05, -0.32, z)], 0.042, 8), SOOT)
        p.round(vm.tube([(s * 0.05, -0.30, z), (s * 0.06, -0.50, z)], 0.024, 6), PALE)
    o = [(-0.115, 0.12), (0.115, 0.12), (0.125, -0.10), (0.05, -0.19), (-0.05, -0.19), (-0.125, -0.10)]
    p(k.plate(o, 0.05, 0.014), SLATE, tr(s * 0.155, -0.28, 0) @ rot(0, 0, s * 6) @ rot(0, s * 90, 0))


def forearm(b, s, key):
    p = Part(b, "fore_" + key)
    # Elbow: a drum hinge with a hot disc in the hub.
    p.round(drum(0.105, 0.19, 12), STEEL, tr(s * 0.005, 0, 0))
    p.glow(drum(0.062, 0.225, 8), tr(s * 0.005, 0, 0))
    p.round(vm.cylinder(0.085, 0.085, 0.14, 10), IRON, tr(s * 0.01, -0.17, 0.015))
    # Gauntlet: a square bell that opens toward the fist, split down the
    # outside over a hot conduit.
    p(vm.loft([(-0.11, 0.105, 0.115, 6.0, 0, 0.02), (-0.15, 0.125, 0.135, 6.0, 0, 0.03), (-0.34, 0.155, 0.165, 6.0, 0, 0.045), (-0.40, 0.165, 0.175, 6.0, 0, 0.05), (-0.43, 0.145, 0.155, 6.0, 0, 0.05)],
              12, cap0=0.0, cap1=0.0), SLATE, tr(s * 0.02, 0, 0))
    p(k.plate([(-0.055, 0.0), (0.055, 0.0), (0.075, -0.25), (-0.075, -0.25)], 0.05, 0.012), SOOT, tr(s * 0.158, -0.14, 0.035) @ rot(0, 0, s * 8) @ rot(0, s * 90, 0))
    for i in range(3):
        p.glow(k.block(0.03, 0.045, 0.085 + i * 0.012, 0.008), tr(s * (0.183 + i * 0.011), -0.185 - i * 0.073, 0.037) @ rot(0, 0, s * 8))
    # Bracer over the front, with two rivets.
    p(k.plate([(-0.09, 0.02), (0.09, 0.02), (0.13, -0.20), (0.0, -0.265), (-0.13, -0.20)], 0.05, 0.014), PALE if s > 0 else AMBER, tr(s * 0.02, -0.14, 0.185) @ rot(-7, 0, 0))
    for x in (-0.065, 0.065):
        p(bolt(0.02, 0.02), STEEL, tr(s * 0.02 + x, -0.17, 0.215))
    # The hot knuckle band between cuff and fist.
    p.glow(vm.cylinder(0.175, 0.175, 0.055, 16, 0.0, 6.0), tr(s * 0.02, -0.482, 0.055))
    # Fist: forge-hammer steel, four blunt fingers curled under, a thumb.
    p(k.block(0.36, 0.22, 0.33, 0.045), IRON, tr(s * 0.02, -0.575, 0.05))
    for i in range(4):
        x = s * 0.02 + (i - 1.5) * 0.09
        p(k.block(0.082, 0.13, 0.10, 0.02), ramp([(-0.065, STRAW), (-0.02, BRONZE), (0.05, STEEL)]), tr(x, -0.555, 0.225) @ rot(-8, 0, 0))
        p(k.block(0.082, 0.085, 0.17, 0.02), ramp([(-0.04, STRAW), (0.04, BRONZE)]), tr(x, -0.675, 0.145))
    p(k.block(0.085, 0.10, 0.20, 0.022), STEEL, tr(s * -0.185, -0.60, 0.13) @ rot(0, s * 12, 0) @ rot(12, 0, 0))


# ---------------------------------------------------------------- legs

def leg(b, s, key):
    t, n, f = Part(b, "leg_" + key), Part(b, "knee_" + key), Part(b, "foot_" + key)
    # Hip ball, a stub of thigh and a cuisse over the front and side.
    t.round(vm.ellipsoid(0.13, 0.12, 0.13, 10, 6), SOOT, tr(0, 0.0, 0))
    t.round(vm.loft([(0.02, 0.10, 0.11, 3.0), (-0.20, 0.09, 0.10, 3.0)], 8, cap0=0.0, cap1=0.0), IRON)
    t(k.plate([(-0.12, 0.10), (0.12, 0.10), (0.145, -0.06), (0.08, -0.16), (-0.08, -0.16), (-0.145, -0.06)], 0.06, 0.016), SLATE, tr(s * 0.01, -0.03, 0.135) @ rot(8, 0, 0))
    t(k.plate([(-0.13, 0.09), (0.13, 0.09), (0.13, -0.09), (0.0, -0.15), (-0.13, -0.09)], 0.05, 0.014), PALE if s > 0 else SLATE, tr(s * 0.14, -0.03, 0.0) @ rot(0, 0, s * 6) @ rot(0, s * 90, 0))
    # Knee drum and cop, a greave that widens like a boiler foot.
    n.round(drum(0.085, 0.24, 10), STEEL)
    n(k.shard(k.slate([(-0.085, 0.07), (0.085, 0.07), (0.105, -0.02), (0.0, -0.10), (-0.105, -0.02)], 0.17, 0.09), 0.01), AMBER, tr(0, 0.01, 0))
    n(vm.loft([(-0.04, 0.10, 0.10, 5.0), (-0.09, 0.125, 0.13, 5.0, 0, 0.0), (-0.20, 0.15, 0.16, 5.0, 0, 0.0), (-0.235, 0.135, 0.145, 5.0, 0, 0.0)], 14, cap0=0.0, cap1=0.0), SLATE)
    for sx in (-1, 1):
        n(k.bar(0.022, 0.10, 0.02), SOOT, tr(sx * 0.055, -0.155, 0.155) @ rot(-8, 0, 0))
    # Foot: an ankle, a broad iron pad, three square toes and a heel spur.
    f.round(vm.cylinder(0.10, 0.12, 0.06, 10), SOOT, tr(0, -0.05, -0.01))
    f(k.block(0.31, 0.09, 0.30, 0.022, (0.86, 0.85)), IRON, tr(0, -0.10, 0.0))
    for i in range(3):
        f(k.block(0.094, 0.095, 0.17, 0.022, (0.9, 0.72)), STEEL if i != 1 else SLATE, tr((i - 1) * 0.107, -0.10, 0.215) @ rot(0, (i - 1) * 7, 0))
    f(k.block(0.15, 0.10, 0.09, 0.02, (0.9, 0.7)), STEEL, tr(0, -0.095, -0.175))
