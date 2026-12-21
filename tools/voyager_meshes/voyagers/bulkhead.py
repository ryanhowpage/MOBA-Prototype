"""Bulkhead, Warden (Kestrel): a walking construction frame shaped like a
blast door.

A thick rounded door body with a raised jamb round its face, rivet rows,
hazard chevrons along the base and the team band; four glowing slats on
their own rail panel; the cockpit window near the top under a hood, with
the pilot's helmet and shoulders dark against the light; a sensor bar on a
pop-up mast; short hydraulic piston arms ending in clamp pads; stubby
hydraulic legs with wide toed foot pads; and on the back an access ladder,
a vent grille and exhaust stacks.
"""


import vm
from vm import rot, tr

DARK = "rgb:24262A"
STEEL = "rgb:6F737A+metal"
RUBBER = "rgb:1C1D20"


def build(b: vm.Build):
    frame = b.bone("_frame")
    slats = b.bone("_slats")
    sensor = b.bone("_sensor")

    # --- door body (frame space: base at y 0, top at 1.5, face toward +Z).
    b.add(vm.rbox(0.9, 1.5, 0.4, 0.18, 4), "hull+ink", frame, at="_frame", local=tr(0, 0.75, 0))
    # Raised jamb round the face, a recessed panel inside it.
    for x in (-0.405, 0.405):
        b.add(vm.rbox(0.07, 1.42, 0.06, 0.35), "trim+ink", frame, at="_frame", local=tr(x, 0.75, 0.2))
    for y in (0.04, 1.46):
        b.add(vm.rbox(0.86, 0.07, 0.06, 0.35), "trim+ink", frame, at="_frame", local=tr(0, y, 0.2))
    b.add(vm.rbox(0.66, 0.08, 0.05, 0.35), "trim", frame, at="_frame", local=tr(0, 0.98, 0.205))
    # Rivet rows down both jambs and along the top.
    for j in range(9):
        y = 0.12 + j * 0.16
        for x in (-0.405, 0.405):
            b.add(vm.ellipsoid(0.014, 0.014, 0.01, 8, 6), STEEL, frame, at="_frame", local=tr(x, y, 0.232))
    for j in range(5):
        b.add(vm.ellipsoid(0.014, 0.014, 0.01, 8, 6), STEEL, frame, at="_frame", local=tr(-0.28 + j * 0.14, 1.46, 0.232))
    # Hazard chevrons along the base (second paint on dark).
    b.add(vm.rbox(0.76, 0.1, 0.03, 0.3), DARK, frame, at="_frame", local=tr(0, 0.2, 0.21))
    for j in range(5):
        x = -0.3 + j * 0.15
        chev = vm.slab([(-0.045, -0.045), (0.0, -0.045), (0.045, 0.045), (0.0, 0.045)], 0.02, 0.004)
        b.add(chev, "paint2", frame, at="_frame", local=tr(x, 0.2, 0.226))
    # Team band round the base of the door.
    b.add(vm.rbox(0.95, 0.07, 0.44, 0.3), "team", frame, at="_frame", local=tr(0, 0.1, 0))
    # Corner guards on the door's edges.
    for sx in (-1.0, 1.0):
        for y in (0.32, 1.25):
            b.add(vm.rbox(0.06, 0.16, 0.44, 0.3), "trim+ink", frame, at="_frame", local=tr(0.45 * sx, y, 0))

    # --- cockpit: window light, pilot silhouette, frame and hood.
    b.add(vm.rbox(0.5, 0.32, 0.03, 0.3), "core", frame, at="_frame", local=tr(0, 1.17, 0.2), ao=False)
    b.add(vm.ellipsoid(0.075, 0.085, 0.03, 14, 8), DARK, frame, at="_frame", local=tr(0, 1.2, 0.222))
    b.add(vm.ellipsoid(0.15, 0.05, 0.03, 14, 6), DARK, frame, at="_frame", local=tr(0, 1.05, 0.218))
    b.add(vm.loft([(1.05, 0.13, 0.025, 2.6), (1.11, 0.12, 0.025, 2.6), (1.14, 0.06, 0.02, 2.4)], 16, cap0=0.0,
                  cap1=0.3), DARK, frame, at="_frame", local=tr(0, 0, 0.222))
    win = [(-0.27, 1.0), (0.27, 1.0), (0.27, 1.34), (-0.27, 1.34)]
    rim = [(x, y, 0.225) for x, y in win] + [(win[0][0], win[0][1], 0.225)]
    b.add(vm.tube(rim, 0.024, 8), "trim+ink", frame, at="_frame")
    b.add(vm.slab([(-0.31, 0.0), (0.31, 0.0), (0.27, 0.07), (-0.27, 0.07)], 0.12, 0.012), "trim+ink", frame,
          at="_frame", local=tr(0, 1.35, 0.25) @ rot(x=-90))
    # Wiper.
    b.add(vm.tube([(0.23, 1.025, 0.236), (-0.02, 1.025, 0.236)], 0.008, 6), DARK, frame, at="_frame")

    # --- slats: four glowing bars on a rail panel (their own node).
    for x in (-0.36, 0.36):
        b.add(vm.rbox(0.05, 0.62, 0.05, 0.35), "trim", slats, at="_slats", local=tr(x, 0.26, -0.005))
    for i in range(4):
        b.add(vm.rbox(0.74, 0.075, 0.045, 0.45), "var:_slat_mat", slats, at="_slats", local=tr(0, i * 0.17, 0.005),
              ao=False)
        b.add(vm.rbox(0.76, 0.03, 0.03, 0.3), DARK, slats, at="_slats", local=tr(0, i * 0.17 - 0.06, -0.008))

    # --- sensor bar on its pop-up mast.
    b.add(vm.cylinder(0.025, 0.025, 0.56, 10, 0.006), STEEL, sensor, at="_sensor", local=tr(0, -0.55, 0))
    b.add(vm.rbox(0.1, 0.1, 0.1, 0.35), "trim+ink", sensor, at="_sensor")
    b.add(vm.rbox(0.6, 0.065, 0.085, 0.45), "tint", sensor, at="_sensor", local=tr(0, 0.06, 0), ao=False)
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.06, 0.1, 0.11, 0.35), "trim+ink", sensor, at="_sensor", local=tr(0.31 * sx, 0.06, 0))
        b.add(vm.cylinder(0.018, 0.018, 0.02, 10, 0.004), "core", sensor, at="_sensor",
              local=tr(0.15 * sx, 0.06, 0.042) @ rot(x=90), ao=False)

    # --- piston arms: housing, rod with glow rings, clamp pad.
    for i in range(2):
        name = "_arms[%d]" % i
        arm = b.bone(name)
        b.add(vm.rbox(0.17, 0.17, 0.28, 0.35), "trim+ink", arm, at=name, local=tr(0, 0, 0.1))
        b.add(vm.cylinder(0.09, 0.09, 0.05, 16, 0.01), "trim", arm, at=name, local=tr(0, 0, 0.02) @ rot(x=-90))
        b.add(vm.cylinder(0.034, 0.034, 0.34, 12, 0.006), STEEL, arm, at=name, local=tr(0, 0, 0.2) @ rot(x=90))
        for z in (0.3, 0.38):
            b.add(vm.torus(0.042, 0.01, 14, 6), "tint", arm, at=name, local=tr(0, 0, z) @ rot(x=90), ao=False)
        b.add(vm.rbox(0.22, 0.2, 0.09, 0.35), "hull+ink", arm, at=name, local=tr(0, 0, 0.5))
        b.add(vm.rbox(0.2, 0.18, 0.03, 0.3), RUBBER, arm, at=name, local=tr(0, 0, 0.555))
        for y in (-0.05, 0.0, 0.05):
            b.add(vm.rbox(0.19, 0.018, 0.02, 0.3), DARK, arm, at=name, local=tr(0, y, 0.575))

    # --- stubby hydraulic legs and toed foot pads.
    for i in range(2):
        name = "_legs[%d]" % i
        lg = b.bone(name)
        b.add(vm.loft([(0.04, 0.1, 0.12, 3.0), (-0.12, 0.11, 0.135, 3.0), (-0.3, 0.09, 0.115, 3.0)], 18, cap0=0.4,
                      cap1=0.3), "hull+ink", lg, at=name)
        b.add(vm.cylinder(0.05, 0.05, 0.16, 12, 0.008), STEEL, lg, at=name, local=tr(0, -0.42, 0))
        b.add(vm.band(-0.31, -0.27, 0.095, 0.12, 3.0, 0.015), "trim", lg, at=name)
        for sx in (-1.0, 1.0):
            b.add(vm.cylinder(0.018, 0.018, 0.26, 8, 0.004), STEEL, lg, at=name, local=tr(0.065 * sx, -0.42, -0.06))
        # Foot pad: a wide rubber-soled block with three toes forward.
        b.add(vm.rbox(0.28, 0.07, 0.3, 0.35), "trim+ink", lg, at=name, local=tr(0, -0.455, 0.02))
        b.add(vm.rbox(0.29, 0.025, 0.31, 0.3), RUBBER, lg, at=name, local=tr(0, -0.495, 0.02))
        for x in (-0.09, 0.0, 0.09):
            b.add(vm.rbox(0.075, 0.06, 0.12, 0.4), "trim+ink", lg, at=name, local=tr(x, -0.47, 0.2))
        b.add(vm.ellipsoid(0.05, 0.05, 0.05, 12, 8), STEEL, lg, at=name, local=tr(0, -0.35, 0))

    # --- back: access ladder, vent grille, exhaust stacks.
    for x in (-0.14, 0.14):
        b.add(vm.rbox(0.03, 1.0, 0.04, 0.3), STEEL, frame, at="_frame", local=tr(x, 0.72, -0.22))
    for j in range(7):
        b.add(vm.cylinder(0.014, 0.014, 0.28, 8, 0.003), STEEL, frame, at="_frame",
              local=tr(-0.14, 0.3 + j * 0.14, -0.225) @ rot(z=-90))
    b.add(vm.rbox(0.18, 0.3, 0.03, 0.3), DARK, frame, at="_frame", local=tr(0.3, 1.1, -0.205))
    for j in range(5):
        b.add(vm.rbox(0.16, 0.02, 0.02, 0.3), "trim", frame, at="_frame", local=tr(0.3, 0.99 + j * 0.055, -0.222))
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.045, 0.05, 0.3, 12, 0.008), "trim+ink", frame, at="_frame", local=tr(0.33 * sx, 1.42, -0.12))
        b.add(vm.cylinder(0.038, 0.038, 0.02, 12, 0.004), DARK, frame, at="_frame", local=tr(0.33 * sx, 1.715, -0.12))
    # Hazard chevrons on the back base too.
    for j in range(5):
        x = -0.3 + j * 0.15
        chev = vm.slab([(-0.045, -0.045), (0.0, -0.045), (0.045, 0.045), (0.0, 0.045)], 0.02, 0.004)
        b.add(chev, "paint2", frame, at="_frame", local=tr(x, 0.2, -0.212) @ rot(y=180))
