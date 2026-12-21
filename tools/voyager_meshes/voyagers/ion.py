"""Ion, Mage (Drifters): a deep-hooded figure with two eye points showing.

A tall pointed cowl over a dark face and two glowing eyes, a layered
mantle across the shoulders; a long belted tunic with a cross strap and
the team belt; wrapped sleeves, gloves; soft boots. A dish antenna on the
right shoulder: a braced mast and a ribbed dish with a glowing feed (the
dish turns on its own pivot). The ragged cape hangs in five torn strips,
each on its own pivot with a glowing tip. The arc between the hands keeps
its own light.
"""

import vm
from vm import rot, tr
from voyagers import kit_humanoid as kh

DARK = "rgb:1C2523"
WRAP = "rgb:2E3A39"
BOOT = "rgb:303B3A+ink"
SOLE = "rgb:131918"
FACE = "rgb:060808"


def strip(length, w, seed):
    """A ragged cloth strip hanging down -Y, torn at the end."""
    out = [(-w * 0.5, 0.0), (w * 0.5, 0.0), (w * 0.48, -length * 0.8), (w * 0.3, -length * (0.95 + 0.03 * seed)),
           (w * 0.1, -length * 0.86), (-w * 0.15, -length), (-w * 0.35, -length * 0.88), (-w * 0.5, -length * 0.82)]
    return vm.slab(out, 0.018, 0.005, 1)


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    dish = b.bone("_dish")
    h = 0.95
    b.keep_part("_arc")

    # --- legs: dark trousers, soft wrapped boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = kh.leg(b, name, h, 0.15, role="trim", boot=BOOT, sole=SOLE, cuff=WRAP, knee=0.5,
                                 boot_top=0.32, bulk=0.9, sole_ridges=False)
        for k in range(4):
            y = -0.66 - k * 0.04
            b.add(vm.band(-0.011, 0.011, 0.077, 0.08, 2.3, 0.01), WRAP, shin, at=name,
                  local=tr(0, y + 0.011, 0) @ rot(z=6 if k % 2 else -6))

    # --- tunic: long, belted, split skirt over the thighs.
    thigh_l = b.bone("leg_l", "thigh")
    thigh_r = b.bone("leg_r", "thigh")

    def skirt_rule(co):
        up = vm.smoothstep(0.05, 0.2, co[1])
        low = 1.0 - up
        legs = vm.smoothstep(0.0, -0.4, co[1]) * 0.6
        s_l = vm.smoothstep(-0.12, 0.12, co[0])
        return {torso: up, hips: low * (1.0 - legs), thigh_l: low * legs * s_l, thigh_r: low * legs * (1.0 - s_l)}
    rings = [(-0.42, 0.24, 0.18, 2.4), (-0.2, 0.22, 0.16, 2.4), (0.0, 0.2, 0.14, 2.6), (0.15, 0.185, 0.13, 2.8),
             (0.3, 0.19, 0.135, 2.8), (0.45, 0.21, 0.14, 3.0), (0.56, 0.225, 0.145, 3.2), (0.6, 0.21, 0.135, 3.0),
             (0.63, 0.13, 0.1, 2.4)]
    sec = kh.Section(rings)
    b.add(kh.loft(rings, 32, cap0=None, cap1=0.15), "hull+ink", skirt_rule, at="torso")
    b.add(vm.band(-0.44, -0.4, 0.244, 0.184, 2.4, 0.016), DARK, skirt_rule, at="torso")
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.012, 0.36, 0.03, 0.3), DARK, skirt_rule, at="torso", local=tr(0.0, -0.24, 0.14 * sx))
    b.add(kh.belt(sec, 0.28, 0.32), "team", vm.split(torso, hips, 0.2, 0.14), at="torso")
    b.add(vm.rbox(0.07, 0.06, 0.025, 0.3), "tint", torso, at="torso", local=kh.on(sec, 0.0, 0.3, 0.026), ao=False)
    pts, nrm = sec.strap((0.17, 0.66), (-0.14, 0.33), 10, lift=0.012)
    b.add(vm.ribbon(pts, nrm, 0.045, 0.014), DARK, torso, at="torso")
    for k in (3, 6):
        b.add(vm.rbox(0.035, 0.05, 0.03, 0.3), "trim", torso, at="torso", local=tr(*pts[k]))
    # Layered mantle over the shoulders.
    for k, (y0, r) in enumerate(((0.67, 0.0), (0.6, 0.02))):
        mantle = [(y0, 0.13 + r, 0.11 + r, 2.2), (y0 - 0.07, 0.24 + r, 0.17 + r, 2.4), (y0 - 0.16, 0.28 + r, 0.19 + r, 2.4)]
        b.add(kh.loft(mantle, 32, cap0=None, cap1=None), "hull+ink", torso, at="torso")
        b.add(vm.band(y0 - 0.175, y0 - 0.155, 0.285 + r, 0.195 + r, 2.4, 0.012), DARK, torso, at="torso")

    # --- arms: wrapped sleeves, gloves.
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        upper, fore, er, hy = kh.arm(b, name, hand, 0.11, role="hull+ink", glove=BOOT, cuff=None, bulk=0.95,
                                     straight=True)
        for k in range(5):
            y = hy + 0.08 + k * 0.045
            b.add(vm.band(-0.012, 0.012, 0.056, 0.056, 2.2, 0.01), WRAP, fore, at=name,
                  local=tr(0, y + 0.012, 0) @ rot(z=7 if k % 2 else -7))

    # --- the deep cowl, dark face, eyes.
    cowl = [(-0.16, 0.2, 0.19, 2.2, 0.0, 0.0), (-0.02, 0.185, 0.18, 2.2, 0.0, -0.01), (0.12, 0.15, 0.15, 2.2, 0.0, -0.03),
            (0.22, 0.09, 0.09, 2.0, 0.0, -0.06), (0.3, 0.03, 0.03, 2.0, 0.0, -0.09)]
    b.add(kh.loft(cowl, 26, cap0=None, cap1=0.3), "hull+ink", head, at="head", local=tr(0, 0.04, -0.055) @ rot(x=-6))
    b.add(vm.sphere_patch(0.148, -55, 55, -55, 40, 16, 8, ry=0.16, rz=0.15, center=(0, -0.03, 0.035)), FACE, head, at="head",
          ao=False)
    b.add(vm.tube(kh.rim_loop(0.17, 58, 48, cy=-0.03, ry=0.18, rz=0.17), 0.026, 8), "hull", head, at="head",
          local=tr(0, 0, 0.012))
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.026, 0.02, 0.014, 10, 6), "core", head, at="head", local=tr(0.05 * sx, -0.03, 0.188),
              ao=False)

    # --- dish antenna: braced mast, ribbed dish, glowing feed.
    b.add(vm.cylinder(0.028, 0.024, 0.22, 10, 0.005), "trim+ink", torso, at="torso", local=tr(-0.22, 0.71, 0))
    b.add(vm.tube([(-0.12, 0.7, 0.05), (-0.2, 0.78, 0.01)], 0.01, 6), "trim", torso, at="torso")
    b.add(vm.cylinder(0.045, 0.04, 0.05, 12, 0.008), "trim", torso, at="torso", local=tr(-0.22, 0.69, 0))
    place = tr(0, 0.02, 0.04) @ rot(x=70)
    prof = [(0.03, 0.0), (0.09, 0.008), (0.15, 0.022), (0.2, 0.042)]
    b.add(kh.loft([(y - 0.012, r + 0.004, r + 0.004, 2.0) for r, y in prof], 24, cap0=0.0, cap1=None), "hull+ink", dish,
          at="_dish", local=place)
    face = kh.loft([(y + 0.002, r - 0.004, r - 0.004, 2.0) for r, y in prof], 24, cap0=None, cap1=None)
    if sum(f.normal.y for f in face.faces) < 0:
        vm.bmesh.ops.reverse_faces(face, faces=face.faces)
    b.add(face, "rgb:5E7A78", dish, at="_dish", local=place)
    b.add(vm.torus(0.202, 0.01, 32, 6), "trim", dish, at="_dish", local=place @ tr(0, 0.043, 0))
    for k in range(3):
        leg = [(0.0, 0.11, 0.0), (0.12, 0.02, 0.0)]
        b.add(vm.tube(leg, 0.006, 5), "trim", dish, at="_dish", local=place @ rot(y=120 * k))
    b.add(vm.ellipsoid(0.035, 0.035, 0.035, 10, 8), "var:_dish_mat", dish, at="_dish", local=tr(0, 0.04, 0.12), ao=False)

    # --- ragged cape strips, each on its own pivot, with glowing tips.
    for i in range(5):
        name = "_cape[%d]" % i
        cb = b.bone(name)
        length = 0.95 - (i % 2) * 0.18
        b.add(strip(length, 0.1, i), "hull+ink", cb, at=name, local=tr(0, 0.0, 0))
        b.add(vm.rbox(0.03, 0.05, 0.028, 0.4), "tint", cb, at=name, local=tr(0, -length * 0.92, 0), ao=False)
    b.add(vm.rbox(0.42, 0.05, 0.04, 0.4), DARK + "+ink", torso, at="torso", local=tr(0, 0.69, -0.15))
