"""Null, Assassin (Vael): a slim stalker in a low crouch.

A smooth faceless egg helmet with a dark glass faceplate and the violet slit
(dark until it attacks), a silver crest fin and ear discs; a high wrapped
cowl; a lean hex-plated torso with a narrow waist, the team band, silver
spine plates on the back; slim arms with a bracer on the right forearm that
the blade rides; clawed gloves; slim legs with silver thigh and shin guards
and pointed boots. The long blade lies along the right forearm, past the
hand: a curved violet edge with a dark spine and two clamps. The trailing
wisps stay the model's own parts.
"""

import vm
import vm_figure as F
from vm import Vector, rot, tr

GLASS = "rgb:12131A"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    blade = b.bone("_blade")
    for p in ("1", "2", "3", "4", "5"):
        b.keep_part(p)

    # --- legs: slim, silver guards, pointed boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        th, sh, knee = F.leg(b, name, 0.72, 0.12, role="hull+ink", boot="trim+ink", boot_top=0.3, toe=1.15,
                             thigh=0.95, shin=0.9, knee_pad="paint2")
        # Thigh guard: a curved plate on the front of the thigh.
        b.add(vm.sphere_patch(0.07, -60, 60, -70, 70, 12, 8, ry=0.1, rz=0.075), "paint2", th, at=name,
              local=tr(0, -0.17, 0.008))
        b.add(vm.loft([(-0.42, 0.062, 0.07, 2.6, 0.0, 0.012), (-0.48, 0.06, 0.07, 2.6, 0.0, 0.016),
                       (-0.56, 0.056, 0.066, 2.6, 0.0, 0.016)], 16, cap0=0.3, cap1=0.3), "paint2", sh, at=name)
        b.add(vm.band(-0.52, -0.5, 0.064, 0.075, 2.6, 0.01, cz=0.016), "trim", sh, at=name)

    # --- pelvis and torso.
    b.add(vm.loft([(-0.1, 0.12, 0.085, 2.6), (0.0, 0.145, 0.1, 2.8), (0.12, 0.138, 0.098, 2.8)], 20, cap0=0.4, cap1=None),
          "trim+ink", hips, at="hips")
    body = F.Section([(0.06, 0.14, 0.098, 2.7), (0.2, 0.128, 0.09, 2.7), (0.32, 0.148, 0.1, 2.9),
                      (0.48, 0.172, 0.112, 3.1), (0.58, 0.172, 0.112, 3.1), (0.66, 0.14, 0.095, 2.8)])
    waist = vm.split(torso, hips, 0.14, 0.12)
    b.add(body.loft(28, cap0=None, cap1=0.35), "hull+ink", waist, at="torso")
    b.add(vm.band(0.24, 0.29, 0.14, 0.1, 2.8, 0.03), "team", waist, at="torso")
    # Chest: two angled pectoral plates and a center seam.
    for sx in (-1.0, 1.0):
        p, n = body.point(0.07 * sx, 0.5, lift=0.004)
        b.add(vm.rbox(0.11, 0.11, 0.025, 0.4), "hull+ink", torso, at="torso",
              local=F.at_surface(p, n) @ rot(z=-10 * sx))
    pts, nrm = body.strap(F.polyline((0.0, 0.62), (0.0, 0.31), 6), 0.02, lift=0.006)
    b.add(vm.ribbon(pts, nrm, 0.018, 0.01), "trim", torso, at="torso")
    # Back: segmented silver spine plates.
    for k in range(4):
        y = 0.34 + k * 0.08
        p, n = body.point(0.0, y, lift=0.006, back=True)
        b.add(vm.rbox(0.15 - k * 0.012, 0.06, 0.03, 0.4), "paint2", torso, at="torso", local=F.at_surface(p, n))
    # Cowl: a thick wrapped collar up to the jaw.
    b.add(vm.torus(0.095, 0.04, 24, 10, 1.1), "trim+ink", torso, at="torso", local=tr(0, 0.69, 0.0))
    b.add(vm.torus(0.082, 0.032, 24, 10, 1.0), "trim", torso, at="torso", local=tr(0, 0.74, 0.01))

    # --- arms: slim, a bracer under the blade on the right.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        up, fore, elbow, hy = F.arm(b, name, hand, 0.09, side, role="hull+ink", glove="trim+ink",
                                    shoulder="paint2+ink", elbows=(name != "arm_r"))
        # Claw tips on the fingers.
        for k in range(3):
            x = (-0.022 + k * 0.022) * (0.09 / 0.11)
            b.add(vm.loft([(0.0, 0.007, 0.007, 2.0), (-0.035, 0.001, 0.001, 2.0)], 6, cap0=0.0, cap1=0.0), "paint2",
                  fore, at=name, local=tr(x, hy - 0.08, 0.02) @ rot(x=-30))
        if name == "arm_r":
            brace = [(hy + 0.26, 0.05, 0.05, 2.6), (hy + 0.16, 0.058, 0.056, 2.8), (hy + 0.05, 0.05, 0.048, 2.8)]
            b.add(vm.loft(brace, 16, cap0=0.4, cap1=0.4), "trim+ink", fore, at=name)
            b.add(vm.band(hy + 0.19, hy + 0.21, 0.06, 0.058, 2.8, 0.01), "paint2", fore, at=name)

    # --- helmet: smooth egg, dark faceplate, slit, crest fin, ear discs.
    b.add(vm.ellipsoid(0.15, 0.152, 0.152, 28, 18), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.155, -50, 50, -30, 22, 18, 10, center=(0, 0.0, 0.0)), "trim", head, at="head", ao=False)
    rim = []
    import math
    for k in range(41):
        a = 2.0 * math.pi * k / 40
        yaw = math.radians(52 * math.cos(a))
        pitch = math.radians(-4 + 27 * math.sin(a))
        rim.append((0.158 * math.cos(pitch) * math.sin(yaw), 0.158 * math.sin(pitch), 0.158 * math.cos(pitch) * math.cos(yaw)))
    b.add(vm.tube(rim, 0.011, 6), "trim", head, at="head")
    b.add(vm.sphere_patch(0.161, -32, 32, -2, 6, 12, 2), "var:_slit_mat", head, at="head", ao=False)
    fin = vm.slab([(-0.2, -0.03), (0.1, -0.03), (0.13, 0.0), (0.06, 0.035), (-0.16, 0.03)], 0.02, 0.006)
    fin = vm.deform(fin, lambda co: Vector((co.x, co.y - 1.4 * (co.x - 0.0) ** 2, co.z)))
    b.add(fin, "paint2+ink", head, at="head", local=tr(0, 0.145, -0.01) @ rot(y=-90))
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.045, 0.04, 0.025, 16, 0.006), "paint2+ink", head, at="head",
              local=tr(0.14 * sx, -0.01, -0.01) @ rot(z=-90 * sx))
        b.add(vm.cylinder(0.02, 0.02, 0.01, 12, 0.003), "tint", head, at="head",
              local=tr(0.165 * sx, -0.01, -0.01) @ rot(z=-90 * sx), ao=False)

    # --- the blade (its own pivot on the right hand; scales along Y).
    # Matches the weapon pass: a broad blade with a hooked tip, a glowing
    # cutting edge, a trim spine with two back spikes and two forearm clamps.
    edge = [(0.0, 0.48), (0.07, 0.46), (0.11, 0.3), (0.11, -0.3), (0.07, -0.46), (0.0, -0.62), (-0.02, -0.46),
            (-0.03, -0.3), (-0.03, 0.3), (-0.025, 0.46)]
    b.add(vm.slab(edge, 0.024, 0.006), "tint", blade, at="_blade", local=tr(0, 0, 0.02) @ rot(y=-90), ao=False)
    glow = [(0.1, 0.42), (0.125, 0.3), (0.125, -0.3), (0.085, -0.47), (0.012, -0.6), (0.06, -0.46), (0.1, -0.3),
            (0.1, 0.3)]
    b.add(vm.slab(glow, 0.012, 0.003), "core", blade, at="_blade", local=tr(0, 0, 0.02) @ rot(y=-90), ao=False)
    spine = [(-0.025, 0.46), (-0.03, 0.3), (-0.03, -0.3), (-0.02, -0.46), (-0.04, -0.46), (-0.05, -0.3),
             (-0.05, 0.3), (-0.04, 0.46)]
    b.add(vm.slab(spine, 0.032, 0.004), "trim+ink", blade, at="_blade", local=tr(0, 0, 0.02) @ rot(y=-90))
    for y in (0.1, -0.15):
        spike = [(-0.045, y + 0.06), (-0.12, y - 0.04), (-0.045, y - 0.05)]
        b.add(vm.slab(spike, 0.03, 0.004), "tint+ink", blade, at="_blade", local=tr(0, 0, 0.02) @ rot(y=-90))
    for y in (0.34, 0.16):
        b.add(vm.rbox(0.08, 0.045, 0.13, 0.3), "paint2+ink", blade, at="_blade", local=tr(0.03, y, 0.0))
