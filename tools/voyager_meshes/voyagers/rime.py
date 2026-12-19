"""Rime, Tank (Drifters): a cryo survivor in a frost-teal quilted suit.

Quilted suit (diamond quilt pattern from the surface art, plus raised quilt
seams) under white cryo-pod shell plates with hazard-orange marks and slate
frames: a pod collar round the neck, a chest shell split by the glowing
seam, a slate yoke, shell knee caps with orange bands, a white shell pauldron
on the right shoulder; heavy insulated boots with slate soles. A round
helmet with a white shell brow, a dark face glass with the two glowing
eyes, and side vents (the frost breath stays the model's own parts). Ice
crystals grow over the left shoulder (their own pivot) and down the left
arm; on the right arm, the curved cryo-pod lid worn as a shield.
"""

import math

import vm
import vm_figure as F
from vm import Vector, rot, tr

ICE = "var:_crystal_mat"
SOLE = "rgb:232A33"


def crystal(ln, r=0.06, sides=6):
    return vm.loft([(0.0, r, r, 2.0), (ln * 0.7, r * 0.85, r * 0.85, 2.0), (ln, 0.004, 0.004, 2.0)], sides, cap0=0.0, cap1=0.0)


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    crystals = b.bone("_crystals")
    lid = b.bone("_lid")
    for i in range(3):
        b.keep_part("_breath[%d]" % i)

    # --- legs: quilted, shell knee caps with orange bands, insulated boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        th, sh, knee = F.leg(b, name, 0.9, 0.19, role="hull+ink", boot="trim+ink", sole=SOLE, boot_top=0.26,
                             boot_w=1.12, segs=20)
        for y in (-0.15, -0.28, -0.62):
            b.add(vm.torus(0.104 if y > -0.4 else 0.094, 0.011, 22, 6), "hull", knee, at=name, local=tr(0, y, 0.004))
        cap = vm.sphere_patch(0.1, -75, 75, -70, 70, 14, 10, ry=0.11, rz=0.08)
        b.add(cap, "paint2+ink", knee, at=name, local=tr(0, -0.46, 0.035))
        b.add(vm.sphere_patch(0.104, -72, 72, 16, 30, 14, 2, ry=0.114, rz=0.084), "accent", knee, at=name,
              local=tr(0, -0.46, 0.035))
        b.add(vm.band(-0.69, -0.65, 0.12, 0.122, 2.3, 0.02), "paint2", sh, at=name)

    # --- torso: quilted body, slate yoke, chest shell with the core seam.
    body = F.Section([(0.0, 0.25, 0.17, 2.8), (0.12, 0.26, 0.175, 2.9), (0.3, 0.27, 0.18, 3.0),
                      (0.52, 0.29, 0.19, 3.2), (0.68, 0.285, 0.185, 3.1), (0.77, 0.22, 0.15, 2.6)])
    rule = vm.split(torso, hips, 0.1, 0.14)
    b.add(body.loft(32, cap0=0.3, cap1=0.3), "hull+ink", rule, at="torso")
    for y in (0.16, 0.42):
        rx, rz, n, cz = body.at(y)
        b.add(vm.band(y - 0.012, y + 0.012, rx + 0.008, rz + 0.008, n, 0.02, 32), "hull", torso, at="torso")
    b.add(vm.band(0.27, 0.33, 0.28, 0.186, 3.0, 0.035, 32), "team", rule, at="torso")
    b.add(vm.band(0.04, 0.12, 0.262, 0.18, 2.9, 0.03), "trim+ink", rule, at="torso")
    # Chest shell: two curved white plates either side of the glowing seam.
    for sx in (-1.0, 1.0):
        plate = vm.rbox(0.2, 0.33, 0.06, 0.35, 3)
        plate = vm.deform(plate, lambda co: Vector((co.x, co.y, co.z - 1.2 * (co.x + 0.1 * sx) ** 2)))
        b.add(plate, "paint2+ink", torso, at="torso", local=tr(0.115 * sx, 0.5, 0.188) @ rot(x=-4))
        b.add(vm.rbox(0.08, 0.05, 0.07, 0.3), "accent", torso, at="torso", local=tr(0.14 * sx, 0.62, 0.21) @ rot(x=-4))
        for y in (0.4, 0.5):
            b.add(vm.ellipsoid(0.013, 0.013, 0.01, 8, 5), "trim", torso, at="torso", local=tr(0.2 * sx, y, 0.218))
    b.add(vm.rbox(0.035, 0.32, 0.04, 0.4), "core", torso, at="torso", local=tr(0, 0.5, 0.215), ao=False)
    # Pod collar.
    b.add(vm.cylinder(0.24, 0.2, 0.1, 30, 0.02), "paint2+ink", torso, at="torso", local=tr(0, 0.74, 0))
    b.add(vm.band(0.745, 0.77, 0.243, 0.243, 2.0, 0.015, 30), "accent", torso, at="torso")
    # Right shoulder: the shell pauldron.
    pad = vm.sphere_patch(0.15, -180, 180, 5, 85, 20, 8, ry=0.1, rz=0.19)
    b.add(pad, "paint2+ink", torso, at="torso", local=tr(-0.3, 0.72, 0))
    b.add(vm.torus(0.15, 0.014, 26, 6), "trim", torso, at="torso", local=tr(-0.3, 0.725, 0) @ vm.scl(1, 1, 1.25))
    b.add(vm.rbox(0.05, 0.03, 0.14, 0.3), "accent", torso, at="torso", local=tr(-0.37, 0.8, 0) @ rot(z=30))

    # --- arms: quilted sleeves, slate gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        up, fore, elbow, hy = F.arm(b, name, hand, 0.15, side, role="hull+ink", glove="trim+ink", cuff="paint2", elbows=(name != "arm_r"))
        b.add(vm.torus(0.082, 0.011, 20, 6), "hull", elbow, at=name, local=tr(0, -0.15, 0))
        b.add(vm.torus(0.077, 0.011, 20, 6), "hull", elbow, at=name, local=tr(0, -0.42, 0))
        if name == "arm_l":
            # Crystals grown down the left arm.
            for i, (y, yaw, ln) in enumerate(((-0.15, 0, 0.22), (-0.31, 40, 0.2), (-0.47, 80, 0.18), (-0.25, -60, 0.14))):
                a = math.radians(yaw)
                b.add(crystal(ln, 0.045), ICE, up if y > -0.3 else fore, at=name, ao=False,
                      local=tr(0.07 * math.cos(a), y, -0.05 * math.sin(a)) @ rot(y=yaw) @ rot(z=-62))

    # --- the shoulder crystal cluster (its own pivot).
    for i, (p, r, ln) in enumerate(((Vector((0, 0.04, 0)), (0, 0, -20), 0.34), (Vector((0.08, 0.0, 0.07)), (15, 25, -40), 0.28),
                                    (Vector((0.05, 0.03, -0.08)), (-15, 50, -35), 0.24), (Vector((0.12, -0.08, 0)), (0, 70, -65), 0.2),
                                    (Vector((-0.03, 0.02, 0.08)), (25, 0, -8), 0.18))):
        b.add(crystal(ln, 0.06 - i * 0.006), ICE, crystals, at="_crystals", ao=False,
              local=tr(*p) @ rot(x=r[0], y=r[1], z=r[2]))
    b.add(vm.ellipsoid(0.13, 0.07, 0.13, 14, 8), ICE, crystals, at="_crystals", local=tr(0.03, -0.04, 0), ao=False)

    # --- helmet: round shell, white brow, dark face glass, eyes, vents.
    b.add(vm.ellipsoid(0.165, 0.165, 0.165, 28, 18), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.172, -60, 60, -42, 14, 18, 10), "rgb:1A2530", head, at="head", ao=False)
    brow = vm.sphere_patch(0.178, -70, 70, 14, 40, 18, 4)
    b.add(brow, "paint2", head, at="head")
    b.add(vm.sphere_patch(0.18, -66, 66, 16, 22, 18, 2), "accent", head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.03, 0.022, 0.014, 10, 6), "core", head, at="head", local=tr(0.06 * sx, 0.02, 0.165) @ rot(y=20 * sx),
              ao=False)
        b.add(vm.cylinder(0.05, 0.045, 0.04, 16, 0.008), "trim+ink", head, at="head",
              local=tr(0.155 * sx, -0.04, -0.01) @ rot(z=-90 * sx))
        for k in range(3):
            b.add(vm.rbox(0.008, 0.008, 0.06, 0.3), "paint2", head, at="head",
                  local=tr(0.198 * sx, -0.06 + k * 0.02, -0.01))
    b.add(vm.rbox(0.09, 0.05, 0.05, 0.4), "trim+ink", head, at="head", local=tr(0, -0.11, 0.135))

    # --- cryo-pod lid shield on the right arm (its own pivot).
    shell = vm.ellipsoid(0.42 * 0.18, 0.42, 0.42 * 0.75, 28, 18)
    b.add(shell, "paint2+ink", lid, at="_lid")
    rim = vm.torus(1.0, 0.03, 36, 8)
    rim = vm.deform(rim, lambda co: Vector((co.y * 0.8, co.x * 0.42, co.z * 0.315)))
    b.add(rim, "trim+ink", lid, at="_lid")
    b.add(vm.rbox(0.04, 0.5, 0.05, 0.4), "tint", lid, at="_lid", local=tr(-0.07, 0, 0), ao=False)
    for k in range(3):
        b.add(vm.rbox(0.035, 0.06, 0.2, 0.3), "accent", lid, at="_lid", local=tr(-0.07, 0.24 - k * 0.09, 0.0))
    b.add(vm.rbox(0.05, 0.12, 0.08, 0.3), "trim+ink", lid, at="_lid", local=tr(0.07, 0, 0))
