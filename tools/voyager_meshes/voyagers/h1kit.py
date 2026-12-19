"""Shared pieces for the Halcyon 1 batch (Albedo, Bulkhead, Cadence, Cordon,
Coupler, Equinox, Hawser, Hush, Lagrange, Lodestar): humanoid legs, arms,
hands and surface helpers sized from ChampionModel.humanoid() numbers.

Kept out of vm.py so the batch branches merge without touching the kit.
"""

import vm
from vm import Vector, rot, tr


def soft_point(rx, rz, n, x, y, lift=0.0, cx=0.0, cz=0.0):
    """A point on the front of a soft-square section (rx, rz, n) at (x, y),
    with its outward normal."""
    xx = x - cx
    z = rz * max(0.0, 1.0 - abs(xx / rx) ** n) ** (1.0 / n)
    nrm = Vector((xx / (rx * rx), 0.0, z / (rz * rz))).normalized()
    return Vector((x, y, z + cz)) + nrm * lift, nrm


def face_to(n):
    """Rotation turning local +Z onto normal `n` (for studs and plates)."""
    return vm.Matrix(n.to_track_quat('Z', 'Y').to_matrix().to_4x4())


def hand_y(b, arm, hand):
    return (b.mat(arm).inverted() @ b.mat(hand).translation).y


def glove(b, arm, hand, side, fore, role, r=0.055, thumb=True, ao=True):
    """A closed fist / mitten at the hand node, in the arm's space."""
    hy = hand_y(b, arm, hand)
    mitt = [(hy + 0.06, r * 0.92, r, 2.2), (hy + 0.02, r * 1.0, r * 1.12, 2.6),
            (hy - 0.05, r * 0.92, r * 1.16, 2.8, 0.0, r * 0.18), (hy - 0.1, r * 0.72, r * 0.98, 2.8, 0.0, r * 0.22)]
    b.add(vm.loft(mitt, 14, cap0=None, cap1=0.5), role, fore, at=arm, ao=ao)
    if thumb:
        t = vm.loft([(0.0, r * 0.36, r * 0.36, 2.0), (-r * 1.05, r * 0.32, r * 0.32, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(t, role, fore, at=arm, local=tr(-r * 0.78 * side, hy, r * 0.62) @ rot(z=-28 * side, x=-20), ao=ao)
    # Knuckle ridge.
    b.add(vm.rbox(r * 1.7, r * 0.42, r * 0.5, 0.4), role, fore, at=arm, local=tr(0, hy - 0.045, r * 0.85), ao=ao)
    return hy


def leg(b, name, h, w, role, boot_role, sole_role="rgb:1E2028", knee_role=None, d=None, boot_h=0.2,
        toe=0.06, knee_pad=True, cuff_role=None, segs=18, n=2.4):
    """A leg hanging from `name` (hip pivot, foot at -h): thigh and shin
    loft, a knee pad, a boot with a toe and a sole. Returns (thigh, shin)."""
    d = d if d is not None else w
    ky, ay = -h * 0.5, -h * 0.9
    thigh, shin = b.leg(name, ky, ay)
    knee = vm.split(thigh, shin, ky, 0.14)
    r = w * 0.5
    rd = d * 0.5
    rings = [(0.06, r * 1.02, rd * 1.05, n), (-0.05, r * 1.06, rd * 1.1, n), (-h * 0.3, r * 0.96, rd * 1.0, n),
             (ky, r * 0.82, rd * 0.9, n), (-h * 0.66, r * 0.86, rd * 0.94, n), (-h + boot_h, r * 0.76, rd * 0.82, n)]
    b.add(vm.loft(rings, segs, cap0=0.6, cap1=None), role, knee, at=name)
    if knee_pad:
        kr = knee_role or boot_role
        b.add(vm.ellipsoid(r * 0.78, r * 0.95, rd * 0.5, 14, 8), kr, shin, at=name, local=tr(0, ky - 0.01, rd * 0.78))
    # Boot: shaft, toe box, sole.
    bot = -h
    boot = [(bot + 0.012, r * 0.95, rd * 1.25 + toe * 0.5, 3.2, 0.0, toe * 0.55),
            (bot + 0.05, r * 1.0, rd * 1.28 + toe * 0.5, 3.2, 0.0, toe * 0.55),
            (bot + 0.1, r * 0.92, rd * 1.0 + toe * 0.2, 2.8, 0.0, toe * 0.2),
            (bot + boot_h * 0.8, r * 0.86, rd * 0.92, 2.4), (bot + boot_h + 0.02, r * 0.9, rd * 0.96, 2.4)]
    b.add(vm.loft(boot, segs + 2, cap0=0.0, cap1=None), boot_role, shin, at=name)
    b.add(vm.loft([(bot - 0.004, r * 1.0, rd * 1.32 + toe * 0.5, 4.0, 0.0, toe * 0.55),
                   (bot + 0.022, r * 1.04, rd * 1.36 + toe * 0.5, 4.0, 0.0, toe * 0.55)], segs + 2, cap0=0.0, cap1=0.0),
          sole_role, shin, at=name)
    if cuff_role:
        b.add(vm.band(bot + boot_h - 0.01, bot + boot_h + 0.03, r * 0.95, rd * 1.0, 2.4, 0.015), cuff_role, shin, at=name)
    return thigh, shin


def sleeve(b, arm, arm_len, w, role, elbow_frac=0.48, segs=16, n=2.2, cap=0.8, wrist=0.8, rigid=False, end=None):
    """A sleeve down arm `arm` (shoulder at the node, hand at -arm_len).
    Returns (upper, fore, elbow rule). `rigid` keeps the arm straight (one
    plain bone, no sculpted elbow): use it for an arm that holds kept parts,
    which never ride the elbow bend. `end` stops the sleeve that far down
    the arm with a flat cap (a forearm that runs into a shield's back)."""
    ey = -arm_len * elbow_frac
    if rigid:
        bone = b.bone(arm)
        upper, fore, elbow = bone, bone, bone
    else:
        upper, fore = b.arm(arm, ey)
        elbow = vm.split(upper, fore, ey, 0.14)
    r = w * 0.5
    rings = [(0.05, r * 0.95, r * 0.95, n), (0.0, r * 1.08, r * 1.05, n), (-arm_len * 0.25, r * 1.0, r * 0.98, n),
             (ey, r * 0.9, r * 0.9, n), (-arm_len * 0.75, r * 0.86, r * 0.86, n), (-arm_len * 0.9, r * wrist, r * wrist, n)]
    cap1 = None
    if end is not None:
        rings = [g for g in rings if g[0] > -end + 0.02] + [(-end, r * 0.86, r * 0.86, n)]
        cap1 = 0.2
    b.add(vm.loft(rings, segs, cap0=cap, cap1=cap1), role, elbow, at=arm)
    return upper, fore, elbow


def arm_reach(b, arm, node, z):
    """How far down arm `arm` (rest pose) its axis crosses the plane `z` of
    node `node`'s space: where a forearm meets a shield's back."""
    a = b.mat(arm)
    s = b.mat(node).inverted()
    z0 = (s @ (a @ Vector((0.0, 0.0, 0.0)))).z
    z1 = (s @ (a @ Vector((0.0, -1.0, 0.0)))).z
    return (z - z0) / (z1 - z0)
