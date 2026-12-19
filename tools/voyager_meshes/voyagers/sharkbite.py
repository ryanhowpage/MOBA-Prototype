"""Sharkbite, Fighter / Assassin (Corsa): a lean repo robot in shark gray.

On foot: a shark-gray frame with a white belly plate, a chrome chest plate
with three glowing gill slits, the team band, a chrome dorsal ridge down the
back; segmented legs with white thigh armor, chrome knee joints and clawed
feet; arms with white shoulder pads, chrome gauntlets and robot hands, the
three red tally notches on the left forearm. The head is a shark wedge with
a chrome cap, a swept crest fin tipped red, cheek gills and the visor: a
dark band with two serrated rows of glowing teeth over a cyan line. The
Javelin of Jarvis (in hand, and the slung copy on the back while riding):
a dark shaft with a red grip and a cyan ring under the broken fin-tip head.

Jarvis (the war-machine shark he rides), the ground splash and the warning
fin ring stay the model's own parts: they swap in and out with the form.
"""

import math

import vm
import vm_figure as F
from vm import Vector, rot, tr

CHROME = "rgb:85999F+metal"
VISOR = "var:_visor_mat"
TOOTH = "var:_tooth_mat"
BLOOD = "var:_blood_mat"


def javelin(b, name):
    j = b.bone(name)
    b.add(vm.cylinder(0.02, 0.017, 1.9, 10, 0.005), "trim+ink", j, at=name, local=tr(0, -0.6, 0))
    b.add(vm.cylinder(0.03, 0.03, 0.13, 12, 0.006), BLOOD, j, at=name, local=tr(0, -0.265, 0), ao=False)
    for k in range(4):
        b.add(vm.torus(0.031, 0.005, 12, 5), "trim", j, at=name, local=tr(0, -0.25 + k * 0.03, 0))
    b.add(vm.cylinder(0.024, 0.04, 0.05, 12, 0.006), "trim+ink", j, at=name, local=tr(0, -0.66, 0))
    b.add(vm.cylinder(0.034, 0.034, 0.05, 12, 0.006), VISOR, j, at=name, local=tr(0, 1.195, 0), ao=False)
    b.add(vm.cylinder(0.03, 0.022, 0.06, 12, 0.006), CHROME, j, at=name, local=tr(0, 1.245, 0))
    # The broken fin tip: a swept blade with a jagged break at its base.
    fin = [(-0.03, 0.0), (0.0, -0.02), (0.035, 0.015), (0.07, -0.01), (0.1, 0.02), (0.06, 0.18), (0.0, 0.42),
           (-0.04, 0.2)]
    b.add(vm.slab(fin, 0.026, 0.006), CHROME + "+ink", j, at=name, local=tr(0, 1.28, 0) @ rot(y=90))
    edge = [(-0.04, 0.2), (0.0, 0.42), (-0.012, 0.42), (-0.052, 0.2)]
    b.add(vm.slab(edge, 0.03, 0.004), TOOTH, j, at=name, local=tr(0, 1.28, 0) @ rot(y=90), ao=False)


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    for n in b.rig["nodes"]:
        p = n["path"]
        if n["class"].startswith("Mesh") and p.split("/")[0] in ("1", "2", "3"):
            b.keep_part(p)

    # --- legs: segmented, white thigh armor, chrome knees, clawed feet.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        th, sh, knee = F.leg(b, name, 0.92, 0.11, role="hull+ink", boot="trim+ink", boot_top=0.2, toe=1.2, thigh=1.0,
                             shin=0.85)
        armor = vm.sphere_patch(0.072, -75, 75, -60, 60, 12, 8, ry=0.15, rz=0.078)
        b.add(armor, "paint2+ink", th, at=name, local=tr(0, -0.22, 0.004))
        b.add(vm.ellipsoid(0.058, 0.058, 0.058, 14, 10), CHROME, knee, at=name, local=tr(0, -0.46, 0.012))
        b.add(vm.band(-0.62, -0.6, 0.055, 0.058, 2.3, 0.012), "trim", sh, at=name)
        for k in range(3):
            x = (-0.035 + k * 0.035)
            claw = vm.loft([(0.0, 0.012, 0.014, 2.0), (0.05, 0.004, 0.004, 2.0)], 8, cap0=0.3, cap1=0.0)
            b.add(claw, CHROME, sh, at=name, local=tr(x, -0.9, 0.16) @ rot(x=80))

    # --- torso: frame, white belly, chrome chest, gills, band, dorsal ridge.
    body = F.Section([(0.0, 0.14, 0.098, 2.6), (0.14, 0.145, 0.1, 2.7), (0.3, 0.16, 0.106, 2.9),
                      (0.48, 0.182, 0.115, 3.1), (0.58, 0.18, 0.112, 3.0), (0.66, 0.13, 0.09, 2.6)])
    rule = vm.split(torso, hips, 0.1, 0.12)
    b.add(body.loft(28, cap0=0.4, cap1=0.35), "hull+ink", rule, at="torso")
    b.add(vm.band(0.18, 0.23, 0.15, 0.104, 2.8, 0.03), "team", rule, at="torso")
    belly = vm.rbox(0.22, 0.17, 0.03, 0.35, 3)
    belly = vm.deform(belly, lambda co: Vector((co.x, co.y, co.z - 1.6 * co.x * co.x)))
    p, n = body.point(0.0, 0.31, lift=0.0)
    b.add(belly, "paint2+ink", torso, at="torso", local=F.at_surface(p, n))
    chest = vm.rbox(0.31, 0.2, 0.035, 0.3)
    chest = vm.deform(chest, lambda co: Vector((co.x, co.y, co.z - 1.4 * co.x * co.x)))
    b.add(chest, CHROME + "+ink", torso, at="torso", local=tr(0, 0.52, 0.128) @ rot(x=-6))
    for i in range(3):
        for sx in (-1.0, 1.0):
            p, n = body.point(sx * (0.1 + 0.025 * i), 0.38, lift=0.008)
            b.add(vm.rbox(0.012, 0.1, 0.02, 0.3), VISOR, torso, at="torso", local=F.at_surface(p, n) @ rot(z=-12 * sx), ao=False)
    ridge = vm.slab([(0.0, 0.0), (0.22, 0.0), (0.06, 0.14)], 0.03, 0.008)
    b.add(ridge, CHROME + "+ink", torso, at="torso", local=tr(0, 0.5, -0.11) @ rot(y=90) @ tr(-0.11, 0, 0))

    # --- arms: white shoulder pads, chrome gauntlets, robot hands, tallies.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        up, fore, elbow, hy = F.arm(b, name, hand, 0.09, side, role="hull+ink", glove="trim+ink",
                                    shoulder="paint2+ink", elbows=(name != "arm_r"))
        gaunt = [(hy + 0.2, 0.058, 0.058, 3.0), (hy + 0.12, 0.064, 0.064, 3.0), (hy + 0.04, 0.06, 0.06, 3.0)]
        b.add(vm.loft(gaunt, 16, cap0=0.3, cap1=0.3), CHROME + "+ink", fore, at=name)
        b.add(vm.ellipsoid(0.045, 0.045, 0.045, 12, 8), CHROME, elbow, at=name, local=tr(0, hy * 0.48, 0))
        if name == "arm_l":
            for i in range(3):
                b.add(vm.rbox(0.09, 0.014, 0.022, 0.3), BLOOD, fore, at=name,
                      local=tr(0, -0.36 - 0.045 * i, 0.05) @ rot(z=18), ao=False)

    # --- head: a shark wedge, chrome cap, crest fin, gills, tooth visor.
    wedge = [(-0.11, 0.1, 0.075, 3.0, 0.0, 0.0), (-0.02, 0.105, 0.085, 3.2, 0.0, 0.0), (0.06, 0.1, 0.085, 3.2, 0.0, -0.005),
             (0.1, 0.09, 0.075, 3.0, 0.0, -0.01)]
    w = vm.loft(wedge, 24, cap0=0.4, cap1=0.12)
    b.add(w, "hull+ink", head, at="head", local=tr(0, 0.02, 0.0) @ rot(x=90))
    b.add(vm.sphere_patch(0.105, -180, 180, 30, 90, 24, 6, ry=0.06, rz=0.12), CHROME + "+ink", head, at="head",
          local=tr(0, 0.07, -0.01))
    crest = vm.slab([(-0.12, 0.0), (0.06, 0.0), (0.0, 0.05), (-0.16, 0.17), (-0.12, 0.05)], 0.026, 0.008)
    b.add(crest, CHROME + "+ink", head, at="head", local=tr(0, 0.12, 0.0) @ rot(y=90))
    b.add(vm.slab([(-0.16, 0.17), (-0.13, 0.12), (-0.11, 0.135)], 0.03, 0.004), BLOOD, head, at="head",
          local=tr(0, 0.12, 0.0) @ rot(y=90), ao=False)
    for sx in (-1.0, 1.0):
        for i in range(2):
            b.add(vm.rbox(0.014, 0.07, 0.03, 0.3), VISOR, head, at="head", local=tr(0.102 * sx, 0.0, -0.02 - 0.04 * i),
                  ao=False)
    b.add(vm.rbox(0.2, 0.07, 0.03, 0.3), "trim+ink", head, at="head", local=tr(0, 0.02, 0.11))
    for i in range(6):
        x = -0.075 + 0.03 * i
        up_t = vm.slab([(-0.013, 0.0), (0.013, 0.0), (0.0, -0.034)], 0.012, 0.002)
        b.add(up_t, TOOTH, head, at="head", local=tr(x, 0.052, 0.127), ao=False)
        lo_t = vm.slab([(-0.013, 0.0), (0.0, 0.034), (0.013, 0.0)], 0.012, 0.002)
        b.add(lo_t, TOOTH, head, at="head", local=tr(x + 0.015, -0.012, 0.127), ao=False)
    b.add(vm.rbox(0.17, 0.012, 0.012, 0.3), VISOR, head, at="head", local=tr(0, 0.02, 0.127), ao=False)
    b.add(vm.rbox(0.16, 0.045, 0.06, 0.3), "paint2+ink", head, at="head", local=tr(0, -0.07, 0.07))

    # --- the javelin in hand and the slung copy.
    javelin(b, "_javelin")
    javelin(b, "_sling")
