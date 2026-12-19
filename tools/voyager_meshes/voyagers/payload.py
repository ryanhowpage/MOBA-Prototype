"""Payload, Marksman (Kestrel officers): a compact forward spotter.

A khaki flight suit under a quilted olive-drab vest with a sand chest
panel, pouches and the team belt; olive thigh and shin panels with knee
pads, padded sleeves, a wrist uplink screen on the left forearm and a red
orbit patch on the shoulder; tall boots. A padded helmet with ear cups, a
chin strap and the raised visor with the red dot. On the back, a tall radio
pack with a telescoping antenna mast and its blinking tip. In the right
hand, the laser designator: a padded stock, a ribbed body with a sand
grip panel, a top rail, and the lens drum with the red lens.
"""

import math

import vm
from vm import Vector, rot, tr

import voyagers.k2kit as k

SAND = "rgb:9C8E68"
DARK = "rgb:262A22"
STEEL = "rgb:8A8C84"
RED = "rgb:E8463A"
BOOT = "rgb:2F2A22+ink"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    visor = b.bone("_visor")
    mast = b.bone("_mast")
    mast_top = b.bone("_mast_top")
    rifle = b.bone("_rifle")
    waist = vm.split(torso, hips, 0.12, 0.12)
    b.keep_part("_beam")

    # --- legs: suit trousers, olive thigh and shin panels, knee pads, boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = k.leg(b, name, 0.88, 0.13, pants="hull+ink", boot=BOOT, sole="rgb:181612",
                                knee=0.5, boot_top=0.74, toe=1.7, bulk=1.2, n=2.4, boot_n=2.8,
                                pad="paint2+ink", cuff=DARK)
        b.add(vm.loft([(-0.1, 0.08, 0.04, 2.6, 0.0, 0.045), (-0.34, 0.075, 0.038, 2.6, 0.0, 0.042)], 16, cap0=0.2,
                      cap1=0.2), "paint2+ink", thigh, at=name)
        b.add(vm.loft([(-0.5, 0.072, 0.035, 2.6, 0.0, 0.045), (-0.64, 0.068, 0.033, 2.6, 0.0, 0.04)], 16, cap0=0.2,
                      cap1=0.2), "paint2+ink", shin, at=name)
        side = 1.0 if name == "leg_l" else -1.0
        b.add(vm.rbox(0.05, 0.11, 0.09, 0.3), "trim+ink", thigh, at=name, local=tr(0.085 * side, -0.24, 0.0))

    k.pelvis(b, hips, 0.32, 0.25, role="hull+ink", y0=-0.05, y1=0.18)

    # --- torso: suit, then the quilted vest over it.
    tor = [(0.03, 0.165, 0.12, 2.6), (0.16, 0.17, 0.125, 2.8), (0.38, 0.19, 0.13, 3.0), (0.54, 0.2, 0.13, 3.0),
           (0.6, 0.18, 0.12, 2.8), (0.66, 0.11, 0.09, 2.2)]
    b.add(vm.loft(tor, 28, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    vest = [(0.22, 0.19, 0.142, 3.0), (0.4, 0.21, 0.15, 3.2), (0.56, 0.215, 0.15, 3.2), (0.62, 0.19, 0.135, 2.8)]
    b.add(vm.loft(vest, 28, cap0=0.05, cap1=0.15), "paint2+ink", torso, at="torso")
    for y in (0.32, 0.42, 0.52):
        b.add(k.seam_ring(vest, y, 28, thick=0.01, height=0.014), "trim", torso, at="torso")
    p, n = k.surf(vest, -0.07, 0.5, lift=0.006)
    b.add(vm.rbox(0.14, 0.12, 0.02, 0.3), SAND + "+ink", torso, at="torso", local=k.facing(p, n))
    for x in (0.08, 0.15):
        q, m = k.surf(vest, x, 0.34, lift=0.02)
        b.add(vm.rbox(0.06, 0.08, 0.045, 0.35), "trim+ink", torso, at="torso", local=k.facing(q, m))
    # Team belt with a buckle.
    b.add(vm.band(0.14, 0.2, 0.18, 0.135, 2.8, 0.03, 28), "team", waist, at="torso")
    b.add(vm.rbox(0.06, 0.05, 0.025, 0.3), STEEL, torso, at="torso", local=tr(0, 0.17, 0.142))

    # --- radio pack and the antenna mast.
    b.add(vm.rbox(0.3, 0.42, 0.16, 0.25), "trim+ink", torso, at="torso", local=tr(0, 0.42, -0.22))
    b.add(vm.rbox(0.31, 0.05, 0.17, 0.3), "paint2", torso, at="torso", local=tr(0, 0.6, -0.22))
    b.add(vm.rbox(0.18, 0.1, 0.02, 0.3), SAND, torso, at="torso", local=tr(-0.04, 0.36, -0.305))
    for x in (-0.09, -0.03, 0.03):
        b.add(vm.cylinder(0.014, 0.014, 0.02, 8, 0.003), STEEL, torso, at="torso", local=tr(x, 0.46, -0.305) @ rot(x=-90))
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.04, 0.3, 0.03, 0.3), DARK, torso, at="torso", local=tr(0.12 * sx, 0.48, -0.13))
    b.add(vm.cylinder(0.022, 0.017, 0.42, 10, 0.004), DARK + "+ink", mast, at="_mast")
    b.add(vm.cylinder(0.03, 0.03, 0.04, 10, 0.006), STEEL, mast, at="_mast", local=tr(0, 0.38, 0))
    b.add(vm.cylinder(0.012, 0.01, 0.36, 8), STEEL, mast_top, at="_mast_top")
    b.add(vm.rbox(0.11, 0.014, 0.014, 0.3), DARK, mast_top, at="_mast_top", local=tr(0, 0.3, 0))
    b.add(vm.ellipsoid(0.027, 0.027, 0.027, 10, 6), "var:_mast_tip_mat", mast_top, at="_mast_top",
          local=tr(0, 0.37, 0), ao=False)

    # --- arms: padded sleeves, the uplink, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, er = k.arm(b, name, 0.55, 0.1, sleeve="hull+ink", elbow=0.48, bulk=1.3, end=0.84, rigid=side < 0)
        b.add(vm.loft([(0.06, 0.08, 0.08, 2.4), (0.0, 0.09, 0.088, 2.4), (-0.22, 0.082, 0.08, 2.4)], 16,
                      cap0=0.5, cap1=None), "paint2+ink", upper, at=name)
        for y in (-0.06, -0.13):
            b.add(vm.band(y - 0.006, y + 0.006, 0.09, 0.088, 2.4, 0.008), "trim", upper, at=name)
        k.glove(b, name, hand, fore, side, role=DARK + "+ink", size=1.0, cuff="trim")
    b.add(vm.cylinder(0.035, 0.035, 0.012, 14, 0.003), RED, b.bone("arm_l", "upper"), at="arm_l",
          local=tr(0.04, -0.08, 0.06) @ rot(x=90) @ rot(z=0))
    fore_l = b.bone("arm_l", "fore")
    b.add(vm.rbox(0.1, 0.1, 0.12, 0.3), "trim+ink", fore_l, at="arm_l", local=tr(0, -0.42, 0.01))
    b.add(vm.rbox(0.07, 0.07, 0.012, 0.3), "var:_uplink_mat", fore_l, at="arm_l", local=tr(0, -0.42, 0.072), ao=False)

    # --- head: face, padded helmet, ear cups, raised visor.
    b.add(vm.ellipsoid(0.11, 0.13, 0.12, 20, 12), "rgb:B98B6A+ink", head, at="head", local=tr(0, -0.02, 0.01))
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.014, 0.01, 0.008, 8, 6), "rgb:1E1A18", head, at="head", local=tr(0.04 * sx, -0.008, 0.122))
    b.add(vm.ellipsoid(0.02, 0.025, 0.02, 8, 6), "rgb:B98B6A", head, at="head", local=tr(0, -0.025, 0.128))
    helmet = vm.sphere_patch(0.155, -180, 180, -12, 88, 28, 9, ry=0.15, rz=0.162, center=(0, 0.045, -0.01))
    b.add(helmet, "paint2+ink", head, at="head")
    b.add(vm.loft([(0.025, 0.156, 0.163, 2.2, 0.0, -0.01), (0.055, 0.158, 0.165, 2.2, 0.0, -0.01)], 28, cap0=0.0,
                  cap1=0.0), "trim", head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.055, 0.05, 0.04, 16, 0.01), "trim+ink", head, at="head", local=tr(0.13 * sx, -0.01, 0) @ rot(z=-90 * sx))
        strap = [(0.12 * sx, -0.05, 0.02), (0.09 * sx, -0.12, 0.06), (0.0, -0.15, 0.08)]
        b.add(vm.tube(strap, 0.01, 6), DARK, head, at="head")
    b.add(vm.rbox(0.03, 0.06, 0.04, 0.3), DARK, head, at="head", local=tr(0, 0.17, 0.04))
    # The raised visor on its pivot.
    b.add(vm.rbox(0.25, 0.09, 0.025, 0.35), "rgb:93A07A", visor, at="_visor", local=tr(0, 0.03, 0.06) @ rot(x=-55))
    b.add(vm.rbox(0.27, 0.03, 0.035, 0.3), "trim", visor, at="_visor", local=tr(0, -0.005, 0.035) @ rot(x=-55))
    b.add(vm.ellipsoid(0.013, 0.013, 0.008, 8, 6), RED, visor, at="_visor", local=tr(0.04, 0.05, 0.08), ao=False)

    # --- the designator (its space: hangs along -Y from the grip).
    b.add(vm.rbox(0.07, 0.11, 0.2, 0.3), DARK + "+ink", rifle, at="_rifle", local=tr(0, 0.03, -0.07))
    b.add(vm.rbox(0.075, 0.04, 0.22, 0.4), "paint2", rifle, at="_rifle", local=tr(0, 0.08, -0.08))
    body = [(0.03, 0.05, 0.06, 3.0, 0.0, 0.03), (-0.1, 0.055, 0.065, 3.2, 0.0, 0.03), (-0.3, 0.052, 0.062, 3.2, 0.0, 0.03)]
    b.add(vm.loft(body, 18, cap0=0.2, cap1=None), "hull+ink", rifle, at="_rifle")
    for y in (-0.06, -0.14, -0.22):
        b.add(vm.band(y - 0.008, y + 0.008, 0.058, 0.068, 3.2, 0.01, cz=0.03), "trim", rifle, at="_rifle")
    b.add(vm.rbox(0.03, 0.26, 0.03, 0.3), DARK, rifle, at="_rifle", local=tr(0, -0.13, 0.1))
    b.add(vm.rbox(0.095, 0.18, 0.02, 0.3), SAND, rifle, at="_rifle", local=tr(0, -0.12, -0.035))
    b.add(vm.rbox(0.035, 0.08, 0.045, 0.3), DARK, rifle, at="_rifle", local=tr(0, -0.06, -0.06))
    # Lens drum and the red lens.
    b.add(vm.cylinder(0.072, 0.072, 0.11, 20, 0.014), "trim+ink", rifle, at="_rifle", local=tr(0, -0.41, 0.03))
    for y in (-0.38, -0.34):
        b.add(vm.torus(0.073, 0.008, 20, 5), STEEL, rifle, at="_rifle", local=tr(0, y, 0.03))
    b.add(vm.cylinder(0.055, 0.055, 0.012, 20, 0.003), "var:_lens_mat", rifle, at="_rifle", local=tr(0, -0.422, 0.03),
          ao=False)
