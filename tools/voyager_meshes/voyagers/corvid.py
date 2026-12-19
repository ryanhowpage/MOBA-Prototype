"""Corvid, Assassin (Kestrel recon): a slim pilot armored in her own drones.

A lean recon suit with dark joints and side panels; the chest and belly
covered in overlapping drone shells, each a small sculpted drone with a
rim, two vent slots and a team-lit eye in a lens ring (they drift off on
Scatter and the death); thigh shells and shin guards; a narrow helmet with
a long face plate, the visor slit and a crest of three folded scout drones
running back over the crown; two folded drone wings on the back with vent
ribs; gloves. The coral forearm blades stay as they are (they flick out).
"""

import vm
from vm import Vector, rot, tr
from voyagers import kestrel_kit as kk

HIP = 0.9
DARK = "rgb:1B2324"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    kk.keep_paths(b, b.path("_blades[0]"), b.path("_blades[1]"))

    # --- legs: suit legs, dark knees, thigh shells, shin guards, boots.
    lg = kk.legs(b, HIP, 0.14, role="hull+ink", boot="trim+ink", bulk=1.0, boot_top=0.3, knee_pad=DARK)
    for name, (thigh, shin, knee) in lg.items():
        shell = vm.subdivide(vm.rbox(0.15, 0.2, 0.05, 0.4, 2), 1)
        b.add(vm.deform(shell, lambda co: co + Vector((0, 0, -2.0 * co.x * co.x))), "hull+ink", thigh, at=name,
              local=tr(0, -0.2, 0.075) @ rot(x=-8))
        b.add(vm.rbox(0.1, 0.012, 0.02, 0.3), DARK, thigh, at=name, local=tr(0, -0.2, 0.1) @ rot(x=-8))
        guard = vm.sphere_patch(0.08, -60, 60, -60, 60, 12, 8, ry=0.16, rz=0.08)
        b.add(guard, "hull+ink", shin, at=name, local=tr(0, -0.64, 0.0))

    # --- pelvis and torso: slim, dark side panels.
    b.add(vm.loft([(-0.11, 0.14, 0.1, 2.6), (0.0, 0.165, 0.12, 2.8), (0.1, 0.165, 0.12, 2.8)], 22, cap0=0.4, cap1=None),
          DARK + "+ink", hips, at="hips")
    rings = [(0.06, 0.16, 0.115, 2.8), (0.2, 0.162, 0.115, 2.8), (0.38, 0.18, 0.122, 3.0), (0.54, 0.19, 0.128, 3.0),
             (0.62, 0.18, 0.12, 2.8), (0.68, 0.12, 0.09, 2.4)]
    body = vm.split(torso, hips, 0.1, 0.14)
    b.add(vm.loft(rings, 26, cap0=None, cap1=0.35), "hull+ink", body, at="torso")
    for sx in (-1.0, 1.0):
        kk.strap(b, rings, (0.17 * sx, 0.6), (0.15 * sx, 0.1), DARK, body, "torso", width=0.06, thick=0.012, lift=0.002)
    b.add(vm.band(0.0, 0.06, 0.168, 0.124, 2.8, 0.02), "team", vm.split(torso, hips, 0.05, 0.1), at="torso")
    # Back plate.
    kk.plate(b, rings, 0.0, 0.4, 0.22, 0.3, "hull+ink", torso, "torso", depth=0.03, back=True)

    # --- drone shells: each a small drone riding its own node.
    for i in range(8):
        name = "_shells[%d]" % i
        sb = b.bone(name)
        shell = vm.subdivide(vm.rbox(0.125, 0.1, 0.05, 0.45, 2), 1)
        b.add(vm.deform(shell, lambda co: co + Vector((0, 0, -1.6 * co.x * co.x))), "hull+ink", sb, at=name)
        b.add(vm.torus(0.022, 0.006, 14, 5), DARK, sb, at=name, local=tr(0, 0.006, 0.028) @ rot(x=90))
        b.add(vm.ellipsoid(0.016, 0.016, 0.01, 10, 6), "var:_eye_mats[%d]" % i, sb, at=name, local=tr(0, 0.006, 0.03),
              ao=False)
        for sx in (-0.042, 0.042):
            b.add(vm.rbox(0.022, 0.006, 0.012, 0.3), DARK, sb, at=name, local=tr(sx, -0.025, 0.024))
        # Little folded rotor arms at the sides.
        for sx in (-1.0, 1.0):
            b.add(vm.rbox(0.025, 0.014, 0.03, 0.3), "trim", sb, at=name, local=tr(0.07 * sx, 0.025, 0.0))

    # --- folded drone wings on the back.
    for sx in (-1.0, 1.0):
        wing = vm.slab([(0.0, 0.25), (0.06, 0.22), (0.1, -0.1), (0.04, -0.25), (-0.03, -0.18), (-0.04, 0.1)], 0.035, 0.01)
        place = tr(0.12 * sx, 0.4, -0.2) @ rot(z=25 * sx) @ rot(x=-20) @ rot(y=90)
        b.add(wing, "hull+ink", torso, at="torso", local=place)
        for k in range(3):
            b.add(vm.rbox(0.008, 0.02, 0.2, 0.3), DARK, torso, at="torso",
                  local=place @ tr(0.0 + k * 0.03 - 0.02, 0.0, 0.019) @ rot(x=90) @ rot(z=0))
        b.add(vm.cylinder(0.03, 0.03, 0.03, 12, 0.006), "trim", torso, at="torso", local=place @ tr(0.0, 0.2, 0.0) @ rot(x=90))

    # --- arms: slim sleeves, dark elbows, shoulder shells, gloves.
    def shoulder(b, name, side, upper):
        b.add(vm.sphere_patch(0.075, -180, 180, 10, 90, 20, 5, ry=0.06, rz=0.08), "hull+ink", upper, at=name,
              local=tr(0.01 * side, 0.01, 0))
        b.add(vm.ellipsoid(0.012, 0.012, 0.008, 8, 6), "team", upper, at=name, local=tr(0.07 * side, 0.03, 0.03), ao=False)
    # Rigid arms: the kept coral blades ride the arm nodes, so the sheaths must too.
    arms = kk.sleeves(b, 0.58, 0.11, role="hull+ink", bulk=1.0, cuff="trim", cuff_at=0.82, shoulder=shoulder,
                      rigid=True)
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        up, fore, el, side = arms[name]
        b.add(vm.torus(0.058, 0.014, 18, 6), DARK, el, at=name, local=tr(0, -0.28, 0))
        # Forearm sheath the blade slides out of.
        b.add(vm.rbox(0.05, 0.2, 0.05, 0.35), "trim+ink", fore, at=name, local=tr(0, -0.4, 0.06))
        kk.glove(b, name, hand, fore, side, role="trim+ink", size=0.95)

    # --- helmet: narrow, long face plate, visor slit, drone crest.
    hel = vm.ellipsoid(0.15, 0.175, 0.185, 26, 14)
    b.add(hel, "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.158, -55, 55, -45, -8, 18, 5, ry=0.18, rz=0.193), DARK, head, at="head")
    b.add(vm.sphere_patch(0.16, -42, 42, -1, 6, 16, 2, ry=0.18, rz=0.195), "var:_visor_mat", head, at="head", ao=False)
    b.add(vm.torus(0.12, 0.024, 24, 8, 0.8), DARK, head, at="head", local=tr(0, -0.14, 0))
    for i in range(3):
        place = tr(0, 0.18 + i * 0.03, -0.04 - i * 0.07) @ rot(x=-20 - i * 10)
        drone = vm.slab([(-0.035, -0.07), (0.035, -0.07), (0.05, 0.02), (0.0, 0.075), (-0.05, 0.02)], 0.035, 0.01)
        b.add(drone, "hull+ink", head, at="head", local=place @ rot(x=90))
        b.add(vm.ellipsoid(0.008, 0.008, 0.008, 6, 6), "team", head, at="head", local=place @ tr(0, 0.02, 0.05), ao=False)
