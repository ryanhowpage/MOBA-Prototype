"""Glass, Assassin (Drifters): a slender figure of cut crystal and orchid
knives.

A fitted dark suit with the teal second-color chest plate, thigh plates
and forearm bands; the team belt; a cut-gem faceted helmet with a hard
chevron visor; clusters of faceted orchid crystals rising off both
shoulders on dark mounts. A fan of four orchid knives in the left hand
(faceted blades with dark hilts, each on its own pivot so the fan folds and
splays) and two more knives hovering beside the body.
"""

import vm
from vm import rot, tr
from voyagers import kit_humanoid as kh

DARK = "rgb:24222D"
BOOT = "rgb:3A3846+ink"
SOLE = "rgb:15141A"

def gem(r, h, sides=5):
    """A faceted crystal along +Y: a short prism and a long point."""
    bm = kh.loft([(0.0, r * 0.6, r * 0.6, 2.0), (h * 0.2, r, r, 2.0), (h * 0.55, r * 0.85, r * 0.85, 2.0), (h, 0.003, 0.003, 2.0)],
                 sides, cap0=0.0, cap1=0.0)
    return kh.faceted(bm)

def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    h = 0.98

    # --- legs: slim suit, teal thigh plates, knee guards, pointed boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = kh.leg(b, name, h, 0.12, role="hull+ink", boot=BOOT, sole=SOLE, cuff="paint2", knee=0.5,
                                 boot_top=0.26, bulk=0.95, toe=1.1)
        b.add(kh.faceted(kh.loft([(-0.14, 0.06, 0.025, 4.0), (-0.24, 0.068, 0.03, 4.0), (-0.34, 0.055, 0.022, 4.0)], 8,
                                 cap0=0.4, cap1=0.6)), "paint2+ink", thigh, at=name, local=tr(0, 0, 0.055))
        b.add(kh.faceted(vm.ellipsoid(0.05, 0.06, 0.03, 6, 6)), "paint2", kr, at=name, local=tr(0, -0.49, 0.06))

    # --- pelvis and slender torso.
    b.add(kh.loft([(-0.1, 0.145, 0.1, 2.6), (0.0, 0.16, 0.11, 2.8), (0.14, 0.155, 0.105, 2.8)], 24, cap0=0.35, cap1=None),
          "hull+ink", hips, at="hips")
    rings = [(0.1, 0.155, 0.105, 2.8), (0.25, 0.15, 0.104, 2.8), (0.42, 0.18, 0.115, 3.0), (0.6, 0.195, 0.118, 3.2),
             (0.64, 0.17, 0.105, 3.0), (0.67, 0.095, 0.075, 2.4)]
    sec = kh.Section(rings)
    waist = vm.split(torso, hips, 0.18, 0.14)
    b.add(kh.loft(rings, 28, cap0=None, cap1=0.2), "hull+ink", waist, at="torso")
    b.add(kh.belt(sec, 0.28, 0.32), "team", waist, at="torso")
    # Teal chest plate: two angled halves meeting in a V.
    for sx in (-1.0, 1.0):
        b.add(kh.plate(sec, 0.012 * sx, 0.15 * sx, 0.42, 0.66, 0.026), "paint2+ink", torso, at="torso")
    b.add(kh.faceted(vm.ellipsoid(0.04, 0.06, 0.025, 4, 6)), "tint", torso, at="torso", local=kh.on(sec, 0.0, 0.56, 0.03),
          ao=False)
    pts, nrm = sec.strap((0.0, 0.34), (0.0, 0.42), 4, lift=0.01)
    b.add(vm.ribbon(pts, nrm, 0.05, 0.012), DARK, torso, at="torso")
    # Crystal clusters on the shoulders, on dark mounts.
    for sx in (-1.0, 1.0):
        base = tr(0.22 * sx, 0.72, 0)
        b.add(vm.rbox(0.14, 0.05, 0.16, 0.4), DARK + "+ink", torso, at="torso", local=base @ rot(z=-25 * sx))
        for (dx, dz, a, s) in ((0.0, 0.0, -35, 1.0), (0.04, 0.05, -15, 0.7), (-0.03, -0.05, -50, 0.75), (0.05, -0.04, -60, 0.55)):
            b.add(gem(0.05 * s, 0.32 * s), "tint", torso, at="torso",
                  local=base @ tr(dx * sx, 0.02, dz) @ rot(z=a * sx, x=dz * 200), ao=False)

    # --- arms: slim sleeves, teal forearm bands, gloves.
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        upper, fore, er, hy = kh.arm(b, name, hand, 0.09, role="hull+ink", glove=BOOT, cuff=None, bulk=1.05)
        b.add(kh.faceted(kh.loft([(-0.42, 0.06, 0.06, 2.0), (-0.47, 0.066, 0.066, 2.0), (-0.53, 0.06, 0.06, 2.0)], 6,
                                 cap0=0.0, cap1=0.0)), "paint2+ink", fore, at=name)

    # --- faceted helmet with a chevron visor.
    shell = kh.faceted(vm.ellipsoid(0.152, 0.175, 0.155, 8, 6))
    b.add(shell, "hull+ink", head, at="head", local=rot(y=22.5))
    visor = vm.slab([(-0.09, 0.03), (0.0, -0.025), (0.09, 0.03), (0.08, 0.0), (0.0, -0.06), (-0.08, 0.0)], 0.03, 0.004)
    b.add(visor, "core", head, at="head", local=tr(0, 0.0, 0.165) @ rot(x=-8), ao=False)
    b.add(kh.faceted(kh.loft([(-0.13, 0.1, 0.1, 2.0), (-0.09, 0.12, 0.12, 2.0)], 8, cap0=None, cap1=None)), DARK, head,
          at="head")
    crest = vm.slab([(0.0, 0.0), (0.04, 0.07), (0.0, 0.16), (-0.03, 0.06)], 0.02, 0.003)
    b.add(kh.faceted(vm.moved(crest, rot(y=90))), "tint", head, at="head", local=tr(0, 0.15, -0.02) @ rot(x=-35),
          ao=False)

    # --- the fan of knives (left hand) and the two hovering knives.
    for i in range(4):
        name = "_blades[%d]" % i
        kb = b.bone(name)
        b.add(kh.faceted(kh.knife(0.32, 0.065, 0.02)), "tint", kb, at=name, local=tr(0, -0.05, 0), ao=False)
        b.add(vm.rbox(0.08, 0.02, 0.03, 0.3), DARK + "+ink", kb, at=name, local=tr(0, -0.045, 0))
        b.add(vm.cylinder(0.013, 0.013, 0.05, 8, 0.003), DARK, kb, at=name, local=tr(0, -0.045, 0))
    b.add(vm.cylinder(0.022, 0.022, 0.03, 10, 0.004), "paint2", b.bone("_fan"), at="_fan", local=rot(x=90) @ tr(0, -0.015, 0))
    for i in range(2):
        name = "_hover[%d]" % i
        hb = b.bone(name)
        place = tr(0.55, 0, 0) @ rot(x=90)
        b.add(kh.faceted(kh.knife(0.36, 0.075, 0.022)), "tint", hb, at=name, local=place @ tr(0, 0.17, 0), ao=False)
        b.add(vm.rbox(0.09, 0.022, 0.035, 0.3), DARK + "+ink", hb, at=name, local=place @ tr(0, 0.17, 0))
        b.add(vm.cylinder(0.014, 0.014, 0.07, 8, 0.003), DARK, hb, at=name, local=place @ tr(0, 0.17, 0))
        b.add(vm.ellipsoid(0.02, 0.02, 0.02, 8, 6), "paint2", hb, at=name, local=place @ tr(0, 0.245, 0))
