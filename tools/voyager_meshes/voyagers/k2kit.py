"""Shared pieces for the Kestrel 2 batch (Klaxon, Magnetar, Monolith,
Payload, Perihelion, Regolith, Rivet, Shear, Spall, Tachyon, Torque).

Helpers for bodies built by ChampionModel.humanoid(): points on a lofted
surface, legs with knees and boots, arms with elbows and hands, rivets and
panel seams. All in the joint's local space, like the rest of vm.
"""

import math

import vm
from vm import Matrix, Vector, rot, tr


# ---------------------------------------------------------------- surfaces

def section(rings, y):
    """(rx, rz, n, cx, cz) of a loft at height y (rings as vm.loft takes)."""
    full = [tuple(list(r) + [0.0] * (6 - len(r))) for r in rings]
    if full[0][0] > full[-1][0]:
        full = list(reversed(full))
    if y <= full[0][0]:
        return full[0][1:]
    for a, b in zip(full, full[1:]):
        if a[0] <= y <= b[0]:
            t = (y - a[0]) / max(b[0] - a[0], 1e-6)
            return tuple(vm.lerp(a[i], b[i], t) for i in range(1, 6))
    return full[-1][1:]


def surf(rings, x, y, lift=0.006, back=False):
    """A point on the front (or back) of a loft at (x, y), and its normal."""
    rx, rz, n, cx, cz = section(rings, y)
    dx = x - cx
    k = max(0.0, 1.0 - min(abs(dx / rx), 0.999) ** n) ** (1.0 / n)
    z = rz * k
    nrm = Vector((dx / (rx * rx), 0.0, z / (rz * rz))).normalized()
    if back:
        z = -z
        nrm.z = -nrm.z
    p = Vector((x, y, cz + z))
    return p + nrm * lift, nrm


def side_surf(rings, y, z, side=1.0, lift=0.006):
    """A point on the left (side 1) or right (-1) flank of a loft at (y, z)."""
    rx, rz, n, cx, cz = section(rings, y)
    dz = z - cz
    k = max(0.0, 1.0 - min(abs(dz / rz), 0.999) ** n) ** (1.0 / n)
    x = rx * k
    nrm = Vector((x / (rx * rx), 0.0, dz / (rz * rz))).normalized()
    nrm.x *= side
    return Vector((cx + x * side, y, z)) + nrm * lift, nrm


def facing(p, n):
    """A placement at p with local +Z along n (badges, buttons, rivets)."""
    return tr(*p) @ Matrix(n.to_track_quat('Z', 'Y').to_matrix().to_4x4())


def curve(rings, x0, x1, y0, y1, steps=10, lift=0.008, back=False):
    """Points and normals along a line on a loft's surface (straps, seams)."""
    pts, nrm = [], []
    for k in range(steps + 1):
        t = k / steps
        p, n = surf(rings, vm.lerp(x0, x1, t), vm.lerp(y0, y1, t), lift, back)
        pts.append(p)
        nrm.append(n)
    return pts, nrm


def seam_ring(rings, y, segs=28, thick=0.008, height=0.012):
    """A thin raised panel seam round a loft at height y."""
    rx, rz, n, cx, cz = section(rings, y)
    return vm.band(y - height * 0.5, y + height * 0.5, rx + thick * 0.6, rz + thick * 0.6, n, thick, segs, cx, cz)


def rivet(r=0.016):
    return vm.ellipsoid(r, r, r * 0.6, 8, 6)


def rivets_on(b, role, weights, at, rings, xs, y, lift=0.004, r=0.016, back=False):
    for x in xs:
        p, n = surf(rings, x, y, lift, back)
        b.add(rivet(r), role, weights, at=at, local=facing(p, n))


def hazard(b, role_a, role_b, weights, at, w, h, depth, count, place, angle=40.0):
    """A hazard-striped plate: a role_a backing with diagonal role_b bars."""
    b.add(vm.rbox(w, h, depth, 0.3), role_a, weights, at=at, local=place)
    step = w / count
    for i in range(count):
        x = -w * 0.5 + step * (i + 0.5)
        bar = vm.rbox(step * 0.45, h * 1.25, depth * 0.5, 0.2)
        # Clip by squashing: bars stay inside the plate height.
        bar = vm.deform(bar, lambda co: Vector((co.x, max(min(co.y, h * 0.5), -h * 0.5), co.z)))
        b.add(bar, role_b, weights, at=at, local=place @ tr(x, 0, depth * 0.45) @ rot(z=angle))


# ---------------------------------------------------------------- limbs

# Ankle joint height over the floor (m), see leg().
ANKLE_GAP = 0.06


def leg(b, name, h, w, pants="hull+ink", boot="trim+ink", sole="rgb:1C1D22", knee=0.5, ankle=None,
        boot_top=0.66, toe=1.0, bulk=1.0, depth=1.05, n=2.4, boot_n=2.8, pad=None, cuff=None, rigid=False):
    """A leg from the hip joint down to the floor (-h): a lofted thigh and
    shin bending at the knee, a boot with a toe and a sole. Returns
    (thigh, shin, knee_rule).

    The ankle joint sits ANKLE_GAP above the floor by default: a long stride
    tips the planted leg, and an ankle any higher would dip below its rest
    height and kick the knee into a one-frame crouch. `rigid` legs (stiff
    robot legs whose model sinks its hips as it walks) get no knee at all."""
    ky = -knee * h
    ay = -(1.0 - ANKLE_GAP / h) * h if ankle is None else -ankle * h
    if rigid:
        thigh = shin = b.bone(name)
    else:
        thigh, shin = b.leg(name, ky, ay)
    kr = thigh if rigid else vm.split(thigh, shin, ky, 0.14)
    r = w * 0.5 * bulk
    d = r * depth
    rings = [(0.07, r * 1.05, d * 1.02, n), (-0.12 * h, r * 1.12, d * 1.08, n), (-0.36 * h, r * 0.98, d * 0.98, n),
             (ky + 0.02, r * 0.88, d * 0.9, n), (ky - 0.06, r * 0.9, d * 0.92, n), (-0.66 * h, r * 0.86, d * 0.86, n),
             (-boot_top * h - 0.02, r * 0.8, d * 0.8, n)]
    b.add(vm.loft(rings, 18, cap0=0.6, cap1=None), pants, kr, at=name)
    bt = -boot_top * h
    bw = r * 1.02
    tl = w * 0.95 * toe
    boot_r = [(-h + 0.004, bw * 1.04, tl, boot_n + 0.4, 0.0, tl * 0.42), (-h + 0.05, bw * 1.08, tl * 1.02, boot_n + 0.4, 0.0, tl * 0.42),
              (-h + 0.11, bw * 1.0, tl * 0.74, boot_n, 0.0, tl * 0.2), (ay + 0.02, bw * 0.92, bw * 1.0, boot_n),
              (bt, bw * 0.96, bw * 1.0, boot_n)]
    b.add(vm.loft(boot_r, 20, cap0=0.0, cap1=None), boot, shin, at=name)
    b.add(vm.loft([(-h - 0.004, bw * 1.1, tl * 1.04, boot_n + 1.2, 0.0, tl * 0.42),
                   (-h + 0.03, bw * 1.13, tl * 1.07, boot_n + 1.2, 0.0, tl * 0.42)], 20, cap0=0.0, cap1=0.0),
          sole, shin, at=name)
    if cuff:
        b.add(vm.band(bt - 0.01, bt + 0.035, bw * 1.04, bw * 1.08, boot_n, 0.018), cuff, shin, at=name)
    if pad:
        b.add(vm.ellipsoid(r * 0.95, r * 1.05, r * 0.5, 14, 8), pad, kr, at=name, local=tr(0, ky, d * 0.82))
    return thigh, shin, kr


def arm(b, name, L, w, sleeve="hull+ink", elbow=0.48, bulk=1.0, n=2.2, cap=0.8, end=0.86, rigid=False):
    """A sleeve from the shoulder joint down to the wrist (end * L). Returns
    (upper, fore, elbow_rule). A rigid arm has no elbow bend: use it for an
    arm whose hand holds a part on its own bone (a weapon, an emitter), which
    follows the straight arm node and would leave a bent hand behind."""
    ey = -elbow * L
    if rigid:
        upper = fore = b.bone(name)
        er = upper
    else:
        upper, fore = b.arm(name, ey)
        er = vm.split(upper, fore, ey, 0.14)
    r = w * 0.5 * bulk
    rings = [(0.05, r * 1.05, r * 1.05, n), (-0.03, r * 1.15, r * 1.12, n), (ey * 0.5, r * 1.02, r * 1.0, n),
             (ey + 0.02, r * 0.9, r * 0.9, n), (ey - 0.05, r * 0.95, r * 0.95, n), (-end * L, r * 0.82, r * 0.82, n)]
    b.add(vm.loft(rings, 18, cap0=cap, cap1=None), sleeve, er, at=name)
    return upper, fore, er


def hand_y(b, name, hand):
    """The hand node's height down the arm (arm local)."""
    return (b.mat(name).inverted() @ b.mat(hand).translation).y


def glove(b, name, hand, fore, side, role="trim+ink", size=1.0, fingers=True, cuff=None, at_y=None):
    """A gloved hand: palm, four finger rolls curled forward and a thumb, at
    the hand node (in the arm's space)."""
    hy = hand_y(b, name, hand) if at_y is None else at_y
    s = size
    palm = [(hy + 0.075 * s, 0.048 * s, 0.05 * s, 2.4), (hy + 0.03 * s, 0.055 * s, 0.062 * s, 2.8),
            (hy - 0.03 * s, 0.05 * s, 0.064 * s, 3.0, 0.0, 0.006 * s)]
    b.add(vm.loft(palm, 14, cap0=None, cap1=0.3), role, fore, at=name)
    if fingers:
        for k in range(4):
            x = (-0.033 + k * 0.022) * s
            pts = [(x, hy - 0.03 * s, 0.012 * s), (x, hy - 0.07 * s, 0.022 * s), (x, hy - 0.09 * s, 0.05 * s),
                   (x, hy - 0.08 * s, 0.07 * s)]
            b.add(vm.tube(pts, 0.012 * s, 8, [0.012 * s, 0.012 * s, 0.011 * s, 0.009 * s]), role, fore, at=name)
    else:
        b.add(vm.ellipsoid(0.05 * s, 0.045 * s, 0.06 * s, 14, 8), role, fore, at=name, local=tr(0, hy - 0.06 * s, 0.01 * s))
    thumb = vm.loft([(0.0, 0.018 * s, 0.018 * s, 2.0), (-0.055 * s, 0.015 * s, 0.015 * s, 2.0)], 10, cap0=0.5, cap1=0.7)
    b.add(thumb, role, fore, at=name, local=tr(-0.045 * side * s, hy + 0.0, 0.04 * s) @ rot(z=-30 * side, x=-35))
    if cuff:
        b.add(vm.band(hy + 0.05 * s, hy + 0.1 * s, 0.056 * s, 0.062 * s, 2.4, 0.015), cuff, fore, at=name)


def claw(b, name, hand, fore, side, role="trim+ink", joint="rgb:2A2B30+metal", size=1.0):
    """A robot fist: a boxy palm block, three thick finger segments curled
    in and a thumb block, with knuckle rollers."""
    hy = hand_y(b, name, hand)
    s = size
    b.add(vm.rbox(0.2 * s, 0.17 * s, 0.2 * s, 0.25), role, fore, at=name, local=tr(0, hy - 0.02 * s, 0))
    for k in range(3):
        x = (-0.062 + k * 0.062) * s
        b.add(vm.cylinder(0.026 * s, 0.026 * s, 0.05 * s, 10, 0.006), joint, fore, at=name,
              local=tr(x - 0.025 * s, hy - 0.11 * s, 0.05 * s) @ rot(z=-90))
        b.add(vm.rbox(0.052 * s, 0.07 * s, 0.11 * s, 0.3), role, fore, at=name,
              local=tr(x, hy - 0.14 * s, 0.04 * s) @ rot(x=-30))
    b.add(vm.rbox(0.06 * s, 0.1 * s, 0.07 * s, 0.3), role, fore, at=name,
          local=tr(-0.1 * side * s, hy - 0.05 * s, 0.07 * s) @ rot(z=20 * side))


def pelvis(b, hips, w, d, role="trim+ink", y0=-0.03, y1=0.17, n=3.0):
    """Trunks in the hips, between the legs and the torso."""
    b.add(vm.loft([(y0 - 0.05, w * 0.4, d * 0.4, n), (y0, w * 0.5, d * 0.5, n), (y1, w * 0.52, d * 0.52, n)], 24,
                  cap0=0.3, cap1=None), role, hips, at="hips")


def lamp(b, role_case, role_lens, weights, at, place, r=0.04, depth=0.04):
    b.add(vm.cylinder(r * 1.25, r * 1.2, depth, 14, 0.008), role_case, weights, at=at, local=place @ rot(x=90))
    b.add(vm.cylinder(r, r, depth * 0.3, 14, 0.004), role_lens, weights, at=at,
          local=place @ tr(0, 0, depth) @ rot(x=90), ao=False)


def ring_xz(r, y, steps=24, rz=None):
    rz = r if rz is None else rz
    return [(r * math.cos(2 * math.pi * k / steps), y, rz * math.sin(2 * math.pi * k / steps)) for k in range(steps + 1)]
