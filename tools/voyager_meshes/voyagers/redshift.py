"""Redshift, Assassin (Drifters): a courier who once outran light.

Lean and light, in a close-fitting charcoal suit (carbon weave) with ember
orange panels on the chest, thighs and shins, and two glowing pink stripes
down the chest and each leg. A swept racing helmet with a tail fin, cheek
guards and the bright visor; small swept shoulder fins like a racing hull;
the team band at the waist; running shoes with ember heel counters; fist
guards on both hands, and the blade of light jutting forward from the right
fist. The long tint scarf (a collar and five streaming links) and the two
afterimages stay where the model animates them.
"""

import math

import vm
import vm_figure as F
from vm import Vector, rot, tr


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    scarf = b.bone("_scarf")
    for g in ("1", "2"):
        for k in range(3):
            b.keep_part("%s/%d" % (g, k))

    # --- legs: suit, ember thigh and shin panels, stripes, running shoes.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        th, sh, knee = F.leg(b, name, 1.0, 0.12, role="hull+ink", boot="trim+ink", boot_top=0.16, toe=1.2,
                             thigh=0.95, shin=0.9)
        thigh_plate = vm.sphere_patch(0.082, -70, 70, -65, 65, 12, 8, ry=0.13, rz=0.086)
        b.add(thigh_plate, "paint2", th, at=name, local=tr(0, -0.24, 0.006))
        shin_plate = vm.sphere_patch(0.07, -70, 70, -65, 65, 12, 8, ry=0.13, rz=0.078)
        b.add(shin_plate, "paint2", sh, at=name, local=tr(0, -0.72, 0.008))
        # Stripe down the outside of the leg (rides thigh then shin).
        x = 0.066 * side
        for bone_, y0, y1 in ((th, -0.03, -0.44), (sh, -0.52, -0.86)):
            pts = [Vector((x, vm.lerp(y0, y1, k / 4.0), 0.0)) for k in range(5)]
            b.add(vm.ribbon(pts, [Vector((side, 0, 0))] * 5, 0.026, 0.012), "var:_stripe_mat", bone_, at=name, ao=False)
        b.add(vm.sphere_patch(0.072, 120, 240, -80, 10, 10, 6, ry=0.06, rz=0.1, center=(0, -0.96, 0.03)), "paint2", sh,
              at=name)

    # --- torso: lean suit, ember chest panel, stripes, team band.
    body = F.Section([(0.0, 0.14, 0.1, 2.6), (0.12, 0.14, 0.098, 2.7), (0.26, 0.15, 0.1, 2.8),
                      (0.44, 0.175, 0.114, 3.0), (0.56, 0.175, 0.112, 3.0), (0.64, 0.14, 0.095, 2.7)])
    rule = vm.split(torso, hips, 0.1, 0.12)
    b.add(body.loft(28, cap0=0.4, cap1=0.35), "hull+ink", rule, at="torso")
    b.add(vm.band(0.0, 0.05, 0.142, 0.102, 2.6, 0.03), "team", rule, at="torso")
    chest = vm.rbox(0.27, 0.22, 0.045, 0.35, 3)
    chest = vm.deform(chest, lambda co: Vector((co.x, co.y, co.z - 1.4 * co.x * co.x - (0.25 * co.y if co.y < 0 else 0.0))))
    b.add(chest, "paint2+ink", torso, at="torso", local=tr(0, 0.47, 0.112) @ rot(x=-5))
    for sx in (-1.0, 1.0):
        pts, nrm = body.strap(F.polyline((0.12 * sx, 0.56), (0.07 * sx, 0.07), 8), 0.03, lift=0.012)
        b.add(vm.ribbon(pts, nrm, 0.03, 0.012), "var:_stripe_mat", torso, at="torso", ao=False)
    # Shoulder fins swept back.
    for sx in (-1.0, 1.0):
        outline = [(0.0, 0.0), (0.2, -0.05), (0.26, 0.02), (0.08, 0.06)]
        if sx < 0:
            outline = [(-x, y) for x, y in reversed(outline)]
        fin = vm.slab(outline, 0.035, 0.01)
        b.add(fin, "hull+ink", torso, at="torso", local=tr(0.17 * sx, 0.62, -0.03) @ rot(y=-35 * sx, z=-12 * sx))
        b.add(vm.slab([(x * 0.6, y * 0.6 + 0.01) for x, y in outline], 0.04, 0.006), "paint2", torso, at="torso",
              local=tr(0.17 * sx, 0.62, -0.03) @ rot(y=-35 * sx, z=-12 * sx))

    # --- arms: suit sleeves, ember cuffs, armored fists.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        up, fore, elbow, hy = F.arm(b, name, hand, 0.09, side, role="hull+ink", glove="trim+ink", cuff="paint2")
        b.add(vm.ellipsoid(0.05, 0.04, 0.055, 14, 8), "trim+ink", fore, at=name, local=tr(0, hy - 0.035, 0.012))
    # The blade of light from the right fist (hand space: out along +Z).
    # Weighted to the right forearm (hand_r never moves on its own), so the
    # blade stays in the fist as the elbow bends.
    hand_r = fore
    # Matches the weapon pass: a broad light blade with a long point, over a
    # crossguard and grip.
    blade = vm.slab([(0.0, 0.04), (0.055, 0.08), (0.055, 0.64), (0.0, 0.87), (-0.055, 0.64), (-0.055, 0.08)], 0.024, 0.005)
    b.add(blade, "var:_blade_mat", hand_r, at="hand_r", local=tr(0, -0.05, 0.0) @ rot(x=90), ao=False)
    b.add(vm.rbox(0.22, 0.05, 0.05, 0.3), "trim+ink", hand_r, at="hand_r", local=tr(0, -0.05, 0.08))
    b.add(vm.rbox(0.09, 0.05, 0.06, 0.3), "trim+ink", hand_r, at="hand_r", local=tr(0, -0.05, 0.02))

    # --- helmet: swept shell, tail fin, cheek guards, visor.
    shell = [(-0.13, 0.11, 0.13, 2.2, 0.0, 0.0), (-0.05, 0.135, 0.16, 2.2, 0.0, -0.01), (0.05, 0.135, 0.165, 2.2, 0.0, -0.02),
             (0.12, 0.11, 0.15, 2.2, 0.0, -0.04)]
    b.add(vm.loft(shell, 26, cap0=0.4, cap1=0.6), "hull+ink", head, at="head")
    tail = vm.slab([(0.0, 0.0), (0.2, 0.0), (0.26, 0.06), (0.06, 0.08)], 0.03, 0.008)
    b.add(tail, "paint2+ink", head, at="head", local=tr(0, 0.1, -0.07) @ rot(y=90) @ rot(z=-8))
    b.add(vm.sphere_patch(0.142, -55, 55, -8, 10, 18, 3, ry=0.15, rz=0.172, center=(0, 0.02, -0.01)), "var:_visor_mat",
          head, at="head", ao=False)
    for sx in (-1.0, 1.0):
        guard = vm.sphere_patch(0.15, 40 * sx - 30, 40 * sx + 30, -55, -10, 8, 6, ry=0.15, rz=0.17, center=(0, 0.0, -0.01))
        b.add(guard, "paint2", head, at="head")

    # --- scarf: the collar and five links (each its own pivot).
    b.add(vm.cylinder(0.14, 0.15, 0.09, 24, 0.02), "tint+ink", scarf, at="_scarf", local=tr(0, -0.045, 0.1))
    for i in range(5):
        name = "_scarf_links[%d]" % i
        link = b.bone(name)
        w = 0.13 - i * 0.016
        pts = [Vector((0.0, 0.0, 0.02 - 0.2 * t)) for t in (0.0, 0.5, 1.0)]
        b.add(vm.ribbon(pts, [Vector((0, 1, 0))] * 3, w, 0.02, [w, w * 0.96, w * 0.92]), "tint+ink", link, at=name,
              ao=False)
        if i == 4:
            for k in range(3):
                x = (-0.03 + k * 0.03)
                b.add(vm.tube([(x, 0.0, -0.18), (x, -0.005, -0.25)], 0.008, 5), "paint2", link, at=name)
