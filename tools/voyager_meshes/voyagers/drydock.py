"""Drydock, Warden (Kestrel shipwrights): a walking dry-dock gantry.

A boxy olive frame body with four yellow gantry beams up its corners (with
cross braces and bolted feet), hazard stripes across the front, a riveted
chest plate and the team-lit cockpit for a head: a cab with a wide window,
a sun visor, a yellow roof rail and an antenna with a beacon. Shoulders in
the second paint; thick legs with yellow knee guards and wide, cleated
feet; on the back two cable spools on an axle bracket. Hands: a hydraulic
claw on the left (two yellow jaws on a dark wrist), a welding torch on the
right (nozzle, gas line and the glowing tip).
"""

import math

import vm
from vm import Vector, rot, tr
from voyagers import kestrel_kit as kk

HIP = 0.85
YELLOW = "rgb:FFDC38"
DARK = "rgb:24251A"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    # Spool coils and the beacon glow on their own (kept).
    kk.keep_paths(b, "0/2/13/1", "0/2/14/1", "0/2/15/4")

    # --- legs: thick olive legs, yellow knee guards, wide cleated feet.
    lg = kk.legs(b, HIP, 0.24, role="hull+ink", boot="trim+ink", bulk=1.0, boot_top=0.26, toe=1.15)
    for name, (thigh, shin, knee) in lg.items():
        guard = vm.subdivide(vm.rbox(0.25, 0.1, 0.08, 0.35, 2), 1)
        b.add(vm.deform(guard, lambda co: co + Vector((0, 0, -1.2 * co.x * co.x))), YELLOW + "+ink", knee, at=name,
              local=tr(0, -0.42, 0.13))
        for sx in (-0.08, 0.08):
            b.add(vm.ellipsoid(0.014, 0.014, 0.009, 8, 6), DARK, knee, at=name, local=tr(sx, -0.42, 0.172))
        # Shin livery band and a hydraulic piston up the back of the leg.
        b.add(vm.band(-0.66, -0.56, 0.112, 0.116, 2.4, 0.016), "paint2", shin, at=name)
        b.add(vm.cylinder(0.022, 0.022, 0.3, 10, 0.004), "trim+metal", vm.split(thigh, shin, -0.42, 0.3), at=name,
              local=tr(0, -0.6, -0.13))

    # --- pelvis.
    b.add(vm.loft([(-0.12, 0.27, 0.2, 3.6), (0.0, 0.31, 0.23, 3.8), (0.12, 0.32, 0.24, 3.8)], 28, cap0=0.3, cap1=None),
          DARK + "+ink", hips, at="hips")

    # --- torso: a boxy frame.
    rings = [(0.06, 0.33, 0.235, 4.0), (0.16, 0.36, 0.245, 4.5), (0.4, 0.37, 0.25, 4.5), (0.62, 0.37, 0.25, 4.5),
             (0.74, 0.33, 0.22, 4.0)]
    body = vm.split(torso, hips, 0.12, 0.14)
    b.add(vm.loft(rings, 36, cap0=None, cap1=0.15), "hull+ink", body, at="torso")
    # Hazard stripes across the front, the gantry beams at the corners.
    for i in range(4):
        b.add(vm.rbox(0.62, 0.05, 0.025, 0.3), YELLOW if i % 2 == 0 else DARK, torso, at="torso",
              local=tr(0, 0.12 + i * 0.1, 0.255) @ rot(z=18))
    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            b.add(vm.rbox(0.075, 0.72, 0.075, 0.25), YELLOW + "+ink", torso, at="torso", local=tr(0.36 * sx, 0.38, 0.24 * sz))
            for y in (0.06, 0.7):
                b.add(vm.rbox(0.095, 0.04, 0.095, 0.3), DARK, torso, at="torso", local=tr(0.36 * sx, y, 0.24 * sz))
        # Cross brace on each side.
        b.add(vm.tube([(0.375 * sx, 0.12, 0.21), (0.375 * sx, 0.66, -0.21)], 0.016, 8), YELLOW, torso, at="torso")
        b.add(vm.tube([(0.375 * sx, 0.12, -0.21), (0.375 * sx, 0.66, 0.21)], 0.016, 8), YELLOW, torso, at="torso")
    # Riveted chest plate over the stripes.
    b.add(vm.rbox(0.42, 0.2, 0.03, 0.3), "hull+ink", torso, at="torso", local=tr(0, 0.6, 0.258))
    for sx in (-0.18, 0.18):
        for y in (0.53, 0.67):
            b.add(vm.ellipsoid(0.014, 0.014, 0.009, 8, 6), DARK, torso, at="torso", local=tr(sx, y, 0.275))
    b.add(vm.rbox(0.18, 0.06, 0.03, 0.3), DARK, torso, at="torso", local=tr(0, 0.6, 0.275))
    # Back: axle bracket for the spools.
    b.add(vm.rbox(0.56, 0.1, 0.06, 0.3), DARK + "+ink", torso, at="torso", local=tr(0, 0.5, -0.27))
    b.add(vm.cylinder(0.03, 0.03, 0.6, 12, 0.006), "trim+metal", torso, at="torso", local=tr(-0.3, 0.5, -0.3) @ rot(z=-90))
    for i in range(2):
        name = "_spools[%d]" % i
        sp = b.bone(name)
        # Spool drum: flanges and a hub (axis along local X).
        for sx in (-0.055, 0.055):
            b.add(vm.cylinder(0.125, 0.125, 0.018, 24, 0.005), "trim+ink", sp, at=name,
                  local=tr(sx, 0, 0) @ rot(z=90) @ tr(0, -0.009, 0))
        b.add(vm.cylinder(0.06, 0.06, 0.1, 18, 0.004), DARK, sp, at=name, local=rot(z=90) @ tr(0, -0.05, 0))
        for k in range(4):
            a = math.radians(90 * k)
            b.add(vm.ellipsoid(0.012, 0.012, 0.012, 8, 6), YELLOW, sp, at=name,
                  local=tr(0.066, 0.09 * math.sin(a), 0.09 * math.cos(a)))

    # --- arms: olive arms with livery shoulders and dark elbows.
    def shoulder(b, name, side, upper):
        sh = vm.subdivide(vm.rbox(0.3, 0.09, 0.3, 0.35, 2), 1)
        b.add(vm.deform(sh, lambda co: co + Vector((0, -0.9 * co.x * co.x - 0.6 * co.z * co.z, 0))), "paint2+ink", upper,
              at=name, local=tr(0.0, 0.11, 0))
        b.add(vm.rbox(0.22, 0.02, 0.3, 0.3), YELLOW, upper, at=name, local=tr(0.03 * side, 0.162, 0))
    # Rigid arms: the claw and torch turn on the hands (Tow Clamp), so no elbow.
    arms = kk.sleeves(b, 0.62, 0.18, role="hull+ink", bulk=1.0, shoulder=shoulder, rigid=True)
    for name in ("arm_l", "arm_r"):
        up, fore, el, side = arms[name]
        b.add(vm.ellipsoid(0.1, 0.07, 0.1, 14, 8), DARK + "+ink", el, at=name, local=tr(0, -0.3, 0))
        b.add(vm.band(-0.58, -0.5, 0.098, 0.098, 2.6, 0.02), DARK, fore, at=name)
    # Left: the claw.
    fore_l = b.bone("hand_l")
    b.add(vm.rbox(0.14, 0.13, 0.14, 0.35), "trim+ink", fore_l, at="hand_l", local=tr(0, -0.06, 0))
    b.add(vm.cylinder(0.05, 0.05, 0.06, 14, 0.008), "trim+metal", fore_l, at="hand_l", local=tr(0, -0.14, 0.0) @ rot(x=90) @ tr(0, -0.03, 0))
    for s in (-1.0, 1.0):
        jaw = [(0.0, 0.025, 0.03, 2.6), (-0.08, 0.022, 0.028, 2.6, 0.0, 0.0), (-0.16, 0.012, 0.02, 2.4, 0.0, 0.0)]
        b.add(vm.loft(jaw, 10, cap0=0.4, cap1=0.9), YELLOW + "+ink", fore_l, at="hand_l",
              local=tr(0.055 * s, -0.13, 0.03) @ rot(z=12 * s) @ rot(x=10))
        b.add(vm.rbox(0.02, 0.04, 0.04, 0.3), DARK, fore_l, at="hand_l", local=tr(0.07 * s, -0.27, 0.05) @ rot(z=-20 * s))
    # Right: the welding torch.
    fore_r = b.bone("hand_r")
    b.add(vm.rbox(0.13, 0.12, 0.13, 0.35), "trim+ink", fore_r, at="hand_r", local=tr(0, -0.05, 0))
    torch = [(-0.1, 0.055, 0.055, 2.0), (-0.16, 0.05, 0.05, 2.0), (-0.22, 0.032, 0.032, 2.0), (-0.27, 0.024, 0.024, 2.0)]
    b.add(vm.loft(torch, 14, cap0=0.0, cap1=0.0), "trim+metal", fore_r, at="hand_r")
    b.add(vm.band(-0.15, -0.12, 0.058, 0.058, 2.0, 0.01), YELLOW, fore_r, at="hand_r")
    b.add(vm.ellipsoid(0.04, 0.045, 0.04, 12, 8), "var:_weld_mat", fore_r, at="hand_r", local=tr(0, -0.28, 0), ao=False)
    b.add(vm.tube([(0.05, -0.12, -0.03), (0.09, 0.0, -0.06), (0.08, 0.2, -0.08)], 0.012, 6), "rgb:C0392B", fore_r,
          at="hand_r")

    # --- the cockpit cab (head).
    b.add(vm.rbox(0.4, 0.26, 0.34, 0.22, 3), "hull+ink", head, at="head")
    b.add(vm.rbox(0.34, 0.14, 0.04, 0.3), DARK, head, at="head", local=tr(0, 0.03, 0.165))
    b.add(vm.rbox(0.3, 0.11, 0.03, 0.3), "var:_cockpit_mat", b.bone("_window"), at="_window", ao=False)
    b.add(vm.rbox(0.42, 0.025, 0.1, 0.3), "trim+ink", head, at="head", local=tr(0, 0.11, 0.19) @ rot(x=12))
    b.add(vm.rbox(0.44, 0.04, 0.38, 0.3), YELLOW + "+ink", head, at="head", local=tr(0, 0.15, 0))
    for sx in (-0.2, 0.2):
        b.add(vm.rbox(0.02, 0.06, 0.36, 0.3), YELLOW, head, at="head", local=tr(sx, 0.19, 0))
    for sx in (-0.16, 0.16):
        b.add(vm.cylinder(0.026, 0.026, 0.02, 12, 0.004), "rgb:F4E9C8", head, at="head", local=tr(sx, -0.062, 0.18) @ rot(x=90),
              ao=False)
    b.add(vm.cylinder(0.011, 0.008, 0.21, 8, 0.002), "trim", head, at="head", local=tr(0.15, 0.14, -0.1))
    b.add(vm.cylinder(0.025, 0.025, 0.02, 10, 0.004), DARK, head, at="head", local=tr(0.15, 0.32, -0.1))
    # Neck: a dark yoke the cab sits on.
    b.add(vm.rbox(0.3, 0.08, 0.26, 0.3), DARK, head, at="head", local=tr(0, -0.15, -0.02))
