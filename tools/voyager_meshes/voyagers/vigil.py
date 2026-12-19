"""Vigil, Fighter (Halcyon): a broad hull guard in square plate.

A squared cuirass with a center ridge, the team band across the chest and
layered fauld plates over the hips; big stepped pauldrons and greave guards
in the second paint; a square visored helm sunk into a heavy gorget, the
visor slit glowing. The left arm wears a riveted vambrace and carries a
short rectangular shield with a raised rim, a boss and the team cross. The
right arm is crystal from the shoulder down: faceted violet shards grown
over the arm, a spike rising past the shoulder and a big clustered crystal
fist; glowing cracks creep from the shoulder across the chest and up the
gorget onto the helm.
"""

import math

import bmesh

import vm
from vm import Vector, rot, smoothstep, tr

BOOT = "rgb:1D2126+ink"
SOLE = "rgb:121417"
DARK = "rgb:262B31"
CRYSTAL = "var:_crystal_mat"
CRACK = "var:_crack_mat"


def faceted(bm):
    """Flat facets (each face its own normals), for crystal."""
    bmesh.ops.split_edges(bm, edges=list(bm.edges))
    return bm


def shard(length, r, sides=5, tip=0.0, twist=0.0):
    """A crystal shard along +Y: a faceted prism swelling then pointed."""
    rings = [(0.0, r * 0.62, r * 0.62, 2.0), (length * 0.22, r, r * 0.92, 2.0),
             (length * 0.68, r * 0.84, r * 0.78, 2.0), (length, max(tip, 0.002), max(tip, 0.002), 2.0)]
    bm = vm.loft(rings, sides, cap0=0.0, cap1=0.0)
    if twist:
        vm.deform(bm, lambda co: rot(y=twist * co.y / length) @ co)
    return faceted(bm)


def chunk(rx, ry, rz, sides=6):
    """A blocky faceted crystal lump (the fist's knuckle crystals)."""
    rings = [(-ry, rx * 0.35, rz * 0.35, 2.0), (-ry * 0.55, rx, rz, 2.0), (ry * 0.45, rx * 0.92, rz * 0.9, 2.0),
             (ry, rx * 0.3, rz * 0.3, 2.0)]
    return faceted(vm.loft(rings, sides, cap0=0.0, cap1=0.0))


def cuirass_section(y):
    pts = [(0.14, 0.24, 0.155), (0.3, 0.255, 0.165), (0.5, 0.29, 0.178), (0.66, 0.295, 0.178), (0.76, 0.26, 0.16)]
    for a, b in zip(pts, pts[1:]):
        if a[0] <= y <= b[0]:
            t = (y - a[0]) / (b[0] - a[0])
            return vm.lerp(a[1], b[1], t), vm.lerp(a[2], b[2], t)
    return (pts[0][1], pts[0][2]) if y < pts[0][0] else (pts[-1][1], pts[-1][2])


def on_cuirass(x, y, n=3.6, lift=0.006):
    rx, rz = cuirass_section(y)
    z = rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n)
    nrm = Vector((x / (rx * rx), 0.0, z / (rz * rz))).normalized()
    return Vector((x, y, z)) + nrm * lift, nrm


def crack_path(pts):
    """Smooth-ish crack tube through points, thick in the middle."""
    radii = [0.006 + 0.008 * math.sin(math.pi * k / (len(pts) - 1)) for k in range(len(pts))]
    return vm.tube(pts, 0.012, 6, radii)


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    shield = b.bone("_shield")
    hand_r = b.bone("hand_r")
    thigh_l, shin_l = b.leg("leg_l", -0.5, -0.9)
    thigh_r, shin_r = b.leg("leg_r", -0.5, -0.9)

    # --- legs: plated thighs, knee cops, pale greaves, heavy sabatons.
    for side, name, thigh, shin in ((1.0, "leg_l", thigh_l, shin_l), (-1.0, "leg_r", thigh_r, shin_r)):
        knee = vm.split(thigh, shin, -0.5, 0.14)
        leg = [(0.04, 0.1, 0.105, 2.6), (-0.15, 0.105, 0.11, 2.8), (-0.4, 0.092, 0.098, 2.8), (-0.5, 0.086, 0.094, 2.8),
               (-0.62, 0.085, 0.092, 2.8), (-0.8, 0.078, 0.084, 2.8)]
        b.add(vm.loft(leg, 18, cap0=0.5, cap1=None), "hull+ink", knee, at=name)
        # Thigh plate seam and knee cop with a side wing.
        b.add(vm.band(-0.22, -0.19, 0.108, 0.114, 2.8, 0.012), "trim", thigh, at=name)
        b.add(vm.ellipsoid(0.085, 0.08, 0.05, 16, 10), "hull+ink", shin, at=name, local=tr(0, -0.5, 0.085))
        b.add(vm.slab([(0.0, -0.05), (0.06, 0.0), (0.0, 0.05), (-0.02, 0.0)], 0.02, 0.006), "trim", shin, at=name,
              local=tr(0.09 * side, -0.5, 0.04) @ rot(y=90 * side))
        # Greave guard (second paint) over the shin front, bolted.
        greave = [(-0.56, 0.1, 0.105, 3.2, 0.0, 0.012), (-0.7, 0.096, 0.104, 3.2, 0.0, 0.014),
                  (-0.84, 0.09, 0.1, 3.2, 0.0, 0.012)]
        g = vm.loft(greave, 20, cap0=0.25, cap1=0.25)
        vm.deform(g, lambda co: Vector((co.x, co.y, max(co.z, 0.012 + 0.03 * (1.0 - abs(co.x) / 0.1)))) if co.z > 0 else co)
        b.add(g, "paint2+ink", shin, at=name)
        for y in (-0.62, -0.78):
            b.add(vm.ellipsoid(0.014, 0.014, 0.01, 8, 4), "accent", shin, at=name, local=tr(0.0, y, 0.122))
        # Sabaton: a square-toed armored boot with a dark sole.
        boot = [(-0.948, 0.1, 0.17, 3.6, 0.0, 0.065), (-0.92, 0.105, 0.175, 3.6, 0.0, 0.065),
                (-0.87, 0.1, 0.14, 3.2, 0.0, 0.04), (-0.82, 0.088, 0.1, 2.8, 0.0, 0.015), (-0.78, 0.084, 0.092, 2.8)]
        b.add(vm.loft(boot, 20, cap0=0.0, cap1=None), BOOT, shin, at=name)
        b.add(vm.loft([(-0.98, 0.104, 0.172, 4.0, 0.0, 0.065), (-0.945, 0.11, 0.18, 4.0, 0.0, 0.065)], 20,
                      cap0=0.0, cap1=0.0), SOLE, shin, at=name)
        for k in range(2):
            b.add(vm.band(-0.9 + k * 0.045, -0.885 + k * 0.045, 0.1, 0.12, 3.0, 0.01, cz=0.04), DARK, shin, at=name)

    # --- hips: dark armored trunks, then fauld plates riding hips and thighs.
    b.add(vm.loft([(-0.12, 0.2, 0.14, 3.0), (-0.02, 0.24, 0.16, 3.2), (0.16, 0.25, 0.165, 3.2)], 24,
                  cap0=0.35, cap1=None), DARK + "+ink", hips, at="hips")
    for k, (x, z, yaw) in enumerate(((0.0, 0.17, 0.0), (0.15, 0.12, 40.0), (-0.15, 0.12, -40.0),
                                       (0.0, -0.17, 180.0), (0.2, 0.0, 90.0), (-0.2, 0.0, -90.0))):
        follow = thigh_l if x > 0.05 else (thigh_r if x < -0.05 else None)
        rule = hips if follow is None else (lambda f: (lambda co: {hips: 0.55, f: 0.45}))(follow)
        for row in range(2):
            plate = vm.rbox(0.17 if abs(x) < 0.05 else 0.14, 0.11, 0.035, 0.35)
            b.add(plate, "hull+ink", rule, at="hips",
                  local=tr(x, 0.0 - row * 0.085, z) @ rot(y=yaw) @ tr(0, 0, 0.03 + row * 0.012) @ rot(x=8 + row * 6))

    # --- the cuirass: squared plate, center ridge, abdominal lames.
    cuir = [(0.12, 0.235, 0.15, 3.2), (0.3, 0.255, 0.165, 3.4), (0.5, 0.29, 0.178, 3.6), (0.66, 0.295, 0.178, 3.6),
            (0.76, 0.26, 0.16, 3.4), (0.8, 0.2, 0.13, 3.0)]
    b.add(vm.loft(cuir, 32, cap0=None, cap1=0.2), "hull+ink", vm.split(torso, hips, 0.14, 0.14), at="torso")
    for y in (0.17, 0.24, 0.31):
        rx, rz = cuirass_section(y)
        b.add(vm.band(y - 0.026, y + 0.026, rx + 0.014, rz + 0.014, 3.4, 0.024), "hull+ink",
              vm.split(torso, hips, 0.14, 0.14), at="torso")
        b.add(vm.band(y - 0.034, y - 0.026, rx + 0.006, rz + 0.006, 3.4, 0.012), "trim",
              vm.split(torso, hips, 0.14, 0.14), at="torso")
    pts, nrm = [], []
    for k in range(10):
        y = vm.lerp(0.36, 0.62, k / 9.0)
        p, n = on_cuirass(0.0, y, lift=0.012)
        pts.append(p)
        nrm.append(n)
    b.add(vm.ribbon(pts, nrm, 0.035, 0.02), "hull+ink", torso, at="torso")
    # Team band round the chest.
    b.add(vm.band(0.64, 0.69, 0.308, 0.19, 3.6, 0.03), "team", torso, at="torso", ao=False)
    # Back plate rivets and a dark harness strap down the back.
    for sx in (-0.15, 0.15):
        for y in (0.4, 0.55):
            b.add(vm.ellipsoid(0.016, 0.016, 0.012, 8, 4), "accent", torso, at="torso", local=tr(sx, y, -0.18))
    # Heavy gorget the helm sinks into.
    b.add(vm.loft([(0.74, 0.23, 0.17, 3.0), (0.8, 0.215, 0.165, 3.0), (0.86, 0.19, 0.155, 3.0)], 28,
                  cap0=None, cap1=None), "trim+ink", torso, at="torso")
    b.add(vm.band(0.855, 0.875, 0.192, 0.157, 3.0, 0.02), "hull", torso, at="torso")

    # --- helm: a square visored helm with a crest and cheek guards.
    helm = [(-0.14, 0.15, 0.15, 4.0), (-0.05, 0.158, 0.16, 4.2), (0.08, 0.158, 0.162, 4.2), (0.15, 0.14, 0.15, 3.6)]
    b.add(vm.loft(helm, 28, cap0=None, cap1=0.25), "hull+ink", head, at="head")
    # Visor: a dark recessed band with the glowing slit.
    b.add(vm.rbox(0.29, 0.085, 0.04, 0.3), DARK, head, at="head", local=tr(0, 0.02, 0.15))
    b.add(vm.rbox(0.24, 0.028, 0.02, 0.4), "core", head, at="head", local=tr(0, 0.022, 0.172), ao=False)
    # Brow ridge over the visor and a crest down the middle.
    b.add(vm.rbox(0.32, 0.03, 0.05, 0.4), "hull+ink", head, at="head", local=tr(0, 0.075, 0.15) @ rot(x=-10))
    crest = vm.slab([(-0.12, 0.0), (0.12, 0.0), (0.1, 0.04), (-0.08, 0.045)], 0.035, 0.01)
    b.add(crest, "paint2+ink", head, at="head", local=tr(0, 0.18, 0.0) @ rot(y=90))
    # Cheek guards with breathing slots.
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.03, 0.13, 0.17, 0.35), "hull+ink", head, at="head", local=tr(0.155 * sx, -0.05, 0.03))
        for k in range(3):
            b.add(vm.rbox(0.012, 0.012, 0.07, 0.4), DARK, head, at="head",
                  local=tr(0.172 * sx, -0.08 + k * 0.03, 0.06))
    # Top lamp.
    b.add(vm.cylinder(0.02, 0.018, 0.02, 10, 0.004), "trim", head, at="head", local=tr(0, 0.19, 0.06))
    b.add(vm.ellipsoid(0.014, 0.01, 0.014, 8, 4), "core", head, at="head", local=tr(0, 0.21, 0.06), ao=False)

    # --- pauldrons: big stepped shoulder plates (second paint).
    for side, name in ((1.0, "arm_l"), (-1.0, "arm_r")):
        upper = b.bone(name, "upper") if name == "arm_l" else b.bone(name)
        rule = vm.blend((vm.rigid(upper), 0.8), (vm.rigid(torso), 0.2))
        dome = vm.loft([(-0.05, 0.15, 0.165, 3.2), (0.02, 0.152, 0.168, 3.2), (0.07, 0.13, 0.146, 3.0)], 28,
                       cap0=0.0, cap1=0.3)
        b.add(dome, "paint2+ink", rule, at=name, local=tr(0.025 * side, 0.0, 0) @ rot(z=-12 * side))
        for k in range(2):
            y = -0.075 - k * 0.055
            r = 0.148 - k * 0.012
            b.add(vm.band(y - 0.022, y + 0.022, r, r * 1.08, 2.6, 0.03), "paint2+ink", rule, at=name,
                  local=tr(0.03 * side, 0.0, 0) @ rot(z=-(16 + 6 * k) * side))
            b.add(vm.band(y - 0.026, y - 0.019, r + 0.002, r * 1.08 + 0.002, 2.6, 0.012), "trim", rule, at=name,
                  local=tr(0.03 * side, 0.0, 0) @ rot(z=-(16 + 6 * k) * side))
        for z in (-0.07, 0.07):
            b.add(vm.ellipsoid(0.017, 0.017, 0.017, 8, 4), "accent", rule, at=name,
                  local=tr(0.155 * side, 0.0, z))

    # --- left arm: sleeve, elbow cop, riveted vambrace, gauntlet.
    upper, fore = b.arm("arm_l", -0.32)
    elbow = vm.split(upper, fore, -0.32, 0.14)
    sleeve = [(0.0, 0.085, 0.085, 2.4), (-0.15, 0.08, 0.08, 2.4), (-0.3, 0.074, 0.074, 2.4),
              (-0.42, 0.07, 0.07, 2.4), (-0.5, 0.068, 0.068, 2.4)]
    b.add(vm.loft(sleeve, 18, cap0=None, cap1=None), "hull+ink", elbow, at="arm_l")
    b.add(vm.ellipsoid(0.06, 0.07, 0.065, 14, 8), "hull+ink", fore, at="arm_l", local=tr(0, -0.32, -0.04))
    b.add(vm.band(-0.56, -0.42, 0.088, 0.088, 3.0, 0.02), "paint2+ink", fore, at="arm_l")
    for k in range(3):
        a = math.radians(-60 + 60 * k)
        b.add(vm.ellipsoid(0.013, 0.013, 0.01, 8, 4), "accent", fore, at="arm_l",
              local=tr(0.088 * math.sin(a), -0.49, 0.088 * math.cos(a)) @ rot(y=math.degrees(a)))
    hy = (b.mat("arm_l").inverted() @ b.mat("hand_l").translation).y
    glove = [(hy + 0.06, 0.06, 0.064, 2.6), (hy + 0.01, 0.064, 0.072, 3.0), (hy - 0.06, 0.056, 0.068, 3.0, 0.0, 0.01),
             (hy - 0.1, 0.046, 0.058, 3.0, 0.0, 0.012)]
    b.add(vm.loft(glove, 16, cap0=None, cap1=0.5), "hull+ink", fore, at="arm_l")
    b.add(vm.rbox(0.05, 0.05, 0.13, 0.35), "paint2+ink", fore, at="arm_l", local=tr(0.05, hy - 0.03, 0.0))

    # --- the shield (its own node rides the left hand).
    place = tr(0.085, 0.02, 0.1)
    face = vm.rbox(0.05, 0.58, 0.44, 0.35)
    # A gentle outward bow across its face.
    vm.deform(face, lambda co: Vector((co.x + 0.03 * (1.0 - (co.z / 0.22) ** 2) * smoothstep(-0.03, 0.03, co.x), co.y, co.z)))
    b.add(face, "hull+ink", shield, at="_shield", local=place)
    # Raised rim round the edge.
    rim = vm.band(-0.02, 0.02, 0.3, 0.233, 6.0, 0.035, segs=48)
    b.add(rim, "trim+ink", shield, at="_shield", local=place @ tr(0.03, 0, 0) @ rot(z=90))
    # Team cross and a domed boss.
    b.add(vm.rbox(0.03, 0.42, 0.06, 0.35), "team", shield, at="_shield", local=place @ tr(0.065, 0, 0), ao=False)
    b.add(vm.rbox(0.03, 0.06, 0.32, 0.35), "team", shield, at="_shield", local=place @ tr(0.065, 0.07, 0), ao=False)
    b.add(vm.ellipsoid(0.03, 0.06, 0.06, 14, 8), "accent", shield, at="_shield", local=place @ tr(0.07, 0.07, 0))
    for y in (-0.24, 0.24):
        for z in (-0.18, 0.18):
            b.add(vm.ellipsoid(0.01, 0.016, 0.016, 8, 4), "accent", shield, at="_shield",
                  local=place @ tr(0.058, y, z))
    # Grip bar from the inside face to the hand.
    b.add(vm.tube([(0.06, 0.08, 0.1), (0.02, 0.04, 0.03), (0.02, -0.04, 0.03), (0.06, -0.08, 0.1)], 0.018, 8),
          DARK, shield, at="_shield")

    # --- right arm: armored stump, then crystal to the fist.
    arm_r = b.bone("arm_r")
    b.add(vm.loft([(0.0, 0.088, 0.088, 2.4), (-0.12, 0.082, 0.082, 2.4), (-0.2, 0.074, 0.074, 2.4)], 18,
                  cap0=None, cap1=0.3), "hull+ink", arm_r, at="arm_r")
    b.add(vm.band(-0.2, -0.15, 0.09, 0.09, 2.6, 0.02), "paint2+ink", arm_r, at="arm_r")
    # Overlapping shards down the arm (the old prisms, faceted and bigger).
    shards = [((0.0, -0.17, 0.0), (180, 0, 0), 0.5, 0.11, 0.0),
              ((-0.05, -0.12, 0.04), (165, 0, 18), 0.4, 0.075, 40.0),
              ((0.05, -0.16, -0.03), (170, 25, -14), 0.38, 0.07, -30.0),
              ((0.0, -0.14, -0.06), (152, 0, 0), 0.32, 0.06, 15.0)]
    for pos, (rx, ry, rz), length, r, tw in shards:
        b.add(shard(length, r, 5, 0.0, tw), CRYSTAL, arm_r, at="arm_r",
              local=tr(*pos) @ rot(y=ry) @ rot(z=rz) @ rot(x=rx), ao=False)
    # Small spikes breaking out of the forearm crystal.
    for pos, ang, length in (((-0.09, -0.36, 0.03), (0, 20, 60), 0.14), ((0.08, -0.42, 0.02), (0, -30, -55), 0.12),
                             ((-0.02, -0.3, -0.09), (-60, 0, 10), 0.13), ((0.02, -0.48, 0.08), (55, 0, -10), 0.11)):
        b.add(shard(length, 0.03, 4), CRYSTAL, arm_r, at="arm_r",
              local=tr(*pos) @ rot(z=ang[2]) @ rot(y=ang[1]) @ rot(x=ang[0]), ao=False)
    # The spike rising past the shoulder, and a smaller one beside it.
    b.add(shard(0.42, 0.075, 5, 0.0, 30.0), CRYSTAL, arm_r, at="arm_r", local=tr(-0.07, 0.04, 0.0) @ rot(z=25),
          ao=False)
    b.add(shard(0.26, 0.05, 5, 0.0, -20.0), CRYSTAL, arm_r, at="arm_r",
          local=tr(-0.05, 0.03, -0.06) @ rot(x=-20) @ rot(z=40), ao=False)
    # Crystal fist: a cluster of knuckle chunks round a core block.
    b.add(chunk(0.13, 0.15, 0.13, 6), CRYSTAL, hand_r, at="hand_r", local=tr(0, -0.08, 0) @ rot(y=25, x=10),
          ao=False)
    for pos, size, ang in (((0.06, -0.15, 0.07), (0.06, 0.07, 0.06), (30, 10, 20)),
                           ((-0.07, -0.13, 0.06), (0.055, 0.08, 0.055), (-20, 40, -25)),
                           ((0.0, -0.2, 0.02), (0.07, 0.06, 0.07), (10, 0, 0)),
                           ((0.08, -0.06, -0.05), (0.05, 0.07, 0.05), (0, 30, 40)),
                           ((-0.08, -0.04, -0.04), (0.05, 0.06, 0.05), (20, -20, -35))):
        b.add(chunk(*size), CRYSTAL, hand_r, at="hand_r",
              local=tr(*pos) @ rot(z=ang[2]) @ rot(y=ang[1]) @ rot(x=ang[0]), ao=False)

    # --- glowing cracks: from the crystal shoulder across the chest, up the
    # gorget and onto the helm's cheek.
    chest_cracks = [
        [(-0.29, 0.62), (-0.22, 0.58), (-0.18, 0.62), (-0.12, 0.56), (-0.07, 0.6)],
        [(-0.22, 0.58), (-0.21, 0.5), (-0.15, 0.45), (-0.16, 0.38)],
        [(-0.18, 0.7), (-0.14, 0.74), (-0.11, 0.8), (-0.12, 0.86)],
    ]
    for path in chest_cracks:
        pts = []
        for x, y in path:
            if y > 0.72:
                rx, rz = 0.21 - (y - 0.74) * 0.3, 0.165
                z = rz * max(0.0, 1.0 - abs(x / rx) ** 3.0) ** (1.0 / 3.0) + 0.004
                pts.append((x, y, z))
            else:
                p, n = on_cuirass(x, y, lift=0.004)
                pts.append(tuple(p))
        b.add(crack_path(pts), CRACK, torso, at="torso", ao=False)
    cheek = [(-0.172, -0.13, 0.06), (-0.175, -0.09, 0.1), (-0.17, -0.06, 0.08), (-0.168, -0.01, 0.11)]
    b.add(crack_path(cheek), CRACK, head, at="head", ao=False)
