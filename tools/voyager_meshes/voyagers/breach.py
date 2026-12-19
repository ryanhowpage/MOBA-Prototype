"""Breach, Engage (Kestrel boarding crew): a hunched juggernaut in boarding
armor.

A barrel chest under a heavy gorget, the helmet sunk low and forward
between layered pauldrons, a T-shaped visor; the glowing chest vent in a
riveted grille; the team belt with a buckle plate; armored thighs and shin
greaves in the second paint over a dark undersuit, heavy boots. On the left
forearm the breaching ram: a riveted barrel clamped to the arm, three
coral charge rings and a flat striking head with a reinforced rim; the right
hand a heavy gauntlet.
"""

import math

import vm
from vm import rot, tr
from voyagers import kestrel_kit as kk

HIP = 0.9
DARK = "rgb:2A2B30"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    ram = b.bone("_ram")

    # --- legs: dark undersuit, armored thigh shells and shin greaves.
    lg = kk.legs(b, HIP, 0.22, role="hull+ink", boot="trim+ink", bulk=1.08, boot_top=0.3, toe=1.05)
    for name, (thigh, shin, knee) in lg.items():
        shell = [(0.02, 0.128, 0.13, 2.6, 0.0, 0.012), (-0.1, 0.132, 0.134, 2.6, 0.0, 0.016),
                 (-0.3, 0.118, 0.12, 2.6, 0.0, 0.014), (-0.38, 0.11, 0.112, 2.6, 0.0, 0.012)]
        b.add(vm.loft(shell, 18, cap0=0.25, cap1=0.2), "paint2+ink", thigh, at=name)
        b.add(vm.band(-0.16, -0.13, 0.135, 0.137, 2.6, 0.012, cz=0.016), DARK, thigh, at=name)
        # Knee cop.
        b.add(vm.ellipsoid(0.085, 0.09, 0.05, 14, 8), "trim+ink", knee, at=name, local=tr(0, -0.45, 0.105))
        # Shin greave: front shell over the undersuit.
        greave = vm.sphere_patch(0.118, -70, 70, -60, 60, 14, 8, ry=0.2, rz=0.118, center=(0, 0, 0))
        b.add(greave, "paint2+ink", shin, at=name, local=tr(0, -0.63, 0.008))
        for y in (-0.56, -0.7):
            b.add(vm.ellipsoid(0.012, 0.012, 0.008, 8, 6), "accent", shin, at=name, local=tr(0.0, y, 0.122))

    # --- pelvis: armored hip skirt plates over the undersuit.
    b.add(vm.loft([(-0.12, 0.25, 0.18, 2.8), (0.0, 0.3, 0.22, 3.0), (0.12, 0.31, 0.23, 3.0)], 24, cap0=0.4, cap1=None),
          "hull+ink", hips, at="hips")
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.2, 0.2, 0.05, 0.3), "trim+ink", hips, at="hips",
              local=tr(0.2 * sx, -0.06, 0.15) @ rot(x=-10, z=8 * sx, y=25 * sx))

    # --- torso: barrel chest, hunched forward.
    rings = [(0.06, 0.29, 0.21, 3.0), (0.2, 0.31, 0.22, 3.0), (0.38, 0.36, 0.245, 3.2), (0.56, 0.385, 0.255, 3.4),
             (0.68, 0.37, 0.245, 3.2), (0.76, 0.3, 0.2, 2.8)]
    body = vm.split(torso, hips, 0.12, 0.14)
    b.add(vm.loft(rings, 32, cap0=None, cap1=0.35), "hull+ink", body, at="torso")
    # Chest plate: a raised breastplate.
    chest = [(0.4, 0.3, 0.05, 3.0, 0.0, 0.215), (0.5, 0.33, 0.06, 3.0, 0.0, 0.225), (0.62, 0.32, 0.06, 3.0, 0.0, 0.222),
             (0.7, 0.27, 0.05, 3.0, 0.0, 0.2)]
    b.add(vm.loft(chest, 24, cap0=0.3, cap1=0.3), "hull+ink", torso, at="torso")
    b.add(vm.loft([(0.7, 0.275, 0.05, 3.0, 0.0, 0.205), (0.72, 0.265, 0.05, 3.0, 0.0, 0.2)], 24, cap0=0.0, cap1=0.0), "paint2", torso, at="torso")
    # Vent grille in the breastplate: dark frame, glowing slats, rivets.
    b.add(vm.rbox(0.3, 0.17, 0.05, 0.25), DARK + "+ink", torso, at="torso", local=tr(0, 0.55, 0.275))
    for i in range(4):
        b.add(vm.rbox(0.25, 0.022, 0.03, 0.4), "var:_vent_mat", torso, at="torso", local=tr(0, 0.495 + i * 0.038, 0.292),
              ao=False)
    for sx in (-0.135, 0.135):
        for y in (0.485, 0.615):
            b.add(vm.ellipsoid(0.013, 0.013, 0.008, 8, 6), "accent", torso, at="torso", local=tr(sx, y, 0.302))
    # Team belt with a heavy buckle plate.
    b.add(vm.band(0.33, 0.395, 0.372, 0.262, 3.2, 0.04), "team", body, at="torso")
    b.add(vm.rbox(0.13, 0.09, 0.04, 0.3), "trim+ink", torso, at="torso", local=tr(0, 0.362, 0.268))
    # Abdomen plates under the chest.
    for i, y in enumerate((0.25, 0.15)):
        kk.plate(b, rings, 0.0, y, 0.34 - i * 0.04, 0.08, "trim", body, "torso", depth=0.03)
    # Gorget / back hump: the head sinks into it.
    gorget = [(0.66, 0.3, 0.22, 3.0, 0.0, -0.03), (0.8, 0.27, 0.2, 3.0, 0.0, -0.02), (0.9, 0.2, 0.16, 2.8, 0.0, 0.0)]
    b.add(vm.loft(gorget, 28, cap0=None, cap1=0.3), "trim+ink", torso, at="torso")
    # Back: a boarding pack with handles.
    b.add(vm.rbox(0.44, 0.36, 0.14, 0.3, 3), "hull+ink", torso, at="torso", local=tr(0, 0.5, -0.27))
    for sx in (-0.13, 0.13):
        b.add(vm.cylinder(0.045, 0.045, 0.3, 12, 0.01), "paint2", torso, at="torso", local=tr(sx, 0.35, -0.35))
    b.add(vm.tube([(-0.15, 0.62, -0.36), (-0.15, 0.7, -0.38), (0.15, 0.7, -0.38), (0.15, 0.62, -0.36)], 0.016, 8),
          DARK, torso, at="torso")

    # --- arms: armored sleeves with layered pauldrons.
    def pauldron(b, name, side, upper):
        for k, (dy, r, rz) in enumerate(((0.07, 0.19, 0.26), (-0.03, 0.17, 0.24), (-0.12, 0.15, 0.21))):
            dome = vm.sphere_patch(r, -180, 180, -5, 90, 24, 7, ry=r * 0.9, rz=rz, center=(0, 0, 0))
            role = "hull+ink" if k == 0 else "paint2+ink"
            b.add(dome, role, upper, at=name, local=tr(0.04 * side, dy, 0) @ rot(z=-18 * side))
        b.add(vm.torus(0.19, 0.016, 28, 6), "trim", upper, at=name, local=tr(0.04 * side, 0.07, 0) @ rot(z=-18 * side))
    arms = kk.sleeves(b, 0.62, 0.2, role="hull+ink", bulk=1.05, cuff=None, shoulder=pauldron)
    # Right: a heavy gauntlet. Left: the ram's clamp hides the hand.
    upper_r, fore_r, elbow_r, side_r = arms["arm_r"]
    b.add(vm.band(-0.56, -0.44, 0.115, 0.115, 2.6, 0.03), "trim+ink", fore_r, at="arm_r")
    kk.glove(b, "arm_r", "hand_r", fore_r, side_r, role="trim+ink", size=1.55)
    upper_l, fore_l, elbow_l, side_l = arms["arm_l"]
    b.add(vm.band(-0.6, -0.42, 0.12, 0.12, 2.6, 0.03), "trim+ink", fore_l, at="arm_l")

    # --- helmet: rounded, heavy, a brow ridge and the T visor.
    hel = [(-0.13, 0.14, 0.15, 2.8), (-0.04, 0.16, 0.17, 3.0), (0.06, 0.155, 0.165, 3.0), (0.13, 0.12, 0.13, 2.6)]
    b.add(vm.loft(hel, 24, cap0=0.2, cap1=0.5), "hull+ink", head, at="head")
    b.add(vm.loft([(0.03, 0.15, 0.05, 3.0, 0.0, 0.135), (0.07, 0.16, 0.055, 3.0, 0.0, 0.14)], 20, cap0=0.4, cap1=0.4),
          "trim+ink", head, at="head")
    b.add(vm.rbox(0.22, 0.04, 0.04, 0.4), "core", head, at="head", local=tr(0, 0.02, 0.165), ao=False)
    b.add(vm.rbox(0.045, 0.12, 0.04, 0.4), "core", head, at="head", local=tr(0, -0.035, 0.165), ao=False)
    # Cheek guards and a crest.
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.05, 0.13, 0.12, 0.3), "trim+ink", head, at="head", local=tr(0.14 * sx, -0.05, 0.06) @ rot(y=20 * sx))
    b.add(vm.rbox(0.05, 0.05, 0.24, 0.4), "paint2+ink", head, at="head", local=tr(0, 0.14, -0.01))

    # --- the breaching ram (its axis runs along the ram's +Z).
    axis = rot(x=90)
    b.add(vm.cylinder(0.165, 0.165, 0.66, 24, 0.02), "hull+ink+metal", ram, at="_ram", local=tr(0, 0, -0.22) @ axis)
    # Panel bands and rivet rows down the barrel.
    for z in (-0.2, 0.32):
        b.add(vm.band(-0.025, 0.025, 0.178, 0.178, 2.0, 0.02, segs=28), "trim", ram, at="_ram", local=tr(0, 0, z) @ axis)
    for k in range(8):
        a = 2.0 * math.pi * k / 8
        for z in (-0.17, 0.37):
            b.add(vm.ellipsoid(0.012, 0.012, 0.012, 8, 6), "accent", ram, at="_ram",
                  local=tr(0.18 * math.sin(a), 0.18 * math.cos(a), z))
    # Charge rings (the coral glow).
    for i in range(3):
        b.add(vm.torus(0.178, 0.024, 28, 8), "var:_ring_mat", ram, at="_ram", local=tr(0, 0, -0.1 + i * 0.16) @ axis,
              ao=False)
    # Hazard chevrons near the striking head (second paint on dark).
    for k in range(12):
        a = 360.0 * k / 12
        b.add(vm.rbox(0.05, 0.02, 0.09, 0.3), "paint2" if k % 2 == 0 else DARK, ram, at="_ram",
              local=rot(z=a) @ tr(0, 0.172, 0.385) @ rot(y=35))
    # Striking head: a thick disc with a reinforced rim and a studded face.
    head_prof = [(0.44, 0.17, 0.17, 2.0), (0.46, 0.215, 0.215, 2.0), (0.53, 0.215, 0.215, 2.0), (0.55, 0.195, 0.195, 2.0)]
    hb = vm.loft(head_prof, 28, cap0=0.0, cap1=0.0)
    b.add(hb, "trim+ink", ram, at="_ram", local=axis)
    for k in range(6):
        a = 2.0 * math.pi * k / 6
        b.add(vm.cylinder(0.03, 0.022, 0.035, 10, 0.006), DARK, ram, at="_ram",
              local=tr(0.11 * math.sin(a), 0.11 * math.cos(a), 0.545) @ axis)
    b.add(vm.cylinder(0.045, 0.035, 0.04, 12, 0.008), DARK, ram, at="_ram", local=tr(0, 0, 0.545) @ axis)
    # Clamp brackets tying the ram to the forearm.
    for z in (-0.12, 0.12):
        b.add(vm.rbox(0.08, 0.2, 0.06, 0.3), DARK + "+ink", ram, at="_ram", local=tr(0, 0.17, z))
    # Back cap.
    b.add(vm.cylinder(0.14, 0.12, 0.06, 20, 0.012), "trim", ram, at="_ram", local=tr(0, 0, -0.28) @ axis)
