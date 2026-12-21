"""Regolith, Engage (Kestrel industry): a wide salvaged mining mech.

A broad, rounded rust-ore hull built from bolted plates, with rock-gray
armor skirts, a dark top deck with a cargo grate, team stripes down both
flanks and across the front, the glowing chest core in a bolted ring and a
front bumper; a small cab high on the hull with a framed lit window and a
grille; two exhaust stacks with heat rings. On its left, the clamp arm: a
hydraulic boom with a piston and two curved, toothed jaws; on its right,
the drill arm: a ribbed housing and a fluted auger cone with a glowing
spiral. Heavy stub legs with knee armor end in wide treaded feet.
"""

import math

import vm
from vm import Vector, rot, tr

import voyagers.k2kit as k

DARK = "rgb:2A221E"
STEEL = "rgb:9A948C"
RUBBER = "rgb:1C1816"


def build(b: vm.Build):
    body = b.bone("_body")
    clamp = b.bone("_clamp_arm")
    jaw_a = b.bone("_jaw_a")
    jaw_b = b.bone("_jaw_b")
    drill_arm = b.bone("_drill_arm")
    drill = b.bone("_drill")
    b.keep_part("_ring")

    # --- legs: pistoned stubs with knee armor and treaded feet.
    for name in ("_leg_l", "_leg_r"):
        lb = b.bone(name)
        leg = [(0.06, 0.15, 0.17, 3.6), (-0.1, 0.16, 0.18, 3.8), (-0.34, 0.14, 0.16, 3.6), (-0.46, 0.13, 0.15, 3.4)]
        b.add(vm.loft(leg, 22, cap0=0.2, cap1=None), "hull+ink", lb, at=name)
        b.add(vm.rbox(0.3, 0.18, 0.08, 0.3), "paint2+ink", lb, at=name, local=tr(0, -0.24, 0.16) @ rot(x=-6))
        for x in (-0.1, 0.1):
            b.add(k.rivet(0.016), STEEL, lb, at=name, local=tr(x, -0.2, 0.205))
        b.add(vm.cylinder(0.03, 0.03, 0.3, 12, 0.006), STEEL, lb, at=name, local=tr(0, -0.42, -0.17))
        b.add(vm.cylinder(0.045, 0.045, 0.1, 12, 0.008), DARK, lb, at=name, local=tr(0, -0.18, -0.17))
        foot = [(-0.62, 0.23, 0.3, 4.6, 0.0, 0.04), (-0.56, 0.24, 0.31, 4.6, 0.0, 0.04), (-0.5, 0.2, 0.25, 4.0, 0.0, 0.03),
                (-0.46, 0.15, 0.18, 3.6)]
        b.add(vm.loft(foot, 24, cap0=0.0, cap1=None), DARK + "+ink", lb, at=name)
        for i in range(6):
            b.add(vm.rbox(0.48, 0.03, 0.04, 0.3), RUBBER, lb, at=name, local=tr(0, -0.6, -0.22 + i * 0.105))
        b.add(vm.rbox(0.46, 0.04, 0.05, 0.3), "accent", lb, at=name, local=tr(0, -0.56, 0.35))

    # --- the hull (body space: the floor of the hull at y 0.04).
    hull = [(0.02, 0.56, 0.4, 4.4), (0.12, 0.62, 0.45, 4.8), (0.5, 0.64, 0.47, 5.0), (0.72, 0.6, 0.44, 4.6),
            (0.8, 0.52, 0.38, 4.0)]
    b.add(vm.loft(hull, 40, cap0=0.05, cap1=0.06), "hull+ink", body, at="_body")
    for y in (0.3, 0.56):
        b.add(k.seam_ring(hull, y, 40, thick=0.012, height=0.016), "trim", body, at="_body")
    # Vertical plate seams on the front and sides.
    for x in (-0.3, 0.3):
        pts, nrm = k.curve(hull, x, x, 0.12, 0.72, 8, lift=0.004)
        b.add(vm.ribbon(pts, nrm, 0.014, 0.008), "trim", body, at="_body")
    # Rock-gray armor skirt round the bottom.
    b.add(vm.band(0.04, 0.2, 0.64, 0.47, 4.8, 0.04, 40), "paint2+ink", body, at="_body")
    for a in range(12):
        ang = math.radians(15 + 30 * a)
        x, z = 0.645 * math.sin(ang), 0.475 * math.cos(ang)
        b.add(k.rivet(0.02), STEEL, body, at="_body", local=tr(x, 0.12, z) @ rot(y=math.degrees(ang)))
    # Team stripes down both flanks and across the front.
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.03, 0.08, 0.7, 0.3), "team", body, at="_body", local=tr(0.645 * sx, 0.56, 0))
    p, n = k.surf(hull, 0.0, 0.26, lift=0.0)
    b.add(vm.rbox(0.9, 0.05, 0.03, 0.3), "team", body, at="_body", local=k.facing(p, n) @ tr(0, 0, 0.01))
    # Chest core in a bolted ring.
    p, n = k.surf(hull, 0.0, 0.44, lift=0.0)
    face = k.facing(p, n)
    b.add(vm.cylinder(0.16, 0.16, 0.05, 28, 0.012), DARK + "+ink", body, at="_body", local=face @ rot(x=90))
    b.add(vm.ellipsoid(0.11, 0.11, 0.07, 22, 10), "core", body, at="_body", local=face @ tr(0, 0, 0.045), ao=False)
    for a in range(8):
        ang = math.radians(45 * a)
        b.add(k.rivet(0.014), STEEL, body, at="_body", local=face @ tr(0.135 * math.cos(ang), 0.135 * math.sin(ang), 0.05))
    # Front bumper.
    b.add(vm.rbox(1.0, 0.1, 0.1, 0.4), DARK + "+ink", body, at="_body", local=tr(0, 0.07, 0.48))
    # Top deck with a cargo grate.
    b.add(vm.rbox(1.06, 0.1, 0.82, 0.25), DARK + "+ink", body, at="_body", local=tr(0, 0.83, -0.03))
    for i in range(6):
        b.add(vm.rbox(0.02, 0.03, 0.42, 0.3), STEEL, body, at="_body", local=tr(-0.4 + i * 0.07, 0.895, -0.12))
    b.add(vm.rbox(0.44, 0.03, 0.02, 0.3), STEEL, body, at="_body", local=tr(-0.225, 0.895, -0.33))
    b.add(vm.rbox(0.44, 0.03, 0.02, 0.3), STEEL, body, at="_body", local=tr(-0.225, 0.895, 0.09))
    # Cab: framed lit window and a grille.
    cab = [(0.86, 0.22, 0.2, 4.4, 0.0, 0.14), (1.08, 0.23, 0.21, 4.6, 0.0, 0.14), (1.2, 0.2, 0.18, 4.0, 0.0, 0.14)]
    b.add(vm.loft(cab, 28, cap0=None, cap1=0.15), "hull+ink", body, at="_body")
    b.add(vm.rbox(0.36, 0.14, 0.03, 0.3), DARK + "+ink", body, at="_body", local=tr(0, 1.08, 0.35))
    b.add(vm.rbox(0.3, 0.09, 0.03, 0.35), "tint", body, at="_body", local=tr(0, 1.09, 0.36), ao=False)
    b.add(vm.rbox(0.02, 0.1, 0.035, 0.3), DARK, body, at="_body", local=tr(0, 1.09, 0.37))
    for i in range(3):
        b.add(vm.rbox(0.22, 0.014, 0.02, 0.3), DARK, body, at="_body", local=tr(0, 0.93 + i * 0.03, 0.35))
    k.lamp(b, DARK, "core", body, "_body", tr(0.16, 1.22, 0.22), r=0.03, depth=0.03)
    # Exhaust stacks.
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.065, 0.07, 0.48, 14, 0.01), DARK + "+ink", body, at="_body", local=tr(0.3 * sx, 0.82, -0.36))
        b.add(vm.cylinder(0.08, 0.08, 0.04, 14, 0.008), STEEL, body, at="_body", local=tr(0.3 * sx, 1.28, -0.36))
        for y in (1.0, 1.12):
            b.add(vm.torus(0.07, 0.01, 16, 5), "accent", body, at="_body", local=tr(0.3 * sx, y, -0.36))

    # --- clamp arm (its space: the boom runs along +Z).
    boom = [(-0.1, 0.13, 0.13, 4.0), (0.08, 0.15, 0.15, 4.2), (0.36, 0.13, 0.13, 4.0), (0.46, 0.11, 0.11, 3.6)]
    b.add(vm.loft(boom, 22, cap0=0.3, cap1=0.2, axis='y'), "hull+ink", clamp, at="_clamp_arm",
          local=tr(0.05, -0.05, 0) @ rot(x=90))
    b.add(vm.rbox(0.24, 0.16, 0.2, 0.3), "paint2+ink", clamp, at="_clamp_arm", local=tr(0.05, 0.1, 0.06))
    b.add(vm.cylinder(0.03, 0.03, 0.34, 12, 0.006), STEEL, clamp, at="_clamp_arm", local=tr(0.05, 0.1, 0.12) @ rot(x=90))
    b.add(vm.cylinder(0.05, 0.05, 0.16, 12, 0.008), DARK, clamp, at="_clamp_arm", local=tr(0.05, 0.1, 0.0) @ rot(x=90))
    b.add(vm.cylinder(0.08, 0.08, 0.32, 16, 0.012), DARK + "+ink", clamp, at="_clamp_arm",
          local=tr(-0.11, -0.05, 0.45) @ rot(z=-90))
    for jb, name, sx in ((jaw_a, "_jaw_a", 1.0), (jaw_b, "_jaw_b", -1.0)):
        finger = []
        for i in range(8):
            t = i / 7.0
            finger.append((-sx * 0.06 * math.sin(t * math.pi * 0.9), 0.0, 0.02 + 0.34 * t))
        b.add(vm.tube(finger, 0.05, 10, [vm.lerp(0.06, 0.035, i / 7.0) for i in range(8)]), DARK + "+ink", jb, at=name)
        for i in range(3):
            t = 0.4 + i * 0.2
            b.add(vm.slab([(-0.025, 0.0), (0.025, 0.0), (0.0, 0.05)], 0.05, 0.004), STEEL, jb, at=name,
                  local=tr(-sx * (0.06 * math.sin(t * math.pi * 0.9) + 0.03), 0, 0.02 + 0.34 * t) @ rot(z=90 * sx))

    # --- drill arm and the auger.
    housing = [(-0.15, 0.15, 0.16, 4.0), (0.05, 0.17, 0.18, 4.2), (0.3, 0.16, 0.17, 4.0), (0.36, 0.14, 0.14, 3.6)]
    b.add(vm.loft(housing, 22, cap0=0.3, cap1=None), "hull+ink", drill_arm, at="_drill_arm",
          local=tr(0, -0.04, 0) @ rot(x=90))
    for z in (0.06, 0.18, 0.3):
        b.add(vm.band(-0.015, 0.015, 0.165, 0.175, 4.0, 0.012), "trim", drill_arm, at="_drill_arm",
              local=tr(0, -0.04, z) @ rot(x=90))
    b.add(vm.rbox(0.26, 0.05, 0.3, 0.3), "paint2", drill_arm, at="_drill_arm", local=tr(0, 0.14, 0.1))
    # Auger (drill space: cone along +Z, tip at 0.7).
    b.add(vm.cylinder(0.2, 0.0, 0.7, 24), "trim+ink", drill, at="_drill", local=rot(x=90))
    b.add(vm.cylinder(0.215, 0.215, 0.06, 24, 0.01), STEEL, drill, at="_drill", local=rot(x=90) @ tr(0, -0.03, 0))
    spiral, radii = [], []
    for i in range(41):
        t = i / 40.0
        z = 0.04 + 0.6 * t
        r = 0.2 * (1.0 - z / 0.7) + 0.012
        a = t * 2.0 * math.pi * 3.0
        spiral.append((r * math.cos(a), r * math.sin(a), z))
        radii.append(vm.lerp(0.026, 0.01, t))
    b.add(vm.tube(spiral, 0.02, 8, radii), "tint", drill, at="_drill", ao=False)
