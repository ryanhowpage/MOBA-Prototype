"""Umbra, Warden (Vael): a tall, broad figure in dark faceted plate.

Eclipse-charcoal plate (hex surface) with corona-gold trim: a round black
visor disc for a face, ringed in gold, on a hooded helm with a gorget; two
faceted chest plates (inverted triangles) over a segmented abdomen, the
team band and three hanging tassets; crescent-moon pauldrons (their own
pivots) each with a glowing gold bar; plate arms with elbow cops and gold
bands, heavy blocky gauntlets with the glowing gold seam; armored legs with
gold thigh and shin plates, knee cops and pointed sabatons. The corona ring
behind the head and the star specks in the visor stay the model's own
parts.
"""

import math

import vm
import vm_figure as F
from vm import Vector, rot, tr

VOID = "rgb:0E0C16"
CORONA = "var:_corona_mat"


def crescent(r, thick, span=250.0, segs=24):
    """A crescent moon in the YZ plane: an arc whose tube swells in the
    middle and tapers to points at both horns."""
    pts, radii = [], []
    for k in range(segs + 1):
        t = k / segs
        a = math.radians(-span * 0.5 + span * t)
        pts.append((0.0, r * math.cos(a), r * math.sin(a)))
        radii.append(max(0.004, thick * math.sin(math.pi * t) ** 0.8))
    return vm.tube(pts, thick, 10, radii)


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    b.keep_part("_corona")
    for i in range(5):
        b.keep_part("_stars[%d]" % i)

    # --- legs: plate, gold thigh and shin plates, knee cops, sabatons.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        th, sh, knee = F.leg(b, name, 0.95, 0.18, role="hull+ink", boot="trim+ink", boot_top=0.24, boot_w=1.1, toe=1.25,
                             segs=20)
        b.add(vm.sphere_patch(0.11, -70, 70, -60, 60, 14, 8, ry=0.14, rz=0.114), "paint2", th, at=name,
                local=tr(0, -0.24, 0.0))
        b.add(vm.sphere_patch(0.094, -70, 70, -60, 60, 14, 8, ry=0.12, rz=0.1), "paint2", sh, at=name,
              local=tr(0, -0.68, 0.0))
        cop = vm.ellipsoid(0.08, 0.075, 0.05, 6, 6)
        b.add(cop, "hull+ink", knee, at=name, local=tr(0, -0.475, 0.09) @ rot(z=45, x=0) @ vm.scl(1, 1, 1))
        b.add(vm.slab([(-0.05, 0.0), (0.05, 0.0), (0.0, 0.08)], 0.03, 0.01), "paint2", sh, at=name,
              local=tr(0, -0.86, 0.17) @ rot(x=-80))

    # --- torso: boxy plate, faceted chest, segmented abdomen, tassets.
    body = F.Section([(0.0, 0.225, 0.15, 3.0), (0.12, 0.23, 0.152, 3.2), (0.3, 0.245, 0.155, 3.5),
                      (0.52, 0.27, 0.165, 3.8), (0.66, 0.265, 0.16, 3.6), (0.74, 0.19, 0.13, 2.8)])
    rule = vm.split(torso, hips, 0.08, 0.12)
    b.add(body.loft(32, cap0=0.3, cap1=0.3), "hull+ink", rule, at="torso")
    b.add(vm.band(-0.01, 0.05, 0.232, 0.157, 3.1, 0.035, 32), "team", rule, at="torso")
    for y in (0.13, 0.2, 0.27):
        rx, rz, n, cz = body.at(y)
        b.add(vm.band(y - 0.022, y + 0.022, rx + 0.01, rz + 0.01, n, 0.025, 32), "trim+ink", torso, at="torso")
    for sx in (-1.0, 1.0):
        tri = [(-0.12, 0.15), (0.12, 0.15), (0.0, -0.16)]
        plate = vm.slab(tri, 0.06, 0.012)
        b.add(plate, "hull+ink", torso, at="torso", local=tr(0.125 * sx, 0.5, 0.17) @ rot(y=12 * sx, x=-6))
        edge = vm.slab([(-0.12, 0.15), (0.12, 0.15), (0.11, 0.13), (-0.11, 0.13)], 0.066, 0.006)
        b.add(edge, "paint2", torso, at="torso", local=tr(0.125 * sx, 0.5, 0.17) @ rot(y=12 * sx, x=-6))
    for k, x in enumerate((-0.15, 0.0, 0.15)):
        p, n = body.point(x, -0.06, lift=0.012)
        tass = vm.slab([(-0.065, 0.0), (0.065, 0.0), (0.055, -0.16), (0.0, -0.2), (-0.055, -0.16)], 0.03, 0.01)
        b.add(tass, "hull+ink", hips, at="torso", local=F.at_surface(p, n) @ rot(x=-8))
        b.add(vm.slab([(-0.06, -0.005), (0.06, -0.005), (0.06, -0.025), (-0.06, -0.025)], 0.034, 0.004), "paint2",
              hips, at="torso", local=F.at_surface(p, n) @ rot(x=-8))
    # Gorget.
    b.add(vm.cylinder(0.2, 0.16, 0.12, 28, 0.02), "trim+ink", torso, at="torso", local=tr(0, 0.7, 0))
    b.add(vm.band(0.7, 0.725, 0.2, 0.2, 2.0, 0.012, 28), "paint2", torso, at="torso")

    # --- pauldrons: crescent moons on their own pivots.
    for i, side in enumerate((-1.0, 1.0)):
        name = "_pauldrons[%d]" % i
        p = b.bone(name)
        b.add(crescent(0.13, 0.045), "hull+ink", p, at=name, local=vm.scl(1.0, 1.0, 1.0))
        b.add(vm.ellipsoid(0.13, 0.07, 0.15, 16, 8), "hull+ink", p, at=name, local=tr(-0.02 * side, -0.03, 0))
        b.add(vm.rbox(0.05, 0.05, 0.22, 0.4), CORONA, p, at=name, local=tr(0.05 * side, 0.12, 0), ao=False)

    # --- arms: plate, elbow cops, gold bands, blocky gauntlets.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        up, fore, elbow, hy = F.arm(b, name, hand, 0.14, side, role="hull+ink", glove="trim+ink", fingers=False)
        b.add(vm.ellipsoid(0.07, 0.065, 0.05, 6, 6), "hull+ink", elbow, at=name, local=tr(0, hy * 0.48, -0.07))
        b.add(vm.band(hy + 0.12, hy + 0.2, 0.085, 0.085, 2.6, 0.02), "paint2", fore, at=name)
        g = vm.rbox(0.17, 0.17, 0.2, 0.25, 3)
        b.add(g, "hull+ink", fore, at=name, local=tr(0, hy - 0.02, 0.02))
        b.add(vm.rbox(0.18, 0.022, 0.05, 0.3), "var:_gauntlet_mat", fore, at=name, local=tr(0, hy + 0.05, 0.1), ao=False)
        for k in range(3):
            b.add(vm.rbox(0.15, 0.025, 0.03, 0.3), "trim", fore, at=name, local=tr(0, hy - 0.04 - k * 0.04, 0.12))

    # --- head: hooded helm, the black disc ringed in gold.
    b.add(vm.ellipsoid(0.17, 0.18, 0.13, 26, 16), "hull+ink", head, at="head", local=tr(0, 0.0, -0.085))
    b.add(vm.cylinder(0.205, 0.205, 0.07, 40, 0.012), VOID, head, at="head", local=tr(0, 0.02, -0.01) @ rot(x=90))
    b.add(vm.torus(0.205, 0.016, 40, 8), "paint2", head, at="head", local=tr(0, 0.02, 0.05) @ rot(x=90))
