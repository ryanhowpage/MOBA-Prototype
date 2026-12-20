"""Relay Leviathan: a vast void manta drifting over its arena. A broad,
flattened body with a ridge of armored scutes down the spine and gill
grooves along the flanks; two great swept wings that thin to curled tips,
with a hard leading edge, a trailing spike and rows of bioluminescent
spots; a wide head with a glowing maw, two lit eyes under heavy brows and
a pair of curling cephalic lobes; and a long tail of armored segments
ending in a forked fluke.

Pivots: Body (glides, twists, rolls), wing_l / wing_r (beat, sweep),
Head (rears back), Eye, tail0..tail6 (coil and whip). The Core (its
enraged glow swaps that part's material) keeps drawing.
"""

import math

from vm import cylinder, deform, ellipsoid, loft, moved, rbox, rot, slab, tr, tube

TAIL = ["tail%d" % i for i in range(7)]


def _along_z(bm):
    """A loft built along +Y, turned to run along +Z (rz becomes height, a
    positive cz goes down)."""
    return moved(bm, rot(90, 0, 0))


def _wing(s):
    """A swept manta wing in its pivot's space, reaching out along s*X:
    thick at the root, thinning to a curled-down tip."""
    rings = [
        (0.0, 0.2, 0.95, 2.3, 0.0, 0.0),
        (0.5, 0.16, 0.88, 2.3, 0.0, -0.1),
        (1.0, 0.12, 0.72, 2.3, 0.0, -0.26),
        (1.5, 0.085, 0.54, 2.2, 0.0, -0.46),
        (1.95, 0.055, 0.36, 2.1, 0.0, -0.66),
        (2.3, 0.035, 0.19, 2.0, 0.0, -0.86),
        (2.5, 0.02, 0.07, 2.0, 0.0, -1.0),
    ]
    bm = loft(rings, segs=20, cap0=0.0, cap1=0.3)
    # Y -> s*X (rz stays the chord along Z, rx becomes the thickness).
    bm = moved(bm, rot(0, 0, -90 * s))
    return deform(bm, _droop)


def _droop(co):
    """Wingtips curl down a little."""
    co.y -= 0.22 * (abs(co.x) / 2.5) ** 2.2
    return co


def _wing_y(x):
    return -0.22 * (abs(x) / 2.5) ** 2.2


def _wing_lead(x):
    """Leading edge z (front of the chord) at distance x out along the wing."""
    pts = [(0.0, 0.95), (0.5, 0.78), (1.0, 0.46), (1.5, 0.08), (1.95, -0.3), (2.3, -0.67), (2.5, -0.93)]
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        if x <= x1:
            t = (x - x0) / (x1 - x0)
            return z0 + (z1 - z0) * t
    return pts[-1][1]


def build(b):
    body = b.bone("Body")

    # -- Body: a broad flattened manta torso, belly a shade darker.
    b.add(_along_z(loft([
        (-1.5, 0.3, 0.24, 2.2),
        (-1.05, 0.6, 0.34, 2.4),
        (-0.45, 0.9, 0.43, 2.5),
        (0.25, 0.96, 0.44, 2.5),
        (0.85, 0.78, 0.36, 2.4),
        (1.25, 0.52, 0.26, 2.2),
    ], segs=24, cap0=0.4, cap1=0.3)), "paint", body, at="Body")
    b.add(_along_z(loft([
        (-1.3, 0.36, 0.12, 2.4, 0.0, 0.16),
        (-0.4, 0.8, 0.16, 2.6, 0.0, 0.26),
        (0.3, 0.86, 0.16, 2.6, 0.0, 0.26),
        (1.05, 0.6, 0.12, 2.4, 0.0, 0.18),
    ], segs=20, cap0=0.3, cap1=0.3)), "trim", body, at="Body")
    # Spine: a ridge of overlapping armored scutes, tallest over the shoulders.
    # (They start behind the Core, the lit dome on the shoulders.)
    for i in range(6):
        z = 0.1 - i * 0.27
        h = 0.2 - i * 0.02
        w = 0.24 - i * 0.015
        sc = slab([(-0.18, 0.0), (0.16, 0.0), (0.2, h * 0.6), (-0.02, h), (-0.2, h * 0.5)], w, bevel=0.02, segs=1)
        y = 0.4 - max(0.0, -z - 0.3) * 0.2
        b.add(sc, "trim", body, at="Body", local=tr(0, y, z) @ rot(0, -90, 0))
    # Gill grooves along the flanks, behind the head.
    for s in (-1, 1):
        for k in range(4):
            z = 0.75 - k * 0.17
            b.add(tube([(s * 0.66, 0.16, z + 0.05), (s * 0.78, 0.02, z), (s * 0.74, -0.12, z - 0.05)], 0.022, segs=5),
                  "trim", body, at="Body")

    # -- Wings: the swept blade, a hard leading-edge ridge, a trailing
    # spike and rows of glowing spots on top.
    for key, s, wpath in (("wing_l", -1, "0/2"), ("wing_r", 1, "0/3")):
        wing = b.bone(key)
        b.add(_wing(s), "paint", wing, at=key)
        lead = []
        radii = []
        for k in range(9):
            x = 0.15 + k * 0.29
            lead.append((s * x, _wing_y(x) + 0.02, _wing_lead(x) - 0.03))
            radii.append(0.06 * (1.0 - k / 9.0) + 0.012)
        b.add(tube(lead, 0.05, segs=6, radii=radii), "trim", wing, at=key)
        # Trailing spike off the wingtip, swept back.
        tip = (s * 2.45, _wing_y(2.45), -1.0)
        spike = tube([tip, (s * 2.62, tip[1] - 0.04, -1.32), (s * 2.7, tip[1] - 0.08, -1.62)], 0.06, segs=6,
                     radii=[0.07, 0.04, 0.008])
        b.add(spike, "trim", wing, at=key)
        # Two finger ribs fanning back from the root (raised lines on top).
        for k, (x1, z1) in enumerate(((1.6, -0.45), (2.1, -0.75))):
            pts = []
            for t in (0.0, 0.33, 0.66, 1.0):
                x = 0.35 + (x1 - 0.35) * t
                pts.append((s * x, _wing_y(x) + 0.13 * (1 - x / 2.6) + 0.02, 0.1 - k * 0.25 + (z1 - 0.1 + k * 0.25) * t))
            b.add(tube(pts, 0.03, segs=5, radii=[0.04, 0.03, 0.022, 0.01]), "trim", wing, at=key)
        # Glow spots: four groups (each its own glow part) of a large and a
        # small spot following the old spots outward.
        for i in range(4):
            x = 0.5 + i * 0.45
            z = -0.1 - i * 0.12
            top = _wing_y(x) + 0.15 * (1 - x / 2.6) + 0.02
            role = "part:%s/%d" % (wpath, 2 + i)
            b.add(ellipsoid(0.075, 0.03, 0.06, segs=10, rings=6), role, wing, at=key, local=tr(s * x, top, z))
            b.add(ellipsoid(0.04, 0.02, 0.035, segs=8, rings=5), role, wing, at=key,
                  local=tr(s * (x + 0.18), top - 0.02, z - 0.2))

    # -- Head: a broad flat head, a glowing maw under a lip, two eyes under
    # heavy brows, and curling cephalic lobes.
    head = b.bone("head")
    b.add(_along_z(loft([
        (-0.4, 0.58, 0.26, 2.4),
        (-0.05, 0.72, 0.3, 2.5),
        (0.3, 0.68, 0.26, 2.5, 0.0, 0.02),
        (0.52, 0.5, 0.17, 2.4, 0.0, 0.05),
    ], segs=22, cap0=0.2, cap1=0.35)), "paint", head, at="head")
    # Lower jaw plate and the maw slit glowing between them.
    b.add(_along_z(loft([
        (-0.2, 0.55, 0.1, 2.4, 0.0, 0.16),
        (0.25, 0.6, 0.1, 2.4, 0.0, 0.16),
        (0.5, 0.44, 0.07, 2.2, 0.0, 0.14),
    ], segs=18, cap0=0.3, cap1=0.3)), "trim", head, at="head")
    maw = slab([(-0.42, -0.03), (0.42, -0.03), (0.36, 0.03), (-0.36, 0.03)], 0.1, bevel=0.01, segs=1)
    maw = deform(maw, _maw_curve)
    b.add(maw, "part:0/4/1", head, at="head", local=tr(0, -0.1, 0.48))
    for s in (-1, 1):
        # Brow ridge over each eye.
        b.add(tube([(s * 0.2, 0.2, 0.3), (s * 0.4, 0.25, 0.36), (s * 0.58, 0.18, 0.3)], 0.05, segs=6,
                   radii=[0.03, 0.06, 0.025]), "trim", head, at="head")
        # Cephalic lobe: a flattened horn curling forward and in.
        pts = [(s * 0.5, 0.0, 0.3), (s * 0.66, -0.02, 0.6), (s * 0.64, -0.06, 0.9), (s * 0.5, -0.1, 1.08)]
        b.add(tube(pts, 0.08, segs=7, radii=[0.1, 0.08, 0.05, 0.012]), "trim", head, at="head")
    eye = b.bone("Eye")
    for k, s in enumerate((-1, 1)):
        b.add(ellipsoid(0.1, 0.075, 0.07, segs=12, rings=8), "part:0/4/2/%d" % k, eye, at="Eye",
              local=tr(s * 0.4, 0.0, 0.0) @ rot(0, s * 20, 0))

    # -- Tail: armored segments, each with a scute and a glowing spot, then
    # a forked fluke.
    for i, key in enumerate(TAIL):
        seg = b.bone(key)
        r = 0.38 * (1.0 - i * 0.12)
        b.add(_along_z(loft([
            (0.15 * r, r * 0.8, r * 0.58, 2.3),
            (-0.6 * r, r * 1.0, r * 0.7, 2.4),
            (-1.5 * r, r * 0.82, r * 0.58, 2.3),
        ], segs=16, cap0=0.4, cap1=0.4)), "paint", seg, at=key)
        b.add(_along_z(loft([
            (-0.1 * r, r * 0.6, r * 0.18, 2.4, 0.0, -r * 0.6),
            (-1.1 * r, r * 0.45, r * 0.14, 2.4, 0.0, -r * 0.62),
        ], segs=12, cap0=0.4, cap1=0.6)), "trim", seg, at=key)
        b.add(ellipsoid(r * 0.22, r * 0.12, r * 0.3, segs=10, rings=6), "part:%s/1" % b.path(key), seg, at=key,
              local=tr(0, r * 0.74, -r * 0.6))
    last = TAIL[-1]
    fluke = slab([(0.0, 0.1), (0.5, 0.0), (0.62, -0.5), (0.42, -0.35), (0.12, -0.58), (0.0, -0.62),
                  (-0.12, -0.58), (-0.42, -0.35), (-0.62, -0.5), (-0.5, 0.0)], 0.05, bevel=0.015, segs=1)
    # Outline is X across and -Y back; lay it flat (Y -> Z).
    b.add(fluke, "trim", b.bone(last), at=last, local=tr(0, 0, -0.18) @ rot(90, 0, 0))

    b.keep_part("Core")
    _ = (cylinder, rbox, math)


def _maw_curve(co):
    """Curves the maw slit back at the corners, following the head's front."""
    co.z -= 0.25 * (co.x / 0.45) ** 2
    co.y -= 0.03 * (co.x / 0.45) ** 2
    return co
