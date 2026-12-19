"""Accretor, Tank (Kestrel haulers): a squat debris hauler.

A heavy barrel frame with a black gravity core set deep in the chest behind
a glowing copper ring and a bezel; the team belt; flaring shoulder plates
with glowing edges (they flare on Dense); a low armored head sunk between
them with a slit visor under a brim; a back hopper heaped with scrap;
plated shins and heavy boots; scoop hands with glowing lips and three thick
claws. The rubble disk is real rubble: lumpy rocks, each riding its own
node, on a glowing ring and a dark outer rail.
"""

import math

import vm
from vm import rot, tr
from voyagers import kestrel_kit as kk

HIP = 0.86
ROCK = "rgb:847037"
VOID = "rgb:0B0B10"
DARK = "rgb:262A33"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    core = b.bone("_core_ring")

    # --- legs: thick, shin plates, wide boots.
    lg = kk.legs(b, HIP, 0.23, role="hull+ink", boot="trim+ink", bulk=1.08, boot_top=0.28, toe=1.08)
    for name, (thigh, shin, knee) in lg.items():
        # Shin plate: a curved shell with a ridge and bolts.
        b.add(vm.sphere_patch(0.135, -65, 65, -55, 55, 14, 8, ry=0.17, rz=0.135), "trim+ink", shin, at=name,
              local=tr(0, -0.6, 0.0))
        b.add(vm.rbox(0.03, 0.22, 0.03, 0.4), "hull", shin, at=name, local=tr(0, -0.6, 0.137))
        for sx in (-0.07, 0.07):
            b.add(vm.ellipsoid(0.014, 0.014, 0.009, 8, 6), "accent", shin, at=name, local=tr(sx, -0.5, 0.118))
        b.add(vm.ellipsoid(0.1, 0.09, 0.05, 14, 8), "trim+ink", knee, at=name, local=tr(0, -0.43, 0.115))
        b.add(vm.band(-0.2, -0.16, 0.13, 0.135, 2.6, 0.014), DARK, thigh, at=name)

    # --- pelvis.
    b.add(vm.loft([(-0.13, 0.27, 0.2, 2.8), (0.0, 0.32, 0.23, 3.0), (0.12, 0.33, 0.235, 3.0)], 26, cap0=0.4, cap1=None),
          "trim+ink", hips, at="hips")

    # --- torso: a wide barrel.
    rings = [(0.06, 0.31, 0.22, 3.0), (0.2, 0.34, 0.235, 3.2), (0.4, 0.37, 0.25, 3.4), (0.6, 0.375, 0.25, 3.4),
             (0.7, 0.34, 0.225, 3.2), (0.76, 0.22, 0.16, 2.8)]
    body = vm.split(torso, hips, 0.12, 0.14)
    b.add(vm.loft(rings, 32, cap0=None, cap1=0.12), "hull+ink", body, at="torso")
    # Team belt.
    b.add(vm.band(0.21, 0.27, 0.352, 0.248, 3.2, 0.035), "team", body, at="torso")
    # Gravity core: a black sphere deep in a bezel, the copper ring round it.
    b.add(vm.cylinder(0.25, 0.23, 0.07, 32, 0.015), "trim+ink", torso, at="torso", local=tr(0, 0.5, 0.2) @ rot(x=90))
    b.add(vm.ellipsoid(0.19, 0.19, 0.12, 24, 12), VOID, torso, at="torso", local=tr(0, 0.5, 0.25), ao=False)
    b.add(vm.torus(0.225, 0.026, 40, 8), "var:_core_mat", core, at="_core_ring", ao=False)
    for k in range(8):
        a = 2.0 * math.pi * k / 8
        b.add(vm.ellipsoid(0.016, 0.016, 0.01, 8, 6), "accent", torso, at="torso",
              local=tr(0.262 * math.sin(a), 0.5 + 0.262 * math.cos(a), 0.235))
    # Abdomen plates and side vents.
    for sx in (-1.0, 1.0):
        for k in range(3):
            kk.plate(b, rings, 0.3 * sx, 0.36 + k * 0.08, 0.05, 0.035, DARK, body, "torso", depth=0.02)
    # Back hopper heaped with scrap.
    b.add(vm.rbox(0.52, 0.38, 0.22, 0.2, 3), "trim+ink", torso, at="torso", local=tr(0, 0.5, -0.3) @ rot(x=-8))
    b.add(vm.rbox(0.54, 0.04, 0.24, 0.3), "hull", torso, at="torso", local=tr(0, 0.69, -0.33) @ rot(x=-8))
    for i in range(6):
        x = -0.2 + i * 0.08
        r = 0.05 + (i % 3) * 0.015
        b.add(kk.rock(r, i + 3), ROCK + "+ink", torso, at="torso", local=tr(x, 0.71 + (i % 2) * 0.03, -0.32 + (i % 3 - 1) * 0.05))
    for sx in (-0.2, 0.2):
        b.add(vm.rbox(0.04, 0.3, 0.04, 0.4), DARK, torso, at="torso", local=tr(sx, 0.5, -0.42) @ rot(x=-8))

    # --- shoulder plates (they flare on Dense): curved, layered, glowing edge.
    for i, s in ((0, -1.0), (1, 1.0)):
        name = "_plates[%d]" % i
        pl = b.bone(name)
        place = tr(0.07 * s, 0.0, 0.0) @ rot(z=-18 * s)
        curve = (lambda co: co + vm.Vector((0, -1.1 * co.x * co.x - 0.5 * co.z * co.z, 0)))
        slab = vm.deform(vm.subdivide(vm.rbox(0.3, 0.085, 0.44, 0.35, 2), 1), curve)
        b.add(slab, "hull+ink", pl, at=name, local=place)
        top = vm.deform(vm.subdivide(vm.rbox(0.24, 0.03, 0.38, 0.4, 2), 1), curve)
        b.add(top, "tint", pl, at=name, local=place @ tr(0, 0.05, 0), ao=False)
        for z in (-0.17, 0.17):
            b.add(vm.ellipsoid(0.016, 0.012, 0.016, 8, 6), "accent", pl, at=name,
                  local=place @ tr(0.13 * s, 0.03 - 1.1 * 0.017 - 0.5 * z * z, z))
        # A lower lame under the plate.
        b.add(vm.deform(vm.rbox(0.26, 0.05, 0.4, 0.35, 2), curve), "trim+ink", pl, at=name,
              local=place @ tr(0.03 * s, -0.07, 0))

    # --- arms: thick sleeves, scoop hands.
    arms = kk.sleeves(b, 0.62, 0.19, role="hull+ink", bulk=1.0, cuff=DARK, cuff_at=0.8)
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        up, fore, el, side = arms[name]
        # Scoop: a heavy fist shell, a glowing lip, three claws curling forward.
        b.add(vm.rbox(0.27, 0.22, 0.27, 0.3, 3), "trim+ink", fore, at=hand, local=tr(0, -0.06, 0.02))
        b.add(vm.rbox(0.29, 0.045, 0.29, 0.4), "tint", fore, at=hand, local=tr(0, -0.18, 0.03), ao=False)
        b.add(vm.rbox(0.2, 0.08, 0.04, 0.3), "hull", fore, at=hand, local=tr(0, -0.02, 0.155))
        for f in range(3):
            x = -0.09 + f * 0.09
            claw = [(0.0, 0.032, 0.034, 2.4), (-0.06, 0.03, 0.032, 2.4), (-0.11, 0.022, 0.026, 2.4)]
            b.add(vm.loft(claw, 10, cap0=0.4, cap1=0.9), "hull+ink+metal", fore, at=hand,
                  local=tr(x, -0.17, 0.11) @ rot(x=35))

    # --- head: low, armored, slit visor under a brim.
    # (Raised off the head node so it clears the barrel's shoulders.)
    up = tr(0, 0.05, 0)
    hel = [(-0.12, 0.15, 0.14, 3.2), (-0.04, 0.16, 0.15, 3.4), (0.06, 0.15, 0.14, 3.2), (0.08, 0.12, 0.12, 3.0)]
    b.add(vm.loft(hel, 24, cap0=0.2, cap1=0.3), "hull+ink", head, at="head", local=up @ tr(0, 0, 0.02))
    b.add(vm.rbox(0.36, 0.05, 0.33, 0.4), "trim+ink", head, at="head", local=up @ tr(0, 0.1, 0.01))
    b.add(vm.rbox(0.24, 0.045, 0.04, 0.4), "core", head, at="head", local=up @ tr(0, 0.0, 0.168), ao=False)
    b.add(vm.rbox(0.3, 0.02, 0.05, 0.3), DARK, head, at="head", local=up @ tr(0, -0.035, 0.16))

    # --- the rubble disk: a glowing inner ring, a dark outer rail, rocks.
    disk = b.bone("_disk")
    b.add(vm.torus(0.785, 0.03, 72, 8, 0.6), "tint", disk, at="_disk", ao=False)
    b.add(vm.torus(0.945, 0.018, 72, 6, 0.6), "trim+metal", disk, at="_disk")
    for i in range(12):
        name = "_rocks[%d]" % i
        n = b.node(b.path(name))
        sx, sy, sz = n["aabb"][3:6]
        role = "tint" if n.get("role") == "tint" else ROCK + "+ink"
        b.add(kk.rock(1.0, i, squash=(sx * 0.62, sy * 0.62, sz * 0.62), segs=10, rings=7), role, b.bone(name), at=name,
              ao=False)
